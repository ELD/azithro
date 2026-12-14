# Azithro

A small Neovim distribution that uses `zpack.nvim` to wrap Neovim's native `vim.pack` package manager with lazy-loading niceties. The name comes from `Z-Pak`, the common name for Azithromycin antibiotics.

Azithro is aimed at day-to-day Rust, Go, TypeScript, API, and debugging workflows without becoming a large framework.

See the [keymap cheatsheet](CHEATSHEET.md) for shortcuts grouped by workflow.
For the Nix loading diagram and update workflow, read
[How Azithro fits into nixos-config](nix/HOW-IT-WORKS.md).

## Goals

- Keep the config readable and modular.
- Prefer focused plugins over all-in-one language bundles.
- Use Neovim's modern LSP configuration model.
- Provide a ready Rust, Go, and TypeScript editing baseline.
- Include formatting, linting, testing, DAP, Git, and HTTP tooling.
- Keep UI polish centered around `snacks.nvim`, `blink.cmp`, and `lualine.nvim`.

## Requirements

- Neovim 0.13+ with `vim.pack` and the `packlockfile` option (tested with pinned nightlies).
  Stable Neovim 0.12.5 does not provide the writable-lock support this config needs.
- A Nerd Font for icons and statusline glyphs.
- `git`, `curl`, the tree-sitter CLI, and common build tools for language servers and parsers.

Recommended external tools:

See the [external dependency audit](docs/DEPENDENCY-AUDIT.md) for the locked-plugin
requirements, optional-tool gaps, and pending provisioning decisions.

- Rust: `rustup`, `cargo`, `rustfmt`, `clippy`
- Go: `go`
- TypeScript: `node`, `npm`, `pnpm`, or `yarn`
- API/WebSocket: `websocat` or `wscat`

Standalone usage and the Home Manager wrapper default to Mason. Language servers
are ensured automatically; run `:MasonToolsInstall` explicitly for formatters,
linters and debug adapters. Use `:Mason` to inspect and update Mason-managed
tools. The Home Manager wrapper uses Nix for base utilities and runtime/build
prerequisites, not editor tools. Plugins remain managed by ZPack in either mode.
Other users can select `programs.azithro.toolProvider = "nix"` in Home Manager
(or `AZITHRO_TOOL_PROVIDER=nix` for standalone use) and provision editor tools
externally. Mason remains the default.

The default workflow uses one global Home Manager configuration: run `nvim`
normally to inherit global tools and exported environment variables. Project
dev shells are optional, not required. See
[global and optional project environments](docs/PROJECT-ENVIRONMENTS.md) for
provider precedence, restart behavior, and optional `nix develop` usage.

Implementation progress and cutover gates live in [NIX-READINESS.md](NIX-READINESS.md).
Prioritized post-validation workflow improvements live in [BACKLOG.md](BACKLOG.md).

## Check the running editor

Run `:AzithroHealth` in the affected buffer. The read-only split shows the
executable, resolved config, data directory, active lock, provider, clients
and roots, formatter and linter order, adapter paths and missing commands.
Press `q` to close. Paths show current resolution, not a successful tool launch,
authenticated GitHub session, working clipboard or installed Rust components.

The `azithro` development app and managed `nvim` app have separate data
directories. Mason ensures configured servers at interactive startup, but
`mason-tool-installer` has `run_on_start = false`. Run `:MasonToolsInstall`
in each Mason app you use, restart and compare the reports. A system `dlv`
can satisfy Go's PATH lookup even when Mason lacks Delve. A system `gofumpt`
cannot satisfy Conform's explicit Mason path. With the optional Nix provider,
supply external tools and the indicated debugger settings before launching.

## Structure

```text
init.lua
lua/config/
  autocmds.lua
  editor.lua
  keymaps.lua
  lsp.lua
lua/plugins/
  api.lua
  blink/
  conform.lua
  dap.lua
  gitsigns.lua
  lint.lua
  lualine.lua
  mason-tools.lua
  neotest.lua
  rust.lua
  snacks.lua
  treesitter-manager.lua
  trouble.lua
  typescript.lua
  which-key.lua
```

