# Global tools and optional project environments

## Default: one global Home Manager configuration

Home Manager manages the global Neovim configuration and supplies runtime/build
prerequisites. Mason owns editor tools by default. Launch the installed wrapper
normally from your terminal:

```sh
nvim
```

No project flake, `nix develop`, or direnv is required. Neovim inherits the
terminal's exported environment variables; the wrapper adds its configured
settings and tools. Home Manager shell/session variables must already be loaded
in the launching session. Merely changing a Home Manager setting cannot update
an existing editor's environment: activate it, refresh your shell/login session
as needed, and start a fresh Neovim process.

You can use a single editor process across projects sharing this global
environment. Change directories/tabs as usual, and use project-local
`.vscode/launch.json` for working directories, arguments, and debuggee environment
overrides. No environment-switch plugin or automatic project-shell evaluation
is enabled. Directory changes do not replace the editor's inherited environment.

With rustup, ensure a Rust toolchain and required components such as rustfmt
and Clippy are installed; the wrapper's rustup package alone does not install
them. A project's `rust-toolchain.toml` can still select a toolchain.

## Optional: a project-specific Nix dev shell

Only use a dev shell when a project needs different runtimes, build dependencies,
or environment variables. Start from the project root with the installed
Azithro wrapper, rather than a different Neovim added to the dev shell:

```sh
cd /path/to/project
nix develop
nvim
```

Or, from the project directory, use `nix develop --command nvim`. For a named
shell use `nix develop .#backend`. Nix does not change your working directory;
start from the intended workspace root. Commit the project's `flake.lock` for
repeatable inputs. Review unfamiliar flakes/hooks before entering them: they
execute project code.

Neovim inherits its environment at startup. Its servers, terminals, tests, and
debug sessions inherit from it. `:cd`, `:lcd`, `:tcd`, opening another tab, or
selecting a project in a picker **does not enter another dev shell**.

- Use tabs/directories freely within projects sharing the same environment.
- For a different dev shell, stop active debug/test sessions and open a separate
  editor process through that project's `nix develop`.
- After changing shell inputs/hooks or toolchains, exit the old dev shell,
  enter the updated shell, and start a fresh editor. Restarting just a language
  server cannot refresh the environment inherited by Neovim itself.

Separate processes are necessary only for projects that need distinct inherited
environments, not for every project in the global-first workflow. This avoids
partially refreshed terminals, language servers, and adapters.

## Optional .envrc convenience

An application's `.envrc` can contain `use flake` when direnv's Nix integration
(typically nix-direnv) is available. This loads the same Nix-defined dev shell;
it is optional, not a second source of environment definitions. Start the editor
after the shell environment is loaded; it cannot refresh existing processes.

The `.envrc` in the **Azithro repository** is different: it selects an unwrapped
Neovim and a separate development app name for working on the editor config.
Do not copy that file into application projects.

## Application tools versus editor tools

