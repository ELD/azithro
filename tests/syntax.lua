assert(loadfile("init.lua"))
for _, directory in ipairs({ "lua", "after", "tests" }) do
  for _, file in ipairs(vim.fn.glob(directory .. "/**/*.lua", false, true)) do
    assert(loadfile(file))
  end
end
