local M = {}

local status = require('self.lsp.features').status

---@param client vim.lsp.Client
---@param buf integer
---@param augroup integer
local function enable_on_write(client, buf, augroup)
    -- LSP の dynamic registration に対応するため, 判定は BufWritePre で行う.
    -- 最大 2 回の client:supports_method() の呼び出しコストは無視できるほど小さい.
    vim.api.nvim_create_autocmd('BufWritePre', {
        group = augroup,
        buffer = buf,
        callback = function()
            if
                status.format_on_write
                and not client:supports_method('textDocument/willSaveWaitUntil', buf)
                and client:supports_method('textDocument/formatting', buf)
            then
                vim.lsp.buf.format { bufnr = buf, id = client.id, timeout_ms = 1500 }
            end
        end,
    })
end

---@param mode self.lsp.FormatMode
---@param client vim.lsp.Client
---@param buf integer
---@param augroup integer
function M.enable(mode, client, buf, augroup)
    if mode == 'on_write' then
        enable_on_write(client, buf, augroup)
    elseif mode == 'disable' then
        client.server_capabilities.documentFormattingProvider = false
        client.server_capabilities.documentRangeFormattingProvider = false
    end
end

return M
