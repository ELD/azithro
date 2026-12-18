# Startup and first-use performance

These F1/F2 measurements ran on December 16 and 17, 2026 on arm64 Darwin with Neovim
`0.14.0-nightly+8a7d6a8`, the Azithro app name, and the Rust fixture in
`test-workflows/rust`.

## Reproduce

Run from the repository root with the normal development environment and its
installed plugins. The measured `test-workflows/rust` playground is local.
For a fresh checkout, create a comparable fixture in a new directory instead:

```sh
fixture=$(mktemp -d)
cargo new --bin --name profile_rust "$fixture/rust"
cat > "$fixture/rust/src/main.rs" <<'RS'
fn main() {
    println!("answer: {}", answer());
}
fn answer() -> i32 {
    42
}
#[test]
fn check_answer() {
    assert_eq!(answer(), 42);
}
RS
cargo build --manifest-path "$fixture/rust/Cargo.toml"
cargo test --manifest-path "$fixture/rust/Cargo.toml"
source_file="$fixture/rust/src/main.rs"
scripts/profile-startup.sh "$source_file"
scripts/profile-first-use.sh lsp "$source_file"
scripts/profile-first-use.sh test "$source_file"
AZITHRO_PROFILE_BREAKPOINT_LINE=2 scripts/profile-first-use.sh debug "$source_file"
```

With the original playground:

```sh
scripts/profile-startup.sh
scripts/profile-first-use.sh lsp
scripts/profile-first-use.sh test
scripts/profile-first-use.sh debug
```

Both scripts accept a source-file path. The default is
`test-workflows/rust/src/main.rs`. Startup profiling runs five times by default;
set `AZITHRO_PROFILE_RUNS` to change that. Set `AZITHRO_PROFILE_DIR` to choose
where logs are written. The scripts print each measurement and retain
Neovim's `--startuptime` logs there. `NVIM` selects the Neovim binary and
`NVIM_APPNAME` selects the app data.

`profile-startup.sh` measures headless startup to Neovim's `NVIM STARTED`
marker, separately with an empty buffer and the Rust source file. It does not
include first LSP attachment. `profile-first-use.sh lsp` measures from the
configuration's ZPack startup timestamp to Rust `LspAttach`, then reports
relevant plugin states and the ZPack module-loader profile.

The `test` mode reports synchronous `require("neotest")` time separately as
`AZITHRO_NEOTEST_SETUP_MS`. The full first test time includes that setup and
requires a passing result. The fixture's Cargo artifacts should already be
built when comparing editor/plugin overhead. The `debug` mode waits for
rust-analyzer, invokes the Rust debuggables mapping, selects its first target,
and measures to a CodeLLDB breakpoint on line 23. It then terminates the DAP
session. Debug profiling requires a working CodeLLDB adapter. DAP installation
time is not included.

The first-use modes run once per editor process. Repeat them in fresh processes
with separate `AZITHRO_PROFILE_DIR` values if you need a distribution rather
than one sample.

## Measurements

The controlled before/after comparison used disposable config snapshots that
shared the same plugin data, Rust fixture, app name, and lock SHA-256:
`ad730f72840d0799fd539db68efc982d35677e25320c23e26bf42903d50d242d`. The only
configuration difference was whether Rustaceanvim autoloaded DAP
configurations. Startup used five runs per snapshot; first-use measurements
used three. Values below are medians, with observed ranges in parentheses.

| Measurement | Before | After |
| --- | ---: | ---: |
| Empty startup, ms | 73.6 (range 72.8 to 76.0) | 72.7 (range 71.5 to 75.4) |
| Rust-file startup, ms | 130.4 (range 125.9 to 130.9) | 126.9 (range 122.0 to 128.3) |
| Rust LSP attach, ms | 178.9 (range 173.5 to 204.9) | 175.5 (range 172.4 to 177.7) |
| ZPack loader time at LSP attach, ms | 14.2 | 2.0 |
| First Neotest process run, ms | 218.3 (range 212.4 to 248.0) | 212.2 (range 211.1 to 213.3) |
| First debug action to breakpoint, ms | 511.3 (range 509.0 to 602.0) | 521.9 (range 520.1 to 522.4) |

Each Neotest run reported one passing test and no failures. DAP was not loaded
before the Neotest action in either snapshot. It was loaded by the end of the
baseline run, but remained pending after the changed run.

At Rust LSP attach, the baseline loaded `nvim-dap`, `nvim-dap-ui`,
`nvim-dap-virtual-text`, and `nvim-dap-go`. After the change all four remained
pending. The LSP-attach medians differed by 3.4 ms, within run-to-run variation;
the loader profile dropped by about 12.2 ms. First test and debug timings show
no clear delay shifted to those actions. The debugger stopped for the
`breakpoint` reason in all six runs, and the Rust debuggables mapping remained
available.

An initial five-run baseline, captured before the profiling scripts were first
run, measured empty startup at 78.6 ms median (range 73 to 83 ms) and Rust-file
startup at 142.3 ms median (range 135 to 144 ms). Plugin installation was
observed during setup. Do not use the initial baseline to attribute
cross-series differences to the DAP change.

## Neotest adapter loading

On December 17, `scripts/profile-first-use.sh test` ran 12 times per
snapshot, reversing the order each pair. Both snapshots used the development
lock above, the same warm Rust fixture and the same profiling script. Only
`lua/plugins/neotest.lua` differed. Compare the version at `434640d` with
the project-based adapter loading change.

