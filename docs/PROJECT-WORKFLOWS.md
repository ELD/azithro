# Project-local run and debug workflows

Azithro uses nvim-dap's existing `.vscode/launch.json` provider. No additional
plugin, project Lua loader, or global launch configuration is required. Existing
language defaults remain available when a project has no launch file.

## Workspace and configuration convention

1. Open Neovim from the project environment at the repository/workspace root.
   Alternatively, set `:tcd /absolute/path/to/repository` for the current tab.
2. Copy a [Go](launch/go.json), [Rust](launch/rust.json), or
   [TypeScript](launch/typescript.json) example into that project's
   `.vscode/launch.json`, adjusting paths, names, flags, and arguments. Combine
   their `configurations` arrays for a multi-language repository.
3. Open a source file, set a breakpoint with `<leader>db`, then use
   `<leader>dp` to select a launch configuration. `<leader>dc` starts a session
   when none exists, or continues the active session. `<leader>dl` repeats the
   last configuration; use `<leader>dt` to terminate.

The pinned nvim-dap reads the launch file on demand, not once at startup.
`<leader>dp` uses `:DapNew` to explicitly select a new configuration (even when
another session exists). It does not terminate the old session. Edits to the
launch file appear on the next selection; repeating the last run may reuse its
previous configuration.

**The workspace is Neovim's effective working directory**, not an inferred Git
root or LSP root. `.vscode/launch.json` is read relative to that directory, and
`${workspaceFolder}` expands to it. In a monorepo, stay at the repository root
and set each configuration's `cwd` and `program` to the service path. When
switching projects, terminate old sessions, change the tab's directory, then
select a fresh configuration. For different dev shells, start a separate editor
process through `nix develop`; `:tcd` alone does not refresh the environment.
Dev shells are optional: normal global-first usage can share one editor process
across projects using the same inherited global tools/environment.
See [project environments](PROJECT-ENVIRONMENTS.md) for provider precedence and
the supported launch/switch policy.

### Switching projects in one editor

Run `:AzithroHealth` in the source buffer to compare these paths without
starting a test runner or debugger:

- `*` marks the LSP clients attached to this buffer. For Go, a parent `go.work`
  takes precedence over the nearest `go.mod`. Closing one file leaves other
  files on the same client attached. `SPC ls` explicitly stops the whole client.
- Neotest lists discovered `adapter:root` pairs across the session. Use `SPC ta`
  to choose a suite when several are active. `SPC tl` repeats the previous run
  even if you switched projects.
- DAP shows where the next launch looks for `.vscode/launch.json` and the
  current session's configured `cwd`. If omitted, the adapter chooses the
  directory. Changing tabs does not move a running process.

For example, keep the first tab open, use `:tabnew`, then `:tcd /path/to/second`
and open a file there. Use `SPC dp` for a fresh target. `gT` returns to the
previous tab. Stop a running test with `SPC tS`, toggle a file watch with
`SPC tw`, or stop all watches with `SPC tW`. `SPC dr` closes an open DAP REPL
window. Use `SPC dt` to terminate the debug session itself.

### Launch file format

Use standard JSON without trailing commas. Adapter types must match Azithro's
registered names: `go`, `codelldb`, and `pwa-node`. Arbitrary VS Code extension
features are not supported. See `:help dap-launch.json` and `:help dap-configuration`.

## Builds and running without a debugger

Build and service tasks are **explicit terminal commands**, not automatic hooks.
Use the existing `<Ctrl-/>` Snacks terminal from the project root, or your
project's shell. Keep commands in package scripts, a Justfile, or project docs
so they also work outside Neovim.

`preLaunchTask`, `postDebugTask`, VS Code `tasks.json`, and the VS Code CodeLLDB
`cargo` build extension are not executed by this workflow. Remove them from
imported launch files and run the equivalent command before launching. A failed
build must be fixed before launching; otherwise an old binary could be debugged.

## Go

In a `.go` file, use `SPC ca` on a missing-method diagnostic to implement
an interface. For example, add `var _ io.Reader = (*Reader)(nil)` and ask
gopls to stub the missing methods. Use `SPC Gf` inside an empty struct
literal to fill its fields. `SPC Gj` appends an editable JSON tag to a
field. `SPC Ge` inserts an error check below the current line. Adjust the
return values to match the function.

`SPC uh` toggles hints for positional struct fields, constant values,
inferred type arguments and discarded errors. Use `SPC tt` to run the
nearest test or `SPC td` to debug it with Delve.

