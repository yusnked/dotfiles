-- require('lazy')
-- require('snacks')

---@type LazySpec[]
return {
    {
        'folke/snacks.nvim',
        priority = 1000,
        lazy = false,
        ---@type snacks.Config
        opts = {
            indent = {},
            notifier = {},
        },
        keys = {
            { '<leader><space>', function() Snacks.picker.smart() end, desc = 'Smart Find Files' },
            { '<leader>N', function() Snacks.picker.notifications() end, desc = 'Notification History' },
            { '<leader>,', function() Snacks.picker.buffers() end, desc = 'Buffers' },
            { '<leader>/', function() Snacks.picker.grep() end, desc = 'Grep' },
            { '<leader>:', function() Snacks.picker.command_history() end, desc = 'Command History' },
            { '<leader>;', function() Snacks.picker() end, desc = 'Snacks all pickers' },
        },
        init = function()
            -- picker の設定一式はキー操作か vim.ui.select の初回呼び出しまで読まない.
            vim.api.nvim_create_autocmd('UIEnter', {
                group = vim.api.nvim_create_augroup('plugins.snacks.select'),
                once = true,
                callback = function()
                    ---@diagnostic disable-next-line: duplicate-set-field
                    vim.ui.select = function(...) return Snacks.picker.select(...) end
                end,
            })
        end,
    },
}
