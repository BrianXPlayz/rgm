local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local events = rStorage:WaitForChild("Events")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = copy

const baseValues = {
	PipeLeak = {
		Power = 0.025,
		RP = 0.025,
		Heal = 0.01,
	},
}
const enemyValues = {
	Generic = {
		Power = 0.015,
		RP = 0.025,
		Heal = 0.01
	}
}

function module.Initiate(tracker)
	local plr = tracker.Player
	if sequences[plr] then
		return
	end
	
	local facility = game.Workspace.Facilities:FindFirstChild(plr.Name)
	if not facility then
		return
	end
	local handler = facilityPack.Initiate(facility)
	
	local connections = {}
	
	-- Generate everything that the scorer needs to see.
	local mainThread = nil
	local subThreads = {}
	local terminate = false
	local mainSequence = function()	
		-- Main sequence
		task.spawn(function()
			-- Obstacle chaining
			while not terminate do
				local res = handler.ObstacleManager.Chain(plr, 1, tracker.IntensityInfo.GroupPercent or 1)
				while tracker.Running == false do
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
		until game.Workspace:GetServerTimeNow() >= startTime
		tracker:Resume(startTime)
		
		-- IGNITE REACTOR
		facility.ReactorCore.Inner.Transparency = 0
		facility.ReactorCore.Shield.Transparency = 0
		facility.ReactorCore.Inner.CoreHum:Play()
		facility.ReactorCore.Inner.Ignition:Play()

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
		-- receives the NEW section
		if tracker.Section == 11 then
			tracker.RushVariant = (tracker.RankPoints >= 26 and "PowerlessRush") or "LimitedRush"
			tracker:Pause()
			print("you're winner")
			task.wait(3)
			print("now shut this thing down")
			task.wait(2)
			print("NOW")
			task.wait(2)
			tracker:Resume()
			-- it begins.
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
		facility.ReactorCore.Inner.CoreHum:Stop()
		if tracker.Integrity <= 0 then
			facility.ReactorCore.Inner.Explosion:Play()
			facility.ReactorCore.Inner.FinalExplosion:Play()
			facility.ReactorCore.Inner.Scream:Play()
		end
		
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Success.Visible = (tracker.Alive)
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Fail.Visible = (not tracker.Alive)
		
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