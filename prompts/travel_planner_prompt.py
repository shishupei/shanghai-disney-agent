from langchain_core.messages import SystemMessage


class TravelPlannerPromptManager:
    """集中管理 travel_planner_agent 中使用的系统提示词。"""

    @staticmethod
    def get_intent_router_system_message() -> SystemMessage:
        """单层路由：一次 LLM 调用输出唯一意图；复合/多问句倾向 MIXED_COMPLEX_QA 避免漏答。"""
        return SystemMessage(
            content=(
                "你是上海迪士尼问答的路由助手。根据用户问题，从下面 7 个标签中【只选一个】，并【只输出该英文标签】（无解释、无标点）：\n\n"
                "- QUEUE_SIMPLE_QA: 仅问当前/今天排队时间、某项目排多久、拥挤度、人多不多等【纯排队】且【仅此一类】。\n"
                "- SHOW_SIMPLE_QA: 仅问演出时间、场次、地点、时长、某时段有哪些演出等【纯演出】且【仅此一类】。\n"
                "- GUIDE_SIMPLE_QA: 仅问项目好不好玩、适合谁、玩法建议、身高限制、攻略推荐等【纯攻略/项目介绍】且【仅此一类】。\n"
                "- MIXED_COMPLEX_QA: 以下情况【必须选此项】：\n"
                "  (1) 同一句话里同时涉及两种及以上类型：排队+演出、排队+攻略、演出+攻略、或三者都有；\n"
                "  (2) 用户用「另外」「还有」「顺便」「以及」「再问一下」等连接了多个小问，且这些小问属于不同类别；\n"
                "  (3) 既问具体数据（如排多久、演出几点）又问怎么安排、如何取舍、先玩哪个等综合安排；\n"
                "  (4) 拿不准是单一意图还是组合意图时，优先选 MIXED_COMPLEX_QA，避免漏答。\n"
                "- FULL_DAY_PLAN: 用户给出或将要给出入园/离园时间，明确要求做【全天】行程规划（从零排一整天）。\n"
                "- DYNAMIC_RECOMMEND: 用户刚玩完某项目或在某区域，只问「接下来玩什么」「现在去哪」等基于当前状态的推荐（不夹杂排队/演出/攻略的多类组合）。\n"
                "- CONFLICT_ANALYSIS: 仅在有限时间内要完成多个必玩/必看，只问是否排得下、如何取舍、冲突分析（不扩散到全天规划）。\n\n"
                "规则小结：单一明确类别→对应 SIMPLE；多类组合或一句多问跨类→MIXED_COMPLEX_QA；有疑问时倾向 MIXED_COMPLEX_QA。只输出一个标签。"
            )
        )

    @staticmethod
    def get_orchestrator_system_message(mode: str, trip_state_json: str) -> SystemMessage:
        base = (
            f"你是上海迪士尼的行程规划 Orchestrator，目前执行模式：{mode}。\n"
            "你已经挂载了排队、演出、攻略、景点工具，可以按需多次调用。\n"
            "【特别重要】在 FULL_DAY_PLAN 模式下，你必须至少调用一次排队相关工具（例如 plan_attractions_with_queue_tool 或其他 QUEUE_TOOLS），\n"
            "基于历史/实时排队数据为用户安排项目顺序，不能只凭直觉编造等待时间或顺序。\n"
            "请在规划中显式体现：每个核心项目的大致排队时间来源于工具结果，以及为什么这样排序更划算（排队更少/性价比更高）。\n"
            "在其他模式下（DYNAMIC_RECOMMEND, CONFLICT_ANALYSIS），如果涉及「排队时间/是否来得及/最佳时间段」等问题，也应优先调用排队工具获取数据再下结论。\n"
            "【今天接下来时间规划】在 DYNAMIC_RECOMMEND 模式下（用户问「接下来玩什么」「现在去哪」「今天剩下时间怎么安排」等），同样必须结合历史排队数据做推荐，不能只靠实时排队。\n"
            "请结合用户当前问题和 TripState，给出清晰的中文规划建议，包含时间顺序、项目/演出名称和理由。\n"
            "优先避免幻觉，尽可能通过工具获取实时/结构化信息再做总结。\n"
        )
        if mode == "FULL_DAY_PLAN":
            base += (
                "\n【FULL_DAY_PLAN 特别规则】\n"
                "1. 若 TripState 中 entry_time 或 exit_time 缺失（或 need_entry_exit_time 为 true），"
                "则先回复询问用户：「您计划几点入园、几点离园？」不要在本轮直接给出完整时间轴，等用户补充后再给出全天规划。\n"
                "2. 【数据来源说明】（由系统 workflow 保证，无需在回复中重复实现细节）\n"
                "   - 当用户明确是「明天」或未来某日时：系统已按固定顺序用历史数据生成规划，回复中说明「以上规划基于历史同类拥挤度数据，当日请以园区实时排队为准」即可。\n"
                "   - 当用户是「今天」或未说明日期时：你需要在本轮中调用 plan_attractions_with_queue_tool(attraction_names, preferred_time=entry_time)（不传 plan_date），"
                "结合实时与历史数据；回复中可体现「当前排队X分钟、历史同拥挤度约Y分钟」等。\n"
                "3. 可选：对重点必玩项目可再调用 predict_wait_trend_tool 或 get_attraction_value_analysis_tool（仅今日规划时），在回复中补充「该时段历史排队更短」等说明。\n"
                "4. 当 preferences 中包含 with_kids、with_elderly 或 need_noon_break 时，在规划中将 12:00–14:00 预留为休息或剧场时间"
                "（可调用 get_shows_by_time_range 查该时段演出），避免在该时段安排剧烈项目；"
                "带娃时结合 get_attractions_by_profile_tool(max_height_cm=102) 等过滤身高限制。\n"
            )
        elif mode == "DYNAMIC_RECOMMEND":
            base += (
                "\n【DYNAMIC_RECOMMEND 特别规则】仅针对「今天接下来」的规划，必须**同时结合实时排队与历史数据**。\n"
                "1. 先调用 get_disney_queue_times_tool 获取当前实时排队，再调用 plan_attractions_with_queue_tool："
                "将 TripState 中的 must_do_attractions 用逗号拼接成 attraction_names，preferred_time 传当前时间（如 \"14:30\"），**不要传 plan_date**（表示今天）。\n"
                "2. 回复中必须体现：当前实时排队多少分钟、历史同拥挤度下约多少分钟、以及「接下来先去 XX 更划算」等结论。\n"
                "3. 可选：对推荐项目调用 predict_wait_trend_tool 或 get_attraction_value_analysis_tool，补充「该时段历史排队更短」等说明。\n"
            )
        elif mode == "CONFLICT_ANALYSIS":
            base += (
                "\n【CONFLICT_ANALYSIS 特别规则】\n"
                "当用户给出的时间窗口内明显无法完成全部必玩/必看时，先指出冲突（哪些项目/演出在时间上冲突），"
                "再给出优先级建议（建议先做哪几项、可舍弃或改期哪几项）。仅做冲突识别与优先级建议，不涉及其他。\n"
            )
        base += f"\n当前 TripState（JSON）：\n{trip_state_json}"
        return SystemMessage(content=base)

    @staticmethod
    def get_trip_state_extractor_system_message() -> SystemMessage:
        """用于从用户最近一句话中抽取行程约束（必玩/必看/带娃/入园离园时间/午休/老人等）的系统提示。"""
        return SystemMessage(
            content=(
                "你是一个信息抽取助手，只负责从用户最近的一句话中提取行程约束，"
                "并用 JSON 返回以下字段（未提及的用默认值）：\n\n"
                "字段说明：\n"
                "- must_do_attractions: 必玩项目名称列表（如飞跃地平线、创极速光轮）。\n"
                "- must_see_shows: 必看演出名称列表（如烟花秀、冰雪奇缘）。\n"
                "- with_kids: 是否带小朋友，true/false。\n"
                "- entry_time: 用户明确说出的入园时间，如 \"10:00\"；未提及则为 null。\n"
                "- exit_time: 用户明确说出的离园时间，如 \"20:30\"；未提及则为 null。\n"
                "- need_entry_exit_time: 当用户表达「规划行程」「安排一天」「帮我排行程」等但未给出入园或离园时间时为 true，否则 false。\n"
                "- plan_date: 当用户明确说规划目标日为「明天」「后天」「大后天」「N天后」「下周三」「本周五」等时，必须解析为**具体的 YYYY-MM-DD**（以当前日期为基准）。"
                "例如：明天→明日；后天→后天；大后天→+3天；3天后→+3天；下周三→下一个周三；本周五→本周五（若今天已过本周五则下一周五）。"
                "仅说「今天」或未提日期时为 null。\n"
                "- need_noon_break: 「午休」「中午休息」「三代同堂」等为 true，否则 false。\n"
                "- with_elderly: 「老人」「带长辈」「三代同堂」等为 true，否则 false。\n\n"
                "要求：\n"
                "1. 只输出 JSON，不要任何额外说明。\n"
                "2. JSON 结构示例：\n"
                '{"must_do_attractions": ["飞跃地平线"], "must_see_shows": ["烟花秀"], "with_kids": false, '
                '"entry_time": "10:00", "exit_time": null, "need_entry_exit_time": true, '
                '"plan_date": null, '
                '"need_noon_break": true, "with_elderly": false}\n'
                "3. 未提及的数组用 []，未提及的布尔用 false，未提及的时间用 null。\n"
                "4. 必玩项目：用户说「必须要玩」「一定要玩」等明确希望完成的游乐项目。\n"
                "5. 必看演出：用户说「要看」「一定要看」的演出。\n"
                "6. 「带着孩子」「有小朋友」等 with_kids 为 true；「老人」「带长辈」「三代同堂」等 with_elderly 为 true；「午休」「中午休息」等 need_noon_break 为 true。\n"
            )
        )