Save changes first. These terminal commands run in the nearest `go.mod`
directory, even under a parent `go.work`, in both Go and `go.mod` buffers:

| Key | Command |
| --- | --- |
| `SPC Gc` | `go test -cover ./...` |
| `SPC Gt` | `go mod tidy` |
| `SPC Gg` | `go generate ./...` (runs project generators) |
| `SPC Gl` | `golangci-lint run ./...` with the nearest `.golangci.{yml,yaml,toml,json}` at or above the module |

Lint runs on demand in the terminal so it doesn't duplicate gopls diagnostics
in the editor. Supply `golangci-lint` on `PATH` for projects that use it.
Files ending in `.gotmpl` use gopls template support.

- Adjust `cmd/api`, arguments, and `buildFlags` in the example to your service.
- Run normally: `go run -tags=dev ./cmd/api --port 8080`.
- Debug: select **Go: API package**; Delve builds the selected package in debug
  mode. `nvim-dap-go` continues to own the adapter and its existing defaults.
- Attach: start a debug-friendly binary built with
  `go build -gcflags='all=-N -l' -o ./bin/api ./cmd/api`, then select the local
  process. OS attach permissions still apply.
- For a nested Go module, change `cwd` to that module and `program` to its API
  package, both rooted at `${workspaceFolder}`.

## Rust

Prefer Rustaceanvim's Cargo-aware commands after rust-analyzer initializes:

| Mapping (Rust buffers) | Command | Purpose |
| --- | --- | --- |
| `<leader>dR` | `:RustLsp runnables` | Select and run a Cargo target/test |
| `<leader>dD` | `:RustLsp debuggables` | Select, build, and debug a Cargo target/test |
| `<leader>ct` | `:RustLsp testables` | Choose a test in the current file |
| `K` | `:RustLsp hover actions` | Inspect a symbol and its actions |
| `<leader>cm` | `:RustLsp expandMacro` | Expand the macro under the cursor |
| `<leader>ce` | `:RustLsp explainError` | Explain a compiler error code |
| `<leader>cD` | `:RustLsp renderDiagnostic` | Show the compiler's rendered diagnostic |
| Characterwise Visual `K` | `:RustLsp hover range` | Inspect the selected expression |
| `<leader>ca` | `:RustLsp codeAction` | Browse actions at the cursor or for a selection |
| `<leader>cP` | `:RustLsp parentModule` | Open the parent module |
| `<leader>co` | `:RustLsp openDocs` | Open docs.rs for the symbol |
| `<leader>cj` | `:RustLsp joinLines` | Join lines using Rust syntax |
| `<leader>cK` / `<leader>cJ` | `:RustLsp moveItem up` / `down` | Move an item up or down |

Use `v` to select part of an iterator chain and press `K` to inspect its type.
With `V`, `K` still moves lines up. `<leader>ca` uses Rustaceanvim for grouped
actions and the usual selection menu for ungrouped actions.

Rust-analyzer prefers `Self` in generated code and hides deprecated completions.
Term search suggests expressions that fit the expected type. If completion
feels slow, set `"rust-analyzer.completion.termSearch.enable": false` in the
workspace settings below. Closure hints show captured values. Implicit
adjustments appear as prefixes in unsafe code. Toggle hints with `<leader>uh`.

In a workspace, open the member's entry point or test file to get its targets.
Set a breakpoint on an executable line with `<leader>db`, then use `<leader>dD`
and select that binary or test.

In `Cargo.toml`, put the cursor on a crates.io dependency. Use `<leader>cv`
for versions, `<leader>cF` for features, `<leader>cu` for a compatible update,
or `<leader>cU` to allow a breaking upgrade. For `workspace = true`, edit the
version in the root `[workspace.dependencies]`. `crates.nvim` fetches registry
metadata; Taplo handles TOML completion, validation and formatting.

### Analyzer features

Azithro enables all features and runs Clippy. For mutually exclusive backends,
select one in the workspace's `.vscode/settings.json`:

```json
{
  "rust-analyzer.cargo.features": ["postgres", "tracing"],
  "rust-analyzer.check.command": "clippy"
}
```

Set `"rust-analyzer.cargo.noDefaultFeatures": true` if the default features
enable a conflicting backend. Run `:RustAnalyzer reloadSettings` in a Rust
buffer after editing settings. Restart the client after toolchain changes or
if the target list stays stale. Rustaceanvim 6 can share a client across
workspaces. Use separate Neovim sessions for simultaneous feature profiles.

`rust-toolchain.toml` selects the toolchain and components. Pass features
explicitly to terminal builds, for example `cargo build -p api --features postgres,tracing`.
`.vscode/launch.json` controls debugger launches.

