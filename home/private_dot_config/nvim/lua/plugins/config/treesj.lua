local M = {}

---@param map plugins.Keymap
function M.config(map)
    -- treesj の対応言語テーブル.
    local presets = require('treesj.langs').presets

    map('n', 'J', function()
        local parser = vim.treesitter.get_parser()
        if parser and presets[parser:lang()] then
            require('treesj').toggle()
        else
            vim.cmd(('normal! %dJ'):format(vim.v.count1))
        end
    end)
end

return M
