# -*- coding: utf-8 -*-
"""阶段 3 装机核对（release_19 起用）：按外观把改动到的页面逐个打开截图。全程只读：
只按文字 / 节点树点入口和「+」，进出页面，不点任何保存 / 提交 / 删除 / 运行 / 退出登录 / 开始备份 / 开始扫描。

用法（仓库根目录）：
    python -I -X utf8 tools/merge/verify_release19.py <外观标签>            # 跑全部页面
    python -I -X utf8 tools/merge/verify_release19.py <外观标签> only=mine,about
    python -I -X utf8 tools/merge/verify_release19.py probe                 # 只打印当前屏的可点节点（探索用）
    python -I -X utf8 tools/merge/verify_release19.py sheet <外观标签>      # 把某外观的截图拼成几张总览图
保险：
  - 每次点之前都确认前台是青龙客户端；
  - 入口一律按文字在节点树里找坐标，找不到就滚一下再找，四次找不到就跳过并记录；
  - 只在二级页上按返回（根页面按返回会退出 App）；
  - 带「退出登录」「清空」「删除」「开始备份」「开始扫描」「提交」「保存」字样的节点绝不点。"""

import io
import pathlib
import re
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ui_find  # noqa: E402
import verify_flow as vf  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8")
OUT = vf.OUT
# 绝不点的节点：整行就是这些词（动词按钮），或者带这些短语。按行判断——Flutter 会把一张卡片的文字
# 合并成一个节点（「任务名&#10;…&#10;运行」），里面有一行是「运行」就整张不点
NEVER_EXACT = ("运行", "停止", "删除", "保存", "提交", "启用", "禁用", "置顶", "取消置顶", "还原", "恢复", "清空", "卸载", "确认")
NEVER_PHRASE = ("退出登录", "清空", "开始备份", "开始扫描", "去登录", "并清空", "删除全部", "立即备份")
TOP_SAFE, BOTTOM_SAFE = 150, 2150  # 入口压在顶部标题栏 / 底部导航下面时点不到
SKIPPED: list[str] = []
ACCOUNT_HINT = "轻触账号以切换身份使用"  # 账号页（切换账号）顶部的提示文字


# ---------- 节点树 ----------

def all_nodes():
    """当前屏全部节点：[(text, desc, bounds, class, clickable, checkable, checked)]"""
    out = []
    for a in ui_find.nodes(ui_find.dump()):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
        out.append((a.get("text", ""), a.get("content-desc", ""), (x1, y1, x2, y2), a.get("class", ""),
                    a.get("clickable") == "true", a.get("checkable") == "true", a.get("checked") == "true"))
    return out


def label_of(n) -> str:
    return n[0] or n[1]


def forbidden(label: str) -> bool:
    lines = [l.strip() for l in re.split(r"&#10;|\n", label) if l.strip()]
    return any(l in NEVER_EXACT or any(k in l for k in NEVER_PHRASE) for l in lines)


def hit(bounds) -> bool:
    x1, y1, x2, y2 = bounds
    return TOP_SAFE < (y1 + y2) // 2 < BOTTOM_SAFE and x2 - x1 > 0


def center(bounds, tall: bool = False):
    x1, y1, x2, y2 = bounds
    # 高节点（图标 + 文字）点图标中心：图标和文字之间点不到
    return (x1 + x2) // 2, (y1 + (y2 - y1) // 4 if tall and y2 - y1 > 120 else (y1 + y2) // 2)


def shot(name: str) -> None:
    vf.shot(f"{LABEL}_{name}")


def changed(before) -> bool:
    return not vf._same_screen(before, vf._small_gray())


def to_root() -> None:
    """回到底部标签页：最多按四次返回（只在二级页上按）。"""
    for _ in range(4):
        vf.ensure_app("回根页面")
        if vf.on_root_page():
            return
        vf.safe_back("回根页面")
    sys.exit("停：按了四次返回还没回到底部标签页")


def find(needle: str, exact: bool = False):
    return [n for n in all_nodes() if (label_of(n) == needle if exact else needle in label_of(n))]


def scroll(down: bool, where: str) -> None:
    """down=True 看下面的内容（手指往上划）；起点放屏幕中部，不压到底部的按钮上。"""
    vf.ensure_app(where)
    if down:
        vf.adb("shell", "input", "swipe", "540", "1500", "540", "700", "450")
    else:
        vf.adb("shell", "input", "swipe", "540", "700", "540", "1900", "450")
    time.sleep(1.6)


def tap_node(n, where: str, wait: float = 2.6) -> None:
    label = label_of(n)
    if forbidden(label):
        sys.exit(f"停：{where} 要点的节点带禁点字样：{label!r}")
    vf.tap(*center(n[2], tall=True), where or f"点 {label}", wait=wait)


