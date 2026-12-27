# -*- coding: utf-8 -*-
"""阶段 3 取色收敛：按 token_table.py 生成外观令牌、校验、替换页面里的 `isCyber ? 甲 : 乙`。

用法（实验区根目录）：
  python -I -X utf8 tools/merge/apply_tokens.py --check    只读：逐处列出匹配情况、校验令牌取值、报告没覆盖的三目
  python -I -X utf8 tools/merge/apply_tokens.py --write    生成 lib/base/theme_tokens.dart、改 theme.dart、生成等价性测试
  python -I -X utf8 tools/merge/apply_tokens.py --apply    替换 lib 里能映射的三目（--check 通过后再跑）

两类三目：
  - `isCyber ? 甲 : 乙`：赛博 / 壁纸模式（没单独写时）取甲，浅色 / 白色取乙（token_table.py 的 PAIRS）；
  - `wallpaperMode ? 甲 : 乙`（阶段 2 批量替换留下的）：壁纸模式取甲，其它外观都取乙
    （token_table.py 里 wp(...) 登记的令牌，按「甲 | 乙」匹配，两分支相同的直接留乙）。"""
import collections
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import dart_scan as ds
import token_table as tt

MERGED = pathlib.Path(__file__).resolve().parents[2]
LIB = MERGED / "lib"
THEME = LIB / "base/theme.dart"
TOKENS_FILE = LIB / "base/theme_tokens.dart"
TEST_FILE = MERGED / "test/theme_tokens_test.dart"
MODE = [a for a in sys.argv[1:] if a in ("--check", "--write", "--apply")]

MATERIAL = {
    "white": "FFFFFFFF", "black": "FF000000", "transparent": "00000000", "blueGrey": "FF607D8B",
    "white54": "FFFFFF8A", "black45": "8A000000",
}


def load_consts() -> dict:
    src = (LIB / "base/app_colors.dart").read_text(encoding="utf-8")
    out = {}
    for cls in ("AppleColors", "CyberColors", "AppColors"):
        for m in re.finditer(rf"static const Color (\w+) = Color\(0x([0-9A-Fa-f]+)\);", src):
            out[f"{cls}.{m.group(1)}"] = m.group(2).upper()
    return out


CONST = load_consts()
REF_PATTERNS = [
    (r"ref\s*\.\s*(?:watch|read)\s*\(\s*themeProvider\s*\)\s*\.\s*themeColor\s*\.\s*(\w+)\(\)", r"c.\1()"),
    (r"ref\s*\.\s*(?:watch|read)\s*\(\s*themeProvider\s*\)\s*\.\s*primaryColor", "primaryColor"),
    (r"Theme\.of\(\s*context\s*,?\s*\)", "Theme.of(context)"),
    (r"(?:context\.themeColors|themeModel\.themeColor|theme\.themeColor)\s*\.\s*(\w+)\(\)", r"c.\1()"),
]
WP_COND = re.compile(r"(?<![\w.])wallpaperMode\s*\?")
# 这几个文件里的 wallpaperMode 是设计上保留的运行时出口（CyberColors 字色 getter、仓库地址、输入框圆角）
WP_SKIP = {"appearance.dart", "theme.dart", "theme_tokens.dart", "edition.dart", "app_colors.dart"}


def canon(expr: str) -> str:
    """操作数的规范形式：去掉 ref 取值写法和空白；单个常量折成颜色值。"""
    e = ds.unwrap(expr)
    for pat, rep in REF_PATTERNS:
        e = re.sub(pat, rep, e)
    e = re.sub(r"\bconst\s+", "", e)
    e = re.sub(r"\s+", "", e)
    e = re.sub(r",([\]\)])", r"\1", e)  # 列表 / 参数末尾的逗号
    if e == "CupertinoColors.white":
        e = "Colors.white"
    m = re.fullmatch(r"Color\(0x([0-9A-Fa-f]{8})\)", e)
    if m:
        return "#" + m.group(1).upper()
    if e in CONST:
        return "#" + CONST[e]
    if e.startswith("Colors.") and e[7:] in MATERIAL:
        return "#" + MATERIAL[e[7:]]
    return e


