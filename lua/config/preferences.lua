local api = vim.api
local M = {}

local background = vim.fs.joinpath(vim.fn.stdpath("state"), "azithro-background")

function M.restore_background()
  if vim.fn.filereadable(background) == 0 then return end
  local ok, lines = pcall(vim.fn.readfile, background, "", 1)
  if ok and (lines[1] == "light" or lines[1] == "dark") then
    vim.o.background = lines[1]
  end
end

local function save_background(dark)
  vim.o.background = dark and "dark" or "light"
  local ok, result = pcall(function()
    vim.fn.mkdir(vim.fn.stdpath("state"), "p")
    return vim.fn.writefile({ vim.o.background }, background)
  end)
  if not ok or result ~= 0 then
    vim.notify("Could not save background to " .. background, vim.log.levels.WARN)
  end
end

local function windows(fn)
  for _, win in ipairs(api.nvim_list_wins()) do
    if api.nvim_win_get_config(win).relative == "" then api.nvim_win_call(win, fn) end
  end
end

function M.setup_toggles()
  local group = api.nvim_create_augroup("azithro_preferences", { clear = true })
  Snacks.toggle({
    id = "background", name = "Dark background (saved)",
    get = function() return vim.o.background == "dark" end,
    set = save_background,
  }):map("<leader>ub")

  Snacks.toggle.option("spell", { name = "Spelling (window)" }):map("<leader>us")
  Snacks.toggle.option("wrap", { name = "Wrap (window)" }):map("<leader>uw")
  Snacks.toggle({
    name = "Wrap new files (session default)",
    get = function() return vim.go.wrap end,
    -- Each window has its own default for buffers it hasn't displayed yet.
    set = function(state) windows(function() vim.go.wrap = state end) end,
  }):map("<leader>uW")

  Snacks.toggle.inlay_hints({ name = "Inlay hints (buffer)" }):map("<leader>uh")
  local hints = true
  Snacks.toggle({
    name = "Inlay hints for new buffers (session default)",
    get = function() return hints end,
    set = function(state) hints = state end,
  }):map("<leader>uH")
  -- Native global disable also blocks explicit buffer enables. Seed new
  -- buffers instead, ignoring BufNew on rename and subsequent client events.
  for _, buf in ipairs(api.nvim_list_bufs()) do vim.b[buf].azithro_hints_initialized = true end
  api.nvim_create_autocmd({ "BufNew", "BufAdd" }, {
    group = group,
    callback = function(ev)
      if vim.b[ev.buf].azithro_hints_initialized then return end
      vim.b[ev.buf].azithro_hints_initialized = true
      if not hints then vim.lsp.inlay_hint.enable(false, { bufnr = ev.buf }) end
    end,
  })

  local relative = vim.go.relativenumber
  local applied
  local function apply_relative()
    if not applied or vim.bo.buftype ~= "" or not vim.wo.number then return end
    local view = api.nvim_get_current_win() .. ":" .. api.nvim_get_current_buf()
    if applied[view] then return end
    vim.opt_local.relativenumber = relative
    applied[view] = true
  end
  -- A hidden buffer can bring back an older window-local value. Apply each
  -- session change once per view, so later :setlocal choices survive revisits.
  api.nvim_create_autocmd("BufWinEnter", { group = group, callback = apply_relative })
  Snacks.toggle({
    id = "relativenumber", name = "Relative numbers (session)",
    get = function() return relative end,
    set = function(state)
      relative = state
      applied = {}
      windows(function()
        vim.go.relativenumber = state
        apply_relative()
      end)
    end,
  }):map("<leader>uL")
  Snacks.toggle({
    id = "line_number", name = "Line numbers (window)",
    get = function() return vim.wo.number or vim.wo.relativenumber end,
    set = function(state)
      vim.opt_local.number = state
      vim.opt_local.relativenumber = state and relative
    end,
  }):map("<leader>ul")

  -- Global diagnostic.enable() clears all buffer filters. Restore exclusions
  -- explicitly, and don't infer the session switch from a filtered buffer.
  local diagnostics = true
  -- :bdelete clears b: variables but Neovim can reuse the buffer number
  -- with its old diagnostic filter. A rename can also delete and re-add it.
  api.nvim_create_autocmd({ "BufDelete", "BufAdd" }, {
    group = group,
    callback = function(ev)
      if diagnostics and vim.b[ev.buf].azithro_diagnostics_disabled then
        vim.diagnostic.enable(ev.event == "BufDelete", { bufnr = ev.buf })
      end
    end,
  })
  Snacks.toggle({
    id = "diagnostics", name = "Diagnostics (session)",
    get = function() return diagnostics end,
    set = function(state)
      diagnostics = state
      vim.diagnostic.enable(state)
      if state then
        for _, buf in ipairs(api.nvim_list_bufs()) do
          if vim.b[buf].azithro_diagnostics_disabled then vim.diagnostic.enable(false, { bufnr = buf }) end
        end
      end
    end,
  }):map("<leader>ud")
  Snacks.toggle({
    name = "Diagnostics (buffer preference)",
    get = function() return not vim.b.azithro_diagnostics_disabled end,
    set = function(state)
      vim.b.azithro_diagnostics_disabled = not state
      if diagnostics then vim.diagnostic.enable(state, { bufnr = 0 }) end
    end,
  }):map("<leader>ux")
  local indent = Snacks.toggle.indent()
  indent.opts.name = "Indent guides (session)"
  indent:map("<leader>ug")
end

return M
