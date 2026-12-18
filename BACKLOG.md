# Development workflow backlog

Prioritized follow-up from the configuration review. This is planned work, not
a request to change the current defaults immediately.

## Starting gate

**Baseline validation passed (user-reported).** The user confirmed that the
configuration works after committing and pushing the changes and updating the
flake dependencies. W1 through W4 are complete for the workflows described
below. This records user validation, not a claim that every target platform
was tested.

Detailed build, activation, platform compatibility, and real Mason workflow
checks are tracked separately in [NIX-READINESS.md](NIX-READINESS.md), especially
C3–C5; reconcile those historical checklist entries with specific evidence as
needed. Do not treat the older installed Nix-tool wrapper or the Nix-provider
smoke as validation of the new Mason-default wrapper.

Preserve the validated baseline and existing plugin/tool ownership. Avoid adding
plugins when native commands, mappings, or existing terminal tools suffice.
Any newly discovered baseline blocker takes precedence over enhancements.

## Recommended order after W4

The 2026-12-13 review compared the Azithro working tree with Spartanvim in
`~/.nixos-config/modules/shared/config/sigmavim`. The goal is to open a project,
navigate and edit it, understand diagnostics, format, run, test, debug where
supported, and return to the same working context later.

| Order | Focus | Items |
| --- | --- | --- |
| 1 | Confirm which config and tools run, then fix toggle behavior | M5, R1–R3, M1–M3 |
| 2 | Restore everyday editing and navigation | K1–K3 |
| 3 | Make LSP actions and diagnostics predictable | L1–L3 |
| 4 | Organize language support around buffers and project roots | A1–A2 |
| 5 | Complete language workflows | H1, RUST1, M4, RUST2, GO1, TS1, DEV1 |
| 6 | Restore project context and validate real workflows | W5–W6, E1–E2 as needed |
| 7 | Measure startup and defer unnecessary work | F1–F2, E3 as needed |

Capture the F1 baseline before changing load triggers. P3 items remain optional.
Keep the current Git hunk actions, Snacks pickers, Trouble, Markdown editing,
Conform, Neotest, and DAP workflows when restoring older shortcuts.

## P1 — Close everyday workflow gaps

- [x] **W1 — Establish project-local run/debug conventions.**
  - **Acceptance:** user confirmed the workflow worked and accepted W1 after
    testing the playground. The missing `SPC dp` mapping was traced to an older
    deployed config, not the project; `SPC dc` successfully opened selection.
    This records user acceptance, not automated verification of every language
    and attach path.
  - **Implementation:** uses native `.vscode/launch.json` with explicit terminal
    build/run steps; Go/Rust/TypeScript examples and trust/workspace guidance
    are in [project workflows](docs/PROJECT-WORKFLOWS.md). Added launch selection
    and Cargo run/debug mappings, preserving existing Rust DAP targets.
    Offline regression checks pass. A focused check against the locked real
    nvim-dap source passed native Go/Rust/TypeScript launch-file discovery,
    reloading, workspace switching, and command availability in disposable
    editor state. The initial full-plugin smoke timed out on shallow mirrors.
  - **M3 follow-up (2026-12-13):** Both provider checks exposed missing
    `:DapNew` after a module-first load. ZPack uses `:packadd!` on that path.
    DAP now sources its command script if the command is missing. A disposable
    probe dispatched `SPC dp` twice in each load order (key first and module
    first), intercepting the launch handler before it could start a session.
  - Choose a documented mechanism for project working directories, arguments,
    environment files, build steps, and launch/attach configurations.
  - Cover a TypeScript backend using its actual runtime/build command, not just
    the generic “launch current file” configuration.
  - Surface Rustaceanvim's Cargo-aware run/debug commands alongside the generic
    DAP workflow; retain manual executable selection as a fallback.
  - **Done when:** representative Go, Rust, and TypeScript services can be
    launched/debugged with project-specific settings without editing Azithro's
    shared Lua configuration. Document the tested paths and any trust/security
    implications of loading project-local configuration.

- [x] **W2 — Document and verify global tools and optional project environments.**
  - **Final policy:** one global Home Manager configuration, launched normally
    with `nvim`, inherits global tools and exported variables from the launching
    terminal. Mason remains the default editor-tool provider, with a Nix opt-in.
    Dev shells and `.envrc` `use flake` are optional. Separate editor processes
    are needed only for distinct inherited environments; no refresh plugin.
    This supersedes the original dev-shell-first proposal at the user's request.
  - **Implementation:** [project environments](docs/PROJECT-ENVIRONMENTS.md)
    documents launch/switch behavior and provider boundaries. Home Manager
    exposes `toolProvider`; explicit Mason formatter/linter and TypeScript
    server selection prevent project-local executable overrides. Mason's
    explicit PATH prepend preserves Rustaceanvim's native discovery. Offline
    provider-resolution checks pass, as does a disposable check of the locked
    real Mason setup's PATH precedence (Mason gopls, project Node/Go).
    Home Manager evaluations pass for Darwin/Linux, including the Nix opt-in.
    A real disposable `nix develop` check verified inherited shell variables,
    a Nix Go toolchain, and unchanged environment after `:tcd`.
    Global-first documentation and optional-shell boundaries are complete;
    closing this item does not claim every deployed language/platform was tested.
  - Document normal global launch, optional `nix develop` / `use flake`
    convenience, and separate processes only for distinct environments.
  - Distinguish project environment handling from this repository's development
    `.envrc`; retain the agreed no-environment-refresh-plugin policy.
  - Check which Node, Go, Rust, formatter, and adapter executables win when
    project environments, the Home Manager wrapper, and Mason coexist.
  - **Done when:** the supported launch/switch workflow is documented and
    the intended global/provider boundary is verified. Any
    restart requirements are explicit.

