# Investigation Doc Template

Used by the `devlog` skill for files in `docs/devlog/<project>/NN_<topic-slug>.md`.
Copy the block below. Optional sections are marked — **omit the whole section
(header included) when it does not apply**; do not leave an empty "N/A" section.

```markdown
# <Descriptive Title>

- **Branch**: <branch-name>
- **Period**: <today> ~ <today>

## Summary
<3-6 sentences a reader new to this project can follow without the body: background (what is being built or evaluated), problem, what was done, result, next step. Explain every identifier (camera no., run ID, dataset, threshold) inside the summary — doc-style.md "요약은 그 안에서 완결한다".>

## Scope
- **Files examined**: <count>
- **Repos**: <list of repo paths if cross-repo>
- **Depth**: <quick | medium | deep>

## Findings

### <Finding 1 Title> (<YYYY-MM-DD>)
<Analysis content — tables, code references (file:line), data flows>

### <Finding 2 Title> (<YYYY-MM-DD>)
<Analysis content>

## Data Flow *(optional — omit this section entirely if N/A)*
<Trace how data moves through the system>

## Risk Assessment *(optional — omit this section entirely if N/A)*
<Risk table with severity, probability, analysis>

| Risk | Severity | Probability | Analysis |
|------|----------|-------------|----------|

## Progress

### Done
- <YYYY-MM-DD>: <what was done — code change, analysis completed, decision made>

### Remaining / Next
- [High] <what remains> (added <YYYY-MM-DD>)
<!-- Dating rule: reference/writing.md "Date every entry you add". -->

## Conclusion
<Design intent / problems found / recommendations with priority>
<!-- Optional richer form, when it helps: a one-line verdict, a priority table
     (priority | item | why), and a constraints/caveats note. Not required —
     plain prose is fine. -->

## References
- `<file:line>` — <description>
```
