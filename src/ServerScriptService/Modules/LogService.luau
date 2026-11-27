local LogService = {}

--// CONFIG
local ENABLED = true
local LEVELS = { DEBUG = 1, INFO = 2, WARN = 3, ERROR = 4 }
local MIN_LEVEL = LEVELS.DEBUG

--// INTERNAL STATE
local lastThrottle = {}
local initFlags = {}

--// CORE FORMAT
local function format(tag, level, msg)
	return ("[%s][%s] %s"):format(level, tag, msg)
end

local function canLog(level)
	return ENABLED and LEVELS[level] >= MIN_LEVEL
end

--// BASIC LOGS
function LogService.Debug(tag, msg)
	if canLog("DEBUG") then
		print(format(tag, "DEBUG", msg))
	end
end

function LogService.Info(tag, msg)
	if canLog("INFO") then
		print(format(tag, "INFO", msg))
	end
end

function LogService.Warn(tag, msg)
	if canLog("WARN") then
		warn(format(tag, "WARN", msg))
	end
end

function LogService.Error(tag, msg)
	if canLog("ERROR") then
		warn(format(tag, "ERROR", msg))
	end
end

--// THROTTLE (anti spam)
function LogService.Throttle(tag, key, interval, level, msg)
	local id = tag .. ":" .. key
	local now = os.clock()

	if lastThrottle[id] and (now - lastThrottle[id]) < interval then
		return
	end

	lastThrottle[id] = now

	if level == "DEBUG" then
		LogService.Debug(tag, msg)
	elseif level == "INFO" then
		LogService.Info(tag, msg)
	elseif level == "WARN" then
		LogService.Warn(tag, msg)
	elseif level == "ERROR" then
		LogService.Error(tag, msg)
	end
end

--// INIT GUARD (fix duplicate binds)
function LogService.MarkInit(tag, obj)
	local id = obj:GetFullName() .. ":" .. tag

	if initFlags[id] then
		return false
	end

	initFlags[id] = true
	return true
end

--// CONTROL
function LogService.SetEnabled(state)
	ENABLED = state and true or false
end

function LogService.SetLevel(levelName)
	if LEVELS[levelName] then
		MIN_LEVEL = LEVELS[levelName]
	end
end

function LogService.Clear()
	table.clear(lastThrottle)
	table.clear(initFlags)
end

return LogService