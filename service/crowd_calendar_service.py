"""
拥挤度日历服务
按日期查询 crowd_calendar：拥挤度、开门时间、是否闭园等
"""

from typing import Optional, Dict, Any

from database.db import execute_query_one, execute_query


def get_crowd_by_date(date_str: str) -> Optional[Dict[str, Any]]:
    """
    按日期查询当日拥挤度与开门信息。
    date_str: 'YYYY-MM-DD'
    """
    row = execute_query_one(
        """
        SELECT date, weekday, crowd_percentage, opening_hours, closed
        FROM crowd_calendar
        WHERE date = %s
        LIMIT 1
        """,
        (date_str,),
    )
    return row


def get_avg_crowd_past_n_days(n: int = 7) -> Optional[Dict[str, Any]]:
    """
    查询过去 n 天（含今天）的平均拥挤度，用于目标日无日历数据时的回退。
    返回: { "crowd_percentage": int/float, "days_used": int }，无数据时返回 None。
    """
    rows = execute_query(
        """
        SELECT AVG(crowd_percentage)::numeric(5,2) AS crowd_percentage, COUNT(*) AS days_used
        FROM crowd_calendar
        WHERE date <= CURRENT_DATE
          AND date >= CURRENT_DATE - (%s::integer * INTERVAL '1 day')
        """,
        (n,),
    )
    if not rows or rows[0].get("days_used", 0) == 0:
        return None
    return {
        "crowd_percentage": int(rows[0]["crowd_percentage"]) if rows[0].get("crowd_percentage") is not None else None,
        "days_used": rows[0].get("days_used", 0),
    }
