# marrow

**An agent has worked for 40 minutes. What can the next one safely reuse, what has changed since, and what is left to do?**

marrow is a local, open-source tool for people who use more than one AI coding agent, or more than one session of the same one. It is one small binary written in [Blood](https://blood-lang.org). No account, API key, background service or network access.

> **Status: early.** Today marrow records what your agents run and lets the next one look it up, with a check of whether each result still holds. It also has an audit of where tokens go. Restoring a whole task is [next](#what-comes-next).

## Share history between agents

```sh
marrow init      # shows every change it would make, then asks
```

This adds a hook that runs after every tool call, and an MCP server, to Claude Code and Codex. Start a new session, and check it with `marrow doctor`. Codex also asks you to approve the hook once, with `/hooks`.

> **Codex support is new.** It follows Codex's documented hook format and is tested with made-up calls, but not yet in a real Codex session. If `marrow log` stays empty after a Codex session, please open an issue.

From then on, each agent can ask what earlier ones did in the same repository. So can you:

```text
$ marrow log
67202b00a0b0  5 min ago    codex   other  -        git push origin main  (ok)
9cad80b1da95  12 min ago   claude  edit   -        src/session.ts  (ok)
33f89bfb2ef9  14 min ago   claude  check  RECHECK  npm test 2>&1 | tail -5  (ok, exit code may be hidden)
e2eabb7f9f31  20 min ago   claude  read   VALID    sed -n 1,80p src/auth.ts  (ok)
02de5e5e0390  21 min ago   claude  read   STALE    src/session.ts  (ok)
```

| | Meaning |
| --- | --- |
| VALID | Every file the result came from has the same content as then. It doesn't mean that a conclusion drawn from it was right. |
| STALE | One of those files has changed or is gone. |
| RECHECK | marrow can't tell. This covers web pages, searches across a folder, failed calls and, for now, every test and build. |
| - | The call may have changed something, so it is listed as history only. |

marrow never runs an old command again, and never stops or changes an agent's tool call.

| Command | What it does |
| --- | --- |
| `marrow log`, `marrow search WORDS` | List what agents did in this repository |
| `marrow show ID`, `marrow forget ID` | Show one event with its output, or delete it |
| `marrow doctor` | Check that hooks are set up and recording |
| `marrow uninstall` | Take the hooks and MCP server out again |

Agents get two MCP tools: `execution_find` to search the record, and `execution_record` for agents that have no hooks.

### What is stored, and where

- The record is kept in `~/.local/share/marrow` on your computer, readable only by your user. Delete that folder to erase it all.
- marrow sends nothing anywhere. When an agent looks something up, though, the result becomes part of its conversation and goes to that agent's provider, so Codex can see what Claude Code ran and the other way round.
- **Stored:** each command, path or URL, whether it worked, a hash of the files it read, and what it printed (up to 64 KB, for 30 days).
- **Not stored:** what agents read with their file-reading tool or wrote with their edit tool, and the output of anything that touches `.env`, key files and similar.
- Text that looks like a password, token or private key is removed before anything is written. **No filter catches every secret**, so treat the folder as you would your shell history.

## See where your tokens went

```sh
marrow audit
```

It reads the session files Claude Code and Codex already keep on your computer. It shows how often an agent went back to something an *earlier* session had read and, for Claude Code, where the tokens went:

```text
marrow audit: what your agents went back and read again

  Sessions     9 (Claude Code 5, Codex 4), 2026-01-31 to 2026-12-29
               7 conversations, counting resumed and forked sessions once
  Sources      389 files, 90 URLs
  Reads        789
  Read again   20 reads (3%) were a session's first look at a source an earlier session had read
               12% in folders with more than one session
  Repeats      31 more looks at those sources later in the same sessions
  Re-reading   about 19,647 tokens of output

where Claude Code's tokens went, as shares of cost at API list prices

  Requests     532, each sending 349,594 tokens of context on average; 6 compactions
    53%  saving context to the cache
    35%  reading it back on later requests
    12%  writing answers and tool calls
     0%  input that wasn't cached

  What might be saved (these overlap, so don't add them up)
    29%  saving the same context again after a break: 15 times, 4,549,055 tokens
     9%  saving it again after changing model: 1 time, 734,384 tokens
    43%  context beyond 200,000 tokens, in 324 requests
    25%  tool output, added and then carried along. Of that:
     4%    the part of each output beyond 2,000 tokens
     3%    images
     1%    lines the agent already had in its context
     1%    lines fetched again after a compaction
     1%    failed calls

  Looks at a file or page the same conversation had already opened: 190
     7%  the same text, still in its context
     2%  the same text, lost to a compaction
     2%  after an edit
    88%  another part, or changed some other way
```

That is one developer's laptop. Re-reading across sessions was rare (3%). Most of the cost was long conversations: sending them again on every request, and saving them to the cache again after a break of an hour or more.

**We want your numbers**, high or low. `marrow audit --share` prints totals only, with no paths, URLs or content. The audit changes nothing and sends nothing.

### What it counts

- **Read:** a tool call that opened a file or URL, including files named in shell commands such as `sed -n 1,40p src/a.ts`. Edits don't count.
- **Read again:** a session's first look at a source that a different, earlier session had read. A resumed or forked session counts as the same session as the one it came from, because it starts with that context.
- **Repeats:** the session's further looks at those same sources. They are listed separately because the session had already seen the source itself.
- **Tokens:** the size of what came back on those first looks, divided by 4. An estimate.
- **Shares of cost:** the token counts each request recorded, at Anthropic's list prices on 2026-12-29. A subscription doesn't charge this way. Requests to models marrow has no price for are left out and counted.
- **After a break:** the cache had expired, so context that could have been read back cheaply was saved again. The share is the extra cost.
- **Context beyond 200,000 tokens:** the most you could save there. It ignores what compacting costs and loses.
- **Tool output:** its size is estimated from its length, with an image counted as 1,500 tokens.
- **The same text:** at least 80% of an output's lines had already been shown in that conversation.
- **Changed since 0.1.0:** 0.1.0 counted repeats and forked sessions as "read again", so its percentages were too high. Please run the audit again if you used it.
- **Missed:** files a script opens by itself, files without a common text extension, and Codex's hosted web search.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/Mohammad-Palla/marrow/main/install.sh | sh
```

This puts one file in `~/.local/bin` after checking its SHA-256. It doesn't use `sudo` or edit your shell or agent settings. There are builds for Linux (x86-64 and arm64, glibc 2.35 or newer) and macOS on Apple Silicon. To remove marrow, run `marrow uninstall`, then delete `~/.local/bin/marrow`.

To build it yourself, you need [Blood 0.0.26](https://github.com/anomalyco/blood#get-started) and Clang 16 or newer:

```sh
git clone https://github.com/Mohammad-Palla/marrow && cd marrow
blood build marrow.main -o ./marrow
./marrow audit
```

## What comes next

The next version will turn the record into something an agent can continue from:

```text
$ marrow restore                                              (planned, not working yet)

From Claude Code, 2 hours ago
ASKED     "add refresh tokens to login"
CHANGED   src/auth.ts      same as then
          src/session.ts   changed since
CHECKS    npm run lint     exit 0, VALID (nothing changed since)
          npm test         exit 0, STALE (src/session.ts changed)
SAID      "refresh works, logout is left"   agent's claim, not checked
```

In order:

1. **Verified checkpoints:** the state of a task, built from what the agent did rather than from a summary it wrote.
2. **Memory:** findings, decisions and your own instructions, each linked to its evidence.
3. **Conflicts:** a finding is flagged when something it rests on changes, or when two findings disagree.
4. **Coordination:** agents see what the others are working on.

After step 1 we'll compare finishing half-done tasks with marrow, with a written summary, and with nothing, and publish the results either way.

Related projects include [ClickHouse Loom](https://github.com/ClickHouse/loom), [Kage](https://github.com/kage-core/Kage), [MemHouse](https://github.com/memhousehq/memhouse), [AgentCheckpoint](https://github.com/hwl668/Agentcheckpoint) and [MemTrace](https://github.com/Homy-Xu/MemTrace).

Not planned: a hosted service, a dashboard, or running old commands again for you.

## Why Blood?

A hook runs on every tool call, so it has to be fast. Recording one takes about 1 ms on a laptop i3 (1.5 ms at the 95th percentile), and searching 10,000 events takes about 20 ms.

Blood is early pre-alpha, so marrow pins its version and doesn't trust it with a database. The record is plain text, one JSON line per event, that you can read without marrow.

## Contributing

```sh
blood check && blood lint && blood test
```

Transcript formats change without notice. If the audit misses something in yours, open an issue with a made-up line that shows the shape. Please don't paste real transcripts, which can contain secrets.

## License

[MIT](LICENSE)
