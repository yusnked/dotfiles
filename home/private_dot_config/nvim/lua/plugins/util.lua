-- require('lazy')

local M = {}

---@alias plugins.OnCallback fun(load: fun(), ctx: vim.api.keyset.create_autocmd.callback_args): boolean?
---@class plugins.OnOpts
---@field once? boolean 複数のイベントやパターンをまとめて一度だけ実行する.
---@field desc? string 省略時はプラグイン名とイベントから生成する.

---@alias plugins.On fun(event: string|string[], callback: plugins.OnCallback, opts?: plugins.OnOpts)

-- プラグイン名の末尾の .vim と .nvim は省略する.
-- '.' は名前空間の区切りなので, プラグイン名に含まれる '.' と空白・制御文字を '_' に置き換える.
-- ハイフンなどグループ名に使える記号はそのまま残す.
---@param name string
---@return string
local function load_group(name)
    local base = name:gsub('%.n?vim$', '')
    return 'plugins.' .. base:gsub('[.%s%c]', '_') .. '.load'
end

--- コマンドやキー操作で先にロードされた場合も, 待機中の autocmd をまとめて解除する.
---@param plugin LazyPlugin
function M.clear(plugin)
    vim.api.nvim_clear_autocmds { group = load_group(plugin.name) }
end

--- 複数の autocmd や起動時の処理をまとめて登録する init を生成する.
--- 同じプラグインの登録を消さないよう, グループの初期化は init ごとに一度だけ行う.
---@param setup fun(on: plugins.On, plugin: LazyPlugin)
---@return fun(plugin: LazyPlugin)
function M.init(setup)
    return function(plugin)
        local name = plugin.name
        local group = vim.api.nvim_create_augroup(load_group(name))

        -- lazy.nvim は更新時に spec を読み直すため, plugin 自体は保持せず, ロード時に名前から解決する.
        local function load() require('lazy').load { plugins = { name } } end

        ---@type plugins.On
        local function on(event, callback, opts)
            -- lazy.nvim の event と同様に 'User VeryLazy' のような指定も受け付ける.
            local ev, pattern
            if type(event) == 'string' then
                ev, pattern = event:match('^(%S+)%s+(.+)$')
            end

            local desc = opts and opts.desc
            if not desc then
                local trigger = type(event) == 'table' and table.concat(event, ', ') or event
                desc = ('Load %s on %s'):format(name, trigger)
            end

            vim.api.nvim_create_autocmd(ev or event, {
                group = group,
                pattern = pattern,
                desc = desc,
                callback = function(ctx)
                    -- Neovim の once や return true では発火したイベント・パターンの分しか解除されない.
                    -- 複数指定でも初回の発火で同じ ID の登録をすべて解除する.
                    if opts and opts.once then vim.api.nvim_del_autocmd(ctx.id) end
                    return callback(load, ctx)
                end,
            })
        end

        setup(on, plugin)
    end
end

--- 指定したイベントで callback(load, ctx) を呼ぶ init を生成する.
--- load() の前後で任意の処理を行える. ロードするタイミングは callback 側で決める.
--- 条件を満たすまで待つ場合は once を指定せず, 処理が済んだら return true で解除する.
--- vim.schedule(load), vim.defer_fn(load, ms) で実行タイミングを調整することもできる.
---@param event string|string[] イベント名, イベント名の配列, または 'イベント名 パターン'.
---@param callback plugins.OnCallback
---@param opts? plugins.OnOpts
---@return fun(plugin: LazyPlugin)
function M.on(event, callback, opts)
    return M.init(function(on) on(event, callback, opts) end)
end

--- 設定を lazy.nvim の opts として返し, profiles など後続の spec から上書きできるようにする.
--- マージで require がキャッシュした設定まで変更されないようにコピーを渡す.
---@param name string
---@return fun(): table
function M.opts(name)
    return function() return vim.deepcopy(require('plugins.config.' .. name).opts) end
end

---@param name string
---@return fun(plugin: LazyPlugin, opts: table)
function M.config(name)
    return function(plugin, options) require('plugins.config.' .. name).config(plugin, options) end
end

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
--- モジュール名を指定した場合は, マッピングを登録するまで plugins/config/ 以下を読み込まない.
---@param config string|fun(map: plugins.Keymap, plugin: LazyPlugin, opts: table)
---@return fun(plugin: LazyPlugin, opts: table)
function M.with_map(config)
    return function(plugin, opts)
        local run = config
        if type(run) == 'string' then run = require('plugins.config.' .. run).config end

        -- lazy.nvim の解決済みキーハンドラを参照する.
        -- 内部実装に依存している為, 取得できない場合は通常の vim.keymap.set を渡す.
        local keys = vim.tbl_get(plugin, '_', 'handlers', 'keys')
        if not keys or not next(keys) then return run(vim.keymap.set, plugin, opts) end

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

        return run(map, plugin, opts)
    end
end

return M
