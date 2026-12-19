local module = {}

local DataStore1 = game:GetService("DataStoreService") -- Just in case
local HTTPService = game:GetService("HttpService")
local messagingService = game:GetService("MessagingService")

local sStorage = game:GetService("ServerStorage")
local rStorage = game:GetService("ReplicatedStorage")
local events = rStorage:WaitForChild("Events"):WaitForChild("Datastore")
local Players = game:GetService("Players")

-- Modules
const gamemodeInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("ModeInfo"))

local globalRecords, modeRecords

if game:GetService("RunService"):IsServer() then
	globalRecords = DataStore1:GetDataStore("Records")
	-- Load mode records
	for i = 1, 15 do
		local success, err = pcall(function()
			modeRecords = globalRecords:GetAsync("Global") or {}
		end)
		if success then
			break -- Finished load!
		else
			warn(err)
		end
		task.wait(1.5^i * 1/60)
	end
	modeRecords = modeRecords or {}
end

--[[
NOTES ON CERTAIN THINGS

NESTED BEHAVIOR FOR TABLES
- Let's say we have an array {{1, 2, 3}, {4, 5, 6}}.
- Call that table testTable.
- If we set a variable equal to testTable[1] and change it,
- The changes will reflect back to the original array.
- Let's call that variable testNest.
- testNest[3] = 5 would make testTable = {{1, 2, 5}, {4, 5, 6}}.
- Variables can DIRECTLY REFERENCE arrays, making changes mirror over.
	- HOWEVER, if you change a variable to reference itself,
	- It will NO LONGER reference the original.
	- Example: testNest = testNest[1], then testNest = {3, 4, 5}
	- will no longer make testNest = testTable[1]

NESTED BEHAVIOR FOR PROFILES
- This works for profiles too.
- If you change variables equal to ANY of the following:
	- Profile
	- Profile.Data
	- Profile.Data[key]
	- Profile.Data[key][key], etc.
- The changes will replicate back to the original Profile.
- This is because at the end of the day, Profile.Data is a table.
- As such, it will behave as one.
]]

local bufferPeriod = 30

local keys = {
	"Settings",
	"Keybinds",
	"ListedStats",
	"Records",
	"Lamps",
	"Badges",
	"PendingRecords",
	"LicensedRank",
	"UncappedLicensedRank"
}

local tablekeys = {
	"Settings",
	"Keybinds",
	"ListedStats",
	"Records",
	"Lamps",
	"Badges",
	"PendingRecords",
}

local safeIterables = {
	"Settings",
	"Keybinds",
	"ListedStats",
	"Badges",
	"Lamps",
	"DFGBreakdown",
}

local serialized = {
	"Records",
}

local templates: {[string]: any} = {
	LicensedRank = 0,
	UncappedLicensedRank = 0,
	Records = {},
	Lamps = {
		
	},
	Settings = {
		Audio = {
			MusicVolume = 0.5, -- between 0 and 100 (converted to float)
			SFXVolume = 0.5, -- between 0 and 100 (converted to float)
			VoicelinesVolume = 0.5, -- between 0 and 100 (converted to float)
			NotificationVolume = 0.5, -- between 0 and 100 (converted to float)
			MusicSet = "OST", -- OST or Roblox Default
		},
		Gameplay = {
			ParryToTarget = false, -- Boolean, if true parried bullets follow mouse instead
			AudioOffset = 0, -- Float, in milliseconds (delay between system audio and headphones)
			HitboxOffset = 0, -- Float, in milliseconds (delay between visual hit and actual hitbox timing)
			AirdashControl = "Standard",
			QuickRetryHoldTime = 1,
		},
		Graphics = {
			ShakeIntensity = 0.15, -- 0 to 1 in intensity (multiplier) 
			LowDetail = false, -- Boolean, if true textures and materials removed
		},
		Advanced = {
			GUIScale = 1,
			HorizontalScale = false,
		}
	},
	Keybinds = {
		Stride = "MouseRightButton",
		CameraLock = "LeftAlt",
		Pause = "P",
		OpenSettings = "RightShift",
		Hammer = "One",
		Wrench = "Two",
		Drill = "Three",
		Saw = "Four",
		Dash = "LeftShift",
		FastFall = "LeftControl",
		QuickRetry = "LeftBracket",
	},
	ListedStats = {
		Playtime = 0,
		Resets = 0,
	},
	Badges = {
		Main = {
			["Run While You Can"] = false,
		},
	},
	PendingRecords = {},
}

