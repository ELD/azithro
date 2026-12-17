vim.g.mapleader = " "
vim.o.hidden = true

local api = vim.api
local uv = vim.uv
local sessions = require("config.sessions")
local state = vim.fn.stdpath("state")
local fixture = vim.fs.joinpath(state, "azithro-session-test-" .. uv.os_getpid())
local project_a = vim.fs.joinpath(fixture, "project a")
local project_b = vim.fs.joinpath(fixture, "project-b")
local a_files = {
  vim.fs.joinpath(project_a, "one.lua"),
  vim.fs.joinpath(project_a, "two.lua"),
  vim.fs.joinpath(project_a, "three.lua"),
}
local b_file = vim.fs.joinpath(project_b, "main.go")
local launch_a = vim.fs.joinpath(project_a, ".vscode", "launch.json")
local launch_b = vim.fs.joinpath(project_b, ".vscode", "launch.json")

local function write(path, lines)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  assert(vim.fn.writefile(lines or { "package main" }, path) == 0)
end

vim.fn.mkdir(vim.fs.joinpath(project_a, ".git"), "p")
vim.fn.mkdir(vim.fs.joinpath(project_b, ".git"), "p")
for _, path in ipairs(a_files) do write(path, { "return true" }) end
write(b_file)
write(launch_a, { '{"configurations":[{"name":"project-a"}]}' })
write(launch_b, { '{"configurations":[{"name":"project-b"}]}' })
local hidden_file = vim.fs.joinpath(project_a, "hidden.lua")
write(hidden_file, { "return false" })
vim.env.AZITHRO_SESSION_TEST = "inherited"

dofile("lua/config/keymaps.lua")
local project_picker = vim.fn.maparg(" pp", "n", false, true)
local save_mapping = vim.fn.maparg(" ps", "n", false, true)
local restore_mapping = vim.fn.maparg(" pr", "n", false, true)
assert(project_picker.desc == "Choose project")
assert(save_mapping.desc == "Save project session")
assert(restore_mapping.desc == "Restore project session")

local which_key = dofile("lua/plugins/which-key.lua")
local has_project_group = false
for _, spec in ipairs(which_key.opts.spec) do
  if spec[1] == "<leader>p" and spec.group == "project" then has_project_group = true end
end
assert(has_project_group, "which-key has no project group")

local opened_files
local Snacks = {
  picker = {
    files = function(opts) opened_files = opts.cwd end,
    projects = function() end,
  },
}
_G.Snacks = Snacks
local snack_spec = dofile("lua/plugins/snacks.lua")
local confirm_project = snack_spec.opts.picker.sources.projects.confirm
assert(type(confirm_project) == "function", "project picker has no session callback")
snack_spec.init()

local function command(cmd, args)
  api.nvim_cmd({ cmd = cmd, args = args or {} }, {})
end

local function visible_names()
  local names = {}
  for _, tab in ipairs(api.nvim_list_tabpages()) do
    for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
      names[api.nvim_buf_get_name(api.nvim_win_get_buf(win))] = true
    end
  end
  return names
end

command("tcd", { project_a })
command("edit", { a_files[1] })
command("vsplit", { a_files[2] })
command("tabnew")
command("edit", { a_files[3] })

local hidden_buf = api.nvim_create_buf(true, false)
api.nvim_buf_set_name(hidden_buf, hidden_file)
local task_buf = api.nvim_create_buf(false, true)
local task_job = api.nvim_buf_call(task_buf, function()
  return vim.fn.termopen({ "sh", "-c", "sleep 30" })
end)
assert(task_job > 0, "could not start the terminal fixture")

for _, tab in ipairs(api.nvim_list_tabpages()) do
  for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
    api.nvim_set_option_value("wrap", true, { win = win })
    api.nvim_set_option_value("spell", true, { win = win })
  end
end

local previous_options = vim.o.sessionoptions
vim.o.sessionoptions = "blank,buffers,curdir,folds,help,localoptions,tabpages,winsize,terminal"
assert(sessions.save_current(true), "could not save the project session")
assert(vim.o.sessionoptions == "blank,buffers,curdir,folds,help,localoptions,tabpages,winsize,terminal",
  "session save changed the user's sessionoptions")

local session_dir = vim.fs.joinpath(state, "azithro-sessions")
local session_a = vim.fs.joinpath(session_dir, vim.fn.sha256(uv.fs_realpath(project_a)) .. ".vim")
local session_b = vim.fs.joinpath(session_dir, vim.fn.sha256(uv.fs_realpath(project_b)) .. ".vim")
local session_text = table.concat(vim.fn.readfile(session_a), "\n")
local function serialized(path)
  local home_path = vim.fn.fnamemodify(path, ":~")
  return session_text:find(path, 1, true)
    or session_text:find(vim.fn.fnameescape(path), 1, true)
    or session_text:find(vim.fn.fnameescape(home_path), 1, true)
end
for _, path in ipairs(a_files) do
  assert(serialized(path), "session omitted visible file " .. path)
end
assert(not serialized(hidden_file), "session saved a hidden buffer")
assert(not session_text:find("term://", 1, true), "session saved a terminal task")
assert(not session_text:find("wrap", 1, true), "session saved a window-local wrap preference")
assert(not session_text:find("spell", 1, true), "session saved a window-local spelling preference")

