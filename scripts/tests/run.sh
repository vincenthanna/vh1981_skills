#!/bin/sh
# Regression tests for the devlog status line, its installer, the SessionStart
# hooks (status line self-repair, default guideline injection) and the prompt hook.
#
#   ./scripts/tests/run.sh
#
# Every case here corresponds to a bug that actually shipped or a contract the
# hook depends on. Run on both Linux and macOS: the two worst bugs so far were
# BSD-vs-GNU differences that pass on one platform and fail on the other.
set -u

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
STATUSLINE="$ROOT/plugins/vh1981/scripts/statusline.sh"
INSTALLER="$ROOT/scripts/install-statusline.sh"
CHECKER="$ROOT/plugins/vh1981/scripts/check-statusline.sh"
INJECTOR="$ROOT/plugins/vh1981/scripts/inject-guidelines.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
ESC=$(printf '\033')
FAILED=0
COUNT=0

pass() { COUNT=$((COUNT + 1)); printf 'ok   %s\n' "$1"; }
fail() { COUNT=$((COUNT + 1)); FAILED=1; printf 'FAIL %s\n       %s\n' "$1" "$2"; }

assert_contains() {
  case "$3" in
    *"$2"*) pass "$1" ;;
    *) fail "$1" "expected to contain [$2], got [$3]" ;;
  esac
}
assert_not_contains() {
  case "$3" in
    *"$2"*) fail "$1" "expected NOT to contain [$2], got [$3]" ;;
    *) pass "$1" ;;
  esac
}
assert_eq() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "want [$2], got [$3]"; fi; }

# Resolve a real binary without tripping over shell functions or aliases.
resolve() { env -i PATH=/usr/bin:/bin:/usr/local/bin:/opt/homebrew/bin which "$1" 2>/dev/null; }

# A PATH holding only the listed tools, used to simulate machines without jq
# or python3.
mkbin() {
  d=$1; shift
  mkdir -p "$d"
  for b in "$@"; do
    p=$(resolve "$b") || continue
    [ -n "$p" ] && ln -sf "$p" "$d/$b"
  done
}

render() { printf '%s' "$1" | env "PATH=$2" /bin/sh "$STATUSLINE" 2>&1 | sed "s/${ESC}\[[0-9;]*m//g"; }
payload() { printf '{"transcript_path":"%s","workspace":{"current_dir":"%s"},"model":{"display_name":"M"}}' "$1" "$2"; }

# ---------------------------------------------------------------- fixtures
REPO="$TMP/repo"
mkdir -p "$REPO/docs/devlog"
# A branch name only resolves once there is a commit; an empty repo reports HEAD.
( cd "$REPO" && git init -q . && git symbolic-ref HEAD refs/heads/main &&
  git -c user.email=t@example.com -c user.name=t commit -q --allow-empty -m init ) >/dev/null 2>&1
printf 'hinted' > "$REPO/docs/devlog/.active"

TRANSCRIPT="$TMP/transcript.jsonl"
cat > "$TRANSCRIPT" <<'EOF'
{"m":"SKILL.md excerpt: the marker is `[devlog/active: <project>]`"}
{"m":"result [devlog/active: first-project]"}
{"m":"result [devlog/active: winner]"}
EOF

# One line carrying two markers — this is what broke `grep -m1 -o`.
TWO_ON_ONE="$TMP/two-on-one.jsonl"
printf '%s\n' '{"m":"[devlog/active: alpha] then [devlog/active: beta]"}' > "$TWO_ON_ONE"

BIN_FULL=$PATH
mkbin "$TMP/bin_nojq" cat grep sed head tail tr basename dirname git
mkbin "$TMP/bin_none" cat grep sed head tail tr basename dirname git
PY=$(resolve python3)
[ -n "$PY" ] && ln -sf "$PY" "$TMP/bin_nojq/python3"

# GNU coreutils has no `tail -r`; reject it the way GNU does.
mkbin "$TMP/bin_gnutail" cat grep sed head tr basename dirname git jq python3
# shellcheck disable=SC2016  # deliberate literal: this is a printf format string
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = "-r" ] && { echo "tail: invalid option -- r" >&2; exit 1; }; done\nexec %s "$@"\n' "$(resolve tail)" > "$TMP/bin_gnutail/tail"
chmod +x "$TMP/bin_gnutail/tail"

echo "# statusline.sh"

out=$(render "$(payload "$TRANSCRIPT" "$REPO")" "$BIN_FULL")
assert_contains "transcript marker wins over .active" "📓 winner" "$out"
assert_not_contains "no ~ prefix when the marker resolved it" "📓 ~" "$out"
assert_contains "branch is shown" "⎇ main" "$out"
assert_contains "model is shown" "M" "$out"

assert_not_contains "SKILL.md <project> placeholder never matches" "<project>" "$out"
assert_not_contains "earlier marker loses to the later one" "first-project" "$out"

out=$(render "$(payload "" "$REPO")" "$BIN_FULL")
assert_contains ".active fallback is marked with ~" "📓 ~hinted" "$out"

rm -f "$REPO/docs/devlog/.active"
out=$(render "$(payload "" "$REPO")" "$BIN_FULL")
assert_contains "no marker and no .active renders a dash" "📓 -" "$out"
printf 'hinted' > "$REPO/docs/devlog/.active"

# Regression: BSD-only `tail -r` made this fall back to .active on Linux.
out=$(render "$(payload "$TRANSCRIPT" "$REPO")" "$TMP/bin_gnutail")
assert_contains "resolves the marker without 'tail -r'" "📓 winner" "$out"

# Regression: `grep -m1 -o` printed every match on the first matching line,
# producing a multi-line status bar.
out=$(render "$(payload "$TWO_ON_ONE" "$REPO")" "$BIN_FULL")
assert_eq "two markers on one line still render one line" "1" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"

out=$(render "$(payload "$TRANSCRIPT" "$REPO")" "$TMP/bin_nojq")
assert_contains "works without jq (python3 fallback)" "📓 winner" "$out"

out=$(render "$(payload "$TRANSCRIPT" "$REPO")" "$TMP/bin_none")
assert_contains "works without jq and python3 (sed fallback)" "📓 winner" "$out"

out=$(render "$(payload "" "$TMP")" "$BIN_FULL")
assert_not_contains "no branch segment outside a git repo" "⎇" "$out"

echo
echo "# install-statusline.sh"

FRESH="$TMP/cfg_fresh"
mkdir -p "$FRESH"
out=$(CLAUDE_DIR="$FRESH" /bin/sh "$INSTALLER" 2>&1)
assert_eq "fresh install succeeds" "0" "$?"
assert_contains "fresh install smoke-tests the result" "smoke test OK" "$out"
if [ -x "$FRESH/statusline.sh" ]; then pass "installed script is executable"
else fail "installed script is executable" "not executable"; fi

EXIST="$TMP/cfg_exist"
mkdir -p "$EXIST"
cat > "$EXIST/settings.json" <<'EOF'
{ "model": "opus", "permissions": { "allow": ["WebSearch"] },
  "statusLine": { "type": "command", "command": "/bin/sh '/orca/hijack.sh'" } }