- [x] **W3 — Add format-on-save escape hatches.**
  - **Implementation:** `SPC uf` toggles the current buffer and `SPC uF` toggles
    the session. Either disabled flag blocks automatic formatting; enabling the
    session preserves buffer exclusions. `SPC cf` remains available in normal
    and visual mode, now without requiring an attached LSP. Defaults, provider
    ownership, and existing timeout/C/C++ fallback policy are unchanged.
  - **Validation:** offline tests cover precedence, new buffers,
    and manual formatting. A focused test with the locked real Conform plugin
    passed actual save-event/disk-content checks and manual formatting with
    both automatic flags disabled and no attached LSP. No new exclusions or
    plugins were added. Deploy/restart before using the new mappings.
  - Provide discoverable buffer-local and session-wide toggles using the
    existing Conform setup. Keep formatting enabled by default.
  - Define precedence between toggles and document whether explicit formatting
    remains available while automatic formatting is disabled.
  - Consider generated/large-file exclusions only where actual usage warrants
    them; do not silently introduce broad exclusions.
  - **Done when:** save formatting can be disabled and restored without editing
    configuration, explicit formatting behaves as documented, and regression
    tests cover toggle precedence.

- [x] **W4 — Complete common test controls.**
  - **Acceptance:** user confirmed the Go/Rust playground workflows work after
    restarting from the actual module/crate roots. This closes W4 for the
    documented project-root workflow, not arbitrary parent-directory inference
    or a claim that real Vitest/debugger runs were validated.
  - **Implementation:** `SPC ta` runs one
    discovered adapter/project-root suite, choosing explicitly when multiple
    roots/frameworks are active. No discovered suites gives an actionable
    message; picker cancellation does nothing. `SPC tl` delegates to Neotest's
    session-wide rerun-last, retaining target, adapter, arguments and strategy.
    Existing test mappings and adapter configuration are unchanged.
  - **Validation:** offline mapping/scope/cancellation checks pass. A focused
    check with locked real Neotest/Nio consumers passed native suite routing and
    last-run retention for Go/Rust/Vitest client fixtures, including DAP args and
    missing previous targets. No real adapter tests or debugger were launched.
    User acceptance for the Go/Rust project-root workflows is recorded above.
  - **Rust discovery follow-up:** local logs and an isolated regression exposed
    `neotest-rust` calling synchronous Cargo metadata lookup from a fast-event
    directory filter (`E5560`). The configured adapter now schedules that filter
    onto the main loop, preserving its Cargo target exclusion and leaving the
    shared upstream adapter unchanged. The regression failed before the fix and
    passed afterward with locked real plugins: inline Rust discovery, Cargo test
    execution, suite selection and rerun all passed. The user subsequently
    confirmed the local retest; no playground source changes were needed.
  - **Nested-playground context follow-up:** the user's later Rust empty-metadata
    callback and Go missing-module error were traced to suites registered at the
    outer Azithro cwd. Direct checks confirmed Cargo returns no JSON there and
    Go reports `GOMOD=/dev/null`, while both fixture roots resolve correctly.
    Earlier local-testing instructions omitted changing into the fixture root;
    README guidance now makes that explicit and explains restarting to discard
    stale adapter roots. Arbitrary parent-cwd/multi-root inference is not proven
    by the isolated per-project tests and is outside the accepted workflow.
  - Add discoverable run-suite and rerun-last mappings alongside nearest/file,
    debug, watch, output, and stop controls.
  - Define suite scope explicitly for workspaces/monorepos.
  - **Done when:** the mappings work for representative configured adapters,
    appear in the cheatsheet, and do not conflict with existing mappings.

## P2 — Improve dependency clarity and maintenance confidence

