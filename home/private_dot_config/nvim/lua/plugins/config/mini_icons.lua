local M = {}

local icons = require('mini.icons')

local function get_icon(category, name)
    local glyph, hl = icons.get(category, name)
    return { glyph = glyph, hl = hl }
end

local opts = {
    filetype = {
        fyler = get_icon('default', 'directory'),
    },
}

function M.config()
    icons.setup(opts)

    -- nvim-web-devicons が登録されていないときだけモックする.
    if not require('lazy.core.config').plugins['nvim-web-devicons'] then
        icons.mock_nvim_web_devicons()
    end
end

return M
