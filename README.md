# compare-personalities.sh

Compare core OpenClaw personality files (SOUL/USER/IDENTITY/TOOLS/MEMORY/AGENTS) across all local agent workspaces.

This script is useful when you maintain multiple OpenClaw agents (sub-agents) and want to quickly verify which workspaces share identical personality files, which differ, and which files are symlinks.

## What it does

- Scans OpenClaw workspaces under `~/.openclaw/`:
  - `~/.openclaw/workspace` (main agent)
  - `~/.openclaw/workspace-*` (sub-agent workspaces)
- Prints a fixed-width table:
  - Rows are the core personality files:
    - `IDENTITY.md`, `TOOLS.md`, `MEMORY.md`, `SOUL.md`, `USER.md`, `AGENTS.md`
  - Columns are the workspaces
  - Each cell is the **last 8 chars of md5** of that file (or `MISSING`)
  - If the file is a **symlink**, the hash is prefixed with `[s]`
  - Hashes that appear in multiple places are **color-grouped** consistently
- Prints a **master hash** for the table section (handy to see if anything changed)
- Lists `*.md` files in the script directory (`~/.openclaw/personalities/`) and shows their hashes:
  - Files whose content hash does **not** appear in any workspace are shown in **red** ("unused")
  - Prints a master hash for this section too

## Requirements

- bash
- coreutils: `md5sum`, `realpath`, `find`, `sort`, `awk`, `cat`, `cp`

## Usage

Run with defaults (base dir is `~/.openclaw`):

```bash
./compare-personalities.sh
```

Specify a different OpenClaw base directory:

```bash
./compare-personalities.sh /path/to/openclaw
```

Show help:

```bash
./compare-personalities.sh -h
```

### Print a single file from all workspaces (-c)

Cat one of the core files from every workspace and exit.

```bash
./compare-personalities.sh -c SOUL
./compare-personalities.sh -c USER
./compare-personalities.sh -c IDENTITY
./compare-personalities.sh -c TOOLS
./compare-personalities.sh -c MEMORY
./compare-personalities.sh -c AGENTS
```

Notes:
- The `-c` argument is case-insensitive.
- You may include the `.md` suffix (e.g. `SOUL.md`).

### Print a push command for a personality file (-p / -P)

`-p` / `-P` **does not modify anything**. It prints a copy-paste-safe shell snippet that would copy a file into all agent workspaces.

Supported inputs:
- `SOUL.md`, `SOUL-all.md`, `SOUL-*.md`   -> pushes as `SOUL.md` (includes main `workspace/`)
- `USER.md`, `USER-all.md`, `USER-*.md`   -> pushes as `USER.md` (includes main `workspace/`)
- `AGENTS.md`, `AGENTS-all.md`, `AGENTS-*.md` -> pushes as `AGENTS.md` (includes main `workspace/`)

Example:

```bash
./compare-personalities.sh -p ./SOUL-all.md
# then run the printed command if it looks correct
```

## Output interpretation

- Same hash (same color) across workspaces usually means the file contents are identical.
- `[s]` prefix indicates the file is a symlink; content might still be identical, but it is linked.
- `MISSING` means the file does not exist in that workspace.
- Master hashes are quick checksums for the whole section; if they change, something in the section changed.

## Notes / gotchas

- The help text inside the script currently says `compare-personality.sh` (singular), but the file is `compare-personalities.sh` (plural). Use the actual filename you have on disk.
- Color output uses ANSI escape codes, best viewed in a real terminal.

## License

Add a license file if you plan to publish this publicly.
