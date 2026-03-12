"""
景点与画像工具
按区域、名称详情、人群/场景筛选（带娃、情侣、室内、身高）查询项目。
"""

import json
from typing import Optional
from langchain.tools import tool

from service.attraction_service import AttractionService


@tool
def get_attractions_by_area_tool(area_name: str) -> str:
    """
    按区域查询上海迪士尼项目列表。
    适用：用户问「梦幻世界有哪些项目」「明日世界/宝藏湾有什么好玩的」。
    输入：区域名称（如梦幻世界、明日世界、宝藏湾、探险岛、奇想花园）。
    输出：该区域下所有项目名称、展示名、区域、是否有单人通道。
    """
    try:
        rows = AttractionService.get_attractions_by_area(area_name)
        if not rows:
            return json.dumps({
                "status": "warning",
                "message": f"未找到区域「{area_name}」下的项目",
                "area": area_name
            }, ensure_ascii=False, indent=2)
        out = [{
            "name": r.get("name"),
            "display_name": r.get("display_name") or r.get("name"),
            "area": r.get("area"),
            "is_single_rider": r.get("is_single_rider", False),
        } for r in rows]
        return json.dumps(out, ensure_ascii=False, indent=2)
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)}, ensure_ascii=False, indent=2)


@tool
def get_attraction_detail_tool(attraction_name: str) -> str:
    """
    查询单个项目的详细信息与画像（身高要求、是否室内、儿童/情侣友好等）。
    适用：用户问「创极速光轮多高能玩」「飞跃地平线适合带娃吗」「某某项目室内还是室外」「下雨能玩吗」。
    输入：项目名称（中英文均可）。
    输出：名称、区域、身高要求(min_height_cm)、刺激程度、室内/雨天敏感、儿童/家庭/情侣友好、是否值得久排等。
    """
    try:
        row = AttractionService.get_attraction_detail_by_name(attraction_name)
        if not row:
            return json.dumps({
                "status": "warning",
                "message": f"未找到项目「{attraction_name}」",
                "attraction_name": attraction_name
            }, ensure_ascii=False, indent=2)
        out = {
            "name": row.get("name"),
            "display_name": row.get("display_name") or row.get("name"),
            "area": row.get("area"),
            "is_single_rider": row.get("is_single_rider", False),
            "min_height_cm": row.get("min_height_cm"),
            "thrill_level": row.get("thrill_level"),
            "indoor": row.get("indoor"),
            "rain_sensitive": row.get("rain_sensitive"),
            "water_project": row.get("water_project"),
            "kid_friendly": row.get("kid_friendly"),
            "family_friendly": row.get("family_friendly"),
            "couple_friendly": row.get("couple_friendly"),
            "worth_waiting_score": row.get("worth_waiting_score"),
            "tags": row.get("tags"),
        }
        return json.dumps(out, ensure_ascii=False, indent=2)
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)}, ensure_ascii=False, indent=2)


@tool
def get_attractions_by_profile_tool(
    kid_friendly: Optional[bool] = None,
    couple_friendly: Optional[bool] = None,
    indoor: Optional[bool] = None,
    rain_safe: Optional[bool] = None,
    max_height_cm: Optional[int] = None,
) -> str:
    """
    按人群/场景筛选项目：带娃、情侣、只要室内、雨天可玩、身高限制。
    适用：用户问「带娃能玩哪些」「情侣适合什么」「下雨天能玩什么」「1米2能玩哪些」。
    输入：可选布尔 kid_friendly/couple_friendly/indoor/rain_safe，或数字 max_height_cm（身高厘米，返回 min_height_cm<=该值的项目）。
    输出：符合条件的项目列表及简要画像字段。
    """
    try:
        rows = AttractionService.get_attractions_by_profile(
            kid_friendly=kid_friendly,
            couple_friendly=couple_friendly,
            indoor=indoor,
            rain_safe=rain_safe,
            max_height_cm=max_height_cm,
        )
        if not rows:
            return json.dumps({
                "status": "warning",
                "message": "未找到符合条件的项目",
                "filters": {
                    "kid_friendly": kid_friendly,
                    "couple_friendly": couple_friendly,
                    "indoor": indoor,
                    "rain_safe": rain_safe,
                    "max_height_cm": max_height_cm,
                }
            }, ensure_ascii=False, indent=2)
        out = [{
            "name": r.get("display_name") or r.get("name"),
            "area": r.get("area"),
            "min_height_cm": r.get("min_height_cm"),
            "kid_friendly": r.get("kid_friendly"),
            "couple_friendly": r.get("couple_friendly"),
            "indoor": r.get("indoor"),
            "rain_sensitive": r.get("rain_sensitive"),
        } for r in rows]
        return json.dumps(out, ensure_ascii=False, indent=2)
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)}, ensure_ascii=False, indent=2)


ATTRACTION_TOOLS = [
    get_attractions_by_area_tool,
    get_attraction_detail_tool,
    get_attractions_by_profile_tool,
]
