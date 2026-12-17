local mappings = {}
for _, plugin in ipairs({ "snacks", "api" }) do
  for _, key in ipairs(dofile("lua/plugins/" .. plugin .. ".lua").keys) do
    mappings[key[1]] = key[2]
  end
end

vim.env.PATH = vim.env.HOME .. "/empty"
local warning
vim.notify = function(message, level)
  assert(level == vim.log.levels.WARN)
  warning = message
end
vim.ui.input = function() error("prompted for a URL without a client") end
for suffix, tool in pairs({ gi = "gh", gI = "gh", gp = "gh", gP = "gh", aw = "websocat", aW = "wscat" }) do
  warning = nil
  mappings["<leader>" .. suffix]()
  assert(warning and warning:find(tool, 1, true), suffix)
end