EOF
CLAUDE_DIR="$EXIST" /bin/sh "$INSTALLER" >/dev/null 2>&1
keys=$(python3 -c "import json;print(','.join(sorted(json.load(open('$EXIST/settings.json')))))" 2>/dev/null)
assert_eq "installer preserves other settings keys" "model,permissions,statusLine" "$keys"
cmd=$(python3 -c "import json;print(json.load(open('$EXIST/settings.json'))['statusLine']['command'])" 2>/dev/null)
assert_eq "installer takes over a hijacked statusLine" "/bin/sh '$EXIST/statusline.sh'" "$cmd"

CLAUDE_DIR="$EXIST" /bin/sh "$INSTALLER" >/dev/null 2>&1
assert_eq "installer is idempotent" "0" "$?"

QUOTE="$TMP/cfg_it's"
mkdir -p "$QUOTE"
CLAUDE_DIR="$QUOTE" /bin/sh "$INSTALLER" >/dev/null 2>&1
assert_eq "installer refuses a path containing a quote" "1" "$?"
if [ -f "$QUOTE/settings.json" ]; then fail "refused install writes nothing" "settings.json was created"
else pass "refused install writes nothing"; fi

echo
echo "# check-statusline.sh (SessionStart self-repair)"

run_check() { printf '{}' | env "CLAUDE_PLUGIN_ROOT=$ROOT/plugins/vh1981" "CLAUDE_CONFIG_DIR=$1" ${2:+VH1981_STATUSLINE_AUTOREPAIR=$2} /bin/sh "$CHECKER" 2>&1; }

HOOKCFG="$TMP/cfg_hook"
mkdir -p "$HOOKCFG"
printf '{"model":"opus"}\n' > "$HOOKCFG/settings.json"

out=$(run_check "$HOOKCFG")
assert_contains "repairs a machine that never installed the script" "상태줄을 고쳤습니다" "$out"
if [ -f "$HOOKCFG/statusline.sh" ]; then pass "hook installs the script"
else fail "hook installs the script" "missing"; fi
cmd=$(python3 -c "import json;print(json.load(open('$HOOKCFG/settings.json'))['statusLine']['command'])" 2>/dev/null)
assert_eq "hook points settings at the installed script" "/bin/sh '$HOOKCFG/statusline.sh'" "$cmd"
assert_eq "hook preserves unrelated keys" "opus" "$(python3 -c "import json;print(json.load(open('$HOOKCFG/settings.json'))['model'])" 2>/dev/null)"

out=$(run_check "$HOOKCFG")
assert_eq "hook is silent when nothing needs repair" "" "$out"

python3 - "$HOOKCFG/settings.json" <<'PY'
import json,sys
p=sys.argv[1]; d=json.load(open(p))
d['statusLine']={'type':'command','command':"/bin/sh '/orca/claude-statusline.sh'"}
json.dump(d, open(p,'w'), indent=2)
PY
out=$(run_check "$HOOKCFG")
assert_contains "hook takes statusLine back after orca hijacks it" "상태줄을 고쳤습니다" "$out"
cmd=$(python3 -c "import json;print(json.load(open('$HOOKCFG/settings.json'))['statusLine']['command'])" 2>/dev/null)
assert_eq "statusLine points back at our script" "/bin/sh '$HOOKCFG/statusline.sh'" "$cmd"

rm -f "$HOOKCFG/statusline.sh"
out=$(run_check "$HOOKCFG" 0)
assert_eq "VH1981_STATUSLINE_AUTOREPAIR=0 disables repair" "" "$out"
if [ -f "$HOOKCFG/statusline.sh" ]; then fail "opt-out really skips the copy" "script was reinstalled"
else pass "opt-out really skips the copy"; fi

out=$(printf '{}' | env "CLAUDE_PLUGIN_ROOT=/nonexistent" "CLAUDE_CONFIG_DIR=$HOOKCFG" /bin/sh "$CHECKER" 2>&1)
assert_eq "hook exits 0 when the plugin root is missing" "0" "$?"
assert_eq "hook stays quiet when the plugin root is missing" "" "$out"

echo
echo "# inject-guidelines.sh (SessionStart default guidelines)"

run_inject() { printf '{}' | env "CLAUDE_PLUGIN_ROOT=$1" ${2:+VH1981_GUIDELINES=$2} /bin/sh "$INJECTOR" 2>&1; }

out=$(run_inject "$ROOT/plugins/vh1981")
assert_contains "injects the guideline title" "# vh1981 기본 가이드라인" "$out"
assert_contains "points doc-style at this install's absolute path" "$ROOT/plugins/vh1981/guidelines/doc-style.md" "$out"
assert_not_contains "no placeholder survives substitution" "{{GUIDELINES_DIR}}" "$out"
# Every on-demand file core.md points at must ship with the plugin.
refs=$(printf '%s\n' "$out" | grep -o 'guidelines/[A-Za-z0-9._-]*\.md' | sort -u)
missing=""
for r in $refs; do
  [ -f "$ROOT/plugins/vh1981/$r" ] || missing="$missing $r"
done
assert_eq "every guideline file it names exists" "" "$missing"
assert_contains "names the ml-training guideline" "guidelines/ml-training.md" "$refs"
assert_contains "names the shell-pitfalls guideline" "guidelines/shell-pitfalls.md" "$refs"
assert_contains "names the mcp-connectors guideline" "guidelines/mcp-connectors.md" "$refs"
assert_contains "names the output-principles guideline" "guidelines/output-principles.md" "$refs"
# Every vh1981 skill core.md sends work to must ship with the plugin.
skills=$(printf '%s\n' "$out" | grep -o 'vh1981:[a-z0-9-]*' | sed 's/^vh1981://' | sort -u)
missing=""
for s in $skills; do
  [ -f "$ROOT/plugins/vh1981/skills/$s/SKILL.md" ] || missing="$missing $s"
done
assert_eq "every vh1981 skill it names exists" "" "$missing"
assert_contains "names the state-machines skill" "state-machines" "$skills"

# Large hook output is moved to a file and only a preview reaches the context.
# Bytes over-count Korean text, so this is stricter than a character limit.
size=$(printf '%s' "$out" | wc -c | tr -d ' ')
if [ "$size" -lt 10000 ]; then pass "injected text stays under 10000 bytes ($size)"
else fail "injected text stays under 10000 bytes" "got $size"; fi

# sed replacement metacharacters in the install path must come through literally.
ODD="$TMP/plug&in|dir"
mkdir -p "$ODD/guidelines"
cp "$ROOT/plugins/vh1981/guidelines/core.md" "$ODD/guidelines/"
out=$(run_inject "$ODD")
assert_contains "install path with & and | is substituted literally" "$ODD/guidelines/doc-style.md" "$out"

out=$(run_inject "$ROOT/plugins/vh1981" 0)
assert_eq "VH1981_GUIDELINES=0 disables injection" "" "$out"

out=$(run_inject /nonexistent)
assert_eq "injector exits 0 when the plugin root is missing" "0" "$?"
assert_eq "injector stays quiet when the plugin root is missing" "" "$out"

echo
echo "# prompt-hook.py (UserPromptSubmit re-injection guard and prompt log)"

PH="$TMP/ph"
HOOK="$ROOT/plugins/vh1981/scripts/prompt-hook.py"
hook() { env "VH1981_STATE_DIR=$PH/state" "VH1981_PROMPT_LOG_DIR=$PH/log" "CLAUDE_PLUGIN_ROOT=$ROOT/plugins/vh1981" "$@" python3 "$HOOK" 2>&1; }
up() { sid=$1; prompt=$2; shift 2; printf '{"session_id":"%s","hook_event_name":"UserPromptSubmit","cwd":"%s","prompt":"%s"}' "$sid" "$PH/repo/sub" "$prompt" | hook "$@"; }
# A checkout the hook reads without git: HEAD and the devlog hint, from a subdirectory.
mkdir -p "$PH/repo/.git" "$PH/repo/sub" "$PH/repo/docs/devlog"
printf 'ref: refs/heads/feat/x\n' > "$PH/repo/.git/HEAD"
printf 'proj' > "$PH/repo/docs/devlog/.active"