TAB_MARKERS = {"我的": ("仪表盘", "关于软件", "系统设置", "脚本管理"), "定时任务": ("运行中", "空闲中"), "环境变量": (), "配置文件": ()}


def ensure_tab(tab: str) -> None:
    """切到底部标签，并确认真的切过去了（页面里有该标签的标志性文字）；刚启动 / 动画中第一下可能不生效。"""
    markers = TAB_MARKERS.get(tab, ())
    for _ in range(3):
        vf.tap_tab(tab, where=f"底部 {tab}")
        if not markers or any(find(m) for m in markers):
            return
        time.sleep(1.0)
    print(f"  注意：点「{tab}」后没看到它的标志文字，继续试")


def open_entry(tab: str, needle: str, name: str, exact: bool = False) -> bool:
    """回根页面 → 切到 tab → 按文字找入口（必要时上下各滚两次）→ 点进去。点不进去就记一笔返回 False。"""
    to_root()
    ensure_tab(tab)
    for attempt in range(7):
        hits = find(needle, exact)
        vis = [n for n in hits if hit(n[2]) and not forbidden(label_of(n))]
        # 多个入口被合并成一个节点（如「仪表盘&#10;订阅管理&#10;…」）：按第几项横向算位置，每项点上半部分（图标）
        merged = [n for n in vis if len(re.split(r"&#10;|\n", label_of(n))) > 1]
        if merged and len(merged) == len(vis):
            n = merged[0]
            items = [l.strip() for l in re.split(r"&#10;|\n", label_of(n))]
            idx = next((i for i, l in enumerate(items) if (l == needle if exact else needle in l)), None)
            if idx is None or n[2][2] - n[2][0] < 600:
                vis = []
            else:
                x1, y1, x2, y2 = n[2]
                w = (x2 - x1) / len(items)
                before = vf._small_gray()
                vf.tap(int(x1 + w * (idx + 0.5)), int(y1 + (y2 - y1) * 0.35), f"{tab} 页合并入口第 {idx + 1} 项「{needle}」→ {name}", wait=3.0)
                if changed(before):
                    return True
                vis = []
        if vis:
            before = vf._small_gray()
            tap_node(vis[0], f"{tab} 页入口「{needle}」→ {name}", wait=3.0)
            if changed(before):
                return True
            time.sleep(1.5)
            if changed(before):
                return True
            print(f"  入口「{needle}」点了页面没变化，再试一次")
            continue
        # 不在可点区域：在节点树里但压在顶上就往回带；不在节点树里（「我的」记着上次的滚动位置，
        # 入口可能在上面也可能在下面）→ 前两次先往顶带，之后往下找
        if hits and hits[0][2][1] < TOP_SAFE:
            scroll(False, f"{tab} 页往回滚找「{needle}」")
        elif not hits and attempt < 2:
            scroll(False, f"{tab} 页先往顶带再找「{needle}」")
        else:
            scroll(True, f"{tab} 页往下滚找「{needle}」")
    SKIPPED.append(name)
    print(f"跳过 {name}：{tab} 页没找到入口「{needle}」")
    to_root()
    return False


def tap_text(needle: str, where: str, exact: bool = False, wait: float = 2.6, scroll_down: int = 2) -> bool:
    """在当前页按文字点一个东西（二级页里的入口 / 选项）。会往下找，找不到返回 False，不退出。"""
    for attempt in range(scroll_down + 1):
        hits = [n for n in find(needle, exact) if hit(n[2])]
        if hits:
            before = vf._small_gray()
            tap_node(hits[0], where, wait=wait)
            return changed(before) or True
        if attempt < scroll_down:
            scroll(True, f"往下找「{needle}」")
    print(f"  当前页没找到「{needle}」")
    return False


def tap_plus(name: str) -> bool:
    """点顶栏右侧的「+」（图标按钮没有文字）：取顶栏区域里最靠右的可点节点，且不带任何文字。"""
    cands = [n for n in all_nodes() if n[4] and n[2][1] < 330 and n[2][0] > 600 and not label_of(n) and n[2][2] - n[2][0] < 320]
    if not cands:
        print(f"  顶栏右侧没找到「+」")
        return False
    n = max(cands, key=lambda n: n[2][2])
    before = vf._small_gray()
    vf.tap(*center(n[2]), f"{name} 顶栏「+」", wait=3.0)
    if not changed(before):
        print(f"  点了「+」页面没变化")
        return False
    return True


# ---------- 每个页面：打开 → 截图 → 回根页面 ----------

def p_mine():
    to_root(); ensure_tab("我的"); shot("mine")


def p_textsize():
    if not open_entry("我的", "字体大小", "字号页"):
        return
    shot("textsize")
    tap_text("深色", "字号页 切到深色分段", exact=True, scroll_down=0) and shot("textsize_dark")
    if tap_text("主字体颜色", "字号页 打开取色器", scroll_down=0):
        shot("textsize_picker"); vf.safe_back("关取色器")
    to_root()


