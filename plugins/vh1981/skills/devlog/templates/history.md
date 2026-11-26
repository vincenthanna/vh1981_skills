# History Entry Template

Used by the `devlog` skill for files in `docs/devlog/<project>/history/NN_<topic-slug>.md`.
Copy the block below. Keep the history entry short — analysis tables and code
citations belong in the investigation doc, not here.

- **Title**: `<대상> <문서 종류>`, e.g. `KB 색인 화면 구조개선 작업 기록`
  (doc-style.md "제목"). Give it a different title from the investigation doc.
- **Summary**: 3~6 sentences in all, so most of the five short paragraphs below get one sentence; one blank
  line between them, no bold labels (doc-style.md "요약은 그 안에서
  완결한다"). History entries get `check-summary.py` only, and identifiers may
  stay as they are (doc-style.md check table).

```markdown
# <대상> <문서 종류>

- **Branch**: <branch-name or JIRA tag>
- **Period**: <today> ~ <today>

## Summary
<1~2 sentences: what is being built or evaluated, and why>

<1~2 sentences: the problem>

<1~2 sentences: what was done this session>

<1~2 sentences: the result>

<1~2 sentences: the next step>

## Changes
- <YYYY-MM-DD>: <modified file / what changed / why>
<!-- Every bullet in Changes, Decisions, Issues & Blockers starts with its date
     (reference/writing.md "Date every entry you add"). -->
<!-- Optional: a table (file | change | why) when several files changed.
     Free-form prose is fine for config / discussion / decision changes. -->

## Decisions
- <YYYY-MM-DD>: <decision and its rationale>

## Issues & Blockers
- <YYYY-MM-DD>: <problem or unresolved item>

## Next Steps
<Remaining work items>
```
