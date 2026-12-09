local ttt = require("ttt")
local sys = require("ttt.system")
local has_automation, automation = pcall(require, "ttt.automation")

local THROTTLE_MS = 1000
local RESTART_AFTER_S = 30
local MAX_BACKOFF_S = 600

local ARGS = {
  "-r", "-o", "-E", "-l", "0.2",
  "--event", "Created", "--event", "Updated", "--event", "Removed",
  "--event", "Renamed", "--event", "MovedFrom", "--event", "MovedTo",
  "--event", "AttributeModified",
  "-e", "/\\.git/", "-e", "/\\.jj/",
}

local proc, watch_key, gen, planning = nil, nil, 0, false
local started, backoff = 0, 0
local throttled, pending = false, false
local missing_notified = false

local function refresh()
  if throttled then
    pending = true
    return
  end
  ttt.refresh_changes()
  throttled = true
  ttt.set_timeout(THROTTLE_MS, function()
    throttled = false
    if pending then
      pending = false
      refresh()
    end
  end)
end

local start

local function stop()
  gen = gen + 1
  if proc then
    proc:kill()
    proc = nil
  end
end

local function on_exit(my_gen, watch, code, stderr)
  if my_gen ~= gen then
    return
  end
  proc = nil
  refresh()
  local reason = "fswatch exited with code " .. tostring(code)
  if stderr ~= "" then
    reason = reason .. ": " .. stderr:gsub("%s+$", "")
  end
  if os.time() - started >= RESTART_AFTER_S then
    backoff = 0
    ttt.log("warn", reason .. ", restarting")
    start(watch)
    return
  end
  backoff = math.min(math.max(backoff * 2, RESTART_AFTER_S), MAX_BACKOFF_S)
  ttt.log("warn", reason .. ", retrying in " .. backoff .. "s")
  ttt.set_timeout(backoff * 1000, function()
    if my_gen == gen and not proc then
      start(watch)
    end
  end)
end

start = function(watch)
  stop()
  if #watch.roots == 0 then
    ttt.log("no git repository in the workspace, not watching")
    return
  end
  local args = {}
  for _, a in ipairs(ARGS) do args[#args + 1] = a end
  for _, pattern in ipairs(watch.excludes) do
    args[#args + 1] = "-e"
    args[#args + 1] = pattern
  end
  args[#args + 1] = "--"
  for _, r in ipairs(watch.roots) do args[#args + 1] = r end
  local my_gen = gen
  local stderr = ""
  local p, err = sys.spawn("fswatch", {
    args = args,
    on_stdout = function() refresh() end,
    on_stderr = function(chunk) stderr = (stderr .. chunk):sub(-500) end,
    on_exit = function(code) on_exit(my_gen, watch, code, stderr) end,
  })
  if not p then
    if not missing_notified then
      missing_notified = true
      ttt.notify("fswatch not found: Changes refreshes on its normal poll", "warn")
      ttt.log("warn", "fswatch: " .. tostring(err))
    end
    return
  end
  proc = p
  started = os.time()
  ttt.log("watching " .. table.concat(watch.roots, ", ") .. ", skipping " .. #watch.excludes .. " ignored directories")
end

local function escape_regex(text)
  return (text:gsub("[%^%$%(%)%.%[%]%*%+%?%{%}%|\\]", "\\%0"))
end

-- Only folders in a git repository are watched, without the directories git
-- ignores: changes there cannot alter Changes, and builds churn them.
local function plan(folders, done)
  local results, remaining = {}, #folders
  if remaining == 0 then
    done({ roots = {}, excludes = {} })
    return
  end
  for i, folder in ipairs(folders) do
    sys.exec_async("git", {
      "-C", folder, "ls-files", "-z", "--others", "--ignored", "--exclude-standard", "--directory",
    }, function(result)
      if result.exit_code == 0 then
        local ignored = {}
        for entry in (result.stdout or ""):gmatch("([^%z]+)") do
          if entry:sub(-1) == "/" then
            ignored[#ignored + 1] = "^" .. escape_regex(folder .. "/" .. entry)
          end
        end
        results[i] = { folder = folder, ignored = ignored }
      end
      remaining = remaining - 1
      if remaining == 0 then
        local watch = { roots = {}, excludes = {} }
        for j = 1, #folders do
          if results[j] then
            watch.roots[#watch.roots + 1] = results[j].folder
            for _, pattern in ipairs(results[j].ignored) do
              watch.excludes[#watch.excludes + 1] = pattern
            end
          end
        end
        done(watch)
      end
    end)
  end
end

-- Runs on every tick, so a changed .gitignore, a new ignored directory or a
-- failed git query is picked up on the next one.
local function sync()
  if planning then
    return
  end
  planning = true
  automation.run("session", "", function(session, err)
    if err or type(session) ~= "table" then
      planning = false
      return
    end
    local folders = {}
    for _, path in ipairs(session.workspaces or {}) do
      folders[#folders + 1] = path
    end
    plan(folders, function(watch)
      planning = false
      local key = table.concat(watch.roots, "\n") .. "\n\n" .. table.concat(watch.excludes, "\n")
      if key == watch_key then
        return
      end
      watch_key = key
      backoff = 0
      start(watch)
    end)
  end)
end

-- A timer that fires before the host finishes loading the plugin is dropped,
-- so retry until the first tick is delivered.
local boot
boot = ttt.set_interval(250, function()
  ttt.clear_interval(boot)
  if not (has_automation and sys.spawn and ttt.refresh_changes) then
    ttt.notify("fswatch plugin needs a newer ttt, not watching", "warn")
    return
  end
  sync()
  ttt.set_interval(10000, sync)
end)
