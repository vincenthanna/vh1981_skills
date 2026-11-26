# Validation Templates

Used by the `devlog` skill's `run` and `compare` commands. Two templates: a Run
Manifest and a Comparison Report.

## Run Manifest Template

For `docs/devlog/<project>/runs/<condition-name>/manifest.md`.

````markdown
# <condition-name> 측정 기록

- **Project**: <project>
- **Condition**: <condition-name>   # same as the folder name; self-describing, immutable
- **Date(s)**: <start> ~ <end>
- **Target**: <machine / environment>
- **Repeated from**: <prior condition name if this is a re-run, else "(new)">

## Setup (machine-readable)

```yaml
# Free-form: list whatever defines this run's conditions. Keys are
# experiment-specific; there is NO fixed schema. Keep it parseable so a
# later comparison can check condition equality.
condition: <name>
baseline: <what this is compared against, if any>
# ... experiment-specific parameters ...
```

## Hypothesis

<1-3 lines: what this run is expected to show, and why it is being run now>

## Artifacts (paths relative to this directory)

- `metrics.md`: computed KPIs
- <raw data files: CSV, logs, etc.>
````

## Comparison Report Template

For `docs/devlog/<project>/comparisons/<title>.md`.

- **Title**: `<대상> <문서 종류>` (doc-style.md "제목"), e.g. `추론 지연 FPS
  조절 조건 비교 검토`. Condition names go in `Conditions included`, the
  verdict in the Summary.
- **Summary**: 3~6 sentences in short paragraphs (doc-style.md "요약은 그 안에서
  완결한다"). Rewrite it whenever new data changes the conclusion. The
  Interpretation section is the record of what was thought, when; its entries
  accumulate and are not deleted (doc-style.md "하지 말 것", devlog exception).

````markdown
# <측정 대상> 조건 비교 검토

- **Project**: <project>
- **First written**: <yyyy-mm-dd>
- **Last updated**: <yyyy-mm-dd>
- **Conditions included**: <canonical run-folder names>

## Summary
<1~2 sentences: what is compared, and why>

<1~2 sentences: the conclusion under the most recent data>

<1~2 sentences: the next step or the pending decision>

## Results

| Metric | <cond-a> | <cond-b> | ... | Δ |
|--------|----------|----------|-----|---|

## Interpretation (chronological)

### <cond-a> 대 <cond-b> (<yyyy-mm-dd>)
<interpretation>

### <cond-c> 추가 (<yyyy-mm-dd>)
<interpretation; state explicitly which earlier interpretation this supersedes>
````
