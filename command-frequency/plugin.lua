local ttt = require("ttt")
local events = require("ttt.events")
local storage = require("ttt.storage")

local STORAGE_PREFIX = "command:"
local COMMAND_PREFIX = "commandFrequency."
local REPORT_ID = "command-frequency.report"
local counts = {}
local report_panel = nil
local last_error = nil

local function report_error(err)
	local message = tostring(err)
	if last_error == message then
		return
	end
	last_error = message
	ttt.log("error", "Command Frequency: " .. message)
end

local function read_counts()
	local ok, keys = pcall(storage.keys)
	if not ok then
		return nil, keys
	end

	local result = {}
	for _, key in ipairs(keys) do
		local id = key:match("^command:(.+)$")
		if id then
			local read_ok, entry = pcall(storage.get, key)
			if not read_ok then
				return nil, entry
			end
			if type(entry) == "table" and tonumber(entry.count) and tonumber(entry.count) > 0 then
				result[id] = {
					count = math.floor(tonumber(entry.count)),
					binding = type(entry.binding) == "string" and entry.binding or "",
					last_seen = type(entry.last_seen) == "string" and entry.last_seen or "",
				}
			end
		end
	end
	return result
end

local function build_rows()
	local ids = {}
	local total = 0
	for id, entry in pairs(counts) do
		table.insert(ids, id)
		total = total + entry.count
	end
	table.sort(ids, function(left, right)
		local left_count = counts[left].count
		local right_count = counts[right].count
		if left_count == right_count then
			return left < right
		end
		return left_count > right_count
	end)

	local rows = {}
	for _, id in ipairs(ids) do
		local entry = counts[id]
		table.insert(rows, {
			tostring(entry.count),
			string.format("%.1f%%", entry.count / total * 100),
			id,
			entry.binding,
		})
	end
	return rows
end

local function show_report()
	local loaded, err = read_counts()
	if not loaded then
		report_error(err)
		return
	end
	counts = loaded
	last_error = nil

	ttt.open_tab({
		id = REPORT_ID,
		title = "Command Frequency",
		on_close = function()
			report_panel = nil
		end,
		render = function(panel)
			report_panel = panel
			panel:table({
				columns = {
					{ label = "Count", width = 8, align = "right" },
					{ label = "Share", width = 8, align = "right" },
					{ label = "Command ID", min_width = 22 },
					{ label = "Binding", min_width = 12 },
				},
				rows = build_rows(),
				empty = "No commands recorded yet",
			})
		end,
	})
end

local function reset_counts()
	local ok, keys = pcall(storage.keys)
	if not ok then
		report_error(keys)
		return
	end
	for _, key in ipairs(keys) do
		if key:match("^command:") then
			local removed, err = pcall(storage.remove, key)
			if not removed then
				report_error(err)
				break
			end
			local id = key:match("^command:(.+)$")
			if id then
				counts[id] = nil
			end
		end
	end
	last_error = nil
	if report_panel then
		report_panel:redraw()
	end
	ttt.notify("Command frequency reset")
end

local function record_command(ev)
	if type(ev) ~= "table" or type(ev.id) ~= "string" then
		return
	end
	local id = ev.id
	if id == "editor.insertText" or id:sub(1, #COMMAND_PREFIX) == COMMAND_PREFIX or id:match("^debug%.commandFrequency%.") then
		return
	end

	local key = STORAGE_PREFIX .. id
	local ok, entry = pcall(storage.get, key)
	if not ok then
		report_error(entry)
		return
	end
	if type(entry) ~= "table" then
		entry = counts[id] or { count = 0 }
	end
	local updated = {
		count = (tonumber(entry.count) or 0) + 1,
		binding = type(ev.binding) == "string" and ev.binding or "",
		last_seen = os.date("%Y-%m-%d %H:%M:%S"),
	}
	local saved, err = pcall(storage.set, key, updated)
	if not saved then
		report_error(err)
		return
	end
	counts[id] = updated
	last_error = nil
	if report_panel then
		report_panel:redraw()
	end
end

events.on("command.execute", record_command)

ttt.register({
	commands = {
		{ id = "commandFrequency.show", title = "Command Frequency: Show", handler = show_report },
		{ id = "commandFrequency.reset", title = "Command Frequency: Reset", handler = reset_counts },
	},
})