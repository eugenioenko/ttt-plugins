-- ttt-grok-build: chat with the Grok Build CLI (headless mode), shown in
-- editor tabs in a right-hand editor split so the project tree stays visible.
-- Runs: grok --no-auto-update -p <prompt> --output-format json [-r <sessionId>]
--
-- Sessions: each Grok tab owns its own CLI session. The first prompt in a tab
-- starts a new session; its sessionId (from the JSON output) is kept by that
-- tab, and later prompts in the same tab resume it with -r <sessionId>.
-- The global -c (most recent session in the directory) is never used, so tabs
-- never mix conversations. "New session" opens another Grok tab.
--
-- Auth: users sign in with their own grok.com account via the Grok Build CLI
-- (grok login; credentials in ~/.grok/auth.json). XAI_API_KEY is only an optional
-- fallback: if it is set in ttt's environment it is forwarded to the child.
-- The plugin never stores or logs credentials and never reads auth.json.
--
-- Sign-in check: grok models prints one of these as its first line
-- (see xai-grok-pager/src/models.rs in xai-org/grok-build):
--   "You are logged in with <host>."         -> signed in with an account
--   "You are using XAI_API_KEY."             -> API key fallback
--   "Model '<m>' is using its own API key."  -> per-model key
--   "You are authenticated via deployment key."
--   "You are not authenticated."             -> signed out

local ttt = require("ttt")
local sys = require("ttt.system")
local editor = require("ttt.editor")
local json = require("ttt.json")
local term = require("ttt.terminal")

local TIMEOUT_MS = 10 * 60 * 1000
local AUTH_TIMEOUT_MS = 30 * 1000
local INSTALL_CMD = "curl -fsSL https://x.ai/cli/unified/install.sh | bash"

-- Sign-in state is shared by all tabs.
local auth_state = {
  auth = "unknown",   -- unknown | checking | account | apikey | signed_out | missing
  auth_detail = "",
  login_term = nil,
  login_timer = nil,
}

-- One entry per Grok tab.
local check_layout
local schedule_check
local set_busy
local clear_busy_later
local read_layout
local split_then
local is_grok_key

local layout = {
  scheduled = false,  -- a check is already queued
  busy = false,       -- a regroup is running; ignore the tab changes it causes
  retries = 0,        -- re-checks while an overlay (quick open, dialog) is open
  warned = false,
  last_ms = 0,        -- duration of the last ttt.debug() + parse, in ms
  had_other = false,  -- a non-Grok tab existed while a Grok tab was open
  busy_token = 0,
}

local sessions = {}     -- tab id -> session
local open_order = {}   -- tab ids, oldest first
local recent_id = nil   -- most recently activated Grok tab
local active_id = nil   -- Grok tab the user activated last (Close Chat / Cancel)
local tick = 0
local active_tick = 0

