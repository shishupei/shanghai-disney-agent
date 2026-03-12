"""
子 Agent 共用的会话状态（排队 / 演出 / 攻略）。

编排层（如 travel_planner）可构造同一份 state 传入任意子图，
各子 Agent 只使用自己需要的字段，其余忽略。
"""
import operator
from typing import Annotated, Sequence, Optional
from typing_extensions import TypedDict

from langchain_core.messages import BaseMessage


class SessionState(TypedDict, total=False):
    """
    会话级状态，供 queue_agent / show_agent / guide_agent 共用。

    - messages: 对话历史，LangGraph 中通过 operator.add 追加。
    - current_time: 当前时间（如 "14:30"），排队/规划闭园倒计时、推荐「接下来几小时」用。
    - visit_date: 游玩日期（如 "2025-03-12"），区分「今天/明天」语义。
    - current_location: 当前所在区域（如 "梦幻世界"），推荐「附近人少」时更贴切。
    - must_do_attractions: 必玩项目名列表，规划顺序时优先考虑（排队/编排用）。
    - must_see_shows: 必看演出名列表（如烟花秀、冰雪奇缘），演出规划/冲突分析用。
    - user_context: 用户画像/偏好（如带娃、情侣），攻略/推荐个性化用。
    """
    messages: Annotated[Sequence[BaseMessage], operator.add]
    current_time: Optional[str]
    visit_date: Optional[str]
    current_location: Optional[str]
    must_do_attractions: Optional[list[str]]
    must_see_shows: Optional[list[str]]
    user_context: Optional[str]
