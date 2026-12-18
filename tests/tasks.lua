local dir = vim.fn.tempname() .. " package"
vim.fn.mkdir(dir .. "/src", "p")
vim.fn.writefile({ '{"scripts":{"test":"node --test","check":"tsc"}}' }, dir .. "/package.json")
vim.api.nvim_buf_set_name(0, dir .. "/src/index.ts")
local tasks = require("config.tasks")
local calls = 0
vim.fn.executable = function() return 1 end
vim.fn.jobstart = function(argv, opts)
  calls = calls + 1
  assert(vim.deep_equal(argv, { "npm", "run", "--", "test" }))
  assert(opts.cwd == dir and opts.term)
  return 1
end
vim.ui.select = function(items, _, select)
  assert(vim.deep_equal(items, { "check", "test" }))
  select(nil)
end
tasks.run("NpmScript", "")
assert(calls == 0)
vim.ui.select = function(_, _, select) select("test") end
tasks.run("NpmScript", "")
tasks.run("NpmScript", vim.fn.fnameescape(dir))
assert(calls == 2)
vim.fn.delete(dir, "rf")
