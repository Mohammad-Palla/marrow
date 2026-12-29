# marrow

**Your agents keep re-reading the same files. marrow will show them what the last one learned, and whether it still holds.**

marrow is a local, open-source tool for people who use more than one AI coding agent, or more than one session of the same one. It is one small binary written in [Blood](https://blood-lang.org). No account, API key, background service or network access.

> **Status: early.** Only `marrow audit` works today. It measures the problem on your own history, before you install anything into your agents. The rest is described under [What comes next](#what-comes-next).

## Try the audit

```sh
marrow audit
```

It reads the session files Claude Code and Codex already keep on your computer and tells you how often an agent went back to a file or page that an *earlier* session had read:

```text
marrow audit: what your agents went back and read again

  Sessions     9 (Claude Code 5, Codex 4), 2026-01-31 to 2026-12-29
               7 conversations, counting resumed and forked sessions once
  Sources      375 files, 89 URLs
  Reads        758
  Read again   20 reads (3%) were a session's first look at a source an earlier session had read
               12% in folders with more than one session
  Repeats      31 more looks at those sources later in the same sessions
  Re-reading   about 20,465 tokens of output
```

That is one developer's real history, and 3% is a low number. **We want yours**, high or low, because it decides whether the rest gets built. `marrow audit --share` prints totals only, with no paths, URLs or content.

The audit changes nothing and sends nothing.

### What it counts

- **Read:** a tool call that opened a file or URL, including files named in shell commands such as `sed -n 1,40p src/a.ts`. Edits don't count.
- **Read again:** a session's first look at a source that a different, earlier session had read. A resumed or forked session counts as the same session as the one it came from, because it starts with that context.
- **Repeats:** the session's further looks at those same sources. They are listed separately because the session had already seen the source itself.
- **Tokens:** the size of what came back on those first looks, divided by 4. An estimate.
- **Changed in 0.1.1:** 0.1.0 counted repeats and forked sessions as "read again", so its percentages were too high. Please run the audit again if you used it.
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

When an agent opens a file, marrow will add what earlier sessions noted about it, next to the real result:

```text
marrow: 2 findings from earlier sessions
✓ holds (file unchanged): retries stay at 4, checkout gives up at 30 s. (claude, 3 days ago, #41)
⚠ file changed since: verify() ignores the timestamp. Check before relying on it. (codex, 9 days ago, #38)
```

Most memory tools store what was said. marrow also stores a fingerprint of the file each finding came from, so it can say when a finding may be out of date.

Not planned: a hosted service, a dashboard, or replacing your agents' own memory.

## Why Blood?

A hook runs on every tool call, so it has to be fast. In our tests, starting the program and looking up a finding in a 64 MB database took 2.2 ms at the 95th percentile on a laptop i3. Blood is early pre-alpha, so marrow pins its version, and its data will be a normal SQLite file you can open without marrow.

## Contributing

```sh
blood check && blood lint && blood test
```

Transcript formats change without notice. If the audit misses something in yours, open an issue with a made-up line that shows the shape. Please don't paste real transcripts, which can contain secrets.

## License

[MIT](LICENSE)
