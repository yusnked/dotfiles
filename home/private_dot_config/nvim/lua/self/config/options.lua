-- オプションの型や属性やデフォルト値を調べるには下記コマンドを実行する.
-- =vim.api.nvim_get_option_info2('{option_name}', {})
local vim_o = vim.o

vim_o.fileencodings = { 'ucs-bom', 'utf-8', 'cp932', 'default', 'latin1' }

vim_o.confirm = true
vim_o.mouse = 'a'
vim.opt.shortmess:append('aI')

vim_o.title = true
vim_o.titlestring = '%t%( %M%)'

vim_o.number = true
vim_o.relativenumber = true
vim_o.cursorline = true
vim_o.cursorlineopt = 'number'
vim_o.signcolumn = 'yes'

vim_o.list = true -- 不可視文字を表示.
vim_o.listchars = {
    'eol:↴',
    'extends:…',
    'nbsp:+',
    'precedes:…',
    'space:⋅',
    'tab:> ',
    'trail:-',
}
vim_o.ambiwidth = 'single'
vim_o.guifont = 'HackGen Console NF,' .. vim_o.guifont .. ':h16'

vim_o.scrolloff = 3
vim_o.sidescrolloff = 3
vim_o.wrap = false
vim_o.virtualedit = 'block' -- Visual blockで仮想空白を許可.

vim_o.expandtab = true
vim_o.tabstop = 8 -- Tab文字の表示幅. 互換性の為8固定推奨(らしい)
vim_o.shiftwidth = 4
vim_o.softtabstop = -1 -- 負の数指定でshiftwidthの値を使用.

vim_o.splitbelow = true
vim_o.splitright = true

vim_o.diffopt = {
    'internal',
    'filler',
    'closeoff',
    'indent-heuristic',
    'algorithm:histogram',
    'inline:word',
    'linematch:60',
}

vim_o.ignorecase = true
vim_o.smartcase = true
vim_o.inccommand = 'split'
if vim.fn.executable('rg') == 1 then
    vim_o.grepprg = "rg --vimgrep --smart-case --hidden --no-messages --glob '!.git/*'"
    vim_o.grepformat = '%f:%l:%c:%m'
end

vim_o.jumpoptions = { 'clean', 'stack', 'view' }

vim_o.wildmode = { 'longest:full', 'full' }
vim_o.wildignorecase = true
vim_o.wildignore = {
    '*/.git/*',
    '*/node_modules/*',
    '*/__pycache__/*',
    '*.swp',
    '*.swo',
    '*.tmp',
    '*.bak',
    '*.orig',
}
vim.opt.wildoptions:append('fuzzy')

vim_o.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }
vim_o.pumheight = 15
vim_o.pumwidth = 20
vim_o.pummaxwidth = 60
vim_o.pumblend = 10

-- : cmdline, / search, @ input-line 履歴の保存件数は省略で &history.
vim_o.shada = {
    '!', -- 大文字のみのグローバル変数を保存 (g:FOO_BAR)
    "'1000", -- 最近編集した最大 N ファイルについてマークを保存.
    '<500', -- N 行より長いレジスタを保存しない.
    's50', -- 内容が N KiB より大きい ShaDa 項目を保存しない.
    'h', -- ShaDa 読み込み時に 'hlsearch' の効果を復元しない.
    'r/tmp/', -- このパス以下のファイルについてマークを保存しない.
    'r/private/',
}
vim_o.undofile = true -- 永続 Undo.

vim_o.timeoutlen = 800 -- マッピングの待ち時間.
vim_o.updatetime = 1000

vim_o.helplang = 'ja'
