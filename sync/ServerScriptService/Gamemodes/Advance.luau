local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local events = rStorage:WaitForChild("Events")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))
const util = require(rStorage.Modules.Utility)

const modeInfo = require(rStorage.Modules.Databases.ModeInfo):GetMode(script.Name)

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = copy

const baseValues = util.BaseValues
const enemyValues = util.EnemyValues

function module.Initiate(tracker)
	local plr = tracker.Player
	if sequences[plr] then
		return
	end
	
	local facility = plr.Facility.Value or game.Workspace.Facilities:WaitForChild(plr.Name)
	if not facility then
		return
	end
	local handler = facilityPack.Initiate(facility)
	
	-- :clockieBaseballBat:
	local hazards = facility:WaitForChild("Hazards"):GetChildren()
	local hazardCount = #hazards -- Saved in place for future
	local currentHazard = 0
	hazards = util.skibidiShuffle(hazards)
	
	local lastDegree = 1
	
	local connections = {}
	
	-- Generate everything that the scorer needs to see.
	local mainThread = nil
	local subThreads = {}
	local terminate = false
	local lastSec = 1
	local mainSequence = function()	
		-- Obstacle chaining
		task.spawn(function()
			while not terminate do
				local res = handler.ObstacleManager.Chain(plr, 1, tracker.IntensityInfo.GroupPercent or 1)
				while tracker.Running == false and not terminate do
					task.wait()
				end
				task.wait()
			end
		end)
	end
	local start = function()
		-- Starting sequence
		local char = plr.Character or plr.CharacterAdded:Wait()
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Ultimate")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Ultimate")
			task.wait()
		until char.CharacterState.Value == "Ultimate"
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Success.Visible = false
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Fail.Visible = false

		local startTime = game.Workspace:GetServerTimeNow() + 2.5
		events.Gamemodes.Scene:FireClient(plr, "ReadyGo", startTime, tracker.Gamemode)
		repeat
			task.wait()
		until game.Workspace:GetServerTimeNow() >= startTime or not tracker.Active
		if not tracker.Active then
			return
		end
		tracker:Resume(startTime)
		
		-- IGNITE REACTOR
		handler.ReactorManager.ToggleCore(true)

		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Idle")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Idle")
			task.wait()
		until char.CharacterState.Value == "Idle"
		
		mainThread = task.spawn(mainSequence)
	end
	local function update(dt)
		local retState = {
			Power = 1,
			Integrity = 0
		}
		
		-- Custom to each mode, but under normal ops, gradually ramp up hazards
		if tracker.Sections[tracker.Section].SectionType == nil then
			-- From Intensity 1-10, start progressively activating hazards (linear)
			
			local progress = math.clamp((tracker.Intensity - 1)/9, 0, 1)
			local index = math.ceil(hazardCount * progress)
			if index > currentHazard then
				for i = currentHazard, index do
					if hazards[i] then
						handler.HazardManager.ToggleHazard(hazards[i], true)
					end
				end
				currentHazard = index
			end
		elseif hazards then -- TERRIBLE DATA STORAGE PRACTICES!!!!!!!!
			hazards = nil
			handler.HazardManager.ToggleGroup("", true)
		end
		
		-- Check for intensity changes
		if type(tracker.IntensityInfo.Degree) == "number" and type(lastDegree) == "number" then
			if tracker.IntensityInfo.Degree > lastDegree then
				if tracker.IntensityInfo.Degree == 2 then
					handler.Lights.LightsOn(Color3.new(1, 1, 0.5))
				elseif tracker.IntensityInfo.Degree == 3 then
					handler.Lights.LightsOn(Color3.new(1, 0.5, 0))
				elseif tracker.IntensityInfo.Degree == 4 then
					handler.Lights.LightsOn(Color3.new(1, 0, 0))
				end
			end
		end
		lastDegree = tracker.IntensityInfo.Degree
		
		local obstacleStats = handler.ObstacleManager.Update(dt)
		for i, v in pairs(obstacleStats) do
			-- Find stuff impacted by YOU!
			if i == 0 or i == plr.UserId then
				retState.Power -= v.Power or 0 -- Power sapped
				retState.Integrity -= v.Damage or 0 -- Damage taken
			end
		end
		
		local enemyStats = handler.EnemyManager.Update(dt)
		
		-- not in every gamemode but
		retState.Power = math.max(0, retState.Power)
		retState.Power *= tracker.Sections[tracker.Section].PowerGen
		retState.Power *= dt
		
		if retState.Integrity == 0 then
			-- Passive regen
			retState.Integrity = tracker.IntensityInfo.Regen * dt
		end
		
		-- SET REACTOR STATS
		facility.ReactorCore.Shield.Transparency = tracker.Integrity/100
		facility.ReactorCore.Inner.Center.Critical.Rate = (
			tracker.Integrity > 50 and 0
			or (50 - tracker.Integrity) * 2
		)
		facility.ReactorCore.Inner.Smoke.Rate = facility.ReactorCore.Inner.Center.Critical.Rate/2
		facility.ReactorCore.Inner.CoreHum.PlaybackSpeed = (
			tracker.Integrity > 50 and 2 - (tracker.Integrity - 50)/50
			or 2 + (1 - tracker.Integrity/50) * 8
		)
		
		return retState
	end
	local function onClear(inst, p, origin)
		if p ~= plr then
			return -- not mine
		end
		
		-- PLACEHOLDER CODE
		local class = (inst.PrimaryPart and inst.PrimaryPart:GetAttribute("Class")) or "PipeLeak"
		local values = baseValues[class] or baseValues.PipeLeak
		if inst:FindFirstChild("HazardType") and inst.HazardType.Value == "Special" then
			values = baseValues.Capstone
		end
		tracker:Increment(values.RP)
		tracker:AddPower(values.Power)
		tracker:Damage(values.Heal * -1, true)
	end
	table.insert(connections, facility.Events.ObstacleClear.Event:Connect(onClear))
	
	local function onKnockout(inst, p)
		if p ~= plr then
			return -- not mine
		end
		
		local class = inst:GetAttribute("MobClass")
		local values = enemyValues[class] or enemyValues.Generic
		tracker:Increment(values.RP)
		tracker:AddPower(values.Power)
		tracker:Damage(values.Heal * -1, true)
	end
	table.insert(connections, facility.Events.EnemyClear.Event:Connect(onKnockout))
	
	local function sectionClear()
		if lastSec == tracker.Section then
			return -- Alreayd ran
		end
		lastSec = tracker.Section
		
		-- receives the NEW section
		if tracker.Section == 11 then
			tracker.RushVariant = (tracker.RankPoints >= 26 and "PowerlessRush") or "LimitedRush"
			tracker:Pause()
			handler.ObstacleManager.CancelChain(plr)
			handler.EnemyManager.Reset()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Alright, that's quota for today!",
				2
			)
			task.wait(3)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Now head back and shut d-",
				1.5
			)
			task.wait(1.5)
			handler.Lights.LightsOff()
			plr:SetAttribute("LightingPreset", 
				tracker.RushVariant == "LimitedRush" and "LimitedRush" or "AdvancePowerlessRush"
			)
			task.wait(1.5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"That is not good.",
				1.5
			)
			task.wait(2)
			
			tracker:Resume()
			events.Gamemodes.Scene:FireClient(plr, "Credits")
			-- it begins.
			
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"<b>Keep generating power!</b> I'll reroute it to the panel!",
				3.5,
				{Alert = true}
			)
			task.wait(3.5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"If it powers on in time, the reactor will shut down correctly!",
				5,
				{Alert = true}
			)
			task.wait(3)
		elseif tracker.Section == 12 then
			rStorage.Events.Caption:FireClient(plr,
				"PA System",
				"Reactor controls restored. Shutdown is now in progress.",
				3.5,
				{Alert = true}
			)
			task.wait(3.75)
			rStorage.Events.Caption:FireClient(plr,
				"PA System",
				"<b>Continue repairing hazards</b> until ALL CLEAR.",
				5,
				{Alert = true}
			)
		else
			local lastStats = tracker.Stats[tracker.Section - 1]
			if modeInfo.Sections[tracker.Section + 1].SectionType == "Rush" and modeInfo.Sections[tracker.Section].SectionType ~= "Rush" and modeInfo.PowerlessThreshold - tracker.RankPoints <= 3 then
				rStorage.Events.Caption:FireClient(plr,
					"Shift Supervisor",
					"The <b>facility grid</b>'s getting overloaded from how well you're doing!",
					5,
					{Alert = true}
				)
			elseif lastStats.Cool then
				rStorage.Events.Caption:FireClient(plr,
					"Shift Supervisor",
					"Nice pace! I'm turning up the output!",
					3.5,
					{Alert = true}
				)
			elseif lastStats.Stale then
				rStorage.Events.Caption:FireClient(plr,
					"Shift Supervisor",
					"Let's pick up the pace a bit, alright?",
					3.5,
					{Alert = true}
				)
			end
		end
	end
	
	local function cleanup()
		for i, v in pairs(connections) do
			v:Disconnect()
		end
		sequences[plr] = nil
		if mainThread then
			task.cancel(mainThread)
		end
		for i, v in pairs(subThreads) do
			task.cancel(v)
		end
		
		terminate = true
		
		-- AAAAAA
		handler.ReactorManager.ToggleCore(false)
		if tracker.Integrity <= 0 then
			handler.ReactorManager.Explode()
		end
		
		if tracker.Alive and tracker.Power >= modeInfo.Goal then
			rStorage.Events.Caption:FireClient(plr,
				"PA System",
				"<b>The reactor has successfully shut down.</b> All staff, proceed with normal end-of-day operations.",
				5,
				{Alert = true}
			)
		end
		
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Success.Visible = (tracker.Alive)
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Fail.Visible = (not tracker.Alive)
		facility.Controls.MainPanel.Highlight.Enabled = false
		facilityPack.Reset(facility, plr)
	end
	local returnSequence = {
		Start = start,
		Update = update,
		OnSectionClear = sectionClear,
		OnEnd = cleanup,
	}
	
	sequences[plr] = returnSequence
	return returnSequence
end

return module