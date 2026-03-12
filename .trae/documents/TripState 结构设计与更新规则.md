# TripState 结构设计与更新规则

## 1. 设计目标与适用范围

- **目标**：在 `travel_planner_graph` 中提供一个统一的行程状态模型，用来支撑：
  - 实时排队查询（`REALTIME_QUEUE_QUERY`）
  - 全天行程规划（`FULL_DAY_PLAN`）
  - 动态推荐（`DYNAMIC_RECOMMEND`）
  - 冲突检测与协商（`CONFLICT_ANALYSIS`）
- **作用**：
  - 作为多轮对话的“当天行程记忆”，让 orchestrator 节点能够在已有计划基础上增删改查；
  - 作为 queue/show/guide 子 Agent 的上下文输入，让它们的调用更具“状态感”，而不是一次性问答。

> 说明：下面的字段类型以 Python 类型/伪代码形式表达，真实实现可以使用 `TypedDict`、`pydantic` 或简单 `dict`。

---

## 2. TripState 顶层结构

建议在 `travel_planner_agent` 中将 `trip_state` 视为一个字典结构：

```python
TripState = dict[str, Any]
```

推荐的字段分组如下。

### 2.1 基本行程时间信息

- **`day_of_visit: date | None`**
  - 含义：计划游玩的日期（如 `2025-10-03`），用于区分工作日/节假日，以及匹配排队历史。
  - 典型来源：用户主动说明（“国庆第三天来玩”）或从语境推断为“今天”。

- **`entry_time: datetime | None`**
  - 含义：预期入园时间（如 `2025-10-03 10:00`）；可是真实已入园时间或计划值。
  - 作用：全天规划时的时间轴起点；计算 `remaining_time` 的基础。

- **`exit_time: datetime | None`**
  - 含义：预期离园时间（如 `2025-10-03 20:30`）。
  - 作用：限制全天规划的上限时间；冲突分析时作为可用时间窗的边界。

- **`current_time: datetime | None`**
  - 含义：当前在园时间，用于动态推荐与剩余时间计算。
  - 典型更新：
    - 动态推荐场景：根据“刚玩完某个项目”的结束时间更新；
    - 实时查询场景：可更新为真实当前时间，也可保持不变（视实现选择）。

- **`remaining_time: timedelta | None`**
  - 含义：从 `current_time` 到 `exit_time` 的剩余可用时间。
  - 典型计算：`remaining_time = max(exit_time - current_time, 0)`。
  - 用途：queue/guide 工具在给出推荐时，用来判断“是否来得及”。

### 2.2 位置与园区信息

- **`current_location: str | None`**
  - 含义：用户当前所在的位置描述，如“宝藏湾”“明日世界入口”。
  - 来源：
    - 用户表达（“我在宝藏湾”）；
    - 根据最近一次完成项目的 `area` 推断。
  - 作用：动态推荐时限制候选项目范围（优先同区域/相邻区域）。

- **`current_area: str | None`**
  - 含义：标准化的园区标识（如 `"TreasureCove"`），方便与项目数据表 join。
  - 实现可选：也可以不单独维护，统一从 `current_location`/项目元数据推导。

### 2.3 项目/演出相关状态

#### 2.3.1 已完成项目

- **`visited_attractions: list[VisitedAttraction]`**
  - 默认为空列表。
  - `VisitedAttraction` 建议结构：

```python
VisitedAttraction = dict[str, Any]  # 推荐字段如下：
{
    "id": str | int,          # 项目标识（如 TRON 的 attraction_id）
    "name": str,              # 项目名称
    "area": str | None,       # 所在园区，如 "TreasureCove"
    "finished_at": datetime,  # 实际完成时间
    "wait_minutes": int | None,   # 实际排队时长（可选，用于后续经验/分析）
    "ride_duration_minutes": int | None,  # 游玩时长（如 5 分钟）
}
```

  - 典型更新时机：
    - 用户说“刚玩完 XX”，`dynamicRecNode` 将对应项目追加到此列表。

#### 2.3.2 必玩项目与必看演出

- **`must_do_attractions: list[AttractionRequirement]`**

