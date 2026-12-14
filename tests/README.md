# Tests

Run the offline suite from the repository root with `bash tests/run.sh`. Add
`--smoke-mason` for the default provider or `--smoke` for the optional Nix
provider. `NVIM` selects the suite runner. `NVIM_TEST` optionally selects a
different binary for the full-plugin child.
Both must provide Neovim 0.13+ and `packlockfile` support. Use the unwrapped
executable (or the development `.envrc`) so the Home Manager wrapper does not
inject its own initialization.

The offline runner keeps `PATH` and starts each command with a clean environment,
a temporary `HOME` and private XDG search paths. This prevents installed modules
from taking precedence over the checkout even with `-u NONE`. The runner removes
its temporary tree on success or failure. The optional smoke runs afterward with
the caller's plugin search roots. Direct `nvim -l` commands bypass this isolation.

## Full-plugin smoke tests

Both modes require Git, a POSIX shell, `curl`, network access for Blink release
assets and any missing plugin sources, and a compatible native Blink Pairs
binary for the host. To run just the smoke from the repository root:

```sh
nvim --headless -u NONE -i NONE -l tests/smoke.lua mason
nvim --headless -u NONE -i NONE -l tests/smoke.lua
```

- `--smoke-mason` leaves `AZITHRO_TOOL_PROVIDER` unset in the child. It checks
  that Azithro selects Mason, prepends the disposable `mason/bin`, registers
  Mason commands, loads the LSP, tool installer and DAP integrations, and
  keeps `ts_ls` and `rust_analyzer` out of automatic enablement. It checks
  real Conform and nvim-lint command paths with no installed Mason packages.
  The driver disables registry refresh in memory. Headless mason-lspconfig
  skips server installs and Azithro leaves startup tool installs off.
- `--smoke` sets `AZITHRO_TOOL_PROVIDER=nix`, checks the external CodeLLDB
  adapter and fails if any Mason module loads.