- [x] **M1 — Audit optional external command dependencies.**
  - **Verified 2026-12-15:** The checkout's `SPC ar` mapping returned HTTP
    `200` and `azithro-m1-ok` from a loopback server using the `nvim` app's
    licensed core. `:checkhealth kulala` and the offline suite passed.
    See the [dependency audit](docs/DEPENDENCY-AUDIT.md#verification-on-2026-12-15).
  - **Kulala decision (2026-12-13):** Keep Kulala and its per-app downloader.
    Updated only the development lock's Kulala entry to upstream `v8.1.2`
    (`74770c99`, core `3.2.4`).
  - **Validation:** The isolated offline suite passed. In a disposable Mason
    session, ZPack restored just Kulala from `6.35.2` to `8.1.2` using the
    prefetched tag and native offline lock targeting. After restart the real
    plugin loaded lazily, registered all seven HTTP/REST mappings locally,
    retained split settings and reached the installer with the core absent.
    Parser setup and backend installation were stubbed. See the
    [dependency recheck](docs/DEPENDENCY-AUDIT.md#recheck-on-2026-12-13).
  - **Ownership:** Users supply `gh`, `sha256sum` and their chosen WebSocket
    client. The README documents archive and clipboard prerequisites. Offline
    tests cover missing GitHub and WebSocket commands. Nix inventory is unchanged.
  - Inventory commands used by enabled features, including `gh`, WebSocket
    clients, and Kulala's dependencies at the locked plugin revision.
  - Decide which belong in `nix/tools.nix` and which remain optional/user-owned.
    Do not add both WebSocket clients merely because both have mappings.
  - Verify a real Kulala request and response before describing HTTP support
    as ready. Putting the core on `PATH` alone does not configure the plugin.
  - **Done when:** required and optional dependencies are documented, missing
    optional tools produce actionable feedback, and Nix checks reflect any
    intentional package inventory changes.

- [x] **M2 — Make offline tests independent of the live configuration.**
  - **Verified 2026-12-13:** A copy of the installed config reproduced the
    bundled-lock assertion in `tests/pack.lua`. The runner now gives offline
    commands a clean environment, temporary home and private XDG search paths.
  - `bash tests/run.sh` passed on unwrapped `0.14.0-nightly+8a7d6a8` with
    the live installation and separately with conflicting config and data
    fixtures. Checks of 282 live paths, including lockfiles and plugin Git
    metadata, found no changes. An empty home with explicit `NVIM` passed on
    `0.13.0-nightly+8cf5599`. Cleanup passed on success and forced failure.
  - Isolate relevant config/search paths in the runner without modifying user
    configuration or plugin data. Preserve explicit test-binary selection.
  - **Done when:** the standard offline command passes both with and without a
    live Azithro installation, uses local modules, and leaves live state intact.

- [x] **M3 — Align automated smoke coverage with the default provider.**
  - **Verified 2026-12-13 on arm64 Darwin:** The former Mason smoke
    passed on unwrapped `0.14.0-nightly+8a7d6a8`. With the provider unset,
    Mason loaded its integrations, prepended its temporary bin directory and
    resolved Conform and lint commands there. The Nix smoke passed on
    `0.13.0-nightly+8cf5599` and kept Mason unloaded.
  - Both runs installed 45 locked plugins in fresh state, exercised native
    Blink Pairs and passed the W1 launch discovery checks. The automated smoke
    has since been retired. See [manual startup](tests/README.md#try-a-clean-startup)
    and [remaining host checks](NIX-READINESS.md#5-external-cutover-gates--remaining-work).

- [x] **M4 — Document project-specific Rust overrides.**
  - Verified Clippy with `["postgres","tracing"]` and `"all"` in two Cargo
    workspaces with separate clients. See [analyzer features](docs/PROJECT-WORKFLOWS.md#analyzer-features).
  - Preserve the current all-features intent. The installed rust-analyzer schema
    uses `cargo.features = "all"`. Validate that spelling before replacing the
    deprecated `allFeatures = true` in [rust.lua](lua/plugins/rust.lua).
  - Use Rustaceanvim's existing `.vscode/settings.json` support. Document an
    example for a crate with mutually exclusive features:
    `{"rust-analyzer.cargo.features":["postgres","tracing"],"rust-analyzer.check.command":"clippy"}`.
    Explain when to use `:RustAnalyzer reloadSettings` or restart the client.
  - Distinguish analyzer settings from project-selected Rust toolchains and
    components, Cargo build arguments, and W1's `.vscode/launch.json`.
  - **Done when:** verify the effective features and checks in two workspaces,
    one with overrides and one using shared defaults, without editing Azithro.

- [x] **M5 — Keep deployment and rollback guidance current.**
  - **Prior review snapshot:** the development `.envrc` selected `azithro` and the
    working tree. Home Manager selected `nvim` and an older store snapshot.
    The flake pin matched Git HEAD, but the working tree also contained W1–W4
    changes. Check the active paths and revision again before diagnosing a
    missing mapping. An editable checkout link alone does not select it.
  - **Declared paths:** the repository `.envrc` selects unwrapped Neovim,
    `NVIM_APPNAME=azithro`, Mason, and the checkout's tracked lock. The system
    Home Manager module imports the pinned input for its normal store-backed
    output and separately declares an editable output at
    `~/.nixos-config/checkouts/azithro`. Both select Mason by default; only the
    editable output reads the working tree, and only after that output is active.
  - **Read-only recheck (2026-12-13):** `~/.config/azithro` and
    `~/.nixos-config/checkouts/azithro` both resolve to this checkout, but
    `~/.config/nvim` resolves through Home Manager's config link to a filtered
    Nix-store source. The installed `nvim` wrapper script sets
    `NVIM_APPNAME=nvim`, `AZITHRO_TOOL_PROVIDER=mason`, and
    `AZITHRO_PACK_LOCK` under `~/.local/state/nvim`. `~/.nixos-config/flake.lock`
    pins Azithro to `1da53cc`, the current Git `HEAD`; the installed source lock
    matches that revision's lock. The working tree's W1–W4 mapping edits and
    lock changes are outside that pin. The mutable state lock differs from both.
  - **Validation (2026-12-13):** [Isolated Darwin probes](NIX-READINESS.md)
    confirmed Mason in both apps. `SPC dp`, `uf`, `uF`, `ta`, `tl` and Rust-only
    `dR` / `dD` were present in the development copy and absent with the
    installed store init and redirected wrapper lock. The offline suite passed
    including the native lock round trip. [Deployment guidance](nix/HOW-IT-WORKS.md)
    covers active paths and the separate store and checkout restore procedures.
    No system activation or rollback was performed.
  - Reconcile stale readiness notes with observed deployment evidence without
    erasing useful historical context.
  - Keep the boundaries explicit: Nix rolls back configuration/packages, not
    Mason installations, mutable plugin state, or editable checkouts.
  - **Done when:** setup/update/rollback instructions agree with the supported
    deployment and describe the separate plugin-lock restore procedure.

## Reliability and editor state

- [x] **R1 — Make missing tools and provider differences visible.**
  - **Validation (2026-12-13):** Rechecked 14 development and 23 managed Mason
    packages. With copies of each app's plugins, tools and lock, the working
    config's `:AzithroHealth` showed the correct app, paths, Go formatter order,
    attached gopls and module root. Only `nvim` resolved Mason goimports. Both
    lacked gofumpt, Delve and js-debug-adapter but resolved system `dlv`.
    A separate Nix-provider probe flagged missing external overrides without
    loading Mason. Opening and closing the report preserved lazy plugin state.
    The offline suite passed, including provider and missing-path fixtures.
    These checks used disposable state, not a deployment or adapter launches.
  - The review found 14 Mason packages under `~/.local/share/azithro` and 23
    under `~/.local/share/nvim`. Both had rust-analyzer, gopls and TypeScript.
    Only `nvim` had CodeLLDB, goimports, Prettier and Tailwind CSS. Neither
    Mason installation had gofumpt, Delve or js-debug-adapter. System `dlv`
    was available. Recheck these observations rather than hard-coding them.
  - Explain why the inventories differ: LSP packages are ensured automatically;
    [mason-tools.lua](lua/plugins/mason-tools.lua) sets `run_on_start = false`.
    Run `:MasonToolsInstall` in each Mason app in use, then verify the selected
    executable. An installed system binary may not satisfy an explicit Mason path.
  - Add `:AzithroHealth` to report app, config/data/lock paths, tool provider,
    active clients and roots, formatters, linters, adapters and missing tools.
    Include actionable fixes for M1 dependencies and distinguish project tools
    from editor tools. Keep the check read-only and usable without Mason.
  - **Done when:** the report explains a missing tool or wrong deployment in
    either namespace and shows the executable Azithro will actually use.

- [x] **R2 — Respect local wrap and inlay hint choices.**
  - **Validation (2026-12-13):** A gopls integration check reproduced the
    second-attach reset before the fix. With the native default set once,
    the locked Snacks `882c996c` toggles passed on Neovim `0.13+7e2e3f8`
    and `0.14+8a7d6a8` nightlies. Two splits kept independent wrap values.
    Two buffers shared gopls `v0.23.0`; disabling hints in one survived a
    second client and full stop/start. The other returned hints, as did the
    first after re-enabling. Only the fixture enabled `assignVariableTypes`.
    The isolated offline suite passed.
  - [Snacks](lua/plugins/snacks.lua) toggles `SPC uw` on the current window.
    [editor.lua](lua/config/editor.lua) defaults to `nowrap`. Switching windows
    can reveal a different value. Use `:verbose setlocal wrap?` to find the
    last setter. Notification wrapping is a separate window style.
  - `SPC uh` controls the current buffer. [Startup](lua/config/autocmds.lua)
    sets `vim.lsp.inlay_hint.enable(true)` once. Check
    `:lua =vim.lsp.inlay_hint.is_enabled({bufnr=0})`.
  - A client can support hints and return none. GO1 and TS1 enable selected
    categories that the servers originally disabled.
  - **Done when:** verify two splits, two buffers, a second client attaching,
    and a server restart. Disabled hints stay off in that buffer, and enabled
    hints appear on examples where the server produces them.

- [x] **R3 — Define preference scope and persistence.**
  - **Implementation:** [Preference scope](README.md#preference-scope) documents
    the window and buffer controls, `SPC uW` / `uH` new-file defaults, `ux`
    diagnostic exclusions and explicitly saved per-app background. The session
    relative-number toggle respects locally hidden numbers. W3 still owns format
    flags. Native `localoptions` remains opt-in for W5 because it also saves
    local mappings and unrelated options.
  - **Validation (2026-12-13):** The original preference checks passed on the same
    0.13 and 0.14 nightlies as R2, including split isolation, hidden buffers,
    delete/wipe, diagnostics precedence and three-process session checks.
    `localoptions` restored wrap, spelling and relative numbers, but neither
    session restored buffer hint, diagnostic or format exclusions. A separate
    cached-plugin launch restored Cendre light after restart and reset temporary
    toggles. The gopls regression and isolated offline suite passed.
  - Proposed defaults: wrap per window and hints per buffer, each with a session
    default; spelling per window or filetype; relative numbers and indent guides
    per session; diagnostics per session with buffer overrides. Preserve W3's
    format controls. Make the affected scope clear in toggle descriptions.
  - Persist explicitly chosen cross-restart preferences such as background
    under `stdpath("state")`. Keep temporary overrides temporary. Evaluate
    `sessionoptions+=localoptions` for restoring window options in W5. It does
    not save LSP hint state.
  - **Done when:** document what survives window changes, buffer deletion,
    session restore and restart. Verify each scope without overwriting local
    choices on every `BufEnter`.

## Editing and navigation

- [x] **K1 — Restore frequently used editing mappings.**
  - **Verified 2026-12-13:** The offline suite passed on the 0.13 and 0.14
    nightlies used for M2. The original keymap checks exercised counted
    visual moves at buffer boundaries, indent retention, clipboard and named
    registers, substitution, centered navigation, windows, tabs and buffers.
    The clipboard provider was an in-memory fixture.
  - With disposable plugin copies on both nightlies, the real WhichKey trees
    showed the window (`SPC w`) and tab (`SPC T`) groups and the new actions.
    `SPC cp` copies the path, `SPC D` discards text and `SPC sr` starts a
    substitution. Formatting, debugging, test and search mappings remained
    available. See [editing shortcuts](CHEATSHEET.md#editing).
  - In [keymaps.lua](lua/config/keymaps.lua), restore visual `J` / `K` for
    moving lines, centered `<C-d>` / `<C-u>` and `n` / `N`, and selection
    retention after `<` / `>`. Support paste and delete without losing the
    clipboard, word-under-cursor substitution, and copying the current path.
  - Restore convenient split creation, equalization, closing, tab navigation,
    and buffer management. Reassign legacy conflicts: `SPC cf` now formats,
    `SPC d` groups debugging, `SPC t` tests and `SPC s` search.
  - **Done when:** normal and visual actions work with counts and registers
    where applicable. Check WhichKey and update the [cheatsheet](CHEATSHEET.md).

- [x] **K2 — Restore file and syntax navigation.**
  - **Verified 2026-12-14 in disposable 0.13 and 0.14 nightlies:** added the
    approved [Harpoon 2](lua/plugins/harpoon.lua) and [mini.surround](lua/plugins/surround.lua)
    specs with key-based loading. The development lock gained only those two
    entries. Harpoon reuses the locked Plenary dependency.
  - After a full restart, opening the other project first and returning to a
    Git subdirectory preserved all four reordered slots. Checked direct jumps,
    previous/next wrapping and menu selection. A separate 0.14 check verified
    deletion and saving with `q`. See [project files](CHEATSHEET.md#project-files).
  - The original offline checks expanded `123` to `(123)` in Lua, left
    normal and visual modes intact without a parser and visited two undo
    branches with `SPC ut`. `SPC su` still opens Snacks undo history.
  - The former full-plugin smokes passed on
    arm64 Darwin with 47 fresh locked checkouts each, Mason on 0.14 and Nix on
    0.13. They checked surround edits, native `s`, Blink's insert binding,
    project navigation and WhichKey. The mirrors retained named branches
    and the smoke rejected empty checkouts even if Git reported the locked HEAD.
  - Evaluate Harpoon 2 for persistent per-project slots, direct jumps to four
    files, a list picker and previous/next navigation. Recent files and open
    buffers do not preserve a user-selected order.
  - Restore add/change/delete surround operations with `mini.surround` if
    approved. Blink Pairs handles insertion. Restore normal/visual `<C-Space>`
    for `vim.treesitter.select("parent")` without taking Blink's insert binding.
  - Keep `SPC su` for Snacks undo history. Try the bundled `:packadd nvim.undotree`
    and `:Undotree` on `SPC ut` for the branching view before adding a plugin.
  - **Done when:** slots survive a restart and stay separate across projects;
    selection expands in parsed files, missing parsers fail gracefully, and
    surround edits and undo navigation work without mapping conflicts.

- [x] **K3 — Restore cursor position and editing feedback.**
  - **Verified 2026-12-14:** On Neovim 0.13 and 0.14 nightlies, reopening a
    changed file restored the cursor, ignored a missing line and clamped a
    shortened line. Explicit `+line` jumps won. A real gopls definition jump
    on 0.14 landed on the definition instead of the saved position.
  - Checked that yank highlighting clears and Markdown, TeX and plain TeX
    disable automatic comment wrapping and continuation locally. Conform's
    filetype formatters handle whitespace. Prettier preserved two-space hard
    breaks, plain text kept trailing spaces, and either W3 toggle stopped
    automatic formatting. The offline suite passed.
  - Restore the last valid cursor mark on ordinary file reopen. Skip special
    buffers and respect explicit jump targets. Flash yanked text briefly.
  - Review the old Markdown/TeX comment-continuation settings. Use filetype
    rules for trailing whitespace so Markdown hard breaks and intentional
    whitespace survive. Respect W3 when formatting is disabled.
  - **Done when:** reopen a changed or shortened file, follow a definition,
    yank text, and save Markdown with hard breaks without unintended edits.

## LSP usability

- [x] **L1 — Remove mapping conflicts and duplicate highlighting.**
  - **Verified 2026-12-14:** On the 0.13 and 0.14 nightlies used for M2,
    `grr` opened Snacks and all five native `gr` actions dispatched. With two
    gopls clients, Neovim originally drew six marks for three references.
    Each nonempty reply now replaces the previous highlights. Snacks Words
    made one request per client, `[[` and `]]` navigated the three references,
    and the original Go motions returned after the last client stopped.
  - Move the immediate `gr` Snacks references picker to `grr`. Preserve native
    `gra`, `gri`, `grn`, `grt` and `grx` for actions, implementations, rename,
    type definitions and code lenses. Scope LSP-only actions to capable buffers.
  - Let Snacks Words own reference highlighting and `[[` / `]]`. Remove the
    parallel `CursorHold` / `CursorMoved` request and clear handlers once
    verified. The locked Blink already registers completion capabilities.
  - **Done when:** the longer mappings work at normal typing speed, references
    highlight once, and navigation works after a second client attaches or
    detaches. Verify ordinary non-LSP buffers retain their native motions.

- [x] **L2 — Add a discoverable `SPC l` management group.**
  - **Verified 2026-12-14:** WhichKey showed all eight [LSP controls](CHEATSHEET.md#lsp-management)
    on both nightlies. Checked the root and definition previews, log split,
    buffer lens toggle, missing-client messages and picker cancellation.
    Restart reattached two buffers while another client answered a definition
    request. Stop affected only the selection.
  - `:lsp restart NAME` targets every matching client. The mapping uses
    Neovim's guarded `client:_restart()` instead. On 0.14 a second gopls root
    kept its client ID. `SPC lc` dispatched `gopls.generate` in a fixture
    with execution intercepted.
  - Proposed keys: `li` for `Snacks.picker.lsp_config({ attached = 0 })`,
    `lh` for `:checkhealth vim.lsp`, `lr` / `ls` for `:lsp restart` / `:lsp stop`,
    `ll` for the log, `lc` / `lC` to run or toggle code lenses, `lp` to preview
    a definition. Show client roots and offer a choice when several attach.
  - **Done when:** WhichKey and the cheatsheet explain the actions, unsupported
    capabilities give useful feedback, and restarting one client leaves other
    clients usable. Document when a client is shared across buffers.

- [x] **L3 — Reduce diagnostic noise and support standalone linters.**
  - **Verified 2026-12-14:** On both nightlies, five mixed-severity findings
    in a two-client buffer produced three signs and underlines, one inline
    message on the current line and five location-list entries. Checked
    counted `[d` / `]d` navigation and error-only `[e` / `]e`.
  - Tiny Inline Diagnostic handles current-line messages. With no LSP,
    nvim-lint ran ShellCheck 0.11.0 on save. `SC2086` appeared inline, in
    the line float and in the location list. The offline suite passed.
  - Limit signs and underlines to warnings and errors. Keep information and
    hints accessible through floats, Snacks and Trouble. Add previous/next
    error motions and evaluate current-line virtual diagnostics alongside
    Tiny Inline Diagnostic without rendering the same message twice.
  - Move general diagnostic navigation, line floats and location-list mappings
    outside `LspAttach`. Keep code actions and rename tied to LSP support.
  - **Done when:** navigate mixed severities in a multi-client buffer and
    inspect a standalone linter finding in a buffer with no LSP.

## Language packs and project boundaries

- [x] **A1 — Separate language declarations from shared infrastructure.**
  - **Go pilot:** [go.lua](lua/config/languages/go.lua) supplies the filetypes,
    gopls settings, parsers, formatter order and adapter details. The shared
    plugins still handle setup. `nvim-lspconfig` owns Go root detection.
    Both providers now enable the same explicit server list. Mason still
    installs the Rust and TypeScript servers for their dedicated plugins.
  - **Verified 2026-12-14:** Disposable ZPack sessions with cached plugins
    attached one client per Go and TypeScript buffer under both providers,
    with either file opened first. Extra Mason package directories no longer
    enabled unrelated servers. A simulated Mason install-success event
    attached real gopls to an already open Go file. No downloads were tested.
    Checked the parser list, Go adapter registration and the offline suite.
  - Start with one language. Consider `lua/config/languages.lua` for shared
    declarations and `lua/plugins/languages/` for ZPack specs. Each language
    declares filetypes, root markers, server settings, parsers, tools, mappings,
    and optional test/debug integrations. Keep shared setup in the existing
    LSP, Conform, lint, DAP and Neotest modules.
  - Use ZPack `ft`, file patterns, `cmd` and scoped `keys` for optional features.
    Keep startup `init` hooks light. Distinguish installing plugins and tools
    from loading Lua modules and starting server processes. Tree-sitter already
    supports `auto_install` on filetype.
  - Keep one LSP owner per language. If a Haskell plugin owns attachment,
    keep HLS out of the shared automatic server list.
  - **Done when:** a fresh app and an existing app attach the intended clients
    on the first matching file, with no unrelated language mappings or duplicate
    servers. Verify both provider paths.

- [x] **A2 — Activate by buffer and workspace, clean up by resource.**
  - **Neotest (2026-12-15):** Three isolated runs with cached plugins covered
    suite-first and file-first discovery and buffers opened before setup.
    Each found five project roots across Go, Rust and Vitest, including a
    nested Go module, with one test each and no outer cwd suite. Returning
    to the first project, closing a buffer and rerunning retained the intended
    targets. These checks covered discovery and routing, not test execution.
    `bash tests/run.sh` and `git diff --check` passed.
  - **Buffer checks (2026-12-15):** In a disposable editor started at the
    parent repository, two Go files shared one gopls client. A nested module
    got a separate client and Bash used the repository root. After returning
    to the first file and deleting its sibling buffer, the original client
    and `gd` were still attached. ZPack's key installer scoped TypeScript,
    Rust and HTTP actions to their buffers across a round trip through Go.
  - `:AzithroHealth` lists discovered Neotest adapter roots, the DAP launch
    workspace and the focused session's configured cwd alongside LSP roots.
    Checked the report before and after loading the cached plugins.
  - **DAP:** The locked nvim-dap (`cfa2d58`) and installed copy (`844fb68`)
    picked up Go, then TypeScript, then an edited Go launch target on return.
    `:tcd` and `:lcd` controlled launch discovery and `${workspaceFolder}`.
    Switching buffers alone did not. No debugger was launched.
  - **Cleanup:** `SPC tW` stops all Neotest watches. The locked watch consumer
    removed both fixture autocmds in a disposable session. See
    [switching projects](docs/PROJECT-WORKFLOWS.md#switching-projects-in-one-editor)
    for individual watch, test, REPL and debugger controls.
  - Resolve language roots from the buffer, not just startup cwd. Support
    nested modules and mixed repositories. Surface the LSP root, Neotest
    adapter root and DAP working directory separately, preserving W1 and W4.
  - Retain loaded Lua modules for the process. Removing `package.loaded` entries
    does not remove mappings, autocmds, timers or jobs. Scope those resources
    explicitly. Consider an idle timeout only for servers with no remaining
    consumers. Provide explicit stop actions for debuggers, watches and REPLs.
  - **Done when:** switch between two roots and several languages in one editor,
    return to the first project, and verify mappings, test discovery and debug
    targets. Closing one buffer must not stop another buffer's shared client.

## Language workflows

- [ ] **H1 — Establish Haskell support.**
  - **Deferred (2026-12-15):** Resume live validation when Haskell work
    picks up again. Continue with RUST1 in the meantime.
  - **Decision (2026-12-15):** Nix supplies GHC, Cabal, HLS and Fourmolu
    in both providers. Native `hls` owns attachment, HLint and formatting.
    See [Haskell](README.md#haskell) for project roots and terminal commands.
  - **Verified:** Home Manager evaluated on `aarch64-darwin` and `x86_64-linux`.
    Nixpkgs `0239e853` selects HLS `2.15.0.0` with a binary named for GHC
    `9.12.4.20261102` on both. The offline suite passed. With server startup
    intercepted, native LSP dispatch reached `.hs`, `.lhs` and `.cabal` files.
    The real GHCi terminal loaded a standalone file, returned `41`, reloaded
    the saved change, returned `42` and quit.
  - **Pending:** HLS is absent from the running environment. After deployment,
    check `SPC Hv` and the acceptance criteria below in a real Cabal project.
  - The review found Nix GHC `9.12.4.20261102` and Cabal, but no HLS wrapper.
    The local Mason registry required GHCup and listed a `9.12.2` HLS binary
    for that GHC series. Check the actual project compiler. Evaluate provisioning
    matching HLS and GHC together through Nix as an explicit W2 exception.
  - Choose native `hls` or `haskell-tools.nvim` as the sole attachment owner.
    Use HLint through HLS, one formatter such as Fourmolu or Ormolu, GHCi,
    and Cabal build/test commands. Add Stack when required. Track debugger
    and test-adapter support separately from terminal commands.
  - **Done when:** verify completion, type hover, definition, diagnostics, code
    actions, formatting, REPL reload, build and test in a real Cabal project.
    A compiler mismatch should identify the selected GHC and HLS versions.

- [x] **RUST1 — Restore Rust and Cargo conveniences.**
  - Verified a crates.io dependency update, macro expansion, a rendered E0308,
    a selected workspace test and a CodeLLDB breakpoint in a member crate.
    See [Rust workflows](docs/PROJECT-WORKFLOWS.md#rust).
  - Evaluate `crates.nvim` for versions, upgrades and features. Load only on
    `BufReadPre Cargo.toml` or `BufNewFile Cargo.toml`. Coordinate with Taplo.
  - Restore Rust-specific `K` hover actions without a later generic attach
    overwriting them. Expose `:RustLsp expandMacro`, `explainError`,
    `renderDiagnostic`, `codeAction` and `testables` alongside W1 run/debug
    actions. Cover workspace targets and M4 feature overrides.
  - **Done when:** edit a dependency, inspect a macro and a compiler error,
    run a selected test, and hit a CodeLLDB breakpoint in a Cargo workspace.

- [x] **RUST2 — Rust editing ergonomics.**
  - Added expression hover, parent module and documentation navigation,
    Rust-aware joins and item moves. `SPC ca` handles grouped Rust actions.
  - Enabled term search, deprecated-item filtering, `Self` in assists,
    closure captures and unsafe adjustment hints.
    See [Rust workflows](docs/PROJECT-WORKFLOWS.md#rust).

- [x] **GO1 — Extend gopls and Go actions before adopting a bundle.**
  - **Implemented:** [Go workflows](docs/PROJECT-WORKFLOWS.md#go) use gopls,
    native snippets, Neotest and module-local terminal commands. No Go bundle
    needed. `.gotmpl` uses gopls. Defer `templ` tooling until a project uses it.
  - **Verified:** In a disposable Go module, `SPC uh` toggled field hints,
    `SPC Gf` filled a struct and definition navigation opened its declaration
    in another file. gopls offered to declare missing `io.Reader` methods.
    `go test` passed and `nvim-dap-go` selected `TestAdd`. Delve stopped
    inside `add`, where evaluating `a + b` returned `42`.
    On save, Conform ran `goimports` then `gofumpt` without LSP fallback.
    The corrected module printed `OK`. The active Mason install lacks
    `gofumpt`, so this check used a temporary Mason root with v0.12.0.
    Assignment hints repeated the type on simple literals,
    so variable types and parameter names stay off. Offline checks cover
    snippet placement, nested module selection and lint configuration.
  - Try `gopls.hints` with `assignVariableTypes`, `compositeLiteralFields`,
    `constantValues`, `functionTypeParameters`, `parameterNames`,
    `rangeVariableTypes` and `ignoredError`. These keys exist in the reviewed
    gopls. Choose readable defaults against real code and verify `SPC uh`.
  - Expose implement-interface, fill-struct, struct tags, error handling,
    `go mod tidy`, `go generate`, nearest-test debugging and coverage. Prefer
    existing code actions, lenses and terminal commands. Evaluate `go.nvim`
    only for remaining generation or refactoring needs.
  - Restore `gotmpl` and `templ` support where used. Offer `golangci-lint`
    for projects that configure it, avoiding duplicate gopls diagnostics.
  - **Done when:** verify imports and gofumpt on save, a refactoring, module
    navigation, test execution and Delve debugging in a real module or `go.work`.

- [x] **TS1 — Make TypeScript actions and tools project-aware.**
  - `SPC cE` follows ESLint attachment, separate from TypeScript's `SPC cF`.
    Enabled literal argument names, parameter and return types, and enum
    values. Kept Mason's tsserver and scoped Tailwind to projects with a
    config or dependency. No framework extras were needed for the fixture.
  - **Verified:** opened text first without loading TypeScript or exposing
    its import key. In a nested package, tested hints and toggles, missing
    imports, rename with reference updates, ESLint fixes, Conform Prettier,
    Neotest Vitest and a source-mapped Node breakpoint in a TypeScript callback.

- [x] **DEV1 — Restore support for maintaining Azithro and its Nix host.**
  - Restore Nix analysis with `nil_ls` or evaluate `nixd` for flake and module
    options. Check Nix parser availability and route `nixfmt` through Conform.
  - Evaluate `lazydev.nvim` on Lua filetypes for dependency types, completion
    and definition navigation. Respect project `.luarc.json` settings and check
    that plugin lookup works with ZPack's native package paths.
  - **Done when:** navigate plugin APIs in Azithro and edit a flake and Home
    Manager module with working diagnostics, completion and formatting.

## Project workflows and performance

- [x] **W5 — Restore project context when returning to work.**
  - [Project sessions](docs/PROJECT-WORKFLOWS.md#project-sessions) use native
    `:mksession` and the Snacks picker. [Regression tests](tests/sessions.lua)
    cover layout, project switching, launch directories and live terminal jobs.
  - Evaluate native sessions with the Snacks project picker. Decide which
    buffers, tabs, splits, working directories and R3 preferences to restore.
    Respect W2: changing directories does not change the inherited environment.
  - **Done when:** reopening a project restores the intended files and layout
    without reviving stale tasks or selecting another project's launch targets.

- [x] **W6 — Validate complete workflows on the deployed provider.**
  - [Deployed Mason results, 2026-12-17](docs/WORKFLOW-VALIDATION.md):
    Go, Rust and TypeScript passed attachment, navigation, diagnostics, save
    formatting, CLI checks and Neotest file/nearest runs on `1da53cc`.
    Go and Rust hit breakpoints. ESLint diagnostics and fixes passed.
    On `434640d`, HLS attached, diagnosed errors, formatted on save and
    navigated between modules in one Cabal component. Cross-component lookup
    passed with opt-in whole-project loading. Cabal build, test and REPL mappings passed.
    The deployed Go formatter chain passed after Mason installed
    `gofumpt`. Direct and compiled TypeScript hit source breakpoints with
    the installed adapter. The short compiled fixture needed `stopOnEntry`.
  - Extend M3 with a per-language record of what ran: first-file attachment,
    navigation, diagnostics, format-on-save, build, test, and a real breakpoint
    where supported. Record the app, tool versions, project root and any gaps.
  - **Review evidence:** isolated sessions with cached plugins and Mason tools
    initialized rust-analyzer, gopls and typescript-tools. Parser installation
    was disabled. These checks did not launch debuggees or validate fresh installs.
  - **Done when:** each supported workflow has a reproducible example and a
    recorded result. Keep unsupported runners and manual checks explicit.

- [x] **F1 — Measure empty startup and first use separately.**
  - [Same-lock results and profiling commands](docs/PERFORMANCE.md) include
    five warm starts per case and three first-use runs per Rust action.
  - In the development environment run
    `AZITHRO_PROFILING=1 nvim --startuptime "$TMPDIR/azithro-startup.log"`
    with a writable `TMPDIR`. Use separate logs for an empty editor and
    representative source files. Inspect `SPC sp` and ZPack loader profiles.
  - Record repeated warm starts, first LSP attachment, first test and first
    debug action separately from first-run installation. The review observed
    no clients at empty startup and deferred Neotest. It did not measure latency.
  - **Done when:** record reproducible before/after results on the same machine,
    app, lock and project, including any delay shifted to the first action.

- [x] **F2 — Defer work that the current project does not need.**
  - [Measurements and first-use checks](docs/PERFORMANCE.md): Rust DAP
    deferral cut loader time at attachment from 14.2 to 2.0 ms. Cargo and
    project launches hit breakpoints. The manual fallback remained available.
  - Loading Neotest adapters by project reduced median Rust test setup from
    17.1 to 11.2 ms. Mixed-language discovery, suite selection, rerun-last
    and test-first DAP loading passed.
  - Keep the existing theme, installer, parser and Go DAP loading rules.
    Measurements did not justify extra triggers.
  - **Done when:** F1 shows a measurable benefit and W6 confirms first-use
    behavior. Keep the simpler setup when extra triggers offer no clear gain.

## P3 — Add only when real projects need them

- [x] **E1 — Additional test adapters and coverage.** The workspace includes
  Vitest, a nested `node --test` package and Jest projects with `coverage`
  and `test:coverage` scripts. A disposable npm package passed one Node test
  via `npm run test`. W6 covers Vitest. Use project scripts for the rest
  (README). Defer new adapters and overlays until a script proves insufficient.
  Inventory actual projects
  before adding Jest, Node test runner, or coverage integration. **Done when:**
  a demonstrated project need is covered with a tested, documented workflow;
  explicitly defer unsupported runners rather than implying universal support.

- [x] **E2 — Backend task and database entry points.**
  [Project tasks](README.md#project-tasks) covers nested npm scripts,
  Just recipes and Lazysql. Real npm and Just jobs wrote markers in a
  disposable directory with spaces through Neovim. `bash tests/run.sh`
  passed, including package selection and cancellation. `lazysql --help`
  confirmed picker mode. No database connection was tested.
  Keep output in terminal buffers. Defer persisted logs until needed across
  sessions, SQL completion until a schema source is selected, and remote
  debugging until a project supplies adapter and path mappings.
  Start with existing
  terminal tools such as Just and Lazysql for service tasks, migrations, and
  database access. Include package-script discovery and execution in the
  selected package directory. Evaluate persistent task output, SQL intelligence, and
  container/remote debugging separately. **Done when:** selected real workflows
  are accessible without unnecessary competing integrations.

- [x] **E3 — Review UI overlap and compatibility cost.**
  [Workflow distinctions](README.md#notes) justify retaining both file
  views and all three symbol entry points. Headless checks with installed
  plugins opened editable Oil, Snacks Explorer and a Markdown Aerial outline
  and confirmed Trouble registered `symbols`. These checks establish available
  workflows, not personal usage frequency. No new failure warranted changing
  private APIs, native components, the loader or parser manager.
  Assess actual usage of
  Oil versus Snacks Explorer and Aerial versus Trouble/picker symbol views.
  Revisit private UI APIs, native components, and loader/parser-manager choices
  only where maintenance or reliability evidence warrants it. **Done when:**
  retained overlaps have clear purposes and any simplification preserves the
  workflows in use. No blanket plugin replacement is implied.

- [x] **E4 — Revisit optional Spartanvim integrations.**
  Workspace inventory found Zig builds and a Scala kata. Zig was on PATH,
  but `zls`, Metals and `sbt` were absent. Defer `zls` until a matching Zig
  toolchain is selected and Metals until the Scala build can be validated.
  [Existing entry points](README.md#notes) cover long messages, search and
  selections. Defer automatic Noice splits and dedicated OpenCode ask,
  explain, review and diagnostics prompts. No workflow required automatic
  context sharing. Checked the opt-in `99` mappings and provider configuration.
  Assess Zig's `zls`,
  Scala Metals, Noice's long-message splits and dedicated OpenCode prompts
  for ask, explain, review, diagnostics and selections. Compare with current
  Snacks UI and opt-in `99`. **Done when:** each requested workflow has a
  documented entry point or an explicit decision to defer it. Keep AI opt-in.

## Working rules

- Work one item at a time; record validation evidence when marking it done.
- Prefer focused changes and tests over another broad configuration rewrite.
- New plugins and changes to tool ownership require an explicit decision.
- Builds, activation, publication, and changes to the system configuration are
  separate actions, not implicitly authorized by this backlog.