## Language Support

### Rust

Rust support leans on `rustaceanvim` rather than a plain `rust_analyzer` setup.

- LSP: `rustaceanvim` with `rust-analyzer`
- Formatting: `rustfmt` through `conform.nvim`
- Checks: `clippy` via rust-analyzer settings
- Debugging: `codelldb` through `nvim-dap`
- Testing: `neotest-rust`
- Syntax: Treesitter `rust`

### Go

Go support intentionally uses a minimal, composable stack rather than a dedicated Go workflow plugin:

- LSP: `gopls`
- Formatting: `goimports` and `gofumpt` through `conform.nvim`
- Debugging: `delve` through `nvim-dap-go`
- Testing: `neotest-golang`
- Syntax: Treesitter parsers for `go`, `gomod`, `gosum`, and `gowork`

This keeps Go behavior aligned with the rest of the distro: LSP for language intelligence, Conform for formatting, DAP for debugging, and Neotest for tests.

Future expansion could add `ray-x/go.nvim` if Go-specific commands become important, such as struct tag editing, coverage helpers, `GoImpl`, `GoIfErr`, `GoModTidy`, or richer Go test commands.

### TypeScript

TypeScript support uses `typescript-tools.nvim` instead of directly enabling `ts_ls`.

- LSP: `typescript-tools.nvim`
- ESLint diagnostics and fixes: ESLint LSP (the single ESLint owner)
- Formatting: `prettierd` or `prettier` through `conform.nvim`
- Debugging: `js-debug-adapter` through `nvim-dap`
- Testing: `neotest-vitest`
- Syntax: Treesitter `typescript`, `tsx`, and `javascript`

Useful TypeScript mappings:

- `<leader>co`: organize imports
- `<leader>cM`: add missing imports
- `<leader>cu`: remove unused
- `<leader>cF`: fix all
- `<leader>cT`: rename file

## LSP

Mason is the default in standalone use and under the Home Manager wrapper.
Language servers are ensured automatically with `mason-lspconfig.nvim`; use
`:MasonToolsInstall` for the other configured tools and `:Mason` to manage or
update Mason packages. The optional `AZITHRO_TOOL_PROVIDER=nix` mode is for
setups that provision all required editor tools externally (Home Manager:
`programs.azithro.toolProvider = "nix"`); it is not backed by
a Nix LSP/formatter/linter/adapter bundle.

Configured servers include:

- `bashls`
- `cssls`
- `eslint`
- `gopls`
- `graphql`
- `html`
- `jsonls`
- `lua_ls`
- `marksman`
- `rust_analyzer`
- `taplo`
- `ts_ls`
- `yamlls`

`rust_analyzer` and `ts_ls` are installed by Mason but excluded from automatic
enabling: Rust and TypeScript are handled by `rustaceanvim` and
`typescript-tools.nvim`.

LSP attach behavior lives in `lua/config/autocmds.lua` and provides buffer-local mappings for hover, rename, code actions and diagnostics, plus document highlights. Conform owns explicit formatting mappings, including buffers without an attached LSP.

Inlay hints default on. `SPC uh` changes the current buffer across all its
windows and survives additional client attachments and server restarts. A
server can support hints yet return none, as with the current Go and TypeScript
defaults. Check `:lua =vim.lsp.inlay_hint.is_enabled({bufnr=0})` and
`:lua =vim.lsp.inlay_hint.get({bufnr=0})` separately. `SPC uw` changes wrap in
one window. Use `:verbose setlocal wrap?` there to find the last setter.

## Formatting And Linting

Formatting uses `conform.nvim` with format-on-save and LSP fallback.

- `<leader>uf`: toggle format-on-save for the current buffer.
- `<leader>uF`: toggle format-on-save for the entire Neovim session.
- `<leader>cf` (normal/visual): explicitly format the buffer/selection, even
  when automatic formatting is disabled. No attached LSP is required when a
  formatter is available.

