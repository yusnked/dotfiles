local M = {}

local status = require('self.lsp.features').status

---@param client vim.lsp.Client
---@param buf integer
---@param augroup integer
function M.enable(client, buf, augroup)
    -- LSP の dynamic registration に対応するため, 判定は BufWritePre で行う.
    -- 最大 2 回の client:supports_method() の呼び出しコストは無視できるほど小さい.
    vim.api.nvim_create_autocmd('BufWritePre', {
        group = augroup,
        buffer = buf,
        callback = function()
            if
                status.format_on_write
                and not client:supports_method('textDocument/willSaveWaitUntil')
                and client:supports_method('textDocument/formatting')
            then
                vim.lsp.buf.format { bufnr = buf, id = client.id, timeout_ms = 1500 }
            end
        end,
    })
end

return M
