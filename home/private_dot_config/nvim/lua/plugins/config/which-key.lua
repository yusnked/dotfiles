-- require('lazy')
-- require('which-key')

local M = {}

---@type wk.Opts
M.opts = {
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
}

---@param map plugins.Keymap
---@param _ LazyPlugin
---@param opts wk.Opts
function M.config(map, _, opts)
    local wk = require('which-key')
    wk.setup(opts)
    map({ 'n', 'x' }, '<leader>?', wk.show)
end

return M
