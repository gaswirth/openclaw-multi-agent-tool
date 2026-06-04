#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="/mnt/rawrfiles/.openclaw"

print_push_cmd() {
  # print_push_cmd <local_file> <target_name> <include_main:0|1>
  local local_file="$1" target_name="$2" include_main="${3:-0}"

  if [[ ! -e "$local_file" ]]; then
    echo "push source file not found: $local_file" >&2
    exit 2
  fi

  # Resolve to absolute path for a copy-paste-safe command
  local abs
  abs="$(realpath "$local_file")"

  # Sub-agent workspaces are named workspace-<subagentId>
  echo "# Push $(basename "$abs") -> <agent workspace>/$target_name"
  echo "# Run this to perform the actual push action"
  if [[ "$include_main" == "1" ]]; then
    echo "for ws in \"$BASE_DIR\"/workspace \"$BASE_DIR\"/workspace-*; do"
  else
    echo "for ws in \"$BASE_DIR\"/workspace-*; do"
  fi
  echo "  [[ -d \"\$ws\" ]] || continue"
  echo "  cp -f -- \"$abs\" \"\$ws/$target_name\""
  echo "done"
}

usage() {
  cat <<EOF
compare-personality-files.sh [options] [base_dir]

Compares core personality files across OpenClaw workspaces.

Options:
  -h, --help            Show this help
  -c <name>             Cat <name> from all workspaces and exit.
                        name: IDENTITY|TOOLS|MEMORY|SOUL|USER|AGENTS (optionally with .md)
  -s, --subagents-only    With -p/-P, exclude the main agent (workspace/) from the push.
  -p <file>             Print a command that pushes <file> into agent workspaces (printed-only).
  -P <file>             Alias for -p.
                        Supports:
                          - SOUL.md   | SOUL-all.md   | SOUL-*.md    -> SOUL.md   (pushes to ALL agents by default, use -s to exclude main)
                          - AGENTS.md | AGENTS-all.md | AGENTS-*.md  -> AGENTS.md (pushes to ALL agents by default, use -s to exclude main)
                          - USER.md   | USER-all.md   | USER-*.md    -> USER.md   (pushes to ALL agents by default, use -s to exclude main)
                        Does not perform the push.

Args:
  base_dir              OpenClaw base directory (default: /mnt/rawrfiles/.openclaw)
EOF
}

PUSH_FILE=""
CAT_NAME=""
PUSH_SUBNLY=0

# Parse args
while (( $# )); do
  case "$1" in
    -h|--help) usage; exit 0;;
    -c)
      shift
      [[ $# -gt 0 ]] || { echo "-c requires a name argument" >&2; exit 2; }
      CAT_NAME="$1"
      shift
      ;;
    -s|--subagents-only)
      PUSH_SUBNLY=1
      shift
      ;;
    -p|-P)
      shift
      [[ $# -gt 0 ]] || { echo "-p requires a file argument" >&2; exit 2; }
      PUSH_FILE="$1"
      shift
      ;;
    --) shift; break;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2;;
    *) BASE_DIR="$1"; shift;;
  esac
done
# If there is a trailing positional after --
if (( $# )); then BASE_DIR="$1"; fi

if [[ -n "$PUSH_FILE" && -n "$CAT_NAME" ]]; then
  echo "Use only one of -p or -c" >&2
  exit 2
fi

if [[ -n "$CAT_NAME" ]]; then
  n="${CAT_NAME^^}"
  n="${n%.MD}"

  target=""
  case "$n" in
    IDENTITY) target="IDENTITY.md";;
    TOOLS)    target="TOOLS.md";;
    MEMORY)   target="MEMORY.md";;
    SOUL)     target="SOUL.md";;
    USER)     target="USER.md";;
    AGENT|AGENTS) target="AGENTS.md";;
    *)
      echo "Unknown -c target: $CAT_NAME (expected IDENTITY|TOOLS|MEMORY|SOUL|USER|AGENTS)" >&2
      exit 2
      ;;
  esac

  mapfile -t FOUND_WORKSPACES < <(find "$BASE_DIR" -maxdepth 1 -type d -name 'workspace*' -printf '%f\n' | sort)

  WORKSPACES=()
  for ws in "${FOUND_WORKSPACES[@]}"; do [[ "$ws" == "workspace" ]] && WORKSPACES+=("$ws"); done
  for ws in "${FOUND_WORKSPACES[@]}"; do [[ "$ws" == "workspace" ]] && continue; WORKSPACES+=("$ws"); done

  for ws in "${WORKSPACES[@]}"; do
    p="$BASE_DIR/$ws/$target"

    agent_label="$ws"
    if [[ "$ws" == "workspace" ]]; then
      agent_label="main agent"
    elif [[ "$ws" == workspace-* ]]; then
      agent_label="${ws#workspace-} agent"
    fi

    echo "===== $target for $agent_label ($ws) ====="
    if [[ -e "$p" ]]; then
      cat "$p"
    else
      echo "MISSING: $p"
    fi
    echo
  done
  exit 0
