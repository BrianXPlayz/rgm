local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")
const rService = game:GetService("RunService")
const Players = game:GetService("Players")

const Gamemodes = sScriptService:WaitForChild("Gamemodes")

-- Modules
local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))
local RunSettings = require(sScriptService:WaitForChild("Modules"):WaitForChild("RunSettings"))
local ModeInfo = require(rStorage.Modules:WaitForChild("Databases"):WaitForChild("ModeInfo"))
local IntResolve = require(rStorage.Modules:WaitForChild("IntervalResolve"))
local RankInfo = require(rStorage.Modules:WaitForChild("RankHandler"))
local RecordHandler = require(sScriptService.Modules:WaitForChild("RecordHandler"))
local util = require(rStorage.Modules.Utility)

-- SETUP
local Tracker = {} -- Discount classes, function exactly the same
Tracker.__index = Tracker -- Ensures this is a metatable

local trackers = {} -- everyone's shi hide
local cache = {} -- last finished runs

-- Helpers
local function deepClone(original)
	-- Define the new table for the copy
	local clone = table.clone(original)

	-- Loop through the original table to check for table values
	-- If a table is found as a value, deep clone it to the key (index)
	for key, value in original do
		if type(value) == "table" then
			clone[key] = deepClone(value)
		end
	end

	-- Return the finalized copy of the deep cloned table
	return clone
end

-- Main
function Tracker.new(plr, gamemode)
	local self = setmetatable({}, Tracker)

	self.Player = plr
	self.Comment = ""

	self.StartTime = game.Workspace:GetServerTimeNow()
	self.Running = false
	self.Active = true
	self.Alive = true
	self.Gamemode = gamemode
	self.Info = ModeInfo:GetMode(self.Gamemode)
	
	self.RustyPlayer = util.ShouldShowTutorial(
		DSHandler:GetValue(plr, "LastLogin"),
		DSHandler:GetValue(plr, "LicensedRank")
	)

	self.Preferences = RunSettings:GetValues(self.Player)
	self.QuitCriteria = self.Preferences.AutoCrash
	self.Ranked = (self.Preferences.Unranked ~= true)
	self:UpdateRankFlag()

	self.Section = 1
	self.Sections = self.Info["Sections"]
	self.TotalTime = 0
	self.Connections = {}
	
	self.Integrity = 100
	self.RankPoints = 0
	self.Power = 0 -- in gw, basically levels
	self.IntensityInfo = self.Info.IntensityCurve[1]
	self.Intensity = self.IntensityInfo.Min or 0
	self.CrashReason = nil
	self.RushVariant = "LimitedRush" -- Default unless...
	self.CurrentLicense = DSHandler:GetValue(plr, "LicensedRank")
	
	self.Stats = {}
	for i = 1, #self.Sections do
		self.Stats[i] = {
			Damage = 0,
			Time = 0,
			Survival = true,
			Intervals = {},
		}
	end
	self.Info.Ranks = RankInfo:GetRankList(self.Gamemode)

	self.Date = nil
	self.Rank = "SUPER FIRED!!!!!!!!!" -- in case of unfinished
	
	self.Handler = require(Gamemodes[gamemode]).Initiate(self)
	
	if not self.Player.Character or not self.Player.Character:FindFirstChild("Humanoid") or self.Player.Character.Humanoid.Health == 0 then
		self.Player:LoadCharacterAsync() -- reset
	end
	self.Player.Stress.Value = 0
	self.Player.Surge.Value = 0
	
	self.Player.Character:MoveTo(self.Player.Facility.Value:FindFirstChildOfClass("SpawnLocation").Position)
	
	events.Gamemodes.ModeStarted:FireClient(self.Player, self.Gamemode, self.StartTime)
	self.Player.InRun.Value = true
	
	task.spawn(function() -- So the thread doesn't yield.
		self:Init()
	end)

	return self
end

