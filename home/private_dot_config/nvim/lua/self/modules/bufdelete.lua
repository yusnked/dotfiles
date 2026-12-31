--- ウィンドウの配置を保ったままバッファを削除する :Bd :Bw コマンドを追加する.
local M = {}
local api = vim.api

--- 削除対象を除き, このウィンドウで直前に表示していたバッファ (#) を優先する.
--- 使えなければ一覧の中で最後に使ったバッファを選ぶ.
---@param targets table<integer, string>
---@return integer?
local function replacement(targets)
    local alt = vim.fn.bufnr('#')
    if not targets[alt] and vim.fn.buflisted(alt) == 1 then return alt end

    local latest
    for _, info in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
        if not targets[info.bufnr] and (not latest or info.lastused > latest.lastused) then latest = info end
    end
    return latest and latest.bufnr
end

---@param args string[]
---@return integer[] bufs
---@return table<integer, string> targets
local function resolve(args)
    -- :Bd % # などの引数は表示を切り替える前に解決する.
    -- bufs は指定順を保って重複を除き, targets には元の bufhidden を控える.
    local bufs, targets = {}, {}
    local function add(buf)
        if buf ~= -1 and not targets[buf] then
            bufs[#bufs + 1] = buf
            targets[buf] = vim.bo[buf].bufhidden
        end
    end

    -- :Bd * / :Bw * は一覧に載っている全バッファを対象にする.
    for _, arg in ipairs(#args == 0 and { '%' } or args) do
        if arg == '*' then
            for _, info in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
                add(info.bufnr)
            end
        else
            add(vim.fn.bufnr(tonumber(arg) or arg))
        end
    end
    return bufs, targets
end

---@param opts vim.api.keyset.create_user_command.command_args
local function delete(opts)
    local bufs, targets = resolve(opts.fargs)
    if #bufs == 0 then return end

    ---@type table<integer, integer>
    local original = {}
    ---@type integer?
    local empty

    ---@param win integer
    ---@param restore? integer
    local function switch(win, restore)
        -- # はウィンドウごとに異なるので, そのウィンドウ内で切り替え先を決める.
        -- 候補がなければ 1 つの空バッファを共有し, 復元時も keepalt で元の # を残す.
        api.nvim_win_call(win, function()
            local buf = restore or empty or replacement(targets)
            if not buf then empty = api.nvim_create_buf(true, false) end
            vim.cmd.buffer { buf or empty, bang = not restore and opts.bang, mods = { keepalt = true } }
        end)
    end

    -- 表示中のまま削除するとウィンドウも閉じるため, 別タブも含めて先に表示を切り替える.
    -- bufhidden=delete や wipe による削除を防ぎ, 途中で失敗しても元の設定に戻す.
    local ok, err = pcall(function()
        for _, buf in ipairs(bufs) do
            local wins = vim.fn.win_findbuf(buf)
            if #wins > 0 then vim.bo[buf].bufhidden = 'hide' end
            for _, win in ipairs(wins) do
                original[win] = buf
                switch(win)
            end
        end
    end)
    for buf, hidden in pairs(targets) do
        if api.nvim_buf_is_valid(buf) and vim.bo[buf].bufhidden ~= hidden then vim.bo[buf].bufhidden = hidden end
    end

    if ok then
        -- ! なしでは削除中だけ 'confirm' を有効にし, キャンセルやエラーでも元に戻す.
        -- 保存確認とキャンセル後の続行は :bd / :bw にまとめて任せる.
        local cmd = vim.cmd[opts.name:lower()]
        local enable_confirm = not opts.bang and not vim.o.confirm
        if enable_confirm then vim.o.confirm = true end
        ok, err = pcall(cmd, { args = bufs, bang = opts.bang })
        if enable_confirm then vim.o.confirm = false end
    end

    -- 一部だけ削除できた場合は成功扱いでも未保存のバッファが残る. 指定順に最初のものを探す.
    local pending = vim.iter(bufs):find(
        ---@param buf integer
        function(buf) return api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified end
    )

    -- 残ったバッファは元のウィンドウに戻し, 一時的に空にした他のウィンドウには pending を表示する.
    for win, buf in pairs(original) do
        local restore = api.nvim_buf_is_loaded(buf) and buf or (empty and pending)
        if restore and api.nvim_win_is_valid(win) then switch(win, restore) end
    end
    if empty and pending then vim.cmd.bwipeout(empty) end

    -- Lua のスタックトレースを付けずに元の Ex エラーを返す.
    if not ok then api.nvim_echo({ { (err:gsub('^Vim:', '')) } }, true, { err = true }) end
end

--- ウィンドウの配置を維持したままバッファを削除する :Bd / :Bw コマンドを追加する.
--- :Bd は bdelete, :Bw は bwipeout に相当する.
--- バッファ番号, バッファ名, %, #, * (一覧内の全バッファ) を複数指定できる.
--- 引数を省略した場合は現在のバッファを対象とする.
--- :bd / :bw はコマンドライン略語により :Bd / :Bw に展開される.
function M.setup()
    for _, name in ipairs { 'Bd', 'Bw' } do
        api.nvim_create_user_command(name, delete, {
            nargs = '*',
            bang = true,
            complete = 'buffer',
            desc = (name == 'Bd' and 'Delete' or 'Wipe out') .. ' buffers preserving window layout',
        })

        -- :bd と :bw だけを展開し, 検索語や他のコマンドの引数はそのままにする.
        local lhs = name:lower()
        vim.keymap.set('ca', lhs, function()
            if vim.fn.getcmdtype() == ':' and vim.fn.getcmdline() == lhs then return name end
            return lhs
        end, { expr = true })
    end
end

return M
