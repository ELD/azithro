#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

nvim=${NVIM:-nvim}
if [[ ${1:-} != "" && ${1:-} != "--smoke" && ${1:-} != "--smoke-mason" ]] || [[ $# -gt 1 ]]; then
  printf 'Usage: bash tests/run.sh [--smoke | --smoke-mason]\n' >&2
  exit 2
fi

# Even with -u NONE, Neovim searches the user's runtimepath before package.path.
# Keep the caller's plugin search roots available to the optional smoke test.
(
  temp=$(mktemp -d "${TMPDIR:-/tmp}/azithro-offline.XXXXXX")
  trap 'rm -rf -- "$temp"' EXIT
  offline() {
    env -i PATH="$PATH" HOME="$temp" TMPDIR="$temp" XDG_RUNTIME_DIR="$temp" \
      XDG_CONFIG_DIRS="$temp/config-dirs" XDG_DATA_DIRS="$temp/data-dirs" "$@"
  }
  for test in syntax runtime keymaps highlighting pack debug project-launch environment formatting neotest native markview pack-integration; do
    offline "$nvim" -n -i NONE --headless -u NONE -l "tests/$test.lua"
  done
  offline bash tests/envrc.sh
)

case ${1:-} in
  --smoke) "$nvim" -n -i NONE --headless -u NONE -l tests/smoke.lua ;;
  --smoke-mason) "$nvim" -n -i NONE --headless -u NONE -l tests/smoke.lua mason ;;
esac
