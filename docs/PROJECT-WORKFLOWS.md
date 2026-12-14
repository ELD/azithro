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

Automated offline checks validate example structure and mappings. The plugin
smoke checks real native launch-file discovery/reloading and retention of
defaults; it does **not** claim real service launches or breakpoint verification.
