local M = {}

function M.run()
  local attached = vim.wait(30000, function()
    return #vim.lsp.get_clients({ bufnr = 0 }) > 0
  end, 25)
  assert(attached, "rust-analyzer did not attach")
  vim.wait(500, function() return false end, 25)

  local key = vim.fn.maparg(" dD", "n")
  assert(key ~= "", "Rust debuggables key is not mapped")
  print("AZITHRO_DEBUG_KEY=" .. key)
  print("AZITHRO_DAP_PRELOAD=" .. tostring(package.loaded.dap ~= nil))

  local workspace = vim.fs.root(vim.api.nvim_buf_get_name(0), "Cargo.toml")
  assert(workspace, "could not find the Rust workspace root")
  vim.cmd("tcd " .. vim.fn.fnameescape(workspace))

  local original_select = vim.ui.select
  local dap
  local first_select = true
  vim.ui.select = function(items, opts, callback)
    if not opts or opts.kind ~= "rust-tools/debuggables" then
      original_select(items, opts, callback)
      return
    end
    if first_select then
      first_select = false
      assert(items and items[1], "Rustaceanvim returned no debuggable targets")
      dap = require("dap")
      assert(dap.adapters.codelldb, "CodeLLDB adapter is unavailable")

      local line = tonumber(vim.env.AZITHRO_PROFILE_BREAKPOINT_LINE) or 23
      vim.api.nvim_win_set_cursor(0, { line, 0 })
      dap.toggle_breakpoint()
      dap.listeners.after.event_stopped.azithro_profile = function(_, body)
        vim.g.azithro_profile_debug_reason = body.reason
        vim.g.azithro_profile_debug_stopped_ns = vim.uv.hrtime()
      end
      dap.listeners.after.event_terminated.azithro_profile = function()
        vim.g.azithro_profile_debug_terminated = true
      end
      dap.listeners.after.event_exited.azithro_profile = function()
        vim.g.azithro_profile_debug_exited = true
      end
      print("AZITHRO_DEBUG_TARGET=" .. tostring(items[1]))
    end
    callback(items[1], 1)
  end

  local started = vim.uv.hrtime()
  vim.api.nvim_feedkeys(
    vim.api.nvim_replace_termcodes(" dD", true, false, true),
    "xt",
    false
  )
  local timeout = tonumber(vim.env.AZITHRO_PROFILE_DEBUG_TIMEOUT_MS) or 120000
  local stopped = vim.wait(timeout, function()
    return vim.g.azithro_profile_debug_stopped_ns ~= nil
  end, 25)
  vim.ui.select = original_select
  local elapsed = stopped and (vim.g.azithro_profile_debug_stopped_ns - started) / 1e6 or nil
  print(string.format(
    "AZITHRO_FIRST_DEBUG_MS=%s stopped=%s reason=%s",
    elapsed and string.format("%.1f", elapsed) or "timeout",
    tostring(stopped),
    tostring(vim.g.azithro_profile_debug_reason)
  ))
  assert(stopped and vim.g.azithro_profile_debug_reason == "breakpoint", "DAP did not stop at the breakpoint")

  local termination_complete = false
  dap.terminate({
    on_done = function()
      termination_complete = true
    end,
  })
  local ended = vim.wait(10000, function()
    return termination_complete or dap.session() == nil
  end, 25)
  print(string.format(
    "AZITHRO_DEBUG_ENDED=%s terminated=%s exited=%s",
    tostring(ended),
    tostring(vim.g.azithro_profile_debug_terminated),
    tostring(vim.g.azithro_profile_debug_exited)
  ))
  if not ended then
    error("DAP session did not end after terminate")
  end

  local generic_items = {}
  local providers = vim.tbl_keys(dap.providers.configs)
  table.sort(providers)
  for _, name in ipairs(providers) do
    vim.list_extend(generic_items, dap.providers.configs[name](0))
  end
  if #generic_items > 1 then
    local picker_items
    local picker_callback
    vim.ui.select = function(items, opts, callback)
      if opts and opts.prompt == "Configuration: " then
        picker_items = items
        picker_callback = callback
      else
        original_select(items, opts, callback)
      end
    end
    dap.continue({ new = true })
    local picker_ready = vim.wait(2000, function() return picker_items ~= nil end, 10)
    vim.ui.select = original_select
    assert(picker_ready, "generic DAP launch selection did not open")
    if picker_callback then picker_callback(nil) end
    generic_items = picker_items
  end

  local generic_names = {}
  for _, config in ipairs(generic_items) do
    table.insert(generic_names, config.name)
  end
  assert(vim.tbl_contains(generic_names, "Launch executable"),
    "generic DAP selection is missing the manual Rust fallback")
  for _, name in ipairs(generic_names) do
    assert(not name:match("^Cargo:"), "Cargo targets leaked into generic DAP selection: " .. name)
  end

  print("AZITHRO_DAP_GENERIC_CONFIGS=" .. table.concat(generic_names, " | "))

  local target = vim.env.AZITHRO_PROFILE_PROJECT_LAUNCH
  local project_launch
  for _, config in ipairs(generic_items) do
    if target and config.request == "launch" and config.name == target then
      project_launch = config
      break
    end
  end
  if target then
    assert(project_launch, "generic DAP selection missed project launch: " .. target)
    vim.g.azithro_project_debug_stopped_ns = nil
    vim.g.azithro_project_debug_reason = nil
    dap.listeners.after.event_stopped.azithro_project_profile = function(_, body)
      vim.g.azithro_project_debug_reason = body.reason
      vim.g.azithro_project_debug_stopped_ns = vim.uv.hrtime()
    end
    dap.run(project_launch)
    local project_stopped = vim.wait(timeout, function()
      return vim.g.azithro_project_debug_stopped_ns ~= nil
    end, 25)
    print(string.format(
      "AZITHRO_PROJECT_LAUNCH_BREAKPOINT=%s reason=%s",
      tostring(project_stopped),
      tostring(vim.g.azithro_project_debug_reason)
    ))
    assert(project_stopped and vim.g.azithro_project_debug_reason == "breakpoint",
      "project launch.json configuration did not hit the source breakpoint")
    local project_termination_complete = false
    dap.terminate({
      on_done = function()
        project_termination_complete = true
      end,
    })
    local project_ended = vim.wait(10000, function()
      return project_termination_complete or dap.session() == nil
    end, 25)
    assert(project_ended, "project launch.json DAP session did not terminate")
    print("AZITHRO_PROJECT_LAUNCH_ENDED=true")
  end

  for _, config in ipairs(dap.configurations.rust) do
    assert(not config.name:match("^Cargo:"), "Cargo targets leaked into the generic picker after debugging")
  end
  require("zpack.module_loader").print_profile()
  vim.g.azithro_profile_debug_ok = true
end

return M