-- Tab keys of every editor group, read from ttt.debug(); empty when unavailable.
local function open_groups()
  local state = read_layout and read_layout()
  local out = {}
  if not state then return out end
  for _, g in ipairs(state.groups) do out[#out + 1] = g.tabs end
  return out
end

local function redraw_all()
  for _, s in pairs(sessions) do
    if s.open and s.panel then s.panel:redraw() end
  end
end

local function redraw(s)
  if s.panel then s.panel:redraw() end
end

local function add(s, role, text)
  s.messages[#s.messages + 1] = { role = role, text = text or "" }
end

local function tab_title(n)
  if n == 1 then return "Grok" end
  return "Grok " .. n
end

local function session_current(s)
  return s and s.open and sessions[s.id] == s
end

-- Editor tabs that are not a document: plugin tabs ("plugin:<plugin>:<id>",
-- which is also what editor.file_path() returns while a Grok chat tab is
-- active), editor terminals ("terminal:<id>"), Settings and the welcome tab.
local NON_FILE_TABS = { settings = true, welcome = true }

local function is_non_file_tab(path)
  return path == ""
    or NON_FILE_TABS[path] == true
    or path:sub(1, 7) == "plugin:"
    or path:sub(1, 9) == "terminal:"
end

-- The file tab the user was on most recently, with its selection as last seen
-- while that tab was active. Submitting from the chat input happens while the
-- chat tab is active, so editor.file_path() then returns the chat tab's key;
-- ordinary prompts use this remembered file instead of the chat tab.
local last_file = { path = "", selection = "" }
local active_is_file = false

local function current_selection()
  if editor.selection_text then return editor.selection_text() or "" end
  return ""
end

local function note_active_tab(path)
  -- At load there is no event path; read the active tab.
  if path == nil then
    path = editor.file_path and editor.file_path() or ""
  end
  if is_non_file_tab(path) then
    active_is_file = false
    return
  end
  -- While the chat opens, editor.split briefly activates the new split's
  -- empty "untitled" placeholder before the chat tab replaces it. That is
  -- not a file the user went to.
  if layout.busy and (path == "untitled" or path:match("^untitled%-%d+$")) then return end
  active_is_file = true
  last_file = { path = path, selection = current_selection() }
end

-- Called on cursor.change: moving the cursor or extending a selection in the
-- active file updates the remembered selection.
local function note_cursor()
  if not active_is_file then return end
  local path = editor.file_path and editor.file_path() or ""
  if is_non_file_tab(path) then return end
  last_file = { path = path, selection = current_selection() }
end

-- The remembered file, unless it was closed in the background meanwhile.
-- Then another open file tab is used, if there is one.
local function remembered_file()
  if last_file.path == "" then return last_file end
  local groups = open_groups()
  if #groups == 0 then return last_file end
  local other
  for _, tabs in ipairs(groups) do
    for _, key in ipairs(tabs) do
      if key == last_file.path then return last_file end
      if not other and not is_non_file_tab(key) then other = key end
    end
  end
  return { path = other or "", selection = "" }
end

-- Snapshot taken when the user submits, so a file switch during the sign-in
-- check does not change the path or selection that gets sent. While a chat or
-- other non-file tab is active, the most recently active file and its
-- selection are used, so a chat tab key is never sent as the active file.
local function capture_context(include_buffer)
  local path = ""
  if editor.file_path then path = editor.file_path() or "" end
  local selection = ""
  if is_non_file_tab(path) then
    local remembered = remembered_file()
    path = remembered.path
    selection = remembered.selection
  elseif not include_buffer then
    selection = current_selection()
  end
  if include_buffer then selection = "" end
  return {
    path = path,
    selection = selection,
    include_buffer = include_buffer and true or false,
  }
end

local function context_prefix(ctx)
  ctx = ctx or {}
  if ctx.include_buffer and ctx.path ~= "" then
    -- The agent reads the file itself; don't put file contents on the command line.
    return "Active file: @" .. ctx.path .. "\n\n"
  end
  local parts = {}
  if (ctx.path or "") ~= "" then parts[#parts + 1] = "Active file: " .. ctx.path end
  if (ctx.selection or "") ~= "" then parts[#parts + 1] = "Selected text:\n" .. ctx.selection end
  if #parts == 0 then return "" end
  return table.concat(parts, "\n") .. "\n\n"
end

-- Optional fallback only: forward XAI_API_KEY when the user has set it.
local function child_env()
  local key = sys.env and sys.env("XAI_API_KEY") or ""
  if key ~= "" then return { XAI_API_KEY = key } end
  return nil
end

local function looks_missing(result)
  if result.exit_code ~= -1 then return false end
  local e = (result.stderr or ""):lower()
  return e:find("not found", 1, true) ~= nil
    or e:find("no such file", 1, true) ~= nil
    or e:find("executable file", 1, true) ~= nil
end

local function parse_auth(result)
  local out = (result.stdout or "") .. "\n" .. (result.stderr or "")
  if looks_missing(result) then
    return "missing", ""
  end
  if out:find("You are not authenticated", 1, true) then
    return "signed_out", ""
  end
  local host = out:match("You are logged in with ([^\n]-)\n")
  if host then return "account", (host:gsub("%.$", "")) end
  if out:find("You are using XAI_API_KEY", 1, true)
    or out:find("using its own API key", 1, true)
    or out:find("authenticated via deployment key", 1, true) then
    return "apikey", ""
  end
  if out:find("Not signed in", 1, true) then return "signed_out", "" end
  return "unknown", out:sub(1, 300)
end

local send_now -- forward declaration

-- Prompts held while signed out. Skips a tab that is already in its own
-- sign-in check (that check's callback sends the prompt) and a tab that is
-- closed or already running.
local function deliver_pending()
  for _, s in pairs(sessions) do
    local p = s.pending
    if p and not s.preflight and not s.running and session_current(s) then
      s.pending = nil
      send_now(s, p.prompt, p.context)
    end
  end
end

-- Ask the CLI whether someone is signed in. Calls done() afterwards.
local auth_waiters = {}

local function finish_auth(auth)
  if auth == "account" or auth == "apikey" then
    deliver_pending()
  end
  local waiters = auth_waiters
  auth_waiters = {}
  for _, w in ipairs(waiters) do w(auth) end
end

local function check_auth(done, quiet)
  if done then auth_waiters[#auth_waiters + 1] = done end
  if auth_state.auth_busy then return end
  auth_state.auth_busy = true
  if not quiet then
    auth_state.auth = "checking"
    redraw_all()
  end
  local ok, handle = pcall(sys.exec_async, "grok", { "models" }, { env = child_env(), timeout_ms = AUTH_TIMEOUT_MS }, function(result)
    local auth, detail = parse_auth(result)
    if result.timed_out then auth, detail = "unknown", "grok models timed out" end
    auth_state.auth, auth_state.auth_detail = auth, detail or ""
    auth_state.auth_busy = false
    redraw_all()
    finish_auth(auth)
  end)
  if not ok or handle == nil then
    -- grok could not be started (not installed, or not on ttt's PATH).
    auth_state.auth, auth_state.auth_detail = "missing", tostring(handle)
    auth_state.auth_busy = false
    redraw_all()
    finish_auth("missing")
  end
end

local function stop_login_watch()
  if auth_state.login_timer then ttt.clear_interval(auth_state.login_timer) end
  auth_state.login_timer = nil
end

-- Open "grok login" in a ttt terminal tab (browser sign-in with grok.com).
local function sign_in()
  if auth_state.auth == "missing" then
    ttt.notify("Grok Build CLI not found. Install: " .. INSTALL_CMD, "warn")
    return
  end
  if not term.spawn then
    ttt.notify("Run grok login in a terminal, then choose Grok: Check Sign-in.", "warn")
    return
  end
  local id, err = term.spawn{ shell = "grok", args = { "login" }, label = "Grok sign-in", location = "editor" }
  if not id then
    ttt.notify("Could not start grok login: " .. tostring(err), "error")
    return
  end
  auth_state.login_term = id
  term.focus(id)
  -- Poll the sign-in state while the login tab is open.
  stop_login_watch()
  local ticks = 0
  auth_state.login_timer = ttt.set_interval(3000, function()
    ticks = ticks + 1
    local open = false
    if term.list then
      for _, t in ipairs(term.list()) do if t.id == auth_state.login_term then open = true end end
    else
      open = ticks < 100
    end
    check_auth(function(auth)
      if auth == "account" or auth == "apikey" then
        stop_login_watch()
        ttt.notify("Signed in to Grok Build.")
      elseif not open or ticks >= 100 then
        stop_login_watch()
      end
    end, true)
  end)
end

local function offer_sign_in()
  ttt.confirm("You are not signed in to Grok Build. Sign in with your grok.com account now?", function()
    sign_in()
  end)
end

send_now = function(s, prompt, context)
  if not session_current(s) or s.running then return end
  add(s, "user", prompt)
  -- Leave s.input alone. The input handler clears the draft it accepted.
  -- A draft typed while this prompt waited for sign-in must stay.
  s.running = true
  s.status = "Grok is thinking..."
  redraw(s)

  local full = context_prefix(context) .. prompt
  -- No -m: use the model the signed-in account defaults to.
  local args = { "--no-auto-update", "-p", full, "--output-format", "json" }
  -- Resume this tab's own session; the first prompt starts a new one.
  if s.session_id then
    args[#args + 1] = "-r"
    args[#args + 1] = s.session_id
  end

  local started, handle = pcall(sys.exec_async, "grok", args, {
    env = child_env(),
    timeout_ms = TIMEOUT_MS,
    max_output_bytes = 4 * 1024 * 1024,
  }, function(result)
    s.running = false
    s.handle = nil
    local stderr = result.stderr or ""
    local stdout = result.stdout or ""
    local ok, data = pcall(json.decode, stdout)
    if ok and type(data) == "table" and type(data.sessionId) == "string" and data.sessionId ~= "" then
      s.session_id = data.sessionId
    end
    if result.cancelled then
      s.status = "Cancelled"
    elseif result.timed_out then
      add(s, "error", "Timed out.")
      s.status = ""
    elseif looks_missing(result) then
      auth_state.auth = "missing"
      s.status = ""
    elseif result.exit_code ~= 0 then
      -- Assistant text lives in the JSON text field. Only a failed command's
      -- diagnostic output can mean "not signed in"; a successful answer that
      -- mentions that phrase is a normal reply.
      local assistant = ok and type(data) == "table" and type(data.text) == "string" and data.text ~= ""
      local diagnostic = assistant and stderr or (stdout .. "\n" .. stderr)
      if diagnostic:find("Not signed in", 1, true) then
        auth_state.auth = "signed_out"
        add(s, "error", "Not signed in to Grok Build.")
        s.status = ""
        if session_current(s) then offer_sign_in() end
      else
        local msg = stderr ~= "" and stderr or stdout
        add(s, "error", "grok exited with " .. tostring(result.exit_code) .. ":\n" .. msg)
        s.status = ""
      end
    else
      if ok and type(data) == "table" and data.text then
        add(s, "assistant", data.text)
      else
        add(s, "assistant", result.stdout)
      end
      s.status = ""
    end
    redraw(s)
    redraw_all()
  end)
  if not started or handle == nil then
    s.running = false
    auth_state.auth = "missing"
    s.status = ""
    redraw_all()
    return
  end
  s.handle = handle
end

-- Public entry: reserve the tab, snapshot the editor, then check sign-in.
-- Returns true when the prompt was accepted (the input may be cleared).
local function send(s, prompt, include_buffer, context)
  prompt = (prompt or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if prompt == "" or s.running or s.preflight or not session_current(s) then return false end
  if not context then context = capture_context(include_buffer) end
  s.preflight_seq = (s.preflight_seq or 0) + 1
  local token = s.preflight_seq
  s.preflight = token
  s.pending = { prompt = prompt, context = context }
  check_auth(function(auth)
    if s.preflight ~= token then return end
    s.preflight = nil
    if not session_current(s) then
      s.pending = nil
      return
    end
    if auth == "signed_out" then
      offer_sign_in()
      return
    end
    if auth == "missing" then
      s.pending = nil
      ttt.notify("Grok Build CLI not found. Install: " .. INSTALL_CMD, "warn")
      return
    end
    -- account, apikey, or unknown. deliver_pending may already have sent a
    -- prompt that was waiting from an earlier sign-out; this one is still
    -- held because preflight was set.
    local p = s.pending
    s.pending = nil
    if p and not s.running then send_now(s, p.prompt, p.context) end
  end)
  return true
end

local function cancel(s)
  if s and s.handle then s.handle:cancel() end
end

-- Open Grok tabs, oldest first (on_close marks a tab as closed).
local function open_sessions()
  local list = {}
  for _, id in ipairs(open_order) do
    local s = sessions[id]
    if s and s.open then
      list[#list + 1] = s
    end
  end
  return list
end

local function most_recent_open()
  local list = open_sessions()
  if #list == 0 then return nil, list end
  local best = list[1]
  for _, s in ipairs(list) do
    if (s.last_active or 0) >= (best.last_active or 0) then best = s end
  end
  return best, list
end

local function mark_recent(s)
  tick = tick + 1
  s.recent_tick = tick
  recent_id = s.id
  active_tick = active_tick + 1
  s.last_active = active_tick
  active_id = s.id
end

-- The chat lives in editor tabs. ttt has no right sidebar, so the first tab is
-- placed in a right-hand editor split (editor.split), which keeps the left
-- sidebar with the project tree visible. Later tabs join that split.
local make_render
local open_new_tab

-- Lowest tab number that no open Grok tab uses, so the first tab is always
-- "Grok" again once all Grok tabs are closed.
local function free_number()
  local used = {}
  for _, s in pairs(sessions) do
    if s.open then used[s.number] = true end
  end
  local n = 1
  while used[n] do n = n + 1 end
  return n
end

local function new_session_record()
  local n = free_number()
  local s = {
    id = "chat-" .. n,
    number = n,
    title = tab_title(n),
    input = "",
    messages = {},
    running = false,
    handle = nil,
    session_id = nil,
    status = "",
    panel = nil,
    pending = nil,
    open = false,
    recent_tick = 0,
  }
  s.render = make_render(s)
  sessions[s.id] = s
  open_order[#open_order + 1] = s.id
  return s
end

local function tab_options(s, focus)
  return {
    id = s.id,
    title = s.title,
    focus = focus ~= false,
    render = s.render,
    on_close = function()
      s.open = false
      s.panel = nil
      s.pending = nil
      s.preflight = nil
      cancel(s)
      -- A closed tab's id can already belong to a newer tab, so only touch
      -- the shared state when this record is still the current one.
      if sessions[s.id] == s then
        sessions[s.id] = nil
        for i, id in ipairs(open_order) do
          if id == s.id then table.remove(open_order, i) break end
        end
        if recent_id == s.id then recent_id = nil end
        if active_id == s.id then active_id = nil end
      end
      -- If the chat was alone in its split, ttt removes the empty split itself.
    end,
  }
end

-- Non-Grok tabs already open count immediately, so closing the last one
-- before the deferred layout check still auto-closes the chat.
local function remember_other_tabs()
  local state = read_layout()
  if not state then return end
  for _, g in ipairs(state.groups) do
    for _, key in ipairs(g.tabs) do
      if not is_grok_key(key) then
        layout.had_other = true
        return
      end
    end
  end
end

-- Open the first Grok tab in a new right-hand split.
local function open_first_tab(focus)
  local s = new_session_record()
  -- Open the chat in the current group first, then split to the right and
  -- move the chat tab into the new split. Moving a tab into a split whose
  -- only tab is the untouched empty "untitled" placeholder replaces that
  -- placeholder, so the right split shows only the Grok tab.
  layout.had_other = false
  remember_other_tabs()
  ttt.open_tab(tab_options(s, true))
  s.open = true
  mark_recent(s)
  -- editor.split is a no-op under an overlay or at the group limit, and the
  -- new group's rectangle exists only after a frame. Move only once that
  -- group is laid out; otherwise the chat stays in the current group.
  set_busy(true)
  split_then(function(created)
    if not session_current(s) then
      clear_busy_later(50)
      return
    end
    if not created then
      if focus ~= false then ttt.focus_tab(s.id) end
      clear_busy_later(50)
      return
    end
    ttt.focus_tab(s.id)
    ttt.exec_command("editor.moveToOtherGroup")
    if focus ~= false then ttt.focus_tab(s.id) end
    clear_busy_later(150)
  end)
  return s
end

local function open_chat(focus)
  local recent, list = most_recent_open()
  if recent then
    if focus ~= false then ttt.focus_tab(recent.id) end
    mark_recent(recent)
    return recent
  end
  return open_first_tab(focus)
end

-- New session: another Grok tab in the group that holds the Grok tabs.
open_new_tab = function()
  local recent, list = most_recent_open()
  if not recent then
    return open_first_tab(true)
  end
  -- Focus an existing Grok tab first, so open_tab adds the new tab to the
  -- same editor group (open_tab always lands in the active group).
  ttt.focus_tab(recent.id)
  local s = new_session_record()
  ttt.open_tab(tab_options(s, true))
  s.open = true
  mark_recent(s)
  return s
end

local function close_chat()
  -- Close the Grok tab the user activated last, else the most recent.
  local target = active_id and sessions[active_id]
  if not (target and target.open) then target = most_recent_open() end
  if target then ttt.close_tab(target.id) end
end

local function render_auth(panel)
  if auth_state.auth == "checking" then
    panel:label("Checking Grok Build sign-in...", { style = "muted" })
  elseif auth_state.auth == "account" then
    panel:label("Signed in with your Grok account" .. (auth_state.auth_detail ~= "" and (" (" .. auth_state.auth_detail .. ")") or ""), { style = "muted" })
  elseif auth_state.auth == "apikey" then
    panel:label("Using an API key (optional fallback)", { style = "muted" })
  elseif auth_state.auth == "signed_out" then
    panel:label("Not signed in to Grok Build.", { style = "warning" })
    panel:button({ label = "Sign in with grok.com", on_click = sign_in })
    panel:button({ label = "Check again", on_click = function() check_auth() end })
  elseif auth_state.auth == "missing" then
    panel:label("Grok Build CLI (grok) not found.", { style = "warning" })
    panel:label("Install it with:", { style = "muted" })
    panel:label(INSTALL_CMD)
    panel:button({ label = "Check again", on_click = function() check_auth() end })
  end
end

make_render = function(s)
  return function(panel)
    s.panel = panel
    render_auth(panel)
    panel:scrollview({
      follow = true,
      render = function(list)
        for _, m in ipairs(s.messages) do
          local label = m.role == "user" and "**You**" or (m.role == "error" and "**Error**" or "**Grok**")
          list:markdown({ text = label .. "\n\n" .. m.text })
          list:divider()
        end
      end,
    })
    if s.status ~= "" then panel:label(s.status, { style = "muted" }) end
    panel:input({
      value = s.input,
      placeholder = s.running and "Working..." or "Ask Grok Build...",
      on_change = function(v) s.input = v end,
      on_submit = function(v)
        mark_recent(s)
        local text = v or s.input
        if send(s, text, false) then
          s.input = ""
        else
          s.input = text
        end
        redraw(s)
      end,
    })
    -- One row of buttons. The row gets a fixed height of 1: an hstack reports
    -- height 0 otherwise, and the root vstack treats height-0 children as
    -- flexible, which would share the free space with the message scroll view
    -- and push the input and buttons up to the middle.
    -- Buttons keep their label width, but a vstack reports width 0, so each
    -- button is wrapped in a vstack and the row shares its width evenly
    -- between the four wrappers; the button then fills its wrapper.
    panel:hstack({
      gap = 1,
      height = 1,
      render = function(row)
        local function wide_button(label, on_click)
          row:vstack({ render = function(cell)
            cell:button({ label = label, on_click = on_click })
          end })
        end
        local buttons = {
          { "Sign in", function() mark_recent(s); sign_in() end },
          { "Check sign-in", function() mark_recent(s); check_auth() end },
          { "New session", function() mark_recent(s); open_new_tab() end },
          { "Cancel", function() mark_recent(s); cancel(s) end },
        }
        -- Equal shares only when each share fits the longest label
        -- ("Check sign-in" plus padding); otherwise plain label-width buttons,
        -- so narrow panels don't cut labels short.
        local w = panel:size()
        for _, b in ipairs(buttons) do
          if w >= 64 then
            wide_button(b[1], b[2])
          else
            row:button({ label = b[1], on_click = b[2] })
          end
        end
      end,
    })
  end
end

-- Commands act on the Grok tab the user activated last, else the most recent one.
local function command_session()
  local s = active_id and sessions[active_id]
  if s and s.open then return s end
  return most_recent_open()
end

ttt.register({
  commands = {
    { id = "grokBuild.focus", title = "Grok: Open Chat", handler = function()
        open_chat(true)
        if auth_state.auth == "unknown" then check_auth() end
      end },
    { id = "grokBuild.close", title = "Grok: Close Chat", handler = close_chat },
    { id = "grokBuild.signIn", title = "Grok: Sign in", handler = function()
        open_chat(true)
        check_auth(function(auth)
          if auth == "account" or auth == "apikey" then
            ttt.notify("Already signed in to Grok Build.")
          elseif auth ~= "missing" then
            sign_in()
          end
        end)
      end },
    { id = "grokBuild.checkSignIn", title = "Grok: Check Sign-in", handler = function()
        open_chat(false)
        check_auth(function(auth) ttt.notify("Grok Build sign-in: " .. auth) end)
      end },
    { id = "grokBuild.askSelection", title = "Grok: Ask About Selection", handler = function()
        -- Read the file and selection before the chat tab becomes active.
        local context = capture_context(false)
        local s = open_chat(true)
        ttt.command_line.show({
          prefix = "Grok: ",
          on_submit = function(text) send(s, text, false, context) end,
        })
      end },
    { id = "grokBuild.explainFile", title = "Grok: Explain Current File", handler = function()
        local context = capture_context(true)
        local s = open_chat(true)
        send(s, "Explain this file briefly.", true, context)
      end },
    { id = "grokBuild.cancel", title = "Grok: Cancel", handler = function()
        cancel(command_session())
      end },
    { id = "grokBuild.newSession", title = "Grok: New Grok tab", handler = function()
        open_new_tab()
      end },
  },
  keybindings = {
    { key = "ctrl+k g", command = "grokBuild.focus" },
    -- Ctrl+G is Go to Line, and Ctrl+Shift chords are unreliable in many
    -- terminals. Ctrl+K N is free in ttt 1.13.0's default map.
    { key = "ctrl+k n", command = "grokBuild.newSession" },
  },
})

-- Check shortly after load. With --plugin, ttt wires the system API only after
-- the entry file has run, so calling it at load time would fail there.
ttt.set_timeout(300, function() check_auth() end)

-- Clickable status bar item on the right: opens a new Grok tab, same as
-- grokBuild.newSession. Needs the "commands" permission, which is already granted.
-- Registered shortly after load: at startup ttt connects the status bar to
-- installed plugins only after their entry file has run, so a call made
-- directly at load time would be dropped.
ttt.set_timeout(300, function()
  ttt.set_status_item("right", "newTab", "✦ Grok", {
    priority = 50,
    on_click = function() open_new_tab() end,
  })
end)

-- Keep the Grok tabs in their own group, and close them when the last other
-- tab is gone.
--
-- Auto-close runs only when the last non-Grok tab is closed while it is the
-- active tab (code, plain text, untitled, Settings, or a terminal tab). ttt
-- removes that group, and if other tabs had been open while a Grok tab was
-- open, the plugin closes its own Grok tabs. Closing a background tab leaves
-- the Grok tabs open on purpose; the next tab change tidies the layout.
-- If Grok was opened first in an empty editor and no non-Grok tab has been
-- seen since, nothing is closed. Resize, sidebar toggles and idle send no
-- tab.change, so they do not trigger anything.
--
-- Every tab.change (events.editor, sent for every kind of tab) schedules one
-- check 50 ms later, outside the event callback. The check reads ttt's
-- structured debug state with ttt.debug() (no screenshot, no screen capture)
-- and looks at the editor groups in its widget tree:
--  1. Exactly one group, holding Grok tabs and at least one other tab (e.g. the
--     user closed the last file, then opened a new one): split the editor, move
--     the Grok tabs to the new right-hand group, focus the user's tab on the left.
--  2. Two or more groups, and the group that is active in ttt (the one a new
--     file opens in) is the last group, holds Grok tabs, and its active tab is
--     not a Grok tab: that tab (file, plain text, untitled, Settings, terminal,
--     ...) does not belong there, so it is moved to the first group with
--     editor.moveToOtherGroup. From the last group ttt's "other group" wraps
--     around to the first group; ttt focuses the target group by itself.
--  3. Anything else (no Grok tab, only Grok tabs, the active group has no Grok
--     tab, the Grok group is not the last group) is left alone.
-- Only the tab the user just activated is moved, and only Grok tabs are moved
-- in case 1; the user's other tabs are never touched.
local events = require("ttt.events")
local GROK_KEY_PREFIX = "plugin:ttt-grok-build:"

is_grok_key = function(key)
  return type(key) == "string" and key:sub(1, #GROK_KEY_PREFIX) == GROK_KEY_PREFIX
end

local function collect_groups(node, out)
  if type(node) ~= "table" then return out end
  if node.type == "EditorGroup" then out[#out + 1] = node end
  if type(node.children) == "table" then
    for _, child in ipairs(node.children) do collect_groups(child, out) end
  end
  return out
end

-- Read the editor groups from ttt.debug(). The state is one JSON object whose
-- last key is "widget_tree"; only that subtree is decoded, because the rest
-- (buffer text, raw terminal output) can be large and is not needed.
-- Returns { groups = { { tabs, active, ... } }, overlay = bool } or nil, err.
read_layout = function()
  if not ttt.debug then return nil, "ttt.debug is not available" end
  local t0 = os.clock()
  local ok, text, err = pcall(ttt.debug)
  if not ok then return nil, tostring(text) end
  if type(text) ~= "string" or text == "" then return nil, tostring(err or "empty debug state") end
  local tree
  local _, key_end = text:find('"widget_tree":', 1, true)
  if key_end then
    local sub = text:sub(key_end + 1):gsub("%s*}%s*$", "")
    local decoded_ok, decoded = pcall(json.decode, sub)
    if decoded_ok and type(decoded) == "table" then tree = decoded end
  end
  if not tree then
    -- Fallback: decode everything.
    local decoded_ok, decoded = pcall(json.decode, text)
    if decoded_ok and type(decoded) == "table" then tree = decoded.widget_tree end
  end
  if type(tree) ~= "table" then return nil, "no widget tree in the debug state" end
  local groups = {}
  for _, node in ipairs(collect_groups(tree, {})) do
    local props = node.props or {}
    local tabs = {}
    if type(props.tabs) == "table" then
      for _, t in ipairs(props.tabs) do tabs[#tabs + 1] = tostring(t) end
    end
    groups[#groups + 1] = {
      tabs = tabs,
      active = tonumber(props.active_tab) or -1,
      focused = props.active_group == true,
      rect = node.rect,
    }
  end
  -- ttt's top-level "tabs" / "active_tab" describe the active group (the one
  -- new files open in, even when the focus is in the file tree). Find it by
  -- matching those tabs against the groups.
  local top_tabs, top_active
  local ts = text:find('\n  "tabs":', 1, true)
  local te = text:find('\n  "overlay":', 1, true)
  if ts and te and te > ts then
    local chunk = text:sub(ts + 1, te - 1):gsub("[,%s]*$", "")
    local chunk_ok, d = pcall(json.decode, "{" .. chunk .. "}")
    if chunk_ok and type(d) == "table" and type(d.tabs) == "table" then
      top_tabs, top_active = d.tabs, tonumber(d.active_tab)
    end
  end
  local active_group
  if top_tabs then
    local matches = {}
    for i, g in ipairs(groups) do
      if #g.tabs == #top_tabs and g.active == top_active then
        local same = true
        for j, t in ipairs(top_tabs) do
          if type(t) ~= "table" or tostring(t.path) ~= g.tabs[j] then same = false break end
        end
        if same then matches[#matches + 1] = i end
      end
    end
    if #matches == 1 then active_group = matches[1] end
  end
  if not active_group then
    -- Fallback: the group ttt marks as focused, if it is exactly one.
    local found, count = nil, 0
    for i, g in ipairs(groups) do
      if g.focused then found, count = i, count + 1 end
    end
    if count == 1 then active_group = found end
  end
  layout.last_ms = (os.clock() - t0) * 1000
  return {
    groups = groups,
    active_group = active_group,
    overlay = text:find('"overlay":%s*{') ~= nil,
  }
end

local function groups_laid_out(state)
  if not state or #state.groups == 0 then return false end
  for _, g in ipairs(state.groups) do
    local r = g.rect
    if type(r) ~= "table" or (tonumber(r.w) or 0) <= 0 or (tonumber(r.h) or 0) <= 0 then
      return false
    end
  end
  return true
end

-- editor.split does nothing under an overlay or at the group limit, and the
-- new group's rectangle is assigned on the next frame. done(true) only after
-- a new group exists and every group has a rectangle, so moveToOtherGroup's
-- neighbor lookup can see the split that was just created. done(false) leaves
-- the chat in the current group.
split_then = function(done)
  local before = read_layout()
  local before_n = before and #before.groups or nil
  if not before_n or before.overlay then
    done(false)
    return
  end
  ttt.exec_command("editor.split")
  local tries = 0
  local function attempt()
    tries = tries + 1
    local state = read_layout()
    local grew = state and #state.groups > before_n
    if grew and not state.overlay and groups_laid_out(state) then
      done(true)
      return
    end
    if tries >= 6 then
      done(false)
      return
    end
    ttt.set_timeout(50, attempt)
  end
  ttt.set_timeout(50, attempt)
end

-- Move every Grok tab into a new right-hand group, then focus the user's tab
-- that was active. editor.split activates the new empty group; focusing a Grok
-- tab activates the left group again, and editor.moveToOtherGroup moves that
-- active tab to the right-hand group.
local function regroup(info)
  set_busy(true)
  local keep_id = info.active_grok
  if not keep_id then
    local recent = most_recent_open()
    keep_id = recent and recent.id
  end
  ttt.exec_command("editor.split")
  for _, id in ipairs(info.grok_ids) do
    ttt.focus_tab(id)
    ttt.exec_command("editor.moveToOtherGroup")
  end
  if keep_id then ttt.focus_tab(keep_id) end
  -- ttt only knows where the new groups are after the next frame is drawn, so
  -- moving the focus left has to wait a moment.
  ttt.set_timeout(150, function()
    if info.active_grok then
      -- The user was on a Grok tab: leave focus there.
      set_busy(false)
      schedule_check(50)
      return
    end
    ttt.exec_command("focus.editorLeft")
    ttt.set_timeout(100, function()
      -- Moving the Grok tabs out can change which tab is active on the left;
      -- step back to the one that was active.
      local now = read_layout()
      if now and info.active_key then
        for _, g in ipairs(now.groups) do
          local grok_here = false
          local want
          for i, key in ipairs(g.tabs) do
            if is_grok_key(key) then grok_here = true end
            if key == info.active_key then want = i - 1 end
          end
          if want and not grok_here and #g.tabs > 1 and g.active ~= want then
            local n = #g.tabs
            local forward = (want - g.active) % n
            if forward <= n - forward then
              for _ = 1, forward do ttt.exec_command("tab.next") end
            else
              for _ = 1, n - forward do ttt.exec_command("tab.prev") end
            end
            break
          end
        end
      end
      clear_busy_later(100)
    end)
  end)
end

set_busy = function(on)
  layout.busy_token = layout.busy_token + 1
  layout.busy = on
end

clear_busy_later = function(ms)
  local token = layout.busy_token
  ttt.set_timeout(ms, function()
    if layout.busy_token == token then
      layout.busy = false
      schedule_check(50)
    end
  end)
end

-- Two or more groups: move the tab the user just activated out of the Grok
-- group. See the header comment, case 2.
local function move_out_of_grok_group(state)
  local ai = state.active_group
  if not ai or ai ~= #state.groups then return end
  local function has_grok(g)
    for _, key in ipairs(g.tabs) do
      if is_grok_key(key) then return true end
    end
    return false
  end
  local g = state.groups[ai]
  local key = g.tabs[g.active + 1]
  if key == nil or is_grok_key(key) or not has_grok(g) then return end
  -- The first group is where the tab goes, so it must not be a Grok group.
  if has_grok(state.groups[1]) then return end
  set_busy(true)
  ttt.exec_command("editor.moveToOtherGroup")
  clear_busy_later(300)
end

schedule_check = function(delay)
  if layout.scheduled then return end
  if #open_sessions() == 0 then return end
  layout.scheduled = true
  ttt.set_timeout(delay, check_layout)
end

-- Close the plugin's own Grok tabs (auto-close).
local function close_grok_tabs()
  set_busy(true)
  layout.had_other = false
  for _, g in ipairs(open_sessions()) do
    ttt.close_tab(g.id)
  end
  clear_busy_later(300)
end

check_layout = function()
  layout.scheduled = false
  if #open_sessions() == 0 then layout.had_other = false; return end
  if layout.busy then
    -- Look again once the plugin's own moves are done, so a tab change
    -- during them is not lost.
    layout.scheduled = true
    ttt.set_timeout(120, check_layout)
    return
  end
  local state, err = read_layout()
  if not state then
    if not layout.warned then
      layout.warned = true
      ttt.log("warn", "ttt-grok-build: cannot read the editor layout: " .. tostring(err))
    end
    return
  end
  local groks, others = 0, 0
  for _, g in ipairs(state.groups) do
    for _, key in ipairs(g.tabs) do
      if is_grok_key(key) then groks = groks + 1 else others = others + 1 end
    end
  end
  -- Record other tabs even while an overlay delays the move, so a later
  -- snapshot that sees only Grok tabs can still auto-close.
  if others > 0 then layout.had_other = true end
  if state.active_group then
    local g = state.groups[state.active_group]
    local key = g and g.tabs[g.active + 1]
    if is_grok_key(key) then
      local s = sessions[key:sub(#GROK_KEY_PREFIX + 1)]
      if session_current(s) then mark_recent(s) end
    end
  end
  -- editor.split does nothing while an overlay is open; look again shortly.
  if state.overlay then
    if layout.retries < 5 then
      layout.retries = layout.retries + 1
      schedule_check(200)
    end
    return
  end
  layout.retries = 0
  if #state.groups == 1 and groks > 0 and others == 0 and layout.had_other then
    close_grok_tabs()
    return
  end
  if #state.groups >= 2 then
    move_out_of_grok_group(state)
    return
  end
  if #state.groups ~= 1 then return end
  local g = state.groups[1]
  local info = { grok_ids = {}, others = 0 }
  for _, key in ipairs(g.tabs) do
    if is_grok_key(key) then
      info.grok_ids[#info.grok_ids + 1] = key:sub(#GROK_KEY_PREFIX + 1)
    else
      info.others = info.others + 1
    end
  end
  if #info.grok_ids == 0 or info.others == 0 then return end
  local active_key = g.tabs[g.active + 1]
  if is_grok_key(active_key) then
    info.active_grok = active_key:sub(#GROK_KEY_PREFIX + 1)
  else
    info.active_key = active_key
  end
  regroup(info)
end

-- Remember the file tab the user is on, for prompts typed into the chat.
note_active_tab()
events.on("tab.change", function(path)
  note_active_tab(path)
  -- Record a focused Grok tab immediately. A later switch can land before the
  -- deferred layout check, and that check must not be the only record of it.
  -- Tabs are still moved only from schedule_check, outside this callback.
  if is_grok_key(path) then
    local s = sessions[path:sub(#GROK_KEY_PREFIX + 1)]
    if session_current(s) then mark_recent(s) end
  end
  schedule_check(50)
end)

events.on("cursor.change", function()
  note_cursor()
end)

