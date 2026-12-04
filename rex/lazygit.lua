local float = require("float")

-- Toggle lazygit in a floating layer, at the focused pane's cwd
rex.action({
  name = "lazygit",
  title = "Lazygit",
  run = function(ctx)
    local cwd = float.cwd(ctx)
    if not cwd then
      rex.log("warn", "lazygit: no cwd for focused pane")
      return
    end

    float.toggle(ctx, {
      label = "lazygit",
      key = cwd,
      options = { command = { "lazygit" }, cwd = cwd },
    })
  end,
})
