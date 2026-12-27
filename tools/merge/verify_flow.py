# -*- coding: utf-8 -*-
"""阶段 3 装机核对：按外观跑一遍页面并截图（只读操作：只切换底部标签、进出页面、滑动露出按钮，不点任何操作按钮）。

用法（实验区根目录）：python -I -X utf8 tools/merge/verify_flow.py <外观标签> [pages...]
  pages 可选：mine dashboard scripts subscribe deps tasks env config swipe
保险：
  - 每次点之前都确认前台是青龙客户端（正式包名）；不是就停（不替用户点别的 App）。
  - 进「我的」页先滚回顶部；点入口前后各截一张图比对，页面没变就不按返回
    （根页上按返回会退出 App）。"""
import io
import pathlib
import re
import subprocess
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ui_find  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8")
SERIAL = "ee054345"
PKG = "com.qlapp.qinglong_app"
OUT = pathlib.Path(__file__).resolve().parents[3] / "docs" / "阶段3" / "verify"
OUT.mkdir(parents=True, exist_ok=True)

NAV = {"tasks": (180, 2262), "env": (420, 2262), "config": (660, 2262), "mine": (900, 2262)}
MINE_CARD = {"dashboard": (186, 510), "subscribe": (406, 510), "scripts": (636, 510), "deps": (844, 510)}


def adb(*args, timeout=30):
    return subprocess.run(["adb", "-s", SERIAL, *args], capture_output=True, timeout=timeout)


def foreground() -> str:
    return adb("shell", "dumpsys window | grep mCurrentFocus").stdout.decode("utf-8", "replace")


def ensure_app(where: str):
    fg = foreground()
    if PKG not in fg:
        sys.exit(f"停：{where} 之前前台不是青龙客户端：{fg.strip()[:160]}")


def tap(x, y, where="", wait=1.2):
    ensure_app(where or f"tap({x},{y})")
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(wait)


def back(where=""):
    """盲按返回。只确定当前是二级页时才用；拿不准一律走 [safe_back]。"""
    ensure_app(where or "back")
    adb("shell", "input", "keyevent", "KEYCODE_BACK")
    time.sleep(1.0)


# ---------- 按节点树确认后再操作（盲点坐标出过事：落到开关 / 退出登录上）----------

NAV_LABELS = ("定时任务", "环境变量", "配置文件", "我的")


def _nodes():
    """当前屏里带文字的节点：[(文字, (x1, y1, x2, y2))]。"""
    out = []
    for a in ui_find.nodes(ui_find.dump()):
        label = a.get("text") or a.get("content-desc") or ""
        if label:
            x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
            out.append((label, (x1, y1, x2, y2)))
    return out


def on_root_page(nodes=None) -> bool:
    """底部四个标签文字都在屏里 → 当前是底部标签页（根页面，按返回会退出 App）。"""
    nodes = _nodes() if nodes is None else nodes
    return all(
        any(label == tab and b[1] > 2000 for label, b in nodes)
        for tab in NAV_LABELS
    )


def tap_tab(tab: str, where: str = "", wait: float = 2.2) -> None:
    """点底部标签：先确认当前是底部标签页，再点标签文字的中心（不盲点固定坐标）。"""
    ensure_app(where or f"底部 {tab}")
    nodes = _nodes()
    if not on_root_page(nodes):
        sys.exit(f"停：{where or '点标签'} 当前不在底部标签页，不盲点「{tab}」")
    label, (x1, y1, x2, y2) = next(n for n in nodes if n[0] == tab and n[1][1] > 2000)
    tap((x1 + x2) // 2, (y1 + y2) // 2, where or f"底部 {tab}", wait=wait)


def safe_back(where="") -> None:
    """返回：只在二级页上按（屏里没有底部标签文字）；在根页面上会直接停。"""
    ensure_app(where or "返回")
    if on_root_page():
        sys.exit(f"停：{where or '返回'} 当前是底部标签页（根页面），按返回会退出 App，不按")
    back(where)


def scroll_up(where: str = "", times: int = 1, ms: int = 500) -> None:
    """把页面往上滚（看下面的内容）。起点放在屏幕中部，不压到底部的按钮 / 开关上。"""
    for _ in range(times):
        ensure_app(where or "往上滚")
        adb("shell", "input", "swipe", "540", "1400", "540", "300", str(ms))
        time.sleep(1.8)


def _small_gray():
    """当前屏幕的缩略灰度图，用来比对「页面有没有变」。"""
    from PIL import Image

    data = adb("exec-out", "screencap", "-p", timeout=30).stdout
    return Image.open(io.BytesIO(data)).convert("L").resize((270, 600))


def _same_screen(a, b) -> bool:
    from PIL import ImageChops, ImageStat

    return ImageStat.Stat(ImageChops.difference(a, b)).mean[0] < 1.5


def shot(name):
    data = adb("exec-out", "screencap", "-p", timeout=30).stdout
    if len(data) < 20000:
        sys.exit(f"停：截图 {name} 只有 {len(data)} 字节，屏幕可能是黑的")
    raw = OUT / f"{name}.png"
    raw.write_bytes(data)
    from PIL import Image

    im = Image.open(raw)
    im.resize((im.width // 2, im.height // 2)).save(raw)
    print("截图", name)


MINE_MARKERS = ("仪表盘", "关于软件", "系统设置")


def go_mine(scroll_top: bool = False):
    """进「我的」。要可靠点入口请用 ui_find.py 按文字取坐标；
    scroll_top=True 时再往下滑一下把页面往顶部带（头部有随滚动伸缩的动画，不保证归位）。
    点完标签要确认页面真的换过去了（页面里有「我的」页的标志性文字）：页面刚停下时第一下可能不生效。"""
    for _ in range(3):
        tap_tab("我的", wait=1.5)
        labels = " ".join(label for label, _ in _nodes())
        if any(m in labels for m in MINE_MARKERS):
            break
        time.sleep(1.0)
    else:
        sys.exit("停：点了三次「我的」都没切过去")
    if scroll_top:
        ensure_app("我的页滚回顶部")
        adb("shell", "input", "swipe", "540", "600", "540", "2000", "400")
        time.sleep(2.2)  # 等滚动动画完全停下再点入口


def main():
    label = sys.argv[1]
    pages = sys.argv[2:] or ["mine", "dashboard", "scripts", "subscribe", "deps", "tasks", "swipe", "env", "config"]
    for page in pages:
        if page in NAV and page != "mine":
            tap(*NAV[page], f"底部 {page}", wait=2.0)
            shot(f"{page}_{label}")
        elif page == "mine":
            go_mine()
            shot(f"mine_{label}")
        elif page in MINE_CARD:
            go_mine()
            before = _small_gray()
            for attempt in range(2):
                tap(*MINE_CARD[page], f"我的页 {page}", wait=3.0)
                if not _same_screen(before, _small_gray()):
                    break
                time.sleep(1.5)
            else:
                print(f"跳过 {page}：点了两次入口页面都没变化，不按返回")
                continue
            shot(f"{page}_{label}")
            back(f"退出 {page}")
        elif page == "swipe":
            tap(*NAV["tasks"], "底部 tasks", wait=2.0)
            ensure_app("滑动任务卡片")
            adb("shell", "input", "swipe", "980", "620", "420", "620", "350")
            time.sleep(1.2)
            shot(f"swipe_tasks_{label}")
            adb("shell", "input", "swipe", "420", "620", "1000", "620", "350")
            time.sleep(1.0)
        else:
            sys.exit(f"不认识的页面：{page}")
    print("完成", label)


if __name__ == "__main__":
    main()