local settingRanges = {
	ShakeIntensity = {Minimum = 0, Maximum = 1},
	MusicVolume = {Minimum = 0, Maximum = 1},
	SFXVolume = {Minimum = 0, Maximum = 1},
	VoicelinesVolume = {Minimum = 0, Maximum = 1},
	NotificationVolume = {Minimum = 0, Maximum = 1},
	MusicSet = {"OST", "Roblox Defaults"},
	AudioOffset = {Minimum = -1000, Maximum = 1000},
	HitboxOffset = {Minimum = -1000, Maximum = 1000},
	GUIScale = {Minimum = 0.5, Maximum = 4},
	QuickRetryHoldTime = {Minimum = 0, Maximum = 10},
	AirdashControl = {"Standard", "Alternate"},
}
local settingFormats = {
	ShakeIntensity = {Multiplier = 100, RoundPlaces = 0, Format = "%*%%"},
	MusicVolume = {Multiplier = 100, RoundPlaces = 0, Format = "%*%%"},
	SFXVolume = {Multiplier = 100, RoundPlaces = 0, Format = "%*%%"},
	VoicelinesVolume = {Multiplier = 100, RoundPlaces = 0, Format = "%*%%"},
	NotificationVolume = {Multiplier = 100, RoundPlaces = 0, Format = "%*%%"},
	AudioOffset = {RoundPlaces = 0, Format = "%* ms"},
	HitboxOffset = {RoundPlaces = 0, Format = "%* ms"},
	GUIScale = {RoundPlaces = 2, Format = "%*x"},
	QuickRetryHoldTime = {Multiplier = 1000, RoundPlaces = 0, Format = "%* ms"},
}
local settingNames = {
	UISet = "UI Set",
	LowDetail = "Low Detail Mode",
	SFXVolume = "SFX Volume",
	GUIScale = "GUI Scale Value",
	GUI3D = "Enable 3D GUI Elements",
	HorizontalScale = "Horizontal GUI Scaling Axis",
	
	-- Keybinds
	Ability1 = "Ability 1",
	Ability2 = "Ability 2",
	Ability3 = "Ability 3",
	Ability4 = "Ability 4",
	EquipRanged1 = "Equip Ranged 1",
	EquipRanged2 = "Equip Ranged 2",
}
local settingDescs = {
	GUI3D = "(REQUIRE RESTART) Enable 3D elements on player GUIs",
	HorizontalScale = "The game uses vertical axis to scale GUI elements. Toggle this option to use horizontal axis scaling instead.",
	MusicVolume = "How loud the various music tracks are.",
	SFXVolume = "How loud the various sound effects are.", 
	VoicelinesVolume = "How loud the various voicelines are.",
	NotificationVolume = "How loud system notifications are.",
	MusicSet = "Which set of music is used ingame. Some OST tracks are remixes of copyrighted songs!",
	ParryToTarget = "If true, parried projectiles go to your mouse instead of straight back.",
	AudioOffset = "<b>Expressed in milliseconds (0.001s).</b> Basically your audio delay.",
	HitboxOffset = "<b>Expressed in milliseconds (0.001s).</b> Basically your input delay.",
	ShakeIntensity = "How intense the shake effects are.",
	LowDetail = "If true, all materials are plastic and textures are removed.",
	QuickRetryHoldTime = "How long you need to hold Quick Retry to, well, retry.",
	ShowDeathTips = "Shows tips when you're Knocked Out by certain mistakes.",
}

-- Utility methods
function deepClone(original)
	if type(original) ~= "table" then return original end
	local clone = table.clone(original)
	local mt = getmetatable(original)
	if mt then setmetatable(clone, mt) end
	for key, value in original do
		if type(value) == "table" then
			clone[key] = deepClone(value)
		end
	end
	return clone
end

-- Populate the lamps & records
for id, info in pairs(gamemodeInfo:GetModes()) do
	templates.Records[id] = {}
	templates.Lamps[id] = 0
end

-- Returns a SAFE copy of a template value. Templates are module-level tables,
-- so handing one out directly lets a single player's edits corrupt the default
-- for everybody in the server. Scalars (Money, DFGPoints, Onboarded...) are
-- returned as-is, since table.clone would throw on them.
function cloneTemplate(value)
	if type(value) == "table" then
		return deepClone(value)
	end
	return value
end

function serialize(data) -- Instance -> Table
	if typeof(data) == "table" then
		local origin = getmetatable(data)
		data = deepClone(data) -- Prevents destruction
		if origin then
			setmetatable(data, origin)
		end
	end
	
	local function converter(object)
		if type(object) == "table" and getmetatable(object) ~= nil then
			setmetatable(object, nil)
			object["Connections"] = nil
			object["Active"] = nil
			object["StartTime"] = nil
			object["Running"] = nil
			if typeof(object["Player"]) == "Instance" then
				object["Player"] = object["Player"].UserId
			end
		elseif type(object) == "table" then
			for i, v in pairs(object) do
				object[i] = converter(v)
			end
		end
		return object
	end

	if typeof(data) == "table" and getmetatable(data) == nil then -- Series of things
		for i, v in pairs(data) do
			data[i] = converter(v)
		end
	else -- Singular item
		data = converter(data)
	end
	return data
end
function module.Serialize(data)
	return serialize(data)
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
		if cutoffs == places and places > 0 then -- add decimal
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

-- Client-server shared functions
function module:GetTemplate(key)
	if templates[key] ~= nil then
		return cloneTemplate(templates[key])
	elseif key == nil then -- Return the entire profile template.
		return deepClone(templates)
	end
end

function module:GetSettingRange(key)
	if settingRanges[key] ~= nil then
		return settingRanges[key]
	elseif key == nil then
		return settingRanges
	end
end

function module:FormatSetting(key, val)
	if type(val) == "number" and settingFormats[key] then
		local trueVal = val
		if settingFormats[key]["Multiplier"] then
			trueVal *= settingFormats[key]["Multiplier"]
		end
		if settingFormats[key]["RoundPlaces"] then
			trueVal = format_int(trueVal, settingFormats[key]["RoundPlaces"])
		end
		trueVal = tostring(trueVal)

		if settingFormats[key]["Format"] then
			trueVal = string.format(settingFormats[key]["Format"], trueVal)
		end
		return trueVal
	else
		return tostring(val)
	end
end

function module:GetSettingFormat(key)
	return settingFormats[key]
end

function module:GetSettingName(key)
	return settingNames[key] or string.gsub(key, "(%a)(%u)", "%1 %2")
end
function module:GetSettingDescription(key)
	return settingDescs[key]
end

function module:ReturnKeys()
	return keys
end

-- SERVER ONLY FUNCTIONALITY
if not game:GetService("RunService"):IsServer() then
	return module
end