def key_of(a: str, b: str) -> str:
    return canon(a) + " | " + canon(b)


def wp_canon(expr: str) -> str:
    """wallpaperMode 三目操作数的规范形式：数字写法归一（0 / 0.0），_primaryColor 和主题主色同义。"""
    e = canon(expr)
    if e == "_primaryColor":
        return "primaryColor"
    if re.fullmatch(r"\d+(?:\.\d+)?", e):
        return repr(float(e))
    return e


def wp_key_of(a: str, b: str) -> str:
    return wp_canon(a) + " | " + wp_canon(b)


def table_key(k: str) -> str:
    a, b = k.split(" | ", 1)
    return canon(a) + " | " + canon(b)


LOOKUP = {table_key(k): v for k, v in tt.PAIRS.items()}
TOKEN_BY_NAME = {t["name"]: t for t in tt.TOKENS}
WP_LOOKUP = {wp_key_of(t["wallpaper"], t["light"]): ("token", t["name"]) for t in tt.TOKENS if t.get("wp")}


def iter_wp_ternaries(masked: str):
    """逐处产出 `wallpaperMode ? 甲 : 乙`：dict(cond0, cond1, a0, a1, b0, b1)，甲 = 壁纸分支。"""
    pos = 0
    while True:
        m = WP_COND.search(masked, pos)
        if not m:
            return
        a1 = ds.branch_end(masked, m.end())
        if a1 < len(masked) and masked[a1] == ":":
            b0 = a1 + 1
            yield dict(cond0=m.start(), cond1=m.end(), a0=m.end(), a1=a1, b0=b0, b1=ds.branch_end(masked, b0))
        pos = m.end()


def collect_sites():
    """逐文件找出 isCyber 三目和 wallpaperMode 三目：返回 [{rel, raw, masked, sites:[...]}]。
    site 的 a / b 是两段操作数原文；wp=True 的是 wallpaperMode 三目（a = 壁纸分支）。"""
    files = []
    for p in sorted(LIB.rglob("*.dart")):
        raw = p.read_bytes().decode("utf-8")
        if p.name in ("theme.dart", "theme_tokens.dart"):
            continue
        has_cyber = bool(re.search(r"\bisCyber\b", raw))
        if p.name in WP_SKIP and not has_cyber:
            continue
        if not has_cyber and not re.search(r"\bwallpaperMode\b", raw):
            continue
        masked = ds.mask_comments(raw)
        sites = []
        for s in ds.iter_cyber_ternaries(masked):
            a, b = masked[s["a0"] : s["a1"]], masked[s["b0"] : s["b1"]]
            if s["neg"]:
                a, b = b, a
            sites.append(dict(s, a=a, b=b, wp=False, line=masked.count("\n", 0, s["cond0"]) + 1))
        for s in iter_wp_ternaries(masked):
            a, b = masked[s["a0"] : s["a1"]], masked[s["b0"] : s["b1"]]
            sites.append(dict(s, a=a, b=b, wp=True, line=masked.count("\n", 0, s["cond0"]) + 1))
        files.append(dict(rel=p.relative_to(LIB).as_posix(), path=p, raw=raw, masked=masked, sites=sites))
    return files


def lookup_site(a: str, b: str, wp: bool = False):
    """返回 (kind, value) 或 None。"""
    if wp:
        ka, kb = wp_canon(a), wp_canon(b)
        if ka == kb:
            return ("trivial", "SELF_B")
        return WP_LOOKUP.get(ka + " | " + kb)
    hit = LOOKUP.get(key_of(a, b))
    if hit:
        return hit
    text = ds.norm(a) + " | " + ds.norm(b)
    for prefix, v in tt.PAIR_PREFIX.items():
        if text.startswith(prefix):
            return v
    return None


def access_expr(a: str, b: str) -> str:
    kind = "read" if re.search(r"ref\s*\.\s*read\(", a + b) else "watch"
    return f"ref.{kind}(themeProvider).themeColor"


def site_values(t: dict, token: str):
    """令牌在这处的 light / cyber 规范值（SITE 的从原文抄）。"""
    spec = TOKEN_BY_NAME[token]
    light, cyber = spec["light"], spec["cyber"]
    return light, cyber