Automatic formatting defaults on. Either disabled flag blocks save formatting;
enabling the session does not reset individual buffer exclusions. Settings are
temporary: the session flag resets on restart and a buffer flag is lost when
that buffer is wiped. No new generated/large-file exclusions are introduced.

Formatters include:

- `rustfmt`
- `goimports`
- `gofumpt`
- `prettierd`
- `prettier`
- `stylua`
- `shfmt`
- `taplo`

Linting uses `nvim-lint`.

Linters include:

- `shellcheck`
- `markdownlint-cli2`
- `hadolint`

Mason tool installation is configured in `lua/plugins/mason-tools.lua`; the
Nix tool inventory lives in `nix/tools.nix`. JavaScript/TypeScript use ESLint LSP
for diagnostics and fixes instead of a second `eslint_d` process.

## Markdown

`markview.nvim` renders Markdown, Quarto, and R Markdown at startup, with hybrid
Insert-mode previews (the edited node remains raw). It also renders Markdown
LSP hovers/completion documentation, uses devicons for code-block labels, and
adds Blink callout/checkbox completions without replacing existing sources.
The existing Tree-sitter manager installs `markdown` and `markdown_inline`;
`html` and `yaml` cover embedded markup/frontmatter. `gx` is left unchanged.

All three extras are enabled: fenced code-block editing/creation, heading-level
changes, and checkbox toggling/state selection. Normal-mode mappings are
buffer-local to the supported Markdown filetypes under `<leader>m`:

- `mp` / `mP`: toggle current / all previews
- `ms`: toggle split preview
- `mh`: toggle hybrid mode
- `me` / `mc`: edit / create fenced code block
- `mx` / `mX`: toggle checkbox / choose state
- `m[` / `m]`: decrease / increase heading level

In the code-block editor, `<CR>` applies changes and `q` closes the float.

## Debugging

Project-local launch/attach settings use nvim-dap's native `.vscode/launch.json`
support. See [project run/debug workflows](docs/PROJECT-WORKFLOWS.md) for Go,
Rust, and TypeScript examples, workspace conventions, build steps, and trust
boundaries. No additional plugin is required.

DAP support uses:

- `nvim-dap`
- `nvim-dap-ui`
- `nvim-dap-virtual-text`
- `mason-nvim-dap.nvim` (Mason mode only)
- `nvim-dap-go`

Adapters:

- Rust: `codelldb`
- Go: `delve`
- JavaScript/TypeScript: `js-debug-adapter`

Debug mappings:

- `<leader>db`: toggle breakpoint
- `<leader>dB`: conditional breakpoint
- `<leader>dc`: continue
- `<leader>dp`: select a new launch configuration
- `<leader>dR` / `<leader>dD`: Cargo runnables / debuggables (Rust buffers)
- `<leader>di`: step into
- `<leader>do`: step over
- `<leader>dO`: step out
- `<leader>dr`: REPL
- `<leader>dl`: run last
- `<leader>dt`: terminate
- `<leader>du`: toggle DAP UI

## Testing

Testing uses `neotest`.

Adapters:

- `neotest-rust`
- `neotest-golang`
- `neotest-vitest`

Test mappings:

- `<leader>tt`: run nearest test
- `<leader>tf`: run current file
- `<leader>ta`: run suite (select adapter/project if several are discovered)
- `<leader>tl`: rerun last test/file/suite with its original adapter and strategy
- `<leader>td`: debug nearest test
- `<leader>ts`: toggle test summary
- `<leader>to`: open test output
- `<leader>tO`: toggle output panel
- `<leader>tw`: watch current file
- `<leader>tS`: stop test

Suite scope is one Neotest adapter instance's discovered project root, **not**
the current working directory and not all projects/languages in a monorepo.
Adapter IDs include their roots; when multiple instances are active, `<leader>ta`
prompts rather than silently choosing the first. With none discovered, open a
test file and allow discovery to finish. The adapter determines root boundaries
(such as a Go module, Cargo workspace, or Vitest project).

