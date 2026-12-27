# -*- coding: utf-8 -*-
"""装机核对（容器展开转场）：关掉「经典页面转场」后，在二级页（系统设置）上切换壁纸模式。
    python -I -X utf8 verify_backdrop_container.py
测完恢复：经典页面转场 开、深色 开、壁纸 开、定时任务页。只动「深色模式」「壁纸模式」「经典页面转场」三个开关。"""

import pathlib
import io
import sys
import threading
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import set_appearance as sa  # noqa: E402
import verify_flow as vf  # noqa: E402
from PIL import Image  # noqa: E402

# 滚到底后，倒数第几个开关（经典页面转场在深色模式上面一格）
CLASSIC_INDEX = -5


def set_classic(want: bool) -> None:
    """改「经典页面转场」开关：滚到底按顺序取，读 checked，和目标一致就不点。"""
    sa.open_settings()
    for _ in range(3):
        sw = sa.switches_at_bottom()
        if len(sw) < 5:
            sys.exit(f"停：屏里只有 {len(sw)} 个开关")
        node = sw[CLASSIC_INDEX]
        x1, y1, x2, y2 = sa.bounds(node)
        if y2 >= 1850 or x1 < 800:
            sys.exit(f"停：经典页面转场开关坐标异常 {(x1, y1, x2, y2)}")
        checked = node.get("checked") == "true"
        if checked == want:
            print("经典页面转场 已经是", "on" if want else "off")
            break
        vf.tap((x1 + x2) // 2, (y1 + y2) // 2, f"经典页面转场 → {'on' if want else 'off'}", wait=3.0)
    else:
        sys.exit("停：经典页面转场 切了三次都没到位")
    vf.safe_back("退出系统设置")


def to_page_top() -> None:
    vf.ensure_app("设置页回到页顶")
    vf.adb("shell", "input", "swipe", "540", "600", "540", "2000", "400")
    time.sleep(2.2)


def pop_burst(tag: str) -> None:
    """按返回的同时连拍几帧，看收回动画中途有没有透出下层页面。"""
    frames = []
    stop = threading.Event()

    def grab():
        while not stop.is_set():
            data = vf.adb("exec-out", "screencap", "-p", timeout=30).stdout
            if len(data) > 20000:
                frames.append(Image.open(io.BytesIO(data)).convert("RGB").resize((270, 600)))

    t = threading.Thread(target=grab)
    t.start()
    time.sleep(0.8)
    vf.safe_back("退出系统设置")
    time.sleep(1.6)
    stop.set()
    t.join()
    sheet = Image.new("RGB", (270 * len(frames) + 6 * max(0, len(frames) - 1), 600), (255, 0, 255))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * 276, 0))
    out = vf.OUT / f"{tag}.png"
    sheet.save(out)
    print("连拍", len(frames), "帧 →", out.name)


def main() -> None:
    vf.ensure_app("开始")
    try:
        subprocess_set("dark=on", "wallpaper=off")
        set_classic(False)
        sa.open_settings()
        sa.scroll_to_bottom()
        vf.shot("bd_container_1_pushed")
        sa.ensure("wallpaper", True)
        time.sleep(2.5)
        vf.shot("bd_container_2_switched_bottom")
        to_page_top()
        vf.shot("bd_container_3_switched_top")
        sa.ensure("wallpaper", False)
        time.sleep(2.5)
        vf.shot("bd_container_4_back_cyber")
        sa.ensure("wallpaper", True)
        time.sleep(2.5)
        pop_burst("bd_container_5_pop_burst")
        vf.shot("bd_container_6_popped")
    finally:
        set_classic(True)
        subprocess_set("dark=on", "wallpaper=on")
        vf.tap_tab("定时任务", "回到定时任务页")
        print("已恢复：经典页面转场 开、深色开、壁纸开、定时任务页")


def subprocess_set(*args: str) -> None:
    import subprocess

    if not vf.on_root_page():
        vf.safe_back("回到根页面")
        time.sleep(1.5)
    r = subprocess.run([sys.executable, "-I", "-X", "utf8", sa.__file__, *args])
    if r.returncode != 0:
        sys.exit(f"停：set_appearance.py {args} 失败")


if __name__ == "__main__":
    main()
