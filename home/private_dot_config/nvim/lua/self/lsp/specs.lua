---@class self.lsp.Spec
--- vim.lsp.enable を実行するファイルタイプ.
---@field filetypes string[]
--- LSP の実行ファイル名. config.cmd が関数の場合に指定する必要がある.
---@field cmd? string
--- フォールバックでインストールする際に要求するバージョン.
--- 既に環境にインストールされている場合は効果が無い.
---@field version? string
---@field features? self.lsp.Features
--- 既存の config.on_attach を上書きせずに LspAttach で先に実行される.
---@field on_attach? fun(client: vim.lsp.Client, buf: integer)
---@field config? vim.lsp.Config

---@type table<string, self.lsp.Spec>
return {
    basedpyright = {
        filetypes = { 'python' },
    },
    lua_ls = {
        filetypes = { 'lua' },
        on_attach = function(client)
            -- Neovim のフォーマット対象から LuaLS を除外する.
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
        end,
        config = {
            settings = {
                Lua = {
                    format = {
                        -- フォーマットは StyLua に任せるため, LuaLS 側でも無効化する.
                        enable = false,
                    },
                },
            },
        },
    },
    ruff = {
        filetypes = { 'python' },
        features = {
            format_on_write = true,
        },
    },
    shuck = {
        filetypes = { 'sh', 'zsh' },
        on_attach = function(client)
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
        end,
    },
    stylua = {
        filetypes = { 'lua' },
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
