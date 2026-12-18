local M = {}

local function relevant_plugin_status()
  local names = {
    ["mason-tool-installer.nvim"] = true,
    ["neotest"] = true,
    ["night-owl.nvim"] = true,
    ["nvim-dap"] = true,
    ["nvim-dap-go"] = true,
    ["nvim-dap-ui"] = true,
    ["nvim-dap-virtual-text"] = true,
    ["yukinord.nvim"] = true,
  }
  local status = {}
  for _, plugin in ipairs(require("zpack.api").get_plugins()) do
    if names[plugin.name] then
      table.insert(status, plugin.name .. "=" .. plugin.status)
    end
  end
  table.sort(status)
  print("AZITHRO_ZPACK_STATUS " .. table.concat(status, " "))
end

local function print_loader_profile()
  require("zpack.module_loader").print_profile()
end

function M.first_lsp()
  local started = assert(vim.g.__zpack_start_hrtime, "ZPack startup timestamp is missing")
  local attached = vim.wait(30000, function()
    return vim.g.azithro_profile_lsp_attach_ns ~= nil
  end, 10)
  if not attached then
    error("Timed out waiting for LspAttach")
  end

  local elapsed = (vim.g.azithro_profile_lsp_attach_ns - started) / 1e6
  -- Allow Rustaceanvim's attach callback to finish before checking lazy plugins.
  vim.wait(750, function() return false end, 25)
  print(string.format("AZITHRO_FIRST_LSP_ATTACH_MS=%.1f", elapsed))
  relevant_plugin_status()
  print_loader_profile()
  vim.g.azithro_profile_lsp_ok = true
end

function M.first_test()
  local file = vim.api.nvim_buf_get_name(0)
  assert(file ~= "", "Open a test source file before measuring Neotest")

  local dap_preloaded = package.loaded.dap ~= nil
  print("AZITHRO_TEST_DAP_PRELOADED=" .. tostring(dap_preloaded))
  local started = vim.uv.hrtime()
  local neotest = require("neotest")
  local loaded = vim.uv.hrtime()
  local finished, finished_ns, success, detail = false, nil, nil, nil
  neotest.run.run(file, function(ok, result)
    finished, success, detail = true, ok, result
    finished_ns = vim.uv.hrtime()
  end)
  local completed = vim.wait(120000, function() return finished end, 25)
  if not completed then
    error("Timed out waiting for the first Neotest run")
  end
  vim.wait(250, function() return false end, 25)

  local _, args = neotest.run.get_last_run()
  local adapter = args and args.adapter
  local counts
  local reported = vim.wait(5000, function()
    counts = adapter and neotest.state.status_counts(adapter)
    return counts
      and counts.total > 0
      and counts.running == 0
      and counts.passed + counts.failed + counts.skipped > 0
  end, 25)
  print(string.format("AZITHRO_NEOTEST_SETUP_MS=%.1f", (loaded - started) / 1e6))
  print(string.format(
    "AZITHRO_FIRST_TEST_MS=%.1f callback=%s adapter=%s dap_loaded=%s counts=%s reported=%s detail=%s",
    (finished_ns - started) / 1e6,
    tostring(success),
    tostring(adapter),
    tostring(package.loaded.dap ~= nil),
    vim.inspect(counts),
    tostring(reported),
    vim.inspect(detail)
  ))
  print_loader_profile()
  if not success or not reported or counts.failed > 0 or counts.passed == 0 then
    error("Neotest did not report a passing test run")
  end
  vim.g.azithro_profile_test_ok = true
end

return M
