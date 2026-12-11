local M = {}

local specs = require('self.lsp.specs')
local features = require('self.lsp.features')
local helpers = require('self.lsp.helpers')

local config_loaded = false

---@param ctx vim.api.keyset.create_autocmd.callback_args
function M.run(ctx)
    if not config_loaded then
        require('self.lsp.config')
        config_loaded = true
    end

    local client = vim.lsp.get_client_by_id(ctx.data.client_id)
    if not client then return end

    local spec = specs[client.name]
    if not spec then return end

    local buf = ctx.buf

    if spec.on_attach then
        spec.on_attach(client, buf)
    end

    if spec.features then
        local augroup = helpers.get_augroup(buf, client.id, client.name)
        features.enable(spec.features, client, buf, augroup)
    end
end

return M
