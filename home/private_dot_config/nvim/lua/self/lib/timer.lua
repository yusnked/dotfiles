local M = {}

--- @class self.lib.timer.Debounced
--- @field cancel fun()
--- @field close fun()
--- @overload fun(...)

--- @param fn function
--- @param wait integer ms
--- @return self.lib.timer.Debounced
function M.debounce(fn, wait)
    vim.validate('fn', fn, 'function')
    vim.validate('wait', wait, 'number')

    local timer = assert(vim.uv.new_timer())
    local args --- @type table?
    local nargs = 0
    local generation = 0
    local closed = false

    local function cancel()
        if closed then
            return
        end

        generation = generation + 1
        timer:stop()
        args = nil
        nargs = 0
    end

    local function close()
        if closed then
            return
        end

        cancel()
        closed = true
        timer:close()
    end

    local function on_timeout()
        -- schedule 後に再呼び出しやキャンセルがあれば, 古い処理は実行しない.
        local current = generation
        vim.schedule(function()
            if closed or current ~= generation then
                return
            end

            local call_args = args
            local call_nargs = nargs
            args = nil
            nargs = 0

            if call_args then
                fn(unpack(call_args, 1, call_nargs))
            else
                fn()
            end
        end)
    end

    local function call(_, ...)
        assert(not closed, 'debounced function is closed')

        generation = generation + 1
        -- 引数がない場合はテーブルを作らない.
        nargs = select('#', ...)
        args = nargs > 0 and { ... } or nil

        -- libuv では動作中のタイマーも start で再設定できる.
        timer:start(wait, 0, on_timeout)
    end

    return setmetatable({
        cancel = cancel,
        close = close,
    }, {
        __call = call,
    })
end

--- @class self.lib.timer.Poller
--- @field start fun()
--- @field stop fun()
--- @field close fun()

--- @param fn function
--- @param interval integer ms
--- @return self.lib.timer.Poller
function M.poll(fn, interval)
    vim.validate('fn', fn, 'function')
    vim.validate('interval', interval, 'number')

    local timer = assert(vim.uv.new_timer())
    local generation = 0
    local running = false
    local closed = false

    local function stop()
        if closed or not running then
            return
        end

        generation = generation + 1
        running = false
        timer:stop()
    end

    local function close()
        if closed then
            return
        end

        stop()
        closed = true
        timer:close()
    end

    local function start()
        assert(not closed, 'poller is closed')

        if running then
            return
        end

        generation = generation + 1
        local current = generation
        running = true

        vim.schedule(function()
            if closed or not running or current ~= generation then
                return
            end

            fn()
        end)

        timer:start(interval, interval, function()
            vim.schedule(function()
                if closed or not running or current ~= generation then
                    return
                end

                fn()
            end)
        end)
    end

    return {
        start = start,
        stop = stop,
        close = close,
    }
end

return M
