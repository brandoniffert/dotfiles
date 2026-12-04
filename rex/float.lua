local M = {}

-- layer_id -> key it was opened for; lost on config reload, which just means a fresh layer
local layer_keys = {}

function M.cwd(ctx)
  local proc = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
  return proc and proc.foreground and proc.foreground.cwd
end

local function find_layer(label)
  local view, err = rex.session.view({})
  if not view then
    return nil, err
  end
  for _, win in ipairs(view.windows) do
    if win.window_id == view.active_window_id then
      for _, layer in ipairs(win.layers) do
        local block = layer.kind == "floating" and layer.blocks and layer.blocks[1]
        if block and block.label == label then
          return layer
        end
      end
    end
  end
end

local function contains(layer, block_id)
  for _, b in ipairs(layer.blocks) do
    if b.block_id == block_id then
      return true
    end
  end
  return false
end

local function check(label, _, err)
  if err then
    rex.log("error", label .. ": " .. err)
  end
end

-- Toggle a floating layer per window: hide it from inside, show it from outside.
-- opts: label, key? (replace the layer when it differs, e.g. cwd), bounds?, options (terminal block options)
function M.toggle(ctx, opts)
  local layer, err = find_layer(opts.label)
  if err then
    rex.log("error", opts.label .. ": " .. err)
    return
  end

  if layer then
    if contains(layer, ctx.block_id) then
      check(opts.label, rex.session.set_layer_state({ layer_id = layer.layer_id, state = "minimized" }))
      return
    end
    if opts.key == nil or layer_keys[layer.layer_id] == opts.key then
      check(opts.label, rex.session.set_layer_state({ layer_id = layer.layer_id, state = "normal", focus = true }))
      return
    end
    check(opts.label, rex.session.close_layer({ layer_id = layer.layer_id }))
    layer_keys[layer.layer_id] = nil
  end

  local res, nerr = rex.session.new_layer({
    bounds = opts.bounds or { 0.1, 0.1, 0.8, 0.8 },
    focus = true,
    layout = {
      block = {
        flavor = "com.superlogical.terminal.shell",
        label = opts.label,
        options = opts.options,
      },
    },
  })
  if not res then
    rex.log("error", opts.label .. ": " .. nerr)
    return
  end
  layer_keys[res.layer_id] = opts.key
end

return M
