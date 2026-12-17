#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if (( $# > 1 )); then
  printf 'Usage: scripts/profile-startup.sh [source-file]\n' >&2
  exit 2
fi

repo=$(pwd)
nvim_bin=${NVIM:-nvim}
app_name=${NVIM_APPNAME:-azithro}
runs=${AZITHRO_PROFILE_RUNS:-5}
source_file=${1:-test-workflows/rust/src/main.rs}
profile_dir=${AZITHRO_PROFILE_DIR:-"${TMPDIR:-/tmp}/azithro-profile-$(date +%Y%m%d-%H%M%S)"}

if [[ ! "$runs" =~ ^[1-9][0-9]*$ ]]; then
  printf 'AZITHRO_PROFILE_RUNS must be a positive integer\n' >&2
  exit 2
fi

if [[ "$source_file" != /* ]]; then
  source_file="$repo/$source_file"
fi
if [[ ! -r "$source_file" ]]; then
  printf 'Source file is not readable: %s\n' "$source_file" >&2
  exit 2
fi

mkdir -p "$profile_dir"
printf 'Neovim: '
"$nvim_bin" --version | sed -n '1p'
printf 'App: %s\n' "$app_name"
printf 'Project: %s\n' "$repo"
printf 'Lock SHA-256: '
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum nvim-pack-lock.json | awk '{ print $1 }'
else
  shasum -a 256 nvim-pack-lock.json | awk '{ print $1 }'
fi
printf 'Logs: %s\n' "$profile_dir"

for mode in empty source; do
  for ((run = 1; run <= runs; run++)); do
    log="$profile_dir/$mode-$run.log"
    args=()
    if [[ "$mode" == source ]]; then
      args=("$source_file")
    fi
    NVIM_APPNAME="$app_name" AZITHRO_PROFILING=1 "$nvim_bin" \
      --headless --startuptime "$log" "${args[@]}" -c 'qa!'
    elapsed=$(awk '$0 ~ /--- NVIM STARTED ---/ { print $1; exit }' "$log")
    if [[ -z "$elapsed" ]]; then
      printf 'No startup marker in %s\n' "$log" >&2
      exit 1
    fi
    printf '%s %d: %s ms\n' "$mode" "$run" "$elapsed"
  done
done
