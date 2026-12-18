local M = {}

local function warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

function M.run(name, directory)
  local npm = name == "NpmScript"
  local tool = npm and "npm" or name:lower()
  if vim.fn.executable(tool) == 0 then
    return warn(tool .. " is not on PATH")
  end
  local cwd
  if directory ~= "" then
    cwd = vim.fs.abspath(vim.fs.normalize((directory:gsub("\\ ", " "))))
  elseif npm then
    cwd = vim.fs.root(0, "package.json")
  else
    cwd = vim.fn.getcwd()
  end
  if not cwd or vim.fn.isdirectory(cwd) == 0 then
    return warn("Select an existing project directory")
  end

  local function start(argv)
    vim.cmd("botright new")
    vim.fn.jobstart(argv, { cwd = cwd, term = true })
    vim.cmd("startinsert")
  end

  if name == "Lazysql" then
    return start({ tool })
  end

  local items = {}
  if npm then
    local path = vim.fs.joinpath(cwd, "package.json")
    local ok, package = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
    end)
    if not ok or type(package) ~= "table" or type(package.scripts) ~= "table" then
      return warn("Cannot read scripts from " .. path)
    end
    for key, value in pairs(package.scripts) do
      if type(key) == "string" and type(value) == "string" and key ~= "" then
        table.insert(items, key)
      end
    end
  else
    local result = vim.system({ tool, "--summary" }, { cwd = cwd, text = true }):wait()
    if result.code ~= 0 then
      return warn(result.stderr)
    end
    items = vim.split(result.stdout, "%s+", { trimempty = true })
  end
  if #items == 0 then
    return warn("No tasks in " .. cwd)
  end
  vim.ui.select(vim.fn.sort(items), { prompt = tool .. " in " .. cwd }, function(item)
    if item then
      start(npm and { tool, "run", "--", item } or { tool, "--", item })
    end
  end)
end

return M