# ------------------------------------------------------------------ --check
def check(files) -> bool:
    ok = True
    used = collections.Counter()
    unmatched = []
    checked = 0
    for f in files:
        for s in f["sites"]:
            a, b = ds.norm(s["a"]), ds.norm(s["b"])
            hit = lookup_site(s["a"], s["b"], s["wp"])
            if hit is None:
                unmatched.append((f["rel"], s["line"], a, b, s["wp"]))
                continue
            used[hit[1]] += 1
            kind, value = hit
            if kind != "token":
                continue
            spec = TOKEN_BY_NAME[value]
            if s["wp"]:
                checked += 1
                want = {"wallpaper": wp_canon(spec["wallpaper"]), "light": wp_canon(spec["light"])}
                got = {"wallpaper": wp_canon(a), "light": wp_canon(b)}
                bad = [col for col in ("wallpaper", "light") if want[col] != got[col]]
                if bad:
                    ok = False
                    print(f"✗ 取值对不上 {f['rel']}:{s['line']} → {value}")
                    for col in bad:
                        print(f"    {col}: 令牌={want[col][:100]}\n          原文={got[col][:100]}")
                continue
            light = spec["light"]
            cyber = spec["cyber"]
            if light == "SITE" or cyber == "SITE":
                continue
            checked += 1
            want = {"light": canon(light), "cyber": canon(cyber)}
            got = {"light": canon(b), "cyber": canon(a)}
            equal = {(n, col, canon(site), canon(tok)) for n, col, site, tok in tt.EQUIV_OK}
            bad = [col for col in ("light", "cyber") if want[col] != got[col] and (value, col, got[col], want[col]) not in equal]
            if bad:
                ok = False
                print(f"✗ 取值对不上 {f['rel']}:{s['line']} → {value}")
                for col in bad:
                    print(f"    {col}: 令牌={want[col][:100]}\n          原文={got[col][:100]}")
    unused = sorted({v[1] for k, v in tt.PAIRS.items() if used[v[1]] == 0} | {v[1] for v in tt.PAIR_PREFIX.values() if used[v[1]] == 0})
    total = sum(len(f["sites"]) for f in files)
    mapped = total - len(unmatched)
    n_wp = sum(1 for f in files for s in f["sites"] if s["wp"])
    print(f"\n三目共 {total} 处（其中 wallpaperMode {n_wp} 处）：能映射 {mapped} 处，没覆盖 {len(unmatched)} 处；取值校验 {checked} 处{'全部通过' if ok else '有不一致'}")
    if unused:
        print("映射表里没被用到的（键写错或已经不存在）：", ", ".join(unused))
    if unmatched:
        print("没覆盖的三目（前面带 wp 的是 wallpaperMode 三目）：")
        for rel, line, a, b, wp in unmatched:
            print(f"  {'wp ' if wp else '   '}{rel}:{line}  {a[:110]} | {b[:90]}")
    return ok and not unused


# ------------------------------------------------------------------ --write
def thunk(expr: str, indent: str) -> str:
    body = " ".join(expr.split())
    return f"{indent}(c) => {body}"


def render_token(t: dict, site_text: dict) -> str:
    light = site_text.get((t["name"], "light"), t["light"])
    cyber = site_text.get((t["name"], "cyber"), t["cyber"])
    white = t.get("white", light)
    wallpaper = t.get("wallpaper", cyber)
    typ = t.get("type", "Color")
    same = wallpaper == cyber
    ctor = "AppToken.sameWallpaper" if same else "AppToken"
    out = [f"  /// {t['doc']}", f"  static final AppToken<{typ}> {t['name']} = {ctor}("]
    out.append(thunk(light, "    light: ") + ",")
    out.append(thunk(white, "    white: ") + ",")
    out.append(thunk(cyber, "    cyber: ") + ("," if not same else ""))
    if not same:
        out.append(thunk(wallpaper, "    wallpaper: "))
    out.append("  );")
    return "\n".join(out)


