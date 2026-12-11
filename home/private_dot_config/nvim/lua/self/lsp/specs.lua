---@class self.lsp.Spec
---@field filetypes string[]
---@field cmd? string
---@field version? string
---@field features? self.lsp.Features
--- 既存の config.on_attach を上書きせずに LspAttach で先に実行される.
---@field on_attach? fun(client: vim.lsp.Client, buf: integer)
---@field config? vim.lsp.Config

---@type table<string, self.lsp.Spec>
return {
    lua_ls = {
        filetypes = { 'lua' },
    },
    stylua = {
        filetypes = { 'lua' },
        features = {
            format_on_write = true,
        },
    },
    basedpyright = {
        filetypes = { 'python' },
    },
    ruff = {
        filetypes = { 'python' },
        features = {
            format_on_write = true,
        },
    },
    tombi = {
        filetypes = { 'toml' },
        features = {
            format_on_write = true,
        },
    },
}
