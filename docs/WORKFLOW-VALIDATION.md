# Deployed workflow validation

This records disposable workflow checks against the deployed Home Manager
configuration, not the working-tree configuration. Checks ran on December 16 and 17, 2026
on arm64 Darwin with the `nvim` app and Mason provider.

## Reproduction and isolation

Run `bash tests/deployed-provider.sh [Neovim arguments...]` from a project
directory. For example:

```sh
cd /path/to/project
bash /path/to/azithro/tests/deployed-provider.sh src/main.go
```

The script reads the deployed wrapper, config, plugin lock and app data. It
symlinks the read-only config, copies the app's XDG data and exact mutable lock
under a fresh temporary directory, redirects the wrapper's lock path there, and
starts the deployed Neovim binary. On macOS it uses `ditto --clone`; elsewhere it
uses `cp -R`. The temporary copy is removed when Neovim exits. `HOME` remains the
user's home so inherited compilers and toolchains work; config, data, state,
cache, runtime and temporary paths are redirected.

No deployed config, lock, Mason package, plugin checkout or parser was changed.
The tests did not run `:MasonToolsInstall`, `:Mason`, `:TSInstall` or a restore.
All required LSP packages and Go, Rust and TypeScript parsers were already in
the copied data. Go and Cargo build caches were kept under the disposable
directory.

The wrapper's config resolved to
`/nix/store/dfz49maam5bjws51f5br91dma77c3ckr-source`. The system flake pins
Azithro at `1da53cc550fcb0cde9243708d396619461668512`. The deployed mutable lock
at `$HOME/.local/state/nvim/nvim-pack-lock.json` was copied exactly; its
SHA-256 was `04e6293eb7f0500ca5b64c6c20972cb43e3392dc006154060bb893675ff64766`.
The checked-out `HEAD` was `4470dcc`, so this run did not validate the dirty
working tree or its newer mappings.

## Results on 2026-12-16

| Language | First-file client and root | Navigation, diagnostics and save formatting | Build, test and run | Debug |
| --- | --- | --- | --- | --- |
| Go | `gopls` attached to a disposable module root. | Definition from `main.go` opened `answer.go`. An intentional undefined name produced `undefined: missingW6Name`. Saving changed the unformatted source through Conform and Mason `goimports`. | `go test ./...` passed. `go run .` printed `42`. | Delve `1.27.2` launched the real program, stopped at a source breakpoint, and evaluated `value` as `42`. |
| Rust | Mason `rust-analyzer` attached to a dependency-free Cargo package root. | Definition from `main.rs` opened `src/lib.rs`. An intentional unresolved name produced `no such value in this scope`. Saving formatted the source with `rustfmt`. | `cargo test --offline` passed one unit test. `cargo run --offline` printed `42`. | Mason CodeLLDB `1.12.3` launched the built binary and hit a source breakpoint. Variable evaluation was not confirmed: CodeLLDB returned “can't evaluate expressions when the process is running.” |
| TypeScript | `typescript-tools` attached at the `package.json` root. | Definition from `main.ts` opened `math.ts`. An intentional type mismatch produced `Type 'string' is not assignable to type 'number'.` Saving changed the source through Conform and Mason Prettier. | Mason TypeScript `tsc` built the project. `node --test test/*.test.mjs` passed one test. Running `dist/main.js` printed `42`. | Not run. The deployed Mason app has no `js-debug-adapter` package. |
| Haskell | Not tested in the editor. GHC and Cabal are on the deployed PATH. | No HLS client or Fourmolu executable was available. | Not run. | Not run. |

The deployed tool versions observed were Neovim
`0.14.0-nightly+8a7d6a8`, Go `1.27.4`, gopls `0.24.0`, and Go tools built
from `golang.org/x/tools v0.53.0`; Rust and Cargo `1.100.0`, rust-analyzer
`0.3.3121-standalone`, and rustfmt `1.11.0-stable`; Node `26.15.0`,
typescript-language-server `6.1.0`, its TypeScript `6.0.3`, and Prettier
`3.10.1`; GHC `9.12.4.20261102` and Cabal `3.18.1.0`. The deployed wrapper
selects Mason, while Go, Rust and Node runtimes resolve from the inherited
Home Manager PATH.

## Follow-up on 2026-12-17

The config store path and lock checksum still matched the original run.
The following checks used the same wrapper and disposable project roots.

### Go save formatting