Normally, supply application runtimes, compilers, build dependencies, and
exported variables globally through Home Manager and your shell. If opting into
a project dev shell instead, put its overrides in `devShells`. An optional
multi-platform example:

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  outputs = { nixpkgs, ... }: {
    devShells = nixpkgs.lib.genAttrs [
      "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux"
    ] (system: let pkgs = import nixpkgs { inherit system; }; in {
      default = pkgs.mkShell {
        packages = [ pkgs.go pkgs.nodejs pkgs.rustup pkgs.pkg-config pkgs.stdenv.cc ];
        shellHook = ''
          export APP_ENV=development
        '';
      };
    });
  };
}
```

Trim packages to actual project needs and pin the lock. With rustup, provide a
project `rust-toolchain.toml` and install required components such as rustfmt
and Clippy; installing rustup alone does not install a Rust toolchain. A complete
Nix-provided Rust toolchain is another valid project choice.

## Provider precedence

Home Manager defaults to `programs.azithro.toolProvider = "mason"`. The wrapper
sets `AZITHRO_TOOL_PROVIDER`; a shell variable does not override that choice.
Standalone/unwrapped users can select the provider through the variable. Choose
before startup, not by changing the environment of a running editor.

| Component | Mason provider (default) | Nix provider |
| --- | --- | --- |
| Node, Go, Cargo, rustc, rustfmt, Clippy | Inherited global environment and wrapper tools; optional dev-shell overrides | Same |
| Standard LSP executables | Mason bin directory explicitly prepended to PATH | External PATH tools |
| [Haskell](../README.md#haskell) | Nix GHC, Cabal, HLS and Fourmolu. HLS excludes Mason's bin directory. | Same Nix toolchain |
| rust-analyzer | Rustaceanvim discovery on Mason-first PATH | External PATH tool |
| TypeScript Tools' tsserver | TypeScript bundled with Mason's typescript-language-server | External/project discovery |
| Conform formatters except rustfmt | Explicit Mason executable paths | External PATH executables |
| nvim-lint linters | Explicit Mason executable paths | External PATH executables |
| Debug adapters | Delve on PATH, Mason DAP setup for CodeLLDB, Node with Mason's JS server script | External adapters/overrides |

The locked CSS, ESLint, HTML, JSON and YAML server launchers check the client
root's `node_modules/.bin` before PATH. `:AzithroHealth` distinguishes these
active client paths from the general PATH inventory. It also shows missing
Mason adapter packages separately from commands available on PATH.

The project can supply its TypeScript compiler/build dependencies while the
editor's tsserver remains Mason-owned. TypeScript Tools may emit an advisory that
explicit Mason paths are unnecessary; this override is intentional because its
built-in Mason integration is a fallback, not Mason-first discovery.
ESLint rules, formatter settings, plugins,
and project dependencies remain project-specific. Prettierd's **executable** is
provider-owned, but prettierd itself can load the project's local Prettier
library. Provider selection does not sandbox tools or disable their normal
project-configuration discovery.

Run `:MasonToolsInstall` for configured formatters, linters, and adapters. LSP
installation is ensured automatically. Explicit Mason formatter paths do not
silently fall back to project binaries; a missing Mason tsserver gives an
actionable error. Restart after first-time server installation. Standard LSP
lookup still uses PATH, so a missing Mason command can resolve externally until
installation completes.

Other users can set `programs.azithro.toolProvider = "nix"` and supply editor
tools through a project dev shell or `programs.neovim.extraPackages`. This
module does **not** install a Nix editor-tool bundle. Nix mode does not initialize
Mason and preserves inherited `AZITHRO_JS_DEBUG_COMMAND`,
`AZITHRO_JS_DEBUG_SERVER`, `AZITHRO_CODELLDB_COMMAND`, and `AZITHRO_LIBLLDB_PATH`.
JavaScript DAP requires its explicit command/server setting (see the main
README's runtime settings). The Mason wrapper clears these external overrides.

## Verify a representative project

Deploy the updated config/module, open a fresh terminal, and check
runtime versions with `go version`, `node --version`, and/or `cargo --version`.
Launch Neovim and inspect:

```vim
:AzithroHealth
:pwd
:lua print(vim.env.APP_ENV)
:lua print(require('config.runtime').tool_provider)
:lua print(vim.fn.exepath('go'), vim.fn.exepath('node'))
:lua print(vim.fn.exepath('gopls'))
:lua for _, c in ipairs(vim.lsp.get_clients({bufnr=0})) do print(c.name, vim.inspect(c.config.cmd)) end
:ConformInfo
```

In Mason mode, gopls should resolve under Mason while application runtimes come
from the global environment/wrapper, or the optional dev shell. Confirm formatter
paths and exercise formatting, testing, and debugging. For Rust/TypeScript,
inspect the server commands/settings above.
`:lua print(require('config.tools').command('prettier'))` shows the selected
formatter executable, whether installed or not.

Confirm a known, non-secret exported variable is inherited, and that changing
directories/tabs does not alter it. If using optional dev shells, open two
editors from shells with different `APP_ENV` values and verify they retain
distinct values. Do not print secrets when collecting diagnostics.

The offline environment test uses fixture executables to check provider routing
and runtime separation, not real dev-shell builds or debugger sessions.
Implementation checks also passed with the locked real Mason setup (PATH
precedence in disposable state) and a real disposable `nix develop` shell
(inherited variable/Go toolchain and unchanged environment after `:tcd`).
Those checks do not replace validating the deployed wrapper on your project.
