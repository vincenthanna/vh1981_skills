# Investigation Doc Template

Used by the `devlog` skill for files in `docs/devlog/<project>/NN_<topic-slug>.md`.
Copy the block below. Optional sections are marked — **omit the whole section
(header included) when it does not apply**; do not leave an empty "N/A" section.

- **Title**: name the doc's purpose as `<대상> <문서 종류>`, e.g. `낙상 영상
  chute22 미검출 분석 결과` (doc-style.md "제목"). No numbers, %, "N배", "!"
  or "~다" endings; the finding goes in the Summary. The slug follows a
  different rule (`reference/writing.md`).
- **Summary**: 3~6 sentences in all, so most of the five short paragraphs below get one sentence; one
  blank line between them, no bold labels. A reader new to this project must
  follow it without the body, so write identifiers (camera no., run ID,
  dataset, threshold) as their meaning (doc-style.md "요약은 그 안에서
  완결한다"). Do not leave comments inside the Summary: `check-summary.py`
  counts them as summary text.

```markdown
# <대상> <문서 종류>

- **Branch**: <branch-name>
- **Period**: <today> ~ <today>

## Summary
<1~2 sentences: what is being built or evaluated, and why>

<1~2 sentences: the problem>

<1~2 sentences: what was done>

<1~2 sentences: the current conclusion>

<1~2 sentences: the next step or the pending decision>

## Scope
- **Files examined**: <count>
- **Repos**: <list of repo paths if cross-repo>
- **Depth**: <quick | medium | deep>

## Findings

### <Finding 1 Title> (<YYYY-MM-DD>)
<Analysis content: tables, code references (file:line), data flows>

### <Finding 2 Title> (<YYYY-MM-DD>)
<Analysis content>

## Data Flow *(optional: omit this section entirely if N/A)*
<Trace how data moves through the system in a mermaid diagram. For anything
that runs, draw a cumulative series of 2~4 diagrams (output-principles.md §4)
and link a techreport HTML when animation is needed.>

## Risk Assessment *(optional: omit this section entirely if N/A)*
<Risk table with severity, probability, analysis>

| Risk | Severity | Probability | Analysis |
|------|----------|-------------|----------|

## Progress

### Done
- <YYYY-MM-DD>: <what was done: code change, analysis completed, decision made>

### Remaining / Next
- [High] <what remains> (added <YYYY-MM-DD>)
<!-- Dating rule: reference/writing.md "Date every entry you add". Progress
     entries accumulate; Summary and Recommendations say only what is true now
     (reference/writing.md "What to keep when editing"). -->

## Recommendations
<Next actions in priority order, each with why. Not a second summary: the
conclusion is already in Summary.>
<!-- Optional richer form, when it helps: a priority table
     (priority | item | why) and a constraints/caveats note. Plain prose is
     fine. -->

## References
- `<file:line>`: <description>
```
