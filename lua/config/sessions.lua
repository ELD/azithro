local api = vim.api
local uv = vim.uv
local M = {}

local root_markers = { ".git", "_darcs", ".hg", ".bzr", ".svn", "package.json", "Makefile" }
local session_options = "curdir,folds,winsize"

local function normalize_directory(path)
  if type(path) ~= "string" or path == "" or path:find("[%z\1-\31\127]") then return nil end
  local absolute = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  local stat = uv.fs_stat(absolute)
  if not stat or stat.type ~= "directory" then return nil end
  return vim.fs.normalize(uv.fs_realpath(absolute) or absolute)
end

local function project_root(path)
  local directory = normalize_directory(path)
  if not directory then return nil end
  local root = vim.fs.root(directory, root_markers)
  return root and normalize_directory(root) or nil
end

local function current_root()
  return project_root(vim.fn.getcwd(-1, 0))
end

local function session_path(root)
  return vim.fs.joinpath(
    vim.fn.stdpath("state"),
    "azithro-sessions",
    vim.fn.sha256(root) .. ".vim"
  )
end

local function notify(message, level)
  vim.notify("Azithro: " .. message, level or vim.log.levels.INFO)
end

local function path_is_within(path, root)
  return path == root or (root == "/" and path:sub(1, 1) == "/")
    or path:sub(1, #root + 1) == root .. "/"
end

local function window_is_project_file(win, root)
  local buf = api.nvim_win_get_buf(win)
  if vim.bo[buf].buftype ~= "" or vim.bo[buf].modified then return false end

  local name = api.nvim_buf_get_name(buf)
  if name == "" then return false end
  local path = api.nvim_win_call(win, function()
    local absolute = vim.fn.fnamemodify(name, ":p")
    return uv.fs_realpath(absolute) or absolute
  end)
  path = vim.fs.normalize(path)
  return path_is_within(path, root)
end

local function tab_matches_project(tab, root)
  for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
    local cwd = api.nvim_win_call(win, function() return vim.fn.getcwd() end)
    if project_root(cwd) ~= root or not window_is_project_file(win, root) then
      return false
    end
  end
  return true
end

local function save(root, include_tabs)
  local directory = vim.fs.joinpath(vim.fn.stdpath("state"), "azithro-sessions")
  vim.fn.mkdir(directory, "p")
  local dir_stat = uv.fs_stat(directory)
  if not dir_stat or dir_stat.type ~= "directory" then
    return false, "cannot create the session directory"
  end

  local destination = session_path(root)
  local temporary = ("%s.%d.%d.tmp"):format(destination, uv.os_getpid(), uv.hrtime())
  local previous_options = vim.o.sessionoptions
  local options = session_options .. (include_tabs and ",tabpages" or "")
  local ok, err = pcall(function()
    vim.o.sessionoptions = options
    api.nvim_cmd({ cmd = "mksession", bang = true, args = { temporary } }, {})
  end)
  pcall(function() vim.o.sessionoptions = previous_options end)
  if not ok then
    pcall(uv.fs_unlink, temporary)
    return false, tostring(err)
  end

  local stat = uv.fs_lstat(temporary)
  if not stat or stat.type ~= "file" then
    pcall(uv.fs_unlink, temporary)
    return false, "Neovim did not create the session file"
  end
  local renamed, rename_err = uv.fs_rename(temporary, destination)
  if not renamed then
    pcall(uv.fs_unlink, temporary)
    return false, "cannot install the session file: " .. tostring(rename_err)
  end
  return true
end

local function saved_session(root)
  local path = session_path(root)
  local stat = uv.fs_lstat(path)
  if stat and stat.type == "file" then return path end
end

local function restore_blocker()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if vim.bo[buf].modified then
      return "save modified buffers before restoring a project session"
    end
    if vim.bo[buf].buftype == "terminal" then
      local job = vim.b[buf].terminal_job_id
      if type(job) ~= "number" or job < 1 or vim.fn.jobwait({ job }, 0)[1] == -1 then
        return "stop active terminal tasks before restoring a project session"
      end
    end
  end
end

local function restore(root)
  local path = saved_session(root)
  if not path then return false end

  local ok, err = pcall(function()
    api.nvim_cmd({ cmd = "source", args = { path } }, {})
  end)
  if not ok then
    pcall(function() api.nvim_cmd({ cmd = "tcd", args = { root } }, {}) end)
    return false, tostring(err)
  end

  -- A session is keyed by its project root. Do not let a stale cwd select a
  -- different project's launch.json after the session has been restored.
  if project_root(vim.fn.getcwd(-1, 0)) ~= root then
    api.nvim_cmd({ cmd = "tcd", args = { root } }, {})
  end
  return true
end

function M.save_current(silent)
  local root = current_root()
  if not root then
    if not silent then notify("current directory is not inside a detected project", vim.log.levels.WARN) end
    return false
  end

  local current_tab = api.nvim_get_current_tabpage()
  if not tab_matches_project(current_tab, root) then
    if not silent then
      notify("save skipped because the current tab has a non-project, modified, or cross-project buffer",
        vim.log.levels.WARN)
    end
    return false
  end

  local include_tabs = true
  for _, tab in ipairs(api.nvim_list_tabpages()) do
    if not tab_matches_project(tab, root) then
      include_tabs = false
      break
    end
  end

  local ok, err = save(root, include_tabs)
  if not ok then
    if not silent then notify("could not save project session: " .. err, vim.log.levels.ERROR) end
    return false
  end
  if not silent then notify("saved project session for " .. root) end
  return true
end

function M.restore_current()
  local root = current_root()
  if not root then
    notify("current directory is not inside a detected project", vim.log.levels.WARN)
    return false
  end

  local blocker = restore_blocker()
  if blocker then
    notify(blocker, vim.log.levels.WARN)
    return false
  end

  local ok, err = restore(root)
  if not ok then
    notify(err or ("no saved session for " .. root), vim.log.levels.WARN)
    return false
  end
  notify("restored project session for " .. root)
  return true
end

function M.open_project(picker, item)
  picker:close()
  if not item or type(item.file) ~= "string" then return end

  local root = project_root(item.file)
  local target = root or normalize_directory(item.file)
  if not target then
    notify("selected project directory is unavailable", vim.log.levels.WARN)
    return
  end

  if root ~= current_root() then M.save_current(true) end
  api.nvim_cmd({ cmd = "tcd", args = { target } }, {})
  local blocker = restore_blocker()
  if blocker then
    notify("session restore skipped: " .. blocker, vim.log.levels.WARN)
    Snacks.picker.files({ cwd = target })
    return
  end

  local ok, err = false
  if root then ok, err = restore(root) end
  if not ok then
    if err then notify("could not restore project session: " .. err, vim.log.levels.WARN) end
    pcall(function() api.nvim_cmd({ cmd = "tcd", args = { target } }, {}) end)
    Snacks.picker.files({ cwd = target })
  end
end

return M
