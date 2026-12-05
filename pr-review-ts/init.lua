--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]

local ____modules = {}
local ____moduleCache = {}
local ____originalRequire = require
local function require(file, ...)
    if ____moduleCache[file] then
        return ____moduleCache[file].value
    end
    if ____modules[file] then
        local module = ____modules[file]
        local value = nil
        if (select("#", ...) > 0) then value = module(...) else value = module(file) end
        ____moduleCache[file] = { value = value }
        return value
    else
        if ____originalRequire then
            return ____originalRequire(file)
        else
            error("module '" .. file .. "' not found")
        end
    end
end
____modules = {
["lualib_bundle"] = function(...) 
local function __TS__ArraySort(self, compareFn)
    if compareFn ~= nil then
        table.sort(
            self,
            function(a, b) return compareFn(nil, a, b) < 0 end
        )
    else
        table.sort(self)
    end
    return self
end

local function __TS__ObjectAssign(target, ...)
    local sources = {...}
    for i = 1, #sources do
        local source = sources[i]
        if type(source) == "table" then
            for key in pairs(source) do
                target[key] = source[key]
            end
        end
    end
    return target
end

local function __TS__StringPosition(position, length)
    if position ~= position then
        return 0
    end
    if position >= length then
        return length
    end
    if position <= -length then
        return -length
    end
    return position >= 0 and math.floor(position) or math.ceil(position)
end

local function __TS__StringStartsWith(self, searchString, position)
    position = position == nil and 0 or __TS__StringPosition(position, #self)
    if position < 0 then
        position = 0
    end
    return string.sub(self, position + 1, #searchString + position) == searchString
end

local function __TS__StringSlice(self, start, ____end)
    start = start == nil and 0 or __TS__StringPosition(start, #self)
    if ____end ~= nil then
        ____end = __TS__StringPosition(____end, #self)
    end
    if start >= 0 then
        start = start + 1
    end
    if ____end ~= nil and ____end < 0 then
        ____end = ____end - 1
    end
    return string.sub(self, start, ____end)
end

local function __TS__StringIncludes(self, searchString, position)
    position = position == nil and 0 or __TS__StringPosition(position, #self)
    if position < 0 then
        position = 0
    end
    local index = string.find(self, searchString, position + 1, true)
    return index ~= nil
end

local function __TS__New(target, ...)
    local instance = setmetatable({}, target.prototype)
    instance:____constructor(...)
    return instance
end

local function __TS__Class(self)
    local c = {prototype = {}}
    c.prototype.__index = c.prototype
    c.prototype.constructor = c
    return c
end

local function __TS__ClassExtends(target, base)
    target.____super = base
    local staticMetatable = setmetatable({__index = base}, base)
    setmetatable(target, staticMetatable)
    local baseMetatable = getmetatable(base)
    if baseMetatable then
        if type(baseMetatable.__index) == "function" then
            staticMetatable.__index = baseMetatable.__index
        end
        if type(baseMetatable.__newindex) == "function" then
            staticMetatable.__newindex = baseMetatable.__newindex
        end
    end
    setmetatable(target.prototype, base.prototype)
    if type(base.prototype.__index) == "function" then
        target.prototype.__index = base.prototype.__index
    end
    if type(base.prototype.__newindex) == "function" then
        target.prototype.__newindex = base.prototype.__newindex
    end
    if type(base.prototype.__tostring) == "function" then
        target.prototype.__tostring = base.prototype.__tostring
    end
end

local Error, RangeError, ReferenceError, SyntaxError, TypeError, URIError
do
    local function getErrorStack(self, constructor)
        if debug == nil then
            return nil
        end
        local level = 1
        while true do
            local info = debug.getinfo(level, "f")
            level = level + 1
            if not info then
                level = 1
                break
            elseif info.func == constructor then
                break
            end
        end
        if __TS__StringIncludes(_VERSION, "Lua 5.0") then
            return debug.traceback(("[Level " .. tostring(level)) .. "]")
        elseif _VERSION == "Lua 5.1" then
            return string.sub(
                debug.traceback("", level),
                2
            )
        else
            return debug.traceback(nil, level)
        end
    end
    local function wrapErrorToString(self, getDescription)
        return function(self)
            local description = getDescription(self)
            local caller = debug.getinfo(3, "f")
            local isClassicLua = __TS__StringIncludes(_VERSION, "Lua 5.0")
            if isClassicLua or caller and caller.func ~= error then
                return description
            else
                return (description .. "\n") .. tostring(self.stack)
            end
        end
    end
    local function initErrorClass(self, Type, name)
        Type.name = name
        return setmetatable(
            Type,
            {__call = function(____, _self, message) return __TS__New(Type, message) end}
        )
    end
    local ____initErrorClass_1 = initErrorClass
    local ____class_0 = __TS__Class()
    ____class_0.name = ""
    function ____class_0.prototype.____constructor(self, message)
        if message == nil then
            message = ""
        end
        self.message = message
        self.name = "Error"
        self.stack = getErrorStack(nil, __TS__New)
        local metatable = getmetatable(self)
        if metatable and not metatable.__errorToStringPatched then
            metatable.__errorToStringPatched = true
            metatable.__tostring = wrapErrorToString(nil, metatable.__tostring)
        end
    end
    function ____class_0.prototype.__tostring(self)
        return self.message ~= "" and (self.name .. ": ") .. self.message or self.name
    end
    Error = ____initErrorClass_1(nil, ____class_0, "Error")
    local function createErrorClass(self, name)
        local ____initErrorClass_3 = initErrorClass
        local ____class_2 = __TS__Class()
        ____class_2.name = ____class_2.name
        __TS__ClassExtends(____class_2, Error)
        function ____class_2.prototype.____constructor(self, ...)
            ____class_2.____super.prototype.____constructor(self, ...)
            self.name = name
        end
        return ____initErrorClass_3(nil, ____class_2, name)
    end
    RangeError = createErrorClass(nil, "RangeError")
    ReferenceError = createErrorClass(nil, "ReferenceError")
    SyntaxError = createErrorClass(nil, "SyntaxError")
    TypeError = createErrorClass(nil, "TypeError")
    URIError = createErrorClass(nil, "URIError")
end

local function __TS__ObjectGetOwnPropertyDescriptors(object)
    local metatable = getmetatable(object)
    if not metatable then
        return {}
    end
    return rawget(metatable, "_descriptors") or ({})
end

local function __TS__Delete(target, key)
    local descriptors = __TS__ObjectGetOwnPropertyDescriptors(target)
    local descriptor = descriptors[key]
    if descriptor then
        if not descriptor.configurable then
            error(
                __TS__New(
                    TypeError,
                    ((("Cannot delete property " .. tostring(key)) .. " of ") .. tostring(target)) .. "."
                ),
                0
            )
        end
        descriptors[key] = nil
        return true
    end
    target[key] = nil
    return true
end

local function __TS__ArrayMap(self, callbackfn, thisArg)
    local result = {}
    for i = 1, #self do
        result[i] = callbackfn(thisArg, self[i], i - 1, self)
    end
    return result
end

local function __TS__ObjectValues(obj)
    local result = {}
    local len = 0
    for key in pairs(obj) do
        len = len + 1
        result[len] = obj[key]
    end
    return result
end

local __TS__StringSplit
do
    local sub = string.sub
    local find = string.find
    function __TS__StringSplit(source, separator, limit)
        if limit == nil then
            limit = 4294967295
        else
            limit = math.floor(limit) % 4294967296
            if limit < 0 then
                limit = limit + 4294967296
            end
        end
        if limit ~= limit or limit == 0 then
            return {}
        end
        local result = {}
        local resultIndex = 1
        if separator == nil or separator == "" then
            for i = 1, math.min(#source, limit) do
                result[resultIndex] = sub(source, i, i)
                resultIndex = resultIndex + 1
            end
        else
            local currentPos = 1
            while resultIndex <= limit do
                local startPos, endPos = find(source, separator, currentPos, true)
                if not startPos then
                    break
                end
                result[resultIndex] = sub(source, currentPos, startPos - 1)
                resultIndex = resultIndex + 1
                currentPos = endPos + 1
            end
            if resultIndex <= limit then
                result[resultIndex] = sub(source, currentPos)
            end
        end
        return result
    end
end

local function __TS__ArrayIsArray(value)
    return type(value) == "table" and (value[1] ~= nil or next(value) == nil)
end

local function __TS__ArraySome(self, callbackfn, thisArg)
    for i = 1, #self do
        if callbackfn(thisArg, self[i], i - 1, self) then
            return true
        end
    end
    return false
end

local function __TS__CountVarargs(...)
    return select("#", ...)
end

local function __TS__SparseArrayNew(...)
    local sparseArray = {...}
    sparseArray.sparseLength = __TS__CountVarargs(...)
    return sparseArray
end

local function __TS__SparseArrayPush(sparseArray, ...)
    local args = {...}
    local argsLen = __TS__CountVarargs(...)
    local listLen = sparseArray.sparseLength
    for i = 1, argsLen do
        sparseArray[listLen + i] = args[i]
    end
    sparseArray.sparseLength = listLen + argsLen
end

local function __TS__SparseArraySpread(sparseArray)
    local _unpack = unpack or table.unpack
    return _unpack(sparseArray, 1, sparseArray.sparseLength)
end

local function __TS__ArrayFindIndex(self, callbackFn, thisArg)
    for i = 1, #self do
        if callbackFn(thisArg, self[i], i - 1, self) then
            return i - 1
        end
    end
    return -1
end

local function __TS__ArraySplice(self, ...)
    local args = {...}
    local len = #self
    local actualArgumentCount = __TS__CountVarargs(...)
    local start = args[1]
    local deleteCount = args[2]
    if start < 0 then
        start = len + start
        if start < 0 then
            start = 0
        end
    elseif start > len then
        start = len
    end
    local itemCount = actualArgumentCount - 2
    if itemCount < 0 then
        itemCount = 0
    end
    local actualDeleteCount
    if actualArgumentCount == 0 then
        actualDeleteCount = 0
    elseif actualArgumentCount == 1 then
        actualDeleteCount = len - start
    else
        actualDeleteCount = deleteCount or 0
        if actualDeleteCount < 0 then
            actualDeleteCount = 0
        end
        if actualDeleteCount > len - start then
            actualDeleteCount = len - start
        end
    end
    local out = {}
    for k = 1, actualDeleteCount do
        local from = start + k
        if self[from] ~= nil then
            out[k] = self[from]
        end
    end
    if itemCount < actualDeleteCount then
        for k = start + 1, len - actualDeleteCount do
            local from = k + actualDeleteCount
            local to = k + itemCount
            if self[from] then
                self[to] = self[from]
            else
                self[to] = nil
            end
        end
        for k = len - actualDeleteCount + itemCount + 1, len do
            self[k] = nil
        end
    elseif itemCount > actualDeleteCount then
        for k = len - actualDeleteCount, start + 1, -1 do
            local from = k + actualDeleteCount
            local to = k + itemCount
            if self[from] then
                self[to] = self[from]
            else
                self[to] = nil
            end
        end
    end
    local j = start + 1
    for i = 3, actualArgumentCount do
        self[j] = args[i]
        j = j + 1
    end
    for k = #self, len - actualDeleteCount + itemCount + 1, -1 do
        self[k] = nil
    end
    return out
end

local function __TS__ArrayFilter(self, callbackfn, thisArg)
    local result = {}
    local len = 0
    for i = 1, #self do
        if callbackfn(thisArg, self[i], i - 1, self) then
            len = len + 1
            result[len] = self[i]
        end
    end
    return result
end

local __TS__StringGetSubstitution
do
    local sub = string.sub
    local find = string.find
    function __TS__StringGetSubstitution(matched, source, position, replacement)
        if not ({find(replacement, "$", nil, true)}) then
            return replacement
        end
        local parts = {}
        local partsIndex = 1
        local literalStart = 1
        local searchFrom = 1
        while true do
            local dollar = find(replacement, "$", searchFrom, true)
            if not dollar then
                break
            end
            local next = sub(replacement, dollar + 1, dollar + 1)
            local expansion
            if next == "$" then
                expansion = "$"
            elseif next == "&" then
                expansion = matched
            elseif next == "`" then
                expansion = sub(source, 1, position - 1)
            elseif next == "'" then
                expansion = sub(source, position + #matched)
            end
            if expansion == nil then
                searchFrom = dollar + 1
            else
                parts[partsIndex] = sub(replacement, literalStart, dollar - 1)
                parts[partsIndex + 1] = expansion
                partsIndex = partsIndex + 2
                literalStart = dollar + 2
                searchFrom = dollar + 2
            end
        end
        parts[partsIndex] = sub(replacement, literalStart)
        return table.concat(parts)
    end
end

local __TS__StringReplace
do
    local sub = string.sub
    function __TS__StringReplace(source, searchValue, replaceValue)
        local startPos, endPos = string.find(source, searchValue, nil, true)
        if not startPos then
            return source
        end
        local before = sub(source, 1, startPos - 1)
        local replacement = type(replaceValue) == "string" and __TS__StringGetSubstitution(searchValue, source, startPos, replaceValue) or replaceValue(nil, searchValue, startPos - 1, source)
        local after = sub(source, endPos + 1)
        return (before .. replacement) .. after
    end
end

local function __TS__ArrayReverse(self)
    local i = 1
    local j = #self
    while i < j do
        local temp = self[j]
        self[j] = self[i]
        self[i] = temp
        i = i + 1
        j = j - 1
    end
    return self
end

local function __TS__ArrayReduce(self, callbackFn, ...)
    local len = #self
    local k = 0
    local accumulator = nil
    if __TS__CountVarargs(...) ~= 0 then
        accumulator = ...
    elseif len > 0 then
        accumulator = self[1]
        k = 1
    else
        error("Reduce of empty array with no initial value", 0)
    end
    for i = k + 1, len do
        accumulator = callbackFn(
            nil,
            accumulator,
            self[i],
            i - 1,
            self
        )
    end
    return accumulator
end

local function __TS__Number(value)
    local valueType = type(value)
    if valueType == "number" then
        return value
    elseif valueType == "string" then
        local numberValue = tonumber(value)
        if numberValue then
            return numberValue
        end
        if value == "Infinity" then
            return math.huge
        end
        if value == "-Infinity" then
            return -math.huge
        end
        local stringWithoutSpaces = string.gsub(value, "%s", "")
        if stringWithoutSpaces == "" then
            return 0
        end
        return 0 / 0
    elseif valueType == "boolean" then
        return value and 1 or 0
    else
        return 0 / 0
    end
end

local function __TS__ArrayFind(self, predicate, thisArg)
    for i = 1, #self do
        local elem = self[i]
        if predicate(thisArg, elem, i - 1, self) then
            return elem
        end
    end
    return nil
end

return {
  __TS__ArraySort = __TS__ArraySort,
  __TS__ObjectAssign = __TS__ObjectAssign,
  __TS__StringStartsWith = __TS__StringStartsWith,
  __TS__StringSlice = __TS__StringSlice,
  __TS__Delete = __TS__Delete,
  __TS__ArrayMap = __TS__ArrayMap,
  __TS__ObjectValues = __TS__ObjectValues,
  __TS__StringSplit = __TS__StringSplit,
  __TS__ArrayIsArray = __TS__ArrayIsArray,
  __TS__ArraySome = __TS__ArraySome,
  __TS__SparseArrayNew = __TS__SparseArrayNew,
  __TS__SparseArrayPush = __TS__SparseArrayPush,
  __TS__SparseArraySpread = __TS__SparseArraySpread,
  __TS__ArrayFindIndex = __TS__ArrayFindIndex,
  __TS__ArraySplice = __TS__ArraySplice,
  __TS__ArrayFilter = __TS__ArrayFilter,
  __TS__StringReplace = __TS__StringReplace,
  __TS__ArrayReverse = __TS__ArrayReverse,
  __TS__ArrayReduce = __TS__ArrayReduce,
  __TS__Number = __TS__Number,
  __TS__ArrayFind = __TS__ArrayFind
}
 end,
["sdk.widgets"] = function(...) 
--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]
local ____exports = {}
return ____exports
 end,
["sdk.jsx"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__ArraySort = ____lualib.__TS__ArraySort
local __TS__ObjectAssign = ____lualib.__TS__ObjectAssign
local ____exports = {}
function ____exports.h(____type, props, ...)
    local compact = {}
    local count = select("#", ...)
    if count == 0 then
        local child = props and props.children
        if child ~= nil and child ~= nil then
            compact[#compact + 1] = child
        end
    end
    do
        local i = 1
        while i <= count do
            local child = select(i, ...)
            if child ~= nil and child ~= nil and child ~= false and child ~= true then
                compact[#compact + 1] = child
            end
            i = i + 1
        end
    end
    return {type = ____type, props = props or ({}), children = compact}
end
function ____exports.Fragment(props)
    return props.children
end
local function widget(panel, name, props)
    panel[name](panel, props)
end
function ____exports.render(panel, child)
    if child == nil or child == nil or type(child) == "boolean" then
        return
    end
    if type(child) == "string" or type(child) == "number" then
        panel:label({text = tostring(child)})
    else
        local element = child
        if element.type == nil then
            local entries = {}
            for index, item in pairs(child) do
                if type(index) == "number" then
                    entries[#entries + 1] = {index = index, child = item}
                end
            end
            __TS__ArraySort(
                entries,
                function(____, a, b) return a.index - b.index end
            )
            for ____, entry in ipairs(entries) do
                ____exports.render(panel, entry.child)
            end
            return
        end
        if type(element.type) == "function" then
            ____exports.render(
                panel,
                element.type(__TS__ObjectAssign({}, element.props, {children = element.children}))
            )
            return
        end
        local name = element.type
        if name == "vstack" or name == "hstack" or name == "box" or name == "scrollview" then
            widget(
                panel,
                name,
                __TS__ObjectAssign(
                    {},
                    element.props,
                    {render = function(p)
                        for ____, item in ipairs(element.children) do
                            ____exports.render(p, item)
                        end
                    end}
                )
            )
        else
            if #element.children > 0 then
                error(name .. " does not accept children; use its text or label property")
            end
            widget(panel, name, element.props)
        end
    end
end
function ____exports.view(component)
    return function(panel) return ____exports.render(
        panel,
        component(panel)
    ) end
end
return ____exports
 end,
["src.model"] = function(...) 
--[[ Generated with https://github.com/TypeScriptToLua/TypeScriptToLua ]]
local ____exports = {}
____exports.state = {
    url = "",
    repo = "",
    prs = {},
    saved = {},
    prState = "open",
    single = false,
    loading = false,
    error = "",
    listGeneration = 0,
    openGeneration = 0,
    ciTabs = {}
}
function ____exports.redraw()
    local ____opt_0 = ____exports.state.sidebar
    if ____opt_0 ~= nil then
        ____opt_0:redraw()
    end
end
return ____exports
 end,
["src.github"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__StringStartsWith = ____lualib.__TS__StringStartsWith
local __TS__StringSlice = ____lualib.__TS__StringSlice
local ____exports = {}
local sys = require("ttt.system")
local json = require("ttt.json")
local ttt = require("ttt")
local ____model = require("src.model")
local state = ____model.state
local redraw = ____model.redraw
function ____exports.gh(args, body, callback)
    sys.exec_async(
        "gh",
        args,
        {stdin = body or ""},
        function(result)
            callback(result.stdout, result.exit_code ~= 0 and (result.stderr ~= "" and result.stderr or result.stdout) or nil)
            redraw()
        end
    )
end
function ____exports.decode(text)
    local ok, result = pcall(json.decode, text)
    return ok and result ~= nil and ({value = result}) or ({error = "GitHub returned invalid JSON"})
end
function ____exports.lines(text)
    local result = {}
    for line in string.gmatch(text, "[^\r\n]+") do
        result[#result + 1] = line
    end
    return result
end
function ____exports.replace(text, pattern, replacement)
    local result = string.gsub(text, pattern, replacement)
    return result
end
function ____exports.trim(text)
    return ____exports.replace(text, "^%s*(.-)%s*$", "%1")
end
function ____exports.trimEnd(text)
    return ____exports.replace(text, "%s+$", "")
end
function ____exports.repository(raw)
    local text = ____exports.trim(raw)
    for ____, prefix in ipairs({"https://github.com/", "http://github.com/", "github.com/"}) do
        if __TS__StringStartsWith(text, prefix) then
            text = __TS__StringSlice(text, #prefix)
            break
        end
    end
    text = ____exports.replace(
        ____exports.replace(text, "/+$", ""),
        "%.git$",
        ""
    )
    local owner, name, number = string.match(text, "^([%w_.-]+)/([%w_.-]+)/pull/(%d+)$")
    if not owner then
        owner, name = string.match(text, "^([%w_.-]+)/([%w_.-]+)$")
    end
    if owner and name and owner ~= "." and name ~= "." and name ~= ".." then
        return {
            repo = (owner .. "/") .. name,
            number = tonumber(number)
        }
    end
end
function ____exports.fail(message)
    state.error = ____exports.trimEnd(message)
    ttt.log("error", state.error)
    redraw()
end
return ____exports
 end,
["src.ci"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__ObjectAssign = ____lualib.__TS__ObjectAssign
local __TS__ArraySort = ____lualib.__TS__ArraySort
local __TS__Delete = ____lualib.__TS__Delete
local __TS__ArrayMap = ____lualib.__TS__ArrayMap
local __TS__ObjectValues = ____lualib.__TS__ObjectValues
local ____exports = {}
local ttt = require("ttt")
local ____jsx = require("sdk.jsx")
local h = ____jsx.h
local Fragment = ____jsx.Fragment
local view = ____jsx.view
local ____model = require("src.model")
local state = ____model.state
local ____github = require("src.github")
local gh = ____github.gh
local decode = ____github.decode
local lines = ____github.lines
local pending = {icon = "◷", style = "muted", label = "Pending", bucket = "pending"}
local statuses = {
    success = {icon = "✓", style = "success", label = "Passed", bucket = "passed"},
    in_progress = __TS__ObjectAssign({}, pending, {label = "Running"})
}
for ____, ____value in ipairs({
    {"failure", "Failed"},
    {"error", "Failed"},
    {"startup_failure", "Failed"},
    {"timed_out", "Timed out"},
    {"action_required", "Action required"},
    {"stale", "Stale"}
}) do
    local key = ____value[1]
    local label = ____value[2]
    statuses[key] = {icon = "✕", style = "danger", label = label, bucket = "failed"}
end
for ____, ____value in ipairs({{"cancelled", "Cancelled"}, {"skipped", "Skipped"}, {"neutral", "Neutral"}}) do
    local key = ____value[1]
    local label = ____value[2]
    statuses[key] = {icon = "−", style = "muted", label = label, bucket = "skipped"}
end
function ____exports.createCI(repo, number, sha)
    local id = (((("ci:" .. repo) .. "#") .. tostring(number)) .. ":") .. sha
    return state.ciTabs[id] or ({
        id = id,
        repo = repo,
        number = number,
        sha = sha,
        jobs = {},
        errors = {},
        loading = false,
        loaded = false,
        request = 0,
        counts = {passed = 0, pending = 0, failed = 0, skipped = 0}
    })
end
local function live(ci)
    local ____opt_0 = state.current
    return (____opt_0 and ____opt_0.ci) == ci or state.ciTabs[ci.id] == ci
end
function ____exports.refreshCI(ci)
    if ci.loading or not live(ci) then
        return
    end
    ci.loading = true
    local ____ci_2, ____request_3 = ci, "request"
    local ____ci_request_4 = ____ci_2[____request_3] + 1
    ____ci_2[____request_3] = ____ci_request_4
    local request = ____ci_request_4
    local jobs = {}
    local errors = {}
    local remaining = 2
    local base = (("repos/" .. ci.repo) .. "/commits/") .. ci.sha
    for ____, source in ipairs({{path = base .. "/check-runs?filter=latest&per_page=100", query = ".check_runs[] | @json", checks = true}, {path = base .. "/status?per_page=100", query = ".statuses[] | @json", checks = false}}) do
        gh(
            {
                "api",
                "--paginate",
                source.path,
                "--jq",
                source.query
            },
            nil,
            function(text, err)
                if request ~= ci.request then
                    return
                end
                if not live(ci) then
                    ci.request = ci.request + 1
                    ci.loading = false
                    return
                end
                if err then
                    errors[#errors + 1] = err
                else
                    for ____, line in ipairs(lines(text)) do
                        local parsed = decode(line)
                        local job = parsed.value
                        if not job or type(job.name or job.context) ~= "string" then
                            errors[#errors + 1] = parsed.error or "GitHub returned an invalid CI job"
                            break
                        end
                        local ____source_checks_6
                        if source.checks then
                            local ____temp_5
                            if job.status == "completed" then
                                ____temp_5 = job.conclusion
                            else
                                ____temp_5 = job.status
                            end
                            ____source_checks_6 = ____temp_5
                        else
                            ____source_checks_6 = job.state
                        end
                        local status = ____source_checks_6
                        jobs[#jobs + 1] = {name = job.name or job.context, status = statuses[status or ""] or pending}
                    end
                end
                remaining = remaining - 1
                if remaining == 0 then
                    __TS__ArraySort(
                        jobs,
                        function(____, a, b) return string.lower(a.name) < string.lower(b.name) and -1 or (string.lower(a.name) > string.lower(b.name) and 1 or 0) end
                    )
                    ci.jobs = jobs
                    ci.errors = errors
                    ci.loading = false
                    ci.loaded = true
                    ci.counts = {passed = 0, pending = 0, failed = 0, skipped = 0}
                    for ____, job in ipairs(jobs) do
                        local ____ci_counts_7, ____job_status_bucket_8 = ci.counts, job.status.bucket
                        ____ci_counts_7[____job_status_bucket_8] = ____ci_counts_7[____job_status_bucket_8] + 1
                    end
                end
            end
        )
    end
end
function ____exports.ciCounts(ci)
    if not ci.loaded then
        return {{text = "…", style = "muted"}}
    end
    if #ci.errors > 0 then
        return {{text = "!", style = "danger"}}
    end
    local counts = {
        {
            text = tostring(ci.counts.passed),
            style = "success"
        },
        {
            text = tostring(ci.counts.pending),
            style = "warning"
        },
        {
            text = tostring(ci.counts.failed),
            style = "danger"
        }
    }
    if ci.counts.skipped > 0 then
        counts[#counts + 1] = {
            text = tostring(ci.counts.skipped),
            style = "muted"
        }
    end
    return counts
end
function ____exports.openCI()
    local pr = state.current
    if not pr then
        ttt.notify("Open a pull request first")
        return
    end
    local ci = pr.ci
    if state.ciTabs[ci.id] then
        ttt.focus_tab(ci.id)
        return
    end
    state.ciTabs[ci.id] = ci
    ttt.open_tab({
        id = ci.id,
        title = "CI · PR #" .. tostring(pr.number),
        on_close = function()
            __TS__Delete(state.ciTabs, ci.id)
        end,
        render = view(function() return h(
            Fragment,
            nil,
            h(
                "hstack",
                {height = 1, gap = 1, padding_left = 1, padding_right = 1},
                h(
                    "label",
                    {
                        text = (("CI · " .. ci.repo) .. " #") .. tostring(pr.number),
                        style = "bold"
                    }
                ),
                h(
                    "button",
                    {
                        label = "Refresh",
                        disabled = ci.loading,
                        on_click = function() return ____exports.refreshCI(ci) end
                    }
                )
            ),
            h(
                "label",
                {
                    text = ("Commit " .. string.sub(ci.sha, 1, 8)) .. " · Updates every 30s",
                    style = "muted",
                    padding_left = 1
                }
            ),
            h("divider", nil),
            ci.loading and h("label", {text = "Loading CI…", style = "muted", padding_left = 1}),
            __TS__ArrayMap(
                ci.errors,
                function(____, text) return h("label", {text = text, style = "danger", padding_left = 1}) end
            ),
            ci.loaded and not ci.loading and #ci.jobs == 0 and #ci.errors == 0 and h("label", {text = "No CI jobs reported for this commit.", style = "muted", padding_left = 1}),
            h(
                "scrollview",
                nil,
                __TS__ArrayMap(
                    ci.jobs,
                    function(____, job) return h(
                        "hstack",
                        {height = 1, gap = 1, padding_left = 1, padding_right = 1},
                        h("label", {text = job.status.icon, style = job.status.style, width = 2}),
                        h("label", {text = job.name, style = job.status.style}),
                        h("label", {text = job.status.label, style = job.status.style, width = 16})
                    ) end
                )
            )
        ) end)
    })
    ____exports.refreshCI(ci)
end
function ____exports.pollCI()
    if state.current then
        ____exports.refreshCI(state.current.ci)
    end
    for ____, ci in ipairs(__TS__ObjectValues(state.ciTabs)) do
        local ____ci_11 = ci
        if ____ci_11 then
            local ____opt_9 = state.current
            ____ci_11 = ci ~= (____opt_9 and ____opt_9.ci)
        end
        if ____ci_11 then
            ____exports.refreshCI(ci)
        end
    end
end
return ____exports
 end,
["src.comments"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__ArrayMap = ____lualib.__TS__ArrayMap
local __TS__ArraySort = ____lualib.__TS__ArraySort
local __TS__Delete = ____lualib.__TS__Delete
local __TS__StringSplit = ____lualib.__TS__StringSplit
local ____exports = {}
local ttt = require("ttt")
local textWidth = require("ttt.text")
local ____jsx = require("sdk.jsx")
local h = ____jsx.h
local Fragment = ____jsx.Fragment
local view = ____jsx.view
local ____model = require("src.model")
local state = ____model.state
local ____github = require("src.github")
local gh = ____github.gh
local decode = ____github.decode
local lines = ____github.lines
local replace = ____github.replace
local trim = ____github.trim
local trimEnd = ____github.trimEnd
local tabs = {}
local threadsQuery = "query($owner: String!, $name: String!, $number: Int!, $endCursor: String) {\n  repository(owner: $owner, name: $name) { pullRequest(number: $number) {\n    reviewThreads(first: 50, after: $endCursor) {\n      pageInfo { hasNextPage endCursor }\n      nodes { id isResolved path line originalLine viewerCanResolve viewerCanReply\n        comments(first: 50) { pageInfo { hasNextPage } nodes { url author { login } body createdAt } }\n      }\n    }\n  } }\n}"
local resolveMutation = "mutation($id: ID!) { resolveReviewThread(input: {threadId: $id}) { thread { isResolved } } }"
local replyMutation = "mutation($id: ID!, $body: String!) { addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $id, body: $body}) { comment { id } } }"
local function summary(body)
    for ____, line in ipairs(lines(replace(
        replace(body, "<!%-%-.-%-%->", ""),
        "<[^>]*>",
        " "
    ))) do
        local cleaned = trimEnd(replace(
            replace(
                replace(line, "^[%s#>*%-]+", ""),
                "[<>`*]",
                ""
            ),
            "%s+",
            " "
        ))
        if cleaned ~= "" then
            return cleaned
        end
    end
    return ""
end
local function block(author, time, body)
    local safe = string.gsub(
        "\n" .. body,
        "\n(%s*>[^\n]*)",
        function(line) return "\n" .. replace(
            replace(line, "</?details[^>]*>", ""),
            "</?summary[^>]*>",
            ""
        ) end
    )
    return (((("**@" .. author) .. "** · ") .. (time or "")) .. "\n\n") .. string.sub(safe, 2)
end
local function threadEntry(thread)
    local ____opt_0 = thread.comments
    local nodes = ____opt_0 and ____opt_0.nodes or ({})
    local first = nodes[1]
    local ____thread_22 = thread
    local ____temp_23 = first and first.createdAt or ""
    local ____temp_24 = thread.isResolved and "Resolved" or "Open"
    local ____temp_10 = thread.path or "?"
    local ____temp_11 = thread.line or thread.originalLine or "?"
    local ____opt_4 = first and first.author
    local ____temp_25 = (((((____temp_10 .. ":") .. tostring(____temp_11)) .. " · @") .. (____opt_4 and ____opt_4.login or "ghost")) .. ": ") .. summary(first and first.body or "")
    local ____table_concat_result_21 = table.concat(
        __TS__ArrayMap(
            nodes,
            function(____, c)
                local ____block_14 = block
                local ____opt_12 = c.author
                return ____block_14(____opt_12 and ____opt_12.login or "ghost", c.createdAt, c.body or "")
            end
        ),
        "\n\n---\n\n"
    )
    local ____opt_17 = thread.comments
    local ____opt_15 = ____opt_17 and ____opt_17.pageInfo
    return {
        thread = ____thread_22,
        time = ____temp_23,
        tag = ____temp_24,
        summary = ____temp_25,
        body = ____table_concat_result_21 .. (____opt_15 and ____opt_15.hasNextPage and ("\n\nShowing the first 50 comments. [View the complete thread on GitHub](" .. (first and first.url or "")) .. ")" or "")
    }
end
local function markdown(entry, open, version)
    local tag = entry.tag .. string.rep(
        " ",
        math.floor(math.max(
            0,
            8 - textWidth.width(entry.tag)
        ))
    )
    local title = textWidth.truncate((tag .. "  ") .. entry.summary, 72, "…")
    return ((((((("<details data-bulk-version=\"" .. tostring(version)) .. "\"") .. (open and " open" or "")) .. ">\n<summary>") .. title) .. "</summary>\n\n") .. entry.body) .. "\n</details>"
end
function ____exports.openComments()
    local pr = state.current
    if not pr then
        ttt.notify("Open a pull request first")
        return
    end
    local id = (("comments:" .. pr.repo) .. "#") .. tostring(pr.number)
    if tabs[id] then
        ttt.focus_tab(id)
        return
    end
    local comments = {entries = {}, pending = 3, errors = {}, disclosureVersion = 0}
    tabs[id] = comments
    local function sort()
        __TS__ArraySort(
            comments.entries,
            function(____, a, b) return a.time < b.time and -1 or (a.time > b.time and 1 or 0) end
        )
    end
    local function action(entry, args, done)
        local thread = entry.thread
        if thread.busy then
            return
        end
        thread.busy = true
        gh(
            args,
            nil,
            function(_, err)
                if err then
                    ttt.notify(err, "error")
                end
                if tabs[id] ~= comments then
                    return
                end
                thread.busy = false
                if err then
                    local ____comments_errors_26 = comments.errors
                    ____comments_errors_26[#____comments_errors_26 + 1] = err
                    return
                end
                done()
            end
        )
    end
    local function resolve(entry)
        action(
            entry,
            {
                "api",
                "graphql",
                "-f",
                "query=" .. resolveMutation,
                "-f",
                "id=" .. entry.thread.id
            },
            function()
                entry.thread.isResolved = true
                entry.tag = "Resolved"
            end
        )
    end
    local function reply(entry)
        local body = entry.reply or ""
        if trim(body) == "" then
            ttt.notify("Write a reply first")
            return
        end
        action(
            entry,
            {
                "api",
                "graphql",
                "-f",
                "query=" .. replyMutation,
                "-f",
                "id=" .. entry.thread.id,
                "-f",
                "body=" .. body
            },
            function()
                local thread = entry.thread
                if thread.comments == nil then
                    thread.comments = {nodes = {}}
                end
                local ____thread_comments_nodes_27 = thread.comments.nodes
                ____thread_comments_nodes_27[#____thread_comments_nodes_27 + 1] = {author = {login = "you"}, body = body, createdAt = "just now"}
                entry.body = threadEntry(thread).body
                if entry.reply == body then
                    entry.replying = false
                    entry.reply = nil
                end
            end
        )
    end
    local function ThreadRow(____bindingPattern0)
        local entry
        entry = ____bindingPattern0.entry
        local thread = entry.thread
        local ____h_43 = h
        local ____Fragment_41 = Fragment
        local ____h_31 = h
        local ____markdown_30 = markdown
        local ____entry_29 = entry
        local ____comments_expandAll_28 = comments.expandAll
        if ____comments_expandAll_28 == nil then
            ____comments_expandAll_28 = not not thread and not thread.isResolved
        end
        local ____h_31_result_42 = ____h_31(
            "markdown",
            {
                text = ____markdown_30(____entry_29, ____comments_expandAll_28, comments.disclosureVersion),
                padding_left = 1,
                padding_right = 1
            }
        )
        local ____temp_40 = thread and not thread.isResolved
        if ____temp_40 then
            local ____h_39 = h
            local ____Fragment_37 = Fragment
            local ____temp_38 = entry.replying and h(
                "box",
                {
                    border = true,
                    padding_left = 1,
                    padding_right = 1,
                    margin_left = 1,
                    margin_right = 1
                },
                h(
                    "input",
                    {
                        placeholder = "Write a reply…",
                        multiline = true,
                        min_rows = 3,
                        max_rows = 6,
                        autofocus = true,
                        value = entry.reply or "",
                        on_change = function(text)
                            entry.reply = text
                        end
                    }
                )
            )
            local ____h_36 = h
            local ____temp_34 = {height = 1, gap = 1, padding_right = 1}
            local ____h_result_35 = h("label", {text = thread.busy and "Working…" or "", style = "muted", padding_left = thread.busy and 1 or 0})
            local ____temp_33 = not thread.busy
            if ____temp_33 then
                local ____entry_replying_32
                if entry.replying then
                    ____entry_replying_32 = h(
                        Fragment,
                        nil,
                        h(
                            "button",
                            {
                                label = "Cancel",
                                padding_left = 2,
                                padding_right = 2,
                                on_click = function()
                                    entry.replying = false
                                    entry.reply = nil
                                end
                            }
                        ),
                        h(
                            "button",
                            {
                                label = "Send",
                                padding_left = 2,
                                padding_right = 2,
                                on_click = function() return reply(entry) end
                            }
                        )
                    )
                else
                    ____entry_replying_32 = h(
                        Fragment,
                        nil,
                        thread.viewerCanReply and h(
                            "button",
                            {
                                label = "Reply",
                                padding_left = 2,
                                padding_right = 2,
                                on_click = function()
                                    entry.replying = true
                                end
                            }
                        ),
                        thread.viewerCanResolve and h(
                            "button",
                            {
                                label = "Resolve",
                                padding_left = 2,
                                padding_right = 2,
                                on_click = function() return resolve(entry) end
                            }
                        )
                    )
                end
                ____temp_33 = ____entry_replying_32
            end
            ____temp_40 = ____h_39(
                ____Fragment_37,
                nil,
                ____temp_38,
                ____h_36("hstack", ____temp_34, ____h_result_35, ____temp_33)
            )
        end
        return ____h_43(
            ____Fragment_41,
            nil,
            ____h_31_result_42,
            ____temp_40,
            h("divider", nil)
        )
    end
    ttt.open_tab({
        id = id,
        title = "Comments · PR #" .. tostring(pr.number),
        on_close = function()
            if tabs[id] == comments then
                __TS__Delete(tabs, id)
            end
        end,
        render = view(function() return h(
            Fragment,
            nil,
            h(
                "hstack",
                {height = 1, gap = 1, padding_right = 1},
                h(
                    "label",
                    {
                        text = "Comments · PR #" .. tostring(pr.number),
                        style = "bold",
                        padding_left = 1
                    }
                ),
                h(
                    "button",
                    {
                        label = comments.expandAll and "Collapse all" or "Expand all",
                        padding_left = 2,
                        padding_right = 2,
                        on_click = function()
                            comments.expandAll = not comments.expandAll
                            comments.disclosureVersion = comments.disclosureVersion + 1
                        end
                    }
                )
            ),
            h("divider", nil),
            comments.pending > 0 and h("label", {text = "Loading comments…", style = "muted", padding_left = 1}),
            #comments.errors > 0 and h(
                "label",
                {
                    text = table.concat(comments.errors, "\n"),
                    style = "danger",
                    padding_left = 1
                }
            ),
            #comments.entries == 0 and comments.pending == 0 and h("label", {text = "No comments yet.", style = "muted", padding_left = 1}),
            h(
                "scrollview",
                nil,
                __TS__ArrayMap(
                    comments.entries,
                    function(____, entry) return h(ThreadRow, {entry = entry}) end
                )
            )
        ) end)
    })
    for ____, source in ipairs({
        {
            path = ((("repos/" .. pr.repo) .. "/issues/") .. tostring(pr.number)) .. "/comments",
            time = "created_at"
        },
        {
            path = ((("repos/" .. pr.repo) .. "/pulls/") .. tostring(pr.number)) .. "/reviews",
            time = "submitted_at"
        }
    }) do
        gh(
            {
                "api",
                "--paginate",
                source.path,
                "--jq",
                ".[] | @json"
            },
            nil,
            function(text, err)
                if tabs[id] ~= comments then
                    return
                end
                comments.pending = comments.pending - 1
                if err then
                    local ____comments_errors_44 = comments.errors
                    ____comments_errors_44[#____comments_errors_44 + 1] = err
                    return
                end
                for ____, line in ipairs(lines(text)) do
                    local parsed = decode(line)
                    local c = parsed.value
                    if not c then
                        local ____comments_errors_45 = comments.errors
                        ____comments_errors_45[#____comments_errors_45 + 1] = parsed.error
                        break
                    end
                    if type(c.body) == "string" and trim(c.body) ~= "" then
                        local ____opt_46 = c.user
                        local author = ____opt_46 and ____opt_46.login or "ghost"
                        local ____comments_entries_48 = comments.entries
                        ____comments_entries_48[#____comments_entries_48 + 1] = {
                            time = c[source.time] or "",
                            tag = "Comment",
                            summary = (("@" .. author) .. ": ") .. summary(c.body),
                            body = block(author, c[source.time], c.body)
                        }
                    end
                end
                sort()
            end
        )
    end
    local owner, name = unpack(
        __TS__StringSplit(pr.repo, "/"),
        1,
        2
    )
    gh(
        {
            "api",
            "graphql",
            "--paginate",
            "-f",
            "query=" .. threadsQuery,
            "-f",
            "owner=" .. owner,
            "-f",
            "name=" .. name,
            "-F",
            "number=" .. tostring(pr.number),
            "--jq",
            ".data.repository.pullRequest.reviewThreads.nodes[] | @json"
        },
        nil,
        function(text, err)
            if tabs[id] ~= comments then
                return
            end
            comments.pending = comments.pending - 1
            if err then
                local ____comments_errors_49 = comments.errors
                ____comments_errors_49[#____comments_errors_49 + 1] = "Threads: " .. err
                return
            end
            for ____, line in ipairs(lines(text)) do
                local parsed = decode(line)
                if not parsed.value then
                    local ____comments_errors_50 = comments.errors
                    ____comments_errors_50[#____comments_errors_50 + 1] = parsed.error
                    break
                end
                local ____comments_entries_51 = comments.entries
                ____comments_entries_51[#____comments_entries_51 + 1] = threadEntry(parsed.value)
            end
            sort()
        end
    )
end
return ____exports
 end,
["src.pulls"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__ArrayIsArray = ____lualib.__TS__ArrayIsArray
local __TS__ArraySome = ____lualib.__TS__ArraySome
local __TS__SparseArrayNew = ____lualib.__TS__SparseArrayNew
local __TS__SparseArrayPush = ____lualib.__TS__SparseArrayPush
local __TS__SparseArraySpread = ____lualib.__TS__SparseArraySpread
local __TS__ArraySort = ____lualib.__TS__ArraySort
local __TS__ArrayFindIndex = ____lualib.__TS__ArrayFindIndex
local __TS__ArraySplice = ____lualib.__TS__ArraySplice
local __TS__ObjectAssign = ____lualib.__TS__ObjectAssign
local __TS__ArrayFilter = ____lualib.__TS__ArrayFilter
local ____exports = {}
local ttt = require("ttt")
local storage = require("ttt.storage")
local ____model = require("src.model")
local state = ____model.state
local redraw = ____model.redraw
local ____github = require("src.github")
local gh = ____github.gh
local decode = ____github.decode
local repository = ____github.repository
local fail = ____github.fail
local trim = ____github.trim
local ____ci = require("src.ci")
local createCI = ____ci.createCI
local refreshCI = ____ci.refreshCI
function ____exports.updateListItem(number, title, status, isDraft)
    local index = __TS__ArrayFindIndex(
        state.prs,
        function(____, item) return item.number == number end
    )
    if index < 0 then
        return
    end
    if not state.single and (status == "OPEN" and "open" or "closed") ~= state.prState then
        __TS__ArraySplice(state.prs, index, 1)
    else
        __TS__ObjectAssign(state.prs[index + 1], {title = title, state = status, isDraft = isDraft})
    end
end
function ____exports.openPull(number)
    local ____opt_14 = state.review
    if ____opt_14 and ____opt_14.busy then
        return
    end
    local ____state_16, ____openGeneration_17 = state, "openGeneration"
    local ____state_openGeneration_18 = ____state_16[____openGeneration_17] + 1
    ____state_16[____openGeneration_17] = ____state_openGeneration_18
    local generation = ____state_openGeneration_18
    local repo = state.repo
    local ____opt_19 = state.current
    local previous = (____opt_19 and ____opt_19.number) == number and state.current or nil
    state.current = nil
    state.error = ""
    state.opening = number
    local function failed(message)
        state.current = previous
        state.opening = nil
        fail(message)
    end
    gh(
        {
            "api",
            (("repos/" .. repo) .. "/pulls/") .. tostring(number)
        },
        nil,
        function(text, err)
            if generation ~= state.openGeneration then
                return
            end
            if err then
                failed(err)
                return
            end
            local result = decode(text)
            local pr = result.value
            if not pr then
                failed(result.error)
                return
            end
            local ____opt_21 = pr.base
            local ____temp_25 = not (____opt_21 and ____opt_21.sha)
            if not ____temp_25 then
                local ____opt_23 = pr.head
                ____temp_25 = not (____opt_23 and ____opt_23.sha)
            end
            if ____temp_25 then
                failed("GitHub returned missing diff revisions")
                return
            end
            gh(
                {"api", (((("repos/" .. repo) .. "/compare/") .. pr.base.sha) .. "...") .. pr.head.sha, "-H", "Accept: application/vnd.github.diff"},
                nil,
                function(diff, diffError)
                    if generation ~= state.openGeneration then
                        return
                    end
                    if diffError then
                        failed(diffError)
                        return
                    end
                    if trim(diff) == "" then
                        failed("This pull request has no changes to show")
                        return
                    end
                    local id, viewError = ttt.open_changes({
                        id = pr.html_url,
                        title = (("PR #" .. tostring(number)) .. ": ") .. pr.title,
                        description = (((("@" .. pr.user.login) .. " · ") .. pr.html_url) .. "\n\n") .. (pr.body or ""),
                        diff = diff
                    })
                    if not id then
                        failed(viewError or "Could not open changes")
                        return
                    end
                    state.opening = nil
                    local status = pr.merged and "MERGED" or string.upper(pr.state or "unknown")
                    ____exports.updateListItem(number, pr.title, status, pr.draft)
                    local ci = createCI(repo, number, pr.head.sha)
                    state.current = {
                        repo = repo,
                        number = number,
                        title = pr.title,
                        sha = pr.head.sha,
                        tab = id,
                        status = status,
                        comments = (pr.comments or 0) + (pr.review_comments or 0),
                        ci = ci
                    }
                    refreshCI(ci)
                end
            )
        end
    )
end
local merged = {}
function ____exports.markMerged(repo, number, title)
    merged[(repo .. "#") .. tostring(number)] = true
    if state.repo == repo then
        ____exports.updateListItem(number, title, "MERGED", false)
    end
end
local saved = storage.get("saved_repositories")
if type(saved) == "table" and saved ~= nil and __TS__ArrayIsArray(saved) then
    local seen = {}
    for ____, value in ipairs(saved) do
        local ____temp_0
        if type(value) == "string" then
            ____temp_0 = repository(value)
        else
            ____temp_0 = nil
        end
        local parsed = ____temp_0
        if parsed and not seen[string.lower(parsed.repo)] then
            seen[string.lower(parsed.repo)] = true
            local ____state_saved_1 = state.saved
            ____state_saved_1[#____state_saved_1 + 1] = "https://github.com/" .. parsed.repo
        end
    end
end
function ____exports.saveRepository()
    local ____opt_2 = state.current
    local ____temp_6 = ____opt_2 and ____opt_2.repo
    if ____temp_6 == nil then
        local ____opt_4 = repository(state.url)
        ____temp_6 = ____opt_4 and ____opt_4.repo
    end
    local repo = ____temp_6
    if not repo then
        ttt.notify("Load a repository first")
        return
    end
    local url = "https://github.com/" .. repo
    if __TS__ArraySome(
        state.saved,
        function(____, existing) return string.lower(existing) == string.lower(url) end
    ) then
        ttt.notify("Repository already saved")
        return
    end
    local ____array_7 = __TS__SparseArrayNew(unpack(state.saved))
    __TS__SparseArrayPush(____array_7, url)
    local urls = __TS__ArraySort({__TS__SparseArraySpread(____array_7)})
    local ok, err = pcall(storage.set, "saved_repositories", urls)
    if not ok then
        fail(tostring(err))
        return
    end
    state.saved = urls
    ttt.notify("Saved " .. repo)
    redraw()
end
function ____exports.loadPulls(keepCurrent)
    if keepCurrent == nil then
        keepCurrent = false
    end
    local ____opt_8 = state.review
    if ____opt_8 and ____opt_8.busy then
        return
    end
    local parsed = repository(state.url)
    if not parsed then
        fail("Enter a repository or pull request URL")
        return
    end
    local ____keepCurrent_10
    if keepCurrent then
        ____keepCurrent_10 = nil
    else
        ____keepCurrent_10 = parsed.number
    end
    local repo = parsed.repo
    local number = ____keepCurrent_10
    local ____state_11, ____listGeneration_12 = state, "listGeneration"
    local ____state_listGeneration_13 = ____state_11[____listGeneration_12] + 1
    ____state_11[____listGeneration_12] = ____state_listGeneration_13
    local generation = ____state_listGeneration_13
    if not keepCurrent then
        state.openGeneration = state.openGeneration + 1
        state.current = nil
        state.opening = number
    end
    state.repo = repo
    state.prs = {}
    state.single = number ~= nil
    state.error = ""
    state.loading = true
    local fields = "number,title,author,isDraft,state,url"
    gh(
        number ~= nil and ({
            "pr",
            "view",
            tostring(number),
            "--repo",
            repo,
            "--json",
            fields
        }) or ({
            "pr",
            "list",
            "--repo",
            repo,
            "--state",
            state.prState,
            "--limit",
            "100",
            "--json",
            fields
        }),
        nil,
        function(text, err)
            if generation ~= state.listGeneration then
                return
            end
            state.loading = false
            local result = decode(text)
            if err or not result.value then
                state.opening = nil
                fail(err or result.error)
                return
            end
            state.prs = number ~= nil and ({result.value}) or result.value
            for ____, item in ipairs(state.prs) do
                if merged[(repo .. "#") .. tostring(item.number)] then
                    item.state = "MERGED"
                end
            end
            if not state.single and state.prState == "open" then
                state.prs = __TS__ArrayFilter(
                    state.prs,
                    function(____, item) return item.state ~= "MERGED" end
                )
            end
            if number ~= nil then
                ____exports.openPull(number)
            end
        end
    )
end
function ____exports.switchPullState(next)
    if next == state.prState then
        return
    end
    state.prState = next
    if state.repo ~= "" then
        state.url = "https://github.com/" .. state.repo
        ____exports.loadPulls(true)
    end
    redraw()
end
function ____exports.refreshPull()
    if state.current then
        ____exports.openPull(state.current.number)
    else
        ttt.notify("Open a pull request first")
    end
end
return ____exports
 end,
["src.timeline"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__StringReplace = ____lualib.__TS__StringReplace
local __TS__ArrayReverse = ____lualib.__TS__ArrayReverse
local __TS__ArrayFindIndex = ____lualib.__TS__ArrayFindIndex
local __TS__ArrayMap = ____lualib.__TS__ArrayMap
local __TS__Delete = ____lualib.__TS__Delete
local ____exports = {}
local ttt = require("ttt")
local ____jsx = require("sdk.jsx")
local h = ____jsx.h
local Fragment = ____jsx.Fragment
local view = ____jsx.view
local ____model = require("src.model")
local state = ____model.state
local ____github = require("src.github")
local gh = ____github.gh
local decode = ____github.decode
local lines = ____github.lines
local replace = ____github.replace
local tabs = {}
local function person(account, identity)
    return account and account.login and "@" .. account.login or (identity and identity.name or "Unknown")
end
local function date(identity)
    return identity and identity.date and replace(
        __TS__StringReplace(identity.date, "T", " "),
        "Z$",
        " UTC"
    ) or "Unknown"
end
function ____exports.openTimeline()
    local refresh, pr, id, timeline
    function refresh()
        if timeline.loading then
            return
        end
        timeline.loading = true
        timeline.error = ""
        gh(
            {
                "api",
                "--paginate",
                ((("repos/" .. pr.repo) .. "/pulls/") .. tostring(pr.number)) .. "/commits?per_page=100",
                "--jq",
                ".[] | @json"
            },
            nil,
            function(text, err)
                if tabs[id] ~= timeline then
                    return
                end
                timeline.loading = false
                if err then
                    timeline.error = err
                    return
                end
                local commits = {}
                for ____, line in ipairs(lines(text)) do
                    local parsed = decode(line)
                    local item = parsed.value
                    local ____temp_8 = not item or type(item.sha) ~= "string"
                    if not ____temp_8 then
                        local ____opt_6 = item.commit
                        ____temp_8 = type(____opt_6 and ____opt_6.message) ~= "string"
                    end
                    if ____temp_8 then
                        timeline.error = parsed.error or "GitHub returned an invalid commit"
                        return
                    end
                    commits[#commits + 1] = {
                        sha = item.sha,
                        author = person(item.author, item.commit.author),
                        committer = person(item.committer, item.commit.committer),
                        authored = date(item.commit.author),
                        committed = date(item.commit.committer),
                        message = lines(item.commit.message)[1] or "(no message)"
                    }
                end
                local previous = timeline.commits[timeline.selected]
                __TS__ArrayReverse(commits)
                timeline.selected = previous ~= nil and math.max(
                    1,
                    __TS__ArrayFindIndex(
                        commits,
                        function(____, c) return c.sha == previous.sha end
                    ) + 1
                ) or 1
                timeline.commits = commits
                timeline.rows = __TS__ArrayMap(
                    commits,
                    function(____, c) return {
                        c.committed,
                        c.author,
                        c.message,
                        string.sub(c.sha, 1, 8)
                    } end
                )
            end
        )
    end
    pr = state.current
    if not pr then
        ttt.notify("Open a pull request first")
        return
    end
    id = (("timeline:" .. pr.repo) .. "#") .. tostring(pr.number)
    local existing = tabs[id]
    if existing then
        ttt.focus_tab(id)
        existing.refresh()
        return
    end
    timeline = {
        commits = {},
        rows = {},
        loading = false,
        error = "",
        selected = 1,
        refresh = refresh
    }
    tabs[id] = timeline
    ttt.open_tab({
        id = id,
        title = "Timeline · PR #" .. tostring(pr.number),
        on_close = function()
            if tabs[id] == timeline then
                __TS__Delete(tabs, id)
            end
        end,
        render = view(function()
            local selected = timeline.commits[timeline.selected]
            return h(
                Fragment,
                nil,
                h(
                    "hstack",
                    {height = 1, gap = 1, padding_left = 1, padding_right = 1},
                    h(
                        "label",
                        {
                            text = (("Timeline · " .. pr.repo) .. " #") .. tostring(pr.number),
                            style = "bold"
                        }
                    ),
                    h("button", {label = "Refresh", disabled = timeline.loading, on_click = refresh})
                ),
                h(
                    "label",
                    {
                        text = tostring(#timeline.commits) .. " commits · Newest first",
                        style = "muted",
                        padding_left = 1
                    }
                ),
                h("divider", nil),
                timeline.error ~= "" and h(
                    Fragment,
                    nil,
                    h("label", {text = timeline.error, style = "danger", padding_left = 1}),
                    #timeline.commits > 0 and h("label", {text = "Showing previously loaded commits.", style = "muted", padding_left = 1})
                ),
                #timeline.commits >= 250 and h("label", {text = "GitHub limits this list to 250 commits.", style = "muted", padding_left = 1}),
                h(
                    "table",
                    {
                        columns = {{label = "Date", width = 23}, {label = "Author", width = 16}, {label = "Message", min_width = 32}, {label = "Hash", width = 8}},
                        rows = timeline.rows,
                        selected = timeline.selected,
                        loading = timeline.loading,
                        inset = 1,
                        empty = timeline.error ~= "" and "Commits unavailable." or "No commits in this pull request.",
                        on_select = function(index)
                            timeline.selected = index
                        end
                    }
                ),
                selected and h(
                    Fragment,
                    nil,
                    h("divider", nil),
                    h("label", {text = selected.sha, style = "code", padding_left = 1}),
                    h("label", {text = (("Author: " .. selected.author) .. " · ") .. selected.authored, style = "muted", padding_left = 1}),
                    h("label", {text = (("Committer: " .. selected.committer) .. " · ") .. selected.committed, style = "muted", padding_left = 1})
                )
            )
        end)
    })
    refresh()
end
return ____exports
 end,
["src.review"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__StringSplit = ____lualib.__TS__StringSplit
local __TS__ArrayMap = ____lualib.__TS__ArrayMap
local __TS__SparseArrayNew = ____lualib.__TS__SparseArrayNew
local __TS__SparseArrayPush = ____lualib.__TS__SparseArrayPush
local __TS__SparseArraySpread = ____lualib.__TS__SparseArraySpread
local ____exports = {}
local reviewError, finish, mergePull, submitReview, draftForCurrent, closed, startNewReview
local ttt = require("ttt")
local json = require("ttt.json")
local ____jsx = require("sdk.jsx")
local h = ____jsx.h
local Fragment = ____jsx.Fragment
local view = ____jsx.view
local ____model = require("src.model")
local state = ____model.state
local redraw = ____model.redraw
local ____github = require("src.github")
local gh = ____github.gh
local decode = ____github.decode
local trim = ____github.trim
local ____pulls = require("src.pulls")
local markMerged = ____pulls.markMerged
function reviewError(draft, message)
    draft.busy = false
    draft.error = message
    ttt.log("error", message)
    ttt.notify(message, "error")
    redraw()
end
function finish(draft, message)
    draft.busy = false
    if state.review == draft then
        if draft.visible then
            ttt.close_dialog()
        end
        state.review = nil
    end
    ttt.notify(message)
    redraw()
end
function mergePull(draft, method)
    draft.busy = true
    draft.error = ""
    local pr = draft.pr
    local failure = draft.submitted and "Approved; merge failed: " or "Merge failed: "
    gh(
        {
            "api",
            "--method",
            "PUT",
            ((("repos/" .. pr.repo) .. "/pulls/") .. tostring(pr.number)) .. "/merge",
            "--input",
            "-"
        },
        json.encode({sha = pr.sha, merge_method = method}),
        function(text, err)
            if err then
                reviewError(draft, failure .. err)
                return
            end
            local parsed = decode(text)
            local ____opt_0 = parsed.value
            if (____opt_0 and ____opt_0.merged) ~= true then
                local ____reviewError_5 = reviewError
                local ____draft_4 = draft
                local ____opt_2 = parsed.value
                ____reviewError_5(____draft_4, failure .. (____opt_2 and ____opt_2.message or parsed.error or "GitHub refused the merge"))
                return
            end
            markMerged(pr.repo, pr.number, pr.title)
            state.current = nil
            finish(
                draft,
                ((draft.submitted and "Approved and merged" or "Merged") .. " PR #") .. tostring(pr.number)
            )
        end
    )
end
function submitReview(draft, event)
    if draft.busy or draft.submitted then
        return
    end
    if event == "COMMENT" and trim(draft.message) == "" then
        reviewError(draft, "Write a message before commenting")
        return
    end
    draft.busy = true
    draft.error = ""
    local pr = draft.pr
    local merge = draft.merge and event == "APPROVE"
    local message = draft.message
    gh(
        {
            "api",
            (("repos/" .. pr.repo) .. "/pulls/") .. tostring(pr.number)
        },
        nil,
        function(text, err)
            if err then
                reviewError(draft, err)
                return
            end
            local parsed = decode(text)
            local current = parsed.value
            if not current then
                reviewError(draft, parsed.error)
                return
            end
            if current.state ~= "open" or current.head.sha ~= pr.sha then
                reviewError(draft, "PR changed or closed. Reopen it before reviewing.")
                return
            end
            gh(
                {
                    "api",
                    "--method",
                    "POST",
                    ((("repos/" .. pr.repo) .. "/pulls/") .. tostring(pr.number)) .. "/reviews",
                    "--input",
                    "-"
                },
                json.encode({event = event, body = message, commit_id = pr.sha}),
                function(_, submitError)
                    if submitError then
                        reviewError(draft, submitError)
                        return
                    end
                    draft.submitted = true
                    if merge then
                        mergePull(draft, "squash")
                    else
                        finish(
                            draft,
                            ((event == "APPROVE" and "Approved" or "Commented on") .. " PR #") .. tostring(pr.number)
                        )
                    end
                end
            )
        end
    )
end
function draftForCurrent(reuse)
    if reuse == nil then
        reuse = false
    end
    local ____opt_6 = state.review
    if ____opt_6 and ____opt_6.busy then
        return
    end
    if not state.current then
        ttt.notify("Open a pull request first")
        return
    end
    local previous = state.review
    if reuse and (previous and previous.submitted) and previous.pr.repo == state.current.repo and previous.pr.number == state.current.number and previous.pr.sha == state.current.sha then
        return previous
    end
    return {
        pr = state.current,
        message = "",
        merge = false,
        squash = true,
        busy = false,
        submitted = false,
        visible = false,
        error = ""
    }
end
function closed(draft)
    draft.visible = false
    if state.review == draft and not draft.busy and not draft.submitted then
        state.review = nil
    end
end
function startNewReview(draft)
    if draft.busy or state.review ~= draft then
        return
    end
    ttt.close_dialog()
    state.review = nil
    ____exports.openReview()
end
function ____exports.openReview()
    local draft = draftForCurrent(true)
    if not draft then
        return
    end
    local shown = ttt.open_dialog({
        title = "Review PR #" .. tostring(draft.pr.number),
        width = 76,
        height = 14,
        on_close = function() return closed(draft) end,
        render = view(function(panel)
            local ____, height = panel:size()
            local rows = math.max(
                1,
                math.min(6, height - 8)
            )
            local ____h_17 = h
            local ____array_16 = __TS__SparseArrayNew(
                Fragment,
                nil,
                h("label", {text = draft.pr.title, style = "bold"}),
                h("label", {text = draft.busy and "Message · Read only during submission" or (draft.submitted and "Submitted message" or "Message · Enter adds a line"), style = "muted"})
            )
            local ____h_12 = h
            local ____temp_11 = {border = true, height = rows + 2, padding_left = 1, padding_right = 1}
            local ____temp_10
            if draft.busy or draft.submitted then
                ____temp_10 = h(
                    "vstack",
                    nil,
                    __TS__ArrayMap(
                        __TS__StringSplit(draft.message, "\n"),
                        function(____, line) return h("label", {text = line}) end
                    )
                )
            else
                ____temp_10 = h(
                    "input",
                    {
                        placeholder = "Write your review…",
                        prefix = " ",
                        multiline = true,
                        min_rows = rows,
                        max_rows = rows,
                        autofocus = true,
                        value = draft.message,
                        on_change = function(text)
                            draft.message = text
                        end
                    }
                )
            end
            __TS__SparseArrayPush(
                ____array_16,
                ____h_12("box", ____temp_11, ____temp_10),
                h("box", nil),
                h(
                    "checkbox",
                    {
                        label = "Merge after approval (squash)",
                        checked = draft.merge,
                        on_change = function(value)
                            if not draft.busy then
                                draft.merge = value
                            end
                        end
                    }
                ),
                h("label", {text = draft.busy and "Submitting…" or draft.error, style = draft.error ~= "" and "danger" or "muted"})
            )
            local ____h_15 = h
            local ____array_14 = __TS__SparseArrayNew(
                "hstack",
                {height = 2, gap = 1, padding_top = 1},
                h("label", {text = ""}),
                h(
                    "button",
                    {
                        label = "Cancel",
                        padding_left = 2,
                        padding_right = 2,
                        disabled = draft.busy,
                        on_click = function()
                            if not draft.busy then
                                ttt.close_dialog()
                            end
                        end
                    }
                )
            )
            local ____draft_submitted_13
            if draft.submitted then
                ____draft_submitted_13 = h(
                    Fragment,
                    nil,
                    h(
                        "button",
                        {
                            label = "New review",
                            padding_left = 2,
                            padding_right = 2,
                            disabled = draft.busy,
                            on_click = function() return startNewReview(draft) end
                        }
                    ),
                    h(
                        "button",
                        {
                            label = "Retry merge",
                            padding_left = 2,
                            padding_right = 2,
                            disabled = draft.busy,
                            on_click = function()
                                if not draft.busy then
                                    mergePull(draft, "squash")
                                end
                            end
                        }
                    )
                )
            else
                ____draft_submitted_13 = h(
                    Fragment,
                    nil,
                    h(
                        "button",
                        {
                            label = "Comment",
                            padding_left = 2,
                            padding_right = 2,
                            disabled = draft.busy,
                            on_click = function() return submitReview(draft, "COMMENT") end
                        }
                    ),
                    h(
                        "button",
                        {
                            label = draft.merge and "&Approve & merge" or "&Approve",
                            padding_left = 2,
                            padding_right = 2,
                            disabled = draft.busy,
                            on_click = function() return submitReview(draft, "APPROVE") end
                        }
                    )
                )
            end
            __TS__SparseArrayPush(____array_14, ____draft_submitted_13)
            __TS__SparseArrayPush(
                ____array_16,
                ____h_15(__TS__SparseArraySpread(____array_14))
            )
            return ____h_17(__TS__SparseArraySpread(____array_16))
        end)
    })
    if shown then
        draft.visible = true
        state.review = draft
    else
        ttt.notify("Close the current dialog first")
    end
end
function ____exports.openMerge()
    local draft = draftForCurrent(true)
    if not draft then
        return
    end
    local pr = draft.pr
    if pr.status ~= "OPEN" then
        ttt.notify("This pull request is already closed")
        return
    end
    local shown = ttt.open_dialog({
        title = "Merge PR #" .. tostring(pr.number),
        width = 64,
        height = 7,
        on_close = function() return closed(draft) end,
        render = view(function() return h(
            Fragment,
            nil,
            h(
                "label",
                {
                    text = ((("Merge " .. pr.repo) .. "#") .. tostring(pr.number)) .. "?",
                    style = "bold"
                }
            ),
            h("label", {text = pr.title}),
            h(
                "checkbox",
                {
                    label = "Squash merge",
                    checked = draft.squash,
                    on_change = function(value)
                        if not draft.busy then
                            draft.squash = value
                        end
                    end
                }
            ),
            h("label", {text = draft.busy and "Merging…" or draft.error, style = draft.busy and "muted" or "danger"}),
            h(
                "hstack",
                {height = 2, gap = 1, padding_top = 1, align = "right"},
                h(
                    "button",
                    {
                        label = "Cancel",
                        padding_left = 2,
                        padding_right = 2,
                        disabled = draft.busy,
                        on_click = function()
                            if not draft.busy then
                                ttt.close_dialog()
                            end
                        end
                    }
                ),
                h(
                    "button",
                    {
                        label = "Merge",
                        padding_left = 2,
                        padding_right = 2,
                        disabled = draft.busy,
                        on_click = function()
                            if not draft.busy then
                                mergePull(draft, draft.squash and "squash" or "merge")
                            end
                        end
                    }
                )
            )
        ) end)
    })
    if shown then
        draft.visible = true
        state.review = draft
    else
        ttt.notify("Close the current dialog first")
    end
end
return ____exports
 end,
["src.main"] = function(...) 
local ____lualib = require("lualib_bundle")
local __TS__ArrayReduce = ____lualib.__TS__ArrayReduce
local __TS__ArrayMap = ____lualib.__TS__ArrayMap
local __TS__Number = ____lualib.__TS__Number
local __TS__ArrayFind = ____lualib.__TS__ArrayFind
local ____exports = {}
local ttt = require("ttt")
local textWidth = require("ttt.text")
local ____jsx = require("sdk.jsx")
local h = ____jsx.h
local Fragment = ____jsx.Fragment
local view = ____jsx.view
local ____model = require("src.model")
local state = ____model.state
local redraw = ____model.redraw
local ____github = require("src.github")
local repository = ____github.repository
local ____pulls = require("src.pulls")
local loadPulls = ____pulls.loadPulls
local openPull = ____pulls.openPull
local refreshPull = ____pulls.refreshPull
local saveRepository = ____pulls.saveRepository
local switchPullState = ____pulls.switchPullState
local ____ci = require("src.ci")
local ciCounts = ____ci.ciCounts
local openCI = ____ci.openCI
local pollCI = ____ci.pollCI
local ____timeline = require("src.timeline")
local openTimeline = ____timeline.openTimeline
local ____comments = require("src.comments")
local openComments = ____comments.openComments
local ____review = require("src.review")
local openMerge = ____review.openMerge
local openReview = ____review.openReview
local function action(command)
    local actions = {
        comments = openComments,
        review = openReview,
        merge = openMerge,
        refresh = refreshPull,
        ci = openCI,
        timeline = openTimeline,
        ["save-repository"] = saveRepository
    }
    local ____opt_0 = actions[command]
    if ____opt_0 ~= nil then
        ____opt_0()
    end
end
local function CurrentPull(____bindingPattern0)
    local panel
    panel = ____bindingPattern0.panel
    local pr = state.current
    if state.opening ~= nil then
        return h(
            Fragment,
            nil,
            h(
                "box",
                {height = 3},
                h(
                    "label",
                    {
                        text = ("Loading PR #" .. tostring(state.opening)) .. "…",
                        style = "muted",
                        padding_left = 1
                    }
                )
            ),
            h("divider", nil)
        )
    end
    if not pr then
        return h(
            Fragment,
            nil,
            h("box", {height = 3}),
            h("divider", nil)
        )
    end
    local width = panel:size()
    local padding = width >= 36 and 1 or 0
    local counts = ciCounts(pr.ci)
    local countWidth = __TS__ArrayReduce(
        counts,
        function(____, sum, count) return sum + textWidth.width(count.text) end,
        #counts - 1
    )
    return h(
        Fragment,
        nil,
        h(
            "hstack",
            {height = 1, gap = 1, padding_bottom = 1},
            h(
                "label",
                {
                    text = (("#" .. tostring(pr.number)) .. " ") .. pr.title,
                    style = "muted",
                    padding_left = 1
                }
            ),
            h("dropdown", {label = "⋮", entries = {
                {label = "Comments", command = "comments"},
                {label = "Review", command = "review"},
                {label = "Merge", command = "merge"},
                {label = "Refresh", command = "refresh"},
                {label = "CI", command = "ci"},
                {label = "Timeline", command = "timeline"},
                {separator = true},
                {label = "Save repository", command = "save-repository"}
            }, on_menu = action})
        ),
        h(
            "hstack",
            {height = 1, gap = 1, padding_left = 1, padding_right = 1},
            h(
                "button",
                {
                    label = " " .. tostring(pr.comments),
                    padding_left = 1,
                    padding_right = 1,
                    on_click = openComments
                }
            ),
            h("button", {label = "", padding_left = 1, padding_right = 1, on_click = openTimeline}),
            h("button", {label = "", padding_left = 1, padding_right = 1, on_click = openCI}),
            h(
                "box",
                {width = countWidth, height = 1},
                h(
                    "hstack",
                    {height = 1, gap = 1},
                    __TS__ArrayMap(
                        counts,
                        function(____, count) return h(
                            "label",
                            {
                                text = count.text,
                                style = count.style,
                                width = textWidth.width(count.text)
                            }
                        ) end
                    )
                )
            ),
            h("label", {text = ""}),
            h("button", {
                label = "",
                padding_left = padding,
                padding_right = padding,
                disabled = pr.status ~= "OPEN",
                on_click = openMerge
            }),
            h("button", {label = "", padding_left = padding, padding_right = padding, on_click = openReview})
        ),
        h("divider", nil)
    )
end
local function PullList()
    local heading = state.single and "Pull request" or (state.prState == "closed" and "Closed pull requests" or "Open pull requests")
    local count = state.loading and "…" or (#state.prs >= 100 and "100+" or tostring(#state.prs))
    local ____state_opening_4 = state.opening
    if ____state_opening_4 == nil then
        local ____opt_2 = state.current
        ____state_opening_4 = ____opt_2 and ____opt_2.number
    end
    local active = ____state_opening_4
    local ____h_13 = h
    local ____Fragment_12 = Fragment
    local ____temp_5
    if state.repo == "" then
        ____temp_5 = h("box", {height = 2})
    else
        ____temp_5 = h(
            Fragment,
            nil,
            h(
                "hstack",
                {height = 1, gap = 1},
                h("label", {text = heading, style = "muted", padding_left = 1}),
                h(
                    "box",
                    {width = textWidth.width(count)},
                    h("label", {text = count, style = "muted"})
                ),
                h("dropdown", {label = "⋮", entries = {{label = "Open", command = "open", checked = state.prState == "open"}, {label = "Closed", command = "closed", checked = state.prState == "closed"}}, on_menu = switchPullState})
            ),
            h("divider", nil)
        )
    end
    local ____h_11 = h
    local ____temp_9 = {padding_left = 1, padding_right = 1}
    local ____temp_10 = state.error ~= "" and h("label", {text = state.error, style = "danger"})
    local ____h_8 = h
    local ____TS__ArrayMap_result_7 = __TS__ArrayMap(
        state.prs,
        function(____, pr) return {
            id = tostring(pr.number),
            label = (("#" .. tostring(pr.number)) .. " ") .. pr.title,
            muted = pr.isDraft,
            badge = pr.state == "MERGED" and "merged" or (pr.state == "CLOSED" and "closed" or (pr.isDraft and "draft" or ""))
        } end
    )
    local ____temp_6
    if active == nil then
        ____temp_6 = nil
    else
        ____temp_6 = tostring(active)
    end
    return ____h_13(
        ____Fragment_12,
        nil,
        ____temp_5,
        ____h_11(
            "vstack",
            ____temp_9,
            ____temp_10,
            ____h_8(
                "list",
                {
                    items = ____TS__ArrayMap_result_7,
                    badge_right = true,
                    active = ____temp_6,
                    on_command = function(command, node)
                        if command == "activate" then
                            openPull(__TS__Number(node.id))
                        end
                    end
                }
            )
        )
    )
end
local function SavedRepositories()
    return h(
        Fragment,
        nil,
        #state.saved > 0 and h(
            Fragment,
            nil,
            h("divider", nil),
            h("label", {text = "Saved repositories", style = "muted", padding_left = 1, padding_right = 1}),
            h(
                "box",
                {height = 7, padding_left = 1, padding_right = 1},
                h(
                    "list",
                    {
                        items = __TS__ArrayMap(
                            state.saved,
                            function(____, url) return {
                                id = url,
                                label = repository(url).repo
                            } end
                        ),
                        active = __TS__ArrayFind(
                            state.saved,
                            function(____, url) return string.lower(repository(url).repo) == string.lower(state.repo) end
                        ),
                        on_command = function(command, node)
                            local ____temp_16 = command ~= "activate"
                            if not ____temp_16 then
                                local ____opt_14 = state.review
                                ____temp_16 = ____opt_14 and ____opt_14.busy
                            end
                            if ____temp_16 then
                                return
                            end
                            state.url = node.id
                            loadPulls()
                            redraw()
                        end
                    }
                )
            )
        )
    )
end
ttt.register({
    sidebar = {
        title = "PR Review TS",
        icon = {plain = "⑂", nerd = ""},
        render = view(function(panel)
            state.sidebar = panel
            return h(
                Fragment,
                nil,
                h(
                    "hstack",
                    {height = 1, gap = 1, padding_left = 1, padding_right = 1},
                    h(
                        "input",
                        {
                            value = state.url,
                            placeholder = "https://github.com/owner/repo...",
                            autofocus = true,
                            on_change = function(text)
                                state.url = text
                            end,
                            on_submit = function() return loadPulls() end
                        }
                    ),
                    h(
                        "button",
                        {
                            label = "Load",
                            padding_left = 2,
                            padding_right = 2,
                            on_click = function() return loadPulls() end
                        }
                    )
                ),
                h("divider", nil),
                h(CurrentPull, {panel = panel}),
                h(PullList, nil),
                h(SavedRepositories, nil)
            )
        end)
    },
    commands = {
        {
            id = "pr-review-ts.show",
            title = "PR Review TS: Show",
            handler = function()
                ttt.focus_panel("sidebar")
            end
        },
        {
            id = "pr-review-ts.load",
            title = "PR Review TS: Load",
            handler = function() return loadPulls() end
        },
        {id = "pr-review-ts.merge", title = "PR Review TS: Merge", handler = openMerge},
        {id = "pr-review-ts.refresh", title = "PR Review TS: Refresh", handler = refreshPull},
        {id = "pr-review-ts.review", title = "PR Review TS: Review", handler = openReview},
        {id = "pr-review-ts.ci", title = "PR Review TS: CI", handler = openCI},
        {id = "pr-review-ts.timeline", title = "PR Review TS: Timeline", handler = openTimeline},
        {id = "pr-review-ts.comments", title = "PR Review TS: Comments", handler = openComments}
    }
})
ttt.set_interval(30000, pollCI)
return ____exports
 end,
}
local ____entry = require("src.main", ...)
return ____entry
