"""
景点与画像数据服务
查询 attractions、attraction_profiles（区域、身高、儿童/情侣/室内等）
"""

from typing import Optional, List, Dict, Any

from database.db import execute_query, execute_query_one


class AttractionService:
    @staticmethod
    def get_attractions_by_area(area_name: str) -> List[Dict[str, Any]]:
        """按区域查询项目列表（如梦幻世界、明日世界）。"""
        rows = execute_query(
            """
            SELECT id, name, display_name, area, is_single_rider
            FROM attractions
            WHERE area = %s OR area LIKE %s
            ORDER BY name
            """,
            (area_name, f"%{area_name}%"),
        )
        return rows or []

    @staticmethod
    def get_attraction_detail_by_name(attraction_name: str) -> Optional[Dict[str, Any]]:
        """按名称查单个项目详情及画像（身高要求、是否室内、儿童/情侣友好等）。"""
        row = execute_query_one(
            """
            SELECT
                a.id, a.name, a.display_name, a.area, a.is_single_rider,
                p.min_height_cm, p.thrill_level, p.indoor, p.rain_sensitive,
                p.water_project, p.kid_friendly, p.family_friendly, p.couple_friendly,
                p.worth_waiting_score, p.tags
            FROM attractions a
            LEFT JOIN attraction_profiles p ON a.id = p.attraction_id
            WHERE a.name = %s OR a.display_name = %s
            LIMIT 1
            """,
            (attraction_name, attraction_name),
        )
        return row

    @staticmethod
    def get_attractions_by_profile(
        kid_friendly: Optional[bool] = None,
        couple_friendly: Optional[bool] = None,
        indoor: Optional[bool] = None,
        rain_safe: Optional[bool] = None,
        max_height_cm: Optional[int] = None,
    ) -> List[Dict[str, Any]]:
        """
        按画像筛选：带娃、情侣、室内、雨天可玩、身高以下能玩等。
        rain_safe=True 表示要 rain_sensitive=false（不受下雨影响）。
        """
        conditions = ["1=1"]
        params: list = []
        if kid_friendly is not None:
            conditions.append("p.kid_friendly = %s")
            params.append(kid_friendly)
        if couple_friendly is not None:
            conditions.append("p.couple_friendly = %s")
            params.append(couple_friendly)
        if indoor is not None:
            conditions.append("p.indoor = %s")
            params.append(indoor)
        if rain_safe is not None:
            conditions.append("(p.rain_sensitive = %s OR p.rain_sensitive IS NULL)")
            params.append(not rain_safe)  # rain_safe => not rain_sensitive
        if max_height_cm is not None:
            conditions.append("(p.min_height_cm IS NULL OR p.min_height_cm <= %s)")
            params.append(max_height_cm)

        where = " AND ".join(conditions)
        sql = f"""
            SELECT a.id, a.name, a.display_name, a.area,
                   p.min_height_cm, p.kid_friendly, p.couple_friendly, p.indoor, p.rain_sensitive
            FROM attractions a
            LEFT JOIN attraction_profiles p ON a.id = p.attraction_id
            WHERE {where}
            ORDER BY a.area, a.name
        """
        rows = execute_query(sql, tuple(params) if params else None)
        return rows or []
