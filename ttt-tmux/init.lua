local ttt = require("ttt")
local sys = require("ttt.system")
local term = require("ttt.terminal")
local events = require("ttt.events")

local PANE_FORMAT = "#{pid}:#{session_id} #{pane_id} tag=#{@ttt_tab} #{session_name}"
local TAG_ATTEMPTS = 20
local TAG_INTERVAL_MS = 150

local detected = false
local socket = nil
local own_pane = nil
local sessions = {}
local list_error = nil
local loaded = false
local latest_load = 0
local tabs = {}
local created = {}
local active_path = nil
local sidebar = nil

local function redraw()
  if sidebar then sidebar:redraw() end
end

-- Terminal tabs run without TMUX so tmux allows nesting, so every command must
-- name the server TMUX pointed at or tabs would attach to the default one.
-- sys.env is not available until the plugin has been wired, and commands can
-- run before the first render, so this runs before the first tmux command.
local function detect_server()
  if detected then return end
  detected = true
  socket = sys.env("TMUX"):match("^(.+),%d+,%-?%d+$")
  own_pane = socket and sys.env("TMUX_PANE")
end

local function tmux_args(args)
  detect_server()
  local out = {"-u"}
  if socket then
    out[#out + 1] = "-S"
    out[#out + 1] = socket
  end
  for _, arg in ipairs(args) do out[#out + 1] = arg end
  return out
end

local function failure(result)
  if result.timed_out then return "tmux did not respond" end
  if result.exit_code == -1 and result.stderr:find("not found", 1, true) then
    return "tmux is not installed"
  end
  local message = result.stderr:match("^%s*(.-)%s*$")
  return message ~= "" and message or "tmux failed"
end

local function tmux(args, callback)
  sys.exec_async("tmux", tmux_args(args), {timeout_ms = 5000}, function(result)
    callback(result, result.exit_code ~= 0 and failure(result) or nil)
  end)
end

local function no_server(message)
  return message:find("no server running", 1, true)
    or (message:find("error connecting to", 1, true) and message:find("No such file", 1, true))
end

-- Session IDs restart at $0 with each tmux server, so the key includes the
-- server PID. Without it a stale row could rename or kill another session.
local function parse_sessions(output)
  local found, by_key = {}, {}
  for line in output:gmatch("[^\r\n]+") do
    local key, pane, tag, name = line:match("^(%d+:%$%d+) (%%%d+) tag=(%S*) (.*)$")
    if key then
      local session = by_key[key]
      if not session then
        session = {
          key = key,
          id = key:match("%$%d+"),
          name = name,
        }
        by_key[key] = session
        found[#found + 1] = session
      end
      if pane == own_pane then session.current = true end
      if created[tag] then
        tabs[key] = created[tag]
        created[tag] = nil
      end
    end
  end
  return found
end

local function active_key()
  for key, id in pairs(tabs) do
    if active_path == "terminal:" .. id then return key end
  end
end

local function load_sessions(callback)
  latest_load = latest_load + 1
  local request = latest_load
  tmux({"list-panes", "-a", "-F", PANE_FORMAT}, function(result, err)
    if err and no_server(err) then err = nil end
    local found = err and {} or parse_sessions(result.stdout)
    if request == latest_load then
      sessions, list_error = found, err
      redraw()
    end
    if callback then callback(found, err) end
  end)
end

local function refresh()
  load_sessions()
end

local function with_sessions(action)
  load_sessions(function(found, err)
    if err then
      ttt.notify(err, "error")
      return
    end
    action(found)
  end)
end

local ENDED = "That tmux session has ended"

local function find_session(found, key)
  for _, session in ipairs(found) do
    if session.key == key then return session end
  end
end

local function with_session(key, action)
  with_sessions(function(found)
    local session = find_session(found, key)
    if session then
      action(session)
    else
      ttt.notify(ENDED, "warn")
    end
  end)
end

local function with_other_session(key, action)
  with_session(key, function(session)
    if session.current then
      ttt.notify("ttt is running in this tmux session", "warn")
      return
    end
    action(session)
  end)
end

local function spawn(args, label)
  local id, err = term.spawn({
    shell = "tmux",
    args = tmux_args(args),
    env = {"TMUX"},
    label = label,
    location = "editor",
  })
  if not id then ttt.notify(err, "error") end
  return id
end

local function open_session(key)
  with_other_session(key, function(session)
    if tabs[key] and term.focus(tabs[key]) then return end
    tabs[key] = spawn({"attach-session", "-t", session.id}, session.name)
  end)
end

local function wait_for_tag(tag, attempts)
  load_sessions(function()
    if created[tag] and attempts > 1 then
      ttt.set_timeout(TAG_INTERVAL_MS, function() wait_for_tag(tag, attempts - 1) end)
    end
  end)
end

local function new_session()
  local tag = crypto.random_bytes(8)
  local id = spawn({
    "new-session", ";",
    "set-option", "status", "off", ";",
    "set-option", "@ttt_tab", tag,
  }, "tmux")
  if not id then return end
  created[tag] = id
  wait_for_tag(tag, TAG_ATTEMPTS)
end

local function detach_session(key)
  local id = tabs[key]
  tabs[key] = nil
  if not id or not term.close(id) then
    ttt.notify("This tmux session is not open in ttt")
  end
end

local function kill_confirmed(key)
  with_other_session(key, function(session)
    tmux({"kill-session", "-t", session.id}, function(_, err)
      if err then ttt.notify(err, "error") end
      refresh()
    end)
  end)
end

local function kill_session(key)
  with_other_session(key, function(session)
    ttt.confirm("Kill tmux session '" .. session.name .. "'? This ends everything running in it.",
      function() kill_confirmed(key) end, "Kill")
  end)
end

local function detach_all()
  with_sessions(function()
    for _, id in pairs(tabs) do term.close(id) end
    tabs = {}
  end)
end

local function kill_all_confirmed(keys)
  with_sessions(function(found)
    local args = {}
    for _, session in ipairs(found) do
      if keys[session.key] and not session.current then
        if #args > 0 then args[#args + 1] = ";" end
        args[#args + 1] = "kill-session"
        args[#args + 1] = "-t"
        args[#args + 1] = session.id
      end
    end
    if #args == 0 then return end
    tmux(args, function(_, err)
      if err then ttt.notify(err, "error") end
      refresh()
    end)
  end)
end

local function kill_all()
  with_sessions(function(found)
    local keys, count = {}, 0
    for _, session in ipairs(found) do
      if not session.current then
        keys[session.key] = true
        count = count + 1
      end
    end
    if count == 0 then
      ttt.notify("No tmux sessions to kill")
      return
    end
    ttt.confirm("Kill all tmux sessions (" .. count .. ")? This ends everything running in them, "
      .. "including sessions started outside ttt.", function() kill_all_confirmed(keys) end, "Kill All")
  end)
end

local function finish_rename(draft, err)
  draft.busy = false
  if err and draft.open then
    draft.error = err
  elseif err then
    ttt.notify(err, "error")
  elseif draft.open then
    ttt.close_dialog()
  end
  redraw()
end

local function submit_rename(draft)
  if draft.busy then return end
  if draft.name:match("^%s*$") then
    draft.error = "Enter a name"
    redraw()
    return
  end
  if draft.name == draft.session.name then
    ttt.close_dialog()
    return
  end
  draft.busy, draft.error = true, ""
  -- tmux expands formats in the new name, and #(...) runs a command.
  local name = draft.name:gsub("#", "##")
  load_sessions(function(found, load_err)
    local session = find_session(found, draft.session.key)
    if not session then
      finish_rename(draft, load_err or ENDED)
      return
    end
    tmux({"rename-session", "-t", session.id, "--", name}, function(_, err)
      finish_rename(draft, err)
      refresh()
    end)
  end)
end

local function render_rename(panel, draft)
  panel:input({
    value = draft.name,
    autofocus = true,
    border = true,
    title = "Name",
    on_change = function(text) draft.name = text end,
    on_submit = function() submit_rename(draft) end,
  })
  panel:label({text = draft.error, style = "danger"})
  panel:hstack({height = 1, gap = 1, align = "right", render = function(row)
    row:button({label = "Cancel", on_click = ttt.close_dialog})
    row:button({label = "Rename", disabled = draft.busy, on_click = function() submit_rename(draft) end})
  end})
end

local function rename_session(key)
  with_session(key, function(session)
    local draft = {session = session, name = session.name, error = "", busy = false, open = true}
    ttt.open_dialog({
      title = "Rename tmux Session",
      width = 50,
      height = 5,
      on_close = function() draft.open = false end,
      render = function(panel) render_rename(panel, draft) end,
    })
  end)
end

local handlers = {
  activate = open_session,
  open = open_session,
  rename = rename_session,
  detach = detach_session,
  kill = kill_session,
}

local function on_session_command(command, node)
  local handler = handlers[command]
  if handler and node then handler(node.id) end
end

-- ttt registers these as global command IDs, so they need the plugin prefix.
local panel_actions = {
  ["ttt-tmux.refresh"] = refresh,
  ["ttt-tmux.detachAll"] = detach_all,
  ["ttt-tmux.killAll"] = kill_all,
}

local function on_panel_action(command)
  local action = panel_actions[command]
  if action then action() end
end

local function session_items()
  local items = {}
  for _, session in ipairs(sessions) do
    items[#items + 1] = {id = session.key, label = session.name}
  end
  return items
end

local function render_header(row)
  row:label({text = "Sessions", style = "bold"})
  row:button({label = "+", on_click = new_session})
end

local function render_content(panel)
  panel:hstack({height = 1, padding_left = 1, padding_right = 1, render = render_header})
  panel:divider()
  if list_error then
    panel:label({text = list_error, style = "danger", padding_left = 1})
  elseif #sessions == 0 then
    panel:label({text = "No tmux sessions", style = "muted", padding_left = 1})
  else
    panel:list({
      items = session_items(),
      active = active_key(),
      inset = 1,
      menu_icon = "⋮",
      node_menu = {
        {label = "Open", command = "open"},
        {label = "Rename", command = "rename"},
        {label = "Detach", command = "detach"},
        {separator = true},
        {label = "Kill", command = "kill"},
      },
      on_command = on_session_command,
    })
  end
end

local function render(panel)
  sidebar = panel
  if not loaded then
    loaded = true
    refresh()
  end
  panel:vstack({render = render_content})
end

events.on("tab.change", function(path)
  active_path = path
  redraw()
end)

ttt.register({
  sidebar = {
    title = "tmux",
    icon = {plain = "▣", nerd = "\238\158\149"},
    actions = {
      {label = "Refresh", command = "ttt-tmux.refresh"},
      {label = "Detach All", command = "ttt-tmux.detachAll"},
      {separator = true},
      {label = "Kill All", command = "ttt-tmux.killAll"},
    },
    on_action = on_panel_action,
    render = render,
  },
  commands = {
    {id = "ttt-tmux.show", title = "tmux: Show Sessions", handler = function() ttt.focus_panel("sidebar") end},
  },
})
