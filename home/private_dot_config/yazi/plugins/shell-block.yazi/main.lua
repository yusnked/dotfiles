--- @sync entry

local M = {}

local function prompt()
    -- 標準 Shell と同様に, 入力を開く前に Visual モードの選択を確定する.
    if not pcall(ya.exec, 'escape', { visual = true }) then return end

    -- Lua から [input].shell_* を参照できないため, 標準の既定値を使う.
    local value, event = ya.input {
        name = 'shell',
        history = 'shared',
        title = 'Shell (block):',
        pos = { 'top-center', y = 2, w = 50 },
    }
    if event ~= 1 or value == '' then return end

    -- シェル内から quit を呼ぶと, 自身が実行中のタスクに含まれるため直接 quit する.
    if value == 'q' then
        ya.emit('quit', {})
    else
        ya.emit('shell', { value, block = true })
    end
end

function M.entry()
    -- 入力待ちをタスクに登録せず, 標準 quit の終了確認に含めない.
    ya.async(prompt)
end

return M
