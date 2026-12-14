-- Snacks.dashboard's startup section probes lazy.stats. This compatibility shim
-- reports ZPack statistics without installing or depending on lazy.nvim.
local M = {}

local start_ns = vim.g.__zpack_start_hrtime or vim.uv.hrtime()
local cached_startup_ms = 0

local function plugin_counts()
  local ok, zpack_api = pcall(require, "zpack.api")
  if ok and type(zpack_api.get_plugins) == "function" then
    local plugins = zpack_api.get_plugins()
    return #plugins, #vim.tbl_filter(function(plugin) return plugin.status == "loaded" end, plugins)
  end

  local found, packs = pcall(vim.pack.get)
  if found and type(packs) == "table" then
    -- Match ZPack's counts, which exclude the manager itself.
    local plugins = vim.tbl_filter(function(plugin)
      return not plugin.spec or plugin.spec.name ~= "zpack.nvim"
    end, packs)
    return #plugins, #vim.tbl_filter(function(plugin) return plugin.active end, plugins)
  end

  local start = vim.fn.globpath(vim.o.packpath, "pack/*/start/*", false, true)
  local opt = vim.fn.globpath(vim.o.packpath, "pack/*/opt/*", false, true)
  local rtp = {}
  for _, path in ipairs(vim.opt.runtimepath:get()) do
    rtp[path] = true
  end
  return #start + #opt, #start + #vim.tbl_filter(function(path) return rtp[path] end, opt)
end

local function update_startup_ms()
  cached_startup_ms = (vim.uv.hrtime() - start_ns) / 1e6
end

if vim.v.vim_did_enter == 1 then
  update_startup_ms()
else
  vim.api.nvim_create_autocmd("UIEnter", {
    once = true,
    callback = update_startup_ms,
  })
end

function M.stats()
  local count, loaded = plugin_counts()

  if cached_startup_ms == 0 then
    update_startup_ms()
  end

  return {
    startuptime = cached_startup_ms,
    count = count,
    loaded = loaded,
    real_cputime = false,
    times = {},
  }
end

return M
