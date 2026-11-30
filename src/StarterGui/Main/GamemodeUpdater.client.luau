local rStorage = game:GetService("ReplicatedStorage")
local gEvents = rStorage:WaitForChild("Events"):WaitForChild("Gamemodes")
local gInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("ModeInfo"))
local cService = game:GetService("CollectionService")

local IntResolve = require(rStorage:WaitForChild("Modules"):WaitForChild("IntervalResolve"))

local plr = game:GetService("Players").LocalPlayer

-- Tagged elements to update
local cached = {
	
}

-- Actual important shi hide
local runStats = {}
local reconstructedTiming = {}
local reconstructedTime = 0
local runInfo = nil
local latest = 0
local currentStart = 0

-- Helpers
function formatTime(val)
	local mins = math.floor(val/60)
	local secs = math.fmod(math.floor(val), 60)
	local msec = math.fmod(math.floor(val * 1000), 1000)
	local mString = tostring(msec)

	if secs < 10 then
		secs = "0"..tostring(secs)
	end
	for i = 1, 2 do
		if msec < 10^i then
			mString = "0"..mString
		end
	end
	return tostring(mins)..":"..tostring(secs).."."..mString
end
function format_int(number, places) -- credit to Bart Kiers
	if type(places) == "number" then
		number = math.floor(number * 10^places)/10^places
		local cutoffs = places
		for i = 0, places do
			if number == math.floor(number * 10^i)/10^i then -- round check
				cutoffs = places - i
				break
			end
		end

		number = tostring(number)
		if cutoffs == places then -- add decimal
			number = number.."."
		end

		-- Now add zeroes
		for i = 1, cutoffs do
			number = number.."0"
		end
	end

	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end

-- Updates
function preservedUpdate(newInfo, parent)
	-- Put ONLY changes in newInfo into parent
	for i, v in pairs(newInfo) do
		local trueKey = tonumber(i) or i
		if type(v) == "table" then
			parent[trueKey] = parent[trueKey] or {}
			preservedUpdate(v, parent[trueKey])
		else
			parent[trueKey] = v
		end
	end
	-- Because luau does pointers, it's edited in plce
end

-- Main loop
function update(theInfo, reliable)
	if not reliable then
		if theInfo.Origin and theInfo.Origin < latest then
			return -- OUT OF ORDER
		elseif theInfo.Origin then
			latest = theInfo.Origin
		end
	end
	-- ID check
	if theInfo.ID ~= currentStart then
		return
	end
	
	preservedUpdate(theInfo, runStats)
	
	-- Update section times
	if runStats.Stats == nil then
		return -- No stats yet
	end
	for i, v in ipairs(runStats.Stats) do
		if v.Intervals then
			reconstructedTiming[i] = {
				Banked = IntResolve.GetTime(v.Intervals, true),
				Running = (v.Intervals[#v.Intervals] and (v.Intervals[#v.Intervals][2] == nil))
			}
		end
	end
end
gEvents:WaitForChild("UpdateData").OnClientEvent:Connect(update)
gEvents:WaitForChild("ReliableUpdateData").OnClientEvent:Connect(function(run)
	update(run, true)
end)

function reset(gamemode, id)
	runStats = {}
	reconstructedTiming = {}
	runInfo = gInfo:GetMode(gamemode)
	reconstructedTime = 0
	latest = 0
	currentStart = id
end
gEvents:WaitForChild("ModeStarted").OnClientEvent:Connect(reset)

-- GUI specific functionality
function mainUpdate(inst)
	-- Integrity update
	if runStats.Integrity <= 25 then
		inst.HP.TextColor3 = Color3.new(1, 0, 0)
	end
	inst.IntegBG.BackgroundTransparency = math.min(1, runStats.Integrity/50)

	local rawInteg = format_int(runStats.Integrity, 2)
	local rawTime = formatTime(reconstructedTime)
	
	inst.HP.Text = string.format(
		"%*<font size='40'>%*%%</font>",
		string.sub(rawInteg, 1, -4),
		string.sub(rawInteg, -3)
	)
	inst.Time.Text = string.format(
		"%*<font size='40'>%*</font>",
		string.sub(rawTime, 1, -5),
		string.sub(rawTime, -4)
	)
	
	-- Sections 
end

const binds = {
	Grading = mainUpdate
}

function onRunGUI(gui)
	if gui:GetAttribute("GUIType") == nil then
		return nil
	end
	
	if cached[gui:GetAttribute("GUIType")] == nil then
		cached[gui:GetAttribute("GUIType")] = {}
	end
	cached[gui:GetAttribute("GUIType")][gui] = true
	
	local function onDest()
		-- Uncache
		cached[gui:GetAttribute("GUIType")][gui] = nil
	end
	gui.Destroying:Once(onDest)
end

function onSplitGUI(gui)
	-- DO NOT TRUST client sided reconstructed time!
	-- If a COOL/STALE indicator exists, IT TAKES PRIORITY!!!!!!!!!!!!!!1!!1!11!!
	
end

for _, gui in pairs(cService:GetTagged("RunGUI")) do
	onRunGUI(gui)
end
cService:GetInstanceAddedSignal("RunGUI"):Connect(onRunGUI)

function tickUpdate(dt)
	if runStats.Stats == nil then
		return -- Not in a run
	end
	
	-- Recalculate total time
	local gst = game.Workspace:GetServerTimeNow()
	local tempSum = 0
	for i, v in ipairs(reconstructedTiming) do
		tempSum += v.Banked
		if v.Running and runStats.Stats[i].Intervals then
			tempSum += (gst - runStats.Stats[i].Intervals[#runStats.Stats[i].Intervals][1])
		end
	end
	
	for name, list in pairs(cached) do
		for gui, _ in pairs(list) do
			binds[name](gui)
		end
	end
end
game:GetService("RunService").Heartbeat:Connect(tickUpdate)