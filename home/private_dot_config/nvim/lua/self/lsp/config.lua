-- LSP 関連の設定を書く. 最初の LspAttach で読み込まれる.

local helpers = require('self.lsp.helpers')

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
