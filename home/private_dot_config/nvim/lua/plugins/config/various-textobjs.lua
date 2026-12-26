local M = {}

---@param map plugins.Keymap
function M.config(map)
    local vt = require('various-textobjs')

    map({ 'o', 'x' }, 'iS', function() vt.subword('inner') end)
    map({ 'o', 'x' }, 'aS', function() vt.subword('outer') end)
end

return M
