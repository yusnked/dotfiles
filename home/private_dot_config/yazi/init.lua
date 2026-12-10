-- --chooser-file オプション付きで起動された場合にマーカーを表示する.
if rt.args.chooser_file then
    Header:children_add(
        function()
            return ui.Line {
                ui.Span(th.indicator.padding.open):fg('yellow'),
                ui.Span('PICKER'):fg('black'):bg('yellow'):bold(),
                ui.Span(th.indicator.padding.close):fg('yellow'),
                ' ',
            }
        end,
        500,
        Header.LEFT
    )
end

-- サイズと更新日時を表示する linemode.
local linemode_recent_duration = 364 * 24 * 60 * 60
function Linemode:size_and_mtime()
    local timestamp = math.floor(self._file.cha.mtime or 0)
    local time = ''
    if timestamp ~= 0 then
        -- 約1年以内なら年は省略し時刻を表示する.
        -- 去年の同日は含まれず, 閏年も考慮しない.
        local cutoff = os.time() - linemode_recent_duration
        local format = timestamp >= cutoff and '%m/%d %H:%M' or '%Y/%m/%d'
        time = tostring(os.date(format, timestamp))
    end

    local size = self._file:size()
    local text = string.format('%s %11s', size and ya.readable_size(size) or '-', time)

    -- 選択行以外の linemode の fg を darkgray にする.
    return self._file.is_hovered and text or ui.Span(text):fg('darkgray')
end

-- ディレクトリ変更でターミナルに CWD 通知を送る.
-- Windows ターミナルは OSC 9;9 を使う必要があり非対応.
if os.getenv('ZSH_WIDGET_YAZI') then
    ps.sub('cd', function()
        local cwd = tostring(cx.active.current.cwd)
        io.write('\x1b]7;file://localhost' .. ya.percent_encode(cwd) .. '\x1b\\')
        io.flush()
    end)
end