local ProfileStore = require(game:GetService("ServerScriptService"):WaitForChild("Globals"):WaitForChild("ProfileStore"))
local PlayerStore = ProfileStore.New("AllData", templates)
local Profiles: {[Player]: typeof(PlayerStore:StartSessionAsync())} = {}
-- The dictionary Profiles always follows the key-value format of
-- {Player (an actual player, the instance) = ???}
if game:GetService("RunService"):IsStudio() then
	if (sStorage:FindFirstChild("SaveInStudio") == nil or sStorage.SaveInStudio.Value ~= true) then
		warn("SaveInStudio is FALSE - ProfileStore will not save.")
		PlayerStore = PlayerStore.Mock
	else
		warn("SaveInStudio is TRUE - you are editing LIVE DATA!")
	end
end

local FetchFlag = false
if game:GetService("RunService"):IsStudio() then
	if (game:GetService("ServerStorage"):FindFirstChild("FetchInStudio") == nil or game:GetService("ServerStorage").FetchInStudio.Value == true) then
		FetchFlag = true
	end
	if FetchFlag then
		warn("FetchInStudio is true; mock ProfileStores will use actual latest data as a template!")
	else
		warn("FetchInStudio is false; mock ProfileStores start with no data!")
	end
end

local threads = {
	-- List of datastore operations pending
}

function playerReady(plr, key, oType)
	--[[
	Checks if a player is ready for Datastore operations,
	and queues the running thread for the requested operation.
	If the player is ready, returns that thread.
	If not, returns false.
	]]
	-- Typechecking
	if type(oType) ~= "string" then
		oType = "set" -- Most safe
	else
		oType = oType:lower()
		if oType ~= "get" and oType ~= "set" then
			oType = "set" -- Most safe
		end
	end
	if threads[plr.Name] == nil then
		repeat -- Wait until the player is loaded in or left
			task.wait()
		until plr.Parent ~= Players or threads[plr.Name]
		if plr.Parent ~= Players then -- Player left
			return false
		end
	end
	
	if Profiles[plr] == nil or (Profiles[plr].Data[key] == nil and table.find(keys, key) == nil) then
		return false -- Invalid key
	end
	if threads[plr.Name][key] == nil then -- Initiate the threads table
		threads[plr.Name][key] = {
			get = {},
			set = {},
			one = "👏" -- It is imperative that this is kept.
		}
	end
	
	local uniqueCode = coroutine.running()
	
	--[[
	GET operations can run simultaneously when no SET operations are active
	SET operations must be processed one at a time
	SET operations can only start when no GET operations are running
	]]
	
	-- Re-entry: this thread already holds this key (e.g. an updateFunc calling back into
	-- the handler), and queueing again would wait on itself forever. A pending entry from
	-- this thread can't exist, since the thread is stuck in here while it's pending.
	for _, list in ipairs({threads[plr.Name][key].get, threads[plr.Name][key].set}) do
		for _, tObj in ipairs(list) do
			if type(tObj) == "table" and tObj.ID == uniqueCode then
				if oType == "set" then
					-- Upgrading a GET would deadlock, and the outer SET would overwrite a nested one
					error("[DataStoreHandler] Re-entrant SET on "..key.." from a thread that already holds it", 2)
				end
				tObj.Depth += 1
				return uniqueCode
			end
		end
	end
	
	-- Insert the thread into the queue.
	threads[plr.Name].Count += 1
	table.insert(threads[plr.Name][key][oType], uniqueCode)
	
	-- Queue
	if oType == "get" then
		-- Wait until SET operations are ALL done
		if #threads[plr.Name][key]["set"] > 0 then
			repeat
				task.wait()
			until #threads[plr.Name][key]["set"] == 0
		end
	else -- SET operations wait until no ongoing GET operations
		if #threads[plr.Name][key]["get"] > 0 then
			local ready = true
			while true do -- Unstarted operations are stored as raw thread references
				for i, v in ipairs(threads[plr.Name][key]["get"]) do
					if type(v) == "table" then
						ready = false
						break -- NOPE
					elseif i == #threads[plr.Name][key]["get"] then
						-- all done!
						ready = true
					else
						ready = false
					end
				end
				if ready then
					break
				end
				task.wait()
			end
		end
		-- Now wait in line as usual
		if threads[plr.Name][key][oType][1] ~= uniqueCode then
			repeat
				task.wait()
			until threads[plr.Name][key][oType][1] == uniqueCode
		end
	end
	
	local pos = table.find(threads[plr.Name][key][oType], uniqueCode)
	local origin = os.clock()
	local entry = {
		ID = uniqueCode,
		Processing = origin,
		Depth = 1
	}
	threads[plr.Name][key][oType][pos] = entry
	
	task.spawn(function() -- Automatic failsafe cleanup
		local i
		repeat -- Wait until the operation is finished or its thread dies
			task.wait()
			local list = threads[plr.Name] and threads[plr.Name][key] and threads[plr.Name][key][oType]
			i = list and table.find(list, entry)
		until i == nil or coroutine.status(uniqueCode) == "dead"
		if i == nil then
			return nil -- Thread already finished
		end
		
		-- THIS section of code should ONLY run when a thread dies holding the lock
		warn("[DataStoreHandler] Freed "..plr.Name.."'s "..key.." "..oType.." lock left behind by a dead thread")
		table.remove(threads[plr.Name][key][oType], i)
		threads[plr.Name].Count -= 1
	end)
	
	if Profiles[plr] and Profiles[plr]:IsActive() then
		return uniqueCode -- The player has an active Datastore profile that works.
	else
		local pos = nil
		for i, tObj in ipairs(threads[plr.Name][key][oType]) do
			-- Theoretically O(n), in practice HOPEFULLY less
			if type(tObj) == "table" and tObj.ID == uniqueCode then
				pos = i
				break
			end
		end
		if pos then
			table.remove(threads[plr.Name][key][oType], pos) -- Thread failed
			threads[plr.Name].Count -= 1
		end
		-- Something weird happened. cleanup
		return false
	end
