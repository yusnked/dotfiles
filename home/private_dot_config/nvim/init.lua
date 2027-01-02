vim.loader.enable()

require('self.config')

-- root ならオプションを安全側に倒してこれ以降の設定を読み込まない.
if require('self.env').is_root then
    local vim_o = vim.o
    vim_o.secure = true
    vim_o.modeline = false
    vim_o.exrc = false
    vim_o.swapfile = false
    vim_o.undofile = false
    vim_o.shadafile = 'NONE'
    return
end

-- TODO: vscode-neovim 向けの設定分岐を実装する.
-- 現時点では基本設定のみ読み込み, LSP やプラグインは読み込まない.
local is_vscode = vim.g.vscode == 1
if is_vscode then
    return
end

require('self.treesitter')

require('self.lsp')

local lazy = require('plugins.lazy')
lazy.add_specs { { import = 'plugins.specs' } }

require('profiles')

lazy.setup()
