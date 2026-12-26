-- require('lazy')

---@alias plugins.Keymap fun(modes: string|string[], lhs: string|string[], rhs: string|function, opts?: vim.keymap.set.Opts)

-- lhs と mode が一致するキーの定義から desc を取得する.
-- 通常 keys に登録するキーは数個であり, コストは非常に小さいため毎回走査する.
--
-- バッファローカルのマッピングでは filetype が一致する定義を優先し,
-- 一致する定義がなければ filetype の指定がない定義を使用する.
---@param keys table<string, LazyKeys>
---@param mode string
---@param lhs string
---@param ft? string
---@return string? desc
local function get_desc(keys, mode, lhs, ft)
    local fallback
    -- lazy.nvim のキーハンドラは正規化された ID をキーとしている為,
    -- 元の表記を保持する key.lhs を使って比較する.
    for _, key in pairs(keys) do
        if key.lhs == lhs and key.mode == mode and key.desc then
            local filetypes = key.ft
            if not filetypes then
                fallback = key.desc
            elseif ft and (filetypes == ft or (type(filetypes) == 'table' and vim.list_contains(filetypes, ft))) then
                return key.desc
            end
        end
    end
    return fallback
end

---lazy.nvim の keys に定義した desc を再利用できる config コールバックを生成する.
---@param config fun(map: plugins.Keymap, plugin: LazyPlugin, opts: table)
---@return fun(plugin: LazyPlugin, opts: table)
return function(config)
    return function(plugin, opts)
        -- lazy.nvim の解決済みキーハンドラを参照する.
        -- 内部実装に依存している為, 取得できない場合は通常の vim.keymap.set を渡す.
        local keys = vim.tbl_get(plugin, '_', 'handlers', 'keys')
        if not keys or not next(keys) then return config(vim.keymap.set, plugin, opts) end

        ---vim.keymap.set と同じ形式でマッピングを登録し, lazy.nvim の keys から desc を補完する.
        ---
        ---lhs と mode が一致する定義を探索し, バッファローカルのマッピングでは
        ---filetype が一致する定義を優先する.
        ---desc が明示されている場合や対応する定義がない場合は, 補完しない.
        ---
        ---lhs は正規化せずに元の文字列で比較する為, Neovim 上で等価な表記であっても,
        ---keys と map で指定した lhs の表記が異なる場合は desc を補完しない.
        ---例えば, '<leader>f' と '<Leader>f' は異なる lhs として扱われる.
        ---
        ---呼び出し元のオプションテーブルは変更しない.
        ---@type plugins.Keymap
        local function map(modes, lhs, rhs, options)
            if options and options.desc ~= nil then return vim.keymap.set(modes, lhs, rhs, options) end

            local ft = options and options.buf and vim.bo[options.buf].filetype

            if type(modes) == 'string' then modes = { modes } end
            if type(lhs) == 'string' then lhs = { lhs } end

            -- vim.keymap.set と同じ組み合わせの登録順序を維持する (mode を外側, lhs を内側).
            for _, mode in ipairs(modes) do
                for _, left in ipairs(lhs) do
                    local desc = get_desc(keys, mode, left, ft)
                    local map_opts = options
                    if desc then
                        map_opts = options and vim.tbl_extend('force', options, { desc = desc }) or { desc = desc }
                    end
                    vim.keymap.set(mode, left, rhs, map_opts)
                end
            end
        end

        return config(map, plugin, opts)
    end
end