end

function multiLock(plr, requests)
	if plr == nil or requests == nil then
		return nil
	end
	
	-- Convert to generic shape: {key, oType} or {key = ..., oType = ...}, any casing
	local merged = {}
	for _, req in ipairs(requests) do
		local key, oType = req[1], req[2]
		for kName, kValue in pairs(req) do
			if type(kName) == "string" then
				if kName:lower() == "key" then
					key = kValue
				elseif kName:lower() == "otype" then
					oType = kValue
				end
			end
		end
		if key == nil then
			warn("[DataStoreHandler] multiLock request is missing a key")
			return false
		end
		oType = if type(oType) == "string" and oType:lower() == "get" then "get" else "set"
		-- The same key twice would deadlock on itself, so merge them (set wins)
		if merged[key] ~= "set" then
			merged[key] = oType
		end
	end

	-- Always lock in the same (alphabetical) order, so two multiLocks can't deadlock
	local sorted = {}
	for key, oType in pairs(merged) do
		table.insert(sorted, {key = key, oType = oType})
	end
	table.sort(sorted, function(a, b) return a.key < b.key end)

	local acquired = {}
	for _, req in ipairs(sorted) do
		-- pcall: a re-entrant SET errors, and the locks already taken must still be released
		local ok, id = pcall(playerReady, plr, req.key, req.oType)
		if not ok or id == false then
			for _, got in ipairs(acquired) do
				cleanup(plr, got[1], got[2], got[3])
			end
			if not ok then
				error(id, 0)
			end
			return false
		end
		table.insert(acquired, {req.key, req.oType, id})
	end
	return acquired
end

function cleanup(plr, key, oType, code) -- Remove a finished thread searching by its owner
	local owner = if type(code) == "thread" then code else coroutine.running()
	if code == false or threads[plr.Name] == nil or threads[plr.Name][key] == nil or threads[plr.Name][key][oType] == nil then
		return nil
	end
	-- A re-entrant GET attaches to the thread's existing entry, which may be in the other list
	for _, listName in ipairs({oType, if oType == "get" then "set" else "get"}) do
		local list = threads[plr.Name][key][listName]
		for i = 1, #list do
			-- Also theoretically O(n) but much less in practice
			if type(list[i]) == "table" and list[i].ID == owner then
				if list[i].Depth > 1 then
					list[i].Depth -= 1 -- Only a nested release
				else
					table.remove(list, i) -- Mark the thread as finished
					threads[plr.Name].Count -= 1
				end
				return true -- Thread finished
			end
		end
	end
	print("Thread "..tostring(code).." in "..key.."'s "..oType.." queue not found for "..plr.Name.."!")
	print("This was their list of threads:")
	print(threads[plr.Name])
end

-- Runs fn while holding the key's lock and always releases it, even when fn
-- returns early or errors. Returns fn's results, or nil if the lock failed.
local function withLock(plr, key, oType, fn, ...)
	-- Same normalization as playerReady, so cleanup searches the right queue
	oType = if type(oType) == "string" and oType:lower() == "get" then "get" else "set"
	local id = playerReady(plr, key, oType)
	if id == false then
		return nil -- Player left/session expired
	end
	local results = table.pack(xpcall(fn, debug.traceback, ...))
	cleanup(plr, key, oType, id)
	if not results[1] then
		error(results[2], 0)
	end
	return table.unpack(results, 2, results.n)
end

-- withLock for several keys at once, locked in multiLock's fixed order
local function withLocks(plr, requests, fn, ...)
	local acquired = multiLock(plr, requests)
	if not acquired then
		return nil -- Player left/session expired
	end
	local results = table.pack(xpcall(fn, debug.traceback, ...))
	for _, got in ipairs(acquired) do
		cleanup(plr, got[1], got[2], got[3])
	end
	if not results[1] then
		error(results[2], 0)
	end
	return table.unpack(results, 2, results.n)
end

-- not sure when we need this but
function module.CustomOperation(plr, key, oType, opFunc)
	if plr == nil or key == nil or table.find(keys, key) == nil then
		return nil
	end
	
	return withLock(plr, key, oType, function()
		local profile = Profiles[plr].Data
		if profile[key] == nil then
			profile[key] = cloneTemplate(templates[key])
		end
		return opFunc(profile[key])
	end)
end

function module.ManualCleanup(plr, key, oType, code)
	return cleanup(plr, key, oType, code)
end

