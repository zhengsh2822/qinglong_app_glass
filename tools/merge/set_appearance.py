# -*- coding: utf-8 -*-
"""切外观（只动「深色模式」「壁纸模式」两个开关）：
    python -I -X utf8 tools/merge/set_appearance.py dark=on|off wallpaper=on|off
要在底部标签页上运行（不在二级页里）。

怎么找到开关：系统设置页每行的文字在 accessibility 树里被合并成一个大节点，但每个开关是独立节点，
带 checked 和坐标。列表滚到底后最后四个开关依次是 深色模式 / 壁纸模式 / 毛玻璃效果 / 跟随系统。
保险：
  - 只有确认「退出登录」按钮已经在屏里（= 列表滚到了底）才按这个顺序取开关；
  - 读出 checked，和目标一致就不点；
  - 绝不碰两个退出登录按钮（开关的纵坐标都在它们上方）。"""

import pathlib
import re
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ui_find  # noqa: E402
import verify_flow as vf  # noqa: E402

# 滚到底后，倒数第几个开关
INDEX = {"dark": -4, "wallpaper": -3}
LOGOUT = "退出登录"


def parse(argv):
    want = {}
    for a in argv:
        key, _, val = a.partition("=")
        if key not in INDEX or val not in ("on", "off"):
            sys.exit(__doc__)
        want[key] = val == "on"
    if not want:
        sys.exit(__doc__)
    return want


def bounds(a):
    return tuple(map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]"))))


def open_settings() -> None:
    vf.go_mine(scroll_top=False)
    for _ in range(5):
        before = vf._small_gray()
        hits = ui_find.find(ui_find.dump(), "系统设置")
        # 不在屏里、或者还压在底部导航栏下面（纵坐标太靠下）就先滚一下
        if not hits or hits[0][2][3] >= 2200:
            vf.scroll_up("我的页往下滚，让系统设置离开导航栏")
            continue
        if hits[0][2][1] < 150:
            # 压在顶部标题栏下面（「我的」页记着上次的滚动位置）：把页面往回带
            vf.ensure_app("我的页往回滚，让系统设置离开标题栏")
            vf.adb("shell", "input", "swipe", "540", "700", "540", "1900", "500")
            time.sleep(1.8)
            continue
        x1, y1, x2, y2 = hits[0][2]
        # 高节点（图标 + 文字）点图标中心：图标和文字之间点不到
        y = y1 + (y2 - y1) // 4 if y2 - y1 > 120 else (y1 + y2) // 2
        vf.tap((x1 + x2) // 2, y, "我的页 系统设置", wait=3.0)
        if not vf._same_screen(before, vf._small_gray()):
            return
    sys.exit("停：系统设置没打开")


def scroll_to_bottom() -> None:
    # 起点在屏幕中部：底部有「退出登录」「退出登录并清空本地数据」，不能从那儿起手
    for _ in range(3):
        vf.scroll_up("设置页滚到底")


def switches_at_bottom():
    """滚到底后的开关（按纵坐标排序）；没滚到底就停。"""
    scroll_to_bottom()
    xml = ui_find.dump()
    hit = ui_find.find(xml, LOGOUT)
    if not hit:
        sys.exit("停：没看到「退出登录」按钮，列表没滚到底，不按顺序取开关")
    sw = [
        a
        for a in ui_find.nodes(xml)
        if a.get("checkable") == "true"
    ]
    sw.sort(key=bounds)
    if len(sw) < 4:
        sys.exit(f"停：屏里只有 {len(sw)} 个开关")
    return sw


def ensure(key: str, want: bool) -> None:
    for _ in range(3):
        sw = switches_at_bottom()
        node = sw[INDEX[key]]
        x1, y1, x2, y2 = bounds(node)
        if y2 >= 1850:
            sys.exit(f"停：{key} 的开关纵坐标 {y2} 太靠下，可能没滚到底")
        checked = node.get("checked") == "true"
        if checked == want:
            print(f"{key} 已经是 {'on' if want else 'off'}")
            return
        vf.tap((x1 + x2) // 2, (y1 + y2) // 2, f"系统设置 {key} 开关 → {'on' if want else 'off'}", wait=3.0)
    sys.exit(f"停：{key} 切了三次都没到位")


def main() -> None:
    want = parse(sys.argv[1:])
    open_settings()
    # 壁纸模式恒为深色：先关壁纸再关深色，先开深色再开壁纸
    order = ["wallpaper", "dark"] if want.get("wallpaper") is False else ["dark", "wallpaper"]
    for key in order:
        if key in want:
            ensure(key, want[key])
    vf.shot("appearance_after_set")
    vf.safe_back("退出系统设置")
    print("完成", sys.argv[1:])


if __name__ == "__main__":
    main()
