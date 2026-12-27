# -*- coding: utf-8 -*-
"""装机核对：账号页（切换账号）转场的整页背景按当前外观取（ContainerTransformRoute.followAppearance）。
入口两个：定时任务页标题（pushAccountPageFromTitle）、「我的」页壁纸布局的头像卡（other_page）。
    python -I -X utf8 verify_account.py cyber      # 赛博：标题入口
    python -I -X utf8 verify_account.py wallpaper  # 壁纸：标题入口 + 「我的」头像卡入口
每轮截图：acc_<外观>_1_title（标题入口打开的账号页）/ _2_after_back / 壁纸再加 _3_header（头像卡入口）/ _4_after_back
最后把外观恢复成用户的状态（深色开、壁纸开）并回到定时任务页。账号页里只看不点（不切换账号、不添加、不删除）。"""

import pathlib
import re
import subprocess
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import set_appearance as sa  # noqa: E402
import ui_find  # noqa: E402
import verify_flow as vf  # noqa: E402

START = {"cyber": ("dark=on", "wallpaper=off"), "wallpaper": ("dark=on", "wallpaper=on")}
TOOLS = pathlib.Path(__file__).resolve().parent
ACCOUNT_HINT = "轻触账号以切换身份使用"
# 「我的」页顶部已知的入口文字（都不是头像卡）
KNOWN = ("仪表盘", "订阅管理", "脚本管理", "依赖管理", "APP功能介绍", "账号设置", "多账号数", "高级功能")


def set_appearance(*args: str) -> None:
    if not vf.on_root_page():
        vf.safe_back("回到根页面")
        time.sleep(1.5)
    r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(TOOLS / "set_appearance.py"), *args])
    if r.returncode != 0:
        sys.exit(f"停：set_appearance.py {args} 失败")


def labelled():
    """当前屏里带文字的节点：[(文字, (x1, y1, x2, y2), clickable)]。"""
    out = []
    for a in ui_find.nodes(ui_find.dump()):
        text = a.get("text") or a.get("content-desc") or ""
        if not text:
            continue
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
        out.append((text, (x1, y1, x2, y2), a.get("clickable") == "true"))
    return out


def on_account_page() -> bool:
    return any(ACCOUNT_HINT in t for t, _, _ in labelled())


def open_from_title(tag: str) -> bool:
    vf.tap_tab("定时任务")
    hits = [n for n in labelled() if n[0] == "定时任务"]
    hits.sort(key=lambda n: n[1][1])
    x1, y1, x2, y2 = hits[0][1]
    before = vf._small_gray()
    vf.tap((x1 + x2) // 2, (y1 + y2) // 2, "定时任务页标题（进切换账号页）", wait=3.0)
    if vf._same_screen(before, vf._small_gray()) or not on_account_page():
        print("停：点标题没进账号页")
        return False
    time.sleep(1.0)
    vf.shot(f"acc_{tag}_1_title")
    vf.safe_back("退出账号页")
    time.sleep(1.5)
    vf.shot(f"acc_{tag}_2_after_back")
    return True


def open_from_header(tag: str) -> bool:
    """「我的」壁纸布局的头像卡：整张卡是一个 ImageView 节点（文字合并成一个标签），
    头像 60×60 在卡片左上（内边距 15,20）；下面的诗句行是另一个点击区（只换诗句），不碰。"""
    vf.go_mine(scroll_top=True)
    xml = ui_find.dump()
    best = None
    for a in ui_find.nodes(xml):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
        if a.get("class", "").endswith("ImageView") and 80 <= x1 <= 120 and 150 < y1 < 600 and x2 - x1 > 600:
            if best is None or y1 < best[1]:
                best = (x1, y1, x2, y2)
    if best is None:
        print("跳过头像卡入口：没找到头像卡节点")
        return False
    x1, y1, x2, y2 = best
    before = vf._small_gray()
    vf.tap(x1 + 50, y1 + 50, "我的页头像（进切换账号页）", wait=3.0)
    if vf._same_screen(before, vf._small_gray()) or not on_account_page():
        print("停：点头像没进账号页")
        return False
    time.sleep(1.0)
    vf.shot(f"acc_{tag}_3_header")
    vf.safe_back("退出账号页")
    time.sleep(1.5)
    vf.shot(f"acc_{tag}_4_after_back")
    return True


def main() -> None:
    tag = sys.argv[1] if len(sys.argv) > 1 else ""
    if tag not in START:
        sys.exit(__doc__)
    vf.ensure_app("开始")
    try:
        set_appearance(*START[tag])
        open_from_title(tag)
        if tag == "wallpaper":
            open_from_header(tag)
    finally:
        set_appearance("dark=on", "wallpaper=on")
        vf.tap_tab("定时任务", "回到定时任务页")
        print("已恢复：深色开、壁纸开、定时任务页")


if __name__ == "__main__":
    main()
