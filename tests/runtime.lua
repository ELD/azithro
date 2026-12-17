local runtime = require("config.runtime")
assert(runtime.tool_provider == "mason" and not runtime.ai_enabled)
for name, value in pairs({
  AZITHRO_TOOL_PROVIDER = "unknown",
  AZITHRO_PACK_LOCK = "relative/lock.json",
  AZITHRO_AI_ENABLED = "yes",
}) do
  vim.env[name] = value
  local ok, err = pcall(dofile, "lua/config/runtime.lua")
  vim.env[name] = nil
  assert(not ok and tostring(err):find(name, 1, true), "expected rejection of " .. name)
end

-- A broken experimental UI must leave the lock configured and native UI usable.
local lock = vim.fn.tempname()
runtime.pack_lock = lock
local disabled, warned
package.loaded["vim._core.ui2"] = {
  enable = function() error("unavailable") end,
  disable = function() disabled = true end,
}
vim.notify = function(_, level) warned = level == vim.log.levels.WARN end
runtime.setup()
assert(vim.o.packlockfile == lock and not runtime.ui2_enabled and disabled)
assert(vim.wait(500, function() return warned end), "missing UI fallback warning")

vim.cmd("filetype plugin indent off")
require("config")
assert(vim.g.did_load_ftplugin == 1, "native pack confirmation needs filetype plugins")

-- On first install vim.pack can run before ZPack registers the build hook.
local available, downloads, setups = false, 0, 0
package.loaded["blink.pairs"] = {
  library_available = function() return available end,
  download = function()
    downloads = downloads + 1
    return { pwait = function() available = true; return true end }
  end,
  setup = function() assert(available); setups = setups + 1 end,
}
local pairs_spec = require("plugins.blink.pairs")
pairs_spec.config()
pairs_spec.build()
assert(downloads == 1 and setups == 1)
