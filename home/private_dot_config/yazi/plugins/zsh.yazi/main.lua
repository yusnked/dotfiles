local M = {}

-- Yazi の内部状態は同期コンテキストでのみ参照できるため,
-- 起動時点の状態をシリアライズして非同期コンテキストへ持ち出す.

---@type fun(): { cwd: string, payload: string }|nil
local snapshot = ya.sync(function()
    local tab = cx.active
    local cwd = tab.current.cwd
    local spec = cwd.spec

    -- VFS のパス部分をローカルの CWD として扱うと,
    -- 意図しないローカルディレクトリへ移動する可能性がある.
    -- 通常のローカルディレクトリと検索結果からのみ起動を許可する.
    if not (spec.is_regular or spec.is_search) then
        return nil
    end

    local hovered = tab.current.hovered
    local s, d, y, S, D, Y = {}, {}, {}, {}, {}, {}

    -- 小文字の変数には実体パスを, 大文字の変数には URL を格納する.
    -- Yazi 標準のプレースホルダと同じ挙動にするため, 実体パスには
    -- url.path ではなく file.path を使用する.
    -- 親が存在しない場合も空文字列を格納し, 各配列の添字を一致させる.
    ---@param file File|fs__File
    local function add_selected(file)
        local path, url = file.path, file.url
        local parent, parent_url = path.parent, url.parent

        s[#s + 1] = tostring(path)
        S[#S + 1] = tostring(url)
        d[#d + 1] = parent and tostring(parent) or ''
        D[#D + 1] = parent_url and tostring(parent_url) or ''
    end

    -- Yazi 標準の %s / %d と同様に, 選択項目が存在しない場合は
    -- カーソル位置の項目にフォールバックする.
    if #tab.selected == 0 and hovered then
        add_selected(hovered)
    else
        for _, file in pairs(tab.selected) do
            add_selected(file)
        end
    end

    for _, file in pairs(cx.yanked) do
        y[#y + 1] = tostring(file.path)
        Y[#Y + 1] = tostring(file.url)
    end

    -- argv や環境変数では大量のパスを渡すと ARG_MAX に達するため,
    -- NUL 区切りの文字列にシリアライズしてパイプ経由で転送する.
    -- NUL はファイル名に含まれないため, 改行などの特殊文字も保持できる.
    --
    -- フィールドの順序: h H #s #y s d S D y Y
    -- 要素数を先に渡すことで, 空配列と空文字列の要素を区別する.
    -- 順序や構造を変更する場合は integration-yazi.zsh も変更すること.
    local fields = {
        hovered and tostring(hovered.path) or '',
        hovered and tostring(hovered.url) or '',
        tostring(#s),
        tostring(#y),
    }
    for _, values in ipairs { s, d, S, D, y, Y } do
        for _, value in ipairs(values) do
            fields[#fields + 1] = value
        end
    end
    -- payload の末尾にも NUL を付加し, 受信側で終端を検証できるようにする.
    fields[#fields + 1] = ''

    return {
        cwd = tostring(cwd.path),
        payload = table.concat(fields, '\0'),
    }
end)

---@param content string
local function notify(content)
    ya.notify {
        title = 'Zsh in Yazi',
        content = content,
        level = 'error',
        timeout = 5,
    }
end

---@param cwd string
---@param payload string NUL 区切りの初期化データ.
---@return string|nil err エラー発生時のみエラーメッセージを返す.
local function run(cwd, payload)
    -- fd 3 経由で payload を Zsh に渡す.
    --
    -- Zsh を直接起動すると, SIGKILL などによる異常終了時に
    -- Yazi が端末の制御を取り戻せなくなる問題があった.
    -- これを防ぐため, ジョブ制御を有効にした親シェルを介して起動する.
    local child, err = Command('/bin/sh')
        :arg({
            '-c',
            [[
                CDPATH= cd -- "$1" || exit

                # パイプを fd 3 に退避し, stdin を端末に接続する.
                exec 3<&0 </dev/tty || exit

                # Zsh の異常終了時に端末の制御を回収できるようにジョブ制御を有効にする.
                set -m || exit

                # ジョブ制御を行う親シェルを残す必要があるため,
                # exec によるプロセスの置き換えは行わない.
                zsh -is -- --yazi-context
                exit $?
            ]],
            'zsh-in-yazi',
            cwd,
        })
        :stdin(Command.PIPED)
        :stdout(Command.INHERIT)
        :stderr(Command.INHERIT)
        :spawn()
    if not child then
        return tostring(err)
    end

    -- パイプのバッファ容量にかかわらず, 受信側がデータを消費することで
    -- ARG_MAX を超える大量のデータも転送できる.
    local ok, write_err = child:write_all(payload)
    if ok then
        ok, write_err = child:flush()
    end

    -- wait() は子プロセスの終了を待つ前にパイプの書き込み側を閉じる.
    -- これにより Zsh は EOF を検知し, 初期化処理を完了できる.
    -- flush() だけでは EOF は通知されないため,
    -- パイプを開いたまま終了を待つとデッドロックが発生する.
    local status, wait_err = child:wait()

    -- 書き込みに失敗した場合も wait() を実行し,
    -- 子プロセスの終了を待ってからエラーを返す.
    -- 非ゼロの終了コードはユーザーによる意図的な exit の可能性があるため,
    -- 一律にプラグインのエラーとしては扱わない.
    if not ok then
        return tostring(write_err)
    elseif not status then
        return tostring(wait_err)
    elseif not status.code then
        return 'Child process terminated by a signal.'
    end
end

function M:entry()
    -- ビジュアルモードを解除してから選択状態を取得する.
    ya.emit('escape', { visual = true })

    local data = snapshot()
    if not data then
        notify('The current directory is not local.')
        return
    end

    -- 対話シェルが端末を使用できるように Yazi の UI を一時的に退避する.
    local permit = ui.hide()

    -- run() の実行中に例外が発生しても UI を復元する.
    local ok, err = pcall(run, data.cwd, data.payload)
    permit:drop()

    if not ok or err then
        notify(tostring(err))
    end
end

return M
