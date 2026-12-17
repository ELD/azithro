#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'deployed-provider: %s\n' "$*" >&2
  exit 1
}

wrapper=${AZITHRO_DEPLOYED_NVIM:-/etc/profiles/per-user/${USER:-$(id -un)}/bin/nvim}
[[ -x "$wrapper" ]] || fail "set AZITHRO_DEPLOYED_NVIM to the deployed Home Manager nvim wrapper"

app=$(sed -n "s/^export NVIM_APPNAME='\([^']*\)'$/\1/p" "$wrapper" | sed -n '1p')
provider=$(sed -n "s/^export AZITHRO_TOOL_PROVIDER='\([^']*\)'$/\1/p" "$wrapper" | sed -n '1p')
source_lock=$(sed -n "s/^export AZITHRO_PACK_LOCK='\([^']*\)'$/\1/p" "$wrapper" | sed -n '1p')
[[ -n "$app" ]] || fail "could not read NVIM_APPNAME from $wrapper"
[[ "$provider" == mason ]] || fail "expected a Mason wrapper, found ${provider:-no provider}"
[[ -n "$source_lock" && -f "$source_lock" ]] || fail "deployed plugin lock not found"

config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
source_config="$config_home/$app"
source_data="$data_home/$app"
[[ -e "$source_config" ]] || fail "deployed config not found: $source_config"
[[ -d "$source_data" ]] || fail "deployed plugin and Mason data not found: $source_data"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/azithro-w6.XXXXXX")
cleanup() {
  rm -rf -- "$tmp"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$tmp/bin" "$tmp/config" "$tmp/data" "$tmp/state/$app" \
  "$tmp/cache" "$tmp/runtime" "$tmp/tmp" "$tmp/config-dirs" "$tmp/data-dirs"
chmod 700 "$tmp/runtime" "$tmp/tmp"
ln -s "$source_config" "$tmp/config/$app"

if command -v ditto >/dev/null 2>&1; then
  ditto --clone "$source_data" "$tmp/data/$app"
else
  cp -R "$source_data" "$tmp/data/$app"
fi
cp "$source_lock" "$tmp/state/$app/nvim-pack-lock.json"

sed 's|^export AZITHRO_PACK_LOCK=.*$|export AZITHRO_PACK_LOCK="$XDG_STATE_HOME/$NVIM_APPNAME/nvim-pack-lock.json"|' \
  "$wrapper" > "$tmp/bin/nvim"
chmod 700 "$tmp/bin/nvim"

printf 'Using deployed %s/Mason config and a disposable copy of its plugins, tools, and lock.\n' "$app"
printf 'Temporary XDG state is removed when Neovim exits.\n'
env \
  HOME="$HOME" \
  XDG_CONFIG_HOME="$tmp/config" \
  XDG_DATA_HOME="$tmp/data" \
  XDG_STATE_HOME="$tmp/state" \
  XDG_CACHE_HOME="$tmp/cache" \
  XDG_RUNTIME_DIR="$tmp/runtime" \
  XDG_CONFIG_DIRS="$tmp/config-dirs" \
  XDG_DATA_DIRS="$tmp/data-dirs" \
  TMPDIR="$tmp/tmp" \
  "$tmp/bin/nvim" "$@"
