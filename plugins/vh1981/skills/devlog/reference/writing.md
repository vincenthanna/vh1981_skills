# Doc-writing rules — reference

Read this file once per session before writing or editing devlog docs — at
`create`, and before `update` Parts 1–3. SKILL.md carries routing and
active-project rules; `commands/*.md` carry per-command procedures; this file
carries the rules for doc content and structure.

## Investigation doc vs History entry — what goes where

- **Investigation doc** = *durable knowledge* about the system: how it works, what was found, why decisions were made. Re-readable months later as a reference. No chronological narration of the work session.
- **History entry** = *what happened this session*: commands run, commits made, problems hit — in chronological order. A disposable timeline.
- **Never duplicate**: if a fact lives in the investigation doc, the history entry only references it ("see `02_xxx.md` Finding 2"), and vice versa. Give the two files different titles — the same title is a signal of duplication.

| Output of the work | Goes to |
|--------------------|---------|
| Code analysis / tracing result (with `file:line` refs) | Investigation doc |
| Performance / measurement data (tables, metrics) | Investigation doc |
| Architecture decision + its rationale | Investigation doc: the decision in `Summary`, the rationale in `Findings`, follow-up actions in `Recommendations` |
| List of changed files + why each changed | History entry — `Changes` |
| Commands / tests / builds run, problems hit | History entry |
| Extended detail of an approach that was tried and NOT adopted | Investigation doc while the work is live; `reorg consolidate` later extracts it to `rejected/` and leaves the verdict + reason behind |
| Future work items | Both — but History keeps only a short pointer to the investigation doc's `Remaining / Next` |
| Ambiguous / both seem to apply | Default to History as the primary record; the investigation doc references it ("see `history/NN`"). This table decides where a work output is logged. Choosing the artifact type of a new top-level file (investigation, validation-report, report, external-draft) is a different question with its own default in `reference/layout.md` |

Do not print classification labels to the user — this table is an internal routing rule.

**Meta / housekeeping work** — devlog's own tidying (rename, README refresh, cross-ref fixes, `NN_` renumbering, splitting/merging docs) does NOT get a new investigation doc. Record it as one line in the history `Changes` section, and if relevant one line in an investigation doc's `Done` — except `reorg consolidate`, which records nothing in `history/` (`commands/reorg.md`). If investigation or implementation work is mixed in, record that normally too — the meta exemption applies only to pure tidying.

## Templates

At the step that creates a NEW file, **read the relevant template from this skill's directory first**:

- **Investigation doc** → `templates/investigation.md` — for `docs/devlog/<project>/NN_<topic>.md`
- **History entry** → `templates/history.md` — for `docs/devlog/<project>/history/NN_<topic>.md`

**Language**: render section *headers* in the project language (see "Language" under Output quality rules), but keep field *keys* (`Branch`, `Period`, `Summary`) in English for grep-ability across mixed-language devlogs.

## One topic per file — split triggers

Each `.md` covers one topic. **Hard triggers** (act — create a new file): the user explicitly asks to split, OR non-prose artifacts (measurement data, logs) are getting mixed into prose analysis. **Soft signals** (only *consider* splitting, not automatic): a section dwarfs the rest of the file, the same finding is being augmented across multiple updates, or a finding starts growing its own Risk/Data-Flow subsections. **Create exception**: the first file `01_<slug>.md` may stay a multi-finding overview. When a split actually happens, say so in the output (one line). Entry points: new project → `Granularity decision` (SKILL.md); one file growing too big → these split triggers; many related files → the subtopic-folder trigger below.

## Subtopic folders

Keep docs flat in the project root until investigation docs grow past roughly 5–6 AND at least 3 of them share a common topic-slug prefix (e.g. `clustering-eval`, `clustering-params`, `clustering-fps` → prefix `clustering`). Only then *consider* grouping those into a `<prefix>/` subtopic folder, and only if it clearly improves navigation. No preemptive foldering. When a folder is created or files are moved, say so in the output (one line).

Do not create template-outside root files (`PII-XXXX-pr-summary.md`, raw prompt dumps, etc.) — absorb that content into an investigation doc or follow the `NN_<topic>.md` naming.

## Cross-references

When a devlog doc references another devlog doc, use a single path form:

- Always a repo-relative full path: `docs/devlog/<project>/NN_<slug>.md` (history and subtopic paths likewise, e.g. `docs/devlog/<project>/history/NN_<slug>.md`).
- References outside devlog (memory files, repo source) — a repo-relative or absolute path plus a one-line note.
- Never put a ticket ID or commit SHA in a path component — it breaks on rename/squash.

This single form is what makes `reorg rename`, `reorg cleanup`, and `reorg consolidate` reliable. **Premise**: file moves and renames go through `reorg` — it auto-substitutes cross-references and shows the match list for approval. Avoid manual `mv` of devlog files.

## Writing rules