### Run and debug arguments

Use `:RustLsp runnables --port 8080` or `:RustLsp debuggables --port 8080` to
override executable arguments; `:RustLsp! runnables` / `:RustLsp! debuggables`
repeat the last selection. These commands use rust-analyzer's runnable targets,
not the project's launch.json configurations.

For repeatable custom environment/arguments, use **Rust: prebuilt API binary**:
first run `cargo build -p api --bin api` in the terminal, then select the launch
entry. Adjust the binary name and path for your workspace, target triple, or
`CARGO_TARGET_DIR`. Run normally with `cargo run -p api --bin api -- --port 8080`.
The shared manual **Launch executable** fallback remains available, and existing
Cargo-generated DAP configurations are preserved.

## TypeScript / Node backends

The example assumes a service at `services/api`; remove that prefix for a
single-package repository. Use the project's own Node version and dependencies.

- **TS: API via tsx (monorepo)** launches Node with `--import tsx`, a concrete
  TypeScript entry point, service-local `cwd`, environment, and arguments.
  Install `tsx` in that service's dependencies/devDependencies using its package
  manager. Running without debugging uses the equivalent service-local command:
  `node --import tsx src/main.ts --port 8080`.
- **TS: compiled API** launches the JavaScript output. First run the service's
  build script (for example, `npm run build` from `services/api`) with source
  maps enabled in tsconfig (`"sourceMap": true`). Match `program` and `outFiles`
  to the actual emitted layout. Rebuild after source changes.
- **TS: attach to local inspector** is useful for framework/package scripts.
  Configure the project's debug script to start the actual Node service with
  `--inspect-brk=127.0.0.1:9229`, run that script in the terminal, then attach.
  For example, a script can run
  `node --inspect-brk=127.0.0.1:9229 --import tsx src/main.ts`.
  Stop any other process using that port first. A watch runner may replace the
  process, requiring reattachment; automatic supervisor integration is not promised.

For Node launches, add `"envFile": "${workspaceFolder}/services/api/.env"` if
needed: js-debug supports it. Do not assume `envFile` is portable across adapters.
For Go/Rust use an explicit `env` object or start Neovim with the project
environment already loaded. Keep real secrets out of committed launch files.

## Trust and safety

Opening a project does not automatically run its launch command or build tasks.
However, **selecting a launch configuration can execute arbitrary project-chosen
programs**, runtimes, and arguments with your permissions and inherited secrets.
There is no additional Azithro trust prompt or sandbox. Review launch files,
package scripts, build scripts, and dependencies before launching unfamiliar
projects, including after pulling changes. Cargo-aware commands also execute
project code/build scripts. Do not bind inspector/debug adapter ports publicly.

## Validation checklist

For each representative service: launch without debugging, hit a source
breakpoint under the debugger, verify arguments/environment and working
directory, continue/terminate, then repeat after changing its launch entry.
Also switch to a second project/tab and confirm its own configurations appear.
For TypeScript verify source-map breakpoints, and test the project's inspector
attach path. For Rust test Cargo-aware commands after LSP initialization.

The offline suite checks debug adapter selection. Verify launch-file discovery
and breakpoints in the project itself.

## Project sessions

Use `<leader>fp` or `<leader>pp` to open the Snacks project picker. Selecting a
project saves the current tab's context when it is safe to do so, then restores
that project's saved session. If no session exists, Neovim changes the current
tab's directory to the selected project and opens the file picker. `<leader>ps`
saves the current project session explicitly, and `<leader>pr` restores it.
Azithro also saves the current project on exit.
If modified buffers or active terminal jobs are present, session restore is
skipped and the picker opens files instead. This leaves unsaved work and active
tasks intact.

Session files live under `stdpath("state")/azithro-sessions` and are keyed by
the canonical project root. A session restores displayed file buffers, splits,
and the working directory. Tabs are included only when every tab belongs to the
same project; in a mixed-project editor, only the current tab is saved, and
other open tabs remain untouched. Neovim may retain files from those tabs as
listed buffers, but does not reopen them in the selected project's windows.
Hidden buffers, terminals, unsaved changes, and non-file or cross-project
windows are not saved. Save modified files before switching projects or exiting.

Sessions do not restore R3 window-local options, buffer hint state, diagnostic
filters, or formatting toggles. The saved background preference remains
independent of project sessions. Session restore does not start build/test
tasks or debug sessions. `:tcd` changes Neovim's tab directory, not its inherited
environment; use a separate Neovim process for a different dev shell.