def render_tokens_file() -> str:
    site_text = collect_site_text()
    out = [
        "part of 'theme.dart';",
        "",
        "/// 外观令牌（ADR-0009）：同一个角色在四种外观下的取值写在一处，页面只调用 `themeColor.xxx()`，",
        "/// 不在页面里判断外观。取值原则是「外观不变」：赛博 / 壁纸模式沿用原来 `isCyber ?` 的赛博分支，",
        "/// 浅色 / 白色沿用另一分支；壁纸模式和赛博不同的地方单独写 wallpaper，相同时用 [AppToken.sameWallpaper]。",
        "///",
        "/// 改令牌：只改这一处。加令牌：先在 tools/merge/token_table.py 登记（等价性测试由它生成）。",
        "class AppToken<T> {",
        "  const AppToken({required this.light, required this.white, required this.cyber, required this.wallpaper});",
        "",
        "  /// 壁纸模式和赛博取值相同时用这个",
        "  const AppToken.sameWallpaper({required this.light, required this.white, required this.cyber})",
        "      : wallpaper = cyber;",
        "",
        "  final T Function(ThemeColors c) light;",
        "  final T Function(ThemeColors c) white;",
        "  final T Function(ThemeColors c) cyber;",
        "  final T Function(ThemeColors c) wallpaper;",
        "}",
        "",
        "/// 全部外观令牌（按角色分组；带参数的见 [ThemeTokenX]）",
        "abstract final class AppTokens {",
    ]
    last_group = None
    for group, t in GROUP_ORDER:
        if group != last_group:
            out.append("")
            out.append(f"  // ---------- {group or '其他'} ----------")
            last_group = group
        out.append(render_token(t, site_text))
    out.append("}")
    out.append("")
    out.append("/// 页面取令牌的入口：`ref.watch(themeProvider).themeColor.xxx()`")
    out.append("extension ThemeTokenX on ThemeColors {")
    for _group, t in GROUP_ORDER:
        typ = t.get("type", "Color")
        out.append(f"  /// {t['doc']}")
        out.append(f"  {typ} {t['name']}() => resolve(AppTokens.{t['name']});")
    for t in tt.PARAM_TOKENS:
        out.append("")
        out.append(f"  /// {t['doc']}")
        out.append(f"  {t['rtype']} {t['name']}({t['params']}) => {t['body']};")
    out.append("}")
    return "\n".join(out) + "\n"


def collect_site_text():
    """SITE 的令牌：从第一处对应三目里抄原文（赛博分支 → cyber，非赛博分支 → light）。"""
    out = {}
    for f in collect_sites():
        for s in f["sites"]:
            hit = lookup_site(s["a"], s["b"])
            if hit and hit[0] == "token" and hit[1] in SITE_TOKENS and (hit[1], "cyber") not in out:
                a, b = " ".join(ds.norm(s["a"]).split()), " ".join(ds.norm(s["b"]).split())
                a, b = re.sub(r"\bconst\s+(?=\[)", "", a), re.sub(r"\bconst\s+(?=\[)", "", b)
                out[(hit[1], "cyber")] = a
                out[(hit[1], "light")] = b
    return out


SITE_TOKENS = {"searchCellShadows", "jdckCardShadows"}
GROUP_ORDER = []  # (分组标题, 令牌)，由 build_groups 生成


def build_groups():
    """按 token_table.py 里的分组注释排出 (分组标题, 令牌)。"""
    src = pathlib.Path(tt.__file__).read_text(encoding="utf-8")
    by_name = {t["name"]: t for t in tt.TOKENS}
    group = None
    for line in src.splitlines():
        m = re.match(r"\s*# -{3,} (.+?) -{3,}", line)
        if m:
            group = m.group(1).strip()
            continue
        m = re.match(r"\s*(?:dict|wp)\(name=\"(\w+)\"", line)
        if m and m.group(1) in by_name:
            GROUP_ORDER.append((group, by_name[m.group(1)]))
    assert [t["name"] for _g, t in GROUP_ORDER] == [t["name"] for t in tt.TOKENS], "令牌顺序和分组对不上"