Start testing from the actual module/workspace directory, particularly when
opening nested, Git-ignored playgrounds from a parent repository. The pinned
Neotest can associate already-open test buffers with the outer working directory
when discovery cannot find their project root. That can cause Rust's Cargo
metadata lookup to decode empty output, or Go to report a missing `go.mod`.
With the local development environment active, use `cd test-workflows/rust`
before `nvim src/main.rs`, or `cd test-workflows/go` before opening its test file.
Check `:pwd` and the suite root shown by `<leader>ta`; restart from the correct
directory to discard previously misregistered adapter roots. This changes test
workspace context, not the global editor configuration or tool provider.

`<leader>tl` uses Neotest's session-wide last run, retaining its target, adapter,
and arguments/strategy, including DAP. It can therefore rerun another project
after switching buffers. With no previous run, Neotest reports "No tests run yet".

## API And WebSocket Testing

The `.http` and `.rest` mappings use `kulala.nvim`. Kulala downloads its
matching `kulala-core` executable separately for each Neovim app. On first
use, enter your license token in Kulala's prompt or export
`KULALA_CORE_LICENSE_TOKEN` before launching Neovim. The Unix downloader
needs `curl`, `sha256sum` and `chmod`. `:AzithroHealth` checks those paths
without starting a download. HTTP requests require the backend; a licensed
request and response remain unverified.

