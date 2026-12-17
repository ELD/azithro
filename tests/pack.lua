local pack = require("config.pack")
local uv = vim.uv
local root = vim.fn.tempname()
local active = root .. "/state/lock.json"
local target = root .. "/export/lock.json"

local function read(path)
  return table.concat(vim.fn.readfile(path, "b"), "\n")
end

local function write(path, data)
  assert(vim.fn.writefile({ data }, path, "b") == 0)
end

local function rejects(reason, fn, ...)
  local ok, err = pcall(fn, ...)
  assert(not ok and tostring(err):find(reason, 1, true), tostring(err or "unexpected success"))
end

local bundle = read("nvim-pack-lock.json")
local edited = '{"plugins":{"example":{"src":"https://example.org/plugin","rev":"abc"}}}'
local other = '{"plugins":{}}'
vim.env.AZITHRO_PACK_LOCK = active
pack.setup()
assert(vim.o.packlockfile == active and read(active) == bundle)
write(active, edited)
pack.setup()
assert(read(active) == edited, "startup replaced an existing lock")

pack.export(target)
assert(read(target) == edited)
write(target, other)
rejects("Export!", pack.export, target)
assert(read(target) == other)

-- Even forced exports must leave the old file intact on failure.
local write_bytes = uv.fs_write
uv.fs_write = function() return nil, "disk full" end
rejects("disk full", pack.export, target, true)
uv.fs_write = write_bytes
assert(read(target) == other)
assert(vim.deep_equal(vim.fn.readdir(root .. "/export"), { "lock.json" }), "temporary file leaked")

-- Another process edits the destination while the replacement is being written.
local concurrent = '{"plugins":{"other":{"src":"https://example.org/other","rev":"def"}}}'
uv.fs_write = function(...)
  write(target, concurrent)
  return write_bytes(...)
end
rejects("changed during operation", pack.export, target, true)
uv.fs_write = write_bytes
assert(read(target) == concurrent, "export clobbered a concurrent edit")

-- Another process creates a missing lock just before installation.
local link = uv.fs_link
local race = root .. "/race.json"
uv.fs_link = function(src, dst)
  write(dst, other)
  return link(src, dst)
end
rejects("appeared during operation", pack.setup, { path = race })
uv.fs_link = link
assert(read(race) == other)

for _, invalid in ipairs({ "{", '{"plugins":[]}', '{"plugins":{"bad/name":{"src":"x","rev":"y"}}}' }) do
  write(target, invalid)
  rejects("invalid", pack.setup, { path = target })
  rejects("invalid", pack.export, target, true)
  assert(read(target) == invalid)
end
assert(uv.fs_symlink(active, root .. "/link"))
rejects("symlink", pack.export, root .. "/link", true)
rejects("directory", pack.export, root, true)
rejects("store", pack.export, "/nix/store/azithro-lock.json")

write(target, other)
pack.export(target, true)
rejects("Refresh!", pack.refresh)
assert(read(active) == edited)
vim.notify = function(message) assert(message:find("RESTART", 1, true)) end
pack.refresh(true)
assert(read(active) == bundle and read(target) == edited)
assert(read("nvim-pack-lock.json") == bundle)