def render_test() -> str:
    site_text = collect_site_text()
    cases = collections.defaultdict(list)
    for t in tt.TOKENS:
        vals = {
            "light": t["light"],
            "white": t.get("white", t["light"]),
            "cyber": t["cyber"],
            "wallpaper": t.get("wallpaper", t["cyber"]),
        }
        if any(v == "SITE" for v in vals.values()):
            continue
        lit = {k: literal(v) for k, v in vals.items()}
        if any(v is None for v in lit.values()):
            continue
        for k, v in lit.items():
            cases[k].append((t, v))
    out = [
        "// 由 tools/merge/apply_tokens.py --write 生成：外观令牌在四种外观下的取值等于旧三目对应分支的值。",
        "// 改令牌取值后重跑生成；「外观不变」靠这组用例把关。",
        "import 'package:material_ui/material_ui.dart';",
        "import 'package:flutter_test/flutter_test.dart';",
        "import 'package:qinglong_app/base/theme.dart';",
        "",
        "void main() {",
        "  group('外观令牌取值（与旧三目逐一对上）', () {",
    ]
    classes = {"light": "LightThemeColors", "white": "WhiteThemeColors", "cyber": "CyberThemeColors", "wallpaper": "WallpaperThemeColors"}
    for k, cls in classes.items():
        out.append(f"    test('{k}', () {{")
        out.append(f"      final ThemeColors c = {cls}();")
        for t, v in cases[k]:
            out.append(f"      expect(c.{t['name']}(), {v});")
        out.append("    });")
    out.append("  });")
    out.append("}")
    return "\n".join(out) + "\n"


def literal(expr: str):
    """常量令牌的 Dart 字面量（取值能折成颜色 / 数字时）。"""
    e = " ".join(expr.split())
    m = re.fullmatch(r"(?:const\s+)?Color\(0x([0-9A-Fa-f]{8})\)", e)
    if m:
        return f"const Color(0x{m.group(1).upper()})"
    name = canon(e)
    if name.startswith("#"):
        return f"const Color(0x{name[1:]})"
    if re.fullmatch(r"\d+(?:\.\d+)?", e):
        return e
    if e in ("null", "Clip.antiAlias", "Clip.none", "FontWeight.bold", "FontWeight.normal", "FontWeight.w600"):
        return e
    return None


def patch_theme(src: str) -> str:
    if "part 'theme_tokens.dart';" in src:
        return src
    # 1) part 指令
    last_import = list(re.finditer(r"^import '[^']+';\n", src, flags=re.M))[-1]
    src = src[: last_import.end()] + "\npart 'theme_tokens.dart';\n" + src[last_import.end() :]
    # 2) 抽象成员
    anchor = "abstract class ThemeColors {\n"
    assert src.count(anchor) == 1
    src = src.replace(
        anchor,
        anchor
        + "  /// 取外观令牌在当前外观下的值（[AppTokens]）；主题过渡动画期间按帧插值\n"
        + "  T resolve<T>(AppToken<T> token);\n\n"
        + "  /// 是否深色配色（赛博 / 壁纸模式）。只给带参数的令牌（theme_tokens.dart）用，页面不要拿它做判断\n"
        + "  bool get onDarkPalette;\n",
    )
    # 3) 各外观实现
    def add_members(src, header, members):
        i = src.index(header)
        j = src.index("\n}\n", i)
        return src[:j] + "\n" + members + src[j:]

    src = add_members(src, "class LightThemeColors extends ThemeColors {",
                      "\n  @override\n  T resolve<T>(AppToken<T> token) => token.light(this);\n\n  @override\n  bool get onDarkPalette => false;\n")
    src = add_members(src, "class WhiteThemeColors extends ThemeColors {",
                      "\n  @override\n  T resolve<T>(AppToken<T> token) => token.white(this);\n\n  @override\n  bool get onDarkPalette => false;\n")
    src = add_members(src, "class CyberThemeColors extends ThemeColors {",
                      "\n  @override\n  T resolve<T>(AppToken<T> token) => token.cyber(this);\n\n  @override\n  bool get onDarkPalette => true;\n")
    src = add_members(src, "class WallpaperThemeColors extends CyberThemeColors {",
                      "\n  @override\n  T resolve<T>(AppToken<T> token) => token.wallpaper(this);\n")
    src = add_members(src, "class _LerpThemeColors implements ThemeColors {",
                      "\n  @override\n  T resolve<T>(AppToken<T> token) {\n"
                      "    final T fromValue = from.resolve(token);\n"
                      "    if (T == Color) {\n      return Color.lerp(fromValue as Color, to.resolve(token) as Color, t) as T;\n    }\n"
                      "    return fromValue;\n  }\n\n"
                      "  @override\n  bool get onDarkPalette => from.onDarkPalette;\n")
    # 4) 删掉没人用的旧深色配色类
    i = src.index("class DartThemeColors extends ThemeColors {")
    k = i
    while k > 0 and src[src.rfind("\n", 0, k - 1) + 1 : k - 1].lstrip().startswith("///"):
        k = src.rfind("\n", 0, k - 1) + 1
    j = src.index("\n}\n", i) + 3
    src = src[:k] + src[j:].lstrip("\n")
    return src


