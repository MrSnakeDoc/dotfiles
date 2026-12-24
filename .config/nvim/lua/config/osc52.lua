if not vim.env.WSL_DISTRO_NAME and not vim.env.SSH_CONNECTION then
  return
end

local osc52 = require("vim.ui.clipboard.osc52")

vim.g.clipboard = {
  name = "OSC52",
  copy = {
    ["+"] = osc52.copy("+"),
    ["*"] = osc52.copy("*"),
  },
  paste = {
    ["+"] = osc52.paste("+"),
    ["*"] = osc52.paste("*"),
  },
}
