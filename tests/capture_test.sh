#!/bin/sh
# Replays recorded hook payloads through the real program, then has 8 processes record at once.
set -eu
marrow=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export MARROW_HOME="$work/data"
fail() { echo "FAIL: $1"; exit 1; }

mkdir "$work/repo" "$work/repo/.git"; cd "$work/repo"; export PWD="$work/repo"
printf 'retries = 4\n' > settings.txt; printf 'x\n' > app.js
for f in "$here"/payloads/*.json; do sed "s|/repo|$work/repo|g" "$f" | "$marrow" capture claude || fail "a hook must exit 0"; done
[ "$("$marrow" log --limit 50 | wc -l)" -eq 5 ] || fail "expected 5 events"
"$marrow" search settings.txt | grep -q VALID || fail "the read should be valid"
printf 'retries = 5\n' > settings.txt
"$marrow" search settings.txt | grep -q STALE || fail "the read should be stale"

# Nothing a hook is given may stop the agent.
for bad in '' '{' 'null' '[]' '{"hook_event_name":"PostToolUse"}' '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":7}'; do
  printf '%s' "$bad" | "$marrow" capture claude > "$work/out" 2>&1 || fail "exit code for: $bad"
  [ ! -s "$work/out" ] || fail "output for: $bad"
done

[ "$(ls -ld "$MARROW_HOME" | cut -c1-10)" = "drwx------" ] || fail "the data folder is not private"
[ -z "$(find "$MARROW_HOME" -type f -name '*.jsonl' ! -perm 600)" ] || fail "the record is not private"

writer() { i=0; while [ $i -lt 40 ]; do
  printf '{"session_id":"w%s","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"git show %s-%s"},"tool_response":{"stdout":"out %s-%s","stderr":""},"tool_use_id":"%s"}' "$1" "$work/repo" "$1" $i "$1" $i $i | "$marrow" capture claude
  i=$((i + 1)); done; }
for w in 1 2 3 4 5 6 7 8; do writer $w & done; wait
[ "$("$marrow" search 'git show' >/dev/null; "$marrow" log --limit 1000 | grep -c 'git show')" -eq 320 ] || fail "events were lost"
"$marrow" log --limit 1000 | grep -q "could not be read" && fail "events were torn"
# Outputs go after 30 days, and the events stay.
old=$(ls "$MARROW_HOME/blobs" | head -1); touch -t 202001010000 "$MARROW_HOME/blobs/$old"
"$marrow" log > /dev/null
[ ! -e "$MARROW_HOME/blobs/$old" ] || fail "an old output was kept"
[ "$("$marrow" log --limit 1000 | grep -c 'git show')" -eq 320 ] || fail "deleting an output lost an event"
echo "capture test ok"