# Regression: a SessionStart run cancelled by its 10 s timeout left the session without guidelines.
out=$(up s1 hello)
assert_contains "re-injects when the session has no marker" '"additionalContext": "# vh1981 기본 가이드라인' "$out"
assert_contains "tells the user it re-injected" '"systemMessage"' "$out"
assert_eq "re-injects only once per session" "" "$(up s1 again)"

printf '{"session_id":"s2","source":"startup"}' | env "VH1981_STATE_DIR=$PH/state" "CLAUDE_PLUGIN_ROOT=$ROOT/plugins/vh1981" /bin/sh "$INJECTOR" >/dev/null
if [ -f "$PH/state/injected/s2" ]; then pass "SessionStart injection marks the session"
else fail "SessionStart injection marks the session" "missing $PH/state/injected/s2"; fi
assert_eq "a marked session is not re-injected" "" "$(up s2 hi)"
printf '{"session_id":"s2","hook_event_name":"PreCompact"}' | hook >/dev/null
assert_contains "PreCompact clears the marker so a failed compact injection is caught" "additionalContext" "$(up s2 hi)"

assert_eq "VH1981_GUIDELINES=0 disables re-injection" "" "$(up s3 hi VH1981_GUIDELINES=0)"
out=$(up ../x hi; echo "rc=$?")
assert_eq "a malformed session id is ignored" "rc=0" "$out"
assert_eq "a malformed session id writes no marker" "" "$(ls "$PH/state" | grep -v '^injected$')"

up s4 'key sk-abcdefghijklmnopqrstuv password=hunter2 max_tokens=5' >/dev/null
log=$(cat "$PH"/log/*/*.jsonl)
assert_contains "logs the prompt with its session, repo, branch and devlog" '"session_id": "s1", "cwd": "'"$PH/repo/sub"'", "repo": "repo", "branch": "feat/x", "devlog": "proj"' "$log"
assert_contains "logs a plain prompt verbatim" '"prompt": "hello"' "$log"
assert_not_contains "masks an API key" "sk-abcdefghijklmnopqrstuv" "$log"
assert_not_contains "masks a password value" "hunter2" "$log"
assert_contains "keeps the masked key name and ordinary words" "password=[SECRET] max_tokens=5" "$log"
before=$(cat "$PH"/log/*/*.jsonl | wc -l)
up s5 hi VH1981_PROMPT_LOG=0 >/dev/null
assert_eq "VH1981_PROMPT_LOG=0 disables the log" "$before" "$(cat "$PH"/log/*/*.jsonl | wc -l)"
assert_eq "the log is private" "600" "$(stat -c %a "$PH"/log/*/*.jsonl 2>/dev/null || stat -f %Lp "$PH"/log/*/*.jsonl)"

out=$(printf 'not json' | hook; echo "rc=$?")
assert_eq "non-JSON input exits 0 quietly" "rc=0" "$out"

echo
echo "# sessions.py (session list for restoring tmux windows)"

SS="$TMP/ss"
SESS="$ROOT/plugins/vh1981/scripts/sessions.py"
mkdir -p "$SS/repo/.git/info" "$SS/repo/sub"
printf 'ref: refs/heads/main\n' > "$SS/repo/.git/HEAD"
{
  printf '%s\n' '{"type":"user","message":{"role":"user","content":"old request"}}'
  printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"text","text":"Fixed the index. Tests pass."}]}}'
  printf '%s\n' '{"type":"user","message":{"content":[{"type":"tool_result","content":"x"}]}}'
  printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"text","text":"Deployed too."}]}}'
} > "$SS/t.jsonl"
sh_() { env -u TMUX -u TMUX_PANE "VH1981_STATE_DIR=$SS/state" VH1981_SUMMARY_LLM=off CLAUDE_CODE_ENTRYPOINT=cli "$@" python3 "$SESS" hook 2>&1; }
ev() { python3 -c 'import json,sys;print(json.dumps({"session_id":sys.argv[1],"hook_event_name":sys.argv[2],"cwd":sys.argv[3],"transcript_path":sys.argv[4],"permission_mode":"acceptEdits","reason":sys.argv[5],"prompt":sys.argv[6]}))' "$1" "$2" "$SS/repo/sub" "$SS/t.jsonl" "${3:-}" "${4:-}"; }
ev s1 SessionStart | sh_
ev s1 UserPromptSubmit "" 'deploy it token=hunter2' | sh_
out=$(ev s1 Stop | sh_; echo "rc=$?")
assert_eq "the hook prints nothing and exits 0" "rc=0" "$out"
md=$(cat "$SS/repo/.claude/sessions.md" 2>&1)
assert_contains "the list lives at the repo top, not the session's subdirectory" "# Claude 세션 목록" "$md"
assert_contains "the list names the session and its branch" "branch \`main\`" "$md"
assert_contains "without an LLM the summary is the last request" "요청: deploy it token=[SECRET]" "$md"
assert_contains "and the first sentence of the last reply" "결과: Fixed the index." "$md"
assert_not_contains "requests are masked" "hunter2" "$(cat "$SS/repo/.claude/sessions/s1.json")"
assert_contains "the list has a restore line" "&& claude " "$md"
assert_contains "the restore line resumes this session" "--resume s1\`" "$md"
assert_contains "session files are kept out of git" "/.claude/sessions/" "$(cat "$SS/repo/.git/info/exclude")"
out=$(python3 -c "import importlib.util as u;s=u.spec_from_file_location('s','$SESS');m=u.module_from_spec(s);s.loader.exec_module(m);print(m.restore_argv({'session_id':'n','argv':['--model','opus','-r','old','--dangerously-skip-permissions','fix bug','-c']}))")
assert_eq "restore keeps claude's flags and drops the old session and prompt" "['claude', '--model', 'opus', '--dangerously-skip-permissions', '--resume', 'n']" "$out"
out=$(python3 -c "import importlib.util as u;s=u.spec_from_file_location('s','$SESS');m=u.module_from_spec(s);s.loader.exec_module(m);print(m.restore_argv({'session_id':'n','permission_mode':'acceptEdits'}))")
assert_eq "restore carries the permission mode" "['claude', '--permission-mode', 'acceptEdits', '--resume', 'n']" "$out"

ev s2 Stop | sh_
# When the tests run inside Claude Code the hook finds that claude; make s1 a dead session.
python3 - "$SS/repo/.claude/sessions/s1.json" "$SS/repo/.claude/sessions/s2.json" <<'PY'
import json, os, sys
r = json.load(open(sys.argv[1]))
for k in ("pid", "pid_start", "argv"):
    r.pop(k, None)
