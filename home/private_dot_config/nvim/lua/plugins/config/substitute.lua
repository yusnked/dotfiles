local M = {}

---@param map plugins.Keymap
function M.config(map)
    local sub = require('substitute')
    sub.setup()

    local function add_reindent_mods(func)
        return function()
            func {
                modifiers = function(state)
                    if state.vmode == 'line' then
                        return { 'reindent' }
                    end
                end,
            }
        end
    end

    map('n', '<leader>s', add_reindent_mods(sub.operator))
    map('n', '<leader>ss', add_reindent_mods(sub.line))
    map('n', '<leader>S', add_reindent_mods(sub.eol))
    map('x', '<leader>s', add_reindent_mods(sub.visual))

    local sub_ex = require('substitute.exchange')
    map('n', '<leader>sx', sub_ex.operator)
    map('n', '<leader>sxx', sub_ex.line)
    map('x', 'X', sub_ex.visual)
    map('n', '<leader>sxc', sub_ex.cancel, { desc = 'Cancel exchange' })
end

return M
