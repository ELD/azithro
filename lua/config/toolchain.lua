local M = {}

-- Mason prepends its bin directory. Keep it out of toolchain subprocesses too.
function M.find(name)
  local mason = vim.env.MASON and vim.fs.joinpath(vim.env.MASON, "bin")
  local dirs = vim.tbl_filter(function(dir)
    return dir:sub(1, 1) == "/" and dir ~= mason
  end, vim.split(vim.env.PATH or "", ":"))
  for _, dir in ipairs(dirs) do
    local executable = vim.fs.joinpath(dir, name)
    if vim.fn.executable(executable) == 1 then
      return executable, table.concat(dirs, ":")
    end
  end
end

return M