json.dump(r, open(sys.argv[1], "w"))
r = json.load(open(sys.argv[2]))
st = open("/proc/%d/stat" % os.getppid()).read()
r.update(pid=os.getppid(), pid_start=int(st[st.rindex(")") + 2:].split()[19]))
json.dump(r, open(sys.argv[2], "w"))
PY
if [ -d /proc/self ]; then
  out=$(env -u TMUX python3 "$SESS" restore "$SS/repo" --dry-run 2>&1)
  assert_contains "restore --dry-run shows the command for a dead session" "claude-restore:+ sub  <-  cd $SS/repo/sub && claude --permission-mode acceptEdits --resume s1" "$out"
  assert_contains "restore skips a session that is still running" "건너뜀 s2" "$out"
  out=$(env -u TMUX python3 "$SESS" restore "$SS/repo" --dry-run --only s2,nomatch 2>&1)
  assert_not_contains "restore --only picks sessions by id prefix" "resume s1" "$out"
  out=$(cd "$SS/repo/sub" && python3 "$SESS" list 2>&1)
  assert_contains "list defaults to the repo of the working directory" "$SS/repo  (" "$out"
  assert_contains "list marks a dead session of this host" "s1  $(hostname -s | sed 's/[^A-Za-z0-9._-]/_/g')  [중단]" "$out"
  assert_contains "list marks a live session" "[실행 중]" "$out"
fi
ev s2 SessionEnd prompt_input_exit | sh_
assert_eq "an explicit exit drops the record" "s1.json" "$(ls "$SS/repo/.claude/sessions")"
# A reboot can take the pane down before the tmux server; the record must outlive that.
mkdir -p "$SS/stub"
printf '#!/bin/sh\necho %%1\n' > "$SS/stub/tmux"
chmod +x "$SS/stub/tmux"
end_closed() {  # <session id> <systemctl script>; the tmux server runs, the session's pane is gone
  printf '#!/bin/sh\n%s\n' "$2" > "$SS/stub/systemctl"; chmod +x "$SS/stub/systemctl"
  ev "$1" Stop | sh_
  python3 - "$SS/repo/.claude/sessions/$1.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
r["tmux"] = {"pane": "%99", "session": "work", "window": 3, "name": "kb"}
json.dump(r, open(sys.argv[1], "w"))
PY
  ev "$1" SessionEnd other | sh_ "PATH=$SS/stub:$PATH"
}
end_closed s5 'echo stopping; exit 1'
assert_contains "a session ended by a shutdown keeps its record" '"ended": "other"' "$(cat "$SS/repo/.claude/sessions/s5.json" 2>&1)"
rm -f "$SS/repo/.claude/sessions/s5.json"
end_closed s6 'echo running'
assert_eq "closing a window on a running host drops the record" "s1.json" "$(ls "$SS/repo/.claude/sessions")"
end_closed s7 'echo degraded; exit 1'
assert_eq "a degraded host is not a shutdown" "s1.json" "$(ls "$SS/repo/.claude/sessions")"
if [ -d /run/systemd/system ]; then
  end_closed s8 'exit 1'
  assert_contains "a shutdown past the bus still keeps the record" '"ended": "other"' "$(cat "$SS/repo/.claude/sessions/s8.json" 2>&1)"
  rm -f "$SS/repo/.claude/sessions/s8.json"
fi
assert_eq "VH1981_SESSIONS=0 disables the hook" "s1.json" "$(ev s3 Stop | sh_ VH1981_SESSIONS=0; ls "$SS/repo/.claude/sessions")"
assert_eq "a malformed session id is ignored" "s1.json" "$(ev ../x Stop | sh_; ls "$SS/repo/.claude/sessions")"
assert_eq "headless runs (claude -p, SDK) are not listed" "s1.json" "$(ev s4 Stop | sh_ CLAUDE_CODE_ENTRYPOINT=sdk-cli; ls "$SS/repo/.claude/sessions")"

# The summary comes from the LLM endpoint in a detached process.
python3 - "$SS/port" <<'PY' &
import http.server, json, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers["Content-Length"]))
        b = json.dumps({"choices": [{"message": {"content": "- 색인을 고쳤다.\n- 배포까지 마쳤다.\n"}}]}).encode()
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), H)
open(sys.argv[1], "w").write(str(s.server_address[1]))
s.handle_request()
PY
LLMPID=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -s "$SS/port" ] && break; sleep 0.2; done
ev s1 Stop | sh_ "VH1981_SUMMARY_LLM=http://127.0.0.1:$(cat "$SS/port")/v1 m"
for _ in $(seq 1 25); do grep -q '배포까지' "$SS/repo/.claude/sessions.md" && break; sleep 0.2; done
assert_contains "the LLM summary replaces the plain one, without list markers" "  - 색인을 고쳤다.
  - 배포까지 마쳤다." "$(cat "$SS/repo/.claude/sessions.md")"
kill "$LLMPID" 2>/dev/null; wait "$LLMPID" 2>/dev/null

echo
echo "# check-summary.py (self-contained summaries)"

CS="$ROOT/plugins/vh1981/scripts/check-summary.py"
assert_contains "the injected rule names check-summary.py at this install" "$ROOT/plugins/vh1981/guidelines/../scripts/check-summary.py" "$(run_inject "$ROOT/plugins/vh1981")"
printf '# T\n\n## Summary\n\nr12b ep2 가 cam5 에서 놓친다. 의자 뒤 카메라(cam1)는 괜찮다.\n\n## Scope\n\nr13a 를 봤다.\n' > "$TMP/s.md"
out=$(python3 "$CS" "$TMP/s.md"; echo "rc=$?")
assert_contains "flags an unexplained run ID" "설명? r12b" "$out"
assert_contains "accepts an identifier explained in place" "ok   cam1" "$out"
assert_not_contains "reads only the summary section" "r13a" "$out"
assert_contains "fails a summary with unexplained IDs" "rc=1" "$out"
printf '# 쓰러진 사람 검출 분석 결과\n\n## 요약\n\n쓰러진 사람 검출 모델을 시험했다.\n\n의자 뒤 카메라에서 많이 놓쳤다.\n\n다음에는 그 자세를 합성 데이터에 넣는다.\n' > "$TMP/s2.md"
assert_contains "passes a self-contained summary" "rc=0" "$(python3 "$CS" "$TMP/s2.md"; echo "rc=$?")"
printf '# T\n\n## 요약\n\n하나를 했다. 둘을 했다. 셋을 했다.\n' > "$TMP/s4.md"
out=$(python3 "$CS" "$TMP/s4.md"; echo "rc=$?")
assert_contains "flags a summary written as one dense paragraph" "덩어리" "$out"
assert_contains "fails a dense summary" "rc=1" "$out"
printf '# cam5 에서 88%% 놓친다\n\n## 요약\n\n하나를 했다.\n\n둘을 했다.\n\n셋을 했다.\n' > "$TMP/s5.md"
out=$(python3 "$CS" "$TMP/s5.md"; echo "rc=$?")
assert_contains "fails a title that shouts a finding" "제목 실패" "$out"
assert_contains "a shouting title fails the check" "rc=1" "$out"
printf '<h1>색인 화면 구조개선 구현계획<br>부제</h1><h2>요약</h2><p>배경이다.</p><p>문제다. 한 일이다.</p><p>결론이다.</p><h2>본문</h2>' > "$TMP/s6.html"
assert_contains "accepts a purpose title and paragraphed HTML summary" "rc=0" "$(python3 "$CS" "$TMP/s6.html"; echo "rc=$?")"
printf '# T\n\nno summary here\n' > "$TMP/s3.md"
assert_contains "exits 2 when there is no summary" "rc=2" "$(python3 "$CS" "$TMP/s3.md"; echo "rc=$?")"
assert_contains "--text prints the summary only" "쓰러진 사람" "$(python3 "$CS" "$TMP/s2.md" --text)"
printf '# T 분석 결과\n\n## Summary\n하나를 했다.\n\n둘을 했다.\n\n셋을 했다.\n<!-- 3~6 sentences in all. One blank line between paragraphs. -->\n' > "$TMP/s7.md"
assert_contains "a template comment left inside the summary is counted" "rc=1" "$(python3 "$CS" "$TMP/s7.md"; echo "rc=$?")"

