# -*- coding: utf-8 -*-
"""录屏看收回动画：赛博外观推入系统设置（容器展开转场）→ 在页面上开壁纸模式 → 按返回。
截图太慢拍不到 480ms 的收回动画，改用 screenrecord 抽帧。
    python -I -X utf8 pop_record.py
测完恢复：经典页面转场 开、深色 开、壁纸 开、定时任务页。手机上的录像拉回来后删除。"""

import io
import pathlib
import subprocess
import sys
import threading
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import set_appearance as sa  # noqa: E402
import verify_backdrop_container as vbc  # noqa: E402
import verify_flow as vf  # noqa: E402
from PIL import Image  # noqa: E402

REMOTE = "/sdcard/bd_pop.mp4"
LOCAL = pathlib.Path(__file__).resolve().parents[3] / "docs" / "阶段3" / "verify" / "bd_pop.mp4"


def main() -> None:
    vf.ensure_app("开始")
    try:
        vbc.subprocess_set("dark=on", "wallpaper=off")
        vbc.set_classic(False)
        sa.open_settings()
        sa.ensure("wallpaper", True)
        time.sleep(2.5)
        vf.shot("bd_pop_record_before")
        rec = subprocess.Popen(["adb", "-s", vf.SERIAL, "shell", "screenrecord", "--time-limit", "5", "--bit-rate", "8000000", REMOTE])
        time.sleep(1.5)
        vf.safe_back("退出系统设置")
        rec.wait(timeout=20)
        time.sleep(0.5)
        vf.shot("bd_pop_record_after")
        subprocess.run(["adb", "-s", vf.SERIAL, "pull", REMOTE, str(LOCAL)], check=True, capture_output=True)
        vf.adb("shell", "rm", "-f", REMOTE)
        print("录像已拉回并从手机删除", LOCAL.stat().st_size, "bytes")
    finally:
        vbc.set_classic(True)
        vbc.subprocess_set("dark=on", "wallpaper=on")
        vf.tap_tab("定时任务", "回到定时任务页")
        print("已恢复：经典页面转场 开、深色开、壁纸开、定时任务页")


if __name__ == "__main__":
    main()
