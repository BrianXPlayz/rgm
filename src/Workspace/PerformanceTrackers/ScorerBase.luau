--[[
*THE SCORER BASE*

This is a CORE SCRIPT, and if you mess this up, I'll be very mad...

Shared tracker logic for the Disaster and Mission scorers. Each of them calls ScorerBase.new(hooks)
to get its OWN scorer (own trackers and state), and only supplies what's different through hooks:
	Setup(tracker, arg)         REQUIRED. Sets identity fields, EventInfo and the raw Criteria.
	FlatCriteria                If true, results save Criteria as one table + Stats[i].Weight (disaster format).
	OnCharacter(tracker, char)  Returns an extra connection to track for each character.
	OnTick(tracker)             Runs every heartbeat while the tracker is running.
	AdjustScore(tracker, sum)   Returns the adjusted score (e.g. panel penalty).
	OnFinalize(tracker)         Runs once the final score and rank are set.
	OnFinish(tracker, discard)  Finish effects for runs that weren't autocrashed.
	SubmitArgs(tracker)         Extra argument for DFGHandler.SubmitScore.
	OnTrackerAdded(tracker)     Runs once a new tracker is in the list.
	OnDestroy(tracker)          Runs after a tracker is removed from the list.
	OnEnd(options)              Runs when tracking ends for everyone.
	VoteTypes                   Vote types this scorer uses, in the order they're checked. Defaults to {"Restart"}.
	CanPass(voteType, trackers) Returns false to hold a vote even when everyone has cast it.
	OnVotesChanged(counts, trackers)  Runs whenever votes are recounted (counts is nil when nothing is tracked).
What happens when a vote passes is set with scorer:OnVotePassed(voteType, fn).
]]