```python
AttractionRequirement = {
    "id": str | int,
    "name": str,
    "area": str | None,
    "priority": int | None,       # 越大越重要，缺省时可统一处理
    "time_window": {              # 可选的时间偏好/限制
        "earliest": datetime | None,
        "latest": datetime | None,
    } | None,
}
```

  - 来源：用户显式要求（“一定要玩极速光轮和加勒比海盗”）。
  - 用途：全天规划 / 冲突分析时的必选约束集合。

- **`must_see_shows: list[ShowRequirement]`**

```python
ShowRequirement = {
    "id": str | int,
    "name": str,
    "area": str | None,
    "must_time_slot": datetime | None,  # 如烟花表演时间
    "flexible": bool | None,           # 是否可以被牺牲
}
```

  - 来源：用户明确的“必看烟花”“一定要看冰雪奇缘”等需求。
  - 用途：show 子 Agent 在筛选演出时间表时的硬约束。

### 2.4 用户偏好与画像

- **`preferences: dict[str, Any]`**
  - 作为聚合字段，用于 guide/queue/show 工具的过滤与打分。
  - 推荐子字段（可按需增减）：

```python
preferences = {
    "group_type": str | None,        # "family" | "couple" | "friends" | "solo" 等
    "with_kids": bool | None,        # 是否带小朋友
    "kids_age_range": str | None,    # 如 "3-6"、"7-12"
    "thrill_level": str | None,      # "low" | "medium" | "high"（刺激程度偏好）
    "avoid_motion_sickness": bool | None,  # 是否容易晕车
    "fear_of_heights": bool | None,
    "prefer_shows": bool | None,     # 更偏好看演出/表演
    "walking_tolerance": str | None, # "low" | "medium" | "high"（可接受步行量）
}
```

  - 来源：用户在全天规划或多轮对话中陆续透露的信息。
  - 用途：
    - guide_agent：过滤不适合的项目；
    - queue_agent：在候选项目排序中作为价值打分的一部分；
    - show_agent：决定是否主动插入更多演出建议。

### 2.5 规划时间线与候选方案

- **`plan_timeline: list[TimelineItem]`**
  - 含义：当前“被采用”的行程时间线（项目 + 演出 + 用餐 + 步行/休息）。

```python
TimelineItem = {
    "type": str,          # "ride" | "show" | "meal" | "walk" | "break" 等
    "ref_id": str | int | None,  # 关联的项目/演出/餐厅 ID（非必须）
    "name": str,         # 展示给用户的名称
    "area": str | None,
    "start_time": datetime,
    "end_time": datetime,
    "expected_wait_minutes": int | None,   # 排队时间估计（项目/餐厅）
    "expected_walk_minutes": int | None,   # 步行时间估计
    "source": str | None,                  # 由哪个节点/工具生成，如 "dayPlanNode"
    "status": str | None,                  # "planned" | "completed" | "canceled"
}
```

  - 典型用途：
    - 全天规划：生成一整天的 `plan_timeline`；
    - 动态推荐：在末尾追加新的候选项目/演出；
    - 冲突处理：基于这条时间线做可行性校验。

- **`plan_timeline_candidates: list[dict]`（可选）**
  - 含义：用于存放“多方案”结果，尤其在冲突分析时。

```python
PlanCandidate = {
    "id": str,                # 方案标识，如 "A" / "B"
    "title": str,             # 简短说明，如 "优先刺激项目"
    "timeline": list[TimelineItem],
    "summary": str | None,    # 文本摘要：适合哪类游客，有何取舍
}
```

  - 说明：实现上可以只存最近一次冲突分析产生的候选方案，无需长期累积。

### 2.6 意图与中间结果（与 LangGraph 集成）

- **`intent: str | None`**
  - 含义：`intentNode` 识别得到的本轮意图枚举值。
  - 建议值：
    - `"REALTIME_QUEUE_QUERY"`
    - `"FULL_DAY_PLAN"`
    - `"DYNAMIC_RECOMMEND"`
    - `"CONFLICT_ANALYSIS"`
    - `"SIMPLE_SHOW_OR_GUIDE_QA"`
  - 说明：在 LangGraph 实现中，`intent` 也可以作为独立字段存在于整体 `AgentState` 中；本文仅描述其与 `trip_state` 的逻辑关系。

