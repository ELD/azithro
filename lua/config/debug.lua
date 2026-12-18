local M = {}

local function notify_error(message)
  vim.notify(message, vim.log.levels.ERROR)
end

local function env(name)
  local value = os.getenv(name)
  return value ~= "" and value or nil
end

local function readable(path, label, missing)
  if path:sub(1, 1) ~= "/" then
    notify_error(label .. " must be an absolute path: " .. path)
  elseif vim.fn.filereadable(path) ~= 1 then
    notify_error(missing .. ": " .. path)
  else
    return true
  end
end

local function executable_path(path, label)
  if not path or path == "" then
    notify_error(label .. " is not configured or available on PATH")
  elseif path:sub(1, 1) ~= "/" then
    notify_error(label .. " must be an absolute path: " .. path)
  elseif vim.fn.executable(path) ~= 1 then
    notify_error(label .. " is not executable: " .. path)
  else
    return path
  end
end

local function server(command, args, host)
  args[#args + 1] = "${port}"
  return {
    type = "server",
    host = host or "localhost",
    port = "${port}",
    executable = { command = command, args = args },
  }
end

local function javascript_adapter(provider)
  if provider == "mason" then
    local node = vim.fn.exepath("node")
    if node == "" then
      return notify_error("Node.js is required for the JavaScript DAP adapter")
    end

    local ok, pkg = pcall(function()
      return require("mason-registry").get_package("js-debug-adapter")
    end)
    if not ok or not pkg:is_installed() then
      return notify_error("Mason package js-debug-adapter is not installed")
    end

    local script = vim.fs.joinpath(pkg:get_install_path(), "js-debug", "src", "dapDebugServer.js")
    if vim.fn.filereadable(script) ~= 1 then
      return notify_error("JavaScript DAP adapter not found: " .. script)
    end
    return server(node, { script })
  elseif provider ~= "nix" then
    error("Unsupported debug tool provider: " .. tostring(provider))
  end

  local wrapper = env("AZITHRO_JS_DEBUG_COMMAND")
  if wrapper then
    local command = executable_path(wrapper, "AZITHRO_JS_DEBUG_COMMAND")
    return command and server(command, {})
  end
  local script = env("AZITHRO_JS_DEBUG_SERVER")
  if not script then
    return notify_error(
      "Nix JavaScript DAP requires AZITHRO_JS_DEBUG_COMMAND (an executable wrapper) "
        .. "or AZITHRO_JS_DEBUG_SERVER (an absolute adapter script)"
    )
  end
  if not readable(script, "AZITHRO_JS_DEBUG_SERVER", "JavaScript DAP server script not found") then
    return
  end
  local node = vim.fn.exepath("node")
  if node == "" then
    return notify_error("Node.js is required when using AZITHRO_JS_DEBUG_SERVER")
  end
  return server(node, { script })
end

function M.codelldb_adapter()
  local command = env("AZITHRO_CODELLDB_COMMAND") or vim.fn.exepath("codelldb")
  command = executable_path(command, "CodeLLDB (AZITHRO_CODELLDB_COMMAND or codelldb on PATH)")
  if not command then
    return
  end

  local liblldb = env("AZITHRO_LIBLLDB_PATH")
  if liblldb and not readable(liblldb, "AZITHRO_LIBLLDB_PATH", "CodeLLDB library not found") then
    return
  end
  -- CodeLLDB listens on IPv4, but localhost can resolve to ::1 first.
  return server(command, liblldb and { "--liblldb", liblldb, "--port" } or { "--port" }, "127.0.0.1")
end

function M.tool_provider()
  local provider = require("config.runtime").tool_provider
  if provider ~= "mason" and provider ~= "nix" then
    error("Unsupported config.runtime.tool_provider: " .. tostring(provider))
  end
  return provider
end

function M.setup_adapters(dap, provider)
  provider = provider or M.tool_provider()
  dap.adapters["pwa-node"] = function(callback)
    local adapter = javascript_adapter(provider)
    if adapter then callback(adapter) end
  end

  if provider == "nix" then
    dap.adapters.codelldb = function(callback)
      local adapter = M.codelldb_adapter()
      if adapter then callback(adapter) end
    end
  end
end

return M
