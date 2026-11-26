#!/usr/bin/env python3
"""Check a document's title and that its summary can be read on its own.

Usage: check-summary.py FILE [--text]

Rules are in doc-style.md "제목" and "요약은 그 안에서 완결한다". Reports:
  - the title (first h1): it must name the document's purpose, not shout a
    finding. A title ending in a statement (…다, …했음), with "!", a percentage
    or "N배" fails. A title whose last word is not a document type
    (분석 결과, 구현계획 …) is only a warning.
  - the summary section (a heading named Summary, 요약, 한 장 요약 or TL;DR):
    sentence count (3 to 6), paragraphs (1 to 2 sentences each, so the summary
    is not one wall of text), long sentences as a warning,
  - identifiers with digits (cam5, r12b, s19, ep2) that the summary itself
    does not explain, and other Latin words as a list to check by eye.

An identifier counts as explained when it is followed by "(" or written inside
parentheses, for example "의자 등받이 바로 뒤 카메라(cam5)". This only catches
the mechanical part; the cold-read check in doc-style.md catches the rest.

--text prints only the summary text, to hand to the cold-read check.
Exit 0 when nothing fails, 1 when something does, 2 when no summary is found.
"""
import html
import re
import sys

SUM_RE = re.compile(r"^\s*(?:\d+\s*[.)]?\s*)?(summary|요약|한 장 요약|tl;?dr)\b", re.I)
TOKEN_RE = re.compile(r"[A-Za-z][A-Za-z0-9_.+-]*[A-Za-z0-9]|[A-Za-z]")
MAX_SENTENCES = 6
MAX_PER_PARAGRAPH = 2
LONG_SENTENCE = 100
DOC_TYPES = ("결과", "분석", "검토", "계획", "구현계획", "설계", "설계안", "인수인계", "회고", "정리",
             "가이드", "명세", "보고서", "조사", "기록", "제안", "비교", "개요", "log", "Log")
SHOUT_RE = re.compile(r"(다|했음|됨|함|임)\.?\s*$|!|\d+(\.\d+)?\s*%|\d+(\.\d+)?\s*배")


def strip_tags(s):
    return html.unescape(re.sub(r"<[^>]+>", " ", s))


def title_of(raw, is_html):
    if is_html:
        m = re.search(r"(?is)<h1[^>]*>(.*?)</h1>", raw)
        if not m:
            return None
        first = re.split(r"(?i)<br\s*/?>", m.group(1))[0]
        return re.sub(r"\s+", " ", strip_tags(first)).strip()
    m = re.search(r"(?m)^#\s+(.+)$", raw)
    return m.group(1).strip() if m else None


def from_html(text):
    text = re.sub(r"(?is)<(script|style|svg)\b.*?</\1>", " ", text)
    parts = re.split(r"(?is)(<h[1-6][^>]*>.*?</h[1-6]>)", text)
    for i, part in enumerate(parts):
        m = re.match(r"(?is)<h([1-6])[^>]*>(.*?)</h\1>", part)
        if not m or not SUM_RE.match(strip_tags(m.group(2)).strip()):
            continue
        level, body = int(m.group(1)), []
        for nxt in parts[i + 1:]:
            h = re.match(r"(?is)<h([1-6])", nxt)
            if h and int(h.group(1)) <= level:
                break
            body.append(nxt)
        plain = re.sub(r"(?i)<(/p|/li|/div|/dd)[^>]*>", "\n\n", "".join(body))
        plain = re.sub(r"(?i)<br[^>]*>", "\n", plain)
        return strip_tags(plain)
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


def paragraphs(text):
    return [p for p in re.split(r"\n\s*\n", text) if sentences(p)]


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

    fail = False
    title = title_of(raw, is_html)
    if title is None:
        print("제목: 없음 (h1 이 없다)")
    elif SHOUT_RE.search(title):
        print(f"제목 실패: '{title}'. 발견을 외치지 말고 문서의 목적을 쓴다 (<대상> <문서 종류>)")
        fail = True
    elif not title.rstrip(" )").endswith(DOC_TYPES) and not re.search(r"\(.*\)\s*$", title):
        print(f"제목 확인: '{title}'. 끝이 문서 종류(분석 결과, 구현계획 …)가 아니다. 목적이 드러나는지 눈으로 본다")
    else:
        print(f"제목: '{title}'")

    sents = sentences(summary)
    paras = paragraphs(summary)
    dense = [p for p in paras if len(sentences(p)) > MAX_PER_PARAGRAPH]
    longs = [s for s in sents if len(s) > LONG_SENTENCE]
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
    print(f"문단 수: {len(paras)}, 문장이 {MAX_PER_PARAGRAPH}개를 넘는 문단 {len(dense)}개 (문단마다 1~{MAX_PER_PARAGRAPH}문장, 문단 사이는 빈 줄)")
    for p in dense:
        flat = " ".join(p.split())
        print(f"  덩어리 …{flat[:60]}…")
    for s in longs:
        print(f"  긴 문장({len(s)}자, 나눌 수 있는지 본다) …{s[:50]}…")
    print(f"숫자가 든 식별자 {len(ids)}개, 요약 안에서 설명 없음 {len(bad_ids)}개")
    for t, (ok, ctx) in ids.items():
        print(f"  {'ok  ' if ok else '설명?'} {t:<14} …{ctx}…")
    if words:
        print("영문 낱말(요약만 읽는 사람이 아는 말인지 눈으로 확인): " + ", ".join(words))
    fail = fail or bool(bad_ids) or len(sents) > MAX_SENTENCES or bool(dense)
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
