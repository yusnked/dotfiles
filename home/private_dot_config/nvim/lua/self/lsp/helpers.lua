local M = {}

---@param msg string
---@param level 'INFO'|'WARN'|'ERROR'
function M.notify(msg, level)
    vim.notify(msg, vim.log.levels[level], { title = 'self.lsp' })
end

---@type table<integer, table<integer, integer>>
local augroups = vim.defaulttable(function() return {} end)

---@param buf integer
---@param client_id integer
---@param client_name string
---@return integer
function M.get_augroup(buf, client_id, client_name)
    local augroup_id = augroups[buf][client_id]
    if augroup_id then
        return augroup_id
    end

    local group_name = ('self.lsp.buf:%d.%s:%d'):format(buf, client_name, client_id)
    augroup_id = vim.api.nvim_create_augroup(group_name)
    augroups[buf][client_id] = augroup_id

    return augroup_id
end

---@param buf integer
---@param client_id integer
function M.del_augroup(buf, client_id)
    local augroup_id = augroups[buf][client_id]
    if augroup_id == nil then
        return
    end

    pcall(vim.api.nvim_del_augroup_by_id, augroup_id)
    augroups[buf][client_id] = nil
end

return M
