-- require('lazy')

---@type LazySpec[]
return {
    {
        'vim-jp/vimdoc-ja',
        keys = { { 'h', mode = 'c' } },
        -- lazy.nvim は :helptags を実行する. 標準の doc/tags は変更扱いから除外するが,
        -- それ以外の doc/tags-ja などは除外されないため変更扱いで更新時にエラーになる.
        -- そのため :helptags が生成した差分を lazy.nvim の更新判定前に復元しエラーを回避する.
        init = function(plugin)
            vim.api.nvim_create_autocmd('User', {
                pattern = { 'LazyUpdatePre', 'LazyRestorePre', 'LazyCheckPre' },
                group = vim.api.nvim_create_augroup('plugins.vimdoc-ja.restore_tags'),
                callback = function()
                    if vim.fn.isdirectory(plugin.dir) == 1 then
                        vim.system({ 'git', 'restore', '--', 'doc/tags-ja' }, { cwd = plugin.dir }):wait()
                    end
                end,
                desc = 'Restore vimdoc-ja tags before update',
            })
        end,
    },
}