def write(path: pathlib.Path, text: str) -> None:
    old = path.read_bytes() if path.exists() else None
    data = text.replace("\r\n", "\n").encode("utf-8")
    if old != data:
        path.write_bytes(data)
        print(f"写入 {path.relative_to(MERGED).as_posix()}（{text.count(chr(10))} 行）")


# ------------------------------------------------------------------ --apply
def apply(files) -> None:
    total = 0
    touched = []
    for f in files:
        text = f["raw"]
        edits = []
        for s in f["sites"]:
            hit = lookup_site(s["a"], s["b"], s["wp"])
            if hit is None:
                continue
            kind, value = hit
            if kind == "trivial":
                # SELF_B：两分支同值（如青色就是主色），非赛博分支原样保留
                new = " ".join(ds.norm(s["b"]).split()) if value == "SELF_B" else value
            elif s["wp"]:
                new = f"{wp_access(f, s)}.{value}()"
            else:
                new = f"{access_expr(s['a'], s['b'])}.{value}" + ("()" if kind == "token" else "")
            edits.append((s["cond0"], s["b1"], new, kind))
        if not edits:
            continue
        for start, end, new, _kind in sorted(edits, reverse=True):
            text = text[:start] + new + text[end:]
        text, removed = drop_unused_isCyber(text)
        total += len(edits)
        f["path"].write_bytes(text.encode("utf-8"))
        touched.append((f["rel"], len(edits), removed))
    print(f"替换 {total} 处，涉及 {len(touched)} 个文件：")
    for rel, n, removed in touched:
        print(f"  {rel}: {n} 处" + (f"，删掉 isCyber 局部变量 {removed} 处" if removed else ""))


def wp_access(f: dict, s: dict) -> str:
    """wallpaperMode 三目换成令牌时从哪里取 ThemeColors：有 ref 的组件用 ref，否则用 context.themeColors。"""
    has_ref = bool(re.search(r"\bWidgetRef\b|\bConsumerWidget\b|\bConsumerState\b", f["masked"]))
    if has_ref:
        return access_expr(s["a"], s["b"])
    return "context.themeColors"


def drop_unused_isCyber(text: str):
    masked = ds.mask_comments(text)
    if re.search(r"\bisCyber\b", masked):
        return text, 0
    removed = 0
    while True:
        masked = ds.mask_comments(text)
        m = re.search(r"^[ \t]*(?:final\s+)?(?:bool\s+)?isCyber\s*=", masked, flags=re.M)
        if not m:
            return text, removed
        start = m.start()
        end = masked.index(";", m.end()) + 1
        if masked[end : end + 1] == "\n":
            end += 1
        elif masked[end : end + 2] == "\r\n":
            end += 2
        text = text[:start] + text[end:]
        removed += 1


def main() -> None:
    build_groups()
    files = collect_sites()
    if "--check" in MODE or not MODE:
        check(files)
    if "--write" in MODE:
        write(TOKENS_FILE, render_tokens_file())
        write(THEME, patch_theme(THEME.read_bytes().decode("utf-8")))
        write(TEST_FILE, render_test())
    if "--apply" in MODE:
        apply(files)


if __name__ == "__main__":
    main()
