local float = require("float")

-- Toggle a persistent scratch shell in a floating layer, opened at the focused pane's cwd
rex.action({
  name = "float_terminal",
  title = "Floating Terminal",
  run = function(ctx)
    float.toggle(ctx, {
      label = "Terminal",
      options = { cwd = float.cwd(ctx) },
    })
  end,
})
