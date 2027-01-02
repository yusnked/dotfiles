-- require('lazy')
-- require('flash')

local M = {}

---@type Flash.Config
M.opts = {
    modes = {
        char = {
            enabled = false,
        },
    },
    prompt = {
        prefix = {
            { '󱐋', 'FlashPromptIcon' },
        },
    },
}

---@param map plugins.Keymap
---@param _ LazyPlugin
---@param opts Flash.Config
function M.config(map, _, opts)
    local flash = require('flash')
    flash.setup(opts)

    map({ 'n', 'x', 'o' }, 's', flash.jump)
    map({ 'n', 'o' }, 'S', function() flash.treesitter { actions = { S = 'next', s = 'prev' } } end)
    map('o', 'r', flash.remote)
end

return M