echo "# devlog templates follow doc-style"
DT="$ROOT/plugins/vh1981/skills/devlog/templates"
assert_not_contains "no template h1 joins a verdict with an em dash" "—" "$(grep -h '^# ' "$DT"/*.md)"
assert_contains "investigation template ends with Recommendations" "## Recommendations" "$(cat "$DT/investigation.md")"
assert_not_contains "investigation template has no closing Conclusion" "## Conclusion" "$(cat "$DT/investigation.md")"
assert_contains "comparison template puts a Summary under the title" "## Summary" "$(sed -n '/Comparison Report Template/,$p' "$DT/validation.md")"
assert_not_contains "comparison template has no closing conclusion section" "## Current conclusion" "$(cat "$DT/validation.md")"
assert_not_contains "prjdocs no longer allows arrows in a code block" "A → B → C" "$(cat "$ROOT/plugins/vh1981/skills/prjdocs/SKILL.md")"
assert_contains "upload.md names checkout conflicts in one sentence" "conflicts between" "$(cat "$ROOT/plugins/vh1981/skills/devlog/commands/upload.md")"

echo "# prompts-pack and prompts follow core rules"
PP="$ROOT/plugins/prompts-pack"
assert_eq "external LLM CLIs never get the prompt on stdin" "" "$(grep -rnE 'cat [^|]+\| *(gemini|codex)' "$PP" "$ROOT/prompts"/*.md 2>/dev/null)"
assert_eq "no hard-coded gemini model names" "" "$(grep -rnE 'gemini-[0-9]' "$PP" "$ROOT/prompts"/*.md 2>/dev/null)"
assert_not_contains "optimization loop rolls back without reset --hard" "reset --hard <best_commit> 로 롤백" "$(cat "$PP/lib/prompt-composer-system/components/autonomous-optimization-loop.md")"
assert_eq "no text trees in prompts and prompts-pack docs" "" "$(grep -rlE '├──|└──|───' "$PP" "$ROOT/prompts"/*.md "$ROOT/prompts/deepingsource" "$ROOT/README.md" "$ROOT/scripts/README.md" 2>/dev/null)"
assert_contains "fsd handoff keeps the entry point out of the summary section" "## 진입점" "$(cat "$PP/commands/fsd.md")"
assert_contains "the prompt catalog is up to date (run plugins/prompts-pack/scripts/build-catalog.py)" "rc=0" "$(python3 "$PP/scripts/build-catalog.py" --check; echo "rc=$?")"
assert_contains "/search-prompt reads the shipped catalog" '${CLAUDE_PLUGIN_ROOT}/CATALOG.md' "$(cat "$PP/commands/search-prompt.md")"
assert_not_contains "the catalog lists only tracked files" "line-counting-field-report" "$(cat "$PP/CATALOG.md")"

echo
echo "# draw-tree.py and the text-tree ban"

# The guidelines ban text trees; no doc in the repo's plugins or prompts may break the rule.
hits=$(grep -rln -E '^[[:space:]]*(│|├|└|┌)' "$ROOT/plugins" "$ROOT/prompts" --include='*.md' 2>/dev/null)
assert_eq "no box-drawing text trees in plugin and prompt docs" "" "$hits"
assert_contains "the injected rule names draw-tree.py at this install" "$ROOT/plugins/vh1981/guidelines/../scripts/draw-tree.py" "$(run_inject "$ROOT/plugins/vh1981")"

if python3 -c 'import matplotlib' 2>/dev/null; then
  DT="$ROOT/plugins/vh1981/scripts/draw-tree.py"
  printf 'repo/docs/README.md  # 색인\nrepo/src/\nrepo/src/main.py\n' > "$TMP/tree.txt"
  out=$(XDG_CACHE_HOME="$TMP/cache" python3 "$DT" "$TMP/tree.png" "$TMP/tree.txt" 2>&1; echo "rc=$?")
  assert_contains "draw-tree renders a tree" "rc=0" "$out"
  assert_eq "draw-tree writes a PNG" "PNG" "$(head -c 4 "$TMP/tree.png" 2>/dev/null | tail -c 3)"
  out=$(printf '\n# only a comment\n' | python3 "$DT" "$TMP/empty.png" 2>&1; echo "rc=$?")
  assert_contains "draw-tree refuses an empty path list" "rc=1" "$out"
else
  echo "skip draw-tree (no matplotlib)"
fi

echo
echo "# kb.py (devlog knowledge base)"

KBPY="$ROOT/plugins/vh1981/skills/kb/scripts/kb.py"
KBT="$TMP/kbt"
mkdir -p "$KBT"
kbr() { (cd "$1" && shift && python3 "$KBPY" --kb "$KBT/kb" "$@" 2>&1); }
mkproj() {
  d="$1/docs/devlog/proj"; mkdir -p "$d/history" "$d/data"
  printf -- '---\nkb:\n  status: active\n  tags: [reid]\n  summary: >-\n    line one\n    line two\n---\n# Proj\n\n## Remaining / Next (summary)\n- [Critical] fix leak\n- [Low] later\n' > "$d/README.md"
  echo "needle finding" > "$d/01_a.md"
  echo "historyonly" > "$d/history/01_h.md"
  echo x > "$d/data/img.jpg"
  printf '<img src="data:image/png;base64,AA">' > "$d/embed.html"
  printf '<p>plain</p>' > "$d/plain.html"
}
git init -q "$KBT/main" && git -C "$KBT/main" -c user.email=t@t -c user.name=t commit -q --allow-empty -m i
git -C "$KBT/main" remote add origin https://github.com/Org/repo.git
git -C "$KBT/main" worktree add -q "$KBT/wt" -b feat 2>/dev/null
git init -q "$KBT/clone" && git -C "$KBT/clone" -c user.email=t@t -c user.name=t commit -q --allow-empty -m i
git -C "$KBT/clone" remote add origin git@github.com:Org/repo.git
mkdir -p "$KBT/plain"
mkproj "$KBT/wt"; mkproj "$KBT/clone"; mkproj "$KBT/plain"
echo "different" > "$KBT/clone/docs/devlog/proj/01_a.md"

python3 "$KBPY" init "$KBT/kb" --no-save >/dev/null 2>&1
idn() { (cd "$1" && python3 "$KBPY" ident | python3 -c 'import json,sys;d=json.load(sys.stdin);print(d["name"],d["remote"],d["main_checkout"]==d["top"])'); }
assert_eq "https and git@ remotes name the same repo" "$(idn "$KBT/main" | cut -d' ' -f1-2)" "$(idn "$KBT/clone" | cut -d' ' -f1-2)"
assert_contains "a worktree resolves to its main checkout" "repo github.com/Org/repo False" "$(idn "$KBT/wt")"

