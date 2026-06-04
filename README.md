# compare-personality-files.sh

_Forked from https://github.com/CDNsun/openclaw-multi-agent-tool_

Compare the **contents** of OpenClaw personality files across all local agent workspaces.

This is a fast way to verify that your main workspace and sub-agent workspaces are consistent (or intentionally different) without manually opening files.

## What it does (high level)

- Scans OpenClaw workspaces under `~/.openclaw/`:
  - `~/.openclaw/workspace` (main agent)
  - `~/.openclaw/workspace-*` (sub-agent workspaces)
- Prints a fixed-width, color-grouped table showing which workspaces have identical file contents.

## Requirements

- bash
- coreutils: `md5sum`, `realpath`, `find`, `sort`, `awk`, `cat`, `cp`

## Usage

Default (base dir is `~/.openclaw`):

```bash
./compare-personality-files.sh
```

Specify a different OpenClaw base directory:

```bash
./compare-personality-files.sh /path/to/openclaw
```

Show help:

```bash
./compare-personality-files.sh -h
```

### Cat one personality file from all workspaces (-c)

```bash
./compare-personality-files.sh -c SOUL
./compare-personality-files.sh -c USER
./compare-personality-files.sh -c IDENTITY
./compare-personality-files.sh -c TOOLS
./compare-personality-files.sh -c MEMORY
./compare-personality-files.sh -c AGENTS
```

Notes:
- The `-c` argument is case-insensitive.
- You may include the `.md` suffix (e.g. `SOUL.md`).

### Print a push command (-p / -P)

`-p` / `-P` **does not change anything**. It prints a copy-paste-safe shell snippet that would copy a file into all agent workspaces.

Supported inputs:
- `SOUL.md`, `SOUL-all.md`, `SOUL-*.md` -> pushes as `SOUL.md` (includes main `workspace/`)
- `USER.md`, `USER-all.md`, `USER-*.md` -> pushes as `USER.md` (includes main `workspace/`)
- `AGENTS.md`, `AGENTS-all.md`, `AGENTS-*.md` -> pushes as `AGENTS.md` (includes main `workspace/`)

Example:

```bash
./compare-personality-files.sh -p ./SOUL-all.md
# review the printed snippet, then run it if it looks correct
```

## Detailed output description

### Table rows (files compared)

The script compares these core files (one row each):

- `IDENTITY.md`
- `TOOLS.md`
- `MEMORY.md`
- `SOUL.md`
- `USER.md`
- `AGENTS.md`

Each cell shows:

- the **last 8 characters of md5(file contents)**, or
- `MISSING` if the file does not exist in that workspace.

Hashes that appear in multiple places are grouped with the same ANSI color to make matches obvious.

### Master hashes

The script prints:

- `master hash: <...>` for the workspace comparison table
- `master hash: <...>` for the local `personality-files/*.md` listing

These are quick checksums so you can detect any change between runs.

### Symlinks

If a workspace file is a symlink, the table cell is prefixed with `[s]`.

Important note: in practice, OpenClaw **ignores symlinks for some personality files**, so symlinks are not a reliable way to share personality files between workspaces. Prefer copying the real files (for example by using the printed `-p/-P` push snippet) and avoid symlinks.

## License

MIT License

Copyright (c) 2026 CDNsun

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