fi

# If -p was provided, only print the push command and exit.
if [[ -n "$PUSH_FILE" ]]; then
  bn="$(basename -- "$PUSH_FILE")"
  case "$bn" in
    # SOUL.md is shared across all agents (use -s to exclude main)
    SOUL.md|SOUL-all.md|SOUL-*.md)
      print_push_cmd "$PUSH_FILE" "SOUL.md" $((1 - PUSH_SUBNLY))
      exit 0
      ;;
    # AGENTS.md is shared across all agents (use -s to exclude main)
    AGENTS.md|AGENTS-all.md|AGENTS-*.md)
      print_push_cmd "$PUSH_FILE" "AGENTS.md" $((1 - PUSH_SUBNLY))
      exit 0
      ;;
    # USER.md should also be pushed to all agents (use -s to exclude main)
    USER.md|USER-all.md|USER-*.md)
      print_push_cmd "$PUSH_FILE" "USER.md" $((1 - PUSH_SUBNLY))
      exit 0
      ;;
    *)
      echo "-p only supports SOUL.md | SOUL-all.md | SOUL-*.md | AGENTS.md | AGENTS-all.md | AGENTS-*.md | USER.md | USER-all.md | USER-*.md (got: $bn)" >&2
      exit 2
      ;;
  esac
fi


# One row per file, one column per workspace dir.
# Cell = last 8 of md5; if the file is a symlink prepend "[s]".
# Order matters: keep USER.md and AGENTS.md as the last two rows in the table.
# Preference: keep SOUL.md right before USER.md.
FILES=(IDENTITY.md TOOLS.md MEMORY.md SOUL.md USER.md AGENTS.md)

mapfile -t FOUND_WORKSPACES < <(find "$BASE_DIR" -maxdepth 1 -type d -name 'workspace*' -printf '%f\n' | sort)

# Put "workspace" first (the main workspace)
WORKSPACES=()
for ws in "${FOUND_WORKSPACES[@]}"; do [[ "$ws" == "workspace" ]] && WORKSPACES+=("$ws"); done
for ws in "${FOUND_WORKSPACES[@]}"; do [[ "$ws" == "workspace" ]] && continue; WORKSPACES+=("$ws"); done

# ANSI colors
RESET=$'\033[0m'
UNUSED_COLOR=$'\033[31m'
# Palette for hash-groups (avoid red; red is reserved for UNUSED)
PALETTE=(
  $'\033[32m'  $'\033[33m'  $'\033[34m'  $'\033[35m'  $'\033[36m'
  $'\033[92m'  $'\033[93m'  $'\033[94m'  $'\033[95m'  $'\033[96m'
)

md5_last8() {
  # md5_last8 <path>
  md5sum "$1" | awk '{h=$1; print substr(h, length(h)-7, 8)}'
}

md5_last10_of_string() {
  # md5_last10_of_string <string>
  # returns last 10 chars of md5(string)
  printf '%s' "$1" | md5sum | awk '{h=$1; print substr(h, length(h)-9, 10)}'
}

# Column widths (fixed-width table; avoids tab-stop issues)
FILE_W=12