The first run lacked `gofumpt`. To reproduce the temporary-tool check, run
these commands in an empty directory with `AZITHRO` set to the repository:

```sh
go mod init example.org/w6
GOBIN="$PWD/bin" GOCACHE="$PWD/cache" GOMODCACHE="$PWD/mod" go install mvdan.cc/gofumpt@v0.12.0
printf 'package main\nfunc main(){fmt.Println(0755)}\n' > main.go
PATH="$PWD/bin:$PATH" GOCACHE="$PWD/cache" bash "$AZITHRO/tests/deployed-provider.sh" --headless main.go \
  '+lua for _,f in ipairs(require("conform").list_formatters(0)) do print(f.name,f.available) end' \
  +w '+%p' +qa!
```

Conform listed `goimports` then `gofumpt`, both available. Saving added
`import "fmt"` and rewrote `0755` to `0o755`. This passed with the temporary
PATH addition. After `:MasonToolsInstall`, repeating the check without
`go install` or a PATH override produced the same result. Both executables
resolved under the copied `mason/bin`, including `gofumpt` v0.12.0.

### TypeScript ESLint

In a separate empty directory, install project dependencies and open the
first file:

```sh
npm install --prefix . --ignore-scripts eslint@9.39.5 @typescript-eslint/parser@8.76.0
cat > eslint.config.cjs <<'EOF'
module.exports = [{
  files: ["**/*.ts"],
  languageOptions: { parser: require("@typescript-eslint/parser") },
  rules: { "no-var": "error" },
}];
EOF
printf 'var answer: number = 42;\nconsole.log(answer);\n' > main.ts
bash "$AZITHRO/tests/deployed-provider.sh" main.ts
```

Both `typescript-tools` and `eslint` attached at the package root. Mason's
`vscode-langservers-extracted` 4.10.0 reported `no-var` on line 1.
`:LspEslintFixAll` changed `var` to `let` and the diagnostic cleared.

### Neotest

From each project root, open the listed file with
`bash "$AZITHRO/tests/deployed-provider.sh" <file>`. Put the cursor inside
the test, run `SPC tf` (file), wait for results, then run `SPC tt` (nearest).
The headless checks invoked both mapping callbacks and checked the results.
Each of the six runs reported one pass and zero failures.

| Project root and file | Test fixture | Adapter |
| --- | --- | --- |
| Go module, `answer_test.go` | `package answer`, import `testing`, define `func TestAnswer(t *testing.T) { if 40+2 != 42 { t.Fatal("answer") } }` | `neotest-golang` `328186b6` |
| Cargo library, `src/lib.rs` | `#[test] fn answer() { assert_eq!(40 + 2, 42); }` | `neotest-rust` `2c9941d4` |
| npm package, `test/math.test.ts` | Install `vitest@3.2.4` locally. Use `import { test, expect } from "vitest"; test("answer", () => expect(40 + 2).toBe(42));` | `neotest-vitest` `b0c26574` |

Neotest `27bf9214` selected the corresponding project roots. Only Rust
loaded DAP during testing. Neither Haskell nor Node's built-in test runner
has a deployed adapter. Suite selection and debug-test mappings were not tested.

### TypeScript debugging

Create `src/main.ts` under an npm package root:

```ts
function answer(base: number): number {
  const intermediate = base + 2;
  return intermediate;
}

const value = answer(40);
console.log(`W6_RESULT=${value}`);
```

Build with TypeScript `6.0.3`:

```sh
tsc --target ES2022 --module commonjs --strict --rootDir src --outDir dist \
  --sourceMap --inlineSources src/main.ts
```

