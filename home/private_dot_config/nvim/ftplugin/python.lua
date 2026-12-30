-- ftplugin が初期化済み, provider が判定済み, または Python ホストを
-- 直接特定できる場合は, 自動探索を回避するための介入は不要.
if
    vim.b.did_ftplugin
    or vim.g.loaded_python3_provider ~= nil
    or vim.g.python3_host_prog
    or vim.fn.executable('pynvim-python') == 1
then
    return
end

-- 標準 ftplugin は omnifunc の設定時に Python provider の有無を確認する.
-- 高コストな Python ホストの自動探索を初回利用まで遅延するため,
-- provider を一時的に無効化した状態で標準 ftplugin を読み込む.
-- omnifunc の自動設定は省略されるが, 補完は LSP / blink.cmp に任せる.
--
-- source した標準 ftplugin 自身が初期化処理の冒頭で b:did_ftplugin を
-- 設定するため, 後続の通常の読み込みでは早期 return し, 二重初期化を防げる.
vim.g.loaded_python3_provider = 0
local ok, err = pcall(vim.cmd.source, '$VIMRUNTIME/ftplugin/python.vim')
vim.g.loaded_python3_provider = nil
if not ok then error(err, 0) end
