#!/usr/bin/env bash
set -euo pipefail

repo=$(realpath "$(dirname "${BASH_SOURCE[0]}")/..")
temp=$(mktemp -d "${TMPDIR:-/tmp}/azithro-envrc.XXXXXX")
trap 'rm -rf -- "$temp"' EXIT
cd "$temp"
export HOME="$temp" XDG_CONFIG_HOME="$temp/config" AZITHRO_DEV_NVIM="$temp/bin/nvim"
mkdir bin
printf '#!/bin/sh\nexit 0\n' > "$AZITHRO_DEV_NVIM"
chmod +x "$AZITHRO_DEV_NVIM"
PATH_add() { export PATH="$1:$PATH"; }

export AZITHRO_TOOL_PROVIDER=nix AZITHRO_PACK_LOCK=/unused AZITHRO_JS_DEBUG_COMMAND=/unused
source "$repo/.envrc"
link="$XDG_CONFIG_HOME/azithro"
[[ $(readlink "$link") == "$(pwd -P)" && $(command -v nvim) == "$(realpath "$AZITHRO_DEV_NVIM")" ]]
[[ $NVIM_APPNAME == azithro && $AZITHRO_TOOL_PROVIDER == mason ]]
[[ -z ${AZITHRO_PACK_LOCK+x} && -z ${AZITHRO_JS_DEBUG_COMMAND+x} ]]

# An existing config or a dangling link must survive development setup.
rm "$link"
mkdir "$link"
touch "$link/keep"
source "$repo/.envrc" 2>warning
[[ ! -L "$link" && -f "$link/keep" && -s warning ]]
mv "$link" "$temp/saved"
ln -s missing "$link"
source "$repo/.envrc" 2>warning
[[ $(readlink "$link") == missing && -s warning ]]