- **`last_conflict_analysis: dict | None`**
  - 含义：最近一次冲突分析的结构化结果，用于后续轮次追问。
  - 推荐结构（简化版）：

```python
last_conflict_analysis = {
    "is_feasible": bool,
    "total_required_minutes": int | None,
    "available_minutes": int | None,
    "conflicting_items": list[str],  # 哪些必玩/必看之间存在冲突
}
```

### 2.7 其他可选扩展字段

可按需要逐步补充，例如：

- `crowd_level_today: str | None`：今日整体拥挤度（low/medium/high）。
- `notes: list[str]`：为用户添加的标注/备忘。

---

## 3. TripState 生命周期与更新原则

### 3.1 初始化

- **触发时机**：
  - 用户首次进入 `travel_planner_graph`；
  - 或新的一天/新的游玩日期（可根据 `day_of_visit` 与当前日期判断是否重置）。
- **初始化规则**：
  - 若用户在第一轮对话中提供了日期、入园/离园时间，则直接写入 `day_of_visit` / `entry_time` / `exit_time`；
  - 其他字段（`visited_attractions`、`plan_timeline` 等）初始化为空或 `None`；
  - 若用户未提供时间信息，可留空，等全天规划时再补足。

### 3.2 通用更新原则

- **仅在必要时修改字段**：
  - 实时查询场景不应随意清空或重置现有 `plan_timeline`。
- **增量更新**：
  - 对于 `visited_attractions`、`plan_timeline`，始终以“追加记录或标记状态”为主，而非覆写整个列表（除非用户明确要求重新规划）。
- **尊重用户明确输入优先级**：
  - 用户在多轮对话中对 `preferences` 的直接修改，应覆盖之前的自动推断。
- **确保时间逻辑自洽**：
  - 每次更改 `current_time`、`entry_time`、`exit_time` 后，应及时重新计算 `remaining_time`。

---

## 4. 四类典型场景下的字段读写约定

本节从 orchestrator 的角度说明各节点应如何读取/更新 `trip_state`。

### 4.1 实时查询（REALTIME_QUEUE_QUERY）

- **典型用户语句**：  
  “现在创极速光轮要排多久？”

- **读取字段**：
  - 可选读取：`day_of_visit`（若为空则默认今天）、`current_time`。
  - 与 `preferences` 无强依赖，但可用于判断是否需要给出额外建议（如“对小朋友不太友好”）。

- **更新字段**：
  - 一般 **不修改** `plan_timeline`、`visited_attractions` 等核心行程状态；
  - 可选行为：
    - 将系统当前时间写入 `current_time`；
    - 如果用户在问题中足够明确当前位置，也可以更新 `current_location`。

- **约束**：
  - 保持轻量级：实时查询不应意外重置全天规划结果。

### 4.2 全天规划（FULL_DAY_PLAN）

- **典型用户语句**：  
  “我们情侣 10 点到 8 点半走，想玩极速光轮、看烟花，喜欢刺激一点，帮我规划一天。”

- **读取字段**：
  - 若前几轮对话中已存在部分 `preferences` 或 `day_of_visit`，应一并利用；
  - 若用户在本轮重新提供时间/偏好，应优先采用最新输入。

- **更新字段**：
  - 写入/覆盖：
    - `day_of_visit` / `entry_time` / `exit_time`
    - `preferences`
    - `must_do_attractions` / `must_see_shows`
  - 计算并写入：
    - `current_time`：通常可以初始化为 `entry_time`；
    - `remaining_time`：基于 `exit_time - current_time`。
  - 生成：
    - 完整的 `plan_timeline`（一天的项目/演出/用餐/步行安排）；
    - 若产出多条备选方案，可写入 `plan_timeline_candidates`，同时选择一条作为主 `plan_timeline`。