function Tracker:NextSection(origin, done) -- Start the next lap, you know, yadda yadda yadda
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end

	origin = origin or game.Workspace:GetServerTimeNow() 
	local cStats = self.Stats[self.Section]
	local cInfo = self.Sections[self.Section]
	local intervals = cStats.Intervals
	-- Automatically set next interval
	intervals[#intervals] = intervals[#intervals] or {origin}
	intervals[#intervals][2] = intervals[#intervals][2] or origin
	
	if self.Running and self.Stats[self.Section + 1] ~= nil then
		self.Stats[self.Section + 1].Intervals = {
			{origin}
		}
	end
	
	cStats.Time = IntResolve.GetTime(cStats.Intervals)
	
	cStats.Survival = self.Alive
	
	if cInfo.Bonus then
		self.RankPoints += cInfo.Bonus
			* (self.IntensityInfo.RPMultiplier or 1)
	end

	if self.Section == #self.Sections or done then -- FINISH!
		if done ~= true then -- Only prevents double finalization due to call
			-- from the Finalize function to this when shutdown works
			self:Finalize({Origin = origin})
		end
	else -- Normal update
		print(self.Player.Name.." finished Section "..tostring(self.Section))
		
		-- COOL popup
		if cStats.Time <= (cInfo.Cool or -1) then
			cStats.Cool = true
			self.RankPoints += 1
			self.Intensity += 1
			self.Player.Character.CharacterHandler.SurgeManager.SetSurge:Fire(400)
			events.Gamemodes.Scene:FireClient(self.Player, "Split", {
				Time = cStats.Time,
				Goal = cInfo.Cool,
				Type = "Cool"
			})
		elseif cStats.Time > (cInfo.Stale or math.huge) then
			-- STALE
			cStats.Stale = true
			self.RankPoints -= 0.5
			events.Gamemodes.Scene:FireClient(self.Player, "Split", {
				Time = cStats.Time,
				Goal = cInfo.Stale,
				Type = "Stale"
			})
		end
		
		events.Gamemodes.ReliableUpdateData:FireClient(self.Player,
			{
				Stats = {
					[self.Section] = self.Stats[self.Section],
					[self.Section + 1] = self.Stats[self.Section + 1],
				},
				RankPoints = self.RankPoints,
				ID = self.StartTime
			}
		)
		
		if self.Sections[self.Section + 1].SectionType == "Rush" and cInfo.SectionType ~= "Rush" then
			self.RushPoint = self.RankPoints
		end
		
		if self.Info.Torikans and self.Info.Torikans[self.Section] and self.TotalTime > self.Info.Torikans[self.Section] then
			-- EXCELLENT
			-- but...
			-- Let's go [TIME] faster next time
			
			self.CrashReason = "Torikan"
			self:Finalize()
		else
			-- Section advance!
			self.Section += 1
			self:UpdateScore()
			
			events.Gamemodes.ReliableUpdateData:FireClient(self.Player,
				{
					Section = self.Section,
					ID = self.StartTime
				}
			)
			-- Stuff like INFINITY WAR
			if self.Handler.OnSectionClear then
				self.Handler.OnSectionClear(self.Player) -- Yielding is fine
			end
		end
	end
end

function Tracker:Init()
	local function increment(dt) -- For the timer, what else would it be?
		events.Gamemodes.UpdateData:FireClient(self.Player,
			{
				Power = self.Power,
				Intensity = self.Intensity,
				Integrity = self.Integrity,
				IntensityInfo = self.IntensityInfo,
				Origin = game.Workspace:GetServerTimeNow(),
				ID = self.StartTime
			}
		)
		
		if self.Running == false then
			return nil
		end

		local sStats = self.Stats[self.Section]
		local update = false
		sStats.Time = IntResolve.GetTime(sStats.Intervals)
		
		local tempSum = 0
		for i, v in ipairs(self.Stats) do
			tempSum += v.Time
		end
		self.TotalTime = tempSum
		
		-- Handle passive stuff
		local tickResults = self.Handler.Update(dt)
		tickResults.Integrity *= self.IntensityInfo.DecayMultiplier or 1
		self.Integrity = math.clamp(self.Integrity + (tickResults.Integrity or 0), 0, 100)
		-- fixing the power desync there used to be when intensity increased regardless of levelstop
		local realPowerDelta = math.min(
			self.Sections[self.Section].LevelStop and ((self.Sections[self.Section].Goal - 0.001) - self.Power) or math.huge,
			(tickResults.Power or 0)
		)
		
		if self.Section == #self.Sections then
			-- Can't go above goal
			realPowerDelta = math.min(realPowerDelta,
				self.Sections[self.Section].Goal - self.Power
			)
		end
		
		self.Power += realPowerDelta
		self.Intensity += realPowerDelta
		
		-- Find intensity curve
		local rType = self.Sections[self.Section].SectionType
		if rType then
			if rType == "Rush" then
				self.IntensityInfo = self.Info.IntensityCurve[self.RushVariant]
			else
				self.IntensityInfo = self.Info.IntensityCurve[rType]
			end
		else
			-- Normal calculations
			for i, group in ipairs(self.Info.IntensityCurve) do
				if group.Max == nil or self.Intensity < group.Max or i == #self.Info.IntensityCurve then
					self.IntensityInfo = group
					break
				end
			end
		end
		
		-- Set player stress
		if typeof(self.IntensityInfo.Stress) == "function" then
			self.Player.Stress.Value = self.IntensityInfo.Stress(self.Intensity)
		elseif typeof(self.IntensityInfo.Stress) == "number" then
			self.Player.Stress.Value = self.IntensityInfo.Stress
		end
		
		-- Check for torikans, etc.
		if self.Sections[self.Section].Limit and sStats.Time > self.Sections[self.Section].Limit then
			-- either KABOOM or next section
			if self.Sections[self.Section].Survival then
				self:NextSection()
			else
				-- AAAAAAAAAAAAAAAAAAAAA
				self.Integrity = -9999999
			end
		end
		
		if self.Integrity <= 0 then
			self.CrashReason = "Reactor"
			self.Alive = false
			self.Stats[self.Section].Survival = false
			self:Finalize({})
		end
	end

	local function onHit(obj)
		-- General damage calculation repeated, influences scoring.
		local sStats = self.Stats[self.Section]
		if sStats.Damage == nil then
			return nil -- Not being tracked this section
		end

		sStats.Damage += obj.Damage
		self:UpdateScore()
	end

	local function onDeath() -- You... If you don't understand this code, DM me and I'll give you a Lua tutorial.
		self.Alive = false
		self.Stats[self.Section].Survival = false
		self:Finalize({})
	end

	local function onChar(char) -- Initialize and clean up the temporary, damage-related connections.
		-- Connect death detection FIRST: Humanoid always exists immediately, but DamageManager
		-- can take a moment to appear, and a death before it resolves would otherwise go undetected.
		local death = char:WaitForChild("Humanoid").StateChanged:Connect(function(old, new) -- Tracks deaths
			if new == Enum.HumanoidStateType.Dead then
				onDeath() -- oh boyo poyo
			end
		end)
		table.insert(self.Connections, death)
		local hitted = char:WaitForChild("CharacterHandler"):WaitForChild("DamageManager"):WaitForChild("HitEventExternal").Event:Connect(function(obj)
			onHit(obj) -- Tracks damage taken
		end)
		table.insert(self.Connections, hitted)
	end

	if self.Player.Character then -- Who knows?
		onChar(self.Player.Character)
	end

	local tConnect = rService.Heartbeat:Connect(increment)
	local charConnect = self.Player.CharacterAdded:Connect(onChar)
	local emergency = self.Player.AncestryChanged:Connect(function() -- Players who leave lose their run
		if self.Player.Parent == nil then
			self:Finalize({Discard = true})
			self:Destroy()
		end
	end)

	-- Insert all connections
	table.insert(self.Connections, tConnect)
	table.insert(self.Connections, charConnect)
	table.insert(self.Connections, emergency)
	-- First update
	self:UpdateScore()
	
	self.Handler.Start(self.Player)
end

function Tracker:UpdateScore(final) -- Does a full update of the player's score.
	if self.Active == false and final ~= true then -- Prevents post-finish editing
		return nil
	end

	-- Recalculate, based on rank points, your rank
	local temp = self.Info.Ranks[1].Name
	for i, rankTable in ipairs(self.Info.Ranks) do
		if self.Alive == false and rankTable.Survival then
			break
		end
		if rankTable.License and self.CurrentLicense < rankTable.License then
			break
		end
		if self.RankPoints < rankTable.Threshold then
			break
		end
		temp = rankTable.Name
	end
	if temp ~= self.Rank then
		events.Gamemodes.ReliableUpdateData:FireClient(self.Player,
			{Rank = temp, ID = self.StartTime}
		)
	end
	self.Rank = temp
	
	-- Set section based on power generated
	if self.Power > (self.Sections[self.Section].Goal or math.huge) then
		self:NextSection()
	end
	
	if final ~= true then
		self:CheckQuit()
	end
end

function Tracker:Increment(val, noScaling)
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end
	
	-- Add Surge
	if self.Player.Character and self.Player.Character:FindFirstChild("CharacterHandler") then
		task.spawn(function()
			self.Player.Character.CharacterHandler.SurgeManager.AddSurge:Fire(val / 0.4 * 100)
		end)
	end
	
	if noScaling ~= true then
		-- Apply multipliers
		val *= self.Player.Surge.Value/100
		if self.Player.Stress.Value > self.Player.Surge.Value then
			val *= (self.Player.Surge.Value)/(self.Player.Stress.Value)
		end
		
		val *= self.Sections[self.Section].RPMultiplier or 1
		
		if self.IntensityInfo.RPMultiplier then
			val *= self.IntensityInfo.RPMultiplier
		end
	end
	
	self.RankPoints += val
	events.Gamemodes.ReliableUpdateData:FireClient(self.Player,
		{
			RankPoints = self.RankPoints,
			ID = self.StartTime
		}
	)
	
	self:UpdateScore()
end

function Tracker:AddPower(val, noScaling)
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end

	if noScaling ~= true then
		if self.IntensityInfo.PowerMultiplier then
			val *= self.IntensityInfo.PowerMultiplier
		end
	end

	if self.Info == nil then
		return
	end

	self.Power += val
	self.Intensity += val
	
	self:UpdateScore()
end

function Tracker:Damage(val, noScaling)
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end
	
	if noScaling ~= true then
		if self.IntensityInfo.DecayMultiplier then
			val *= self.IntensityInfo.DecayMultiplier
		end
	end

	self.Integrity -= val

	self:UpdateScore()
end

function Tracker:CheckQuit() -- AUTOCRASH CALCULATIONS
	local quit = self.QuitCriteria
	if typeof(quit) ~= "table" then
		return nil -- No criteria
	end

	local reason = nil
	
	-- add later

	if reason then
		self.CrashReason = reason
		self.Alive = false
		self:Finalize({Discard = true, Instant = true})
	end
end

function Tracker:Pause(origin) -- Just for the timer lol
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end

	self.Running = false
	local intervals = self.Stats[self.Section].Intervals
	if intervals[#intervals] == nil or intervals[#intervals][2] then
		return -- Don't stop an interval if it's already stopped
	end
	intervals[#intervals][2] = origin or game.Workspace:GetServerTimeNow()

	events.Gamemodes.ReliableUpdateData:FireClient(
		self.Player,
		{	
			Stats = {
				[self.Section] = {
					Intervals = intervals
				}
			},
			ID = self.StartTime
		}
	)
	
	print(self.Player.Name.." paused")
end

function Tracker:Resume(origin) -- same thing basically
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end

	self.Running = true
	local intervals = self.Stats[self.Section].Intervals
	if #intervals > 0 and (intervals[#intervals] == nil or intervals[#intervals][2] == nil) then
		return -- Don't start a new interval if the current one is still running
	end
	intervals[#intervals + 1] = {origin or game.Workspace:GetServerTimeNow()}
	
	events.Gamemodes.ReliableUpdateData:FireClient(
		self.Player,
		{
			Stats = {
				[self.Section] = {
					Intervals = intervals
				}
			},
			ID = self.StartTime
		}
	)
	print("Resumed")
end

function Tracker:UpdateRankFlag() -- True only while the player is actively playing ranked
	local flag = self.Player:FindFirstChild("Ranked")
	if flag == nil then
		flag = Instance.new("BoolValue")
		flag.Name = "Ranked"
		flag.Parent = self.Player
	end
	flag.Value = self.Ranked
end

function Tracker:SetRank(val)
	if type(val) ~= "boolean" then
		return nil
	end
	self.Ranked = val
	self:UpdateRankFlag()
end

function Tracker:Finalize(options) -- Ends everything and finalizes the player's score
	if type(options) ~= "table" then
		options = {} -- Use defaults
	end
	if self.Active == false then -- Prevents post-finish editing
		return nil
	end
	
	if self.Player then
		-- Clear replicated values, attributes, etc.
		if self.Player:FindFirstChild("InRun") then
			self.Player.InRun.Value = false
		end
		local attrs = self.Player:GetAttributes()
		for name, v in pairs(attrs) do
			self.Player:SetAttribute(name, nil)
		end
	end

	if options.Failed == true then
		self.Alive = false
		self.Stats[self.Section].Survival = false
	end

	-- 全部断掉. (Lao Gan Ma)
	-- He says, "Disconnect All." Also, buddy, you are NOT Ryoshu. (Brian)
	if options.Advance == true and self.Section == #self.Sections then -- Also finish the current running section, e.g. shutdown
		self:NextSection(options.Origin, true)
	end
	
	self.Power = math.min(self.Sections[self.Section].Goal or self.Info.TrueGoal, self.Power)
	
	local finalStats = self.Stats[self.Section]
	if finalStats.Intervals[#finalStats.Intervals] and finalStats.Intervals[#finalStats.Intervals][2] == nil then
		finalStats.Intervals[#finalStats.Intervals][2] = options.Origin or game.Workspace:GetServerTimeNow()
	end

	self.Active = false -- No changes possible
	self.Running = false
	
	self.Handler.OnEnd(self.Player, options)
	
	if self.Info.Unlisted then
		options.Discard = true
	end
	
	self:UpdateRankFlag()
	for i, v in ipairs(self.Connections) do
		v:Disconnect()
	end

	if options.Instant then
		self.Alive = false
	end

	self:UpdateScore(true) -- Last check!

	self.TotalTime = 0
	for i, fStats in ipairs(self.Stats) do
		if typeof(fStats.Time) == "number" then
			fStats.Time = IntResolve.GetTime(fStats.Intervals)
			self.TotalTime += fStats.Time
		end
	end
	if self.Alive == false then
		-- Section was incomplete
		if self.Stats[self.Section].Time ~= nil then
			self.Stats[self.Section].Time = "Incomplete"
		end
		self.Stats[self.Section].Survival = false
	end
	if options.Instant == true then -- Autocrashed runs still save, but unranked
		self.Ranked = false
	end

	if self.Alive then
		print(self.Player.Name.." has finished! Final RP: "..tostring(self.RankPoints))
	else
		print(self.Player.Name.." has died! Final RP: "..tostring(self.RankPoints))
		if not options.Instant then
			if self.Player.Character then
				self.Player.Character:BreakJoints()
			end
		end
	end

	-- Set the run DATE
	self.Date = DateTime.now().UnixTimestamp

	if options.Instant == true or self.Info.CustomTransition then
		-- NOTE! This could cause problems down the line
		cache[self.Player] = {Gamemode = self.Gamemode}
		
		self:Destroy()
		return nil
	end
	
	options.Alive = self.Alive
	options.Reason = self.CrashReason
	rStorage.Events.Gamemodes.Finished:FireClient(self.Player, options)
	events.Gamemodes.ReliableUpdateData:FireClient(
		self.Player,
		{
			Stats = self.Stats,
			TotalTime = self.TotalTime,
			Section = self.Section,
			Power = self.Power,
			Integrity = self.Integrity,
			RankPoints = self.RankPoints,
			Alive = self.Alive,
			ID = self.StartTime
		}
	)
	
	if options.Discard == true then -- Score discarded for reasons
		cache[self.Player] = {Gamemode = self.Gamemode}
		self:Destroy()
		return nil
	end

	-- Add the score to the player's recent bests.
	self.Handler = nil
	local clone = deepClone(self)
	clone.Info = nil
	clone.Sections = nil
	clone.Preferences = nil
	clone.Connections = nil
	clone.Active = nil
	clone.Running = nil
	clone.QuitCriteria = nil
	clone.IntensityInfo = nil
	for i, v in pairs(clone.Stats) do
		v.Intervals = nil
	end
	
	-- Submit
	cache[self.Player] = clone
	local success, result = pcall(function()
		return RecordHandler.SubmitScore(self.Player, deepClone(clone))
	end)
	if not success then
		warn(result)
	end
	
	events.Gamemodes.ShowResult:FireClient(self.Player, clone, success and result)
	
	-- And the Tracker cast itself off the highest cliff in all of Greece.
	-- Sing with me, sing for the year
	-- Sing for the laughter, sing for the tears
	self:Destroy()
end

function Tracker:Destroy() -- Cleanup and remove
	if trackers[self.Player] then
		trackers[self.Player] = nil
	end
end

-- Module functions
function module.StartRun(plr: Instance, gamemode, ...)
	if trackers[plr] then
		return -- nope.
	end
	if type(gamemode) ~= "string" or not Gamemodes:FindFirstChild(gamemode) then
		return -- not valid gamemode
	end
	if ModeInfo:GetMode(gamemode) == nil then
		return -- Not valid gamemode
	end
	
	trackers[plr] = Tracker.new(plr, gamemode, ...)
	-- Mark the player as "fresh"
	DSHandler.SetValue(plr, "LastLogin", DateTime.now().UnixTimestamp)
end

function module.Restart(plr)
	if not trackers[plr] and not cache[plr] then
		return -- Nothing to restart
	end
	
	if trackers[plr] then
		if trackers[plr].TotalTime == 0 then
			return -- Hasn't even started
		end
		-- Restart a live copy
		local mode = trackers[plr].Gamemode
		trackers[plr]:Finalize({Instant = true, Discard = true})
		events.Gamemodes.Restarting:FireClient(plr)
		module.StartRun(plr, mode)
	else
		-- Restart a description of what once was
		local mode = cache[plr].Gamemode
		events.Gamemodes.Restarting:FireClient(plr)
		module.StartRun(plr, mode)
	end
end

function module.Finalize(plr, opts)
	if typeof(opts) ~= "table" then
		opts = {}
	end
	if trackers[plr] then
		if trackers[plr].TotalTime == 0 then
			return -- Hasn't even started
		end
		trackers[plr]:Finalize(opts)
	end
end

function module:GetLink()
	return trackers
end

function module:Get(plr)
	return trackers[plr]
end

-- fun fact you can actually DO this.
local exposed = {
	"Pause", "Resume", "Increment", "NextSection", "SetRank", "Damage"
}
for i, v in pairs(exposed) do
	-- Generates a module function based on everything the tracker has
	module[v] = function(plr, ...)
		if trackers[plr] then
			return Tracker[v](trackers[plr], ...)
		end
	end
end

events.Gamemodes.StartRequest.OnServerEvent:Connect(function(plr, ...)
	module.StartRun(plr, ...)
end)
events.Gamemodes.RestartRequest.OnServerEvent:Connect(function(plr, ...)
	module.Restart(plr, ...)
end)
events.Gamemodes.QuitRequest.OnServerEvent:Connect(function(plr, opts)
	opts = typeof(opts) == "table" and opts or {}
	opts.Discard = true -- if you QUIT, you likely don't want a saved result
	opts.Instant = true -- nor do you want massive load time
	module.Finalize(plr, opts)
end)

return module