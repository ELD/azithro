# Startup and first-use performance

This records the F1/F2 measurements and the Rust DAP loading change. Results
were collected on 2026-12-16 on arm64 Darwin with Neovim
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

The `test` mode measures the first Neotest process run in a fresh editor and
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

## Decision

`lua/plugins/rust.lua` sets
`rustaceanvim.dap.autoload_configurations = false`. This keeps the Rust DAP
plugins unloaded during attach while preserving on-demand Rust debugging
through `<leader>dD` (`RustLsp debuggables`). The headless CodeLLDB check
confirmed that the mapping starts a real target, hits the source breakpoint,
and can terminate the session. Cargo debuggables are no longer eagerly added
to the generic nvim-dap configuration list; use the Rust debuggables command
to query and launch them. The Nix adapter callback and manual `Launch
executable` fallback remain configured. Project `.vscode/launch.json` loading
was not separately exercised in this benchmark.

Night Owl, Yukinord, Mason Tool Installer, and the parser set were not deferred.
The startup comparison did not isolate a reliable gain from changing their
triggers, and changing them could delay theme selection, installation commands,
or parser availability. Their individual costs were not benchmarked.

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
- Project `.vscode/launch.json` behavior was not revalidated. The Rust DAP
  autoload setting changed only eager Rust configuration registration.
- Night Owl, Yukinord, Mason Tool Installer, and parser costs were not isolated
  from the rest of startup.
- These are headless measurements on one Darwin host. They do not measure
  interactive UI responsiveness, cold plugin downloads, other platforms, or
  other project sizes.