Neither mode runs the Home Manager wrapper. `nix/check.nix` evaluates provider
and package selection in both deployment modes. Actual host builds, Mason tool
installation, LSP and debug sessions, Tree-sitter compilation and interactive
checks remain separate [C3–C5 checks](../NIX-READINESS.md#5-external-cutover-gates--remaining-work).
On NixOS, downloaded executables may need a compatible loader.

To additionally test the pinned Nix executable:

```sh
NVIM_TEST=/nix/store/av2v4vb2hg2p4d2bxwd4r69np0kisaln-neovim-unwrapped-ef3ae3d/bin/nvim \
  nvim --headless -u NONE -i NONE -l tests/smoke.lua
```

To test a separate Neovim 0.13+ binary, set `NVIM_TEST` to its executable path
(for example, an unwrapped build). `NVIM_TEST` must name one executable, not a
command plus arguments. A wrapped build is usable only if it honors the supplied
HOME/XDG environment and does not inject another config or overwrite the smoke
settings. `NVIM_TEST_TIMEOUT_MS` adjusts the child-process timeout; it defaults
to 15 minutes and must be at least 10 seconds. Neovim 0.13+ is required because
the smoke redirects the native `vim.pack` lock with the `packlockfile` option.

The smoke starts a fresh Neovim with the copied Azithro config and real ZPack,
`vim.pack`, and plugin code. It disables the experimental UI for headless mode,
fires `UIEnter` and `VeryLazy` manually,
requires Neotest before DAP, checks the configured adapters, TypeScript
preferences, Conform, Markview extras/Blink registration/buffer-local mappings,
and verifies every bundled lock revision in the fresh
native installation. It also exercises nvim-dap's real launch.json provider with
the Go/Rust/TypeScript examples, checks file edits and workspace switching, and
asserts shared defaults remain unchanged. These are discovery checks, not real
adapter/debuggee sessions. The offline suite separately validates launch example
structure, new mappings, and preservation of Cargo-generated configurations.
Both `vim.notify` errors and `nvim_echo` calls with `err=true` fail the test.
Blink Pairs must report `library_available() == true`; the smoke then runs its
real Rust parser on a delimiter fixture and asserts the native matching-pair
result. This verifies both the downloaded binary and actual native execution,
not just Lua module loading.

Isolation is mandatory: the child receives a temporary HOME and XDG config,
data, state, cache, config/data search paths, Git global config, TMPDIR, and
working directory. Only `init.lua`, `lua/`, `after/`, and the bundled lock are
copied; `.git` and `target` are excluded. The copied config tree and lock are
chmod read-only. `AZITHRO_PACK_LOCK` points into temporary state, and the test
checks the canonical and copied lock bytes remain unchanged. All child outputs,
including native packages and build products, are confined to the temporary
tree, which is removed after the run unless `AZITHRO_SMOKE_KEEP_TEMP=1` is set.
For Git command tracing, set `AZITHRO_SMOKE_GIT_TRACE=1`; with temp retention,
`git-trace.log` and `git-trace2.json` remain in the temporary root for inspection.

For speed, the test searches existing Neovim plugin checkouts (and optional
roots in the path-list variable `NVIM_TEST_PLUGIN_ROOTS`). A matching checkout
is inspected read-only with lazy Git fetching disabled. When its exact locked
tree is complete, the test copies that revision and any tags directly pointing
at it into a temporary shallow Git mirror, then adds a temporary
`GIT_CONFIG_GLOBAL` `url.*.insteadOf` rewrite. Mirrors use the requested branch
name when the checkout has that remote branch. `vim.pack` resolves branches
and semver tags before checking out the locked revision. The smoke rejects
empty working trees even if HEAD matches the lock. The native lock keeps the
upstream source URL. With complete mirrors for every plugin the child
disables lazy Git fetching to avoid repeated requests for shallow history.
An absent or incomplete mirror falls back to the locked upstream source with
lazy fetching enabled for partial clones. In either case, installation is a fresh native
`vim.pack` install into temporary XDG data; the user's plugin directories are
never used as install destinations.

The only mock is the `tree-sitter-manager` `setup()` entry point, which prevents
Tree-sitter parser downloads during smoke. ZPack, DAP, Neotest, Conform, Blink,
and completion are not stubbed. Blink's native release download is real; an HTTP
or release-asset failure fails smoke as a blocker rather than being skipped.
Downloads, installed plugins, and build products are confined to the temporary
smoke tree. The Blink shared-library inventory is diagnostic, not a performance
test.

## Git mirror failure investigation

The prior `.git`-only Blink checkout was caused by the smoke's local mirror,
not a bad source URL, inherited `GIT_WORK_TREE`, or an installed `vim.pack`
checkout defect. The child asserts `GIT_DIR` and `GIT_WORK_TREE` are unset. Git
tracing confirmed Git rewrote the HTTPS source to the matching Blink mirror,
while the fresh clone retained the original HTTPS `remote.origin.url`. The
mirror was created with `--no-tags`; Blink's spec uses
a `1.*` version range, so `vim.pack` could not resolve the matching `v1.10.2`
tag and never materialized `lua/blink/cmp/init.lua`. The pinned commit and its
full tree were present in the mirror; the missing tag ref was the fixture gap.

The fixture now mirrors tags pointing directly at the locked revision. The
smoke validates the actual pinned Blink Pairs release asset and native parser
execution on both the default installed Neovim and any selected `NVIM_TEST`
binary. It does not patch `package.path`, manually populate plugin trees, or
bypass ZPack.

## Other focused checks

`tests/keymaps.lua` runs in the offline suite. It feeds normal and visual keys
to Neovim and uses an in-memory clipboard provider for paste, delete and
path-copy checks. It also checks counts, selection retention, substitution,
centering, splits, tab pages and buffer navigation.
It expands a selection with the bundled Lua parser, checks that an unknown
filetype leaves the selection alone and visits both branches of an undo tree.

Both full-plugin smokes exercise the first surround edit (visual in Mason,
normal in Nix), replacement, deletion, native `s` and Blink's insert binding.
They add four Harpoon files, switch to a subdirectory, jump and cycle, reorder
the menu, switch projects and inspect WhichKey. To check persistence separately,
quit and reopen the same disposable app in the second project. Verify its first
slot, then `:cd` to a subdirectory of the first project and verify all four
slots in the edited order.

`tests/inlay-hints.lua` uses the locked Snacks toggles, Go and two real gopls
clients with `assignVariableTypes` enabled only in the fixture. It checks
window-local wrap, buffer overrides, returned hints and a full server restart.
Use an unwrapped binary and disposable HOME/XDG directories with `go` and
`gopls` on PATH:

```sh
NVIM_TEST_SNACKS_ROOT=/absolute/path/to/site/pack/core/opt/snacks.nvim \
  nvim --headless -u NONE -i NONE -n -l tests/inlay-hints.lua
```

With the same Snacks path, `tests/preferences.lua` starts disposable children
to test window, buffer and session controls, buffer deletion, saved background
and native session restore with and without `localoptions`:

```sh
NVIM_TEST_SNACKS_ROOT=/absolute/path/to/site/pack/core/opt/snacks.nvim \
  nvim --headless -u NONE -i NONE -n -l tests/preferences.lua
```

`tests/rust-discovery.lua` reproduces the pinned Rust adapter's cold-cache
directory-filter failure: synchronous Cargo metadata lookup cannot call
`vim.wait` from Neotest's fast-event scan. Azithro schedules that filter onto
the main loop without changing upstream files or target-directory semantics.
The optional regression uses real Cargo, Neotest, the Rust adapter, and a
preinstalled compiled Rust parser:

```sh
NVIM_TEST_PLUGIN_ROOT=/absolute/path/to/site/pack/core/opt \
NVIM_TEST_RUST_PARSER=/absolute/path/to/parser/rust.so \
  nvim --headless -u NONE -i NONE -l tests/rust-discovery.lua
```

Use `rust.dylib` on platforms/installations that produce that extension. The
plugin root must contain `neotest`, `neotest-rust`, `nvim-nio`, and `plenary.nvim`.
Run with an unwrapped Neovim and isolated XDG paths. Plugin checkouts and parser
are read-only inputs; the Cargo project, build output and test state are
disposable. It checks an actual fast-event scan, custom Cargo target exclusion,
inline Rust test discovery/execution, and the suite/rerun mappings. No parser
or plugin downloads, debugger sessions, or changes to the user's Rust project
are involved. The output-panel UI consumer is disabled for this headless test.

`tests/neotest.lua` runs offline and validates suite selection, monorepo/root
scope, cancellation, empty discovery, and rerun-last mappings. An optional
focused integration check uses real Neotest/Nio consumers with client fixtures:

```sh
NVIM_TEST_PLUGIN_ROOT=/absolute/path/to/site/pack/core/opt \
  nvim --headless -u NONE -i NONE -l tests/neotest-integration.lua
```

The root must contain `neotest`, `nvim-nio`, and `plenary.nvim` checkouts. Use an
unwrapped binary and isolated HOME/XDG paths. This checks native suite routing
and rerun argument/strategy retention for Go/Rust/Vitest fixture IDs; it does
not prove real test discovery, adapter execution, or debugger launches. It does
not install plugins or write to their checkouts.

`tests/formatting.lua` runs in the offline suite and checks format-on-save defaults,
buffer/session precedence, mappings, and explicit formatting while disabled.
An optional real-Conform test exercises actual save events and file contents
using a disposable formatter, with no downloads or LSP:

```sh
NVIM_TEST_CONFORM_ROOT=/absolute/path/to/conform.nvim \
  nvim --headless -u NONE -i NONE -l tests/formatting-integration.lua
```

Run from this repository with an unwrapped Neovim and isolated XDG config paths,
as for the offline suite. The checkout is read-only input; all fixture output is
temporary. This test is separate from the full-plugin smoke's installation path.

`tests/environment.lua` is an offline fixture test for Mason-owned command paths,
project-runtime separation, Rust discovery policy, TypeScript server selection, and the Nix path
without Mason loading. It does not build a dev shell or launch real servers.

The other standalone Lua tests can be run from the repository root with:

```sh
nvim --headless -u NONE -i NONE -l tests/runtime.lua
nvim --headless -u NONE -i NONE -l tests/pack.lua
nvim --headless -u NONE -i NONE -l tests/pack-integration.lua
nvim --headless -u NONE -i NONE -l tests/debug.lua
nvim --headless -u NONE -i NONE -l tests/native.lua
nvim --headless -u NONE -i NONE -l tests/markview.lua
```

`tests/native.lua` is an offline stub test for Blink Pairs first-install and
existing-library setup, config-option forwarding, failed-download errors, and
the ZPack build hook. The smoke test above separately downloads and executes the
real platform binary. `tests/envrc.sh` is a shell test and can be run directly.
