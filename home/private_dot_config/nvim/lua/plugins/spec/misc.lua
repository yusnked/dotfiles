-- require('lazy')

---@type LazySpec[]
return {
    {
        'vim-jp/vimdoc-ja',
        keys = { { 'h', mode = 'c' } },
        -- lazy.nvim によって再生成されたヘルプタグを復元し, 更新時のエラーを防ぐ.
        build = 'git restore -- doc/tags-ja',
    },
}
