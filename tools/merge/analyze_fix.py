# -*- coding: utf-8 -*-
"""按 flutter analyze 的结果做机械清理（阶段 3 取色收敛后用）：
  - 没再用到的局部变量 isCyber：删掉声明语句
  - 没再用到的 import：删掉那一行
其它问题只列出来，交给人改。

用法（实验区根目录）：python -I -X utf8 tools/merge/analyze_fix.py"""
import os
import pathlib
import re
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")
MERGED = pathlib.Path(__file__).resolve().parents[2]
FLUTTER = r"F:\flutter_3.50.3\flutter\bin\flutter.bat"
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import dart_scan as ds


def analyze():
    env = dict(os.environ, FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn", PUB_HOSTED_URL="https://pub.flutter-io.cn")
    r = subprocess.run(["cmd", "/c", FLUTTER, "analyze"], cwd=MERGED, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace")
    issues = []
    for ln in r.stdout.splitlines():
        parts = [x.strip() for x in ln.strip().split(" - ")]
        if len(parts) == 4 and parts[0] in ("error", "warning", "info"):
            loc = parts[2].split(":")
            issues.append(dict(sev=parts[0], msg=parts[1], path=MERGED / loc[0].replace("\\", "/"), line=int(loc[1]), col=int(loc[2]) if len(loc) > 2 else 1, code=parts[3]))
    return issues, r.stdout.strip().splitlines()[-1:][0]


DECL = re.compile(r"^[ \t]*(?:final\s+)?(?:bool\s+)?isCyber\s*=")


def delete_statement(path, line):
    """删掉 line 行（1 起）所在的 isCyber 声明语句：从声明起到分号（跳过字符串里的分号）。"""
    raw = path.read_bytes().decode("utf-8")
    masked = ds.mask_comments(raw)
    start = len("".join(raw.splitlines(keepends=True)[: line - 1]))
    # 行号可能因为前面的删除略有出入：在本行和下一行里找声明
    for s in (start, start + 1, start + 2):
        if DECL.match(masked[s:]) or DECL.match(masked[masked.find("\n", s) + 1 :]):
            start = s if DECL.match(masked[s:]) else masked.find("\n", s) + 1
            break
    else:
        raise SystemExit(f"{path.name}:{line} 不是 isCyber 声明，不动：{masked[start:start + 60]!r}")
    end = masked.index(";", start) + 1
    if masked[end : end + 1] == "\n":
        end += 1
    path.write_bytes((raw[:start] + raw[end:]).encode("utf-8"))


def delete_line(path, line):
    raw = path.read_bytes().decode("utf-8")
    lines = raw.split("\n")
    # 行号可能因为前面的删除略有出入：在本行和下一行里找 import
    for k in (line - 1, line):
        if k < len(lines) and lines[k].lstrip().startswith("import "):
            del lines[k]
            path.write_bytes("\n".join(lines).encode("utf-8"))
            return
    raise SystemExit(f"{path.name}:{line} 不是 import，不动：{lines[line - 1][:80]!r}")


def main():
    for rnd in range(4):
        issues, summary = analyze()
        fixes = [i for i in issues if i["sev"] != "error"]
        todo = []
        for i in fixes:
            if i["code"] == "unused_local_variable" and "'isCyber'" in i["msg"]:
                todo.append((delete_statement, i))
            elif i["code"] in ("unused_import", "unnecessary_import"):
                todo.append((delete_line, i))
        if not todo:
            break
        for fn, i in sorted(todo, key=lambda x: -x[1]["line"]):
            fn(i["path"], i["line"])
            print(f"清理 {i['code']}: {i['path'].relative_to(MERGED).as_posix()}:{i['line']}")
    issues, summary = analyze()
    print(f"\n{summary}")
    for i in issues:
        print(f"  [{i['sev']} {i['code']}] {i['path'].relative_to(MERGED).as_posix()}:{i['line']}  {i['msg'][:150]}")


if __name__ == "__main__":
    main()
