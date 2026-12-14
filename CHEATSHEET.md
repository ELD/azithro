# Azithro keymap cheatsheet

**Leader = Space.** Below, `SPC` means press Space, then the listed keys.
Keys are case-sensitive: `sD` and `sd` are different mappings.

Unless marked otherwise, mappings use **normal mode**. `V` = visual,
`X` = visual mode (`x` mappings), `O` = operator-pending, `T` = terminal.
Local leader is `\`; no local-leader mappings are configured.

This covers explicit config mappings, the configured Blink completion preset,
and dashboard shortcuts—not all Neovim or plugin defaults.

## Everyday essentials

`:AzithroHealth` shows this app's config, lock, provider, LSP roots and tool
paths. Press `q` to close. Run `:MasonToolsInstall` separately in each Mason
app for configured formatters, linters and adapters.

| Keys | Action |
|---|---|
| `SPC SPC` | Smart file picker |
| `SPC ff` | Find files |
| `SPC ,` / `SPC fb` | Buffers |
| `SPC /` / `SPC sg` | Grep |
| `SPC sw` | Grep word / visual selection (N/X) |
| `SPC e` | File explorer |
| `-` | Open parent directory (Oil) |
| `SPC bd` | Delete buffer |
| `SPC cR` | Rename file |
| `Ctrl-c` | Clear search highlight |
| `Ctrl-/` | Toggle terminal (`Ctrl-_` is an alias) |
| `SPC sk` | Search keymaps |
| `SPC sh` | Help pages |

## Editing

| Keys | Action |
|---|---|
| `J` / `K` (X) | Move selected lines down / up, reindent and reselect. A count sets the distance. |
| `<` / `>` (X) | Unindent / indent and keep the selection |
| `Ctrl-d` / `Ctrl-u` | Scroll down / up and center the cursor |
| `n` / `N` | Repeat the search forward / backward relative to its direction, center and reveal the match |
| `p` / `SPC p` (X) | Paste over the selection without overwriting the clipboard. Use `"ap` for register `a`. |
| `x` / `X` | Delete at / before the cursor without replacing the clipboard. `"ax` deletes into register `a`. |
| `SPC D` (N/X) | Delete into the black hole. Follow with a motion in normal mode, e.g. `SPC Diw` or `SPC Dd`. |
| `SPC sr` | Start a case-sensitive, whole-word substitution across the buffer. Type the replacement and press Enter, or Esc to cancel. |
| `SPC cp` | Copy the file path to the clipboard, abbreviating home as `~`. Use `"a SPC cp` for register `a`. |
| `Ctrl-Space` (N/X) | Select a syntax node, then expand to its parent. Requires a parser. |
| `sa` (N/X) | Add a surrounding pair. `saiw)` wraps a word in parentheses. Use `sa)` on a selection. |
| `sr` / `sd` | Replace / delete a pair. `sr)]` changes `(word)` to `[word]`, then `sd]` removes the brackets. |
| `SPC ut` | Toggle the undo tree. Move between rows to visit changes on different branches. |

Surround keys have no leader. `s` alone still substitutes text after the mapping
timeout. `SPC sr` starts a substitution and `SPC su` searches undo history.

## Project files

Harpoon saves the list for the working directory's Git root, or the working
directory itself outside Git. Each Neovim app has its own lists.

| Keys | Action |
|---|---|
| `SPC ha` | Add the current file |
| `SPC hl` | Edit the ordered list. Move or delete lines, then press Enter to jump or `q` to save and close. |
| `SPC 1` through `SPC 4` | Jump to a slot |
| `SPC hp` / `SPC hn` | Previous / next saved file, wrapping at either end |

## Windows, tabs and buffers

| Keys | Action |
|---|---|
| `SPC wv` / `SPC wh` | Split right / below |
| `SPC we` / `SPC wx` | Equalize window sizes / close window |
| `SPC To` / `SPC Tf` | Open a blank tab / show the current buffer in a new tab |
| `SPC Tn` / `SPC Tp` | Next / previous tab (`gt` / `gT`). `3 SPC Tn` goes to tab 3. |
| `SPC Tx` | Close tab |
| `SPC bn` / `SPC bp` | Next / previous listed buffer, with optional count |
| `SPC bd` / `SPC fb` | Delete buffer / open buffer picker |

## Find and search

All keys below follow `SPC`.

