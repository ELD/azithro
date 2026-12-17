local function picker(lhs, source, desc)
  return { lhs, function() Snacks.picker[source]() end, desc = desc }
end

local function haskell(key, action, desc)
  return {
    "<leader>H" .. key,
    function() require("config.haskell_terminal").run(action) end,
    ft = { "haskell", "lhaskell", "cabal", "cabalproject" },
    desc = desc,
  }
end

local function github_picker(lhs, source, desc, opts)
  return { lhs, function()
    if vim.fn.executable("gh") ~= 1 then
      vim.notify("Install GitHub CLI (gh) on PATH, then run gh auth login.", vim.log.levels.WARN)
      return
    end
    Snacks.picker[source](opts)
  end, desc = desc }
end

local function show_zpack_plugins()
  local ok, api = pcall(require, "zpack.api")
  if not ok then
    return vim.notify("zpack is not available", vim.log.levels.WARN)
  end

  local items = vim.tbl_map(function(plugin)
    return {
      text = plugin.name .. "  " .. plugin.status,
      name = plugin.name,
    }
  end, api.get_plugins())

  Snacks.picker({
    title = "Plugins",
    items = items,
    format = "text",
    confirm = function(picker, item)
      if item then
        picker:close()
        vim.cmd("ZPack load " .. item.name)
      end
    end,
  })