def p_about():
    if open_entry("我的", "关于软件", "关于页"):
        shot("about"); to_root()


def p_push():
    if open_entry("我的", "通知设置", "推送设置"):
        shot("push"); scroll(True, "推送设置往下"); shot("push_2"); to_root()


def p_passwd():
    if open_entry("我的", "修改密码", "修改密码"):
        shot("passwd"); to_root()


def p_sort():
    if open_entry("我的", "账号排序", "账号排序"):
        shot("sort"); to_root()


def p_maxacc():
    if open_entry("我的", "多账号数", "更新最大个数"):
        shot("maxacc"); to_root()


def p_jdck():
    if not open_entry("我的", "京东助手", "京东助手"):
        return
    shot("jdck")
    # 页面下半是京东的网页（会自己弹出登录框），不再往里点
    to_root()


def p_clientip():
    if open_entry("我的", "IP 与代理", "IP 与代理"):
        shot("clientip"); to_root()


def p_scan():
    if open_entry("我的", "扫描依赖", "扫描依赖"):
        shot("scan"); to_root()


def p_storage():
    if open_entry("我的", "存储清理", "存储清理"):
        shot("storage"); to_root()


def p_appset():
    if open_entry("我的", "APP功能介绍", "功能介绍"):
        shot("intro"); to_root()


def p_backup():
    if open_entry("我的", "文件备份", "文件备份"):
        shot("backup"); to_root()


def p_depset():
    if open_entry("我的", "依赖设置", "依赖设置"):
        shot("depset"); to_root()


def p_logs():
    for key, name in (("任务日志", "tasklog"), ("登录日志", "loginlog"), ("通知日志", "notifylog")):
        if open_entry("我的", key, name):
            shot(name); to_root()


def p_settings():
    if open_entry("我的", "系统设置", "系统设置"):
        shot("settings"); to_root()


def p_dashboard():
    if open_entry("我的", "仪表盘", "仪表盘"):
        shot("dashboard"); scroll(True, "仪表盘往下"); shot("dashboard_2"); scroll(True, "仪表盘往下"); shot("dashboard_3"); to_root()


def p_scripts():
    if not open_entry("我的", "脚本管理", "脚本页"):
        return
    shot("scripts")
    if tap_plus("脚本页"):
        shot("scripts_add_sheet")
        # 菜单是「新增文件 / 新增文件夹 / 取消」；「新增文件」那页有上传区 + 脚本目录卡 + 选择器弹层
        if tap_text("新增文件", "新增菜单 新增文件", exact=True, scroll_down=0):
            shot("script_upload")
            # 卡片上有两处「脚本目录」（卡片外的小标题 + 卡片里的副标题），按卡片里的值「根目录」点
            if tap_text("根目录", "新增文件页 打开脚本目录选择器", scroll_down=1):
                shot("selector_sheet"); vf.safe_back("关选择器")
        else:
            vf.safe_back("关新增菜单")
    to_root()


def p_config():
    to_root(); ensure_tab("配置文件"); shot("config")
    if tap_plus("配置文件页"):
        shot("config_add")
        if tap_text("选择目录", "新增配置页 打开目录选择器", scroll_down=0) or tap_text("目录", "新增配置页 打开目录选择器", scroll_down=0):
            shot("config_dir_sheet"); vf.safe_back("关目录选择器")
    to_root()


def p_env():
    to_root(); ensure_tab("环境变量"); shot("env")
    if tap_plus("环境变量页"):
        shot("env_add")
    to_root()


def p_tasks():
    to_root(); ensure_tab("定时任务"); shot("tasks")
    # 进第一个任务的详情（详情页里有「运行实例」「触发记录」）：卡片上有运行 / 停止胶囊按钮，
    # 只点整张卡片那个宽节点，而且标签里不能带禁点字样；找不到就不进
    cards = [n for n in all_nodes() if hit(n[2]) and n[4] and not forbidden(label_of(n)) and 330 < n[2][1] < 1200 and n[2][2] - n[2][0] > 800]
    if cards:
        before = vf._small_gray()
        tap_node(cards[0], "定时任务 第一张卡片", wait=3.0)
        if changed(before):
            shot("task_detail")
            for key, name in (("运行实例", "cron_instances"), ("触发记录", "cron_triggers")):
                if tap_text(key, f"任务详情 {key}", scroll_down=2):
                    shot(name); vf.safe_back(f"退出 {name}")
            to_root(); return
    print("  没进到任务详情")
    to_root()


def p_deps():
    if not open_entry("我的", "依赖管理", "依赖页"):
        return
    shot("deps")
    if tap_plus("依赖页"):
        shot("dep_add")
    to_root()


