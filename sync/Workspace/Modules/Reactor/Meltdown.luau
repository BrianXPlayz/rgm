--[[
     the epick meltdown system. -spakadan
--]]

-- ==========================================
-- SERVICES & CORE REFERENCES
-- ==========================================
local Controls = game.Workspace.ControlPanels.Reactor.StartupControlPanel
local ts = game:GetService("TweenService")
local Audio = game.Workspace.Audio
local sScriptService = game.ServerScriptService
local Server_Storage = game.ServerStorage
local Players = game:GetService("Players")
local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local cStats = sStorage:WaitForChild("CoreStats")
local dValues = rStorage.DisasterValues
local core = game.Workspace:WaitForChild("ReactorCore")
local CoreEvents = rStorage:WaitForChild("Events"):WaitForChild("CoreEvents")

-- ==========================================
-- MODULE IMPORTS
-- ==========================================
local alarms = require(script.Parent.Parent.Alarm)
local annunciators = script.Parent.Annunciators
local Announcements = require(script.Parent.Parent.Announcements)
local lights = require(script.Parent.Parent.Lights)
local panels = require(script.Parent.Parent.Panels)
local hazards = require(script.Parent.Parent.HazardManager)
local shake = require(rStorage.Modules.CamShake)
local regen = require(script.Parent.Regen)
local Music = require(script.Parent.Parent.Music)
local logs = require(script.Parent.Logs)
local shutdown = require(script.Parent.Shutdown)
local screens = require(script.Parent.Parent.StatusScreens)
local startstatus = game.Workspace.ReactorLogs.SurfaceGui.StartStatus
local dTracker = require(sScriptService.PerformanceTrackers.Scorer)
local chimelength = Audio.LoudspeakerRoot.AnnouncementChime.TimeLength

-- ==========================================
-- UTILITY FUNCTIONS
-- ==========================================

-- Converts raw milliseconds into a formatted seconds string (e.g., "05s")
function convertToS(MS)
	local Seconds = (MS - MS%10)/10
	MS = MS - Seconds*10
	local Minutes = (Seconds - Seconds%60)/60
	Seconds = Seconds - Minutes*60
	Seconds = tostring(Seconds)
	if #Seconds==1 then
		Seconds = "0"..Seconds
	end
	return Seconds.."s"
end

local player = nil

local Data = {
	-- Input any vars into here
}

local module = {}

local statusboard = game.Workspace.PrimaryInfoBoard
local panel1 = Controls.PanelStep1.SurfaceGui

