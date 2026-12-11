local M = {}

---@class self.lsp.Features
---@field format_on_write? boolean

--- グローバルで feature が有効かどうかを表す.
---
--- self.lsp.Spec.features 用の self.lsp.Features を流用するのは
--- 意味論的には正確ではないが, 別に型を定義するメリットも薄いので流用する.
---@type self.lsp.Features
M.status = {
    format_on_write = true,
}

---@param features self.lsp.Features
---@param client vim.lsp.Client
---@param buf integer
---@param augroup integer
function M.enable(features, client, buf, augroup)
    if features.format_on_write then
        require('self.lsp.features.format_on_write').enable(client, buf, augroup)
    end
end

return M