end

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  ---@type snacks.Config
  opts = {
    bigfile = { enabled = true },
    dashboard = {
      enabled = true,
      width = 64,
      preset = {
        header = [[
 █████╗ ███████╗██╗████████╗██╗  ██╗██████╗  ██████╗ 
██╔══██╗╚══███╔╝██║╚══██╔══╝██║  ██║██╔══██╗██╔═══██╗
███████║  ███╔╝ ██║   ██║   ███████║██████╔╝██║   ██║
██╔══██║ ███╔╝  ██║   ██║   ██╔══██║██╔══██╗██║   ██║
██║  ██║███████╗██║   ██║   ██║  ██║██║  ██║╚██████╔╝
╚═╝  ╚═╝╚══════╝╚═╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ ]],
        keys = {
          { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
          { icon = " ", key = "g", desc = "Grep Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
          { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
          { icon = " ", key = "p", desc = "Projects", action = ":lua Snacks.picker.projects()" },
          { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', { cwd = vim.fn.stdpath('config') })" },
          { icon = " ", key = "s", desc = "Git Status", action = ":lua Snacks.picker.git_status()" },
          { icon = " ", key = "t", desc = "Terminal", action = ":lua Snacks.terminal()" },
          { icon = "󰒲 ", key = "m", desc = "Mason", action = ":Mason" },
          { icon = "󰒲 ", key = "l", desc = "Plugins", action = show_zpack_plugins },
          { icon = " ", key = "q", desc = "Quit", action = ":qa" },
        },
      },
      sections = {
        { section = "header", padding = 1 },
        { text = "A small Neovim distro for Rust, Go, TypeScript, APIs, and debugging.", align = "center", padding = 1 },
        { section = "keys", gap = 1, padding = 1 },
        { icon = " ", title = "Projects", section = "projects", limit = 4, padding = 1 },
        { icon = " ", title = "Recent", section = "recent_files", limit = 5, padding = 1 },
        { section = "startup" },
      },
    },
    explorer = { enabled = true },
    indent = { enabled = true },
    input = { enabled = true },
    notifier = { enabled = true },
    picker = {
      enabled = true,
      layout = { preset = "sidebar", position = "right" },
      sources = {
        projects = {
          confirm = function(picker, item)
            require("config.sessions").open_project(picker, item)
          end,
        },
      },
    },
    quickfile = { enabled = true },
    scope = { enabled = true },
    scroll = { enabled = true },
    statuscolumn = { enabled = true },
    words = { enabled = true },
  },
  keys = {
    haskell("b", "build", "Cabal build"),
    haskell("t", "test", "Cabal test"),
    haskell("i", "repl", "Open GHCi"),
    haskell("r", "reload", "Reload GHCi"),
    haskell("q", "quit", "Quit GHCi"),
    haskell("v", "versions", "Show HLS and project GHC versions"),

    picker("<leader><space>", "smart", "Smart Find Files"),
    picker("<leader>,", "buffers", "Buffers"),
    picker("<leader>/", "grep", "Grep"),
    picker("<leader>:", "command_history", "Command History"),
    { "<leader>e", function() Snacks.explorer({ layout = { layout = { position = "right" } } }) end, desc = "File Explorer" },

    picker("<leader>fb", "buffers", "Buffers"),
    { "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Find Config File" },
    picker("<leader>ff", "files", "Find Files"),
    picker("<leader>fg", "git_files", "Find Git Files"),
    picker("<leader>fp", "projects", "Projects"),
    picker("<leader>fr", "recent", "Recent"),

    picker("<leader>gb", "git_branches", "Git Branches"),
    picker("<leader>gl", "git_log", "Git Log"),
    picker("<leader>gL", "git_log_line", "Git Log Line"),
    picker("<leader>gs", "git_status", "Git Status"),
    picker("<leader>gS", "git_stash", "Git Stash"),
    picker("<leader>gd", "git_diff", "Git Diff (Hunks)"),
    picker("<leader>gf", "git_log_file", "Git Log File"),
    github_picker("<leader>gi", "gh_issue", "GitHub Issues (open)"),
    github_picker("<leader>gI", "gh_issue", "GitHub Issues (all)", { state = "all" }),
    github_picker("<leader>gp", "gh_pr", "GitHub Pull Requests (open)"),
    github_picker("<leader>gP", "gh_pr", "GitHub Pull Requests (all)", { state = "all" }),

    picker("<leader>sB", "grep_buffers", "Grep Open Buffers"),
    picker("<leader>sg", "grep", "Grep"),
    { "<leader>sw", function() Snacks.picker.grep_word() end, desc = "Visual selection or word", mode = { "n", "x" } },
    picker('<leader>s"', "registers", "Registers"),
    picker("<leader>s/", "search_history", "Search History"),
    picker("<leader>sa", "autocmds", "Autocmds"),
    picker("<leader>sb", "lines", "Buffer Lines"),
    picker("<leader>sc", "command_history", "Command History"),
    picker("<leader>sC", "commands", "Commands"),
    picker("<leader>sd", "diagnostics", "Diagnostics"),
    picker("<leader>sD", "diagnostics_buffer", "Buffer Diagnostics"),
    picker("<leader>sh", "help", "Help Pages"),
    picker("<leader>sH", "highlights", "Highlights"),
    picker("<leader>si", "icons", "Icons"),
    picker("<leader>sj", "jumps", "Jumps"),
    picker("<leader>sk", "keymaps", "Keymaps"),
    picker("<leader>sl", "loclist", "Location List"),
    picker("<leader>sm", "marks", "Marks"),
    picker("<leader>sM", "man", "Man Pages"),
    { "<leader>sp", show_zpack_plugins, desc = "Plugins" },
    picker("<leader>sq", "qflist", "Quickfix List"),
    picker("<leader>sR", "resume", "Resume"),
    picker("<leader>su", "undo", "Undo History"),
    picker("<leader>uC", "colorschemes", "Colorschemes"),

    { "<leader>z",  function() Snacks.zen() end, desc = "Toggle Zen Mode" },
    { "<leader>Z",  function() Snacks.zen.zoom() end, desc = "Toggle Zoom" },
    { "<leader>.",  function() Snacks.scratch() end, desc = "Toggle Scratch Buffer" },
    { "<leader>S",  function() Snacks.scratch.select() end, desc = "Select Scratch Buffer" },
    { "<leader>n",  function() Snacks.notifier.show_history() end, desc = "Notification History" },
    { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete Buffer" },
    { "<leader>cR", function() Snacks.rename.rename_file() end, desc = "Rename File" },
    { "<leader>gB", function() Snacks.gitbrowse() end, desc = "Git Browse", mode = { "n", "v" } },
    { "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
    { "<leader>un", function() Snacks.notifier.hide() end, desc = "Dismiss All Notifications" },
    { "<c-/>",      function() Snacks.terminal() end, desc = "Toggle Terminal" },
    { "<c-_>",      function() Snacks.terminal() end, desc = "which_key_ignore" },
    {
      "<leader>N",
      desc = "Neovim News",
      function()
        Snacks.win({
          file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
          width = 0.6,
          height = 0.6,
          wo = {
            spell = false,
            wrap = false,
            signcolumn = "yes",
            statuscolumn = " ",
            conceallevel = 3,
          },
        })
      end,
    }
  },
  init = function()
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = vim.api.nvim_create_augroup("azithro_project_sessions", { clear = true }),
      callback = function() require("config.sessions").save_current(true) end,
    })
    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      callback = function()
        _G.dd = function(...) Snacks.debug.inspect(...) end
        _G.bt = function() Snacks.debug.backtrace() end
        vim._print = function(_, ...) dd(...) end

        require("config.preferences").setup_toggles()
        Snacks.toggle.option("conceallevel", { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 }):map("<leader>uc")
        Snacks.toggle.treesitter():map("<leader>uT")
        Snacks.toggle.dim():map("<leader>uD")
      end,
    })
  end,
}
