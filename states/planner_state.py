"""
Travel Planner（总控）专用状态与类型。

- TripState: 行程上下文，由总控维护并可选注入子 Agent。
- PlannerState: 总控图状态（messages + trip_state + intent）。
- IntentType: 意图路由标签。
"""
import operator
from typing import Annotated, Sequence, Optional, Literal
from typing_extensions import TypedDict

from langchain_core.messages import BaseMessage


# 单层路由：每个标签对应图中唯一分支，避免节点内二次 LLM 路由
IntentType = Literal[
    "QUEUE_SIMPLE_QA",      # 纯排队查询 → simple_queue
    "SHOW_SIMPLE_QA",       # 纯演出查询 → simple_show
    "GUIDE_SIMPLE_QA",     # 纯攻略/项目问答 → simple_guide
    "MIXED_COMPLEX_QA",    # 演出+攻略/多类组合 → dynamic_rec
    "FULL_DAY_PLAN",       # 全天行程规划 → day_plan
    "DYNAMIC_RECOMMEND",   # 动态推荐下一步 → dynamic_rec
    "CONFLICT_ANALYSIS",   # 时间冲突与取舍 → conflict
]


class TripState(TypedDict, total=False):
    """
    行程上下文状态。

    输入约定：由 PlannerState.trip_state 传入，缺失字段由调用方补全默认值。
    输出约定：trip_state_update_node 等可写回更新，供后续轮次或子 Agent 使用。
    """
    current_time: Optional[str]
    entry_time: Optional[str]
    exit_time: Optional[str]
    current_location: Optional[str]
    visited_attractions: list[str]
    must_do_attractions: list[str]
    must_see_shows: list[str]
    preferences: list[str]
    remaining_time: Optional[str]
    plan_timeline: list[dict]
    need_entry_exit_time: Optional[bool]
    plan_date: Optional[str]  # "today" | "tomorrow" | YYYY-MM-DD，用于 FULL_DAY_PLAN 分支


class PlannerState(TypedDict):
    """
    Travel Planner 顶层状态。

    - messages: 对话历史，operator.add 累积。
    - trip_state: 行程上下文，入口可为 {}，由 _ensure_trip_state 补全。
    - intent: 由 intent_node 写入，用于条件边路由。
    """
    messages: Annotated[Sequence[BaseMessage], operator.add]
    trip_state: TripState
    intent: IntentType
