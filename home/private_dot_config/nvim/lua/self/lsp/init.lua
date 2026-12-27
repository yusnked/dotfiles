---@type table<string, string[]>? (key: filetype, value: lsp_names)
local pending

vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('self.lsp.enable'),
    callback = function(ctx)
        if not pending then
            pending = {}
            for name, spec in pairs(require('self.lsp.specs')) do
                for _, ft in ipairs(spec.filetypes) do
                    pending[ft] = pending[ft] or {}
                    table.insert(pending[ft], name)
                end
            end
        end

        local buf, ft = ctx.buf, ctx.match
        if not pending[ft] then return end

        vim.schedule(function()
            -- 別バッファの予約が先に有効化した場合や, FileType が変わった場合は何もしない.
            local names = pending[ft]
            if not names or not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].filetype ~= ft then return end

            pending[ft] = nil
            require('self.lsp.enable').run(names)
        end)
    end,
})

vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('self.lsp.attach'),
    callback = function(ctx)
        require('self.lsp.attach').run(ctx)
    end,
})

vim.api.nvim_create_autocmd('LspDetach', {
    group = vim.api.nvim_create_augroup('self.lsp.detach'),
    callback = function(ctx)
        -- バッファを削除したり lsp stop や restart したときに LspDetach が発生してるので,
        -- autocmd 重複登録の心配はなさそう.
        require('self.lsp.helpers').del_augroup(ctx.buf, ctx.data.client_id)
    end,
})