command("lcd", { project_b })
assert(not sessions.save_current(true), "session saved another project's window directory")
command("tcd", { project_a })

local current_buf = api.nvim_get_current_buf()
local current_lines = api.nvim_buf_get_lines(current_buf, 0, -1, false)
api.nvim_buf_set_lines(current_buf, 0, -1, false, { "unsaved edit" })
assert(not sessions.save_current(true), "session saved a modified buffer")
assert(not sessions.restore_current(), "session restored over a modified buffer")
assert(api.nvim_get_current_buf() == current_buf, "modified buffer was replaced during restore")
api.nvim_buf_set_lines(current_buf, 0, -1, false, current_lines)
vim.bo[current_buf].modified = false
api.nvim_set_current_buf(task_buf)
assert(not sessions.save_current(true), "session saved a task buffer")
assert(not sessions.restore_current(), "session restored over an active terminal task")
assert(api.nvim_get_current_buf() == task_buf, "terminal task was replaced during restore")
api.nvim_set_current_buf(current_buf)
vim.fn.jobstop(task_job)
assert(vim.wait(1000, function() return vim.fn.jobwait({ task_job }, 0)[1] ~= -1 end),
  "terminal fixture did not stop")

command("tabonly")
confirm_project({ close = function() end }, { file = project_a })
assert(vim.fn.tabpagenr("$") == 2, "reopening the current project overwrote the saved layout")

local picker_closed = false
confirm_project({
  close = function() picker_closed = true end,
}, { file = project_b })
assert(picker_closed, "project selection did not close the picker")
assert(vim.fn.getcwd(-1, 0) == project_b, "project picker did not change the tab directory")
assert(vim.env.AZITHRO_SESSION_TEST == "inherited", "project switching changed the inherited environment")
assert(vim.fs.normalize(vim.fs.joinpath(vim.fn.getcwd(-1, 0), ".vscode", "launch.json")) == launch_b,
  "project switching selected another project's launch file")
assert(opened_files == project_b, "a project without a session did not open its file picker")

command("edit", { b_file })
api.nvim_exec_autocmds("VimLeavePre", {})
assert(uv.fs_stat(session_b), "VimLeavePre did not save the current project")
local session_b_text = table.concat(vim.fn.readfile(session_b), "\n")
assert(session_b_text:find(vim.fn.fnameescape(vim.fn.fnamemodify(b_file, ":~")), 1, true),
  "mixed-project session omitted the selected project's file")

confirm_project({
  close = function() end,
}, { file = project_a })
assert(vim.fn.getcwd(-1, 0) == project_a, "restored project cwd points at another project")
assert(vim.env.AZITHRO_SESSION_TEST == "inherited", "restoring a project changed the inherited environment")
assert(vim.fs.normalize(vim.fs.joinpath(vim.fn.getcwd(-1, 0), ".vscode", "launch.json")) == launch_a,
  "restored project selected another project's launch file")
assert(vim.fn.tabpagenr("$") == 2, "same-project tabs were not restored")
local restored_names = visible_names()
for _, path in ipairs(a_files) do
  assert(restored_names[path], "session did not restore visible file " .. path)
end

local terminal_task = api.nvim_create_buf(false, true)
local terminal_job = api.nvim_buf_call(terminal_task, function()
  return vim.fn.termopen({ "sh", "-c", "sleep 30" })
end)
assert(terminal_job > 0, "could not start the second terminal fixture")
local previous_buf = api.nvim_get_current_buf()
confirm_project({
  close = function() end,
}, { file = project_b })
assert(vim.fn.getcwd(-1, 0) == project_b, "project picker did not select the requested project")
assert(api.nvim_get_current_buf() == previous_buf, "project picker replaced a live terminal task's window")
assert(opened_files == project_b, "active terminal task did not prevent session restore")
vim.fn.jobstop(terminal_job)
assert(vim.wait(1000, function() return vim.fn.jobwait({ terminal_job }, 0)[1] ~= -1 end),
  "second terminal fixture did not stop")

confirm_project({
  close = function() end,
}, { file = project_b })
assert(vim.fn.getcwd(-1, 0) == project_b, "restoring another project changed the selected cwd")
assert(vim.env.AZITHRO_SESSION_TEST == "inherited", "restoring a project changed the inherited environment")
assert(vim.fs.normalize(vim.fs.joinpath(vim.fn.getcwd(-1, 0), ".vscode", "launch.json")) == launch_b,
  "restored project selected another project's launch file")
assert(vim.fn.tabpagenr("$") == 2, "mixed-project session replaced other project tabs")
local restored_b_names = {}
for _, win in ipairs(api.nvim_tabpage_list_wins(api.nvim_get_current_tabpage())) do
  restored_b_names[api.nvim_buf_get_name(api.nvim_win_get_buf(win))] = true
end
assert(restored_b_names[b_file], "mixed-project session did not restore its file")
for _, path in ipairs(a_files) do
  assert(not restored_b_names[path], "mixed-project session opened another project's file")
end
assert(sessions.restore_current(), "manual project session restore failed")
assert(vim.fn.getcwd(-1, 0) == project_b, "manual restore changed the project cwd")

vim.o.sessionoptions = previous_options
vim.fn.delete(fixture, "rf")
vim.fn.delete(session_a)
vim.fn.delete(session_b)
print("tests/sessions.lua: project sessions, isolation, layout and preference scope passed")
