-- blink.cmp source: words from the other Rex panes in this window (blink-cmp-tmux for Rex)

-- Runs on the Rex server. format has no screen-only mode, so read the scrollback's tail instead.
local SCRIPT = [[
local TERMINAL = "com.superlogical.terminal"
local TAIL = tonumber(rex.args.tail)
local function in_window(win)
  for _, layer in ipairs(win.layers) do
    for _, b in ipairs(layer.blocks or {}) do
      if b.block_id == rex.block_id then
        return true
      end
    end
  end
end
local out = {}
for _, win in ipairs(rex.session.view({}).windows) do
  if in_window(win) then
    for _, layer in ipairs(win.layers) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id ~= rex.block_id and b.creator_name == TERMINAL then
          local r = rex.block.call(TERMINAL, "format", { block_id = b.block_id, trim = true, max_bytes = TAIL })
          local text = r and r.content
          if r and r.id and r.total then
            local t = rex.block.call(TERMINAL, "blob_read", {
              block_id = b.block_id,
              id = r.id,
              offset = math.max(0, r.total - TAIL),
              max_bytes = TAIL,
            })
            text = t and t.data or text
          end
          if text then
            table.insert(out, text)
          end
        end
      end
    end
  end
end
io.write(table.concat(out, "\n"))
]]

local default_opts = {
  tail_bytes = 16384,
  trigger_chars = { "." },
}

local source = {}

function source.new(opts)
  local self = setmetatable({}, { __index = source })
  self.opts = vim.tbl_deep_extend("force", default_opts, opts or {})
  return self
end

function source:enabled()
  return vim.env.REX_BLOCK ~= nil and vim.fn.executable("rex") == 1
end

function source:get_trigger_characters()
  return self.opts.trigger_chars
end

local function words(text)
  local seen = {}
  -- urls, paths, etc., plus the plain words inside them
  for word in text:gmatch("[%w_:/.%-~]+") do
    seen[word] = true
    for sub in word:gmatch("%w+") do
      seen[sub] = true
    end
  end
  return vim.tbl_keys(seen)
end

function source:get_completions(_, callback)
  local kind = require("blink.cmp.types").CompletionItemKind.Text
  local cancelled = false
  local proc = vim.system(
    { "rex", "do", "-e", SCRIPT, "tail=" .. self.opts.tail_bytes },
    { text = true },
    vim.schedule_wrap(function(res)
      if cancelled then
        return
      end
      local items = {}
      if res.code == 0 then
        for _, word in ipairs(words(res.stdout or "")) do
          table.insert(items, { label = word, kind = kind, insertText = word })
        end
      end
      callback({ items = items, is_incomplete_backward = false, is_incomplete_forward = false })
    end)
  )

  return function()
    cancelled = true
    proc:kill(9)
  end
end

return source