out=$(kbr "$KBT/wt" upload proj)
assert_contains "first upload makes the checkout the owner" "[proj] ok  repos/repo/proj" "$out"
assert_eq "images are not uploaded" "" "$(ls "$KBT/kb/repos/repo/proj/data" 2>/dev/null | grep jpg)"
assert_eq "html with embedded images is not uploaded" "no" "$([ -f "$KBT/kb/repos/repo/proj/embed.html" ] && echo yes || echo no)"
assert_eq "plain html is uploaded" "yes" "$([ -f "$KBT/kb/repos/repo/proj/plain.html" ] && echo yes || echo no)"

out=$(kbr "$KBT/clone" upload proj; echo "rc=$?")
assert_contains "another checkout's diverged copy is a conflict" "[proj] conflict" "$out"
assert_contains "conflict lists the file both sides changed" "충돌 1개: 01_a.md" "$out"
assert_contains "conflict exits non-zero" "rc=2" "$out"
assert_eq "conflict writes nothing" "needle finding" "$(cat "$KBT/kb/repos/repo/proj/01_a.md")"
assert_contains "NOW.md shows the unresolved conflict" "충돌 1" "$(cat "$KBT/kb/NOW.md")"
assert_contains "NOW.md carries Critical open items" "[Critical] fix leak" "$(cat "$KBT/kb/NOW.md")"
assert_not_contains "NOW.md drops Low items" "[Low] later" "$(cat "$KBT/kb/NOW.md")"
assert_contains "INDEX.md has the card summary" "line one line two" "$(cat "$KBT/kb/INDEX.md")"

out=$(kbr "$KBT/wt" search needle)
assert_contains "search finds body text" "repos/repo/proj/01_a.md:1: needle finding" "$out"
assert_not_contains "search skips history by default" "historyonly" "$(kbr "$KBT/wt" search historyonly)"
assert_contains "search --all includes history" "history/01_h.md" "$(kbr "$KBT/wt" search historyonly --all)"
assert_contains "cat refuses paths outside the KB tree" "unsafe path" "$(kbr "$KBT/wt" cat ../../etc/passwd)"

rm "$KBT/wt/docs/devlog/proj/plain.html"
out=$(kbr "$KBT/wt" upload proj; echo "rc=$?")
assert_contains "owner deletions wait for --yes" "needs-confirm" "$out"
assert_eq "nothing deleted before --yes" "yes" "$([ -f "$KBT/kb/repos/repo/proj/plain.html" ] && echo yes || echo no)"
kbr "$KBT/wt" upload proj --yes >/dev/null
assert_eq "--yes deletes the vanished file" "no" "$([ -f "$KBT/kb/repos/repo/proj/plain.html" ] && echo yes || echo no)"

# three-way: a merged version resolves the conflict; later edits fast-forward
printf '%s\n' "needle finding" "different" > "$KBT/merged.md"
out=$(kbr "$KBT/clone" upload proj --resolve "01_a.md=$KBT/merged.md")
assert_contains "--resolve uploads the merged version" "수정 1" "$out"
assert_eq "the KB now holds the merged text" "$(cat "$KBT/merged.md")" "$(cat "$KBT/kb/repos/repo/proj/01_a.md")"
cp "$KBT/merged.md" "$KBT/clone/docs/devlog/proj/01_a.md"
echo "new note" > "$KBT/clone/docs/devlog/proj/02_new.md"
out=$(kbr "$KBT/clone" upload proj)
assert_contains "a new local file is simply added" "추가 1" "$out"
assert_not_contains "nothing conflicts once resolved" "충돌" "$out"
out=$(kbr "$KBT/wt" upload proj)
assert_contains "a checkout behind the KB keeps the newer KB file" "KB 쪽이 더 새롭거나" "$out"
assert_eq "being behind never overwrites the KB" "$(cat "$KBT/merged.md")" "$(cat "$KBT/kb/repos/repo/proj/01_a.md")"
echo "wt edit" >> "$KBT/wt/docs/devlog/proj/01_a.md"
out=$(kbr "$KBT/wt" upload proj)
assert_contains "editing a file the KB changed since is a conflict" "충돌 1개: 01_a.md" "$out"

# one checkout seen from two hosts (NFS-shared /home) is one checkout
kbr "$KBT/plain" upload proj --topic notes --yes >/dev/null
out=$(cd "$KBT/plain" && VH1981_KB_HOST=otherhost python3 "$KBPY" --kb "$KBT/kb" upload proj --topic notes 2>&1)
assert_contains "the same checkout from another host is up to date" "[proj] up-to-date" "$out"
reg=$(cat "$KBT/kb/registry/topics/notes.md")
assert_contains "the second host is recorded on the same checkout" '"also_at"' "$reg"
assert_eq "no separate checkout entry for the second host" "0" "$(grep -c '"at": "otherhost:' "$KBT/kb/registry/topics/notes.md")"

out=$(kbr "$KBT/plain" upload proj; echo "rc=$?")
assert_contains "a checkout without origin must name a topic" "--topic" "$out"
out=$(kbr "$KBT/plain" upload proj --topic notes)
assert_contains "topic upload lands under topics/" "topics/notes/proj" "$out"

(kbr "$KBT/clone" upload proj --yes >/dev/null &) ; kbr "$KBT/clone" upload proj --yes >/dev/null; sleep 1
python3 -c "import json;json.load(open('$KBT/kb/.kb/manifest/repos/repo/proj.json'))" 2>/dev/null
assert_eq "concurrent uploads leave a valid manifest" "0" "$?"
assert_eq "no lock is left behind" "no" "$([ -d "$KBT/kb/.kb/lock" ] && echo yes || echo no)"

LP="$KBT/plain/docs/devlog/proj"
cat > "$LP/02_dated.md" <<'MD'
# Dated

### Finding 3: cache miss explained (2026-09-03)

- note: 2026-09-20 mentioned mid-sentence

## Progress

### Done
- 2026-09-02: measured baseline
- 2026-09-10: fixed the leak
- undated old item

### Remaining / Next
- [High] rerun eval (added 2026-09-05)
MD
printf '# h\n\n## Changes\n- 2026-09-04: edited config\n' > "$LP/history/02_h.md"
out=$(cd "$KBT/plain" && python3 "$KBPY" log --local --since 2026-09-01 --until 2026-09-05)
assert_contains "log picks a dated Done bullet" "done · 02_dated.md:10 · measured baseline" "$out"
assert_contains "log picks a dated Finding heading" "finding · 02_dated.md:3 · Finding 3: cache miss explained" "$out"
assert_contains "log picks a dated history bullet" "history · history/02_h.md:4 · edited config" "$out"
assert_contains "log picks an added Remaining item" "added · 02_dated.md:15" "$out"
assert_not_contains "log honours --until" "fixed the leak" "$out"
assert_not_contains "a mid-sentence date is not a work entry" "mid-sentence" "$(cd "$KBT/plain" && python3 "$KBPY" log --local)"
assert_contains "--loose takes mid-sentence dates too" "mention" "$(cd "$KBT/plain" && python3 "$KBPY" log --local --loose --since 2026-09-20)"
kbr "$KBT/plain" upload proj --topic notes --yes >/dev/null
assert_contains "log reads the whole KB without --local" "topics/notes/proj" "$(kbr "$KBT/plain" log --since 2026-09-10 --until 2026-09-10)"