def p_subscribe():
    if not open_entry("我的", "订阅管理", "订阅页"):
        return
    shot("subscribe")
    if tap_plus("订阅页"):
        shot("subscribe_add")
    to_root()


def p_appkey():
    if not open_entry("我的", "应用设置", "应用管理"):
        return
    shot("appkey")
    if tap_plus("应用管理页"):
        shot("appkey_add")
    to_root()


def p_account():
    """账号页 + 添加账号的登录页。入口是定时任务页的标题（和 verify_account.py 一样）；
    账号页里只点「添加账号」，不碰任何退出登录 / 切换账号。"""
    to_root(); ensure_tab("定时任务")
    titles = [n for n in find("定时任务", exact=True) if n[2][3] < 330]
    if not titles:
        SKIPPED.append("account"); print("跳过 account：没找到定时任务页标题"); return
    before = vf._small_gray()
    vf.tap(*center(min(titles, key=lambda n: n[2][1])[2]), "定时任务页标题 → 账号页", wait=3.0)
    if not changed(before) or not any(ACCOUNT_HINT in label_of(n) for n in all_nodes()):
        SKIPPED.append("account"); print("跳过 account：点标题没进账号页"); to_root(); return
    shot("account")
    if tap_text("添加账号", "账号页 添加账号 → 登录页", scroll_down=2):
        shot("login_add")
        vf.safe_back("登录页返回")
        time.sleep(1.5)
    shot("account_back")
    to_root()


PAGES = {
    "mine": p_mine, "textsize": p_textsize, "about": p_about, "push": p_push, "passwd": p_passwd,
    "sort": p_sort, "maxacc": p_maxacc, "jdck": p_jdck, "clientip": p_clientip, "scan": p_scan,
    "storage": p_storage, "appset": p_appset, "backup": p_backup, "depset": p_depset, "logs": p_logs,
    "settings": p_settings, "dashboard": p_dashboard, "scripts": p_scripts, "config": p_config,
    "env": p_env, "tasks": p_tasks, "deps": p_deps, "subscribe": p_subscribe, "appkey": p_appkey,
    "account": p_account, "intro": p_appset,
}
DEFAULT_ORDER = ["mine", "textsize", "about", "push", "passwd", "sort", "maxacc", "jdck", "clientip", "scan",
                 "storage", "appset", "backup", "depset", "logs", "settings", "dashboard", "scripts", "config",
                 "env", "tasks", "deps", "subscribe", "appkey", "account"]


def probe():
    for n in all_nodes():
        text, desc, b = n[0], n[1], n[2]
        if text or desc or n[4] or n[5]:
            print(f"text={text!r} desc={desc!r} bounds={b} clickable={n[4]} checkable={n[5]} checked={n[6]} class={n[3]}")


def sheet(label: str):
    """把某外观的截图拼成总览图（每张 3 列，缩到 360 宽），方便一次看完。"""
    from PIL import Image, ImageDraw

    files = sorted(OUT.glob(f"{label}_*.png"))
    files = [f for f in files if "appearance_after_set" not in f.name]
    tiles = []
    for f in files:
        im = Image.open(f).convert("RGB")
        im = im.resize((400, int(im.height * 400 / im.width)))
        canvas = Image.new("RGB", (400, im.height + 26), "white")
        canvas.paste(im, (0, 26))
        ImageDraw.Draw(canvas).text((4, 6), f.stem, fill="black")
        tiles.append(canvas)
    per = 4
    for i in range(0, len(tiles), per):
        group = tiles[i:i + per]
        w = 400 * len(group) + 8 * (len(group) - 1)
        h = max(t.height for t in group)
        sheet_im = Image.new("RGB", (w, h), (40, 40, 40))
        x = 0
        for t in group:
            sheet_im.paste(t, (x, 0)); x += 408
        name = OUT / f"sheet_{label}_{i // per + 1}.png"
        sheet_im.save(name)
        print("总览", name.name, [t for t in range(i, min(i + per, len(tiles)))])


def main():
    global LABEL
    if sys.argv[1] == "probe":
        probe(); return
    if sys.argv[1] == "sheet":
        sheet(sys.argv[2]); return
    LABEL = sys.argv[1]
    pages = DEFAULT_ORDER
    if len(sys.argv) > 2 and sys.argv[2].startswith("only="):
        pages = sys.argv[2][5:].split(",")
    for key in pages:
        if key not in PAGES:
            sys.exit(f"不认识的页面：{key}")
        print(f"== {key}")
        try:
            PAGES[key]()
        except SystemExit as e:
            print(f"停：{key}：{e}")
            raise
    print("完成", LABEL, "跳过：", SKIPPED or "无")


if __name__ == "__main__":
    main()