- **Topic slugs**: lowercase, hyphens, descriptive (e.g., `appsrc-scaling-analysis`, not `update-3`). For multi-phase work, slug the outcome/decision, not the journey. The h1 title follows a different rule: it names the doc's purpose as `<대상> <문서 종류>` (doc-style.md "제목") and leaves the outcome to the Summary. Project names follow the same rule — prefer the work's nature (`rtmp-stall-investigation`) over a bare JIRA ticket ID (`pii-2176`); a `<ticket>-<topic>` combination is fine.
- **Period field**: the first-to-last date this doc was *edited* — not the calendar span of the underlying work. Always update the end date to today when editing, using the resolved `Today` from the context header (never a remembered or guessed date). If the work's calendar span matters, record it separately in the body.
- **Read before writing**: Always read relevant source code before producing findings. Never guess.
- **Progress section is mandatory**: Every investigation doc must have a `Progress` section with `Done` and `Remaining / Next` subsections. Use priority tags: `[Critical]`, `[High]`, `[Medium]`, `[Low]`.
- **Date every entry you add** — so work in a period can be pulled out with `kb.py log --since <date> --until <date>`. Use the ISO date the work was done: the resolved `Today` for this session's work, or the actual day when recording earlier work (from git log or the conversation). Never guess a date, and never back-fill dates onto existing undated items.

  | Where | Form |
  |---|---|
  | `### Done` bullet | `- 2026-10-05: <what was done>` — one bullet per dated unit of work |
  | `### Remaining / Next` bullet | `- [High] <item> (added 2026-10-05)`; when it is completed, move it to Done as a new dated bullet |
  | new Finding heading | `### Finding 7: <title> (2026-10-05)` |
  | history `Changes` / `Decisions` / `Issues & Blockers` bullet | `- 2026-10-05: <change>` |

  The date leads the bullet (after the bullet marker) or ends the heading in parentheses — the extractor matches only those positions, so a date mentioned mid-sentence does not count as "work done that day".
- **Plain technical style and visuals by default**: follow `${CLAUDE_PLUGIN_ROOT}/guidelines/output-principles.md` §3 (style) and §4 (visuals) without being asked.
- **Things that run** (pipeline, architecture, algorithm, data flow, state change): a markdown doc cannot animate, so draw them as the cumulative mermaid series that output-principles.md §4 describes. When the reader needs the animation or a real chart, make an HTML report with `vh1981:techreport` and link it from the doc.
- **What to keep when editing**: devlogs are the exception in doc-style.md "하지 말 것". Dated `Progress` entries, dated history bullets and validation interpretations accumulate and are not deleted. `Summary` and `Recommendations` are rewritten so they say only what is true now. Other body text follows the general rule: fix or remove what later work invalidated, and record that as a dated `Done` bullet.

## Investigation depth levels

The depth of investigation should match the complexity of the topic and user's request:

### Quick
- Grep/glob for relevant files
- Read key files only (not exhaustive)
- Summary-level findings
- A diagram only when the finding is a flow or structure (one small mermaid block)

### Medium (default)
- Thorough file search across relevant directories
- Read all related files
- Detailed findings with tables and code references
- Data flow traces, drawn as a mermaid diagram
- Risk assessment if applicable

### Deep
- Exhaustive search across entire repo (and cross-repo if applicable)
- Read every related file completely
- Detailed calculations (memory, performance, scaling)
- Cross-reference with documentation and git history
- Mermaid diagrams for every flow and structure; a techreport HTML for charts and mechanisms
- Comprehensive risk matrix

### Output length
Match output length to investigation depth — but there is **no hard line-count cap**. If a doc runs long relative to its depth: move measurement data and logs into a `data/` directory, split off any genuinely separate topic (see split triggers), and otherwise compress. Never truncate to hit a number — relocate instead.

## Output quality rules

General style and visuals are not restated here: document structure and sentences follow `${CLAUDE_PLUGIN_ROOT}/guidelines/doc-style.md`, plain technical style and what to draw follow `${CLAUDE_PLUGIN_ROOT}/guidelines/output-principles.md`. The rules below are devlog-specific.

- **Self-contained Summary**: the `Summary` is read by people who know neither the project nor this session. Its length and paragraph form follow doc-style.md "요약은 그 안에서 완결한다". Before finishing `create` or an `update` that changed a Summary, check it with the scope in doc-style.md's check table: an investigation doc gets `${CLAUDE_PLUGIN_ROOT}/scripts/check-summary.py <doc>` and the cold-read subagent check; a history entry gets `check-summary.py` only, and an exit 1 caused only by identifiers may be ignored. Fix and re-check until the required checks pass.
- **Code references**: Always include `file:line` references so the reader can navigate to source.
- **Data flow**: draw pipelines and call chains as mermaid diagrams ("Things that run" above). Sentence rules and the ban on text-drawn trees and flows are in doc-style.md and output-principles.md §4.
- **Measurements**: put them in tables with their unit and spread (avg, min, max, percentile).
- **Recommendations**: end an investigation doc with a `Recommendations` section that lists the next actions in priority order. It is not a second summary: the conclusion lives in the top `Summary` (doc-style.md "구조").
- **Language**: a new project is written in Korean (doc-style.md "문장": 설명은 한국어 문장). An existing English project may keep English until it is reorganized; one project still uses one language. Section header *text* and prose go in the project language; field *keys* (`Branch`, `Period`, `Summary`), priority tags (`[Critical]` …), and code / `file:line` references stay in English.