--[[
*METATABLES GUIDE*
or, in other words, OBJECT ORIENTED PROGRAMMING 🦅🦅🦅🦅🦅🦅

As you can see, Tracker has... methods? How? Simple, metatables.
Metatables essentially function as classes, you define them as normal
tables. By setting the index to itself you can create objects.

Metamethods/Metafunctions follow the format of:
	function Class.Name(params) -- Static, callable on class only
		-- add stuff here
	end
	
Or:
	function Class:Name(params) -- Nonstatic, callable on objects only
		-- add stuff here
	end

If you have basic experience with OOP, this is all you really have to
know. If not, here's a basic summary:
- CLASSES are TYPES of objects like Vector3, Vector2, UDim2, etc.
- OBJECTS are instances of a certain CLASS. (for example, Vector3 is a
  class, game.Workspace.Part.Position is an object of Vector3 type/class)
- "." functions are ONLY usable on the CLASS (for example, Vector3.new()
  works, game.Workspace.Part.Position.new() doesn't)
- ":" functions are ONLY usable on OBJECTS of a class (for example,
  game.Workspace.Part.Position:Floor() works, Vector3:Floor() doesn't)
- "." calls without a "()" are accessing VARIABLES within the objects
  or children (for example, game.Workspace.Part.Position.Magnitude works,
  game.Workspace.Part.Position.Magnitude() doesn't)
- Whether a function has a "." or ":" does not affect whether it can return
  a value.
]]

-- Variables
local rService = game:GetService("RunService")
local rStorage = game:GetService("ReplicatedStorage")
local sScriptService = game:GetService("ServerScriptService")
local players = game:GetService("Players")

local DSHandler = require(rStorage.DataStoreHandler)
local DFGHandler = require(sScriptService.Modules.DFGAndRanks)
local mInfo = require(rStorage.Modules.Databases.MissionInfo)
local RunSettings = require(rStorage.Modules.RunSettings)
local values = require(rStorage.Modules.ValueTables):GetValue()

local Preferences = {}

local ScorerBase = {}

local function resolveCriteria(criteria)
	if typeof(criteria) == "string" then
		return mInfo:GetCriteria(criteria)
	end
	return criteria
end

function ScorerBase.new(hooks)
	local scorer = {}
	local trackers = {} -- List of all ongoing scoring devices lol
	local busy = false -- Whether a tracker is already being trackinged
	local autoConnect = nil
	local startTime = 0 -- Universal start time
	local ending = false -- Blocks votes while tracking is being ended for everyone

	local voteTypes = hooks.VoteTypes or {"Restart"}
	local votes = {}
	local votePassed = {} -- What happens when each vote type passes
	local checkVotes = nil
	local function resetVotes()
		for _, voteType in ipairs(voteTypes) do
			votes[voteType] = {}
		end
	end
	resetVotes()

	-- OOP Handling
	local Tracker = {} -- Discount classes, function exactly the same
	Tracker.__index = Tracker -- Ensures this is a metatable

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
		setmetatable(clone, Tracker)
		return clone
	end

	-- Tracker functions
	function Tracker.new(plr, arg, ranked, start)
		local self = setmetatable({}, Tracker)

		if plr:FindFirstChild("Survived") then
			plr.Survived:Destroy()
		end

		self.Player = plr
		self.Loadouts = {}
		self.Comment = ""
		self.ExtraRewinds = 0
		hooks.Setup(self, arg)

		if start then -- Manual override
			self.StartTime = start
		elseif startTime > 0 then -- There is a valid UST
			self.StartTime = startTime
		else -- Worst case
			self.StartTime = os.clock()
		end
		self.Running = true
		self.Active = true
		self.Alive = true
		self.SpeedEligible = (#players:GetPlayers()) == 1
		
		self.Preferences = Preferences[plr]
		self.QuitCriteria = self.Preferences.AutoCrash
		print(self.QuitCriteria)
		self.Ranked = (ranked ~= false and self.Preferences.Unranked ~= true)
		self:UpdateRankFlag()
		
		self.Section = 1
		self.Sections = self.EventInfo["Sections"]
		self.TotalTime = 0
		self.Connections = {}
		self.Score = 0
		self.PreviousChain = 0
		self.Shutdown = false -- Only toggled when a shutdown works
		self.CrashReason = nil
		plr:WaitForChild("Rewinds").Value = (self.EventInfo["Rewinds"] or 3) + self.ExtraRewinds

		self:SetupSections()

		self.Date = nil
		self.Rank = "SUPER F" -- in case of unfinished
		self.Accuracy = 0
		self.MaxUncap = 1
		self.MaxScore = 100000

		task.spawn(function() -- So the thread doesn't yield.
			self:Init()
		end)

		return self
	end

	function Tracker:SetupSections() -- Builds each section's criteria, thresholds, and stats
		local info = self.EventInfo

		-- Section weights, normalized so they add up to 1
		local raw = resolveCriteria(self.Criteria)
		local weights = {}
		local total = 0
		for i = 1, self.Sections do
			local weight = 1
			if info["SectionWeights"] then
				weight = info["SectionWeights"][i] or 0
			elseif self.DefaultSectionWeights then
				weight = self.DefaultSectionWeights[i] or 0
			elseif raw[1] ~= nil then
				weight = raw[i]["Weight"] or 1
			end
			weights[i] = weight
			total += weight
		end
		if total <= 0 then
			total = 1
		end

		self.Criteria = {}
		self.Thresholds = info.Thresholds
		self.Stats = {}
		self.Breakdown = {} -- Per-stat DFG bonus tracking: Raw (uncapped) vs Recorded (actual) score
		for i = 1, self.Sections do
			local criteria = raw
			if raw[1] ~= nil then -- A list of criteria, one per section
				criteria = resolveCriteria(raw[i]["Criteria"])
			end
			self.Criteria[i] = {Criteria = criteria, Weight = weights[i] / total}

			-- Every criterion gets a stat key
			self.Stats[i] = {}
			self.Breakdown[i] = {}
			for name in pairs(criteria) do
				if name == "Style (Peak)" then
					self.Stats[i]["StylePeak"] = 0
				elseif name == "Style (Chain)" then
					self.Stats[i]["ComboBreaks"] = 0
				elseif name == "Survival" then
					self.Stats[i]["Survival"] = true
				else
					self.Stats[i][name] = 0
				end
				self.Stats[i].Weight = weights[i] / total
				-- RAW: The raw score, before any capping or scaling
				-- TRUE: Raw score subjected to MaxUncap. Used in Pro Score.
				-- RECORDED: Entirely capped score.
				-- ACCURACY: Raw as a fraction of the criterion's maximum (uncapped).
				-- CLAMPEDACCURACY: Recorded as a fraction of the criterion's maximum (capped at 100%).
				self.Breakdown[i][name] = {Raw = 0, True = 0, Recorded = 0, Accuracy = 0, ClampedAccuracy = 0}
			end
		end
	end

	function Tracker:Init()
		local function increment(dt) -- For the timer, what else would it be?
			if self.Running == false then
				return nil
			end

			local sStats = self.Stats[self.Section]
			local update = false
			if sStats.Time then
				sStats.Time += dt
				-- Time only affects the score between the first and last time thresholds
				local times = self.Thresholds[self.Section]["Time"]
				if times and sStats.Time > times[1].Requirement and sStats.Time <= times[#times].Requirement then
					update = true
				end
			end
			if sStats.StylePeak and self.Player.StylePoints.Value > sStats.StylePeak then -- SP Peak tracking
				sStats.StylePeak = self.Player.StylePoints.Value
				update = true
			end
			if hooks.OnTick then
				hooks.OnTick(self)
			end
			if update then
				self:UpdateScore()
			end
		end

		local function chainUpdate() -- For SP chain tracking
			local sStats = self.Stats[self.Section]
			local broken = self.Player.Chain.Value < self.PreviousChain
			self.PreviousChain = self.Player.Chain.Value
			if sStats.ComboBreaks == nil then
				return nil -- Not being tracked this section
			end

			if broken then
				sStats.ComboBreaks += 1
			end
			self:UpdateScore()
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
			-- A life is always used up, but only counted in sections that track Rewinds
			self.Player.Rewinds.Value -= 1
			if self.Stats[self.Section].Rewinds then
				self.Stats[self.Section].Rewinds += 1
			end
			if self.Player.Rewinds.Value <= 0 then -- Final death
				self.Alive = false
				self.Stats[self.Section].Survival = false
				self:Finalize({})
			else
				self:UpdateScore()
			end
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
			if hooks.OnCharacter then
				local extra = hooks.OnCharacter(self, char)
				if extra then
					table.insert(self.Connections, extra)
				end
			end
			-- Best-effort loadout logging; runs in its own thread so a slow/stuck DataStore call
			-- (e.g. throttling) can never block the essential connections set up right after this.
			task.spawn(function()
				local current = DSHandler:GetValue(self.Player, "Inventory")
				table.insert(self.Loadouts, current)
			end)
		end

		if self.Player.Character then -- Who knows?
			onChar(self.Player.Character)
		end

		local tConnect = rService.Heartbeat:Connect(increment)
		local charConnect = self.Player.CharacterAdded:Connect(onChar)
		local chainConnect = self.Player.Chain.Changed:Connect(chainUpdate)
		local emergency = self.Player.AncestryChanged:Connect(function() -- Players who leave lose their run
			if self.Player.Parent == nil then
				self:Finalize({Discard = true})
				self:Destroy()
			end
		end)

		-- Insert all connections
		table.insert(self.Connections, tConnect)
		table.insert(self.Connections, charConnect)
		table.insert(self.Connections, chainConnect)
		table.insert(self.Connections, emergency)
		-- First update
		self:UpdateScore()
	end

	function Tracker:UpdateScore(final) -- Does a full update of the player's score.
		if self.Active == false and final ~= true then -- Prevents post-finish editing
			return nil
		end

		local sum = 0
		local potential = 0 -- Highest score still possible, only for display
		local crashPot = 0 -- Highest score still possible WITH ALL SECTIONS
		local reached = 0 -- Total weight of the sections reached so far
		for i = 1, self.Section do
			local dist = self.Criteria[i]["Criteria"]
			local secWeight = self.Criteria[i]["Weight"] -- Section's share of the whole score; Breakdown values include it
			local thresholds = self.Thresholds[i]
			local currStats = self.Stats[i]
			local secSum = 0
			local secPot = 0
			
			for name, weight in pairs(dist) do
				-- Loop over each stat. Name is stat name, weight is % of score
				if thresholds[name] then
					--[[
					Step-linear falloff.
					Linear-step falloff?
					You know what I mean. Linear falloff BETWEEN STEPS.
					]]
					-- Style (Chain) is tracked as ComboBreaks in Stats; everything else keeps its own name.
					local statKey = (name == "Style (Chain)") and "ComboBreaks" or name
					local earned = 0 -- Placeholder
					for order, compInfo in ipairs(thresholds[name]) do
						--[[
						compInfo is the list of steps w/ values
						if compInfo.below, you want the stat as LOW as possible, vice versa, for a good score
						]]
						if type(currStats[statKey]) == "number" then
							if currStats[statKey] == compInfo.Requirement or (currStats[statKey] < compInfo.Requirement) == (compInfo.Below == true) then
								-- In this bracket, or better.
								if order == 1 then
									-- Since this is the first bracket, you get the full value.
									earned = weight * compInfo.Value * 100000
								else
									-- Classic linear interpolation for value
									earned = weight * (thresholds[name][order - 1].Value -- Base value
										-- Difference between this step and last step's value
										-- If negative, will still negate the negative in next step to get the correct value.
										+ (compInfo.Value - thresholds[name][order - 1].Value)
										-- Times how far you were from the PREVIOUS stat
										* (currStats[statKey] - thresholds[name][order - 1].Requirement)
										--[[
										Divided by the difference between this step's requirement
										and the last step's requirement for your stat's value
										]]
										/ (compInfo.Requirement - thresholds[name][order - 1].Requirement)
										-- Equals your actual earned place!
									) * 100000
								end
								break
							end
						elseif type(currStats[statKey]) == "boolean" then
							if (currStats[statKey] == compInfo.Requirement) == (compInfo.Invert ~= true) then
								earned = weight * compInfo.Value * 100000
								break
							end
						end
					end
					
					if type(currStats[statKey]) == "number" and earned == weight * 100000 then
						local tierList = thresholds[name]
						local best, worst = tierList[1], tierList[#tierList]
						self.Breakdown[i][name].Raw = weight * (worst.Requirement - currStats[statKey]) / (worst.Requirement - best.Requirement) * 100000 * secWeight
					else
						self.Breakdown[i][name].Raw = earned * secWeight
					end
					self.Breakdown[i][name].Recorded = earned * secWeight
					self.Breakdown[i][name].Accuracy = self.Breakdown[i][name].Raw/(weight * 100000 * secWeight)
					self.Breakdown[i][name].ClampedAccuracy = earned/(weight * 100000)
					
					secSum += earned
					secPot += earned
				end
			end

			currStats.Score = secSum
			sum += secSum * secWeight
			potential += secPot * secWeight
			reached += secWeight
		end
		crashPot += potential
		for j = self.Section + 1, #self.Stats do
			-- just add the max score possible for a section
			crashPot += self.Criteria[j].Weight * 100000
		end

		if hooks.AdjustScore then
			sum = hooks.AdjustScore(self, sum)
		end
		if self.ReachedOnly then -- Only the sections reached count towards the maximum
			self.MaxScore = reached * 100000
			self.Player.MaxScore.Value = potential
		else
			self.MaxScore = 100000
			self.Player.MaxScore.Value = crashPot
		end
		self.Score = sum
		self.Player.Score.Value = sum
		
		self.Accuracy = sum/self.MaxScore

		if final ~= true then
			self:CheckQuit(crashPot)
		else -- Pro Score check
			-- DFG bonus tracking: Raw assumes no cap at the best bracket, Recorded is what actually scored.
			local timeMax = 1
			if self.Accuracy > values.TimeUncapStart then
				timeMax += (self.Accuracy - values.TimeUncapStart) * values.TUFactor * 100
				if self.Accuracy == 1 then
					timeMax = math.huge -- Uncap at 100% acc!
				end
			end
			self.MaxUncap = timeMax
			
			-- Calculate True for Breakdown
			for i, sec in ipairs(self.Breakdown) do
				if i > self.Section then break end
				
				for name, info in pairs(sec) do
					self.Breakdown[i][name].True = math.min(
						self.Breakdown[i][name].Recorded * self.MaxUncap, -- CAPPED (100%) score
						self.Breakdown[i][name].Raw
					)
				end
			end
		end
	end

	function Tracker:CheckQuit(potential) -- AUTOCRASH CALCULATIONS
		local quit = self.QuitCriteria
		if typeof(quit) ~= "table" then
			return nil -- No criteria
		end

		local reason = nil
		if quit["PotentialScore"] and potential < quit["PotentialScore"] then
			reason = "PotentialScore"
		else
			local totals = {Damage = 0, Rewinds = 0, ComboBreaks = 0}
			for _, stats in ipairs(self.Stats) do
				for name in pairs(totals) do
					if typeof(stats[name]) == "number" then
						totals[name] += stats[name]
					end
				end
			end
			if quit["Damage"] and quit["Damage"] > 0 and totals.Damage >= quit["Damage"] then
				reason = "Damage"
			elseif quit["Rewinds"] and quit["Rewinds"] > 0 and totals.Rewinds >= quit["Rewinds"] then
				reason = "Rewinds"
			elseif quit["ComboBreaks"] and quit["ComboBreaks"] > 0 and totals.ComboBreaks >= quit["ComboBreaks"] then
				reason = "ComboBreaks"
			end
		end

		if reason then
			self.CrashReason = reason
			self.Alive = false
			self:Finalize({Discard = true, Instant = true})
		end
	end

	function Tracker:NextSection(origin, done) -- Start the next lap, you know, yadda yadda yadda
		if self.Active == false then -- Prevents post-finish editing
			return nil
		end

		local diff = origin and (os.clock() - origin) or 0
		local cStats = self.Stats[self.Section]
		if self.Running == true and cStats.Time then
			cStats.Time -= diff -- Comp. delay compensation
		end
		cStats.Survival = self.Alive

		if self.Section == self.Sections or done then -- FINISH!
			if done ~= true then -- Only prevents double finalization due to call
				-- from the Finalize function to this when shutdown works
				self:Finalize({Origin = origin})
			end
		else -- Normal update
			self.Section += 1 -- Increment
			cStats = self.Stats[self.Section]
			if self.Running == true and cStats.Time then
				cStats.Time += diff -- Comp. delay compensation
			end
			print(self.Player.Name.." finished Section "..tostring(self.Section - 1))
			self:UpdateScore()
		end
	end

	function Tracker:Pause(origin) -- Just for the timer lol
		if self.Active == false then -- Prevents post-finish editing
			return nil
		end

		self.Running = false
		if origin and self.Stats[self.Section].Time then
			self.Stats[self.Section].Time -= (os.clock() - origin) -- Comp. delay compensation
		end
		print(self.Player.Name.." paused")
	end

	function Tracker:Resume(origin) -- same thing basically
		if self.Active == false then -- Prevents post-finish editing
			return nil
		end

		self.Running = true
		if origin and self.Stats[self.Section].Time then
			self.Stats[self.Section].Time += (os.clock() - origin) -- Comp. delay compensation
		end
	end

	function Tracker:SetCriteria(name, val, sec)
		if self.Active == false then -- Prevents post-finish editing
			return nil
		end
		if typeof(sec) ~= "number" then
			sec = self.Section
		end

		if self.Stats[sec] == nil or self.Stats[sec][name] == nil then
			return nil
		end
		self.Stats[sec][name] = val
		self:UpdateScore()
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
		
		if options.Failed == true then
			self.Alive = false
			self.Stats[self.Section].Survival = false
		end

		-- 全部断掉. (Lao Gan Ma)
		-- He says, "Disconnect All." Also, buddy, you are NOT Ryoshu. (Brian)
		if options.Advance == true then -- Also finish the current running section, e.g. shutdown
			self:NextSection(options.Origin, true)
		end

		self.Active = false -- No changes possible
		self.Running = false
		self.SpeedEligible = self.SpeedEligible and #players:GetPlayers() == 1
		self:UpdateRankFlag()
		for i, v in ipairs(self.Connections) do
			v:Disconnect()
		end
		
		if options.Instant then
			self.Alive = false
		end

		self.TotalTime = 0
		for i, stats in ipairs(self.Stats) do
			if typeof(stats.Time) == "number" then
				self.TotalTime += stats.Time
			end
		end
		if self.Alive == false then
			-- Section was incomplete
			if self.Stats[self.Section].Time ~= nil then
				self.Stats[self.Section].Time = "Incomplete"
			end
			self.Stats[self.Section].Survival = false
		end
		if typeof(options.Shutdown) == "boolean" then
			self.Shutdown = options.Shutdown
		end
		if options.Instant == true then -- Autocrashed runs still save, but unranked
			self.Ranked = false
		end

		self:UpdateScore(true) -- Last check!

		-- Add "SURVIVED!" tag
		local tag = Instance.new("BoolValue")
		tag.Name = "Survived"
		tag.Value = self.Alive
		tag.Parent = self.Player

		if self.Alive then
			print(self.Player.Name.." has finished! Final score: "..tostring(self.Score))
		else
			print(self.Player.Name.." has died! Final score: "..tostring(self.Score))
		end

		-- Set the run DATE
		self.Date = DateTime.now().UnixTimestamp

		-- Then the run ACCURACY and RANK
		self.Rank = DFGHandler:CalculateRank(self) or "SUPER F"
		if hooks.OnFinalize then
			hooks.OnFinalize(self)
		end
		task.spawn(checkVotes)

		if options.Instant == true then
			self.Player.Rewinds.Value = 0
			if self.Player.Character then
				self.Player.Character:BreakJoints()
				if self.Player.Character:FindFirstChild("Humanoid") then
					self.Player.Character.Humanoid.Health = math.huge * -1
					self.Player.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
				end
			end
			rStorage.Events.Missions.AutoCrash:Fire(self.Player)
			return nil
		elseif hooks.OnFinish then
			hooks.OnFinish(self, options.Discard)
		end

		if options.Discard == true then -- Score discarded for reasons
			return nil
		end

		-- Add the score to the player's recent bests.
		local clone = deepClone(self)
		clone.EventInfo = nil
		clone.Preferences = nil
		clone.Connections = nil
		clone.Active = nil
		clone.Running = nil
		
		if hooks.SubmitArgs then
			self.Impact = DFGHandler.SubmitScore(self.Player, clone, hooks.SubmitArgs(self))
		else
			self.Impact = DFGHandler.SubmitScore(self.Player, clone)
		end
	end

	function Tracker:Destroy() -- Cleanup and remove
		local index = table.find(trackers, self)
		if index then
			table.remove(trackers, index)
		end
		if hooks.OnDestroy then
			hooks.OnDestroy(self)
		end
		checkVotes()
	end

	-- Scorer functions
	local function createTracker(plr, arg, ranked)
		task.spawn(function() -- Tracker.new yields, so this keeps the caller moving
			local tracker = Tracker.new(plr, arg, ranked)
			table.insert(trackers, tracker)
			if hooks.OnTrackerAdded then
				hooks.OnTrackerAdded(tracker)
			end
			checkVotes()
		end)
	end

	function scorer.BeginTracking(_, argFor, onPlayer) -- argFor(plr) gives each tracker's Setup arg
		if busy == true then
			return false -- Already tracking
		end
		busy = true
		resetVotes()
		
		RunSettings:Lock()
		Preferences = RunSettings:GetValues()

		-- Clear out previous trackers here. We only do this at the START because of results screens and stuff.
		-- Backwards, since Destroy removes each tracker from this table.
		for i = #trackers, 1, -1 do
			trackers[i]:Destroy()
		end

		startTime = os.clock() -- Set the universal start time.
		for _, plr in ipairs(players:GetPlayers()) do -- Create trackers for everyone
			if onPlayer then
				onPlayer(plr, false)
			end
			createTracker(plr, argFor(plr))
		end

		-- Note that in the full release, joining mid-event will
		-- immediately set your run to UNRANKED.
		autoConnect = players.ChildAdded:Connect(function(plr)
			repeat
				if plr.Parent ~= players then -- left
					return nil
				end
				task.wait()
			until plr.Character and plr.Character:FindFirstChild("CharacterState") and plr.Character:FindFirstChild("CharacterState").Value == "Busy"
			-- Prevents early add ins
			repeat
				if plr.Parent ~= players then -- left
					return nil
				end
				task.wait()
			until plr.Character and plr.Character:FindFirstChild("CharacterState") and plr.Character:FindFirstChild("CharacterState").Value ~= "Busy"
			if onPlayer then
				onPlayer(plr, true)
			end
			createTracker(plr, argFor(plr), false)
		end)
		checkVotes()
		return true
	end

	function scorer.Pause(_, plr, origin) -- origin: when the pause should have happened, for delay compensation
		if busy == false then
			return nil -- Nothing in progress
		end

		origin = origin or os.clock()
		for i, v in ipairs(trackers) do
			if plr and v.Player ~= plr then -- Check in case of only doing for 1 player
				continue
			end
			v:Pause(origin)
		end
	end

	function scorer.Resume(_, plr)
		if busy == false then
			return nil -- Nothing in progress
		end

		local origin = os.clock()
		for i, v in ipairs(trackers) do
			if plr and v.Player ~= plr then -- Check in case of only doing for 1 player
				continue
			end
			v:Resume(origin)
		end
	end

	function scorer.NextSection(_, plr) -- Advance EVERYONE to the next section/lap/wave
		if busy == false then
			return nil -- Nothing in progress
		end

		local origin = os.clock()
		for i, v in ipairs(trackers) do
			if plr and v.Player ~= plr then -- Check in case of only doing for 1 player
				continue
			end
			v:NextSection(origin)
		end
	end

	function scorer.SetCriteria(_, plr, name, val, sec)
		if busy == false then
			return nil -- Nothing in progress
		end

		for i, v in ipairs(trackers) do
			if plr and v.Player ~= plr then -- Check in case of only doing for 1 player
				continue
			end
			v:SetCriteria(name, val, sec)
		end
	end

	function scorer.SetRanked(_, plr, val) -- One player, or everyone if plr is nil
		if type(val) ~= "boolean" then
			return nil
		end
		for i, v in ipairs(trackers) do
			if typeof(plr) == "Instance" and v.Player ~= plr then
				continue
			end
			v:SetRank(val)
		end
	end

	function scorer.End(_, plr, options)
		if busy == false then
			return nil -- Nothing in progress
		end

		if autoConnect ~= nil and plr == nil then -- Stop adding new things
			autoConnect:Disconnect()
			autoConnect = nil
		end

		if plr == nil then
			ending = true
		end
		if type(options) ~= "table" then
			options = {}
		end
		
		local origin = os.clock()
		options.Origin = origin
		-- Stop all trackers and finalize scores
		for i, v in ipairs(table.clone(trackers)) do
			if plr and v.Player ~= plr then -- Check in case of only doing for 1 player
				continue
			end
			v:Finalize(options)
			task.spawn(function()
				DFGHandler:CalcPlayerRank(v.Player)
			end)
		end
		if plr == nil then
			startTime = 0 -- Clear the start time
			busy = false
			ending = false
			resetVotes()
			RunSettings:Unlock()
			
			if hooks.OnEnd then
				hooks.OnEnd(options)
			end
			checkVotes()
		end
	end

	function scorer.FetchResult(_, plr)
		if typeof(plr) == "Instance" then
			for i, v in ipairs(trackers) do
				if v.Player == plr then
					return v
				end
			end
		end
		return nil
	end

	function scorer.IsTracking()
		return busy
	end

	function scorer.GetTrackers()
		return trackers
	end

	function scorer.ClearTrackers()
		for i = #trackers, 1, -1 do
			trackers[i]:Destroy()
		end
	end

	-- Votes
	checkVotes = function()
		if busy == false or ending then
			if hooks.OnVotesChanged then
				hooks.OnVotesChanged(nil, trackers)
			end
			return nil
		end

		-- Only tracked players can vote, so drop anyone else
		local tracked = {}
		local needed = 0
		for _, tracker in ipairs(trackers) do
			if tracker.Player and tracker.Player.Parent ~= nil and tracked[tracker.Player] == nil then
				tracked[tracker.Player] = true
				needed += 1
			end
		end
		
		if rStorage:FindFirstChild("DisasterValues") then
			rStorage.DisasterValues.ActivationThreshold.Value = math.max(
				1, needed * values.PanelPlayerReq
			)
		end
		
		local counts = {}
		for _, voteType in ipairs(voteTypes) do
			local list = votes[voteType]
			for i = #list, 1, -1 do
				if tracked[list[i]] == nil then
					table.remove(list, i)
				end
			end
			counts[voteType] = #list
		end
		if hooks.OnVotesChanged then
			hooks.OnVotesChanged(counts, trackers)
		end
		if needed == 0 then
			return nil
		end

		for _, voteType in ipairs(voteTypes) do
			if busy == false or ending then
				break -- A passed vote ended tracking
			end
			if #votes[voteType] == needed and (hooks.CanPass == nil or hooks.CanPass(voteType, trackers)) then
				votes[voteType] = {}
				if votePassed[voteType] then
					votePassed[voteType]()
				end
			end
		end
	end

	function scorer.Vote(_, plr, voteType, state, skipCheck) -- Returns whether the vote was accepted
		if busy == false or ending or votes[voteType] == nil then
			return false -- Votes only count during a run
		end

		local index = table.find(votes[voteType], plr)
		if state == false then
			if index then
				table.remove(votes[voteType], index)
			end
		elseif index == nil then
			table.insert(votes[voteType], plr)
		end
		if skipCheck ~= true then
			checkVotes()
		end
		return true
	end

	function scorer.CountVotes(_, voteType)
		return votes[voteType] and #votes[voteType] or 0
	end

	function scorer.OnVotePassed(_, voteType, fn)
		votePassed[voteType] = fn
	end

	function scorer.CheckVotes()
		checkVotes()
	end

	-- Restarting is a vote in every scorer, and autocrashing counts as one
	local function voteRestart(plr, state)
		if state == false then
			scorer:Vote(plr, "Restart", false)
			return nil
		end
		if table.find(votes["Restart"] or {}, plr) == nil and scorer:Vote(plr, "Restart", true, true) then
			rStorage.Events.Notification:FireAllClients(
				plr.Name.." wants to restart!",
				string.format("%*/%* votes to restart!", #votes["Restart"], #trackers)
			)
			checkVotes()
		end
	end
	local missionEvents = rStorage:WaitForChild("Events"):WaitForChild("Missions")
	missionEvents:WaitForChild("VoteRestart").OnServerEvent:Connect(voteRestart)
	missionEvents:WaitForChild("AutoCrash").Event:Connect(voteRestart)
	
	players.PlayerAdded:Connect(function()
		-- Update trackers for being speed eligible or not
		if #players:GetPlayers() == 1 then return end

		for _, tracker in ipairs(trackers) do
			tracker.SpeedEligible = false
		end
	end)

	return scorer
end

return ScorerBase