| Keys | Action | Keys | Action |
|---|---|---|---|
| `fc` | Config files | `fg` | Git files |
| `fp` | Projects | `fr` | Recent files |
| `sB` | Grep open buffers | `sb` | Buffer lines |
| `:` / `sc` | Command history | `sC` | Commands |
| `s"` | Registers | `s/` | Search history |
| `sa` | Autocmds | `sH` | Highlights |
| `si` | Icons | `sj` | Jumps |
| `sl` | Location list | `sm` | Marks |
| `sM` | Man pages | `sp` | Plugins |
| `sq` | Quickfix list | `sR` | Resume picker |
| `su` | Undo history | `uC` | Colorschemes |
| `ss` | LSP symbols | `sS` | LSP workspace symbols |
| `sd` | Diagnostics | `sD` | Buffer diagnostics |

## Code and LSP

LSP-attached mappings are buffer-local and require an attached server.

| Keys | Action |
|---|---|
| `gd` / `gD` | Definitions / declarations (Snacks picker) |
| `gr` / `gI` / `gy` | References / implementations / type definitions |
| `gai` / `gao` | Incoming / outgoing calls |
| `K` | Hover (LSP-attached) |
| `SPC rn` | Rename symbol (LSP-attached) |
| `SPC ca` | Code action (LSP-attached, N/X) |
| `SPC cf` | Format buffer/selection explicitly, even with format-on-save disabled (N/X; no LSP required) |
| `[d` / `]d` | Previous / next diagnostic, with float (LSP-attached) |
| `SPC cd` | Line diagnostic (LSP-attached) |
| `SPC cq` | Diagnostics to location list (LSP-attached) |
| `[[` / `]]` | Previous / next reference (N/T) |

### TypeScript

| Keys | Action |
|---|---|
| `SPC co` | Organize imports |
| `SPC cM` | Add missing imports |
| `SPC cu` | Remove unused |
| `SPC cF` | Fix all |
| `SPC cT` | Rename file |

## Git

| Keys | Action |
|---|---|
| `SPC gg` | Lazygit |
| `SPC gb` | Branches |
| `SPC gl` / `SPC gL` | Log / log for current line |
| `SPC gf` | Log for current file |
| `SPC gs` / `SPC gS` | Status / stash |
| `SPC gd` | Diff hunks picker |
| `SPC gB` | Browse Git location (N/V) |
| `SPC gi` / `SPC gI` | Open / all GitHub issues |
| `SPC gp` / `SPC gP` | Open / all GitHub pull requests |

### Hunks

Buffer-local to Gitsigns-attached buffers. In diff mode, `[h` / `]h` fall back
to `[c` / `]c`.

| Keys | Action |
|---|---|
| `[h` / `]h` | Previous / next hunk |
| `SPC ghs` / `SPC ghr` | Stage / reset hunk or selected range (N/V) |
| `SPC ghS` / `SPC ghR` | Stage / reset buffer |
| `SPC ghp` | Preview hunk |
| `SPC ghb` / `SPC ghB` | Blame line / toggle current-line blame |
| `SPC ghd` / `SPC ghD` | Diff against index / previous revision |
| `SPC ghq` | Hunks to quickfix |
| `ih` | Hunk text object / selection (O/X) |

## Debugging and testing

All keys below follow `SPC`.

| Debug | Action | Test | Action |
|---|---|---|---|
| `db` | Toggle breakpoint | `tt` | Run nearest test |
| `dB` | Conditional breakpoint | `tf` | Run current file |
| `dc` | Continue | `td` | Debug nearest test |
| `di` | Step into | `ts` | Toggle summary |
| `do` | Step over | `to` | Open output |
| `dO` | Step out | `tO` | Toggle output panel |
| `dr` | Toggle REPL | `tw` | Toggle watch for current file |
| `dl` | Run last | `tS` | Stop test |
| `dt` | Terminate | `ta` | Run suite (select adapter/project if needed) |
| `du` | Toggle DAP UI | `tl` | Rerun last test/file/suite, preserving strategy |
| `dp` | Select a new launch configuration | | |
| `dR` | Cargo runnables (Rust only) | | |
| `dD` | Cargo debuggables (Rust only) | | |

Project settings live in `.vscode/launch.json` relative to the current working
directory. See [project run/debug workflows](docs/PROJECT-WORKFLOWS.md) for
language examples, build steps, and trust boundaries.

`SPC ta` runs one discovered adapter/project root, not every language/project
under the current directory. With multiple roots/frameworks it prompts; with
none, open a test file and wait for discovery. `SPC tl` repeats the last Neotest
run even after switching buffers/projects (including DAP strategy); before any
run, Neotest reports that no tests have run yet.

## HTTP and WebSocket