declare -a COL_W=()
for ws in "${WORKSPACES[@]}"; do
  w=${#ws}
  # allow 8-char hash + optional "[s]" => 11
  (( w < 11 )) && w=11
  COL_W+=("$w")
done

pad() {
  local n="$1"
  (( n <= 0 )) && return 0
  printf '%*s' "$n" ''
}

print_cell() {
  # print_cell <text> <width> [<color>]
  local text="$1" width="$2" color="${3:-}"
  local tlen=${#text}

  if [[ -n "$color" ]]; then
    printf "%s%s%s" "$color" "$text" "$RESET"
  else
    printf "%s" "$text"
  fi

  pad "$(( width - tlen ))"
}

# Collect hashes/texts for all workspace files first (so we can color consistently)
declare -A CELL_HASH=()    # key: "<file>|<ws>" => hash (or MISSING)
declare -A CELL_TEXT=()    # key: "<file>|<ws>" => displayed text

declare -A GLOBAL_COUNT=()  # hash => count across whole table

a_key() { printf '%s|%s' "$1" "$2"; }

for f in "${FILES[@]}"; do
  for ws in "${WORKSPACES[@]}"; do
    p="$BASE_DIR/$ws/$f"

    islink=0
    if [[ -L "$p" ]]; then islink=1; fi

    if [[ -e "$p" ]]; then
      h="$(md5_last8 "$p")"
      if (( islink == 1 )); then
        t="[s]${h}"
      else
        t="$h"
      fi
    else
      h="MISSING"
      t="MISSING"
    fi

    k="$(a_key "$f" "$ws")"
    CELL_HASH["$k"]="$h"
    CELL_TEXT["$k"]="$t"
    # CELL_ISLINK["$k"]="$islink"

    if [[ "$h" != "MISSING" ]]; then
      ((GLOBAL_COUNT["$h"]++)) || true
    fi
  done
done

# Assign one color per duplicated hash (global, consistent)
declare -A COLOR_FOR_HASH=()
color_i=0
for h in "${!GLOBAL_COUNT[@]}"; do
  if (( GLOBAL_COUNT["$h"] > 1 )); then
    COLOR_FOR_HASH["$h"]="${PALETTE[$((color_i % ${#PALETTE[@]}))]}"
    ((color_i++)) || true
  fi
done

# Header
printf "%-${FILE_W}s  " "file"
for i in "${!WORKSPACES[@]}"; do
  print_cell "${WORKSPACES[$i]}" "${COL_W[$i]}"
  printf "  "
done
printf "\n"

# Table
for f in "${FILES[@]}"; do
  printf "%-${FILE_W}s  " "$f"
  for i in "${!WORKSPACES[@]}"; do
    ws="${WORKSPACES[$i]}"
    k="$(a_key "$f" "$ws")"
    h="${CELL_HASH[$k]}"
    t="${CELL_TEXT[$k]}"
    c="${COLOR_FOR_HASH[$h]:-}"
    print_cell "$t" "${COL_W[$i]}" "$c"
    printf "  "
  done
  printf "\n"
done

# Master hash for the table section (concat all cell hashes in row-major order, md5, last 10 chars)
table_concat=""
for f in "${FILES[@]}"; do
  for ws in "${WORKSPACES[@]}"; do
    k="$(a_key "$f" "$ws")"
    h="${CELL_HASH[$k]}"
    table_concat+="$h"
  done
done
TABLE_MASTER="$(md5_last10_of_string "$table_concat")"
printf "master hash: %s\n" "$TABLE_MASTER"

# Blank line, then list personality files (color by hash-group; unused in red)
printf "\n"
printf "personality files (%s):\n" "$SCRIPT_DIR"

mapfile -t PFILES < <(
  find "$SCRIPT_DIR" -maxdepth 1 -type f -name '*.md' -printf '%f\n' |
    awk -F'-' '
      {
        pref=$1
        w=99
        if (pref=="SOUL") w=1
        else if (pref=="USER") w=2
        else if (pref=="AGENTS") w=3
        else if (pref=="IDENTITY") w=4
        else if (pref=="TOOLS") w=5
        else if (pref=="MEMORY") w=6
        printf "%02d\t%s\n", w, $0
      }
    ' |
    sort -n -k1,1 -k2,2 |
    cut -f2-
)

# Width for personality filenames
PF_W=0
for pf in "${PFILES[@]}"; do
  (( ${#pf} > PF_W )) && PF_W=${#pf}
done
(( PF_W < 16 )) && PF_W=16

declare -A P_HASH=()       # personality file => hash

target_for_pf() {
  local pf="$1"
  case "$pf" in
    SOUL-*.md) echo "SOUL.md";;
    USER-*.md) echo "USER.md";;
    IDENTITY-*.md) echo "IDENTITY.md";;
    TOOLS-*.md) echo "TOOLS.md";;
    AGENTS-*.md) echo "AGENTS.md";;
    MEMORY-*.md) echo "MEMORY.md";;
    *) echo "";;
  esac
}

for pf in "${PFILES[@]}"; do
  p="$SCRIPT_DIR/$pf"
  h="$(md5_last8 "$p")"
  P_HASH["$pf"]="$h"

  used=0
  if [[ -n "${GLOBAL_COUNT[$h]:-}" ]]; then
    used=1
  fi

  printf "%-${PF_W}s  " "$pf"
  if (( used == 1 )); then
    c="${COLOR_FOR_HASH[$h]:-}"
    print_cell "$h" 8 "$c"
  else
    print_cell "$h" 8 "$UNUSED_COLOR"
  fi
  printf "\n"
done

# Master hash for the personality files section (concat all file hashes, md5, last 10 chars)
pf_concat=""
for pf in "${PFILES[@]}"; do
  pf_concat+="${P_HASH[$pf]}"
done
PF_MASTER="$(md5_last10_of_string "$pf_concat")"
printf "master hash: %s\n" "$PF_MASTER"

