local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

-- Commit of lazy.nvim pinned in lazy-lock.json (single source of plugin versions), or nil
local function locked_lazy_commit()
	local f = io.open(vim.fn.stdpath("config") .. "/lazy-lock.json", "r")
	if not f then
		return nil
	end
	local ok, lock = pcall(vim.json.decode, f:read("*a"))
	f:close()
	local entry = ok and type(lock) == "table" and lock["lazy.nvim"]
	return type(entry) == "table" and entry.commit or nil
end

if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local commit = locked_lazy_commit()
	-- Bootstrap at the locked commit so a fresh machine matches lazy-lock.json;
	-- fall back to the stable branch when the lockfile has no entry
	local out = vim.fn.system(
		commit and { "git", "clone", "--filter=blob:none", "--no-checkout", lazyrepo, lazypath }
			or { "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath }
	)
	if vim.v.shell_error == 0 and commit then
		out = vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", commit })
	end
	if vim.v.shell_error ~= 0 then
		-- Remove the partial clone so the next start bootstraps again
		vim.fn.delete(lazypath, "rf")
		vim.api.nvim_echo({
			{ "Failed to install lazy.nvim" .. (commit and (" at " .. commit) or "") .. ":\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		-- Headless runs (make dot_config) have no one to press a key: exit 1 at once
		if #vim.api.nvim_list_uis() > 0 then
			vim.fn.getchar()
		end
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim
require("lazy").setup({
	-- plugins.lsp is loaded directly by init.lua; import only lazy.nvim specs.
	{ import = "plugins.editor" },
	{ import = "plugins.format" },
	{ import = "plugins.nav" },
	{ import = "plugins.ui" },
}, {
	git = {
		-- Disable partial clone: blob:none defers blob fetch to checkout,
		-- which can exceed the 120s default timeout on slow links (snacks.nvim case).
		filter = false,
		timeout = 1200,
	},
})