HTTP mappings are available in `http` and `rest` buffers. Kulala needs a
license token for its [first backend download](README.md#api-and-websocket-testing).
WebSocket mappings are not filetype-restricted.

| Keys | Action |
|---|---|
| `SPC ar` / `SPC aa` | Run request / all requests |
| `SPC ap` / `SPC an` | Previous / next request |
| `SPC as` | Show stats |
| `SPC at` | Toggle view |
| `SPC ac` | Copy request |
| `SPC aw` / `SPC aW` | Prompt for URL and open websocat / wscat |

## Markdown

Normal-mode, buffer-local mappings for `markdown`, `quarto`, and `rmd`.

| Keys | Action |
|---|---|
| `SPC mp` / `SPC mP` | Toggle current / all previews |
| `SPC ms` | Toggle split preview |
| `SPC mh` | Toggle hybrid mode |
| `SPC me` / `SPC mc` | Edit / create fenced code block |
| `SPC mx` / `SPC mX` | Toggle checkbox / choose state |
| `SPC m[` / `SPC m]` | Decrease / increase heading level |

In the fenced-code-block editor: `Enter` applies changes; `q` closes the float.

## Outline, diagnostics, and TODOs

| Keys | Action |
|---|---|
| `SPC oo` / `SPC of` | Toggle outline / outline float |
| `SPC on` / `SPC op` | Next / previous symbol |
| `SPC xx` / `SPC xX` | Toggle diagnostics / buffer diagnostics |
| `SPC xs` | Toggle symbols |
| `SPC xl` | Toggle LSP definitions/references |
| `SPC xL` / `SPC xQ` | Toggle location / quickfix list |
| `[t` / `]t` | Previous / next TODO comment |
| `SPC st` | TODO Trouble list |
| `SPC sT` | TODO/FIX/FIXME Trouble list |

## UI and scratch buffers

| Keys | Action |
|---|---|
| `SPC .` / `SPC S` | Toggle / select scratch buffer |
| `SPC n` / `SPC un` | Notification history / dismiss notifications |
| `SPC z` / `SPC Z` | Toggle Zen / zoom |
| `SPC N` | Neovim news |

All toggle keys below follow `SPC`.

| Keys | Toggle | Keys | Toggle |
|---|---|---|---|
| `us` | Spelling (window) | `uw` | Wrap (window) |
| `uW` | Wrap new files (session default) | `uH` | Hints in new buffers (session default) |
| `uL` | Relative numbers (session) | `ul` | Line numbers (window) |
| `ud` | Diagnostics (session) | `ux` | Diagnostics (buffer preference) |
| `uT` | Treesitter | `ub` | Background (saved per app) |
| `uh` | Inlay hints (buffer) | `ug` | Indent guides (session) |
| `uD` | Dim | `uc` | Conceal level |
| `uf` | Buffer format-on-save | `uF` | Session format-on-save |

`uW` and `uH` affect future files and buffers. `ud` off suppresses diagnostics
even when `ux` is on. Restoring `ud` keeps buffer exclusions. Only `ub` saves
across restarts. See [preference scope](README.md#preference-scope).

Format-on-save defaults on. Either toggle being disabled prevents automatic
formatting; restoring the session toggle keeps buffer exclusions. `SPC cf`
remains available. Buffer settings last until wipe; session settings last until
restart.

## Completion (Blink default preset)

| Keys | Action |
|---|---|
| `Ctrl-Space` (insert) | Open menu, or documentation if menu is open |
| `Ctrl-n` / `Down` | Next item |
| `Ctrl-p` / `Up` | Previous item |
| `Ctrl-e` | Hide menu |
| `Ctrl-y` | Accept completion |
| `Ctrl-k` | Toggle signature help |

## AI (when enabled)

| Keys | Action |
|---|---|
| `SPC 9v` | Visual request (V) |
| `SPC 9x` | Cancel requests |
| `SPC 9s` | Search |

## Dashboard only

These are dashboard shortcuts, not global mappings.

| Key | Action | Key | Action |
|---|---|---|---|
| `f` | Find file | `g` | Grep text |
| `r` | Recent files | `p` | Projects |
| `c` | Config files | `s` | Git status |
| `t` | Terminal | `m` | Mason |
| `l` | Plugins | `q` | Quit |

## Leader groups

Which-key labels these prefixes (they are not independent actions):

`a` API · `b` buffer · `c` code · `d` debug · `f` find · `g` Git ·
`gh` hunks · `h` Harpoon · `m` Markdown · `o` outline · `s` search · `t` test ·
`T` tab · `u` UI · `w` window · `x` diagnostics.

Mappings live in `init.lua`, `lua/config/keymaps.lua`,
`lua/config/autocmds.lua`, and `lua/plugins/`.
