# -*- coding: utf-8 -*-
"""从系统 accessibility 树里按文字找控件的真实坐标（Flutter 页面滚动位置不定，盲点坐标不可靠时用）。

用法：python -I -X utf8 ui_find.py <文字或 content-desc 的片段> [...]
    每个片段输出：text / content-desc / bounds / 中心点
原理：adb shell uiautomator dump 把当前界面导出成 XML（Flutter 会为 accessibility 服务生成语义节点）。"""

import re
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding="utf-8")
SERIAL = "ee054345"
REMOTE = "/sdcard/uidump.xml"


def dump(retries: int = 2) -> str:
    """导出当前界面的节点树。每次先删掉上一次的文件：导出失败时读回旧文件会把过期状态当成现状。"""
    last = ""
    for _ in range(retries + 1):
        subprocess.run(["adb", "-s", SERIAL, "shell", "rm", "-f", REMOTE], capture_output=True, timeout=15)
        subprocess.run(["adb", "-s", SERIAL, "shell", "uiautomator", "dump", REMOTE], capture_output=True, timeout=40)
        raw = subprocess.run(["adb", "-s", SERIAL, "shell", "cat", REMOTE], capture_output=True, timeout=30).stdout
        last = raw.decode("utf-8", "replace") if "<node" in raw.decode("utf-8", "replace") else ""
        if last:
            break
        time.sleep(1.0)
    return last


NODE = re.compile(r"<node ([^>]*)>")


def nodes(xml: str):
    for m in NODE.finditer(xml):
        attrs = dict(re.findall(r'([\w-]+)="([^"]*)"', m.group(1)))
        yield attrs


def find(xml: str, needle: str):
    out = []
    for a in nodes(xml):
        label = a.get("text", "") or a.get("content-desc", "")
        if needle in label or needle in a.get("content-desc", ""):
            x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
            out.append((a.get("text", ""), a.get("content-desc", ""), (x1, y1, x2, y2), a.get("class", ""), a.get("clickable", "")))
    return out


def main() -> None:
    xml = dump()
    if "<node" not in xml:
        sys.exit("停：没导出界面节点树")
    print("节点数", xml.count("<node"))
    for needle in sys.argv[1:]:
        hits = find(xml, needle)
        if not hits:
            print(f"[{needle}] 没找到")
        for text, desc, (x1, y1, x2, y2), cls, clickable in hits:
            print(f"[{needle}] text={text!r} desc={desc!r} 中心=({(x1 + x2) // 2},{(y1 + y2) // 2}) bounds=({x1},{y1},{x2},{y2}) clickable={clickable} class={cls}")


if __name__ == "__main__":
    main()