# a directory holding a data dump is not uploaded; an uncarded project falls back to its README
BP="$KBT/plain/docs/devlog/bulk"; mkdir -p "$BP/assets/sidecars"
printf '# Bulk\n\n- **Scope**: dump-heavy study\n- **Period**: 2026-01-01 ~ ongoing\n' > "$BP/README.md"
i=0; while [ $i -lt 205 ]; do echo '{}' > "$BP/assets/sidecars/$i.json"; i=$((i+1)); done
out=$(kbr "$KBT/plain" upload bulk --topic notes)
assert_contains "a directory over 200 files is skipped as bulk" "bulk-dir>200 205" "$out"
idx=$(cat "$KBT/kb/INDEX.md")
assert_contains "an uncarded project shows its README Scope" "[카드 없음] dump-heavy study" "$idx"
assert_contains "an uncarded ongoing project is inferred active" "topics/notes/bulk\` · active*" "$idx"

# kb-techdoc support: candidates, marks, html check
out=$(kbr "$KBT/plain" candidates --min-md 1)
assert_contains "candidates lists KB projects" "topics/notes/proj" "$out"
kbr "$KBT/plain" mark topics/notes/proj skipped --reason "ops log only" >/dev/null
assert_not_contains "a handled project is not a candidate again" "topics/notes/proj\`" "$(kbr "$KBT/plain" candidates --min-md 1)"
printf '<h2 id="a">x</h2><a href="#a">ok</a><a href="#gone">bad</a><sup class="c"><a href="#r1">[1]</a></sup><li id="r1">ref</li><li id="r2">unused</li>' > "$KBT/t.html"
out=$(python3 "$KBPY" htmlcheck "$KBT/t.html"; echo "rc=$?")
assert_contains "htmlcheck finds a broken anchor" '"gone"' "$out"
assert_contains "htmlcheck finds an unused reference" '"r2"' "$out"
assert_contains "htmlcheck fails a bad page" "rc=1" "$out"
printf '<h2 id="q1"><span class="n">01</span>한 장 요약</h2><p>r12b ep2 가 cam5 에서 놓친다. 의자 뒤 카메라(cam1)는 괜찮다.</p><h2 id="q2">본문</h2><p>r13a</p>' > "$KBT/s.html"
out=$(python3 "$KBPY" htmlcheck "$KBT/s.html"; echo "rc=$?")
assert_contains "htmlcheck flags a run ID the summary leaves unexplained" '"r12b"' "$out"
assert_not_contains "htmlcheck accepts an identifier explained in place" '"cam1"' "$out"
assert_not_contains "htmlcheck looks only at the summary section" '"r13a"' "$out"
assert_contains "htmlcheck fails a summary with unexplained IDs" "rc=1" "$out"
printf '<h1>cam5 에서 88%% 놓친다</h1><h2>요약</h2><p>하나다. 둘이다. 셋이다.</p><h2>본문</h2><figure><svg></svg><figcaption>그림</figcaption></figure>' > "$KBT/a.html"
out=$(python3 "$KBPY" htmlcheck "$KBT/a.html"; echo "rc=$?")
assert_contains "htmlcheck flags a title that shouts a finding" '"title_shouts"' "$out"
assert_contains "htmlcheck flags a summary paragraph over two sentences" '"summary_dense_paragraphs"' "$out"
assert_contains "htmlcheck flags a report with no flow, step or build figure" '"no_animation"' "$out"
printf '<h1>X 구조 설명 결과</h1><h2>요약</h2><p>하나다. 둘이다.</p><h2>본문</h2><!-- <figure class="flow"> --><figure><svg></svg><figcaption data-noanim>구조가 멈춰 있다</figcaption></figure>' > "$KBT/b.html"
out=$(python3 "$KBPY" htmlcheck "$KBT/b.html"; echo "rc=$?")
assert_contains "a figcaption data-noanim excuses a missing animation" "rc=0" "$out"
assert_contains "htmlcheck ignores figures inside comments" '"flow_figures": 0' "$out"
printf '<h1>X 흐름 분석 결과</h1><h2>요약</h2><p>하나다.</p><figure class="flow" id="f"><svg></svg></figure><figure class="build"><svg></svg></figure><div class="steps"></div>' > "$KBT/c.html"
out=$(python3 "$KBPY" htmlcheck "$KBT/c.html")
assert_contains "htmlcheck counts flow figures" '"flow_figures": 1' "$out"
assert_contains "htmlcheck counts build figures" '"build_figures": 1' "$out"
assert_contains "htmlcheck counts step figures" '"step_figures": 1' "$out"
TPL="$ROOT/plugins/vh1981/skills/techreport/templates/report.html"
python3 -c "import re,sys;open(sys.argv[2],'w').write(re.search(r'<script>(.*?)</script>',open(sys.argv[1]).read(),re.S).group(1))" "$TPL" "$KBT/tpl.js"
command -v node >/dev/null && assert_contains "techreport template script parses" "rc=0" "$(node --check "$KBT/tpl.js" 2>&1; echo "rc=$?")"
assert_contains "techreport template puts the summary right under the title" '<h2 id="summary">요약</h2>' "$(sed -n '/<\/header>/,/<nav/p' "$TPL")"
INST=$(cat "$ROOT/plugins/vh1981/skills/kb-report/scripts/install.sh")
assert_contains "install.sh copies doc-style.md for unattended runs" 'guidelines/doc-style.md' "$INST"
assert_contains "install.sh copies check-summary.py for unattended runs" 'scripts/check-summary.py' "$INST"
assert_contains "install.sh copies techreport reference files" 'techreport/reference/"*.md' "$INST"
assert_contains "the cron run may call check-summary.py" 'check-summary.py:*' "$(cat "$ROOT/plugins/vh1981/skills/kb-report/scripts/run.sh")"
FIG="$ROOT/plugins/vh1981/skills/techreport/scripts/check-figures"
assert_contains "the template player exposes frames to check-figures" 'window.__figs' "$(cat "$TPL")"
assert_contains "install.sh copies check-figures next to the font" 'scripts/check-figures.cjs" "$KB/.kb/bin/' "$INST"
assert_contains "the cron run may call check-figures.sh" 'check-figures.sh:*' "$(cat "$ROOT/plugins/vh1981/skills/kb-report/scripts/run.sh")"
assert_contains "check-figures.sh parses" "rc=0" "$(bash -n "$FIG.sh" 2>&1; echo "rc=$?")"
command -v node >/dev/null && assert_contains "check-figures.cjs parses" "rc=0" "$(node --check "$FIG.cjs" 2>&1; echo "rc=$?")"
# Browser run only where playwright-core is already installed; the test never installs it.
if command -v node >/dev/null && [ -d "${XDG_CACHE_HOME:-$HOME/.cache}/vh1981/playwright/node_modules/playwright-core" ]; then
  python3 - "$TPL" "$KBT/figbad.html" <<'PY'
import re, sys
h = open(sys.argv[1], encoding='utf-8').read()
i = h.index('<div class="steps">')
m = re.search(r'(?s)(\s*<div class="step">.*?</div>\n)(\s*</div>\n\s*</div>)', h[i:])
h = h[:i + m.start(2)] + m.group(1) + h[i + m.start(2):]          # 3rd step = 2nd: unchanged frame
h = h.replace('<text x="720" y="34" font-size="12" style="fill:var(--mut)">나가는 것</text>',
              '<text x="720" y="34" font-size="12" style="fill:var(--mut)">나가는 것</text><text x="860" y="60">잘린 라벨</text>', 1)
