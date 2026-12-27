# -*- coding: utf-8 -*-
"""Dart 源码扫描的公用函数（给阶段 3 的取色收敛脚本用，只读）。

- mask_comments：把注释换成等长空格（下标与原文一一对应，字符串里的 // 不动）
- branch_end：三目分支的结束下标（会跳过分支里自己嵌套的三目）
- iter_cyber_ternaries：逐处找出 `isCyber ? 甲 : 乙`（含 `!isCyber` 和 `条件 && isCyber` 写法）"""
import re

# 只把 ( [ { 当括号：< > 不算（=> 箭头、比较运算符里的尖括号没有配对，算进去会提前「闭合」）
OPEN = "([{"
CLOSE = ")]}"
# 条件写成 `isCyber` / `!isCyber` / `widget.isCyber` / `某标识符 && isCyber`（只认 &&；标识符不含括号）。
# isCyber 和 ? 之间可能换行（dart format 会把 ? 放到下一行），所以用 \s*。
COND = re.compile(r"((?:[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*\s*&&\s+)*)(?:widget\.|this\.)?(!?)\s*\bisCyber\b\s*\?")


def skip_string(s: str, i: int) -> int:
    """s[i] 是引号，返回字符串结束后的下标。"""
    q = s[i]
    i += 1
    while i < len(s):
        if s[i] == "\\":
            i += 2
            continue
        if s[i] == q:
            return i + 1
        i += 1
    return i


def mask_comments(src: str) -> str:
    out = list(src)
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c in "\"'":
            i = skip_string(src, i)
        elif src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            for k in range(i, j):
                out[k] = " "
            i = j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            j = n if j < 0 else j + 2
            for k in range(i, j):
                if src[k] != "\n":
                    out[k] = " "
            i = j
        else:
            i += 1
    return "".join(out)


def branch_end(s: str, i: int, true_branch: bool = True) -> int:
    """从 i 开始读到分支结束：深度 0 上的逗号、分号、右括号，或不属于本分支的冒号。
    分支里自己嵌套的 `? :` 会配对掉，不算结束；?. ?? 这类写法跳过。true_branch 参数只为可读保留。"""
    depth = 0
    pending = 0
    while i < len(s):
        c = s[i]
        if c in "\"'":
            i = skip_string(s, i)
            continue
        if c in OPEN:
            depth += 1
        elif c in CLOSE:
            if depth == 0:
                return i
            depth -= 1
        elif depth == 0:
            if c in ",;":
                return i
            if c == "?":
                if s[i + 1 : i + 2] in (".", "?"):
                    i += 2
                    continue
                pending += 1
            elif c == ":":
                if s[i - 1] in ".?" or s[i + 1 : i + 2] == ":":
                    pass
                elif pending > 0:
                    pending -= 1
                else:
                    return i
        i += 1
    return i


def unwrap(expr: str) -> str:
    """去掉包住整个表达式的那层括号（只去一层确实配对的那层）。"""
    s = expr.strip()
    if not (s.startswith("(") and s.endswith(")")):
        return s
    depth = 0
    for i, c in enumerate(s):
        if c in OPEN:
            depth += 1
        elif c in CLOSE:
            depth -= 1
            if depth == 0:
                return s[1:-1].strip() if i == len(s) - 1 else s
    return s


def norm(expr: str) -> str:
    return re.sub(r"\s+", " ", unwrap(expr))


def compact(expr: str) -> str:
    return re.sub(r"\s+", "", unwrap(expr))


def match_close(s: str, i: int) -> int:
    """s[i] 是开括号，返回配对的闭括号下标；找不到返回 -1。"""
    depth = 0
    while i < len(s):
        c = s[i]
        if c in "\"'":
            i = skip_string(s, i)
            continue
        if c in OPEN:
            depth += 1
        elif c in CLOSE:
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def iter_cyber_ternaries(masked: str):
    """逐处产出 dict(cond0, cond1, prefix, neg, a0, a1, b0, b1)。
    prefix 是 `条件 && isCyber` 里 isCyber 前面的条件文本（没有则为空串）；只认 &&，遇到 || 的不产出。"""
    pos = 0
    while True:
        m = COND.search(masked, pos)
        if not m:
            return
        prefix = m.group(1).strip()
        if "||" in prefix:
            pos = m.end()
            continue
        i = m.end()
        a1 = branch_end(masked, i, True)
        if a1 >= len(masked) or masked[a1] != ":":
            pos = m.end()
            continue
        b0 = a1 + 1
        b1 = branch_end(masked, b0, False)
        if prefix:
            start = m.start(1)
        else:
            # 没有前缀时匹配可能从 isCyber 前面的空白开始，替换时把空白留着
            start = m.start()
            while masked[start].isspace():
                start += 1
        yield dict(cond0=start, cond1=m.end(), prefix=prefix,
                   neg=m.group(2) == "!", a0=i, a1=a1, b0=b0, b1=b1)
        pos = m.end()


def is_color(a: str, b: str) -> bool:
    hint = re.search(r"Color|Colors\.|CyberColors\.|AppleColors\.|themeColor\.|withValues|withOpacity|BoxShadow|TextStyle|Border", a + b)
    return bool(hint) and not re.search(r"\b(Icon|Text|Widget|Box|Card|Padding|Container|SizedBox)\(", a + b)
