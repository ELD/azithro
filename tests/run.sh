#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if (( $# )); then
  printf 'Usage: bash tests/run.sh\n' >&2
  exit 2
fi

# -u NONE still searches installed configs and plugins on runtimepath.
temp=$(mktemp -d "${TMPDIR:-/tmp}/azithro-tests.XXXXXX")
trap 'rm -rf -- "$temp"' EXIT
temp=$(realpath "$temp")
offline() {
  env -i PATH="$PATH" HOME="$temp" TMPDIR="$temp" XDG_RUNTIME_DIR="$temp" \
    XDG_CONFIG_DIRS="$temp/config-dirs" XDG_DATA_DIRS="$temp/data-dirs" "$@"
}

for test in tests/*.lua; do
  printf 'Running %s\n' "$test"
  offline "${NVIM:-nvim}" --headless -u NONE -i NONE -n \
    --cmd 'lua vim.opt.rtp:prepend(vim.fn.getcwd())' -l "$test"
done
offline bash tests/envrc.sh
printf 'Offline checks passed.\n'