-- ==========================================
-- MAIN DISASTER SEQUENCE
-- ==========================================
module.Meltdown = function(fast)
	-- Prechecks to ensure we don't start a disaster while one is already running
	if dValues.InEvent.Value == true then
		return nil
	end
	dValues.InEvent.Value = true

	-- Reset core systems for the meltdown sequence
	regen.ForceStartCore()
	logs.Reboot()

	-- Shut down primary power lasers (PL) and force on stabilization lasers (SL)
	local pls = game.Workspace.PowerLasers:GetChildren()
	for i = 1, 8 do
		sStorage.LaserStats["PL"..tostring(i)].Power.Value = 0
	end
	for i = 1, 2 do
		sStorage.LaserStats["SL"..tostring(i)].Power.Value = 200
	end
	cStats.RateChangers.Power.Value = 5

	-- Music synchronization constants
	local bpm = 180
	local beatlength = 60/bpm

	-- Fires a client-side flashbang effect based on distance to the core
	local function flashbang(endPos, duration)
		if type(endPos) ~= "number" then endPos = 1000 end
		if type(duration) ~= "number" then duration = beatlength * 4 end

		for i, act in ipairs(Players:GetChildren()) do
			if act.Character == nil then continue end
			if (act.Character:FindFirstChild("CharacterHandler") and act.Character.CharacterHandler:FindFirstChild("EffectsManager")) == nil then continue end

			-- Calculate intensity: 1 intensity level per 250 studs of proximity
			local pos = (act.Character.PrimaryPart.Position - core.PrimaryPart.Position).Magnitude
			if pos >= endPos then continue end

			act.Character.CharacterHandler.EffectsManager.Inflict:Fire("Flashbang", math.ceil(((endPos - pos)/(endPos/4))/2), duration)
		end
	end

	-- Generates a physical shockwave effect from the core and optionally damages lasers
	local function coreShockwave(size, laserDamaging)
		if typeof(size) ~= "number" then size = 40 end

		if laserDamaging == true then
			-- Pick a random Primary Laser and deal random damage to its integrity
			local index = math.random(1, 8)
			local selectedPL = sStorage.LaserStats:FindFirstChild("PL" .. index)
			if selectedPL then
				local damage = math.floor(math.random() * 1000) / 10
				selectedPL.Integrity.Value = selectedPL.Integrity.Value - damage
			end
		end

		-- Spawn the visual shockwave independently so it doesn't yield the script
		task.spawn(function()
			local sw = core.Shockwave:Clone()
			sw.Transparency = 0
			sw.Parent = game.Workspace

			local tween2 = ts:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(size, size, size), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
			tween2:Play()
			tween2.Completed:Wait()
			tween2:Destroy()
			sw:Destroy()
		end)
	end

	-- Variables to track exact music timestamps for choreography
	local eventActive = false
	local mTarget = 0
	local target = 0
	local targetSong = "Panel Rush v3"

	-- Yields the thread until the audio track hits the designated timestamp (specifically for shockwave routine)
	local function syncWaitShockwave(duration)
		mTarget += duration
		repeat
			task.wait()
		until (rStorage.ServerMusic.Music.TimePosition >= mTarget and rStorage.ServerMusic.Music.IsPlaying) and rStorage.ServerMusic.Music.SoundId == Audio.Music.Events:FindFirstChild(targetSong).SoundId
	end

	-- Yields the thread until the audio track hits the designated timestamp (for general effects routine)
	local function syncWait(duration)
		target += duration
		repeat
			task.wait()
		until (rStorage.ServerMusic.Music.TimePosition >= target and rStorage.ServerMusic.Music.IsPlaying) and rStorage.ServerMusic.Music.SoundId == Audio.Music.Events:FindFirstChild(targetSong).SoundId
	end

	-- Initialize global disaster values
	sScriptService.Timer.Enabled = false
	dValues.Timer.Value = 0
	dValues.ShutdownWindow.Value = 0
	dValues.LockdownWindow.Value = 0
	dValues.TotalTime.Value = 0
	dValues.TotalShutTime.Value = 0
	dValues.PhaseName.Value = "Pre-Meltdown"
	dValues.Subtitle.Value = "Prep all emergency systems"
	dValues.TempThreshold.Value = 6500

	sStorage.CoreStats.Status.Value = "Full Meltdown"
	annunciators.ToggleAnnunciator:Fire("ShieldFailed", true)
	annunciators.ToggleAnnunciator:Fire("Meltdown", true)

	-- Start music and fast-forward if requested via 'fast' argument
	Music.PlaySong(Audio.Music.Events["Panel Rush v3"].SoundId, 1.25)
	if fast == true then
		Music.ChangePosition(beatlength * 60, 0)
		target = beatlength * 60
	end

	-- Initial camera shake (hard jolt followed by mild rumble)
	local shakeController = shake.new()
	shakeController:SetValue(0, 3, 4, 0)
	shakeController:Start()
	shakeController:SetValue(0, 0.5, 1, beatlength * 16)

	-- Tween the core temperature rapidly to 3500 over the intro sequence
	local tempTween = nil
	local soundTween = nil
	tempTween = ts:Create(sStorage.CoreStats.Temp, TweenInfo.new(beatlength * 64, Enum.EasingStyle.Linear),
		{Value = 3500}
	)
	tempTween:Play()

	-- Speed up the core hum audio to sound critical
	core.Inner.CoreHum:Play()
	soundTween = ts:Create(core.Inner.CoreHum, TweenInfo.new(7), {PlaybackSpeed = 3.7})
	soundTween:Play()

	-- Fade in the visual core shield
	core.Shield.Transparency = 1
	local sTween = ts:Create(core.Shield, TweenInfo.new(beatlength * 64), {Transparency = 0.5})
	sTween:Play()

	-- Trigger pre-meltdown environment changes and log dialogues
	logs.MakeEntry("...", Color3.new(1, 0, 0))
	screens:ChangeMode("")
	lights.FlashLaserMode(Color3.new(1, 0, 0))
	if fast ~= true then
		flashbang(2000, beatlength * 16)
		core.Inner["Average Core Shockwave"]:Play()
		lights.KillLights()
		syncWait(beatlength * 16)
		logs.MakeEntry("that dont look too good mate", Color3.new(1, 1, 0))
		lights.RestoreLights(Color3.new(1, 1, 0))
		syncWait(beatlength * 16)
		logs.MakeEntry("wait while we get the epanels ready...", Color3.new(1, 1, 0))
		syncWait(beatlength * 28)
	else
		logs.MakeEntry("that dont look too good mate", Color3.new(1, 1, 0))
		logs.MakeEntry("wait while we get the epanels ready...", Color3.new(1, 1, 0))
	end
	logs.MakeEntry("READY", Color3.new(0, 1, 0), {TextBold = true})

	-- Client UI Countdown sequence ("3... 2... 1... START") synced to the beat
	lights.KillLights()
	rStorage.Events.GrayCount:FireAllClients(3, Color3.new(1, 1, 0), nil, 3, beatlength * 1, -1, beatlength - 0.2)
	syncWait(beatlength * 3.5)
	rStorage.Events.GrayCount:FireAllClients("START", Color3.new(0, 1, 0), "rbxassetid://92046468094080", 1, beatlength * 1, 0, beatlength * 0.5 - 0.2)
	syncWait(beatlength * 0.5)

	-- Initialize Phase 1 data tracking and timers
	dValues.FreeRewinds.Value = false
	dValues.PhaseName.Value = "Phase 1"
	dValues.Subtitle.Value = ""

	screens:ChangeMode("Emergency", "Phase1")
	dTracker:StartTracking("Meltdown")
	shutdown.StartTrackingCycle()
	panels:Activate()
	
	sScriptService.Timer.Enabled = true
	dValues.TotalTime.Value = 480 -- Total event limit (8:00.00)
	dValues.TotalShutTime.Value = 180 -- Standard shutdown window (3:00.00)
	dValues.Timer.Value = dValues.TotalTime.Value
	dValues.LockdownWindow.Value = dValues.TotalTime.Value - 10
	dValues.ShutdownWindow.Value = 180
	dValues.ShutdownPanels.Value = 4
	dValues.EscapePanels.Value = 6

	sStorage.CoreStats.StatusColor0.Value = Color3.new(1, 0, 0)
	sStorage.CoreStats.StatusColor1.Value = Color3.new(0.333333, 0, 0)
	
	eventActive = true

	-- Reset and activate physical panels in the map
	panels:Reset()
	panels:ToggleMarkers(true)

	-- ==========================================
	-- MAIN VISUAL & ENVIRONMENTAL ROUTINE
	-- ==========================================
	local effectsRoutine = task.spawn(function()
		-- Phase 1 initialization
		hazards:ToggleGroup("Window", true)
		hazards:ToggleGroup("CR", true)
		hazards:ToggleGroup("Server", true)
		hazards:ToggleGroup("CHallway3", true)
		annunciators.ToggleAnnunciator:Fire("ShieldFailed", false)
		logs.MakeEntry("GO!", Color3.new(0, 1, 1), {TextBold = true})

		sTween:Destroy()
		core.Shield.Transparency = 0.5

		for i = 1, 2 do
			sStorage.LaserStats["SL"..tostring(i)].Power.Value = 0
		end
		cStats.RateChangers.Power.Value = 0

		-- Halt the pre-meltdown temperature tween and snap to 3500
		tempTween:Pause()
		tempTween:Destroy()
		tempTween = nil
		cStats.Temp.Value = 3500

		-- Future implementation placeholder
		local saveSequence = task.spawn(function()
			-- WIP
		end)

		-- Phase 1 Choreography synced to Panel Rush v3
		local phase1 = task.spawn(function()
			-- 836 beats total in this phase
			lights.RestoreLights(Color3.new(1, 0.5, 0))
			alarms.AlarmStart(Color3.new(1, 0.5, 0), Audio.Alarms["alien iso alarm 1"].SoundId, 2.927 / (8/3))
			shakeController:SetValue(2, 2, 2, 0)
			shakeController:SetValue(0, 0.5, 1, 2)

			coreShockwave(40,true)

			core.CenterParticles.Warm.Enabled = true
			core.CenterParticles.Hot.Enabled = true
			core.Inner.Critical.Enabled = true
			syncWait(beatlength * 32)

			-- Introduce map hazards over time
			for i = 0, 6, 2 do
				hazards:ToggleHazard("BH[F-3]"..tostring(i), true)
			end
			hazards:ToggleGroup("CafeAnnex", true)
			hazards:ToggleGroup("SHallway", true)
			hazards:ToggleHazard("RSectorPipeWide", true)
			hazards:ToggleHazard("FuelLabsJumpSeal", true)
			hazards:ToggleHazard("LiquidTanksRightSeal2", true)

			syncWait(beatlength * 32)
			hazards:ToggleGroup("FuelLab", true)
			lights.FlashStop()
			lights.MainLaserMode(Color3.new(0, 1, 1))
			sStorage.LaserStats.SL1.Power.Value = 200
			sStorage.LaserStats.SL2.Power.Value = 200
			sStorage.CoreStats.RateChangers.Power.Value = 5
			core.Inner["Average Core Shockwave"]:Play()
			core.Shield.Transparency = 0
			flashbang(500, beatlength * 4)
			coreShockwave(100)
			shakeController:SetValue(0, 2, 1, 0)
			shakeController:SetValue(0, 0.5, 1, 2)

			syncWait(beatlength * 64)
			lights.KillLights()

			syncWait(beatlength * 64)
			-- Drop / Chorus 1
			hazards:ToggleGroup("MaintenanceExit2", true)
			lights.RestoreLights(Color3.new(1, 0.5, 0))
			sStorage.LaserStats.SL1.Power.Value = 100
			sStorage.LaserStats.SL2.Power.Value = 100
			sStorage.CoreStats.RateChangers.Power.Value = 3
			core.Inner.BlueParticles.Enabled = true

			syncWait(beatlength * 32)
			lights.KillLights()

			syncWait(beatlength * 32)
			-- Chorus 2
			core.Inner.BlueParticles.Enabled = false
			syncWait(beatlength * 8)
			lights.RestoreLights(Color3.new(0.5, 0.25, 0))
			-- Simulated power failure to stabilization lasers
			hazards:ToggleGroup("RSector", true)
			sStorage.LaserStats.SL1.Power.Value = 0
			sStorage.LaserStats.SL2.Power.Value = 0
			sStorage.LaserStats.SL1.Integrity.Value = 80
			sStorage.LaserStats.SL2.Integrity.Value = 80
			core.CenterParticles.Stars.Enabled = true
			syncWait(beatlength * 4)
			core.CenterParticles.Stars.Enabled = false

			syncWait(beatlength * 52)
			syncWait(beatlength * 64)

			-- Bridge / Melody Section
			flashbang(2000, beatlength * 8)
			coreShockwave(100,true)
			for i = 1, 5, 2 do
				hazards:ToggleHazard("BH[F-3]"..tostring(i), true)
			end
			shakeController:SetValue(0, 2, 1, 0)
			shakeController:SetValue(0, 0.5, 1, 2)
			local shieldTween = ts:Create(core.Shield, TweenInfo.new(beatlength * 8), {
				Transparency = 0.75
			})
			shieldTween:Play()
			syncWait(beatlength * 8)
			shieldTween:Destroy()
			syncWait(beatlength * 24)
			hazards:ToggleGroup("ERoute", true)
			syncWait(beatlength * 32)

			-- Chorus 3
			hazards:ToggleGroup("LiquidTanks", true)
			hazards:ToggleGroup("StorageB", true)
			hazards:ToggleGroup("Elevator3", true)
			sStorage.LaserStats.SL1.Power.Value = 100
			sStorage.LaserStats.SL2.Power.Value = 100
			sStorage.LaserStats.SL1.Integrity.Value = 40
			sStorage.LaserStats.SL2.Integrity.Value = 40
			sStorage.CoreStats.RateChangers.Power.Value = 0
			lights.KillLights()

			syncWait(beatlength * 64)
			syncWait(beatlength * 64)
			syncWait(beatlength * 4) -- sustain
			syncWait(beatlength * 64) -- Final buildup
			syncWait(beatlength * 128) -- Ending chorus
		end)

		-- Dynamically scale temperature based on the remaining shutdown window
		local last = os.clock()
		repeat
			-- Calculates exact increment needed to reach 6500 exactly when ShutdownWindow hits 0
			local diff = (6500 - cStats.Temp.Value) * ((os.clock() - last)/dValues.ShutdownWindow.Value)
			last = os.clock()
			cStats.Temp.Value += diff
			core.Inner.CoreHum.PlaybackSpeed = 1 + ((cStats.Temp.Value - 3500) / 1000)
			task.wait()
		until dValues.ShutdownWindow.Value <= 0 or dValues.Timer.Value <= 0

		-- Stop Phase 1 logic since time ran out
		task.cancel(phase1)
		task.cancel(saveSequence)

		-- ==========================================
		-- PHASE 2: EXPLOSIVE CONSEQUENCES
		-- ==========================================
		cStats.Temp.Value = 6500
		core.Inner.CoreHum.PlaybackSpeed = 4
		if tempTween then
			tempTween:Destroy()
			tempTween = nil
		end
		tempTween = ts:Create(
			cStats.Temp,
			TweenInfo.new(300, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{Value = 40000}
		)
		soundTween = ts:Create(
			core.Inner.CoreHum,
			TweenInfo.new(300, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{PlaybackSpeed = 50}
		)
		
		tempTween:Play()
		soundTween:Play()
		logs.MakeEntry("AAAAAAAAAAAAAAAAA", Color3.new(0.5, 0, 0), {TextBold = true})

		-- Reset song sync variables for Phase 2 track
		target = 0 
		bpm = 160
		beatlength = 60 / bpm
		targetSong = "Explosive Consequences"

		-- Activate severe hazards globally
		hazards:ToggleAllOfClass("BigHallway", true)
		hazards:ToggleAllOfClass("BrokenPipe", true)
		hazards:ToggleAllOfClass("FloorPipe", true)
		hazards:ToggleAllOfClass("Special", true)
		hazards:ToggleAllOfClass("Generic", true)

		screens:ChangeMode("Emergency", "Explosion")
		lights.KillLights()

		alarms.AlarmStart(Color3.new(1, 0, 0))
		dValues.PhaseName.Value = "Phase 2"
		sStorage.CoreStats.StatusColor0.Value = Color3.new(0.5, 0, 0)
		sStorage.CoreStats.StatusColor1.Value = Color3.new(0.8, 0, 0.8)

		dValues.Timer.Value = 300
		dValues.LockdownWindow.Value = 290

		-- Break core shield entirely
		local coreshieldbyebye = ts:Create(core.Shield, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Transparency = 1})
		coreshieldbyebye:Play()
		core.Inner["Average Core Shockwave"]:Play()
		flashbang(2000, beatlength * 16)
		core.Inner.MainIgnition.Enabled = true
		core.CenterParticles.Stars.Enabled = false
		core.Inner.BlueParticles.Enabled = false
		logs.MakeEntry("COOLANT PIPE HAS SHATTERED! SHUTDOWN IS NO LONGER AVAILABLE!", Color3.new(1, 0.329412, 0.329412))

		Music.PlaySong(Audio.Music.Events["Explosive Consequences"].SoundId, 1)

		-- Phase 2 Choreography (424 beats)
		syncWait(beatlength * 4)
		logs.MakeEntry("WHAT HAVE YOU DONE???", Color3.new(1, 0, 0), {TextBold = true})
		syncWait(beatlength * 4)
		logs.MakeEntry("This...", Color3.new(1, 1, 0))
		syncWait(beatlength * 2)
		logs.MakeEntry("It's all because of you, <b>[event triggerer]!!!</b>", Color3.new(1, 0, 1))
		logs.MakeEntry("[Phase 2 shutdown will be implemented later.]", Color3.new(0.5, 0.5, 0.5))
		syncWait(beatlength * 6)
		logs.MakeEntry("THE FAULT LIES WITH YOU!!!", Color3.new(1, 0, 0), {TextBoth = true})
		syncWait(beatlength * 112)
		lights.RestoreLights(Color3.new(0.5, 0, 0.3))

		flashbang(500, beatlength * 4)
		coreShockwave(100,true)
		shakeController:SetValue(0, 4, 1, 0)
		shakeController:SetValue(0, 0.5, 2, beatlength * 8)

		-- Destabilize lasers, catch on fire
		sStorage.LaserStats.SL1.Integrity.Value = 0
		sStorage.LaserStats.SL2.Integrity.Value = 0
		logs.MakeEntry("STABILIZATION LASERS EXPLODED! Well, this is diabolical.", Color3.new(1, 0.329412, 0.329412), {TextBold = true})
		game.Workspace.StabilizationLasers.SL1.FirePart.ParticleEmitter.Enabled = true
		game.Workspace.StabilizationLasers.SL2.FirePart.ParticleEmitter.Enabled = true
		sStorage.CoreStats.RateChangers.Power.Value = 5
		alarms.AlarmStart(Color3.new(1, 0, 0.5), Audio.Alarms["Fire Alarm"])

		logs.MakeEntry("Emergency power active. Good luck lol", Color3.new(1, 1, 0))

		-- Blow up all installed fuel cells
		for num = 1, 4 do 
			local slot = game.Workspace.FuelCellSlots["Slot"..num]
			local phy_cell = slot:FindFirstChild("FuelCell")
			if phy_cell then
				phy_cell.Explosive.Value = true
				phy_cell.Fuel.Value = 0
			end
			Server_Storage.FuelCells["Cell"..num].Active.Value = false
			logs.MakeEntry("FUEL CELL "..num.." EXPLODED!", Color3.new(1, 0.329412, 0.329412))
		end

		syncWait(beatlength * 64)
		lights.KillLights()
		-- Calmer break...
		syncWait(beatlength * 32)
		core.Inner.Critical.Enabled = false
		core.Inner.MainIgnition.Enabled = false
		-- Drop section
		sStorage.CoreStats.RateChangers.Power.Value = 0
		lights.RestoreLights(Color3.new(0.5, 0, 0.3))
		core.Inner.Critical.Enabled = true
		core.Inner.MainIgnition.Enabled = true
		core.CenterParticles.Secondary.Enabled = true
		core.CenterParticles.Secondary.Enabled = true
		core.CenterParticles.Center.ChargeInner.Enabled = true

		syncWait(beatlength * 32)
		-- crash cymbal
		sStorage.CoreStats.RateChangers.Power.Value = 5
		syncWait(beatlength * 64)

		-- Phase 2 Finale
		flashbang(3000, beatlength * 16)
		lights.KillLights()
		logs.MakeEntry("CONVERTER FAILURE DETECTED!", Color3.new(1, 0, 0), {TextBoth = true, TimeBoth = true})
		syncWait(beatlength * 32)
		-- Music back again
		lights.RestoreLights(Color3.new(0.5, 0, 0.5))
		syncWait(beatlength * 32)
		sStorage.CoreStats.RateChangers.Power.Value = 0
		logs.MakeEntry("MAIN LASERS FAILURE! NO POWER SIPHONING ACTIVE!", Color3.new(1, 0, 1), {TextBoth = true, TimeBoth = true})
		coreShockwave(400, true)
		flashbang(200, beatlength * 4)
		lights.FlashStop()
		syncWait(beatlength * 16)
		alarms.StopAlarms()
		syncWait(beatlength * 16)
		syncWait(beatlength * 8)

		-- ==========================================
		-- PHASE 3: TICKING PIPEBOMB / ENDGAME
		-- ==========================================
		task.spawn(function()
			-- Trigger specific UI events in the final 20 seconds
			repeat task.wait() until dValues.Timer.Value <= 20.2
			rStorage.Events.GrayCount:FireAllClients(20, Color3.new(1, 1, 0), nil, 10, 1, -1, 0)
			task.wait(0.2)
			shakeController:SetValue(0, 1, 5, 20)

			-- Final 10 seconds, lock out all saving mechanics
			repeat task.wait() until dValues.Timer.Value <= 10.2
			rStorage.Events.GrayCount:FireAllClients(10, Color3.new(1, 0, 0), nil, 11, 1, -1, 0)
			task.wait(0.2)
			panels:Deactivate(true)
			logs.MakeEntry("Detonation imminent. Backup safe & facility rewind OK.", Color3.new(0.5, 0, 1), {TextBoth = true, TimeBoth = true})
			annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", false)
			annunciators.ToggleAnnunciator:Fire("ItsJoever", true)
			annunciators.ToggleAnnunciator:Fire("HyperloopsDeparting", true)
			annunciators.ToggleAnnunciator:Fire("EscapesImpossible", true)
			screens:ChangeMode("Final")
			task.wait(1)
			local count = 0
			for i, v in ipairs(Players:GetPlayers()) do
				if not v:FindFirstChild("Survived") then
					count += 1
				end
			end
			logs.MakeEntry(string.format("Est. rewind cost: <b>$35,000</b> for facility + <b>$%i</b> for %i long-range rewinds = %i", count * 5000, count, 35000 + count * 5000),
				Color3.new(0.5, 0, 1), {TimeBoth = true})
			task.wait(3)
			logs.MakeEntry("Bunker SSS systems active! Hyperloops set to clear shortened blast radius!",
				Color3.new(0, 1, 0), {TimeBoth = true, TextBoth = true})
			task.wait(0.5)
			logs.MakeEntry("Long-range rewinds activating soon...",
				Color3.new(1, 0, 0), {TimeBoth = true, TextBoth = true})
		end)

		bpm = 150
		beatlength = 60/bpm
		hazards:ToggleGroup("", true)
		dValues.PhaseName.Value = "Phase 3"
		sStorage.CoreStats.StatusColor0.Value = Color3.new(0.5, 0, 0.5)
		sStorage.CoreStats.StatusColor1.Value = Color3.new(0.5, 0, 0.8)
		targetSong = "Ticking Pipebomb"
		Music.PlaySong(Audio.Music.Events["Ticking Pipebomb"].SoundId, 1)
		alarms.AlarmStart(Color3.new(1, 1, 1), Audio.Alarms["Nuclear"].SoundId, 0.75, 1.5)
		annunciators.ToggleAnnunciator:Fire("ReactorCritical", true)
		logs.MakeEntry("Reactor is fusing higher elements! <b>Nova incoming!</b>", Color3.new(1, 0.329412, 0.329412))

		target = 0
		lights.RestoreLights(Color3.new(1, 0, 1))
		shakeController:SetValue(0, 0.8, 2, 2)
		
		core.CenterParticles.SunThing.Enabled = true
		core.CenterParticles.Stars.Enabled = true
		core.CenterParticles.Center.Charge.Enabled = true

		syncWait(beatlength * 72)
		-- last chance!
		logs.MakeEntry("THIS IS YOUR LAST CHANCE TO EVACUATE!", Color3.new(1, 0.329412, 0.329412), {TextBoth = true, TimeBoth = true})
		logs.MakeEntry("By now you should be on a Hyperloop, in a bunker, or inside an E-route!", Color3.new(1, 0.329412, 0.329412))
		syncWait(beatlength * 32)
		logs.MakeEntry("Abnormal shockwave pattern incoming. <b>Better get in the <u>groove</u> of things!</b>", Color3.new(1, 0, 0))
		for i = 1, 6 do
			-- Call and response
			lights.RestoreLights(Color3.new(0.3, 0, 1), true)
			syncWait(beatlength * 4)
			lights.KillLights(true)
			syncWait(beatlength * 4)
		end
		logs.MakeEntry("Reactor is producing <b>CARBON.</b> No further shockwaves predicted.", Color3.new(1, 1, 0))
		lights.RestoreLights(Color3.new(0.3, 0, 1))
		syncWait(beatlength * 64)
		shakeController:SetValue(0, 0, 0, beatlength * 16)
		lights.KillLights()
		syncWait(beatlength * 16)
		shakeController:SetValue(0, 1, 2, 0.3)
		logs.MakeEntry("Reactor is producing <b>IRON</b> despite no capability of doing so! <b>BRACE!</b>", Color3.new(1, 0, 1), {TextBoth = true, TimeBoth = true})
		lights.RestoreLights(Color3.new(0.3, 0, 1))
		syncWait(beatlength * 64)
		logs.MakeEntry("Violations of physics logged & stored in databases for next facility regen.", Color3.new(0.5, 0, 1), {TextBoth = true, TimeBoth = true})
		lights.KillLights()
	end)

	-- ==========================================
	-- DAMAGE SHOCKWAVE ROUTINE
	-- ==========================================
	local shockwaveRoutine = task.spawn(function()
		-- Wait until Phase 2 starts to deal physical shockwaves
		repeat
			task.wait()
		until targetSong == "Explosive Consequences" and beatlength == 60/160

		mTarget = 0
		syncWaitShockwave(beatlength * 48)

		-- Fire physical client shockwaves synced to beats
		for i = 1, 2 do
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 4)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 2, mTarget)
			syncWaitShockwave(beatlength * 12)
		end

		for i = 1, 3 do
			CoreEvents.Shockwave:Fire(beatlength * 6, 6, 1, mTarget)
			syncWaitShockwave(beatlength * 16)
		end
		for i = 1, 4 do
			syncWaitShockwave(beatlength * 1)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 15)
		end
		syncWaitShockwave(beatlength * 32)
		for i = 1, 4 do
			syncWaitShockwave(beatlength * 1)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 3)
			CoreEvents.Shockwave:Fire(beatlength * 3, 6, 1, mTarget)
			syncWaitShockwave(beatlength * 12)
		end
		for i = 1, 4 do
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 4)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 2, mTarget)
			syncWaitShockwave(beatlength * 4)
		end
		CoreEvents.Shockwave:Fire(beatlength * 12, 6, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		for i = 1, 2 do
			CoreEvents.Shockwave:Fire(beatlength * 6, 6, 1, mTarget)
			syncWaitShockwave(beatlength * 8)
		end
		for i = 1, 3 do
			syncWaitShockwave(beatlength * 1)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 3)
			CoreEvents.Shockwave:Fire(beatlength * 3, 6, 1, mTarget)
			syncWaitShockwave(beatlength * 12)
		end
		for i = 1, 2 do
			CoreEvents.Shockwave:Fire(beatlength * 6, 6, 1, mTarget)
			syncWaitShockwave(beatlength * 8)
		end
		
		-- Phase 3
		repeat
			task.wait()
		until targetSong == "Ticking Pipebomb" and beatlength == 60/150
		
		mTarget = 0
		syncWaitShockwave(beatlength * 40)
		for i = 1, 4 do
			CoreEvents.Shockwave:Fire(beatlength * 3, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 8)
		end
		syncWaitShockwave(beatlength * 32)
		for i = 1, 6 do -- call and response
			syncWaitShockwave(beatlength * 4)
			--[[
			for k = 1, 6 do
				CoreEvents.Shockwave:Fire(0, 0, 1, mTarget)
				if k == 4 or k == 6 then
					syncWaitShockwave(beatlength)
				else
					syncWaitShockwave(beatlength * 0.5)
				end
			end
			]]
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 2, mTarget)
			syncWaitShockwave(beatlength * 4)
		end
	end)
	
	local explosionRoutine = task.spawn(function()
		tempTween:Destroy()
		tempTween = nil
		sStorage.CoreStats.Temp.Value = 40000

		-- Rocket temperature infinitely high to signal destruction
		tempTween = ts:Create(sStorage.CoreStats.Temp, 
			TweenInfo.new(10, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
			{Value = 214167}
		)
		tempTween:Play()

		-- Finalize scores
		logs.MakeEntry("BOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOM", Color3.new(1, 1, 1), {TextBoth = true, TimeBoth = true})
		annunciators.ToggleAnnunciator:Fire("boom", true)
		dTracker:End(nil, {
			Failed = true
		})

		-- wha happened
		task.wait(8)
		-- lemme look in the core ch-
		task.wait(2)

		-- Final Detonation
		rStorage.CutsceneManagement.StartCutscene:FireAllClients("Explosion")
		core.Inner.CoreHum:Stop()
		core.Inner.FinalExplosion:Play()
		core.Inner.Scream:Play()
		core.Inner.Explosion:Play()
		tempTween:Destroy()
		soundTween:Destroy()
		alarms.StopAlarms()

		-- Disable core visual fx post-detonation
		for i, particle in ipairs(core:GetDescendants()) do
			if particle:IsA("ParticleEmitter") then
				particle.Enabled = false
			end
		end

		-- Massive final screen shake
		shakeController:SetValue(10, 100, 100, 0.5)
		task.wait(3)
		shakeController:SetValue(0, 0, 0, 3)
		task.wait(3)
		shakeController:Stop()

		-- Release the event lock
		dValues.InEvent.Value = false
	end)

	-- ==========================================
	-- GLOBAL STATE MONITOR (PAUSE/RESUME LOGIC)
	-- ==========================================
	repeat
		-- Pauses logic if the server timer halts (e.g. admin commands/lag)
		if sScriptService.Timer.Enabled == false and tempTween and tempTween.PlaybackState == Enum.PlaybackState.Playing then
			print("Temp tween paused")
			tempTween:Pause()
			if soundTween then
				soundTween:Pause()
			end
		elseif sScriptService.Timer.Enabled == true and tempTween and tempTween.PlaybackState ~= Enum.PlaybackState.Playing then
			print("Temp tween resumed")
			tempTween:Play()
			if soundTween then
				soundTween:Play()
			end
		end
		
		if eventActive and dValues.Timer.Value <= 0 then
			-- BOOOOOOM
			eventActive = false
			task.cancel(shockwaveRoutine)
			task.cancel(effectsRoutine)
			task.spawn(explosionRoutine)
		end
		task.wait()
	until dValues.InEvent.Value == false

	-- Cleanup memory
	task.cancel(shockwaveRoutine)
	task.cancel(effectsRoutine)

	if tempTween then
		tempTween:Pause()
		tempTween:Destroy()
	end
	if soundTween then
		soundTween:Pause()
		soundTween:Destroy()
	end

	-- ==========================================
	-- END OF EVENT RESULTS
	-- ==========================================
	regen.Regenerate()
	shakeController:Stop()
	local act = game:GetService("Players"):GetChildren()
	for i = 1, #act do
		local result = dTracker:FetchResult(act[i])
		if result then
			rStorage.Events.Disasters.ShowEnding:FireClient(act[i], "Meltdown")
			rStorage.Events.Disasters.ShowResults:FireClient(act[i], result)
		else
			print("No result for "..tostring(act[i]))
		end
	end
end

-- Server listener for forcing the event via admin/developer tools
function onEvent(name, fast)
	if name == "Meltdown" then
		module.Meltdown(fast)
	end
end
CoreEvents.ForceDisaster.Event:Connect(onEvent)

return module