-- Actual module functions
function module.Initiate(plr)
	if Profiles[plr] then
		warn(plr.Name.." was already initialized!")
		return nil
	end
	
	-- Start a sesson (asynchronously)
	local profile = PlayerStore:StartSessionAsync(tostring(plr.UserId), {
		Cancel = function()
			return plr.Parent ~= Players
		end,
	})
	--[[
	Notice the argument for profile_key is tostring(plr.UserId).
	This is because ProfileStore still uses DataStoreService,
	And profile_key will be added to the actual DataStoreService key!
	So it has to be a string.
	]]
	-- Check if the session started/not
	if profile ~= nil then
		profile:AddUserId(plr.UserId) -- GDPR compliance
		profile:Reconcile() -- Fill in missing keys

		profile.OnSessionEnd:Connect(function()
			-- The player DCed from a different server, which is still finalizing their session.
			Profiles[plr] = nil
			plr:Kick("You rejoined before your previous session's data finished saving. Now it should work.")
		end)

		if plr.Parent == Players then
			-- The player loaded in properly.
			Profiles[plr] = profile
		else
			-- The player already left before their session started.
			profile:EndSession()
		end
	else -- Roblox server itself is shutting down
		plr:Kick("The server shut down before your data loaded - just rejoin.")
		return nil
	end
	
	print("Started ProfileStore session for "..plr.Name)
	
	module.VerifyPlayer(plr)

	print(plr.Name.." is fully initiated and ready to go!")
	
	--[[
	Add the player to the list of initialized players.
	Since threads[plr.Name] never exists before this,
	and is checked for every time a DSHandler operation
	is done, all Datastore operations will ONLY START
	once the player is initialized.
	]]
	threads[plr.Name] = {
		Count = 0, -- Queued operations
	}
	
	events:WaitForChild("OnUpdate"):Fire(plr, nil, Profiles[plr].Data)
	events:WaitForChild("OnUpdateClient"):FireClient(plr, nil, Profiles[plr].Data)
end

function module:GetDirectData(plr, key)
	if key then
		return withLock(plr, key, "get", function()
			return deepClone(Profiles[plr].Data[key])
		end)
	else
		repeat
			task.wait()
		until threads[plr.Name]["Count"] == 0
		return deepClone(Profiles[plr].Data)
	end
end

-- Walks tablekey to the parent of its last key, creating missing middle nodes
-- from the matching template node. Warns and returns nil if a middle node is
-- missing from both the data and the template, or isn't a table.
local function resolveParent(root, key, tablekey)
	if type(root) ~= "table" or #tablekey == 0 then
		warn("[DataStoreHandler] Aborted write: invalid root or empty path for "..key)
		return nil
	end

	-- Validate the whole path first, so an aborted call leaves nothing behind
	local node, template = root, templates[key]
	for i = 1, #tablekey - 1 do
		local target = tablekey[i]
		template = if type(template) == "table" then template[target] else nil
		node = if type(node) == "table" and node[target] ~= nil then node[target] else template
		if type(node) ~= "table" then
			local path = {}
			for j = 1, i do
				path[j] = tostring(tablekey[j])
			end
			warn("[DataStoreHandler] Aborted write: "..key.."."..table.concat(path, ".").." is missing or not a table")
			return nil
		end
	end

	local pointer = root
	template = templates[key]
	for i = 1, #tablekey - 1 do
		local target = tablekey[i]
		template = if type(template) == "table" then template[target] else nil
		if pointer[target] == nil then
			pointer[target] = deepClone(template)
		end
		pointer = pointer[target]
	end
	return pointer
end

function module.SetValue(plr, key, value)
	if plr == nil or key == nil or table.find(keys, key) == nil then
		return nil
	end
	
	withLock(plr, key, "set", function()
		-- Serialize (or copy) first, so the caller's table is never modified or stored
		if table.find(serialized, key) then
			value = serialize(value, key)
		elseif type(value) == "table" then
			value = deepClone(value)
		end

		if type(templates[key]) == "table" then -- Automatic SetTable integration
			for k, v in pairs(templates[key]) do
				if value[k] == nil then
					value[k] = cloneTemplate(v) -- Replacement!
				end
			end
		end

		Profiles[plr].Data[key] = value

		-- Fire update events
		events.OnUpdate:Fire(plr, key, value)
		events.OnUpdateClient:FireClient(plr, key, value)
	end)
end

function module.UpdateValue(plr, key, updateFunc)
	if plr == nil or key == nil or table.find(keys, key) == nil then
		return nil
	end
	if typeof(updateFunc) ~= "function" then
		return nil
	end

	withLock(plr, key, "set", function()
		local profile = Profiles[plr].Data

		-- updateFunc gets a copy, so an error can't leave partial changes in the save
		local current = deepClone(profile[key])
		local result = updateFunc(current) or current
		if type(result) == "table" and result ~= current and not table.find(serialized, key) then
			result = deepClone(result) -- Don't store a table the caller still holds
		end
		profile[key] = result
		if table.find(serialized, key) then
			profile[key] = serialize(profile[key], key)
		end
		if type(templates[key]) == "table" then -- Automatic SetTable integration
			for k, v in pairs(templates[key]) do
				if profile[key][k] == nil then
					profile[key][k] = cloneTemplate(v) -- Replacement!
				end
			end
		end
		-- Fire update events
		events.OnUpdate:Fire(plr, key, profile[key])
		events.OnUpdateClient:FireClient(plr, key, profile[key])
	end)
end

function module:GetValue(plr, key)
	if plr == nil or key == nil or table.find(keys, key) == nil then
		return nil
	end
	
	return withLock(plr, key, "get", function()
		local profile = Profiles[plr].Data
		if profile[key] == nil then
			profile[key] = cloneTemplate(templates[key])
		end
		return deepClone(profile[key])
	end)
end

