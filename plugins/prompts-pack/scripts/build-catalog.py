#!/usr/bin/env python3
"""Build CATALOG.md, the index that /search-prompt reads.

Usage: build-catalog.py [--check]

Run from anywhere. It scans this plugin (agents, commands, lib) and, when run
inside the repo checkout, the repo's prompts/ directory, then writes
CATALOG.md next to this plugin's .claude-plugin/. --check exits 1 when the
committed catalog is out of date instead of writing it.
"""
import re
import subprocess
import sys
from pathlib import Path

PLUGIN = Path(__file__).resolve().parent.parent
REPO = PLUGIN.parent.parent
OUT = PLUGIN / "CATALOG.md"


def describe(path):
    text = path.read_text(encoding="utf-8", errors="replace")
    fm = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if fm:
        m = re.search(r"^description:\s*(.+)$", fm.group(1), re.M)
        if m:
            return first_sentence(m.group(1))
        text = text[fm.end():]
    m = re.search(r"^>\s*\*\*(?:무엇|목적)\*\*:\s*(.+(?:\n>\s*(?!\*\*)[^\n]*\S[^\n]*)*)", text, re.M)
    if m:
        return first_sentence(re.sub(r"\n>\s*", " ", m.group(1)))
    m = re.search(r"^@\$\{CLAUDE_PLUGIN_ROOT\}/(\S+)", text, re.M)
    if m and (PLUGIN / m.group(1)).is_file():
        return describe(PLUGIN / m.group(1))
    title = re.search(r"^#\s+(.+)$", text, re.M)
    title = title.group(1).strip() if title else ""
    fenced = False
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("```"):
            fenced = not fenced
            continue
        if not fenced and (line and not line.startswith(("#", ">", "|", "-", "```", "<", "📦", "@", "$"))
                and re.search(r"[가-힣A-Za-z]{2}", line) and not line.endswith(":")):
            sent = first_sentence(line)
            return f"{title}: {sent}" if title and title not in sent else sent
    return title


def first_sentence(s):
    s = re.sub(r"\s+", " ", s.strip().strip('"'))
    m = re.match(r"(.+?[.!?。])(\s|$)", s)
    s = m.group(1) if m else s
    return s if len(s) <= 160 else s[:157] + "…"


def tracked(paths):
    """Keep only files git tracks, so untracked local notes never enter the catalog."""
    try:
        out = subprocess.run(["git", "-C", str(REPO), "ls-files", "-z"], capture_output=True, text=True, check=True).stdout
    except (OSError, subprocess.CalledProcessError):
        return list(paths)
    known = {REPO / f for f in out.split("\0") if f}
    return [p for p in paths if p in known]


def rows(paths, base, call=None):
    out = []
    for p in sorted(tracked(paths)):
        name = call(p) if call else f"`{p.relative_to(base)}`"
        out.append(f"| {name} | {describe(p).replace('|', '/')} |")
    return out


def build():
    lines = [
        "# prompts-pack 프롬프트 카탈로그",
        "",
        "`/search-prompt` 가 읽는 색인이다. `scripts/build-catalog.py` 가 만든다. 직접 고치지 말고 스크립트를 다시 돌린다.",
        "",
        "## Skills",
        "",
        "`/` 명령이나 subagent 로 바로 부를 수 있다.",
        "",
        "| 이름 | 설명 |",
        "|---|---|",
    ]
    lines += rows(PLUGIN.glob("commands/*.md"), PLUGIN, lambda p: f"`/prompts-pack:{p.stem}`")
    lines += rows(PLUGIN.glob("agents/*.md"), PLUGIN, lambda p: f"agent `prompts-pack:{p.stem}`")
    lines += [
        "",
        "## Templates",
        "",
        "복사하거나 `@` 로 붙여 쓰는 프롬프트다. 경로는 플러그인 루트(`${CLAUDE_PLUGIN_ROOT}`) 기준이다.",
        "",
        "| 경로 | 설명 |",
        "|---|---|",
    ]
    lines += rows(PLUGIN.glob("lib/**/*.md"), PLUGIN)
    prompts = REPO / "prompts"
    if prompts.is_dir():
        # prompts/agents, commands, prompt-composer-system are symlinks into this plugin; skip them.
        top = [p for p in prompts.rglob("*.md")
               if not (prompts / p.relative_to(prompts).parts[0]).is_symlink()
               and p.relative_to(prompts).parts[0] != "ai-reference"]
        lines += [
            "",
            "repo checkout 에만 있는 프롬프트다. 경로는 repo 루트 기준이고, 플러그인 설치본에는 없다.",
            "",
            "| 경로 | 설명 |",
            "|---|---|",
        ]
        lines += rows(top, REPO)
        ref = list((prompts / "ai-reference").rglob("*.md"))
        if ref:
            lines += [
                "",
                "## Archive",
                "",
                "참고용 원본 자료다. repo checkout 의 `prompts/ai-reference/` 에만 있다.",
                "",
                "| 경로 | 설명 |",
                "|---|---|",
            ]
            lines += rows(ref, REPO)
    return "\n".join(lines) + "\n"


def main():
    text = build()
    if "--check" in sys.argv:
        current = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
        if current != text:
            print("CATALOG.md 가 최신이 아니다. scripts/build-catalog.py 를 돌린다.")
            return 1
        return 0
    OUT.write_text(text, encoding="utf-8")
    print(f"{OUT}: {text.count(chr(10) + '| ') } 항목")
    return 0


if __name__ == "__main__":
    sys.exit(main())
