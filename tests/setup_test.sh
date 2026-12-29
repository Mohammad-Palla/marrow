#!/bin/sh
# Adds marrow to made-up agent settings, talks to its MCP server, then removes it again.
set -eu
marrow=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
fail() { echo "FAIL: $1"; exit 1; }
export HOME="$work/home" MARROW_HOME="$work/data"; unset CLAUDE_CONFIG_DIR CODEX_HOME
mkdir -p "$HOME/.claude" "$HOME/.codex" "$work/bin" "$work/repo/.git"
# Stand-ins that note how they were called.
for a in claude codex; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' $a "$work" > "$work/bin/$a"; chmod +x "$work/bin/$a"; done
export PATH="$work/bin:$PATH"
printf '{\n    "model":   "opus",\n    "hooks": {"Stop": []}\n}' > "$HOME/.claude/settings.json"
cp "$HOME/.claude/settings.json" "$work/before"

echo n | "$marrow" init > /dev/null && fail "saying no must not succeed"
cmp -s "$work/before" "$HOME/.claude/settings.json" || fail "saying no changed the settings"
"$marrow" init --yes > "$work/init.out"
grep -q "claude mcp add --scope user marrow -- $marrow mcp" "$work/calls" || fail "claude mcp add"
grep -q "codex mcp add marrow -- $marrow mcp" "$work/calls" || fail "codex mcp add"

# Run the hook exactly as it was written to the settings.
command=$(sed -n 's/.*"command": "\(.*capture claude || true # added by marrow\)".*/\1/p' "$HOME/.claude/settings.json" | head -1)
cd "$work/repo"; export PWD="$work/repo"; echo hi > a.md
printf '{"session_id":"s","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"cat a.md"},"tool_response":{"stdout":"hi","stderr":""},"tool_use_id":"t"}' "$work/repo" | sh -c "$command"
"$marrow" doctor | grep -q "1 event" || fail "the hook did not record"

{ printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"t","version":"1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"execution_find","arguments":{"query":"a.md"}}}' \
  '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"execution_record","arguments":{"tool":"lint","input":"check a.md","files":["a.md"],"read_only":true}}}' \
  '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"execution_find","arguments":{"query":7}}}'; } | "$marrow" mcp > "$work/mcp.out"
grep -q 'execution_record' "$work/mcp.out" || fail "tools/list"
grep '"id":3' "$work/mcp.out" | grep -q 'VALID: nothing it read has changed' || fail "execution_find"
grep '"id":4' "$work/mcp.out" | grep -q 'Recorded as' || fail "execution_record"
grep '"id":5' "$work/mcp.out" | grep -q "don't fit" || fail "bad arguments"
"$marrow" search lint | grep -q 'check a.md' || fail "the recorded call is missing"

"$marrow" uninstall > /dev/null
cmp -s "$work/before" "$HOME/.claude/settings.json" || fail "uninstall must restore the exact file"
[ ! -e "$HOME/.codex/hooks.json" ] || fail "uninstall must remove the file it made"
echo "setup test ok"
