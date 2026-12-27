local M = {}

---@alias self.lsp.FormatMode 'on_write'|'disable'

---@class self.lsp.Features
---@field format? self.lsp.FormatMode

--- グローバルで feature が有効かどうかを表す.
---@class self.lsp.FeatureStatus
---@field format_on_write boolean
M.status = {
    format_on_write = true,
}

---@param features self.lsp.Features
---@param client vim.lsp.Client
---@param buf integer
---@param augroup integer
function M.enable(features, client, buf, augroup)
    if features.format then
        require('self.lsp.features.format').enable(features.format, client, buf, augroup)
    end
end

return M
