-- require('lazy')

local with_map = require('plugins.util.with_map')

---@type LazySpec[]
return {
    {
        -- 自動で管理させたいため, cmd はあえて定義しない.
        'nvim-treesitter/nvim-treesitter',
        build = function() require('plugins.config.nvim-treesitter').build() end,
        init = function()
            -- tree-sitter CLI が存在しない場合はプラグインの更新を抑止し,
            -- パーサーとクエリの互換性が崩れることを防ぐ.
            vim.api.nvim_create_autocmd('User', {
                group = vim.api.nvim_create_augroup('plugins.nvim-treesitter.pin'),
                -- :Lazy sync では update より先に install で checkout されることがある.
                pattern = { 'LazyInstallPre', 'LazyUpdatePre' },
                callback = function()
                    -- lazy.nvim は更新時に spec を読み直すため, その都度取得する.
                    for _, plugin in ipairs(require('lazy').plugins()) do
                        if plugin.name == 'nvim-treesitter' then
                            plugin.pin = vim.fn.executable('tree-sitter') ~= 1
                            return
                        end
                    end
                end,
                desc = 'Prevent nvim-treesitter updates without tree-sitter CLI',
            })

            -- tree-sitter によるインデントを有効にする.
            vim.api.nvim_create_autocmd('User', {
                group = vim.api.nvim_create_augroup('plugins.nvim-treesitter.enable_indent'),
                pattern = 'TreesitterAttach',
                callback = function(ctx)
                    ---@type self.treesitter.TreesitterAttachData
                    local data = ctx.data
                    if data.spec.indent then
                        -- lazy.nvim により require でプラグインがロードされる.
                        vim.bo[data.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    end
                end,
                desc = 'Enable Tree-sitter indentation',
            })
        end,
        config = function() require('plugins.config.nvim-treesitter').config() end,
    },
    {
        'nvim-treesitter/nvim-treesitter-textobjects',
        event = 'User TreesitterAttach',
        init = function()
            -- Disable entire built-in ftplugin mappings.
            vim.g.no_plugin_maps = true
        end,
        config = function()
            local select = require('nvim-treesitter-textobjects.select')
            vim.keymap.set(
                { 'x', 'o' },
                'im',
                function() select.select_textobject('@function.inner', 'textobjects') end,
                { desc = 'inner function' }
            )
            vim.keymap.set(
                { 'x', 'o' },
                'am',
                function() select.select_textobject('@function.outer', 'textobjects') end,
                { desc = 'function' }
            )
        end,
    },
    {
        'folke/ts-comments.nvim',
        event = 'User TreesitterAttach',
        opts = {},
    },
    {
        'Wansmer/treesj',
        keys = { { 'J', desc = 'TreeSJ toggle; fallback to native J' } },
        config = with_map(function(map)
            -- treesj の対応言語テーブル.
            local presets = require('treesj.langs').presets

            map('n', 'J', function()
                local parser = vim.treesitter.get_parser()
                if parser and presets[parser:lang()] then
                    require('treesj').toggle()
                else
                    vim.cmd(('normal! %dJ'):format(vim.v.count1))
                end
            end)
        end),
    },
}
