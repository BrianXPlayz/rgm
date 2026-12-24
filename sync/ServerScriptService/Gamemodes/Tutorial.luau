local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local events = rStorage:WaitForChild("Events")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))
const util = require(rStorage.Modules.Utility)
local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))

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
	
	local connections = {}
	
	-- Generate everything that the scorer needs to see.
	local mainThread = nil
	local subThreads = {}
	
	local function toggleWall(wall, state)
		wall.CanCollide = state
		wall.CanTouch = state
		wall.CanQuery = state
		wall.Transparency = state and 0.5 or 1
	end
	
	local mainSequence = function()	
		local currentDialogue -- A thread every time you start new idalogue
		
		local function enforceOrder(event, list, step, substep, failCase)
			local index = 1
			local conn = event.Event:Connect(function(prop)
				if prop == list[index] then
					index += 1
				elseif failCase == nil or prop == failCase then
					index = 1
				end
				events.Gamemodes.Scene:FireClient(plr, "Tutorial", step, substep, index - 1)
			end)
			repeat
				task.wait()
			until index > #list
			conn:Disconnect()
			return true
		end
		local function waitUntilPoint(point, rad)
			repeat
				task.wait()
			until (plr.Character.PrimaryPart.Position - point).Magnitude <= rad
		end
		
		-- Tutorial for dashing, fast falling, flow
		currentDialogue = task.spawn(function()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Sorry to call you in at a time like this.",
				2.5
			)
			task.wait(3)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Our entire team mysteriously went missing, so...",
				2.5
			)
			task.wait(2.5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"you'll be manning this wreck of a place on your own.",
				3.5
			)
			task.wait(3.5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"While I set up auto controls, take some time to get your bearings.",
				5,
				{Alert = true}
			)
		end)
		table.insert(subThreads, currentDialogue)
		for i = 5, 1, -1 do -- Dash tutorial
			events.Gamemodes.Scene:FireClient(plr, "Tutorial", 1, i)
			repeat
				task.wait()
			until plr.Character.CharacterState.Value == "Dash"
			repeat
				task.wait()
			until plr.Character.CharacterState.Value ~= "Dash"
		end
		
		local count = 3
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 2, count)
		local tempListener = plr.Character.CharacterHandler.FastFall.Trigger.OnServerEvent:Connect(function(_, _, _, _, redash)
			if redash then
				count -= 1
				events.Gamemodes.Scene:FireClient(plr, "Tutorial", 2, count)
			end
		end)
		repeat
			task.wait()
		until count <= 0
		tempListener:Disconnect()
		
		for i = 5, 1, -1 do -- Fast fall tutorial
			events.Gamemodes.Scene:FireClient(plr, "Tutorial", 3, i)
			repeat
				task.wait()
			until plr.Character.CharacterState.Value == "Fall"
			repeat
				task.wait()
			until plr.Character.CharacterState.Value ~= "Fall"
		end
		
		-- Stride tutorial
		for i = 5, 1, -1 do -- Stride tutorial
			events.Gamemodes.Scene:FireClient(plr, "Tutorial", 4, i)
			enforceOrder(plr.Character.Stride.KicksEvent, {
				"Activated", "Charging", "Ready", "Stride"
			}, 4, i, "Release")
		end
		for i = 3, 1, -1 do -- Full Stride tutorial
			events.Gamemodes.Scene:FireClient(plr, "Tutorial", 5, i)
			enforceOrder(plr.Character.Stride.KicksEvent, {
				"Activated", "Boosting", "SuperReady", "FullStride"
			}, 5, i, "Release")
		end
		
		-- First hazards appears
		if currentDialogue then
			task.cancel(currentDialogue)
		end
		currentDialogue = task.spawn(function()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Alright, we're ready!",
				1.25
			)
			task.wait(1.5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"The reactor's running itself now, so head on over!",
				3
			)
		end)
		table.insert(subThreads, currentDialogue)
		
		toggleWall(facility.InvisWalls.Tutorial.Step1, false)
		
		handler.HazardManager.ToggleGroup("", true)
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 6)
		plr.ChainTo.Value = "MiningOps"
		waitUntilPoint(facility.Nodes.Container.MiningOps.Position, 200)
		
		if currentDialogue then
			task.cancel(currentDialogue)
		end
		currentDialogue = task.spawn(function()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"...on second thought, take care of <b>that</b> first.",
				5,
				{Alert = true}
			)
			task.wait(3)
		end)
		table.insert(subThreads, currentDialogue)
		
		handler.ObstacleManager.ToggleObstacle(facility.Obstacles.MiningOps.MiningOps, true, plr)
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 7)
		task.wait()
		repeat
			task.wait()
		until facility.Obstacles.MiningOps.MiningOps.PrimaryPart:GetAttribute("State") == "Idle"
		
		toggleWall(facility.InvisWalls.Tutorial.Step2, false)
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 8)
		handler.ObstacleManager.UpdateOrigin(plr, "MiningOps")
		
		-- actual hazards
		if currentDialogue then
			task.cancel(currentDialogue)
		end
		currentDialogue = task.spawn(function()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"You'll be doing a lot of that on your shift.",
				3
			)
			task.wait(3.25)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"If you see any more hazards, clear 'em out.",
				3,
				{Alert = true}
			)
			task.wait(3.25)
		end)
		table.insert(subThreads, currentDialogue)
		
		local chainComplete = false
		task.spawn(function()
			handler.ObstacleManager.Chain(plr, 1, 0.5, "StorageA", true)
			chainComplete = true
		end)
		repeat
			task.wait()
		until chainComplete == true
		chainComplete = false
		
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 10)
		chainComplete = false
		task.spawn(function()
			handler.ObstacleManager.Chain(plr, 1, 0.5, "ReacOpsHQ", true)
			events.Gamemodes.Scene:FireClient(plr, "Tutorial", 11)
			handler.ObstacleManager.Chain(plr, 1, 0.5, "MaintenanceJunction", true)
			chainComplete = true
		end)
		repeat
			task.wait()
		until chainComplete == true
		chainComplete = false
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 13)
		
		-- YOU!? AN ENEMY???
		plr.ChainTo.Value = "MainLobby"
		currentDialogue = task.spawn(function()
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Right! And if you see anyone here that's not supposed to be here...",
				5
			)
			task.wait(5)
			rStorage.Events.Caption:FireClient(plr,
				"Shift Supervisor",
				"Defend yourself by all means necessary!",
				3,
				{Alert = true}
			)
		end)
		table.insert(subThreads, currentDialogue)
		
		local enemy = handler.EnemyManager.Spawn(facility.Obstacles.MainToMaint.Spawn1, plr)
		enemy.CharacterHandler.DeathManager.Died.Event:Wait()
		
		-- Parry tutorial
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 14, 3)
		local enemy = handler.EnemyManager.Spawn(facility.Obstacles.MainToMaint.Spawn1, plr, "Rusher")
		enemy.Health.Value = math.huge
		enemy.MaxHealth.Value = math.huge
		
		local parriesLeft = 3
		local tempConnect = plr.Character.ChildAdded:Connect(function(child)
			task.wait()
			if child.Name ~= "Parry" then
				return
			end
			
			local lastState = false
			local function onParry()
				if lastState == false and child.Success.Value == true then
					parriesLeft -= 1
					events.Gamemodes.Scene:FireClient(plr, "Tutorial", 14, parriesLeft)
				end
				lastState = child.Success.Value
			end
			child:WaitForChild("Success").Changed:Connect(onParry)
			onParry()
		end)
		repeat
			task.wait()
		until parriesLeft == 0
		tempConnect:Disconnect()
		enemy.CharacterHandler.DeathManager.Died:Fire()
		
		-- Final chain!
		events.Gamemodes.Scene:FireClient(plr, "Tutorial", 15)
		handler.ObstacleManager.UpdateOrigin(plr, "MainLobby")
		chainComplete = false
		task.spawn(function()
			handler.ObstacleManager.Chain(plr, 1, 1, "ReactorControl")
			chainComplete = true
		end)
		
		repeat
			task.wait()
		until chainComplete
		handler.ObstacleManager.Reset(plr)
		handler.EnemyManager.Reset(plr)
		
		-- Ending cutscene
		local flag = tracker.RustyPlayer
		
		local char = plr.Character
		rStorage.CutsceneManagement.StartCutscene:FireClient(plr, "TutorialEnd", flag)
		task.wait(0.5)
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Helpless")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Helpless")
			task.wait()
		until char.CharacterState.Value == "Helpless"
		util.MovementMode(plr, false)
		char:PivotTo(facility.Nodes.Container.ReactorControl.CFrame * CFrame.new(0, 0, 50))
		char:MoveTo(facility.Nodes.Container.ReactorControl.CFrame * Vector3.new(0, 0, -15))
		task.wait(1.5)
		rStorage.Events.Caption:FireClient(plr,
			"Shift Supervisor",
			"You <b>ready</b> for your first day on the job?",
			3
		)
		task.wait(5)
		rStorage.Events.Caption:FireClient(plr,
			"Shift Supervisor",
			"Alright. Let's <b>go!</b>",
			3,
			{Alert = true}
		)
		task.wait(3)
		util.MovementMode(plr, true)
		task.defer(function()
			tracker:Finalize({
				Instant = true,
				Discard = true
			})
			if flag then
				Scorer.StartRun(plr, "Initiation")
			end
		end)
	end
	local start = function()
		-- Starting sequence
		local char = plr.Character or plr.CharacterAdded:Wait()
		util.MovementMode(plr, false)
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Helpless")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Helpless")
			task.wait()
		until char.CharacterState.Value == "Helpless"
		
		char:PivotTo(facility.Nodes.Container.Entrance.CFrame)
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Success.Visible = false
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Fail.Visible = false
		facility.StatusScreens.MainScreen.SurfaceGui.Popups.Idle.Visible = true
		for _, wall in ipairs(facility.InvisWalls.Tutorial:GetChildren()) do
			toggleWall(wall, true)
		end
		rStorage.CutsceneManagement.StartCutscene:FireClient(plr, "TutorialStart")

		-- Wait for cutscene
		task.wait(4)
		local startTime = game.Workspace:GetServerTimeNow() + 1
		events.Gamemodes.Scene:FireClient(plr, "ReadyGo", startTime)
		repeat
			task.wait()
		until game.Workspace:GetServerTimeNow() >= startTime or not tracker.Active
		util.MovementMode(plr, true)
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
		
		plr.Character.Humanoid.Health = 100
		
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
		
		handler.ReactorManager.ToggleCore(false)
		
		facilityPack.Reset(facility, plr)
		if tracker.Alive == false then
			task.defer(function()
				-- Instant restart
				Scorer.Restart(plr)
			end)
		end
		
		for _, wall in ipairs(facility.InvisWalls.Tutorial:GetChildren()) do
			toggleWall(wall, false)
		end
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