h = h.replace('</style>', '.build g[data-step="3"]{opacity:0 !important}</style>', 1)
h = h.replace('</html>', '<div style="width:1500px">x</div><script>undefinedFn()</script></html>')
open(sys.argv[2], 'w', encoding='utf-8').write(h)
PY
  out=$(timeout 170 bash "$FIG.sh" "$KBT/figbad.html" "$KBT/figbad" 2>&1; echo "rc=$?")
  assert_contains "check-figures fails a broken report" "rc=1" "$out"
  for k in frame_unchanged label_clipped overflow_400 reduced_not_final nojs_incomplete page_errors; do
    assert_contains "check-figures reports $k" "\"$k\"" "$out"
  done
  assert_contains "check-figures writes a contact sheet" "yes" "$([ -s "$KBT/figbad/contact-sheet.png" ] && echo yes)"
else
  echo "skip check-figures browser run (playwright-core not installed)"
fi
printf '<title>L</title><p class="lede">첫 문단.</p><p class="lede">둘째 문단.</p>' > "$KBT/l.html"
assert_contains "the index row joins every lede paragraph" "첫 문단. 둘째 문단." "$(python3 -c "import sys;sys.path.insert(0,'$ROOT/plugins/vh1981/skills/techreport/scripts');import serve_devlog as s;from pathlib import Path;print(s._head(Path('$KBT/l.html'))['lede'])" 2>&1)"
mkdir -p "$KBT/kb/reports/techdocs"; printf '<title>TD</title>' > "$KBT/kb/reports/techdocs/repos__repo__proj.html"
out=$(python3 -c "import sys;sys.path.insert(0,'$ROOT/plugins/vh1981/skills/techreport/scripts');import serve_devlog as s;from pathlib import Path;print(list(s.scan(Path('$KBT/kb')))[:3])")
assert_contains "KB index lists tech docs first among projects" "['Tech docs', " "$out"

# checkin: only with a configured KB, once per checkout per day
CH="$KBT/chome"; mkdir -p "$CH/.config/vh1981"
ci() { (cd "$KBT/wt" && env -u VH1981_KB HOME="$CH" XDG_CACHE_HOME="$CH/.cache" python3 "$KBPY" checkin 2>&1); }
assert_eq "checkin does nothing without a configured KB" "" "$(ci)"
printf '%s' "$KBT/kb" > "$CH/.config/vh1981/kb"
out=$(ci)
assert_contains "checkin registers and uploads" "checkin repos/repo" "$out"
assert_contains "checkin records last_seen" '"last_seen"' "$(cat "$KBT/kb/registry/repos/repo.md")"
assert_eq "second checkin the same day is a no-op" "" "$(ci)"
out=$(cd "$KBT/wt" && CLAUDE_PLUGIN_ROOT="$ROOT/plugins/vh1981" HOME="$CH" XDG_CACHE_HOME="$CH/.cache" /bin/sh "$ROOT/plugins/vh1981/scripts/kb-checkin.sh" </dev/null; echo "rc=$?")
assert_eq "checkin hook returns at once and quietly" "rc=0" "$out"

# collect: crawl registered checkouts for a period
out=$(cd "$KBT/plain" && python3 "$KBPY" --kb "$KBT/kb" collect --since 2026-09-10 --until 2026-09-10)
assert_contains "collect reads a checkout on this machine live" '"via": "live-local"' "$out"
assert_contains "collect carries dated entries" "fixed the leak" "$out"

# report server: a KB root lists daily and weekly logs newest first
mkdir -p "$KBT/kb/reports/daily" "$KBT/kb/reports/weekly"
for d in 2026-10-01 2026-10-03 2026-10-02; do printf '<title>Daily %s</title>' "$d" > "$KBT/kb/reports/daily/$d.html"; done
printf '<p class="lede">Fixed the\n leak &amp; shipped</p>' >> "$KBT/kb/reports/daily/2026-10-03.html"
printf '<title>W40</title>' > "$KBT/kb/reports/weekly/2026-W40.html"
out=$(python3 -c "import sys;sys.path.insert(0,'$ROOT/plugins/vh1981/skills/techreport/scripts');import serve_devlog as s;from pathlib import Path;t=s.scan(Path('$KBT/kb'));print(list(t)[:3]);print([r['stem'] for r in t['Daily log']])")
assert_contains "KB index starts with the daily log, tech docs, weekly log" "['Daily log', 'Tech docs', 'Weekly log']" "$out"
assert_contains "daily logs are newest first" "['2026-10-03', '2026-10-02', '2026-10-01']" "$out"
out=$(python3 -c "import sys;sys.path.insert(0,'$ROOT/plugins/vh1981/skills/techreport/scripts');import serve_devlog as s;from pathlib import Path;r=Path('$KBT/kb');t=s.scan(r);from datetime import date;print(s.render_index(t,False,r,s.load_meta(r)).decode());print(s._calendar(t['Daily log'],t['Weekly log'],{},date(2026,10,5)));print(s.doc_navs(t)['reports/daily/2026-10-02'].decode())")
assert_contains "KB index shows times in KST" "KST 기준" "$out"
assert_contains "a daily row is named by its date" "10월 3일 (토)" "$out"
assert_contains "a daily row shows the page's lede" "Fixed the leak &amp; shipped" "$out"
assert_contains "KB index links a calendar day to its daily log" 'class="c lx" href="/d/reports/daily/2026-10-03"' "$out"
assert_contains "a daily page steps back to the older day" 'rel="prev" href="/d/reports/daily/2026-10-01"' "$out"
assert_contains "a daily page steps forward to the newer day" 'rel="next" href="/d/reports/daily/2026-10-03"' "$out"

where() { (cd "$KBT/plain" && env -u VH1981_KB -u VH1981_KB_DEFAULT HOME="$KBT/home" "$@" python3 "$KBPY" where --configured 2>&1; echo "rc=$?"); }
out=$(where)
assert_contains "with nothing configured there is no KB" "KB 위치가 없다" "$out"
assert_not_contains "no host or user name is built into kb.py" "192.168" "$(cat "$KBPY")"
out=$(where VH1981_KB_DEFAULT=/srv/kb)
assert_contains "VH1981_KB_DEFAULT supplies a shared default" "/srv/kb  (출처: built-in default)" "$out"
assert_contains "the shared default alone is not 'configured'" "rc=1" "$out"
mkdir -p "$KBT/home/.config/vh1981" && printf '%s' "$KBT/kb" > "$KBT/home/.config/vh1981/kb"
out=$(where)
assert_contains "init's config file outranks the default" "rc=0" "$out"
out=$(where VH1981_KB=/elsewhere)
assert_contains "VH1981_KB outranks the config file" "/elsewhere  (출처: VH1981_KB)" "$out"
out=$(cd "$KBT/plain" && HOME="$KBT/home" python3 "$KBPY" --kb "ssh://nobody@unreachable.invalid$KBT/kb" where 2>&1)
assert_contains "an ssh location whose KB is on this machine is used locally" "이 머신의 로컬 경로" "$out"

if ssh -o BatchMode=yes -o ConnectTimeout=3 localhost true 2>/dev/null; then
  out=$( (cd "$KBT/wt" && python3 "$KBPY" --kb "ssh://localhost$KBT/kb" search needle 2>&1) )
  assert_contains "search works over ssh" "repos/repo/proj" "$out"
else
  echo "skip ssh transport (no passwordless ssh to localhost)"
fi

echo
if [ "$FAILED" = "0" ]; then
  echo "all $COUNT checks passed"
else
  echo "FAILURES present ($COUNT checks run)"
fi
exit "$FAILED"
