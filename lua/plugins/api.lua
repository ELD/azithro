local filetypes = { "http", "rest" }

local function request(lhs, action, desc)
  return { lhs, function() require("kulala")[action]() end, desc = desc, ft = filetypes }
end

local function websocket_terminal(command)
  if vim.fn.executable(command) ~= 1 then
    vim.notify("Install " .. command .. " on PATH to use this WebSocket shortcut.", vim.log.levels.WARN)
    return
  end

  vim.ui.input({ prompt = command .. " URL: ", default = "ws://localhost:3000" }, function(url)
    if not url or url == "" then
      return
    end

    Snacks.terminal({ command, url }, {
      interactive = true,
      win = { position = "bottom", height = 0.35 },
    })
  end)
end

return {
  "mistweaverco/kulala.nvim",
  ft = filetypes,
  opts = {
    global_keymaps = false,
    ui = { display_mode = "split", split_direction = "vertical" },
  },
  keys = {
    request("<leader>ar", "run", "API Run Request"),
    request("<leader>aa", "run_all", "API Run All"),
    request("<leader>ap", "jump_prev", "API Previous Request"),
    request("<leader>an", "jump_next", "API Next Request"),
    request("<leader>as", "show_stats", "API Show Stats"),
    request("<leader>at", "toggle_view", "API Toggle View"),
    request("<leader>ac", "copy", "API Copy Request"),
    { "<leader>aw", function() websocket_terminal("websocat") end, desc = "API WebSocket websocat" },
    { "<leader>aW", function() websocket_terminal("wscat") end, desc = "API WebSocket wscat" },
  },
}
