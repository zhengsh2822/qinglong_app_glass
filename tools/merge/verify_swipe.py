# -*- coding: utf-8 -*-
"""滑动卡片装机核对：进列表页 → 截图 → 左滑第一张卡（露出 end 按钮）截图 → 合上
→ 右滑（start 按钮）截图 → 合上。只滑动、不点任何按钮、不点卡片。

用法（实验区根目录）：python -I -X utf8 tools/merge/verify_swipe.py <外观标签> [--list-only] <页面...>
  --list-only：只进页面截图、不滑动（用来量第一张卡的位置）
  页面：tasks env（底部标签）subscribe deps appkey logs（「我的」里的入口）accounts（点定时任务页标题进入）
入口怎么找：
  「我的」页有随滚动伸缩的头部，盲滑没法保证归位，所以入口一律用 ui_find.py 从系统
  accessibility 树里按文字取真实坐标；不在屏里就往下滚一屏再找。
保险：
  - 每次操作前确认前台是青龙客户端（verify_flow.ensure_app）。
  - 点入口前后比对截图，页面没变就不按返回。
  - 左右滑都从卡片内部起手、终点仍在卡片内部，避免变成点卡片。"""

import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ui_find  # noqa: E402
import verify_flow as vf  # noqa: E402

# 「我的」里入口的文字（accessibility 树的 content-desc）
LABEL = {
    "subscribe": "订阅管理",
    "deps": "依赖管理",
    "logs": "任务日志",
    "appkey": "应用设置",
}

# 第一张卡的中部（页面刚打开、未滚动），1080×2400。
# 壁纸模式和赛博 / 浅色的页面头部高度不同时写成 {"wallpaper": y, "theme": y}
ROW_Y = {
    "tasks": 620,
    "env": {"wallpaper": 650, "theme": 620},
    "subscribe": {"wallpaper": 760, "theme": 560},
    "deps": {"wallpaper": 650, "theme": 650},
    "appkey": {"wallpaper": 600, "theme": 600},
    "logs": {"wallpaper": 510, "theme": 510},
    "accounts": {"wallpaper": 600, "theme": 600},
}

# 底部标签页和标签文字的对应
TAB = {"tasks": "定时任务", "env": "环境变量"}

# 只有左滑按钮的页面
NO_START = {"appkey", "logs", "accounts", "deps"}


def row_y(page: str, layout: str) -> int:
    y = ROW_Y[page]
    return y[layout] if isinstance(y, dict) else y


def swipe(page: str, layout: str, x1: float, x2: float, where: str) -> None:
    vf.ensure_app(where)
    y = row_y(page, layout)
    vf.adb("shell", "input", "swipe", str(x1), str(y), str(x2), str(y), "300")
    time.sleep(1.3)


TOP_SAFE, BOTTOM_SAFE = 150, 2150


def entry_on_screen(text: str):
    """我的页入口现在的状态：(hit, 位置)。位置：ok 在屏里能点 / top 压在顶部标题栏下 /
    bottom 压在底部导航下 / none 不在屏里。「我的」页记着上次的滚动位置，入口可能正好在屏边上。"""
    hits = ui_find.find(ui_find.dump(), text)
    if not hits:
        return None, "none"
    x1, y1, x2, y2 = hits[0][2]
    if y2 <= TOP_SAFE:
        return hits[0], "top"
    if y1 < TOP_SAFE or y2 > BOTTOM_SAFE:
        return hits[0], "bottom"
    return hits[0], "ok"


def open_from_mine(page: str) -> bool:
    text = LABEL[page]
    vf.go_mine(scroll_top=False)
    for attempt in range(6):
        hit, where = entry_on_screen(text)
        if where == "top":
            # 入口在屏顶：手指往下滚，把页面往回带
            vf.ensure_app(f"我的页往回滚找 {page}")
            vf.adb("shell", "input", "swipe", "540", "700", "540", "1900", "500")
            time.sleep(1.8)
            continue
        if where in ("bottom", "none"):
            vf.scroll_up(f"我的页往下滚找 {page}")
            continue
        _, _, (x1, y1, x2, y2), _, _ = hit
        # 高节点（图标 + 文字）点图标中心：图标和文字之间点不到
        y = y1 + (y2 - y1) // 4 if y2 - y1 > 120 else (y1 + y2) // 2
        before = vf._small_gray()
        vf.tap((x1 + x2) // 2, y, f"我的页 {page}", wait=3.0)
        if not vf._same_screen(before, vf._small_gray()):
            return True
        print(f"{page}：点了入口（第 {attempt + 1} 次）页面没变化，重试")
        time.sleep(1.5)
    print(f"跳过 {page}：入口点不开，不按返回")
    return False


def open_accounts() -> bool:
    """切换账号页：点列表页标题进入（标题「定时任务」在底部标签的同名文字上方）。"""
    vf.tap_tab("定时任务")
    # 标题在底部标签的同名文字上方
    hits = ui_find.find(ui_find.dump(), "定时任务")
    if not hits:
        print("跳过 accounts：找不到标题")
        return False
    hits.sort(key=lambda h: h[2][1])
    x1, y1, x2, y2 = hits[0][2]
    before = vf._small_gray()
    vf.tap((x1 + x2) // 2, (y1 + y2) // 2, "定时任务页标题（进切换账号页）")
    if vf._same_screen(before, vf._small_gray()):
        print("跳过 accounts：点标题页面没变化，不按返回")
        return False
    return True


def check(page: str, layout: str, label: str, list_only: bool) -> None:
    """进页面、截图、（可选）滑动；返回原来的地方。"""
    opened = False
    if page in vf.NAV and page != "mine":
        vf.tap_tab(TAB[page])
    elif page in LABEL:
        if not open_from_mine(page):
            return
        opened = True
    elif page == "accounts":
        if not open_accounts():
            return
        opened = True
    else:
        sys.exit(f"不认识的页面：{page}")

    vf.shot(f"sw_{page}_list_{label}")
    if list_only:
        # 量第一张卡的位置：列出列表区（避开页头和底部导航）里带文字的节点
        import re

        for a in ui_find.nodes(ui_find.dump()):
            text = a.get("text") or a.get("content-desc") or ""
            x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
            if text and 350 < y1 and y2 < 2150 and x2 - x1 > 300:
                print(f"   {page} 节点 {text[:16]!r} y {y1}~{y2} 中部 {(y1 + y2) // 2}")
                break
    if not list_only:
        # 左滑：露出左滑按钮（编辑 / 删除这一组）
        swipe(page, layout, 1000, 260, f"{page} 左滑")
        vf.shot(f"sw_{page}_end_{label}")
        swipe(page, layout, 260, 1000, f"{page} 合上左滑")
        if page not in NO_START:
            # 右滑：露出右滑按钮（运行 / 日志 / 复制这一组）
            swipe(page, layout, 80, 820, f"{page} 右滑")
            vf.shot(f"sw_{page}_start_{label}")
            swipe(page, layout, 820, 80, f"{page} 合上右滑")
    if opened:
        vf.safe_back(f"退出 {page}")


def main() -> None:
    args = sys.argv[1:]
    list_only = "--list-only" in args
    args = [a for a in args if a != "--list-only"]
    if len(args) < 2:
        sys.exit(__doc__)
    label, pages = args[0], args[1:]
    layout = "wallpaper" if "wallpaper" in label else "theme"
    for page in pages:
        check(page, layout, label, list_only)
    print("完成", label, pages, "(只截图)" if list_only else "")


if __name__ == "__main__":
    main()
