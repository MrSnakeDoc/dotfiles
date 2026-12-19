local group = vim.api.nvim_create_augroup("AutoSaveFormat", { clear = true })

vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
  group = group,
  callback = function(args)
    local buf = args.buf

    -- Ignore invalid buffers
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end

    -- Ignore special buffers
    if vim.bo[buf].buftype ~= "" then
      return
    end

    -- Ignore unnamed buffers
    if vim.api.nvim_buf_get_name(buf) == "" then
      return
    end

    -- Ignore non-writable buffers
    if not vim.bo[buf].modifiable or vim.bo[buf].readonly then
      return
    end

    -- Save only modified buffers
    if not vim.bo[buf].modified then
      return
    end

    -- Format buffer
    require("conform").format({
      bufnr = buf,
      async = false,
      lsp_fallback = false,
    })

    -- Save buffer
    vim.api.nvim_buf_call(buf, function()
      vim.cmd("silent write")
    end)
  end,
})
