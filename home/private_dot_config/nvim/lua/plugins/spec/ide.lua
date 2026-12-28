-- require('lazy')
-- require('mason')
-- require('lazydev')

---@type LazySpec[]
return {
    {
        'neovim/nvim-lspconfig',
        init = function(plugin)
            vim.opt.runtimepath:append(plugin.dir)
        end,
    },
    {
        'mason-org/mason.nvim',
        cmd = { 'Mason' },
        init = function()
            -- Mason はフォールバック的に利用するため PATH の末尾に追加する.
            vim.env.PATH = vim.env.PATH .. ':' .. vim.fn.stdpath('data') .. '/mason/bin'

            vim.api.nvim_create_autocmd('User', {
                group = vim.api.nvim_create_augroup('plugins.mason.install'),
                pattern = 'LspRequestInstall',
                callback = function(ctx)
                    ---@type self.lsp.LspRequestInstallData
                    local data = ctx.data

                    require('plugins.config.mason').install_packages(data.lsp_names)
                end,
                desc = 'Install requested LSP packages with Mason',
            })
        end,
        ---@type MasonSettings
        opts = { PATH = 'skip' },
    },
    {
        'folke/lazydev.nvim',
        main = 'lazydev',
        ---@type lazydev.Config
        opts = {
            library = {
                { path = 'snacks.nvim', words = { 'Snacks' } },
            },
            enabled = function(root_dir) return vim.fs.basename(root_dir) == 'nvim' end,
        },
        init = function(plugin)
            vim.api.nvim_create_autocmd('User', {
                group = vim.api.nvim_create_augroup('plugins.lazydev.load'),
                pattern = 'LspEnablePre',
                callback = function(ctx)
                    ---@type self.lsp.LspEnablePreData
                    local data = ctx.data

                    if vim.tbl_contains(data.lsp_names, 'lua_ls') then
                        require('lazy').load { plugins = { plugin.name } }
                        return true
                    end
                end,
                desc = 'Load lazydev.nvim',
            })
        end,
    },
    {
        'saghen/blink.cmp',
        version = '1.*',
        -- blink が LSP Capabilities を登録するため, vim.lsp.enable の前に読み込む.
        -- setup は実行しなくても登録されるため, 必要になるまで遅延させる.
        event = 'User LspEnablePre',
        init = function()
            vim.api.nvim_create_autocmd({ 'InsertEnter', 'CmdlineEnter' }, {
                group = vim.api.nvim_create_augroup('plugins.blink.setup'),
                callback = function()
                    local cmp = require('blink.cmp')
                    vim.o.wildmenu = false
                    cmp.setup(require('plugins.config.blink').opts)
                    return true
                end,
                desc = 'Initialize completion on first input',
            })
        end,
    },
    {
        'rafamadriz/friendly-snippets',
        event = { 'InsertEnter', 'CmdlineEnter' },
    },
}
