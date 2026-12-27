# -*- coding: utf-8 -*-
"""切「白色主题」开关（浅色 / 白色两个外观之间切）：
    python -I -X utf8 tools/merge/set_white.py on|off
要在底部标签页上运行。白色主题的开关在系统设置页最上面那张卡（VIP功能）里，这张卡一共三个开关，
从上到下：指纹 / 面容解锁、单实例模式、白色主题。整页的文字在节点树里被合并成一个大节点，
没法按行文字找开关，所以按「页面在顶部时这张卡的第三个开关」取。读出 checked，和目标一致就不点。
前提：当前不是深色 / 壁纸外观。"""

import pathlib
import re
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import set_appearance as sa  # noqa: E402
import ui_find  # noqa: E402
import verify_flow as vf  # noqa: E402


def bounds(a):
    return tuple(map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]"))))


def white_switch():
    """页面在顶部时，最上面那张卡的第三个开关；这张卡没完整露出来就返回 None。"""
    nodes = list(ui_find.nodes(ui_find.dump()))
    big = [a for a in nodes if "白色主题" in (a.get("content-desc", "") or a.get("text", ""))]
    if not big:
        return None
    sw = sorted((a for a in nodes if a.get("checkable") == "true"), key=bounds)
    if len(sw) < 3:
        return None
    first_card = [a for a in sw if bounds(a)[3] <= bounds(big[0])[1] + 900]
    return first_card[2] if len(first_card) >= 3 else None


def main() -> None:
    want = sys.argv[1] if len(sys.argv) > 1 else ""
    if want not in ("on", "off"):
        sys.exit(__doc__)
    want = want == "on"
    if not vf.on_root_page():
        vf.safe_back("回到根页面")
        time.sleep(1.5)
    sa.open_settings()
    sw = white_switch()
    if sw is None:
        sys.exit("停：系统设置页顶部那张卡的三个开关没找齐，不动开关")
    b = bounds(sw)
    if not 150 < b[1] < 1500:
        sys.exit(f"停：白色主题开关纵坐标 {b} 不在顶部那张卡里")
    checked = sw.get("checked") == "true"
    if checked != want:
        vf.tap((b[0] + b[2]) // 2, (b[1] + b[3]) // 2, f"系统设置 白色主题 → {'on' if want else 'off'}", wait=3.5)
        sw = white_switch()
        if sw is None or (sw.get("checked") == "true") != want:
            sys.exit("停：点了白色主题开关，但读回的状态和目标不一致")
    print(f"白色主题 {'on' if want else 'off'}")
    vf.shot("appearance_after_white")
    vf.safe_back("退出系统设置")
    print("完成 白色主题 =", "on" if want else "off")


if __name__ == "__main__":
    main()
