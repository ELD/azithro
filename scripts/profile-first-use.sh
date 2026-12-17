#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if (( $# < 1 || $# > 2 )) || [[ "$1" != lsp && "$1" != test && "$1" != debug ]]; then
  printf 'Usage: scripts/profile-first-use.sh {lsp|test|debug} [source-file]\n' >&2
  exit 2
fi

repo=$(pwd)
nvim_bin=${NVIM:-nvim}
app_name=${NVIM_APPNAME:-azithro}
mode=$1
source_file=${2:-test-workflows/rust/src/main.rs}
profile_dir=${AZITHRO_PROFILE_DIR:-"${TMPDIR:-/tmp}/azithro-profile-$(date +%Y%m%d-%H%M%S)"}

if [[ "$source_file" != /* ]]; then
  source_file="$repo/$source_file"
fi
if [[ ! -r "$source_file" ]]; then
  printf 'Source file is not readable: %s\n' "$source_file" >&2
  exit 2
fi

mkdir -p "$profile_dir"
log="$profile_dir/$mode-first-use.log"
helper="$repo/scripts/profile-first-use.lua"
if [[ "$mode" == debug ]]; then
  helper="$repo/scripts/profile-debug.lua"
  lua_call="lua dofile('$helper').run()"
  success_var=azithro_profile_debug_ok
else
  lua_call="lua dofile('$helper').first_${mode}()"
  success_var="azithro_profile_${mode}_ok"
fi
success_check="lua if vim.g.$success_var ~= true then vim.cmd('cquit 1') end"
args=(--headless --startuptime "$log")

if [[ "$mode" == lsp ]]; then
  args+=(--cmd 'lua vim.api.nvim_create_autocmd("LspAttach", { callback = function(args) if args.buf == vim.api.nvim_get_current_buf() then vim.g.azithro_profile_lsp_attach_ns = vim.uv.hrtime() end end })')
fi

NVIM_APPNAME="$app_name" AZITHRO_PROFILING=1 "$nvim_bin" \
  "${args[@]}" "$source_file" -c "$lua_call" -c "$success_check" -c 'qa!'
printf 'Startup log: %s\n' "$log"
