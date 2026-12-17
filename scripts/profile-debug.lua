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

  local first_select = true
  vim.ui.select = function(items, _, callback)
    if first_select then
      first_select = false
      assert(items and items[1], "Rustaceanvim returned no debuggable targets")
      local dap = require("dap")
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
  local stopped = vim.wait(120000, function()
    return vim.g.azithro_profile_debug_stopped_ns ~= nil
  end, 25)
  local elapsed = stopped and (vim.g.azithro_profile_debug_stopped_ns - started) / 1e6 or nil
  print(string.format(
    "AZITHRO_FIRST_DEBUG_MS=%s stopped=%s reason=%s",
    elapsed and string.format("%.1f", elapsed) or "timeout",
    tostring(stopped),
    tostring(vim.g.azithro_profile_debug_reason)
  ))
  assert(stopped and vim.g.azithro_profile_debug_reason == "breakpoint", "DAP did not stop at the breakpoint")

  local dap = require("dap")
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

  require("zpack.module_loader").print_profile()
  vim.g.azithro_profile_debug_ok = true
end

return M