| Rust first test, ms | All adapters | Matching adapters |
| --- | ---: | ---: |
| Neotest setup | 17.1 (14.1 to 19.6) | 11.2 (8.2 to 13.2) |
| Through test callback | 354.9 (254.1 to 386.1) | 309.3 (248.9 to 380.2) |

All 24 tests passed without loading DAP. The setup ranges did not overlap.
The full runs varied too much to attribute their entire difference to setup.
Neotest now requires an adapter when it finds a buffer with a matching
project root. It reuses the Go adapter across modules.

In one session, run `SPC tf` in a Rust test, open a Go test, wait for
discovery, and run `SPC tf` again. Return to Rust and run `SPC tl`.
The Go test ran again and `SPC ta` offered both roots. Vitest and DAP
remained unloaded. Repeating with a Vitest 3.2.4 project instead of Go
also passed both file runs, rerun-last and the two-root picker check.

Timing `require("dap-go").setup()` on first DAP load
in the Rust fixture took 0.14 to 0.23 ms across 16 fresh sessions.
Keep Go setup with DAP so a test can start the debugger before any DAP key.
With Delve on PATH and the editor started in the Go module root, the first
Neotest debug action loaded DAP and Delve reported `PASS` for `TestHello`.
Starting in the parent repository instead failed because Delve built outside
the Go module. A successful Neotest callback alone did not catch that failure.

## Themes and Mason Tool Installer

Five interleaved rounds of `scripts/profile-startup.sh` compared four
same-lock snapshots. The theme variant deferred Night Owl and Yukinord,
and the installer variant loaded Mason Tool Installer on command. Cendre
and Markview remained available at startup. Times are medians in ms (range).

| Snapshot | Empty | Rust file |
| --- | ---: | ---: |
| Current | 82.8 (79.4 to 88.0) | 143.6 (138.3 to 144.4) |
| Defer both themes | 79.0 (75.9 to 82.4) | 139.7 (136.1 to 141.3) |
| Defer installer | 80.1 (77.7 to 81.2) | 142.1 (137.8 to 145.9) |
| Defer themes and installer | 77.2 (76.0 to 83.0) | 137.4 (128.7 to 145.7) |

The medians favor deferral, but all ranges overlap the baseline. Keep
the current loading rules given the small sample and extra triggers.
The probe verified `:MasonToolsClean`, `:MasonToolsInstall`,
`:MasonToolsInstallSync`, `:MasonToolsUpdate` and `:MasonToolsUpdateSync`.
All three themes changed the `Normal` highlight. Night Owl left
`vim.g.colors_name` set to `cendre`, so that variable alone is not a
reliable selection check.

## Parser list

Keep the 24 entries in `ensure_installed`. Compare the current list with
`ensure_installed = {}` while leaving `auto_install = true` and installed
parsers in place. In ten interleaved pairs with the development lock above,
Tree-sitter manager setup took 1.909 ms median with the list and 1.589 ms
without it. The median paired saving was only 0.054 ms, ranging from a
0.379 ms slowdown to a 1.038 ms saving.

Run `AZITHRO_PROFILE_RUNS=7 scripts/profile-startup.sh` for each snapshot,
then reverse the order. The initial 5 to 6 ms startup difference disappeared
or reversed. Both snapshots parsed the Rust file and had an active highlighter.
This check did not measure downloads for a missing parser.

## Rust debugging

`lua/plugins/rust.lua` sets
`rustaceanvim.dap.autoload_configurations = false`. This keeps the Rust DAP
plugins unloaded during attach while preserving on-demand Rust debugging
through `<leader>dD` (`RustLsp debuggables`). The headless CodeLLDB check
confirmed that the mapping starts a real target, hits the source breakpoint,
and can terminate the session. Cargo debuggables are no longer eagerly added
to the generic nvim-dap configuration list; use the Rust debuggables command
to query and launch them. The Nix adapter callback and manual `Launch
executable` fallback remain configured.

On December 17, the local playground check exercised the Nix adapter
callback with the installed Mason CodeLLDB binary:

```sh
AZITHRO_TOOL_PROVIDER=nix \
AZITHRO_CODELLDB_COMMAND="$HOME/.local/share/nvim/mason/bin/codelldb" \
AZITHRO_PROFILE_PROJECT_LAUNCH='Rust playground: launch greetings' \
  scripts/profile-first-use.sh debug
```

The generic picker offered `Launch executable` and both project entries
from `.vscode/launch.json`, with no Cargo entries. The Cargo target and
named project launch both hit line 23 and terminated. The final warm Cargo
run took 550.3 ms to stop. This is a functional check, not a new timing
distribution. The manual fallback and attach entry were listed but not run.
Set `AZITHRO_PROFILE_PROJECT_LAUNCH` to an exact launch name to check a
different project, or omit it to run only the Cargo target.

The Nix CodeLLDB callback now connects to `127.0.0.1`. On this host
`localhost` resolved to `::1` first and nvim-dap did not retry IPv4.

## Limits

- Only the disposable same-lock comparison isolates the Rust DAP setting.
- Rust and Cargo artifacts were warm for the controlled first-use comparisons.
  These numbers do not describe a first-ever compilation.
- The regular app data did not have CodeLLDB. The debug validation used
  disposable Mason data with CodeLLDB `1.12.3`; install CodeLLDB before
  reproducing `debug` against a normal app profile.
- The debug measurement starts after Rust LSP attachment and ends at the first
  breakpoint. It does not include LSP startup, debugger installation, or a
  natural process exit.
- These are headless measurements on one Darwin host. They do not measure
  interactive UI responsiveness, cold plugin downloads, other platforms, or
  other project sizes.