function module.SetTableValue(plr, key, tablekey, value)
	if plr == nil or key == nil or table.find(keys, key) == nil or type(templates[key]) ~= "table" then
		return nil
	end
	
	withLock(plr, key, "set", function()
		local profile = Profiles[plr].Data

		-- Serialize (or copy) the value, so the caller's table is never stored
		if table.find(serialized, key) then
			value = serialize(value, key)
		elseif type(value) == "table" then
			value = deepClone(value)
		end

		if profile[key] == nil then
			profile[key] = cloneTemplate(templates[key])
		end

		-- Data validation first
		if type(tablekey) == "table" and #tablekey == 1 then
			-- A table was used when it was not necessary.
			-- Set tablekey to tablekey[1], which was probably intended
			-- by the person anyway.
			tablekey = tablekey[1]
		end

		-- Now, do an actual check.
		if type(tablekey) == "table" then
			-- Nested keys: tablekey is a path, and its last key is the one set
			local parent = resolveParent(profile[key], key, tablekey)
			if parent == nil then
				return nil -- Invalid path
			end
			parent[tablekey[#tablekey]] = value
		else
			-- Normal search.
			profile[key][tablekey] = value
		end

		-- Fire update events
		events.OnUpdate:Fire(plr, key, tablekey, value)
		events.OnUpdateClient:FireClient(plr, key, tablekey, value)
	end)
end

function module.UpdateTableValue(plr, key, tablekey, updateFunc)
	if plr == nil or key == nil or table.find(keys, key) == nil or type(templates[key]) ~= "table" then
		return nil
	end
	if typeof(updateFunc) ~= "function" then
		return nil
	end

	withLock(plr, key, "set", function()
		local profile = Profiles[plr].Data
		local pointer

		if profile[key] == nil then
			profile[key] = cloneTemplate(templates[key])
		end

		-- Data validation first
		if type(tablekey) == "table" and #tablekey == 1 then
			-- A table was used when it was not necessary.
			-- Set tablekey to tablekey[1], which was probably intended
			-- by the person anyway.
			tablekey = tablekey[1]
		end

		-- Now, do an actual check.
		if type(tablekey) == "table" then
			-- Nested keys: tablekey is a path, and its last key is the one updated
			local parent = resolveParent(profile[key], key, tablekey)
			if parent == nil then
				return nil -- Invalid path
			end
			local lastKey = tablekey[#tablekey]
			
			-- updateFunc gets a copy, so an error can't leave partial changes in the save
			local current = deepClone(parent[lastKey])
			local result = updateFunc(current)
			
			if table.find(serialized, key) then
				result = serialize(result, key)
			elseif type(result) == "table" and result ~= current then
				result = deepClone(result) -- Don't store a table the caller still holds
			end
			pointer = result
			parent[lastKey] = pointer
		else
			-- Normal search.
			local current = deepClone(profile[key][tablekey])
			local result = updateFunc(current)
			
			if table.find(serialized, key) then
				result = serialize(result, key)
			elseif type(result) == "table" and result ~= current then
				result = deepClone(result) -- Don't store a table the caller still holds
			end
			profile[key][tablekey] = result
		end

		-- Fire update events
		events.OnUpdate:Fire(plr, key, tablekey, pointer or profile[key][tablekey])
		events.OnUpdateClient:FireClient(plr, key, tablekey, pointer or profile[key][tablekey])
	end)
end

function module:GetTableValue(plr, key, tablekey)
	if plr == nil or key == nil or table.find(keys, key) == nil or type(templates[key]) ~= "table" then
		return nil
	end
	
	return withLock(plr, key, "get", function()
		local profile = Profiles[plr].Data
		if profile[key] == nil then
			profile[key] = cloneTemplate(templates[key])
		end

		-- Data validation first
		if type(tablekey) == "table" and #tablekey == 1 then
			-- A table was used when it was not necessary.
			-- Set tablekey to tablekey[1], which was probably intended
			-- by the person anyway.
			tablekey = tablekey[1]
		end

		-- Now, do an actual check.
		if type(tablekey) == "table" then
			-- Recursive search. tablekey is a list of nested keys
			local pointer = profile[key]
			for counter, target in ipairs(tablekey) do
				pointer = pointer[target]
				if pointer == nil and counter < #tablekey then
					--[[
					STOP: an invalid value was found.
					This doesn't trigger at the last nested key,
					Because we could be changing a NIL value
					to an existant value.
					Example: profile.Settings.Audio.MusicVolume is changed
					from nil (file didn't have a value) to 1.
					This part of the code wouldn't activate because
					profile.Settings.Audio exists, so the call would work as intended
					]]
					break
				end
			end
			return deepClone(pointer)
		else
			return deepClone(profile[key][tablekey])
		end
	end)
end

function module.VerifyPlayer(plr, data) -- Modernizes ALL datastores for the player.
	repeat
		task.wait()
	until plr.Parent ~= Players or (Profiles[plr] and Profiles[plr]:IsActive())
	if plr.Parent ~= Players then
		return nil
	end
	
	local allData = Profiles[plr].Data
	
	local function setTableValue(plr, key, tablekey, value)
		-- Data validation first
		if type(tablekey) == "table" and #tablekey == 1 then
			-- A table was used when it was not necessary.
			-- Set tablekey to tablekey[1], which was probably intended
			-- by the person anyway.
			tablekey = tablekey[1]
		end

		-- Now, do an actual check.
		if type(tablekey) == "table" then
			-- Nested keys: tablekey is a path, and its last key is the one set
			local parent = resolveParent(allData[key], key, tablekey)
			if parent then
				parent[tablekey[#tablekey]] = value
			end
		else
			-- Normal search.
			allData[key][tablekey] = value
		end
	end
	
	local pointer = nil -- Temporary pointer variable
	for kNum, key in ipairs(keys) do -- Iterate over EVERY single key, and get EVERY single format.
		pointer = allData[key]
		
		if type(pointer) ~= type(templates[key]) then -- Totally failed, replace completely!
			allData[key] = cloneTemplate(templates[key])
		elseif type(pointer) == "table" then -- Oh boy here we go
			local originStore = pointer
			local currentQuery = {}
			local currTemplate = cloneTemplate(templates[key])
			local function checkTable(target) -- AAAA RECURSION
				task.wait()
				local reference = table.clone(currTemplate)
				local uhohString = key
				for i = 1, #currentQuery do
					reference = reference[currentQuery[i]]
					uhohString = tostring(currentQuery[i]).." in "..uhohString
				end
				for tKey, value in pairs(target) do
					table.insert(currentQuery, tKey)
					if type(reference) == "table" and table.find(safeIterables, key) then
						if reference[tKey] == nil and type(value) == "table" then
							setTableValue(plr, key, currentQuery, reference[tKey])
						elseif type(value) == "table" and table.find(safeIterables, key) then
							checkTable(value)
						elseif type(value) ~= type(reference[tKey]) and table.find(safeIterables, key) then
							setTableValue(plr, key, currentQuery, reference[tKey])
						end
					end
					table.remove(currentQuery, table.find(currentQuery, tKey))
				end
			end
			checkTable(originStore)

			originStore = cloneTemplate(templates[key])
			currentQuery = {}
			currTemplate = allData[key]

			local function checkTable2(target) -- AAAA RECURSION
				task.wait()
				local reference = currTemplate
				local uhohString = key
				for i = 1, #currentQuery do
					if reference == nil then
						warn("Failed to find "..uhohString.." for "..plr.Name..", ignoring")
						return
					end
					reference = reference[currentQuery[i]]
					uhohString = tostring(currentQuery[i])..uhohString
					if i ~= #currentQuery then
						uhohString = " in "..uhohString
					end
				end

				if reference == nil then
					if #currentQuery > 0 then
						setTableValue(plr, key, currentQuery, target)
					else
						allData[key] = target
					end
				else
					for tKey, value in pairs(target) do
						table.insert(currentQuery, tKey)
						if type(value) == "table" or table.find(safeIterables, key) then
							if reference[tKey] == nil then
								setTableValue(plr, key, currentQuery, value)
							elseif type(value) == "table" then
								checkTable2(value)
							elseif type(value) ~= type(reference[tKey]) and table.find(safeIterables, key) then
								setTableValue(plr, key, currentQuery, value)
							end
						end
						table.remove(currentQuery, table.find(currentQuery, tKey))
					end
				end
			end
			checkTable2(originStore)
		end
	end
	
	return allData
end

-- Records-specifics
local recordQueue = {
	get = {},
	set = {},
	one = "👏" -- It is imperative that this is kept.
}

function recordReady(oType)
	-- Typechecking
	if type(oType) ~= "string" then
		oType = "set" -- Most safe
	else
		oType = oType:lower()
		if oType ~= "get" and oType ~= "set" then
			oType = "set" -- Most safe
		end
	end
	
	local uniqueCode = coroutine.running()

	--[[
	GET operations can run simultaneously when no SET operations are active
	SET operations must be processed one at a time
	SET operations can only start when no GET operations are running
	]]

	-- NOTE: recordQueue is {get = {}, set = {}}, so the queue for this operation
	-- is recordQueue[oType] -- NOT recordQueue[oType][oType], which is nil and
	-- throws on table.insert. recordOpCleanup already indexes it correctly.

	-- Insert the thread into the queue.
	table.insert(recordQueue[oType], uniqueCode)

	-- Queue
	if oType == "get" then
		-- Wait until SET operations are ALL done
		if #recordQueue["set"] > 0 then
			repeat
				task.wait()
			until #recordQueue["set"] == 0
		end
	else -- SET operations wait until no ongoing GET operations
		if #recordQueue["get"] > 0 then
			local ready = true
			while true do -- Unstarted operations are stored as raw thread references
				for i, v in ipairs(recordQueue["get"]) do
					if type(v) == "table" then
						ready = false
						break -- NOPE
					elseif i == #recordQueue["get"] then
						-- all done!
						ready = true
					else
						ready = false
					end
				end
				if ready then
					break
				end
				task.wait()
			end
		end
		-- Now wait in line as usual
		if recordQueue[oType][1] ~= uniqueCode then
			repeat
				task.wait()
			until recordQueue[oType][1] == uniqueCode
		end
	end

	local pos = table.find(recordQueue[oType], uniqueCode)
	local origin = os.clock()
	local entry = {
		ID = uniqueCode,
		Processing = origin
	}
	recordQueue[oType][pos] = entry

	task.spawn(function() -- Automatic failsafe cleanup
		local i
		repeat -- Wait until the operation is finished or its thread dies
			task.wait()
			i = table.find(recordQueue[oType], entry)
		until i == nil or coroutine.status(uniqueCode) == "dead"
		if i == nil then
			return nil -- Thread already finished
		end

		-- THIS section of code should ONLY run when a thread dies holding the lock
		warn("[DataStoreHandler] Freed a global record "..oType.." lock left behind by a dead thread")
		table.remove(recordQueue[oType], i)
	end)

	return uniqueCode
end

function recordOpCleanup(oType, code)
	if code == false then
		return nil -- No code
	end
	local owner = if type(code) == "thread" then code else coroutine.running()
	for i = 1, #recordQueue[oType] do
		-- Also theoretically O(n) but much less in practice
		if type(recordQueue[oType][i]) == "table" and recordQueue[oType][i].ID == owner then
			table.remove(recordQueue[oType], i) -- Mark the thread as finished
			return true -- Thread finished
		end
	end
	print("Thread "..tostring(code).." in global record's "..oType.." queue not found!")
	print("This was the list of threads:")
	print(recordQueue)
end
-- Record version of withLock: always releases the record lock, even on error
local function recordWithLock(oType, fn, ...)
	oType = if type(oType) == "string" and oType:lower() == "get" then "get" else "set"
	local id = recordReady(oType)
	local results = table.pack(xpcall(fn, debug.traceback, ...))
	recordOpCleanup(oType, id)
	if not results[1] then
		error(results[2], 0)
	end
	return table.unpack(results, 2, results.n)
end

function updateCaches(message)
	-- Highest-priority SET request
	if message.Data and message.Data.Server == game.JobId then
		return nil -- Duplicated request
	end
	
	recordWithLock("set", function()
		for i = 1, 15 do
			local success, err = pcall(function()
				modeRecords = globalRecords:GetAsync("Global") or {}
			end)
			if success then
				break
			end
			task.wait(1.5^i / 60)
		end
		modeRecords = modeRecords or {}
	end)
end
messagingService:SubscribeAsync("Records", updateCaches)

function module:GetRecords(modeName)
	return recordWithLock("get", function()
		if modeName == nil then
			return deepClone(modeRecords)
		end
		return deepClone(modeRecords[modeName] or {})
	end)
end

function module.SetWorldRecord(modeName, obj)
	-- Sort a record into either mock or real data
	local returnState = {}
	
	local function setBests(originalList)
		for i, v in ipairs(originalList) do
			if v and v.Date == obj.Date and v.Player == obj.Player then
				-- Dupe prevention
				returnState.WorldRank = i
				return originalList
			end
		end
		
		-- Go first based on RANKPOINTS, then TIME as a tiebreaker.
		local currentRanking = #originalList + 1
		for i, v in ipairs(originalList) do
			if v.RankPoints < obj.RankPoints
				or (v.RankPoints == obj.RankPoints and (obj.TotalTime == nil or v.TotalTime >= obj.TotalTime)) then
				currentRanking = i
				break
			end
		end
		table.insert(originalList, currentRanking, obj)

		while #originalList > 100 do -- Remove outdated records until only 100 remain
			table.remove(originalList, #originalList)
		end
		returnState.WorldRank = if currentRanking <= 100 then currentRanking else false
		return originalList
	end
	
	local function update(oldRecords) -- Update records
		oldRecords = oldRecords or {}
		oldRecords[modeName] = setBests(oldRecords[modeName] or {})
		return oldRecords
	end
	
	-- Only this part touches shared data, so only this part holds the lock
	return recordWithLock("set", function()
		local success = false
		local updatedValue = nil
		local saveInStudio = sStorage:FindFirstChild("SaveInStudio")
		if game:GetService("RunService"):IsStudio() and (saveInStudio == nil or saveInStudio.Value == false) then -- Save to mock data
			-- Copy first, so an error in update can't leave the cache half-changed
			modeRecords = update(deepClone(modeRecords))
			success = true
		else
			for i = 1, 15 do
				success, updatedValue = pcall(function()
					return globalRecords:UpdateAsync("Global", update)
				end)
				if success then
					modeRecords = updatedValue -- Update cache
					break
				end
				task.wait(1.5^i * 1/60) -- rate limit perhaps?
			end

			if not success then
				warn("[DataStoreHandler] World record update failed: "..tostring(updatedValue))
			else
				task.spawn(function()
					for i = 1, 3 do
						local ok, err = pcall(function()
							messagingService:PublishAsync("Records", {
								Key = "Global",
								Server = game.JobId
							})
						end)
						if ok then
							break
						end
						task.wait(1.5^i * 1/60) -- rate limit perhaps?
					end
				end)
			end
		end
		returnState.Success = success
		return returnState
	end)
end

-- Last part: client fetching
local fakeTokens = {}
local clientAllowList = {
	-- ANything other than get
}
local clientBlockList = {
	"GetDirectData"
}
local shiftList = {
	"GetValue", "GetTableValue"
}

events.DataRequest.OnServerInvoke = function(plr, target: string, ...)
	-- Readonly access
	if fakeTokens[plr] == nil then
		fakeTokens[plr] = {}
	end
	-- 50th least recent request must be from 5 seconds ago
	if fakeTokens[plr][50] and os.clock() - fakeTokens[plr][1] <= 5 then
		-- Rate limited
		return nil
	end

	-- Request was made at os.clock()
	table.insert(fakeTokens[plr], os.clock())
	while fakeTokens[plr][1] and fakeTokens[plr][1] <= os.clock() - 5 do
		-- Remove anything made 5 seconds ago or worse
		table.remove(fakeTokens[plr], 1)
	end

	if string.find(target, "Get") == nil and not table.find(clientAllowList, target) then
		return "nice try lol"
	end
	if table.find(clientBlockList, target) then
		return "nice try lol"
	end

	if module[target] then
		if table.find(shiftList, target) then
			return module[target](module, plr, ...)
		else
			return module[target](module, ...)
		end
	end
end

Players.PlayerRemoving:Connect(function(plr)
	-- End the player's Profile session
	if Profiles[plr] then
		fakeTokens[plr] = nil -- Can't rate limit a dead horse
		local okCount = 0 -- Ticks that no datastore operations have occured on
		while true do -- Wait until 6 ticks of no busy
			if threads[plr.Name] == nil or threads[plr.Name].Count == 0 then
				okCount += 1
				if okCount >= 60 then
					break -- End the session
				end
			else
				okCount = 0
			end
			task.wait()
		end
		threads[plr.Name] = nil -- Remove player
		if Profiles[plr] then
			Profiles[plr]:EndSession()
		end
		Profiles[plr] = nil
		return -- Bug where shutdown deadline thing??
	end
end)

game:BindToClose(function()
	local deadline = os.clock() + 20
	while #recordQueue.set > 0 and os.clock() < deadline do
		task.wait()
	end
end)

return module