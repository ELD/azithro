local M = {}

local function run(cmd)
  local root = vim.fs.root(0, "go.mod")
  if not root then return vim.notify("No go.mod above this buffer", vim.log.levels.WARN) end
  if cmd[1] == "golangci-lint" then
    local config = vim.fs.find({
      ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json",
    }, { path = root, upward = true, type = "file" })[1]
    if not config then return vim.notify("No golangci-lint configuration above go.mod") end
    vim.list_extend(cmd, { "--config", config })
  end
  if vim.fn.executable(cmd[1]) == 0 then
    return vim.notify("Missing executable: " .. cmd[1], vim.log.levels.WARN)
  end
  Snacks.terminal.open(cmd, { cwd = root, interactive = false })
end

function M.attach(buf)
  local function map(key, desc, action)
    local lhs = "<leader>G" .. key
    vim.keymap.set("n", lhs, action, { buffer = buf, desc = desc })
    local undo = vim.b[buf].undo_ftplugin
    vim.b[buf].undo_ftplugin = (undo and undo .. "| " or "") .. "silent! nunmap <buffer> " .. lhs
  end
  map("t", "Go mod tidy", function() run({ "go", "mod", "tidy" }) end)
  map("g", "Go generate module", function() run({ "go", "generate", "./..." }) end)
  map("c", "Go test coverage", function() run({ "go", "test", "-cover", "./..." }) end)
  map("l", "Run golangci-lint", function() run({ "golangci-lint", "run", "./..." }) end)
  if vim.bo[buf].filetype ~= "go" then return end
  map("f", "Fill Go struct", function()
    vim.lsp.buf.code_action({ context = { only = { "refactor.rewrite.fillStruct" } }, apply = true })
  end)
  map("e", "Insert Go error check below",
    [[o<Cmd>lua vim.snippet.expand("if ${1:err} != nil {\n\treturn ${2:err}\n}$0")<CR>]])
  map("j", "Append JSON struct tag",
    [[A<Cmd>lua vim.snippet.expand(' `json:"${1:name}"`$0')<CR>]])
end

return M
