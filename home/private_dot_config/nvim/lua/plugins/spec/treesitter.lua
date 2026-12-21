-- require('lazy')

local keydesc = require('plugins.util.keydesc')

---@type LazySpec[]
return {
    {
        -- 自動で管理させたいため, cmd はあえて定義しない.
        'nvim-treesitter/nvim-treesitter',
        build = function()
            if vim.fn.executable('tree-sitter') == 1 then
                -- update は既にインストールされているもののみ対象.
                require('nvim-treesitter').update(nil, { summary = true })
            end
        end,
        init = function()
            -- tree-sitter CLI が存在しない場合はプラグインの更新を抑止し,
            -- パーサーとクエリの互換性が崩れることを防ぐ.
            vim.api.nvim_create_autocmd('User', {
                group = vim.api.nvim_create_augroup('plugins.nvim-treesitter.pin'),
                pattern = 'LazyUpdatePre',
                callback = function()
                    local spec = require('lazy.core.config').plugins['nvim-treesitter']
                    spec.pin = vim.fn.executable('tree-sitter') ~= 1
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
        config = function()
            -- setup 呼び出し不要. install_dir のデフォルトは stdpath('data') .. '/site'.
            if vim.fn.executable('tree-sitter') == 1 then
                -- install は未インストールのパーサーのみ対象. 既存パーサーの更新はされない.
                -- プラグインが読み込まれる (indentexpr 等) だけで install が走るが,
                -- 初回以外たいしたコストではないので複雑な遅延ロードの仕組みは導入しない.
                require('nvim-treesitter').install(vim.tbl_keys(require('self.treesitter.specs')))
            end
        end,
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
        keys = keydesc.lazy { { 'J', desc = 'TreeSJ toggle; fallback to native J' } },
        config = function()
            -- treesj の対応言語テーブル.
            local presets = require('treesj.langs').presets

            keydesc.set('n', 'J', function()
                local parser = vim.treesitter.get_parser()
                if parser and presets[parser:lang()] then
                    require('treesj').toggle()
                else
                    vim.cmd(('normal! %dJ'):format(vim.v.count1))
                end
            end)
        end,
    },
}