To apply the [updated development lock](docs/DEPENDENCY-AUDIT.md#recheck-on-2026-12-13)
to an existing `azithro` installation, start a fresh development session,
run `:ZPack restore kulala.nvim`, confirm the change and restart. Once
licensed, open an `.http` file, check `:checkhealth kulala`, then use
`<leader>ar` on a known request and verify the response status and body.

API mappings:

- `<leader>ar`: run request
- `<leader>aa`: run all requests
- `<leader>ap`: previous request
- `<leader>an`: next request
- `<leader>as`: show stats
- `<leader>at`: toggle view
- `<leader>ac`: copy request

WebSocket helpers open terminal clients through Snacks:

- `<leader>aw`: open `websocat`
- `<leader>aW`: open `wscat`

These helpers prompt for a URL and warn if the selected tool is missing from `PATH`.

## UI And Navigation

Core UI pieces:

- `snacks.nvim`: picker, dashboard, explorer, notifier, terminal, statuscolumn, scroll, words, zen mode
- `blink.cmp`: completion with VS Code-like behavior, icons, syntax-colored labels, docs, ghost text, and signature help
- `lualine.nvim`: global statusline with mode, file, Git, diagnostics, LSP clients, formatters, filetype, progress, and location
- `which-key.nvim`: leader-key discovery
- `trouble.nvim`: diagnostics, symbols, references, quickfix, and loclist views
- `aerial.nvim`: symbol outline
- `todo-comments.nvim`: TODO/FIXME/HACK/WARN/NOTE highlighting and navigation
- `gitsigns.nvim`: inline Git hunks, blame, preview, stage/reset, and hunk text objects

Common picker mappings:

- `<leader><space>`: smart file picker
- `<leader>/`: grep
- `<leader>,`: buffers
- `<leader>ff`: files
- `<leader>fg`: Git files
- `<leader>fr`: recent files
- `<leader>fp`: projects
- `<leader>e`: explorer

For a persistent [project file list](CHEATSHEET.md#project-files), add files
with `SPC ha`, reorder them with `SPC hl` and jump with `SPC 1` through `SPC 4`.
Harpoon 2 uses the nearest Git root above the working directory, or the working
directory outside Git. Lists live under `stdpath("data")/harpoon` for each app.

In normal and visual modes, `Ctrl-Space` expands the syntax selection when a
Tree-sitter parser is available. Blink handles the same key in insert mode.
Use [mini.surround](CHEATSHEET.md#editing) to add (`sa`), replace (`sr`) or
delete (`sd`) a pair. `SPC ut` opens Neovim's branching undo tree. `SPC su`
searches undo history with Snacks.

Git mappings:

- `<leader>gg`: Lazygit
- `<leader>gs`: Git status picker
- `<leader>gd`: Git diff picker
- `]h`: next hunk
- `[h`: previous hunk
- `<leader>ghp`: preview hunk
- `<leader>ghs`: stage hunk
- `<leader>ghr`: reset hunk

### Preference scope

Here a session means one running Neovim process. The new-file defaults below
do not change existing views or buffers.

| Keys | Scope and lifetime |
| --- | --- |
| `SPC uw`, `us`, `ul` | Wrap, spelling and line numbers for the current window. A split copies them, then each view can differ. Neovim remembers window options per buffer when switching away and back. |
| `SPC uW`, `uH` | Session defaults for wrap on new files and hints in new buffers. Startup defaults are wrap off and hints on. |
| `SPC uh` | Inlay hints for this buffer, independent of the new-buffer default. |
| `SPC uL`, `ug` | Relative numbers in numbered editing windows and indent guides across the session. `ul` can hide both kinds of numbers locally. |
| `SPC ud`, `ux` | Session diagnostics and the current buffer's preference. Either switch can suppress display. Turning the session back on retains buffer exclusions. `SPC uD` still controls dimming. |
| `SPC uf`, `uF` | Existing [format-on-save](#formatting-and-linting) buffer and session switches. |
| `SPC ub` | Saves light or dark to `stdpath("state")/azithro-background` for this app. Direct `:set background=...` changes are temporary. Remove the file to return to startup detection. |

Hiding a buffer keeps its overrides. Deleting or wiping it clears the buffer
preferences. A fresh process resets temporary choices. Restoring a default
`:mksession` file in a fresh process does not restore these switches.
`sessionoptions+=localoptions` also saves local mappings and options, including
wrap, spelling and relative numbers, but not hints, diagnostics or format
flags. It remains opt-in pending the project-session work in W5.

## Bootstrap

This config expects to be used as a Neovim config directory. On first start,
`vim.pack` installs the bundled lock entries, then ZPack loads enabled plugins.
Plugin repositories and native artifacts need writable user data and Git/network
access; Nix deploying the config does not preinstall those plugins.

Language servers are ensured automatically by Mason; run `:MasonToolsInstall`
for the other configured tools and adapters. Use `:Mason` to inspect and update
them. The Home Manager wrapper uses Nix only for base utilities and
runtime/build prerequisites; editor tools are Mason-managed. Nix-provider mode
is an optional runtime choice for externally provisioned tools, not the Home
Manager default. Mason tool installations and updates are mutable Neovim state:
Nix rollback does not roll them back, and updating them does not require a Home
Manager rebuild.

The `.envrc` creates a separate `azithro` development config link only when the
path is absent; it never replaces an existing link/directory. The Home Manager
wrapper deliberately uses the `nvim` app namespace. See [nix/README.md](nix/README.md)
for editable/store-backed deployment. If a mapping is missing, [check the
running config and lock](nix/HOW-IT-WORKS.md#confirm-which-path-is-active)
before updating anything.

## Runtime Settings

Settings are validated at startup; paths must be absolute. Home Manager sets
these on its Neovim wrapper, not globally in the shell.

| Environment variable | Default / purpose |
| --- | --- |
| `AZITHRO_TOOL_PROVIDER` | `mason`; optional `nix` for externally provisioned tools |
| `AZITHRO_PACK_LOCK` | Unset: tracked config lock; override for immutable deployments |
| `AZITHRO_STITCHR_PATH` | Unset: disabled; local grammar checkout with `grammar.js` |
| `AZITHRO_EXPERIMENTAL_UI` | `1`; private UI API is guarded, `0` uses native UI |
| `AZITHRO_PROFILING` | `0`; enable ZPack loader/require profiling with `1` |
| `AZITHRO_AI_ENABLED` | `0`; opt into the OpenCode-backed `99` plugin with `1` |
| `AZITHRO_AI_MODEL` | Unset: provider/plugin default; optional explicit model |
| `AZITHRO_JS_DEBUG_COMMAND` | Optional explicit JS debug executable; Mason-default wrapper unsets it |
| `AZITHRO_JS_DEBUG_SERVER` | Optional JS server script; Mason-default wrapper unsets it |
| `AZITHRO_CODELLDB_COMMAND` | Optional explicit CodeLLDB adapter; Mason-default wrapper unsets it |
| `AZITHRO_LIBLLDB_PATH` | Optional CodeLLDB shared-library path; Mason-default wrapper unsets it |

Boolean settings accept `1`, `0`, `true` or `false`. AI usage requires OpenCode
and configured provider credentials; scratch requests live in `./.azithro-tmp`
inside the current project. Add that directory to your project/global Git
ignore before enabling AI. Do not enable it for projects whose contents should
not be sent to the selected provider.

## Plugin Lock Workflow

The canonical manifest is the Git-tracked `nvim-pack-lock.json`. ZPack delegates
it to native `vim.pack`; there is no second ZPack lock/database in the reviewed
version. Plugin checkouts live under `stdpath("data")/site/pack/core/opt`; parser
output, caches and update logs also stay outside the config tree.

**Editable checkout:** run `:ZPack update`, review the lock diff, commit/push it,
then update the system flake's Azithro input with `nix flake update azithro`.
Plugin changes take full effect after restarting Neovim. Mason-managed tool
updates are separate mutable Neovim state: use `:Mason` to manage them; they are
not rolled back by Nix and do not require a Home Manager rebuild.

**Store-backed config:** Home Manager sets `AZITHRO_PACK_LOCK` to a writable
state path. Startup validates/seeds it from the bundled lock only when absent;
later starts and Nix rebuilds preserve interactive updates. After
`:ZPack update`, export the mutable lock into a writable checkout:

```vim
:AzithroLockExport /absolute/path/to/azithro/nvim-pack-lock.json
```

A changed destination requires `:AzithroLockExport!` to authorize replacement.
Review, commit and push the exported lock before updating the flake input.
Neither export nor plugin update writes into the Nix store.

To adopt a newly deployed bundled lock (or a Nix-rolled-back manifest), start
the store-backed wrapper for that generation:

1. Stop other Neovim processes sharing this lock; export any updates you want to keep.
2. Run `:AzithroLockRefresh`; a differing lock requires `:AzithroLockRefresh!`.
3. **Restart Neovim immediately**, before any further pack updates: native
   `vim.pack` caches lock contents on first use.
4. Run `:ZPack restore`, confirm the proposed changes, then restart again.

In development or editable mode, preserve local edits and select the intended
checkout and tracked lock yourself. Skip refresh, restart, restore and restart
as in steps 3 and 4 for each app using that lock. Restore aligns revisions.
It does not remove obsolete plugin directories.

Nix rollback alone does **not** roll back mutable plugin state. Refresh/restore
is deliberate; no startup/activation silently overwrites your changes. Lock
helpers refuse symlink/store targets and protect against ordinary concurrent
changes, but replacing an existing file cannot be atomic compare-and-swap
against an unrelated writer. Do not run multiple updaters at once.

## Validation

Run `bash tests/run.sh` with unwrapped Neovim 0.13+ or set `NVIM` to its
executable path. The runner isolates the offline suite from installed configs
and plugins. It passed on 0.13 and 0.14 nightlies. Nix formatting
and parse checks pass, as do read-only `nix/check.nix` immutable/editable
evaluations for `aarch64-darwin` and `x86_64-linux` using current system-flake
inputs. No builds or activation were performed.

Add `--smoke-mason` to check Azithro's Mason default or `--smoke` to check
the optional Nix provider. Both install locked plugins in disposable state
and test native Blink Pairs matching. They require network access and skip
Tree-sitter installation. The Mason smoke checks setup and command paths
with an empty tool directory. Home Manager builds, real Mason installs,
LSP sessions and debugger launches remain separate checks. See
[tests/README.md](tests/README.md) and [nix/README.md](nix/README.md) for scope.

## Notes

- `noice.nvim` was intentionally removed during cleanup; Snacks already handles the current notification/input/picker needs.
- `ts_ls` and `rust_analyzer` remain Mason-installed in standalone mode, but are not enabled directly.
- Go is intentionally minimal for now; add `go.nvim` only if Go-specific commands become worth the extra surface area.
