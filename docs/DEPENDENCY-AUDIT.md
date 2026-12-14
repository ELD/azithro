# External dependency audit

**Date:** 2026-10-19. **Scope:** M1, enabled features and their external command
requirements, compared with `nix/tools.nix`, Mason specifications, and the current
host shell. This is an audit, not a package/configuration change or a full
cross-platform runtime test. M2/M3 test-harness work is separate.

Local source checkouts for Kulala, Snacks, Tiny Code Action, Tree-sitter Manager,
Blink Pairs/Completion, Mason, Neotest Go/Vitest and Oil were verified against
their exact revisions in `nvim-pack-lock.json`. Findings below use those sources,
not assumptions from older plugin documentation.

No packages were installed, plugins updated, credentials read, license tokens
requested, authenticated APIs contacted, or live editor state modified. Command
availability was inspected in the agent's inherited host shell; that is distinct
from proving behavior in a clean Home Manager wrapper.

## Recheck on 2026-12-13

**Decision:** Keep Kulala's per-app downloads. The development lock now
selects [v8.1.2](https://github.com/mistweaverco/kulala.nvim/releases/tag/v8.1.2)
(`74770c99`), the latest upstream tag and `main` HEAD at this check. It
targets core `3.2.4`, matching the managed app's mutable lock. Only the
development manifest changed. The live checkouts were not updated.

Before the lock change, the installed plugin HEADs matched these manifests:

| App and manifest | Kulala | Default core |
| --- | --- | --- |
| `azithro`, working-tree lock | `6.35.2` at `e50d91de` | [1.4.1](https://github.com/mistweaverco/kulala.nvim/blob/e50d91de782404234cde10dc4a83c4f30f9219a0/lua/kulala/globals/versions/backend.lua) |
| `nvim`, mutable state lock | `8.1.2` at `74770c99` | [3.2.4](https://github.com/mistweaverco/kulala.nvim/blob/74770c994f361046ee56577172a4ca5f5472e380/lua/kulala/globals/versions/backend.lua) |

Neither app had the default executable. Both downloaders still require a token
and use `sha256sum` on Unix. The [8.1.2 resolver](https://github.com/mistweaverco/kulala.nvim/blob/74770c994f361046ee56577172a4ca5f5472e380/lua/kulala/cmd/kulala_core_bridge.lua)
uses the configured path or the app's download location. An explicit path
bypasses the [downloader's version check](https://github.com/mistweaverco/kulala.nvim/blob/74770c994f361046ee56577172a4ca5f5472e380/lua/kulala/backend.lua).
Check compatibility per app before sharing an external binary.

The Darwin shell had `gh`, `curl`, `chmod`, `sha256sum`, `xattr`, `tar`,
`gzip`, `unzip`, `pbcopy` and `pbpaste`. It lacked `kulala-core`, `websocat`
and `wscat`. `:AzithroHealth` now reports missing prerequisites without
running a download. A licensed HTTP round trip remains open. The original
audit below records the earlier lock.

## Original findings and priorities

| Priority | Finding | Current host versus module guarantee | Recommended decision |
| --- | --- | --- | --- |
| High, HTTP feature | Kulala requires its separate native `kulala-core` backend; its default download requests a license token | No core executable on host PATH or at either default `azithro`/`nvim` download location inspected; neither Nix tools nor Mason provisions it | Decide whether to accept/provision this backend or revisit the HTTP client before calling HTTP support ready |
| Medium, portability | Kulala's Unix downloader directly calls `sha256sum` | Available globally here; not explicitly supplied by `nix/tools.nix`; macOS's `shasum` is not an automatic fallback | If retaining default Kulala downloads, explicitly provide `pkgs.coreutils` or document the global prerequisite |
| Medium, enabled mappings | Snacks GitHub issue/PR pickers invoke `gh` | Available globally here, but absent from Azithro's explicit package list | Supply `pkgs.gh` in the reusable module, or document it as user-owned; authentication remains user-owned |
| Medium, optional mappings | `<leader>aw` / `<leader>aW` require `websocat` / `wscat` | Neither found here; neither is supplied by the module or Mason | Choose one supported default (recommend `websocat`) or explicitly leave both optional; do not install both just to satisfy mappings |
| Medium, Linux portability | `clipboard = "unnamedplus"` needs a functioning clipboard provider/session | macOS `pbcopy`/`pbpaste` available; the module provisions no Linux clipboard provider | Document or conditionally provision Wayland `wl-clipboard`, X11 `xclip`, or an appropriate terminal/OSC52 setup, based on actual usage |
| Low, minimal-host portability | Mason health expects `tar` and `gzip`; these are not explicit packages | Both available as OS tools here | Either include archive tools for a self-contained prerequisite set or document reliance on the host; no need to add every optional installer/runtime |

### Kulala: the important change in assumptions

The original audit used `eebe4464c8937ad7313008a8b690e63d140d6638`.
Its default backend version was **1.3.1**, with expected checksums supplied by
the plugin. This is not an entirely unversioned download, but installation/state
still lives outside Home Manager and Mason.

- `kulala_core.path` defaults to nil. The plugin uses its own downloaded binary
  at `stdpath("data")/kulala.nvim/bin/kulala-core` unless a path is configured.
- A fresh/outdated default installation resolves a saved/environment token or
  prompts for one; `KULALA_CORE_LICENSE_TOKEN` is the supported environment
  setting. This finding is about the download gate, not a determination of
  pricing or legal redistribution terms.
- An explicitly configured executable path bypasses the downloader. Merely
  adding `kulala-core` to PATH is not enough for the default bridge resolver;
  configure `kulala_core.path` as well if provisioning it externally.
- Default download prerequisites include `curl`, `sha256sum`, and `chmod`.
  `curl` is already explicit; the latter utilities are only available here via
  the wider system/global environment. The downloader also has macOS-specific
  launch/quarantine handling using the OS's `xattr`.
- The plugin has its own HTTP grammar installation enabled, requiring the
  Tree-sitter CLI and compiler prerequisites already supplied by Azithro.
- HTTP response formatting and native WebSocket operations are delegated to
  the core. **Do not add jq, xmllint, or grpcurl solely on the assumption that
  this locked Kulala version needs them.** References in test helpers/legacy
  examples are not proof of active default subprocess dependencies.
- Azithro's separate WebSocket terminal helpers still require their named
  clients, regardless of Kulala's own native WebSocket support.

Source evidence at the locked revision:
[defaults](https://github.com/mistweaverco/kulala.nvim/blob/eebe4464c8937ad7313008a8b690e63d140d6638/lua/kulala/config/defaults.lua),
[downloader/checksums](https://github.com/mistweaverco/kulala.nvim/blob/eebe4464c8937ad7313008a8b690e63d140d6638/lua/kulala/backend.lua),
[bridge resolution](https://github.com/mistweaverco/kulala.nvim/blob/eebe4464c8937ad7313008a8b690e63d140d6638/lua/kulala/cmd/kulala_core_bridge.lua),
[health](https://github.com/mistweaverco/kulala.nvim/blob/eebe4464c8937ad7313008a8b690e63d140d6638/lua/kulala/health.lua).

## Coverage that is already sound

| Feature | External requirements / owner | Assessment |
| --- | --- | --- |
| Plugin bootstrap and navigation | `git`, `curl`, `fd`, `rg` | Explicit Nix packages cover these; `fd` also supports Snacks Explorer |
| Git UI | `git`, `lazygit` | Both explicit; GitHub hosting/auth is a separate `gh` concern |
| Tree-sitter Manager | `tree-sitter`, `git`, C compiler | Its locked health check lists these, all supplied; real grammar compilation still needs platform/build validation |
| Blink native artifacts | Download tooling/network and platform-compatible libraries | `curl` and compiler prerequisites supplied; Pairs downloads on first setup if needed, independently of Mason |
| Standard LSP/format/lint/DAP tools | Mason ensure lists and explicit provider routing | Configured tools have owners; LSPs auto-ensure, other tools require `:MasonToolsInstall`; missing installs are not reasons to duplicate tools in Nix |
| Go tests | `go`, compiler for the adapter's default `-race`; Delve for debugging | Go/compiler supplied; Delve is in Mason's tool list; `gotestsum` is optional, not the default runner |
| Rust tests/checks/format | Cargo/rustc, rustfmt, Clippy; CodeLLDB for debugging | rustup supplied, but toolchain/components must be installed separately; CodeLLDB is Mason-owned |
| Vitest | Node and the application's Vitest dependency | Node/npm supplied; project-local `node_modules/.bin/vitest` is preferred; a missing global `vitest` is not itself a gap |
| TypeScript runtime examples | Node plus project-local `tsx`, or compiled JS/source maps | `tsx` and build output remain application dependencies, not Mason editor tools |
| Code-action diff previews | Tiny Code Action's default `vim` backend uses `vim.diff` | No requirement to add `delta`, `difftastic`, or `diff-so-fancy` for this configuration |
| Optional AI | `opencode`, configured provider credentials | Disabled by default; command available globally here, not supplied by this module; keep opt-in/user-owned |
| Remote Oil access | SSH/SCP when using remote paths | Available as OS/global tools here; optional remote operations should not force new default packages |

`jq`, `xmllint`, OpenSSL, `difft`, Node, npm, Go, Rust commands, compiler tools,
and GitHub CLI being available on this machine does not imply Azithro's module
provides them all. Conversely, absence of optional `grpcurl`, `gotestsum`,
`delta`, or a global Vitest executable does not break the configured baseline.

## Missing-dependency feedback

- WebSocket helpers already check the requested executable and warn with its
  name before opening a terminal. Improvement: include the chosen installation
  convention after deciding which client to support by default.
- The local GitHub mappings have no Azithro preflight; they rely on Snacks/CLI
  process failures. Improve the error to distinguish missing `gh`, missing
  authentication, and a directory without a GitHub remote. Do not auto-authenticate.
- Kulala has health/download errors, but its locked health check focuses on the
  backend and does not provide a comprehensive prerequisite check such as
  `sha256sum` availability. The [setup instructions](../README.md#api-and-websocket-testing)
  now cover the token, download prerequisites and verification steps.
- Rust tooling ownership needs to remain explicit: `rustup` is a manager, not
  proof that rustfmt/Clippy are installed for the selected toolchain.
- Linux loader compatibility for Mason/native binaries remains platform work;
  this audit does not establish NixOS runtime compatibility or configure nix-ld.

## Remaining follow-up

1. Verify the selected Kulala downloader and a real request once licensed.
2. Choose whether `gh` is guaranteed by the reusable module or stays global/user-owned.
3. Choose one WebSocket client or explicitly retain optional-only helpers.
4. Decide whether to package `sha256sum` or require it on PATH. Clarify the
   archive and platform clipboard prerequisites without indiscriminate packages.
5. Add actionable guards/documentation and focused missing-command tests, then
   update Nix inventory checks only for approved package changes.

The M1 audit is complete. HTTP validation and the remaining package decisions are open.
