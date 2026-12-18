# Azithro

Azithro is my personal Neovim configuration for Rust, Go, TypeScript, API work,
and debugging. It uses `zpack.nvim` to load plugins on demand with Neovim's
native `vim.pack` package manager. The name comes from Z-Pak, a common name
for a course of azithromycin.

I'm sharing it for reference. I change it to suit my own workflow and don't
promise support or backward compatibility.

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

Supply `tar` and `gzip` on the host for archive extraction. Standalone users
also need `unzip`, which the Home Manager module provides. For system clipboard
access, use macOS `pbcopy`/`pbpaste`, Wayland `wl-clipboard`, X11 `xclip`, or a
terminal with OSC 52 support. Check `:checkhealth vim.provider` for detection.

Project and optional feature tools:

- Rust: `rustup`, `cargo`, `rustfmt`, `clippy`
- Go: `go`
- [Haskell](#haskell): matching GHC and HLS, Cabal and Fourmolu from Nix
- TypeScript: `node`, `npm`, `pnpm`, or `yarn`
- GitHub issue and PR pickers: install `gh` yourself. Check `gh auth status`
  for authentication and `git remote -v` for a GitHub remote in the project.
- [HTTP and WebSocket tools](#api-and-websocket-testing): supply GNU `sha256sum`
  for Kulala downloads and install only the terminal client you use.

Standalone usage and the Home Manager wrapper default to Mason. Language servers
are ensured automatically; run `:MasonToolsInstall` explicitly for formatters,
linters and debug adapters. Use `:Mason` to inspect and update Mason-managed
tools. The Home Manager wrapper uses Nix for base utilities, runtime/build
prerequisites and the Haskell toolchain. ZPack manages plugins in both modes.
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
executable, resolved config, data directory, active lock, provider, LSP roots,
discovered Neotest suites, DAP workspace and current session cwd, formatter
and linter order, adapter paths and missing commands.
Press `q` to close. Paths show current resolution, not a successful tool launch,
authenticated GitHub session, working clipboard or installed Rust components.
See [switching projects in one editor](docs/PROJECT-WORKFLOWS.md#switching-projects-in-one-editor)
when the test and debug directories differ.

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
  languages/go.lua
  lsp.lua
  lsp_keymaps.lua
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
- Cargo dependencies: `crates.nvim` in `Cargo.toml`. See [Rust actions and workspace features](docs/PROJECT-WORKFLOWS.md#rust).

### Go

[Go settings](lua/config/languages/go.lua) list the filetypes, server settings,
parsers, formatters and adapters used by the shared plugin configurations.
`nvim-lspconfig` resolves the root from the file, preferring `go.work`, then
`go.mod`, then `.git`. It also handles the standard library and module cache.

- LSP: `gopls`
- Formatting: `goimports` and `gofumpt` through `conform.nvim`
- Debugging: `delve` through `nvim-dap-go`
- Testing: `neotest-golang`
- Syntax: Treesitter parsers for `go`, `gomod`, `gosum`, and `gowork`

Opening a Go file starts gopls. Neotest and DAP initialize their Go adapters
on first use. With Mason, run `:MasonToolsInstall` for the formatters and Delve.

### Haskell

The Home Manager module supplies GHC, Cabal, HLS and Fourmolu together in both
provider modes. [HLS needs a binary built for the project's GHC](https://haskell-language-server.readthedocs.io/en/latest/installation.html).
Standalone users need the same tools on `PATH` before starting Neovim.

Native `hls` attaches to `.hs`, `.lhs` and `.cabal` buffers when the external
wrapper is available. It looks for `hie.yaml`, `stack.yaml`, `cabal.project`,
then a package's `.cabal` file. Standalone files use their directory.
HLS provides HLint diagnostics and Fourmolu formatting through Conform's LSP
fallback (`SPC cf` or save). Use `SPC li` to check attachment and `SPC Hv`
to compare HLS, PATH and project compiler versions. If the project selects a
different GHC, start a fresh editor with a matching Nix toolchain.

Use `SPC Hi` for `cabal repl` in the package or GHCi on a standalone file.
Save changes before `SPC Hr` to reload. `SPC Hq` quits that REPL.
`SPC Hb` and `SPC Ht` run Cabal build and test in the project terminal.
These are [terminal commands](CHEATSHEET.md#haskell), separate from Neotest
and DAP. A `stack.yaml` can select the HLS root but does not install Stack.

### TypeScript

TypeScript support uses `typescript-tools.nvim` instead of directly enabling `ts_ls`.

- LSP: `typescript-tools.nvim`
- ESLint diagnostics and fixes: ESLint LSP (the single ESLint owner)
- Formatting: `prettierd` or `prettier` through `conform.nvim`
- Debugging: `js-debug-adapter` through `nvim-dap`
- Testing: `neotest-vitest`
- Syntax: Treesitter `typescript`, `tsx`, and `javascript`

These mappings are local to JavaScript, JSX, TypeScript and TSX buffers:

- `<leader>co`: organize imports
- `<leader>cM`: add missing imports
- `<leader>cu`: remove unused
- `<leader>cF`: apply TypeScript fixes
- `<leader>cT`: rename file

`<leader>cE` runs `:LspEslintFixAll` in buffers with ESLint attached.
Tailwind CSS starts for a `tailwind.config.*` file or a `tailwindcss`
dependency in an ancestor `package.json`, up to the Git root. With the Nix
provider, put `tailwindcss-language-server` on `PATH`.

TypeScript hints show literal argument names, inferred parameter and return
types, and enum values. Toggle them with `SPC uh`.

## LSP

Mason is the default in standalone use and under the Home Manager wrapper.
Language servers are ensured automatically with `mason-lspconfig.nvim`; use
`:MasonToolsInstall` for the other configured tools and `:Mason` to manage or
update Mason packages. The optional `AZITHRO_TOOL_PROVIDER=nix` mode is for
setups that provision all required editor tools externally (Home Manager:
`programs.azithro.toolProvider = "nix"`); it is not backed by
a Nix LSP/formatter/linter/adapter bundle.

Both providers use the same [automatic server list](lua/plugins/lsp/mason-lspconfig.lua).
Installing another server in Mason does not enable it in Azithro.

- `bashls`
- `cssls`
- `eslint`
- `gopls`
- `graphql`
- `html`
- `jsonls`
- `lua_ls`
- `marksman`
- `tailwindcss`
- `taplo`
- `yamlls`

Mason also installs `rust_analyzer` and `ts_ls` for `rustaceanvim` and
`typescript-tools.nvim`. These plugins start their own clients.

For Nix, both providers use `nil` and `nixfmt` on PATH. The Home Manager
tool list includes both. `nil_ls` provides expression diagnostics and
completion in flakes and modules. It does not evaluate Home Manager options.
Conform runs `nixfmt` on save.

In Lua buffers, `lazydev.nvim` adds Neovim and required plugin libraries to
LuaLS, including unloaded packages in `site/pack/core/opt`. Use `gd` on
`require("conform").format` to open its definition. A project `.luarc.json`
or `.luarc.jsonc` disables LazyDev for that root.

Use `grr` for references and `[[` / `]]` to move between matches highlighted
by Snacks Words. [LSP mappings](lua/config/lsp_keymaps.lua) follow the
capabilities of the clients attached to each buffer. The
[`SPC l` group](CHEATSHEET.md#lsp-management) includes client roots, health,
restart, stop, logs, code lenses and definition previews.

Only warnings and errors get signs and underlines. Tiny Inline Diagnostic
shows messages on the current line. Use `[d` / `]d` for all severities,
`[e` / `]e` for errors, `SPC cd` for the line float and `SPC cq` for the
buffer's location list. These also work with standalone linters.

Inlay hints default on. `SPC uh` changes the current buffer across all its
windows and survives additional client attachments and server restarts. A
server can support hints yet return none for the current code.
Check `:lua =vim.lsp.inlay_hint.is_enabled({bufnr=0})` and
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
  Use `<leader>dD` for Cargo targets. Rust now loads DAP on demand, so these
  targets no longer appear automatically in the generic debug picker.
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
- `<leader>tw`: toggle the current file's test watch
- `<leader>tW`: stop all test watches across projects
- `<leader>tS`: stop test

Suite scope is one Neotest adapter instance's discovered project root, **not**
the current working directory and not all projects/languages in a monorepo.
Adapter IDs include their roots; when multiple instances are active, `<leader>ta`
prompts rather than silently choosing the first. With none discovered, open a
test file and allow discovery to finish. The adapter determines root boundaries
(such as a Go module, Cargo workspace, or Vitest project).

Open a test file in each project you want to discover. You can start at the
parent repository and switch between nested projects in the same editor.
Go suites use the nearest `go.mod`, even when gopls uses a shared `go.work`.
Rust uses the Cargo workspace reported for the file's crate. Vitest uses the
nearest `package.json` and checks for a Vitest dependency. Opening a parent
project does not automatically register every nested module or package.
Use `:AzithroHealth` to inspect discovered roots without starting discovery.

`<leader>tl` uses Neotest's session-wide last run, retaining its target, adapter,
and arguments/strategy, including DAP. It can therefore rerun another project
after switching buffers. With no previous run, Neotest reports "No tests run yet".

For Node's test runner, Jest and coverage, use the package's own scripts.
In an npm package directory, `npm run` lists them. Run `npm run test`,
`npm run coverage` or `npm run test:coverage` only if defined. Read the
runner's output and coverage report directly. These scripts do not populate
Neotest, support its nearest-test mappings or add coverage overlays.

## Project tasks

- `:AzithroNpmScript [directory]` lists scripts in that directory's
  `package.json`. Omit the directory to use the current file's nearest
  package. For example, `:AzithroNpmScript apps/api` runs the selected
  script in `apps/api`, even when the repository root has its own scripts.
  Use the project's CLI directly for other package managers.
- `:AzithroJust [directory]` lists public recipes for services, migrations
  and other tasks. For required arguments, run `just recipe args` in a terminal.
- `:AzithroLazysql [directory]` opens Lazysql's connection picker.

Just and Lazysql default to the editor's working directory. Each command uses
the executable on PATH and opens a terminal split. Use `<C-\><C-n>` to
inspect scrollback. Close the split with `:q` after the process exits.

## API And WebSocket Testing

The `.http` and `.rest` mappings use `kulala.nvim`. Kulala downloads its
matching `kulala-core` executable separately for each Neovim app. On first
use, enter your license token in Kulala's prompt or export
`KULALA_CORE_LICENSE_TOKEN` before launching Neovim. The Unix downloader
needs `curl`, `sha256sum` and `chmod`. `:AzithroHealth` checks those paths
without starting a download. Install GNU coreutils if `sha256sum` is missing.
The Home Manager module leaves this tool and both WebSocket clients to you.
The [licensed HTTP check](docs/DEPENDENCY-AUDIT.md#verification-on-2026-12-15)
passed with Kulala 8.1.2 and core 3.2.4.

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
flags. [Project sessions](docs/PROJECT-WORKFLOWS.md#project-sessions) omit
`localoptions`. Use `SPC pp` to choose a project, `SPC ps` to save its layout
and `SPC pr` to restore it.

## Bootstrap

This config expects to be used as a Neovim config directory. On first start,
`vim.pack` installs the bundled lock entries, then ZPack loads enabled plugins.
Plugin repositories and native artifacts need writable user data and Git/network
access; Nix deploying the config does not preinstall those plugins.

Language servers are ensured automatically by Mason; run `:MasonToolsInstall`
for the other configured tools and adapters. Use `:Mason` to inspect and update
them. The Home Manager wrapper supplies the [Haskell toolchain](#haskell)
through Nix even with Mason selected. Nix-provider mode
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

Run `bash tests/run.sh` with an unwrapped Neovim 0.13+ for offline checks
of the Lua configuration, lockfile safeguards, tool selection and editing
behavior. See [the test notes](tests/README.md) to try a clean startup with
real plugins or [the Nix notes](nix/README.md) for Home Manager checks.

## Notes

Use `-` for editable directory listings in Oil and `<leader>e` for a
project tree alongside the file. Aerial gives an outline (`<leader>oo`)
and next/previous symbol jumps (`<leader>on` and `<leader>op`), including
Markdown without an LSP. Trouble's `<leader>xs` leaves focus in the editor.
Use `<leader>ss` or `<leader>sS` to filter document or workspace symbols
when the server supports them.

Use `<leader>n` for notification history and `:vertical new | put =execute('messages')`
for a scrollable copy of message history. With `AZITHRO_AI_ENABLED=1`,
use `<leader>9s` for search, visual `<leader>9v` for a selection request
and `<leader>9x` to cancel. Review edits after a visual request.

- `noice.nvim` was intentionally removed during cleanup; Snacks already handles the current notification/input/picker needs.
- `ts_ls` and `rust_analyzer` remain Mason-installed in standalone mode, but are not enabled directly.
- Go is intentionally minimal for now; add `go.nvim` only if Go-specific commands become worth the extra surface area.
