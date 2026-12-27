# -*- coding: utf-8 -*-
"""只读统计：`wallpaperMode ? 甲 : 乙` 三目（阶段 2 批量替换留下的外观分支），给页面收敛用。

用法（实验区根目录）：python -I -X utf8 tools/merge/wallpaper_ternaries.py [--all] [--files]
  默认只统计「取色类」三目（颜色 / 字体样式 / 投影 / 边框），按「壁纸分支 | 其它分支」归并，列出次数和文件；
  --all   连同外壳 / 行为类三目一起列（按文件列每一处的前 150 个字符）
  --files 只列每个文件的次数"""
import collections
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import dart_scan as ds  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8")
LIB = pathlib.Path(__file__).resolve().parents[2] / "lib"
ALL = "--all" in sys.argv
ONLY_FILES = "--files" in sys.argv
COND = re.compile(r"(?<![\w.])wallpaperMode\s*\?")


def iter_wp(masked: str):
    pos = 0
    while True:
        m = COND.search(masked, pos)
        if not m:
            return
        i = m.end()
        a1 = ds.branch_end(masked, i)
        if a1 >= len(masked) or masked[a1] != ":":
            pos = m.end()
            continue
        b0 = a1 + 1
        b1 = ds.branch_end(masked, b0)
        yield dict(cond0=m.start(), cond1=m.end(), a0=i, a1=a1, b0=b0, b1=b1)
        pos = m.end()


def canon(expr: str) -> str:
    e = ds.unwrap(expr)
    e = re.sub(r"ref\s*\.\s*(?:watch|read)\s*\(\s*themeProvider\s*\)\s*\.\s*themeColor\s*\.\s*(\w+)\(\)", r"tc.\1()", e)
    e = re.sub(r"ref\s*\.\s*(?:watch|read)\s*\(\s*themeProvider\s*\)\s*\.\s*primaryColor", "primary", e)
    e = re.sub(r"\bconst\s+", "", e)
    e = re.sub(r"\s+", "", e)
    e = re.sub(r",([\]\)])", r"\1", e)
    return e


def main() -> None:
    pairs = collections.OrderedDict()
    per_file = collections.Counter()
    rows = []
    total = colour = 0
    for p in sorted(LIB.rglob("*.dart")):
        if p.name in ("theme.dart", "theme_tokens.dart", "appearance.dart"):
            continue
        raw = p.read_bytes().decode("utf-8")
        if not re.search(r"\bwallpaperMode\b", raw):
            continue
        masked = ds.mask_comments(raw)
        rel = p.relative_to(LIB).as_posix()
        for s in iter_wp(masked):
            total += 1
            per_file[rel] += 1
            a = masked[s["a0"] : s["a1"]].strip()
            b = masked[s["b0"] : s["b1"]].strip()
            line = masked.count("\n", 0, s["cond0"]) + 1
            if ds.is_color(a, b):
                colour += 1
                k = canon(a) + " | " + canon(b)
                ent = pairs.setdefault(k, {"n": 0, "files": collections.Counter(), "ex": (a, b)})
                ent["n"] += 1
                ent["files"][rel] += 1
            rows.append((rel, line, a, b))

    print(f"wallpaperMode 三目共 {total} 处；取色类 {colour} 处，不同的操作数对 {len(pairs)} 组；分布在 {len(per_file)} 个文件")
    if ONLY_FILES:
        for rel, n in per_file.most_common():
            print(f"  {n:3d}  {rel}")
        return
    print("\n次数  文件数  壁纸分支 | 其它分支")
    for k, ent in sorted(pairs.items(), key=lambda kv: -kv[1]["n"]):
        files = ",".join(sorted(ent["files"]))
        print(f"{ent['n']:3d}   {len(ent['files']):2d}    {k[:150]}")
        print(f"           ↳ {files[:140]}")
    if ALL:
        print("\n---- 非取色类（外壳 / 行为）----")
        for rel, line, a, b in rows:
            if not ds.is_color(a, b):
                print(f"{rel}:{line}  {ds.norm(a)[:70]}  ||  {ds.norm(b)[:70]}")


if __name__ == "__main__":
    main()
