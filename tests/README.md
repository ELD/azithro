# Checking the configuration

Run `bash tests/run.sh` from the repo root with an unwrapped Neovim 0.13+
on `PATH`, or set `NVIM` to its absolute path. Each Lua file runs in a fresh
Neovim process with a temporary home and private XDG search paths. The checks
run offline and use stand-ins for plugins.

## Identify the editor under test

Run these commands inside the editor you normally start at the project root:

```vim
:version
:lua print(vim.v.progpath, vim.env.NVIM_APPNAME or "nvim", vim.fn.resolve(vim.fn.stdpath("config")))
:pwd
:AzithroHealth
```

Record the provider and active lock from the health report. If the deployed
config predates `:AzithroHealth`, record that gap and check the wrapper's
provider settings. A Home Manager deployment can use an older config and a
writable lock that differs from both the packaged lock and the checkout.
Set `active_lock` to the path reported by the editor. Compare it with the
checkout before comparing timings:

```sh
shasum -a 256 nvim-pack-lock.json "$active_lock"
```

Run the same project under each app separately when checking a change before
deployment.

See [deployed workflow validation](../docs/WORKFLOW-VALIDATION.md) for the
disposable Mason launcher, project examples and results.

## Try a clean startup

To check a plugin update, open a disposable copy from the repo root. This needs
network access and can download plugins, native binaries, parsers and language servers.
Use an unwrapped Neovim so a Home Manager wrapper cannot supply its own config.

```sh
(
  set -e
  tmp=$(mktemp -d)
  trap 'rm -rf -- "$tmp"' EXIT
  mkdir -p "$tmp/.config/nvim"
  cp -R init.lua lua nvim-pack-lock.json "$tmp/.config/nvim/"
  cd "$tmp"
  env -i HOME="$tmp" PATH="$PATH" TERM="$TERM" TMPDIR="$tmp" \
    XDG_CONFIG_DIRS="$tmp/config" XDG_DATA_DIRS="$tmp/data" XDG_RUNTIME_DIR="$tmp" \
    AZITHRO_PACK_LOCK="$tmp/state/lock.json" "${NVIM:-nvim}"
)
```

Check `:messages` for startup errors and `:AzithroHealth` for the provider
and tool paths. Mason is the default. To try the external provider, add
`AZITHRO_TOOL_PROVIDER=nix` after `env -i`. Quitting removes the copy.
