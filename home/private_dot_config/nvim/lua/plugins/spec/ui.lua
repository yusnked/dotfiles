-- require('lazy')

---@type LazySpec[]
return {
    {
        'nvim-lualine/lualine.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
        event = 'VeryLazy',
        init = function()
            -- 起動時のちらつきを抑える.
            vim.o.laststatus = 0
            vim.o.showtabline = 2
            vim.o.tabline = ' '
            vim.o.winbar = ' '
        end,
        config = function() require('plugins.config.lualine').config() end,
    },
    {
        'folke/which-key.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
        event = 'VeryLazy',
        keys = {
            { '<leader>?', function() require('which-key').show() end, mode = { 'n', 'x' }, desc = 'Show keymaps' },
        },
        main = 'which-key',
        ---@type wk.Opts
        opts = {
            delay = function(ctx)
                return ctx.plugin and 0 or 500
            end,
            -- which-key のキー入力待ちにより, 後続の ModeChanged autocmd の実行が阻害されることがある.
            -- Visual モードでは自動トリガーを無効にし, 特定のプレフィックス入力時のみ起動することで,
            -- Visual モードへの移行時に発生するこの問題を回避する.
            triggers = {
                { '<auto>', mode = 'nso' },
                { '<leader>', mode = 'x' },
                { 'a', mode = 'x' },
                { 'g', mode = 'x' },
                { 'i', mode = 'x' },
            },
        },
    },
}
