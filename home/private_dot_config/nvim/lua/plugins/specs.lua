-- lazy.nvim の plugin spec 定義. 並び順はアルファベット順.
--
-- init と起動時にロードするプラグインの設定はここに書く.
-- 遅延ロードできる設定は plugins/config/ に置き, コールバックの実行時に初めて require する.
-- ただし, 設定が 2,3 行の opts, config だけで済む場合は spec に直接書く.

local util = require('plugins.util')

-- require('lazy')
---@type LazySpec[]
return {
    {
        'saghen/blink.cmp',
        version = '1.*',
        -- blink が LSP Capabilities を登録するため, vim.lsp.enable の前に読み込む.
        -- setup は実行しなくても登録されるため, 補完の初期化は初回の入力まで遅延させる.
        event = 'User LspEnablePre',
        init = util.on({ 'InsertEnter', 'CmdlineEnter' }, function(load)
            load()
            require('plugins.config.blink').config()
        end, { once = true }),
    },
    {
        name = 'builtin-cfilter',
        dir = vim.env.VIMRUNTIME .. '/pack/dist/opt/cfilter',
        cmd = { 'Cfilter', 'Lfilter' },
    },
    {
        'monaqa/dial.nvim',
        keys = {
            { '<C-a>', mode = { 'n', 'x' }, desc = 'Increment (dial)' },
            { '<C-x>', mode = { 'n', 'x' }, desc = 'Decrement (dial)' },
            { 'g<C-a>', desc = 'Increment additive repeat (dial)' },
            { 'g<C-x>', desc = 'Decrement additive repeat (dial)' },
            { 'g<C-a>', mode = 'x', desc = 'Increment sequence (dial)' },
            { 'g<C-x>', mode = 'x', desc = 'Decrement sequence (dial)' },
            { '<leader><C-a>', mode = { 'n', 'x' }, desc = 'Toggle case: snake <-> camel (dial)' },
            { '<leader><C-x>', mode = { 'n', 'x' }, desc = 'Toggle case: snake <-> kebab (dial)' },
        },
        config = util.with_map('dial'),
    },
    {
        'folke/flash.nvim',
        keys = {
            { 's', mode = { 'n', 'x', 'o' }, desc = 'Flash' },
            { 'S', mode = { 'n', 'o' }, desc = 'Flash Treesitter' },
            { 'r', mode = 'o', desc = 'Remote Flash' },
        },
        main = 'flash',
        opts = util.opts('flash'),
        config = util.with_map('flash'),
    },
    {
        'rafamadriz/friendly-snippets',
        event = { 'InsertEnter', 'CmdlineEnter' },
    },
    {
        'FylerOrg/fyler.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
        keys = {
            { '<leader>e', desc = 'Open or focus the leftmost finder (fyler)' },
            { '<leader>E', desc = 'Close the leftmost finder (fyler)' },
        },
        cmd = 'Fyler',
        config = util.with_map('fyler'),
    },
    {
        'lewis6991/gitsigns.nvim',
        cmd = 'Gitsigns',
        init = util.init(function(on)
            on('User VeryLazy', function(load)
                if vim.bo.buftype == '' and vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 1 then
                    vim.defer_fn(load, 100)
                    return
                end
                -- プラグインのロードのタイミングをある程度分散できればよい.
                -- 毎回 vim.fs.root で git 管理下か調べるのは本末転倒.
                on({ 'BufReadPost', 'BufWritePost' }, vim.schedule, { once = true })
            end, { once = true })
        end),
        config = util.config('gitsigns'),
    },
    {
        'folke/lazydev.nvim',
        main = 'lazydev',
        init = util.on('User LspEnablePre', function(load, ctx)
            ---@type self.lsp.LspEnablePreData
            local data = ctx.data
            if vim.tbl_contains(data.lsp_names, 'lua_ls') then
                load()
                return true
            end
        end),
        -- require('lazydev')
        ---@type lazydev.Config
        opts = {
            library = { { path = 'snacks.nvim', words = { 'Snacks' } } },
            enabled = function(root_dir) return vim.fs.basename(root_dir) == 'nvim' end,
        },
    },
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
        config = util.config('lualine'),
    },
    {
        'mason-org/mason.nvim',
        cmd = { 'Mason' },
        init = util.init(function(on)
            -- Mason はフォールバック的に利用するため PATH の末尾に追加する.
            -- :Lazy reload で init が再実行されても重複させない.
            local bin = vim.fn.stdpath('data') .. '/mason/bin'
            local path = vim.env.PATH
            if not (':' .. path .. ':'):find(':' .. bin .. ':', 1, true) then
                vim.env.PATH = path .. ':' .. bin
            end

            on('User LspRequestInstall', function(load, ctx)
                ---@type self.lsp.LspRequestInstallData
                local data = ctx.data

                -- 初回が :Mason より先でも, レジストリを使う前に setup を済ませる.
                load()
                require('plugins.config.mason').install_packages(data.lsp_names)
            end)
        end),
        opts = util.opts('mason'),
    },
    {
        'nvim-mini/mini.icons',
        config = util.config('mini_icons'),
    },
    {
        'windwp/nvim-autopairs',
        event = { 'InsertEnter' },
        opts = { map_c_h = true, map_c_w = true },
    },
    {
        'neovim/nvim-lspconfig',
        init = function(plugin) vim.opt.runtimepath:append(plugin.dir) end,
    },
    {
        'kylechui/nvim-surround',
        keys = {
            { 'ys', '<Plug>(nvim-surround-normal)', desc = 'Surround motion (surround)' },
            { 'yss', '<Plug>(nvim-surround-normal-cur)', desc = 'Surround line (surround)' },
            { 'cs', '<Plug>(nvim-surround-change)', desc = 'Change surround (surround)' },
            { 'ds', '<Plug>(nvim-surround-delete)', desc = 'Delete surround (surround)' },
            { 'S', '<Plug>(nvim-surround-visual)', mode = 'x', desc = 'Surround selection (surround)' },
        },
        init = function() vim.g.nvim_surround_no_mappings = true end,
        config = function()
            require('nvim-surround').setup { move_cursor = 'sticky' }
            require('lazy').load { plugins = { 'nvim-surround-wk' } }
        end,
    },
    {
        'gregorias/nvim-surround-wk',
        opts = {},
    },
    {
        -- 自動で管理させたいため, cmd はあえて定義しない.
        'nvim-treesitter/nvim-treesitter',
        build = function() require('plugins.config.nvim-treesitter').build() end,
        init = util.init(function(on)
            -- :Lazy sync では update より先に install で checkout されることがある.
            on('User LazyInstallPre,LazyUpdatePre', function()
                require('plugins.config.nvim-treesitter').pin()
            end, { desc = 'Prevent nvim-treesitter updates without tree-sitter CLI' })

            -- tree-sitter によるインデントを有効にする.
            on('User TreesitterAttach', function(_, ctx)
                ---@type self.treesitter.TreesitterAttachData
                local data = ctx.data
                if data.spec.indent then
                    -- lazy.nvim により require でプラグインがロードされる.
                    vim.bo[data.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end, { desc = 'Enable Tree-sitter indentation' })
        end),
        config = util.config('nvim-treesitter'),
    },
    {
        'nvim-treesitter/nvim-treesitter-textobjects',
        event = 'User TreesitterAttach',
    },
    {
        'chrisgrieser/nvim-various-textobjs',
        keys = {
            { 'iS', mode = { 'o', 'x' }, desc = 'inner subword' },
            { 'aS', mode = { 'o', 'x' }, desc = 'subword' },
        },
        config = util.with_map('various-textobjs'),
    },
    {
        'stevearc/oil.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
        keys = { { '-', desc = 'Open parent dir (oil)' } },
        cmd = 'Oil',
        -- ディレクトリを開いたときだけ Oil をロードする.
        init = util.on('BufEnter /*', function(load, ctx)
            if vim.bo[ctx.buf].buftype ~= '' then return end

            -- PERF: vim.uv.fs_stat(path).type == 'directory' より 約 2.5 倍速い. (v0.12.5)
            if vim.fn.isdirectory(ctx.match) ~= 1 then return end

            require('plugins.config.oil').open_directory(load, ctx)
        end),
        main = 'oil',
        opts = util.opts('oil'),
        config = util.with_map('oil'),
    },
    { -- oil.nvim の後にロードする必要がある.
        'refractalize/oil-git-status.nvim',
        opts = {},
    },
    {
        'nvim-lua/plenary.nvim',
    },
    {
        'folke/snacks.nvim',
        lazy = false,
        priority = 1000,
        -- require('snacks')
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
        -- picker の設定一式はキー操作か vim.ui.select の初回呼び出しまで読まない.
        init = util.on('UIEnter', function()
            ---@diagnostic disable-next-line: duplicate-set-field
            vim.ui.select = function(...) return Snacks.picker.select(...) end
        end, { once = true, desc = 'Use Snacks for vim.ui.select' }),
    },
    {
        'gbprod/substitute.nvim',
        keys = {
            { '<leader>s', desc = 'Substitute (operator)' },
            { '<leader>ss', desc = 'Substitute line' },
            { '<leader>S', desc = 'Substitute to EOL' },
            { '<leader>s', mode = 'x', desc = 'Substitute selection' },
            { '<leader>sx', desc = 'Exchange (operator)' },
            { '<leader>sxx', desc = 'Exchange line' },
            { 'X', mode = 'x', desc = 'Exchange selection' },
        },
        config = util.with_map('substitute'),
    },
    {
        'folke/todo-comments.nvim',
        dependencies = { 'nvim-lua/plenary.nvim' },
        cmd = { 'TodoQuickFix', 'TodoLocList' },
        opts = {},
    },
    {
        'folke/tokyonight.nvim',
        lazy = false,
        priority = 1000,
        -- require('tokyonight')
        ---@type tokyonight.Config
        ---@diagnostic disable-next-line: missing-fields
        opts = {
            style = 'night',
            on_highlights = function(hl, c)
                -- gitsigns.nvim
                hl.GitSignsAdd = { fg = c.green }
                hl.GitSignsChange = { fg = c.orange }
                hl.GitSignsDelete = { fg = c.red }
            end,
        },
        config = function(_, opts)
            require('tokyonight').setup(opts)
            vim.cmd.colorscheme('tokyonight')
        end,
    },
    {
        'Wansmer/treesj',
        keys = { { 'J', desc = 'TreeSJ toggle; fallback to native J' } },
        config = util.with_map('treesj'),
    },
    {
        'folke/ts-comments.nvim',
        event = 'User TreesitterAttach',
        opts = {},
    },
    {
        'vim-jp/vimdoc-ja',
        keys = { { 'h', mode = 'c' } },
        init = util.init(function(on, plugin)
            on('User LazyUpdatePre,LazyRestorePre,LazyCheckPre', function()
                require('plugins.config.vimdoc-ja').restore_tags(plugin.dir)
            end, { desc = 'Restore vimdoc-ja tags before update' })
        end),
    },
    {
        'dstein64/vim-startuptime',
        cmd = 'StartupTime',
        config = function() vim.g.startuptime_tries = 10 end,
    },
    {
        'folke/which-key.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
        event = 'VeryLazy',
        keys = { { '<leader>?', mode = { 'n', 'x' }, desc = 'Show keymaps' } },
        main = 'which-key',
        opts = util.opts('which-key'),
        config = util.with_map('which-key'),
    },
}
