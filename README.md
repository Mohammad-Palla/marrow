# marrow

**An agent has worked for 40 minutes. What can the next one safely reuse, what has changed since, and what is left to do?**

marrow is a local, open-source tool for people who use more than one AI coding agent, or more than one session of the same one. It is one small binary written in [Blood](https://blood-lang.org). No account, API key, background service or network access.

> **Status: early.** Only `marrow audit` works today. It shows what your agents re-read and where their tokens went, using history already on your computer. The rest is described under [What comes next](#what-comes-next).

## Try the audit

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

This puts one file in `~/.local/bin` after checking its SHA-256. It doesn't use `sudo` or edit your shell or agent settings. There are builds for Linux (x86-64 and arm64, glibc 2.35 or newer) and macOS on Apple Silicon. To remove marrow, delete `~/.local/bin/marrow`.

To build it yourself, you need [Blood 0.0.26](https://github.com/anomalyco/blood#get-started) and Clang 16 or newer:

```sh
git clone https://github.com/Mohammad-Palla/marrow && cd marrow
blood build marrow.main -o ./marrow
./marrow audit
```

## What comes next

marrow will keep a local record of what your agents did, and check it against the code before the next agent relies on it:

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

VALID will mean that the evidence hasn't changed, not that a conclusion is right.

In order:

1. **Execution history:** what each agent ran and what came back, shared between Claude Code and Codex.
2. **Verified checkpoints:** the state of a task, built from what the agent did rather than from a summary it wrote.
3. **Memory:** findings, decisions and your own instructions, each linked to its evidence.
4. **Conflicts:** a finding is flagged when something it rests on changes, or when two findings disagree.
5. **Coordination:** agents see what the others are working on.

After step 2 we'll compare finishing half-done tasks with marrow, with a written summary, and with nothing, and publish the results either way.

Related projects include [ClickHouse Loom](https://github.com/ClickHouse/loom), [Kage](https://github.com/kage-core/Kage), [MemHouse](https://github.com/memhousehq/memhouse), [AgentCheckpoint](https://github.com/hwl668/Agentcheckpoint) and [MemTrace](https://github.com/Homy-Xu/MemTrace).

Not planned: a hosted service, a dashboard, or running old commands again for you.

## Why Blood?

A hook runs on every tool call, so it has to be fast. In our tests, starting the program and looking up a finding in a 64 MB database took 2.2 ms at the 95th percentile on a laptop i3. Blood is early pre-alpha, so marrow pins its version. Its record will be plain text, with a normal SQLite file as an index that can be rebuilt from it.

## Contributing

```sh
blood check && blood lint && blood test
```

Transcript formats change without notice. If the audit misses something in yours, open an issue with a made-up line that shows the shape. Please don't paste real transcripts, which can contain secrets.

## License

[MIT](LICENSE)
