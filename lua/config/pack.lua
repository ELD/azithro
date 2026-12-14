local uv = vim.uv

local M = {}
local configured_path

local source_file = vim.fs.abspath(debug.getinfo(1, "S").source:sub(2))
local bundled_lock = vim.fs.normalize(vim.fs.joinpath(vim.fs.dirname(source_file), "..", "..", "nvim-pack-lock.json"))

local function fail(message)
	error("config.pack: " .. message, 0)
end

local function absolute_path(path, label)
	if type(path) ~= "string" or path == "" or path:find("%z") or path:sub(1, 1) ~= "/" then
		fail((label or "path") .. " must be an absolute filename")
	end
	local normalized = vim.fs.normalize(path)
	if normalized == "/" or vim.fs.basename(normalized) == "" or vim.fs.basename(normalized) == "." then
		fail((label or "path") .. " must name a file")
	end
	return normalized
end

local function lstat(path)
	local stat, err, code = uv.fs_lstat(path)
	if not stat and code ~= "ENOENT" then
		fail("cannot inspect " .. path .. ": " .. tostring(err))
	end
	return stat
end

local function is_store_path(path)
	return path == "/nix/store" or path:sub(1, 11) == "/nix/store/"
		or path == "/gnu/store" or path:sub(1, 11) == "/gnu/store/"
end

local function real_path(path)
	local resolved = uv.fs_realpath(path)
	if resolved then
		return vim.fs.normalize(resolved)
	end
	local parent = uv.fs_realpath(vim.fs.dirname(path))
	if parent then
		return vim.fs.normalize(vim.fs.joinpath(parent, vim.fs.basename(path)))
	end
	return path
end

local function check_target(path)
	path = absolute_path(path)
	if is_store_path(path) or is_store_path(real_path(path)) then
		fail("refusing immutable store target: " .. path)
	end
	local stat = lstat(path)
	if stat then
		if stat.type == "link" then
			fail("refusing symlink target: " .. path)
		elseif stat.type == "directory" then
			fail("refusing directory target: " .. path)
		elseif stat.type ~= "file" then
			fail("refusing non-regular target: " .. path)
		end
	end
	return path, stat
end

local function read_file(path, allow_store_source)
	local stat
	if allow_store_source then
		path = absolute_path(path)
		stat = uv.fs_stat(path)
		if stat and stat.type ~= "file" then
			fail("bundled lock is not a regular file: " .. path)
		end
	else
		path, stat = check_target(path)
	end
	if not stat then
		return nil
	end
	local file, err = io.open(path, "rb")
	if not file then
		fail("cannot open " .. path .. ": " .. tostring(err))
	end
	local data, read_err = file:read("*a")
	local closed, close_err = file:close()
	if not data or #data < stat.size then
		fail("cannot read " .. path .. ": " .. tostring(read_err or "unexpected end of file"))
	end
	if not closed then
		fail("cannot close " .. path .. ": " .. tostring(close_err))
	end
	return data, stat
end

local function object(value)
	return type(value) == "table" and not vim.islist(value)
end

local function valid_string(value, max_length)
	return type(value) == "string" and #value > 0 and #value <= max_length
		and not value:find("[%z\1-\31\127]")
end

local function validate_lock(data, path)
	local ok, decoded = pcall(vim.json.decode, data)
	if not ok then
		fail("invalid JSON in " .. path .. ": " .. tostring(decoded))
	end
	if not object(decoded) or not object(decoded.plugins) then
		fail("invalid lock in " .. path .. ": expected a JSON object with a plugins object")
	end
	for name, plugin in pairs(decoded.plugins) do
		if not valid_string(name, 255) or name == "." or name == ".." or name:find("[/\\]") then
			fail("invalid plugin name in " .. path)
		end
		if not object(plugin) then
			fail("invalid plugin entry " .. name .. " in " .. path .. ": expected an object")
		end
		if not valid_string(plugin.rev, 256) or plugin.rev:find("%s") or not valid_string(plugin.src, 4096) then
			fail("invalid plugin entry " .. name .. " in " .. path .. ": rev and src must be non-empty strings")
		end
		if plugin.name ~= nil and plugin.name ~= name then
			fail("invalid plugin entry " .. name .. " in " .. path .. ": name must match its key")
		end
	end
end

local function validated_file(path, required, allow_store_source)
	local data = read_file(path, allow_store_source)
	if data then
		validate_lock(data, path)
	elseif required then
		fail("lockfile does not exist: " .. path)
	end
	return data
end

local function same_stat(a, b)
	for _, key in ipairs({ "dev", "ino", "mode", "size", "mtime", "ctime" }) do
		if not vim.deep_equal(a[key], b[key]) then
			return false
		end
	end
	return true
end

local function file_snapshot(path)
	local data, before = read_file(path)
	if not before then
		return nil
	end
	local _, after = check_target(path)
	if not after or not same_stat(before, after) then
		fail("lockfile changed while being inspected: " .. path)
	end
	return { data = data, stat = after }
end

local function same_snapshot(a, b)
	if not a or not b then
		return a == b
	end
	return a.data == b.data and same_stat(a.stat, b.stat)
end

local function ensure_parent(path)
	local parent = vim.fs.dirname(path)
	local stat = lstat(parent)
	if not stat then
		vim.fn.mkdir(parent, "p")
		stat = lstat(parent)
	end
	if not stat or stat.type ~= "directory" then
		fail("parent is not a directory: " .. parent)
	end
	return parent
end

