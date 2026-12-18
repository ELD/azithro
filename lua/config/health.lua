local tools = require("config.tools")
local M = {}

-- The locked lspconfig launchers for these servers check the client root first.
local local_servers = {
  cssls = "vscode-css-language-server",
  eslint = "vscode-eslint-language-server",
  html = "vscode-html-language-server",
  jsonls = "vscode-json-language-server",
  tailwindcss = "tailwindcss-language-server",
  yamlls = "yaml-language-server",
}

local function client_command(client, root)
  local cmd = client.config.cmd
  if type(cmd) == "table" then return cmd[1] end
  local name = local_servers[client.name]
  if name and root then
    local path = vim.fs.joinpath(root, "node_modules", ".bin", name)
    if vim.fn.executable(path) == 1 then return path end
  end
  return name
end

local function path(command)
  if command:sub(1, 1) == "/" then return command end
  local found = vim.fn.exepath(command)
  return found ~= "" and found or command
end

function M.report()
  local provider = require("config.runtime").tool_provider
  local config, data = vim.fn.stdpath("config"), vim.fn.stdpath("data")
  local lines = {
    "Azithro  |  " .. (vim.env.NVIM_APPNAME or "nvim") .. "  |  provider: " .. provider,
    "Neovim: " .. vim.v.progpath,
    "Config: " .. config .. " -> " .. vim.fn.resolve(config),
    "Data: " .. data,
    "Lock: " .. vim.o.packlockfile,
    "Working directory: " .. vim.fn.getcwd(),
  }
  local function add(text) lines[#lines + 1] = text end
  local function section(title)
    add("")
    add(title)
  end
  local function check(label, target, fix, file)
    local selected = file and target or path(target)
    local test = file and vim.fn.filereadable or vim.fn.executable
    local missing = test(selected) ~= 1
    add(("  %s: %s%s"):format(label, selected, missing and ("  [missing] " .. fix) or ""))
  end

  local mason
  local install = "Supply on PATH and restart."
  local server_fix = install
  if provider == "mason" then
    -- Never require a plugin for inspection: ZPack may load and set it up.
    local settings = package.loaded["mason.settings"]
    mason = settings and settings.current.install_root_dir or vim.fs.joinpath(data, "mason")
    add("Mason: " .. mason .. (settings and "" or " (default; settings not loaded)"))
    add("Each app installs separately. Servers are ensured on interactive startup.")
    install = "Run :MasonToolsInstall in this app."
    server_fix = "Check :Mason in this app and restart."
  end

  section("Active LSP clients (* current buffer)")
  local clients = vim.lsp.get_clients()
  if #clients == 0 then add("  None") end
  for _, client in ipairs(clients) do
    local root = client.root_dir or client.config.root_dir
    local cmd = client_command(client, root)
    add(("  %s%s #%d  root: %s  command: %s"):format(
      vim.lsp.buf_is_attached(0, client.id) and "*" or "", client.name, client.id,
      root or "(single file)", cmd and path(cmd) or "plugin-managed"))
    for _, folder in ipairs(client.workspace_folders or {}) do
      if folder.name ~= root then add("    workspace: " .. folder.name) end
    end
  end
  section("Neotest suites (adapter:project root)")
  local neotest = package.loaded.neotest
  local suites = neotest and neotest.state and neotest.state.adapter_ids()
  if not suites then
    add("  Neotest not loaded")
  elseif #suites == 0 then
    add("  None discovered")
  else
    for _, id in ipairs(suites) do add("  " .. id) end
  end

  section("DAP")
  add("  Launch workspace: " .. vim.fn.getcwd())
  local dap = package.loaded.dap
  local session = dap and dap.session()
  if session then
    local cwd = session.config.cwd
    add("  Current session cwd: " .. (type(cwd) == "string" and cwd or "(adapter default)"))
  else
    add("  No active session")
  end

  section("Language servers (PATH; attached clients can use project-local commands)")
  for _, name in ipairs({ "bash-language-server", "gopls", "graphql-lsp", "lua-language-server",
    "marksman", "rust-analyzer", "taplo" }) do
    check(name, name, server_fix)
  end
  local commands = vim.tbl_values(local_servers)
  check("nil", "nil", "Install nil on PATH for Nix analysis.")
  check("zig fmt", "zig", "Install Zig on PATH for formatting.")
  local zls = require("config.toolchain").find("zls")
  add("  zls: " .. (zls or "[missing] Install ZLS alongside Zig through Nix and restart."))
  table.sort(commands)
  for _, name in ipairs(commands) do check(name, name, server_fix) end
  if mason then
    check("tsserver.js", tools.tsserver_path(mason), "Install typescript-language-server in :Mason and restart.", true)
  else
    local ts = package.loaded["typescript-tools.tsserver_provider"]
    local instance = ts and ts.get_instance()
    local ok, script = false, nil
    if instance then
      ok, script = pcall(function() return instance:get_executable_path():absolute() end)
    end
    add("  tsserver.js: " .. (ok and script or "project/global discovery by typescript-tools on attachment"))
  end

  local function editor_tools(title, names, by_ft)
    local chain = by_ft and by_ft[vim.bo.filetype]
    if type(chain) == "table" then
      local order = table.concat(chain, chain.stop_after_first and " or " or " then ")
      title = ("%s (%s: %s)"):format(title, vim.bo.filetype, order)
    end
    section(title)
    for _, name in ipairs(names) do check(name, tools.command(name, mason), install) end
  end
  local conform, lint = package.loaded.conform, package.loaded.lint
  editor_tools("Formatters", tools.formatters, conform and conform.formatters_by_ft)
  check("nixfmt", "nixfmt", "Install nixfmt on PATH for Nix formatting.")
  editor_tools("Linters", tools.linters, lint and lint.linters_by_ft)

  section("Debug adapters")
  check("Go (Delve)", "dlv", install)
  if mason then
    for _, name in ipairs(tools.adapters) do
      if vim.fn.isdirectory(vim.fs.joinpath(mason, "packages", name)) == 0 then
        add("  Mason package " .. name .. ": [missing] " .. install)
      end
    end
    check("CodeLLDB (PATH)", "codelldb", install)
    if vim.fn.executable("codelldb") == 0 then
      if vim.fn.isdirectory(mason .. "/packages/codelldb") == 1 then
        check("Rustaceanvim fallback", mason .. "/packages/codelldb/extension/adapter/codelldb", install)
      elseif vim.fn.executable("lldb-dap") == 1 or vim.fn.executable("lldb-vscode") == 1 then
        check("Rustaceanvim fallback", vim.fn.executable("lldb-dap") == 1 and "lldb-dap" or "lldb-vscode", install)
      end
    end
    check("pwa-node (Node script)", vim.fs.joinpath(mason, "packages/js-debug-adapter/js-debug/src/dapDebugServer.js"),
      install, true)
  else
    local function override(name, file)
      local value = vim.env[name]
      if not value or value == "" then return false end
      if value:sub(1, 1) ~= "/" then
        add("  " .. name .. ": [invalid] Set an absolute path.")
      else
        check(name, value, "Check the override and restart.", file)
      end
      return true
    end
    if not override("AZITHRO_CODELLDB_COMMAND") then check("CodeLLDB", "codelldb", install) end
    override("AZITHRO_LIBLLDB_PATH", true)
    if not override("AZITHRO_JS_DEBUG_COMMAND") and not override("AZITHRO_JS_DEBUG_SERVER", true) then
      add("  pwa-node: [missing] Set AZITHRO_JS_DEBUG_COMMAND or AZITHRO_JS_DEBUG_SERVER.")
    end
  end

  section("Project runtimes and toolchains (PATH, not editor packages)")
  for _, name in ipairs({ "go", "node", "npm", "cargo", "rustc", "rustfmt", "cargo-clippy" }) do
    check(name, name, "Check the project toolchain and restart.")
  end
  add("  Rustup shims do not verify components. Check rustfmt and Clippy for this toolchain.")
  section("Haskell (Nix, both providers)")
  for _, name in ipairs({ "ghc", "ghci", "cabal", "fourmolu" }) do
    check(name, name, "Supply the Haskell toolchain through Nix and restart.")
  end
  local wrapper = require("config.languages.haskell").wrapper()
  add("  HLS wrapper: " .. (wrapper or "[missing] Supply HLS with GHC through Nix and restart."))
  add("  In a Haskell buffer, SPC Hv shows HLS and project GHC versions.")
  section("Host prerequisites and optional features")
  for _, name in ipairs({ "git", "curl", "tree-sitter", "cc", "tar", "gzip", "unzip" }) do
    check(name, name, "Supply the host prerequisite on PATH.")
  end
  check("GitHub", "gh", "Install gh for issue/PR pickers; check gh auth status.")
  check("SPC aw", "websocat", "Install websocat for this shortcut.")
  check("SPC aW", "wscat", "Install wscat for this shortcut.")
  check("Kulala HTTP", vim.fs.joinpath(data, "kulala.nvim/bin/kulala-core"),
    "Open an HTTP file with a Kulala license token to install the backend for this app.")
  check("Kulala download", "sha256sum", "Provide GNU coreutils for verification.")
  check("Kulala download", "chmod", "Provide chmod on PATH.")
  add("  Clipboard: check :checkhealth vim.provider (macOS pbcopy/pbpaste, Wayland wl-clipboard, X11 xclip or OSC52).")
  return lines
end

function M.show()
  local lines = M.report()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close Azithro health" })
  local win = vim.api.nvim_open_win(buf, true, { split = "below" })
  vim.wo[win][0].wrap = true
end

return M
