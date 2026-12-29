-- require('lazy')

---@type LazySpec[]
return {
    {
        'lewis6991/gitsigns.nvim',
        cmd = 'Gitsigns',
        init = function(plugin)
            local group = vim.api.nvim_create_augroup('plugins.gitsigns.load')
            local function load() require('lazy').load { plugins = { plugin.name } } end

            vim.api.nvim_create_autocmd('User', {
                group = group,
                pattern = 'VeryLazy',
                once = true,
                callback = function()
                    if vim.bo.buftype == '' then
                        local path = vim.api.nvim_buf_get_name(0)
                        if path ~= '' and vim.fn.filereadable(path) == 1 then
                            vim.defer_fn(load, 100)
                            return
                        end
                    end

                    -- プラグインのロードのタイミングをある程度分散できればよい.
                    -- 毎回 vim.fs.root で git 管理下か調べるのは本末転倒.
                    vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
                        group = group,
                        once = true,
                        callback = function() vim.schedule(load) end,
                        desc = 'Load Gitsigns on the first file read or write',
                    })
                end,
            })
        end,
        config = function()
            vim.api.nvim_clear_autocmds { group = 'plugins.gitsigns.load' }
            require('gitsigns').setup { on_attach = require('plugins.config.gitsigns').on_attach }
        end,
    },
}
