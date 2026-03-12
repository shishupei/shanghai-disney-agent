# Shanghai Disney Agent

一个面向**上海迪士尼问答与行程规划**的智能体后端代码仓库（Python）。
当前仓库主要包含：

- 行程编排提示词（Intent 路由 + Orchestrator 规则）
- 景点/画像查询服务与工具（按区域、按画像筛选）
- 拥挤度日历查询服务
- LangGraph 状态定义（会话态、规划态）
- PostgreSQL 数据库建表 SQL

---

## 功能概览

### 1) 行程规划与意图路由
- 使用 `TravelPlannerPromptManager` 集中管理系统提示词。
- 支持将用户问题路由到多个意图标签（如排队问答、演出问答、全天规划、动态推荐等）。
- 对全天规划场景强调“必须使用排队工具数据”而不是主观编造。 

> 相关代码：`prompts/travel_planner_prompt.py`

### 2) 景点与画像查询
- 按园区区域查询项目（如梦幻世界、明日世界）。
- 按项目名称查询详情与画像（身高限制、是否室内、是否亲子/情侣友好等）。
- 按画像/场景筛选（带娃、情侣、雨天可玩、身高条件）。

> 相关代码：`service/attraction_service.py`、`tool/attraction_tool.py`

### 3) 拥挤度日历
- 按日期查询当日拥挤度、开园时间、是否闭园。
- 提供“过去 N 天平均拥挤度”作为回退数据。 

> 相关代码：`service/crowd_calendar_service.py`

### 4) 状态管理（LangGraph）
- `SessionState`：子 Agent 共用会话状态。
- `TripState` / `PlannerState`：总控规划状态与路由意图。 

> 相关代码：`states/`

---

## 项目结构

```text
.
├── database/
│   └── public.sql                 # PostgreSQL 结构定义
├── prompts/
│   └── travel_planner_prompt.py   # 规划与路由提示词
├── service/
│   ├── attraction_service.py      # 景点/画像查询服务
│   └── crowd_calendar_service.py  # 拥挤度日历服务
├── states/
│   ├── session_state.py           # 子 Agent 会话状态
│   ├── planner_state.py           # 总控状态与意图类型
│   └── __init__.py
├── tool/
│   └── attraction_tool.py         # LangChain 工具封装
├── .env.example                   # 环境变量模板
└── requirements.txt               # Python 依赖
```

---

## 环境要求

- Python 3.11+（建议 3.12）
- PostgreSQL（建议开启 `pgvector` 扩展，详见 SQL）

---

## 快速开始

### 1) 安装依赖

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 2) 配置环境变量

复制并编辑配置：

```bash
cp .env.example .env
```

重点关注：
- LLM/Embedding 配置：`ARK_*`、`DASHSCOPE_*`
- 数据库配置：`DB_HOST`、`DB_PORT`、`DB_NAME`、`DB_USER`、`DB_PASSWORD`
- 上海迪士尼排队与日历数据源：`DISNEY_QUEUE_API_URL`、`DISNEY_CALENDAR_BASE_URL`

### 3) 初始化数据库

```bash
psql -h <host> -p <port> -U <user> -d <db_name> -f database/public.sql
```

---

## 使用说明（代码层）

> 当前仓库更偏底层能力与模块代码，尚未包含完整 API 启动入口文件（如 `main.py` / `api.py` 源码）。

### 1) 调用景点查询服务

```python
from service.attraction_service import AttractionService

# 按区域
rows = AttractionService.get_attractions_by_area("梦幻世界")

# 按项目名称详情
detail = AttractionService.get_attraction_detail_by_name("七个小矮人矿山车")

# 按画像筛选
filtered = AttractionService.get_attractions_by_profile(
    kid_friendly=True,
    indoor=True,
    max_height_cm=120,
)
```

### 2) 调用拥挤度日历服务

```python
from service.crowd_calendar_service import get_crowd_by_date, get_avg_crowd_past_n_days

today_crowd = get_crowd_by_date("2026-03-12")
avg_crowd = get_avg_crowd_past_n_days(7)
```

### 3) 作为工具接入 Agent

`tool/attraction_tool.py` 已将常见景点查询能力封装为 `@tool`，可直接挂载到 LangChain/LangGraph Agent 中。

---

## 数据库说明

`database/public.sql` 包含（不限于）以下核心表：

- `attractions` / `attraction_profiles`：景点与画像
- `wait_time_records`：排队记录
- `shows`：演出信息
- `crowd_calendar`：拥挤度日历
- `guides` / `guide_targets`：攻略与关联关系

---

## 后续建议

如果你打算把这个仓库直接跑成服务，建议补充：

1. 统一启动入口（FastAPI + LangGraph workflow）。
2. 数据库连接层文档（`database/db.py` 的连接池参数、错误处理约定）。
3. 最小可运行示例（含一个完整问答请求）。
4. 自动化测试（服务层 SQL mock + 工具层 JSON 输出断言）。

---

## License

如需开源发布，请在仓库中补充 `LICENSE` 文件并明确许可协议。