Use this `.vscode/launch.json` at the package root:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "W6 Direct TypeScript",
      "type": "pwa-node",
      "request": "launch",
      "program": "${workspaceFolder}/src/main.ts",
      "cwd": "${workspaceFolder}",
      "sourceMaps": true
    },
    {
      "name": "W6 Compiled TypeScript",
      "type": "pwa-node",
      "request": "launch",
      "program": "${workspaceFolder}/dist/main.js",
      "cwd": "${workspaceFolder}",
      "sourceMaps": true,
      "outFiles": ["${workspaceFolder}/dist/**/*.js"],
      "stopOnEntry": true
    }
  ]
}
```

Open `src/main.ts` with the wrapper. Toggle a breakpoint on line 3 with
`:lua require("dap").toggle_breakpoint()`. Run each project configuration.
For the compiled case, wait for the entry stop, then use `:DapContinue`.
With deployed Mason `js-debug-adapter` v1.151.0 and Node `26.15.0`, both
launches stopped at `src/main.ts:3` and evaluated `intermediate` as `42`.
Without `stopOnEntry`, this short compiled program exited before the
breakpoint bound, even with `outFiles`.

### Haskell

Use a base-only Cabal package named `w6-demo` with a library exporting
`Answer.answer = 42`, an executable that prints `answer` and a test that
checks `answer == 42`. Run from the directory containing `w6-demo.cabal`:

```sh
cabal --offline build all
cabal --offline test all
cabal --offline run w6-demo
printf 'import Answer\nanswer\n:quit\n' | cabal --offline repl lib:w6-demo
bash "$AZITHRO/tests/deployed-provider.sh" app/Main.hs
```

The build and one test passed. The executable and REPL both returned `42`.
On `1da53cc`, Neovim detected `haskell` but lacked HLS, Fourmolu and the
Haskell mappings. The CLI results above cover Cabal directly.

### Haskell after Home Manager activation on 2026-12-17

The system flake pinned `434640d888598a32fe9d0436eae2a28e2f8166ae`.
The deployed Lua files in `/nix/store/i8fl4lsvhlxr2ibq3dj82hpvsrayahf8-source`
matched that checkout. The app lock SHA-256 was
`e9708a1beb31cd58d7740f40bf15d24f660195404dc9771d57768641d168e0de`.
The `nvim` Mason wrapper exposed HLS `2.15.0.0` built for the active GHC
`9.12.4.20261102`, Fourmolu `0.19.0.1` and Cabal `3.18.1.0`.

Open `app/Main.hs` first in the Cabal fixture above with `packages: .`
in `cabal.project`. HLS attached at that root. Replacing `answer` with
`missingW6Name` produced `Variable not in scope: missingW6Name`. Restoring
the call and saving changed `main=print(answer)` to `main = print (answer)`.
The deployed mappings ran in the project root:

- `SPC Hb` ran `cabal build all` and linked the executable.
- `SPC Ht` ran `cabal test all` and passed one test.
- `SPC Hi` opened `cabal repl`. Evaluating `answer` returned `42`.

All three terminal jobs exited successfully. Haskell uses Cabal for tests
and GHCi for interactive evaluation. No Haskell DAP adapter is configured.

Definition lookup depended on the Cabal component boundary. In the
executable importing the library, hover resolved `answer :: Int` but HLS
returned no definition location. With HLS 2.15, start the wrapper without
a file and run this before opening `app/Main.hs`:

```vim
:lua vim.lsp.config("hls", { settings = { haskell = { componentsLoading = "multi: whole-project" } } })
:edit app/Main.hs
```

Definition lookup on `answer` then opened `src/Answer.hs` without first
opening the library. The implicit Cabal cradle worked. Neither `multi-repl:
True` nor an explicit component map in `hie.yaml` alone fixed lookup.
Keep this opt-in because it asks HLS to load the whole project.

To reproduce cross-module lookup within one executable using the default
settings, run in a fresh directory:

```sh
mkdir app
printf 'packages: .\n' > cabal.project
cat > demo.cabal <<'EOF'
cabal-version: 3.0
name: demo
version: 0.1.0.0
executable demo
  main-is: Main.hs
  other-modules: Answer
  hs-source-dirs: app
  build-depends: base
  default-language: Haskell2010
EOF
printf 'module Answer where\nanswer :: Int\nanswer = 42\n' > app/Answer.hs
printf 'module Main where\nimport Answer\nmain :: IO ()\nmain = print answer\n' > app/Main.hs
CABAL_DIR="$PWD/cabal" bash "$AZITHRO/tests/deployed-provider.sh" app/Main.hs
```

After HLS attaches, put the cursor on `answer` on line 4 and run
`:lua vim.lsp.buf.definition()`. Neovim opened `app/Answer.hs` at line 3.

## Gaps and limits

- Go, Rust and TypeScript results refer to `1da53cc`. They do not validate
  the newer W1 project launch selection, W3 format toggles, W4 suite controls
  or newer Rust mappings.
- CodeLLDB expression evaluation remains open.
- Parser highlighting, completion, interactive UI behavior and Linux
  runtime behavior were not tested.
- These checks cover small disposable projects on one Darwin host.
  They do not validate fresh Mason installs, system activation, monorepo
  switching, or every configured adapter.
