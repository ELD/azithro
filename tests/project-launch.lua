-- Offline checks: examples are data, with no project-local Lua or task executor.
local expected = { go = "go", rust = "codelldb", typescript = "pwa-node" }
for language, adapter in pairs(expected) do
  local file = assert(io.open("docs/launch/" .. language .. ".json", "r"))
  local contents = file:read("*a")
  file:close()
  local data = vim.json.decode(contents)
  assert(data.version == "0.2.0")
  assert(vim.islist(data.configurations) and #data.configurations >= 2)
  local names, requests = {}, {}
  for _, config in ipairs(data.configurations) do
    assert(type(config.name) == "string" and not names[config.name])
    names[config.name] = true
    assert(config.type == adapter, "example must use a registered adapter")
    assert(config.request == "launch" or config.request == "attach")
    requests[config.request] = true
    assert(config.cwd:find("${workspaceFolder}", 1, true) == 1)
    assert(config.preLaunchTask == nil and config.postDebugTask == nil and config.cargo == nil,
      "example must not rely on VS Code task/build extensions")
    if config.request == "launch" then
      assert(config.program:find("${workspaceFolder}/", 1, true) == 1)
      assert(vim.islist(config.args) and config.env.APP_ENV == "development")
    end
    if language == "typescript" then
      assert(config.sourceMaps == true)
      if config.request == "attach" then
        assert(config.address == "127.0.0.1" and config.port == 9229)
      elseif config.runtimeArgs then
        assert(vim.deep_equal(config.runtimeArgs, { "--import", "tsx" }))
      else
        assert(config.program:match("/dist/main%.js$"))
        assert(#config.outFiles == 1)
      end
    end
  end
  assert(requests.launch and requests.attach, "each language needs launch and attach examples")
end
print("tests/project-launch.lua: launch examples passed (no debuggee launched)")