local function atomic_write(path, data, expected_snapshot)
	path = check_target(path)
	local dir = ensure_parent(path)
	local fd, temp = uv.fs_mkstemp(vim.fs.joinpath(dir, ".azithro-tmp-XXXXXX"))
	if not fd then
		fail("cannot create temporary lockfile beside " .. path .. ": " .. tostring(temp))
	end

	local ok, err = pcall(function()
		local offset = 0
		while offset < #data do
			local written, write_err = uv.fs_write(fd, data:sub(offset + 1), offset)
			if not written or written <= 0 then
				fail("cannot write temporary lockfile for " .. path .. ": " .. tostring(write_err or "short write"))
			end
			offset = offset + written
		end
		pcall(uv.fs_fsync, fd)
		local closed, close_err = uv.fs_close(fd)
		fd = nil
		if not closed then
			fail("cannot close temporary lockfile for " .. path .. ": " .. tostring(close_err))
		end

		-- Rename is atomic, but cannot compare-and-swap against other native writers.
		if not same_snapshot(file_snapshot(path), expected_snapshot) then
			fail("lockfile changed during operation; refusing to overwrite: " .. path)
		end
		if expected_snapshot then
			local renamed, rename_err = uv.fs_rename(temp, path)
			if not renamed then
				fail("cannot atomically replace " .. path .. ": " .. tostring(rename_err))
			end
			temp = nil
		else
			-- Linking a new file fails rather than overwriting an intervening creator.
			local linked, link_err, code = uv.fs_link(temp, path)
			if code == "EEXIST" then
				fail("lockfile appeared during operation; refusing to overwrite: " .. path)
			elseif not linked then
				fail("cannot exclusively install " .. path .. ": " .. tostring(link_err))
			end
		end
	end)
	if fd then
		pcall(uv.fs_close, fd)
	end
	if temp then
		pcall(uv.fs_unlink, temp)
	end
	if not ok then
		error(err, 0)
	end
end

local function install_commands()
	vim.api.nvim_create_user_command("AzithroLockExport", function(opts)
		local ok, err = pcall(M.export, opts.fargs[1], opts.bang)
		if ok then
			vim.notify("Azithro lock exported to " .. opts.fargs[1], vim.log.levels.INFO)
		else
			vim.notify(tostring(err), vim.log.levels.ERROR)
		end
	end, { nargs = 1, bang = true, complete = "file", force = true, desc = "Export the active vim.pack lockfile" })
	vim.api.nvim_create_user_command("AzithroLockRefresh", function(opts)
		local ok, err = pcall(M.refresh, opts.bang)
		if not ok then
			vim.notify(tostring(err), vim.log.levels.ERROR)
		end
	end, { nargs = 0, bang = true, force = true, desc = "Refresh the active vim.pack lockfile from the bundled lock" })
end

--- Configure Neovim's native vim.pack lockfile before any vim.pack call.
--- `opts.path`, when supplied, must be an absolute override path.
function M.setup(opts)
	opts = opts or {}
	if type(opts) ~= "table" then
		fail("setup expects an options table")
	end
	if vim.fn.exists("+packlockfile") ~= 1 then
		fail("Neovim lacks 'packlockfile' support; use a compatible pinned nightly (Neovim 0.13+)")
	end
	local override = opts.path
	if override == nil then
		override = vim.env.AZITHRO_PACK_LOCK
	end
	local using_override = override ~= nil and override ~= ""
	local target
	if using_override then
		target = absolute_path(override, "override path")
	else
		target = absolute_path(vim.fs.joinpath(vim.fn.stdpath("config"), "nvim-pack-lock.json"), "config lockfile")
		if is_store_path(target) or is_store_path(real_path(target)) then
			fail("default config lockfile is in an immutable store; set AZITHRO_PACK_LOCK to an absolute writable lockfile path")
		end
	end
	check_target(target)

	local bundled_data = validated_file(bundled_lock, true, true)
	-- Validate both paths, but only seed an absent override.
	local existing = validated_file(target, false)
	if using_override and not existing then
		atomic_write(target, bundled_data, nil)
	end
	vim.o.packlockfile = target
	configured_path = target
	install_commands()
	return target
end

local function replace_lock(target, data, force, conflict)
	local snapshot = file_snapshot(target)
	if snapshot then
		validate_lock(snapshot.data, target)
		if snapshot.data == data then
			return false
		end
		if not force then
			fail(conflict)
		end
	end
	atomic_write(target, data, snapshot)
	return true
end

--- Copy the active lockfile to an explicit absolute checkout filename.
function M.export(path, force)
	if not configured_path then
		fail("call setup() before export()")
	end
	local target = check_target(absolute_path(path, "export target"))
	local source_data = validated_file(configured_path, true)
	if real_path(target) == real_path(configured_path) then
		return true, "source and target are the same file"
	end
	local changed = replace_lock(target, source_data, force,
		"export target already exists with different contents; use :AzithroLockExport! to replace it")
	if not changed then
		return true, "target is already current"
	end
	return true
end

--- Replace the active lockfile with the bundled lock. Existing changed files need force.
function M.refresh(force)
	if not configured_path then
		fail("call setup() before refresh()")
	end
	local bundled_data = validated_file(bundled_lock, true, true)
	local target = check_target(configured_path)
	if real_path(target) == real_path(bundled_lock) then
		return true, "active lock is the bundled lock"
	end
	local changed = replace_lock(target, bundled_data, force,
		"active lock differs from the bundled lock; use :AzithroLockRefresh! to replace it")
	if not changed then
		return true, "active lock is already current"
	end
	vim.notify("Lock refreshed. RESTART Neovim before running :ZPack restore; vim.pack caches lock data at first use.", vim.log.levels.WARN)
	return true
end

return M
