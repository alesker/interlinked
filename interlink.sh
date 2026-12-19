#!/usr/bin/env bash
set -e

fail() {
  echo "$1" >&2
  exit "${2:-1}"
}

usage="Usage: $0 [--check] <claude|opencode> ..."
shared=${HOME:?}/.agents
check_only=false
if [[ $1 == --check ]]; then
  check_only=true
  shift
fi
(($#)) || fail "$usage" 2

# Undo only what this run created, children first. Never remove recursively.
created=()
trap 'rm -fd -- "${created[@]}"' EXIT
trap 'exit 1' HUP INT TERM

ensure_dir() {
  [[ ! -L $1 ]] || fail "$1 is a symlink"
  [[ -d $1 ]] && return 0
  [[ $check_only == false ]] || fail "$1 is not a directory"
  mkdir -p -- "$1"
  created=("$1" "${created[@]}")
}

ensure_link() {
  [[ -e $1 ]] || fail "$1 does not exist"
  [[ -L $2 && $(readlink "$2") == "$1" ]] && return 0
  [[ $check_only == false ]] || fail "$2 does not point to $1"
  [[ ! -d $2 || -L $2 ]] || fail "$2 is a directory"
  ln -sn -- "$1" "$2"
  created=("$2" "${created[@]}")
}

link_claude() {
  local dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
  while [[ $dir == */ && $dir != / ]]; do
    dir=${dir%/}
  done
  ensure_dir "$dir"
  ensure_link "$shared/AGENTS.md" "$dir/CLAUDE.md"
  ensure_link "$shared/agents" "$dir/agents"
  ensure_link "$shared/skills" "$dir/skills"
}

link_opencode() {
  ensure_dir "$HOME/.config"
  ensure_dir "$HOME/.config/opencode"
  ensure_link "$shared/agents" "$HOME/.config/opencode/agents"
}

for harness in "$@"; do
  case $harness in
  claude) link_claude ;;
  opencode) link_opencode ;;
  -h | --help)
    echo "$usage"
    exit 0
    ;;
  *) fail "Unknown harness: $harness" 2 ;;
  esac
done
trap - EXIT
echo "All requested links are in place."
