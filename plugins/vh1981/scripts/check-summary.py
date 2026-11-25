#!/usr/bin/env python3
"""Check that a document's summary can be read on its own.

Usage: check-summary.py FILE [--text]

Finds the summary section of a markdown or HTML document (a heading named
Summary, 요약, 한 장 요약 or TL;DR) and reports:
  - the sentence count (doc-style asks for 3 to 6),
  - identifiers with digits (cam5, r12b, s19, ep2) that the summary itself
    does not explain, and
  - other Latin words, as a list to check by eye.

An identifier counts as explained when it is followed by "(" or written inside
parentheses, for example "의자 등받이 바로 뒤 카메라(cam5)". This only catches
the mechanical part; the cold-read check in doc-style.md catches the rest.

--text prints only the summary text, to hand to the cold-read check.
Exit 0 when nothing is flagged, 1 when something is, 2 when no summary is found.
"""
import html
import re
import sys

SUM_RE = re.compile(r"^\s*(?:\d+\s*[.)]?\s*)?(summary|요약|한 장 요약|tl;?dr)\b", re.I)
TOKEN_RE = re.compile(r"[A-Za-z][A-Za-z0-9_.+-]*[A-Za-z0-9]|[A-Za-z]")
MAX_SENTENCES = 6


def from_html(text):
    text = re.sub(r"(?is)<(script|style|svg)\b.*?</\1>", " ", text)
    parts = re.split(r"(?is)(<h[1-6][^>]*>.*?</h[1-6]>)", text)
    for i, part in enumerate(parts):
        m = re.match(r"(?is)<h([1-6])[^>]*>(.*?)</h\1>", part)
        if not m or not SUM_RE.match(html.unescape(re.sub(r"<[^>]+>", "", m.group(2)))):
            continue
        level, body = int(m.group(1)), []
        for nxt in parts[i + 1:]:
            h = re.match(r"(?is)<h([1-6])", nxt)
            if h and int(h.group(1)) <= level:
                break
            body.append(nxt)
        plain = re.sub(r"(?i)<(br|/p|/li|/div)[^>]*>", "\n", "".join(body))
        return html.unescape(re.sub(r"<[^>]+>", " ", plain))
    return None


def from_markdown(text):
    lines, out, level = text.splitlines(), None, 0
    for line in lines:
        m = re.match(r"^(#{1,6})\s+(.*)", line)
        if out is None:
            if m and SUM_RE.match(m.group(2)):
                out, level = [], len(m.group(1))
            continue
        if m and len(m.group(1)) <= level:
            break
        out.append(line)
    return None if out is None else "\n".join(out)


def sentences(text):
    flat = re.sub(r"\s+", " ", re.sub(r"(?m)^\s*(?:[-*]|\d+\.)\s+", "", text)).strip()
    return [s for s in re.split(r"(?<=[.!?])\s+", flat) if len(s) > 3]


def explained(text, start, end):
    after = text[end:end + 1]
    before = text[:start].rstrip()[-1:]
    return after == "(" or (before == "(" and text[end:end + 1] in ")·,/ ")


def main():
    args = [a for a in sys.argv[1:] if a != "--text"]
    if len(args) != 1:
        print(__doc__.strip().splitlines()[2], file=sys.stderr)
        return 2
    raw = open(args[0], encoding="utf-8", errors="replace").read()
    is_html = args[0].endswith((".html", ".htm")) or raw.lstrip()[:15].lower().startswith("<!doctype html")
    summary = from_html(raw) if is_html else from_markdown(raw)
    if summary is None or not summary.strip():
        print("요약 절을 찾지 못했다 (제목: Summary, 요약, 한 장 요약, TL;DR)")
        return 2
    summary = re.sub(r"[ \t]+", " ", summary).strip()
    if "--text" in sys.argv:
        print(summary)
        return 0

    sents = sentences(summary)
    ids, words = {}, {}
    for m in TOKEN_RE.finditer(summary):
        tok = m.group(0)
        if len(tok) == 1:
            continue
        bucket = ids if re.search(r"\d", tok) else words
        if tok in bucket:
            continue
        ctx = summary[max(0, m.start() - 15):m.end() + 15].replace("\n", " ")
        bucket[tok] = (explained(summary, m.start(), m.end()), ctx)

    bad_ids = [t for t, (ok, _) in ids.items() if not ok]
    print(f"문장 수: {len(sents)} (기준 3~{MAX_SENTENCES})")
    print(f"숫자가 든 식별자 {len(ids)}개, 요약 안에서 설명 없음 {len(bad_ids)}개")
    for t, (ok, ctx) in ids.items():
        print(f"  {'ok  ' if ok else '설명?'} {t:<14} …{ctx}…")
    if words:
        print("영문 낱말(요약만 읽는 사람이 아는 말인지 눈으로 확인): " + ", ".join(words))
    return 1 if bad_ids or len(sents) > MAX_SENTENCES else 0


if __name__ == "__main__":
    sys.exit(main())
