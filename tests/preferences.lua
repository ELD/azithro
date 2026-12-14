-- Optional integration check with real Snacks, isolated state and native sessions.
local snacks = assert(vim.env.NVIM_TEST_SNACKS_ROOT, "set NVIM_TEST_SNACKS_ROOT to a Snacks checkout")
local root = vim.env.AZITHRO_PREFERENCE_FIXTURE
if not root then
  root = vim.fn.tempname()
  vim.fn.mkdir(root, "p")
  local env = {
    AZITHRO_PREFERENCE_FIXTURE = root,
    HOME = root,
    NVIM_APPNAME = "azithro",
    XDG_CONFIG_HOME = root .. "/config",
    XDG_CONFIG_DIRS = root .. "/config",
    XDG_DATA_HOME = root .. "/data",
    XDG_DATA_DIRS = root .. "/data",
    XDG_CACHE_HOME = root .. "/cache",
    XDG_STATE_HOME = root .. "/state",
  }
  local ok, err = xpcall(function()
    for _, phase in ipairs({ "save", "default", "localoptions" }) do
      local result = vim.system({
        vim.v.progpath, "-u", "NONE", "--headless", "-n", "-i", "NONE", "-l", "tests/preferences.lua", phase,
      }, { env = env, text = true }):wait(15000)
      assert(result.code == 0, phase .. ": " .. result.stderr)
    end
  end, debug.traceback)
  vim.fn.delete(root, "rf")
  if not ok then error(err) end
  print("tests/preferences.lua: local and session toggles, restart and native session restore passed")
  return
end

local api = vim.api
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:prepend(snacks)
vim.g.mapleader = " "
vim.o.background = "dark"
require("config")
require("snacks")
Snacks.indent.enable()
require("plugins.snacks").init()
api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
local function toggle(key)
  assert(vim.fn.maparg(" u" .. key, "n", false, true).callback, "missing toggle u" .. key)()
end
local function enabled(buf)
  return vim.lsp.inlay_hint.is_enabled({ bufnr = buf or 0 })
end
local function diagnostics(buf)
  return vim.diagnostic.is_enabled({ bufnr = buf or 0 })
end
local function edit(name)
  vim.cmd.edit(vim.fn.fnameescape(root .. "/" .. name))
  return api.nvim_get_current_buf()
end
local phase = arg[1]
if phase ~= "save" then
  assert(vim.o.background == "light", "explicit background did not survive restart")
  assert(vim.wo.relativenumber and Snacks.indent.enabled and diagnostics() and enabled())
  vim.cmd.source(vim.fn.fnameescape(root .. "/" .. phase .. ".vim"))
  local local_options = phase == "localoptions"
  assert(vim.wo.wrap == local_options and vim.wo.spell == local_options)
  assert(vim.wo.relativenumber ~= local_options)
  assert(enabled() and diagnostics() and require("config.format").enabled())
  return
end

for _, name in ipairs({ "one", "two", "three" }) do vim.fn.writefile({ name }, root .. "/" .. name) end
local first = edit("one")
local win = api.nvim_get_current_win()
vim.cmd.split()
toggle("s")
toggle("w")
toggle("h")
toggle("x")
assert(vim.wo.spell and vim.wo.wrap and not vim.wo[win].spell and not vim.wo[win].wrap)
assert(not enabled(first) and not diagnostics(first))
toggle("W")
toggle("H")
assert(not vim.wo[win].wrap and vim.wo.wrap and not enabled(first))
local second = edit("two")
assert(vim.wo.wrap and not vim.wo.spell and not enabled() and diagnostics())
toggle("h")
assert(enabled() and not enabled(first))
toggle("d")
assert(not diagnostics(first) and not diagnostics(second))
toggle("d")
assert(not diagnostics(first) and diagnostics(second))
toggle("l")
toggle("L")
assert(not vim.wo[win].relativenumber and not vim.wo.number)
toggle("l")
assert(vim.wo.number and not vim.wo.relativenumber)
toggle("g")
assert(not Snacks.indent.enabled)
toggle("H")
toggle("W")
local third = edit("three")
assert(not vim.wo.wrap and enabled() and not vim.wo.relativenumber)
toggle("h")
toggle("x")
vim.cmd.buffer(second)
vim.cmd.bdelete(third)
assert(edit("three") == third and enabled() and diagnostics(), "deleted buffer retained an exclusion")
toggle("h")
toggle("x")
vim.cmd.buffer(second)
vim.cmd.bwipeout(third)
assert(edit("three") ~= third and enabled() and diagnostics())
vim.cmd.buffer(first)
assert(vim.wo.wrap and vim.wo.spell and not enabled() and not diagnostics(),
  vim.inspect({ wrap = vim.wo.wrap, spell = vim.wo.spell, hints = enabled(), diagnostics = diagnostics() }))
assert(not vim.wo.relativenumber and not Snacks.indent.enabled)
vim.opt_local.relativenumber = true
vim.cmd.buffer(second)
vim.cmd.buffer(first)
assert(vim.wo.relativenumber, "revisiting a view reset a subsequent local choice")
vim.opt_local.relativenumber = false
vim.cmd.only()
require("config.format").toggle_buffer()
toggle("b")
assert(vim.o.background == "light")
vim.o.background = "dark" -- A temporary theme change must not overwrite the saved choice.
vim.cmd.mksession(vim.fn.fnameescape(root .. "/default.vim"))
vim.opt.sessionoptions:append("localoptions")
vim.cmd.mksession(vim.fn.fnameescape(root .. "/localoptions.vim"))
