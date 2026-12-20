local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local events = rStorage:WaitForChild("Events")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))
const util = require(rStorage.Modules.Utility)

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = copy

const baseValues = {
	PipeLeak = {
		Power = 0.04,
		RP = 0.025,
		Heal = 1,
	},
	Vent = {
		Power = 0.02,
		RP = 0.015,
		Heal = 0.5,
	},
	CeilingPlank = {
		Power = 0.08,
		RP = 0.035,
		Heal = 2.5,
	},
	Terminal = {
		Power = 0.08,
		RP = 0.035,
		Heal = 2.5,
	},
}
const enemyValues = {
	Generic = {
		Power = 0.02,
		RP = 0.01,
		Heal = 0.5
	},
	Rusher = {
		Power = 0.03,
		RP = 0.02,
		Heal = 1
	},
	Tank = {
		Power = 0.04,
		RP = 0.04,
		Heal = 2
	},
	Sniper = {
		Power = 0.03,
		RP = 0.025,
		Heal = 2
	},
	Sapper = {
		Power = 0.075,
		RP = 0.05,
		Heal = 5
	},
}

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
		local mainPanel = facility:WaitForChild("Controls"):WaitForChild("MainPanel")
		mainPanel:WaitForChild("CharacterHandler"):WaitForChild("StateManager"):WaitForChild("SetLastIdle"):Fire("Ultimate")
		mainPanel.CharacterHandler.StateManager.SetState:Fire("Ultimate")
		mainPanel.Health.Value = 800
		mainPanel.MaxHealth.Value = 800
		mainPanel.Highlight.Enabled = false
		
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
		
		repeat
			task.wait()
		until tracker.Section == 12
		
		-- Panel defense time!
		mainPanel.Highlight.Enabled = true
		mainPanel:WaitForChild("CharacterHandler"):WaitForChild("StateManager"):WaitForChild("SetLastIdle"):Fire("Idle")
		mainPanel.CharacterHandler.StateManager.SetState:Fire("Idle")
		table.insert(connections, mainPanel.CharacterHandler.DeathManager.Died.Event:Once(function()
			tracker:Damage(math.huge, true)
		end))
		mainPanel.Health.Value = 400
		mainPanel.MaxHealth.Value = 400
		
		local lastSpawn = 0
		while tracker.Running do
			if os.clock() - lastSpawn >= 5 then
				-- Spawn 4 enemies
				print("New group")
				for i, v in ipairs(facility.Obstacles.ReactorControl:GetChildren()) do
					local enemy = handler.EnemyManager.Spawn(v, plr)
					local over = Instance.new("ObjectValue")
					over.Name = "Override"
					over.Value = mainPanel
					over.Parent = enemy
				end
				
				lastSpawn = os.clock()
			end
			mainPanel.Highlight.FillColor = Color3.new(
				math.clamp(2 * (1 - mainPanel.Health.Value/mainPanel.MaxHealth.Value), 0, 1),
				math.clamp(mainPanel.Health.Value/mainPanel.MaxHealth.Value * 2, 0, 1),
				0
			)
			tracker.Integrity = mainPanel.Health.Value/mainPanel.MaxHealth.Value * 100
			
			local dt = task.wait()
			mainPanel.Health.Value = math.min(mainPanel.Health.Value + (dt * 30), mainPanel.MaxHealth.Value)
		end
		mainPanel.Highlight.Enabled = false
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
		until game.Workspace:GetServerTimeNow() >= startTime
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
			-- From Intensity 1-17, start progressively activating hazards (linear)
			
			local progress = math.clamp((tracker.Intensity - 1)/16, 0, 1)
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
			retState.Integrity = tracker.IntensityInfo.Regen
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
			print("you're winner")
			task.wait(3)
			print("now shut this thing down")
			task.wait(2)
			if tracker.RushVariant == "PowerlessRush" then
				handler.Lights.LightsOff()
			else
				handler.Lights.LightsOn(Color3.new(0.25, 0.25, 0.25))
			end
			print("NOW")
			task.wait(2)
			tracker:Resume()
			-- it begins.
		elseif tracker.Section == 12 then
			if plr.Character then
				plr.Character:PivotTo(facility.SpawnLocation.CFrame * CFrame.new(0, 3.5, 0))
			end
			
			-- DEFEND THE SHUTDOWN PANEL
			handler.ObstacleManager.CancelChain(plr)
			handler.EnemyManager.Reset()
			terminate = true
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