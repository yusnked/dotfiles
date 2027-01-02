-- require('oil')

local M = {}

---@type oil.setupOpts
M.opts = { win_options = { signcolumn = 'yes:2' } }

---@param load fun()
---@param ctx vim.api.keyset.create_autocmd.callback_args
function M.open_directory(load, ctx)
    local win = vim.api.nvim_get_current_win()
    vim.schedule(function()
        if vim.api.nvim_get_current_win() ~= win or vim.api.nvim_get_current_buf() ~= ctx.buf then return end

        load()
        require('oil').open(ctx.match)
    end)
end

---@param map plugins.Keymap
---@param plugin LazyPlugin
---@param opts oil.setupOpts
function M.config(map, plugin, opts)
    require('plugins.util').clear(plugin)
    local oil = require('oil')
    oil.setup(opts)
    map('n', '-', function() oil.open() end)

    -- oil.nvim がロードされた後にロードする必要がある.
    require('lazy').load { plugins = { 'oil-git-status.nvim' } }
end

return M
