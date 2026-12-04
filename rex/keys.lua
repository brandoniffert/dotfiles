local splits = require("smart-splits")

local prefix = "ctrl+space>"

local function bind(key, action, args)
  rex.bind(prefix .. key, action, args)
end

-- Function bindings, not actions: only functions can fall through to nvim
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, splits.navigate(direction))
end

for key, direction in pairs({ left = "left", right = "right", up = "up", down = "down" }) do
  rex.bind("shift+" .. key, "pane.resize", { direction = direction, amount = 5 })
end

-- Ctrl-l is taken by navigation, so clearing needs its own action
rex.action({
  name = "clear_screen",
  title = "Clear Screen",
  run = function(ctx)
    -- write raw ^L; pane.send_key re-enters bindings and hits the ctrl+l nav
    rex.block.call("com.superlogical.terminal", "write", { block_id = ctx.block_id, data = "\12" })
  end,
})

-- tmux last-window/switch-client -l: last pane outside this window, in any session.
-- Without a cursor each call starts from the current focus, so repeats toggle
-- (client.navigate.back keeps walking further back instead)
rex.action({
  name = "last_tab",
  title = "Last Tab",
  run = function(ctx)
    local view, verr = rex.session.view({})
    if not view then
      rex.log("error", "last_tab: " .. verr)
      return
    end
    local res, err = rex.call("focus_history.reverse", { not_window_id = view.active_window_id })
    if not res then
      rex.log("error", "last_tab: " .. err)
      return
    end
    -- reverse moves focus but doesn't switch the client to another session
    if res.reversed and res.session_id ~= ctx.session_id then
      rex.client.queue("session.select", { session_id = res.session_id })
    end
  end,
})

-- tmux: bind-key C-Space last-window
bind("space", "last_tab")
bind("ctrl+space", "last_tab")
bind("shift+;", "client.palette.toggle")
bind("r", "client.config.reload")

-- Tabs
bind("c", "client.tab.new")
bind(",", "client.tab.rename")
bind("q", "client.tab.close")
bind("shift+,", "client.tab.move.backward")
bind("shift+.", "client.tab.move.forward")

-- Panes
bind("=", "pane.split.right")
bind("-", "pane.split.down")
bind("z", "pane.zoom")
bind("x", "pane.close")
bind("u", "session.undo_close")
bind("]", "right_pane_third")
bind("backspace", "pane.balance")
bind("o", "client.prompt.previous")
bind("i", "client.prompt.next")
bind("ctrl+l", "clear_screen")

-- Sessions
bind("s", "session.switch")
bind("shift+s", "session.new")
bind("shift+q", "session.close")

-- Popups
bind("p", "project_sessions")
bind("g", "lazygit")
bind("`", "float_terminal")
bind("[", "pane.copy_mode.enter")
