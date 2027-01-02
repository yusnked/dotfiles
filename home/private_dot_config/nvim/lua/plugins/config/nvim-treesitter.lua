local M = {}

-- tree-sitter CLI が存在しない場合はプラグインの更新を抑止し,
-- パーサーとクエリの互換性が崩れることを防ぐ.
function M.pin()
    -- lazy.nvim は更新時に spec を読み直すため, その都度取得する.
    for _, plugin in ipairs(require('lazy').plugins()) do
        if plugin.name == 'nvim-treesitter' then
            plugin.pin = vim.fn.executable('tree-sitter') ~= 1
            return
        end
    end
end

function M.build()
    -- :Lazy restore は pin よりもロックファイルを優先するので, build 時にも CLI の有無を確認する.
    if vim.fn.executable('tree-sitter') ~= 1 then
        vim.notify('Skipped parser update: tree-sitter CLI not found', vim.log.levels.WARN)
        return
    end

    -- プラグインの更新と同時にクエリも切り替わるので, インストール済みのパーサーを更新する.
    local task = require('nvim-treesitter').update(nil, { summary = true })

    -- :Lazy でキー操作できるように, 更新が終わるまで lazy.nvim に制御を戻す.
    -- build は次のイベントループで再開される. 待機は最大 5 分まで.
    local deadline = vim.uv.now() + 300000
    while task:status() ~= 'dead' and vim.uv.now() < deadline do
        -- パフォーマンスが問題になれば, require('lazy.async').sleep(50) を使う方法もある (内部実装依存).
        coroutine.yield()
    end

    -- wait(0) で待たずに結果を取得する. 未完了ならタイムアウト, 個別の更新失敗なら false になる.
    assert(task:wait(0), 'Failed to update Tree-sitter parsers. See :TSLog')
end

-- install_dir はデフォルトの stdpath('data') .. '/site' を使うため setup は不要.
function M.config()
    if vim.fn.executable('tree-sitter') ~= 1 then return end

    -- install は未インストールのパーサーのみ対象. 既存パーサーの更新はされない.
    -- プラグインが読み込まれる (indentexpr 等) だけで install が走るが,
    -- 初回以外たいしたコストではないので複雑な遅延ロードの仕組みは導入しない.
    require('nvim-treesitter').install(vim.tbl_keys(require('self.treesitter.specs')))
end

return M
