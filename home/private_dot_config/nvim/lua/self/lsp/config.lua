-- LSP 関連の設定を書く. 最初の LspAttach で読み込まれる.

local helpers = require('self.lsp.helpers')

-- WORKAROUND: Neovim 0.13.0 の分割貼り付けにおける UTF-8 の同期不具合.
--
-- 貼り付けデータがマルチバイト文字の途中で分割されると, vim.paste() は
-- 不完全な UTF-8 をそのままバッファに反映する.
-- LSP の差分同期はその都度差分を計算するため, 最終的にバッファの内容が
-- 正常になっても, 不正な UTF-8 を含む差分が言語サーバーに送信され,
-- サーバーの異常終了や内部の文書データの破損を引き起こす.
--
-- これを防ぐため, 分割貼り付けの末尾にある未完成の UTF-8 文字を
-- 一時的に保留し, 次の断片の先頭に結合してから元のハンドラに渡す.
-- UTF-8 は最大 4 バイトで構成されるため, 保留するデータは最大 3 バイト.
do
    local paste = vim.paste
    local pending = ''

    ---@diagnostic disable-next-line: duplicate-set-field
    vim.paste = function(lines, phase)
        if phase < 2 then
            pending = ''
        elseif pending ~= '' then
            lines[1] = pending .. (lines[1] or '')
            pending = ''
        end

        -- 未完の末尾 (最大 3 バイト) だけ次のチャンクに回す.
        if phase == 1 or phase == 2 then
            local last = lines[#lines] or ''
            local i = last:find('[\194-\244][\128-\191]*$', -3)
            if i then
                local lead = last:byte(i)
                local length = lead < 224 and 2 or lead < 240 and 3 or 4
                if #last - i + 1 < length then
                    pending = last:sub(i)
                    lines[#lines] = last:sub(1, i - 1)
                end
            end
        end

        return paste(lines, phase)
    end
end

vim.diagnostic.config { virtual_lines = { current_line = true } }

-- グローバルに feature を切り替える LspFeature コマンドを定義する.
-- LspFeature on|off|toggle features...
do
    local status = require('self.lsp.features').status
    local actions = {
        on = function() return true end,
        off = function() return false end,
        toggle = function(current) return not current end,
    }

    vim.api.nvim_create_user_command('LspFeature', function(opts)
        if #opts.fargs < 2 then
            helpers.notify('No LSP feature specified.', 'ERROR')
            return
        end

        local action = opts.fargs[1]

        local apply = actions[action]
        if apply == nil then
            helpers.notify(('Unknown action: %s'):format(action), 'ERROR')
            return
        end

        for i = 2, #opts.fargs do
            local name = opts.fargs[i]

            if status[name] ~= nil then
                status[name] = apply(status[name])
                helpers.notify(('%s: %s'):format(name, status[name] and 'on' or 'off'), 'INFO')
            else
                helpers.notify(('Unknown LSP feature: %s'):format(name), 'ERROR')
            end
        end
    end, {
        nargs = '+',
        ---@param arg_lead string 補完対象の単語のカーソル位置までの部分.
        ---@param cmdline string コマンドライン全体.
        ---@param cursor_pos integer カーソルのバイト位置.
        complete = function(arg_lead, cmdline, cursor_pos)
            -- 補完対象の単語より前にある引数を取得する.
            local args = vim.split(cmdline:sub(1, cursor_pos - #arg_lead), '%s+', { trimempty = true })

            local candidates
            if #args < 2 then
                candidates = vim.tbl_keys(actions)
            else
                candidates = vim.tbl_keys(status)
            end

            -- 入力位置の単語で始まる候補だけを返す.
            return vim.iter(candidates)
                :filter(
                    ---@param candidate string
                    function(candidate) return vim.startswith(candidate, arg_lead) end
                )
                :totable()
        end,
        desc = 'Control LSP features',
    })
end
