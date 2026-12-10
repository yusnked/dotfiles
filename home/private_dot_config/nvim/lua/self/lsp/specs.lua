---@class self.lsp.Spec
---@field filetypes string[]
---@field cmd? string
---@field version? string
---@field features? self.lsp.Features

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