- **约束**：
  - 不应将历史 `visited_attractions` 清空（如果用户明确说“今天是新的一天”则可整体重置 `trip_state`）；
  - 当天多次发起全天规划请求时，可以选择：
    - 在保留原 `plan_timeline` 的前提下，只对未开始时段重新规划；
    - 或在用户确认后覆盖整个 `plan_timeline`。

### 4.3 动态推荐（DYNAMIC_RECOMMEND）

- **典型用户语句**：  
  “刚玩完探险家独木舟，现在在哪儿，附近有什么排队短又好玩的推荐？”

- **读取字段**：
  - `visited_attractions`：了解已经玩过什么，避免重复推荐；
  - `current_location` / `current_area`：限定候选范围；
  - `preferences`：过滤不适配项目；
  - `plan_timeline`：若已存在后续安排，可基于此判断新的推荐是否会产生冲突。

- **更新字段**：
  1. **更新当前完成的项目**：
     - 将本轮“刚玩完”的项目写入 `visited_attractions`；
     - 结合 queue 工具返回的排队时间和项目本身的游玩时长，推算 `finished_at` 与实际 `wait_minutes`、`ride_duration_minutes`。
  2. **更新时间与位置**：
     - `current_time`：设为该项目的完成时间；
     - `current_location` / `current_area`：设为该项目所在园区。
  3. **更新剩余时间**：
     - 依据 `exit_time` 重新计算 `remaining_time`。
  4. **在时间线中追加推荐**：
     - 将新推荐的 1~3 个项目以 `TimelineItem` 形式追加到 `plan_timeline` 末尾，`status` 为 `"planned"`，`source` 标记为 `dynamicRecNode`。

- **约束**：
  - 不随意删除已有 `plan_timeline`，但可以标记已完成段落的状态为 `"completed"`；
  - 若新的推荐与未来某些计划冲突，应在自然语言中说明，并可由冲突分析节点进一步处理。

### 4.4 冲突处理（CONFLICT_ANALYSIS）

- **典型用户语句**：  
  “14 点到 17 点要玩飞越地平线、海盗、光轮，还要吃大餐，来得及吗？”

- **读取字段**：
  - 当前全局时间信息：`day_of_visit` / `entry_time` / `exit_time` / `current_time`；
  - 约束集合：`must_do_attractions` / `must_see_shows`；
  - 现有规划：`plan_timeline`（如存在其他安排）。

- **更新字段**：
  1. **生成冲突分析结果**：
     - 将 queue/show 工具估算得到的每个必玩项目与必看演出的时间需求，写入 `last_conflict_analysis`：
       - `is_feasible`：是否能在给定时间窗内全部完成；
       - `total_required_minutes` 与 `available_minutes`；
       - `conflicting_items`：无法同时完成的项目/演出名称列表。
  2. **更新候选时间线（可选）**：
     - 若给出多种取舍方案（如“优先刺激项目版本”“尽量多玩版本”），可构造若干 `PlanCandidate` 写入 `plan_timeline_candidates`；
     - 也可以选择其中一条作为主 `plan_timeline` 更新，并在自然语言中说明“推荐采用方案 A”。

- **约束**：
  - 冲突分析本身不强制修改 `visited_attractions` 或 `preferences`；
  - 若用户在后续轮次明确接受某个方案，再由 orchestrator 将该候选方案同步到主 `plan_timeline`。

---

## 5. 与 LangGraph AgentState 的关系（实现建议）

在 LangGraph 中可以使用类似如下的状态模型：

```python
class AgentState(TypedDict):
    messages: Annotated[list[AnyMessage], add_messages]
    trip_state: TripState
    intent: str | None
```

- **`messages`**：由 LangGraph 框架维护的对话历史，不属于 TripState 的一部分；
- **`trip_state`**：本文定义的结构化行程状态，供各节点读写；
- **`intent`**：由 `intentNode` 写入的当前轮意图，可用于条件边路由；
- 各节点（`dayPlanNode`、`dynamicRecNode`、`conflictNode` 等）只需按照第 4 节的读写约定更新 `trip_state`，即可保证四类典型场景的一致性与可扩展性。

