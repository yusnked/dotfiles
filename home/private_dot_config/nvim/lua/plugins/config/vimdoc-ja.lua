local M = {}

-- lazy.nvim は :helptags を実行する. 標準の doc/tags は変更扱いから除外するが,
-- それ以外の doc/tags-ja などは除外されないため変更扱いで更新時にエラーになる.
-- そのため :helptags が生成した差分を lazy.nvim の更新判定前に復元しエラーを回避する.
---@param dir string
function M.restore_tags(dir)
    if vim.fn.isdirectory(dir) == 1 then
        vim.system({ 'git', 'restore', '--', 'doc/tags-ja' }, { cwd = dir }):wait()
    end
end

return M
