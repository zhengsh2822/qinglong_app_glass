# -*- coding: utf-8 -*-
"""装机核对：在二级页（系统设置）上切换壁纸模式，页面下面必须有整页背景（壁纸层 / 主题底色），
不能透出下层页面。每种起始外观一轮：
    python -I -X utf8 verify_backdrop.py cyber      # 赛博（深色开、壁纸关）→ 二级页上开壁纸
    python -I -X utf8 verify_backdrop.py light      # 浅色（深色关、壁纸关）→ 二级页上开壁纸
    python -I -X utf8 verify_backdrop.py wallpaper  # 壁纸 → 二级页上关壁纸
每轮截图：1 推入后（滚到底）/ 2 切换后（滚到底）/ 3 切换后回到页顶 / 4 切回原样 / 5 开着壁纸返回后的「我的」页
最后把外观恢复成用户的状态（深色开、壁纸开）并回到定时任务页。只动「深色模式」「壁纸模式」两个开关。"""

import pathlib
import subprocess
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import set_appearance as sa  # noqa: E402
import verify_flow as vf  # noqa: E402

START = {
    "cyber": ("dark=on", "wallpaper=off"),
    "light": ("dark=off", "wallpaper=off"),
    "wallpaper": ("dark=on", "wallpaper=on"),
}
TOOLS = pathlib.Path(__file__).resolve().parent


def set_appearance(*args: str) -> None:
    """在根页面上调用 set_appearance.py（它自己会进系统设置、改开关、返回）。"""
    if not vf.on_root_page():
        vf.safe_back("回到根页面")
        time.sleep(1.5)
    if not vf.on_root_page():
        sys.exit("停：回不到根页面")
    r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(TOOLS / "set_appearance.py"), *args])
    if r.returncode != 0:
        sys.exit(f"停：set_appearance.py {args} 失败")


def to_page_top() -> None:
    vf.ensure_app("设置页回到页顶")
    vf.adb("shell", "input", "swipe", "540", "600", "540", "2000", "400")
    time.sleep(2.2)


def run(start: str) -> None:
    start_wallpaper = start == "wallpaper"
    set_appearance(*START[start])
    sa.open_settings()
    sa.scroll_to_bottom()
    vf.shot(f"bd_{start}_1_pushed")

    sa.ensure("wallpaper", not start_wallpaper)
    time.sleep(2.5)  # 等圆形扩散动画走完
    vf.shot(f"bd_{start}_2_switched_bottom")
    to_page_top()
    vf.shot(f"bd_{start}_3_switched_top")

    sa.ensure("wallpaper", start_wallpaper)
    time.sleep(2.5)
    vf.shot(f"bd_{start}_4_back_to_start")

    # 用户报的场景收尾：开着壁纸模式按返回，看下层「我的」页和收回动画后的样子
    sa.ensure("wallpaper", True)
    time.sleep(2.5)
    vf.safe_back("退出系统设置")
    time.sleep(1.5)
    vf.shot(f"bd_{start}_5_popped")


def main() -> None:
    start = sys.argv[1] if len(sys.argv) > 1 else ""
    if start not in START:
        sys.exit(__doc__)
    vf.ensure_app("开始")
    try:
        run(start)
    finally:
        # 恢复用户的状态：深色开、壁纸开、定时任务页
        set_appearance("dark=on", "wallpaper=on")
        vf.tap_tab("定时任务", "回到定时任务页")
        print("已恢复：深色开、壁纸开、定时任务页")


if __name__ == "__main__":
    main()
