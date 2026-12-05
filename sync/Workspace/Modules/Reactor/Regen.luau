--[[

	regen everything lol
	
--]]

--- shockwave in reactor core tween size to 30,30,30 with shockwave sound

-- Change these locals to the correct locations

local Audio = workspace.Audio
local sScriptService = game:GetService("ServerScriptService")
local modules = sScriptService:WaitForChild("Modules")
local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local taskProgress = rStorage.TaskProgresses.Startup
local dValues = rStorage:FindFirstChild("DisasterValues")

local alarms = require(modules.Alarm)
local Announcements = require(modules.Announcements)
local lights = require(modules.Lights)
local annunciators = script.Parent.Annunciators
local panels = require(modules.Panels)
local hazards = require(modules.HazardManager)
local shake = require(rStorage.Modules.CamShake)
local Music = require(modules.Music)
local screens = require(modules.StatusScreens)
local logs = require(modules.Reactor.Logs)
local dTracker = require(sScriptService.PerformanceTrackers.Scorer)
local db = false
local chimelength = Audio.LoudspeakerRoot.AnnouncementChime.TimeLength

--Returns time in Seconds.

local oConnect = nil

local module = {}
local fuelCellInfo = {}

local core = game.Workspace:WaitForChild("ReactorCore")
local startstatus = game.Workspace:WaitForChild("ReactorLogs"):WaitForChild("SurfaceGui"):WaitForChild("StartStatus")
local Controls = game.Workspace:WaitForChild("ControlPanels"):WaitForChild("Reactor"):WaitForChild("StartupControlPanel")
local statusboard = game.Workspace:WaitForChild("PrimaryInfoBoard")
local bigOne = game.Workspace:WaitForChild("ShutdownHolder")
local panel1 = Controls.PanelStep1.SurfaceGui

function module.ForceStartCore(alsoOnline)
	local c = statusboard:GetChildren()
	for i = 1, #c do
		if string.find(c[i].Name, "Screen") ~= nil then
			if c[i].Display.Offline.Visible == true then
				c[i].Display.Offline.Visible = false
				c[i].Display.Normal.Visible = true
			end
		end
	end
	
	game.Workspace.SL1Holder.SL1Extension.Enabled = true
	game.Workspace.SL2Holder.SL2Extension.Enabled = true
	script.Parent.ChamberLightsManager.Enabled = true
	local pls = game.Workspace.PowerLasers:GetChildren()
	for i = 1, 8 do
		if sStorage.LaserStats:FindFirstChild("PL"..tostring(i)).Power.Value == 0 then
			sStorage.LaserStats["PL"..tostring(i)].Power.Value = 100
		end
	end
	
	core.Inner.Transparency = 0
	if core.Shield.Transparency < 0.5 then
		core.Shield.Transparency = 0.5
	end
	if core.Inner.CoreHum.Playing == false then
		core.Inner.CoreHum:Play()
	end
	if alsoOnline then
		logs.Reboot()
		sStorage.CoreStats.CoreOnline.Value = true
		-- Auto insert fuel cells
		local fc = game.Workspace.FuelCellSlots
		for i = 1, 4 do
			local cellfolder = sStorage.FuelCells:FindFirstChild("Cell"..tostring(i))
			if cellfolder.Fuel.Value <= 0 then
				local clone = sStorage.GameItems.FuelCell:Clone()
				clone.Fuel.Value = 100
				clone.MaxFuel.Value = 100
				clone.TempChange.Value = 1
				clone.Parent = game.Workspace.FuelCellSlots:FindFirstChild("Slot"..tostring(i))
				clone.PrimaryPart.Anchored = true
				clone:PivotTo(fc["Slot"..tostring(i)].CellHitbox.CFrame)
				cellfolder.Fuel.Value = 100
				cellfolder.MaxFuel.Value = 100
				cellfolder.TempChange.Value = 1
			end
		end
	end
end

function module.Regenerate(interrupt)
	task.spawn(function()
		-- TEMPORARY RESET
		if oConnect then
			oConnect:Disconnect()
			oConnect = nil
		end
		task.wait()
		
		dValues.InEvent.Value = false
		dValues.FreeRewinds.Value = true
		dValues.ShutdownWindow.Value = 0
		dValues.TotalShutTime.Value = 0
		dValues.Timer.Value = 0
		dValues.TotalTime.Value = 0
		dValues.LockdownWindow.Value = 0
		dValues.EventName.Value = ""
		dValues.ShutdownLiquid.Value = "Coolant"
		dTracker:End(nil, {Advance = true, Discard = interrupt})

		Music.StopSong()
		rStorage.ServerMusic.Music.TimePosition = 0
		rStorage.ServerMusic.Music:Stop()
		rStorage.ServerMusic.Music.SoundId = ""

		task.wait(0.3)

		-- Disable all particles
		local parts = core:GetDescendants()
		local trwens = {}
		for i = 1, #parts do
			if parts[i].ClassName == "ParticleEmitter" then
				parts[i].Enabled = false
			elseif parts[i].ClassName == "MeshPart" then
				parts[i].Transparency = 1
			end
		end

		panels:ToggleMarkers(false)
		panels:Deactivate(false)
		panels:Reset()
		annunciators.ToggleAll:Fire(false)
		screens:ChangeMode("Normal")
		screens.ToggleOverlay("Saved", false)
		screens.ToggleOverlay("ShutdownPrep", false)
		
		task.wait()
		hazards:ToggleGroup("", false)

		lights.RestoreLights(Color3.new(1, 1, 1))
		lights.FlashStop()
		lights.MainLaserMode(Color3.new())
		alarms.StopAlarms()

		Controls.StartupInitiation.Enabled.Value = true
		local frames = panel1:GetChildren()
		for i = 1, #frames do
			if frames[i].Name ~= "HumanVerification" then
				frames[i].Visible = false
			end
		end
		game.Workspace.StabilizationLaptop.Screen.BallOS.UI.Stabilization.Visible = false
		sStorage.CoreStats.CoreOnline.Value = false
		sStorage.CoreStats.Status.Value = "Offline"
		sStorage.CoreStats.StatusColor0.Value = Color3.new(0, 0, 0)
		sStorage.CoreStats.StatusColor1.Value = Color3.new(0.439216, 0.439216, 0.439216)
		sStorage.CoreStats.Temp.Value = 22
		sStorage.CoreStats.Integrity.Value = 100

		-- Restore core to its original physical state @Fursion
		core.Inner.Transparency = 1
		core.Shield.Transparency = 1
		for i, part in ipairs(core:GetDescendants()) do
			if part.ClassName == "ParticleEmitter" then
				part.Enabled = false
			end
		end
		core.Inner.CoreHum.PlaybackSpeed = 1
		core.Inner.CoreHum:Stop()

		-- temporary
		local plrs = game:GetService("Players"):GetChildren()
		local origins = dTracker:GetOrigins()
		local rewTime = os.clock()
		if origins then
			oConnect = rStorage.Events.CoreEvents.Rewound.Event:Connect(function(plr)
				if origins[plr.Name] and os.clock() - rewTime <= 5 then
					plr.Character:PivotTo(CFrame.new(origins[plr.Name]))
					origins[plr.Name] = nil -- Prevent second restoration
				end
			end)
		end
		for i = 1, #plrs do
			local p = plrs[i]
			if p:FindFirstChild("Survived") and p.Survived.ClassName == "BoolValue" then
				p.Survived:Destroy()
			end
			if p:FindFirstChild("Rewinds") then
				p.Rewinds.Value = 3
			end

			local playerOrigin = origins and origins[p.Name]
			if typeof(playerOrigin) == "Vector3" then
				task.spawn(function()
					local triggered = false
					local conn
					conn = rStorage.Events.CoreEvents.Rewound.Event:Connect(function(subject)
						if subject == p then
							triggered = true
						end
					end)

					p:LoadCharacterAsync()

					local timeout = 0
					repeat
						task.wait()
						timeout += 0.03
					until triggered or not p:IsDescendantOf(game:GetService("Players")) or timeout > 5

					if conn then conn:Disconnect() end

					if p:IsDescendantOf(game:GetService("Players")) and p.Character then
						local root = p.Character:WaitForChild("HumanoidRootPart", 3)
						if root then
							p.Character:PivotTo(CFrame.new(playerOrigin))
						end
					end
				end)
			else
				p:LoadCharacterAsync()
			end
		end

		-- I know it's not complete but still
		local boards = {
			statusboard.FuelScreen,
			statusboard.MainScreen,
			statusboard.PowerScreen
		}
		for i, v in ipairs(boards) do
			local ch = v.Display:GetChildren()
			for i = 1, #ch do
				ch[i].Visible = (ch[i].Name == "Offline")
			end
		end
		workspace.StabilizationLasers.SL1.Anchored.Value = true
		workspace.StabilizationLasers.SL2.Anchored.Value = true
		task.wait()
		
		script.Parent.ChamberLightsManager.Enabled = false
		game.Workspace.SL1Holder.SL1Extension.Enabled = false
		game.Workspace.StabilizationLasers.SL1:PivotTo(game.Workspace.SL1Holder.SL1Target.WorldPivot)
		game.Workspace.SL2Holder.SL2Extension.Enabled = false
		game.Workspace.StabilizationLasers.SL2:PivotTo(game.Workspace.SL2Holder.SL2Target.WorldPivot)
		
		local pl = sStorage.LaserStats:GetChildren()
		for i = 1, #pl do
			if pl[i]:FindFirstChild("Power") then
				pl[i].Power.Value = 0
				pl[i].MaxPower.Value = 100
				pl[i].Temp.Value = 22
				pl[i].Calibrated.Value = false
			end
			if pl[i]:FindFirstChild("Integrity") then
				pl[i].Integrity.Value = 100
			end
		end

		-- Reset cells to pre-startup status
		if fuelCellInfo then
			for cellNum, info in pairs(fuelCellInfo) do
				local fcFolder = sStorage.FuelCells[cellNum]
				for name, value in pairs(info) do
					fcFolder[name].Value = value
				end
				
				-- Reconcile cell status
				local cellExists = info.MaxFuel > 0
				local child = game.Workspace.FuelCellSlots["Slot"..cellNum:sub(-1)]:FindFirstChild("FuelCell")
				if cellExists then
					if not child then
						child = sStorage.GameItems.FuelCell:Clone()
						child.Parent = game.Workspace.FuelCellSlots["Slot"..cellNum:sub(-1)]
						child.PrimaryPart.Anchored = true
					end
					
					for name, value in pairs(info) do
						child[name].Value = value
					end
				elseif child then
					child:Destroy()
				end
			end
		end

		-- Liquids
		local liquids = sStorage.Liquids:GetChildren()
		for i = 1, #liquids do
			if liquids[i]:FindFirstChild("Level") then
				liquids[i].Level.Value = 0
				liquids[i].OutStress.Value = 0
				liquids[i].Remaining.Value = 100
				liquids[i].OutDisabled.Value = false
				if liquids[i]:FindFirstChild("InStress") then
					liquids[i].InDisabled.Value = false
					liquids[i].InStress.Value = 0
				end
			else
				liquids[i].Value = 0
			end
		end

		-- Rate Changers
		local rc = sStorage.CoreStats.RateChangers:GetChildren()
		for i = 1, #rc do
			if string.find(rc[i].Name, "Effectiveness") then
				rc[i].Value = 1
			else
				rc[i].Value = 0
			end
		end
		
		-- Uncalibrate PLs and SLs
		local pl = sStorage.LaserStats:GetChildren()
		for i = 1, #pl do
			if pl[i]:FindFirstChild("Power") then
				pl[i].Power.Value = 0
				pl[i].MaxPower.Value = 100
				pl[i].Temp.Value = 22
				pl[i].Calibrated.Value = false
			end
		end
		-- Un-damage SLs
		for i = 1, 2 do
			game.Workspace.StabilizationLasers["SL"..tostring(i)].FirePart.ParticleEmitter.Enabled = false
		end
		sStorage.MiscValues.LaserAimFinalized.Value = false
		sStorage.MiscValues.HyperloopsLaunched.Value = false
		sStorage.MiscValues.BlastDoorsOpen.Value = false

		-- Step 1 screen
		for i, screen in ipairs(game.Workspace.ReactorLogs.SurfaceGui:GetChildren()) do
			screen.Visible = screen.Name == "StartStatus"
		end

		for i = 1, 3 do
			local texts = game.Workspace.ReactorLogs.SurfaceGui.StartStatus:FindFirstChild("Step"..tostring(i))
			if texts then
				local ch = texts:GetChildren()
				for i = 1, #ch do
					ch[i].TextColor3 = Color3.new(1, 1, 1)
				end
			end
		end
		sStorage.CoreStats.FailRNGNumber.Value = math.random(0, 10000)
		task.wait(0.5) -- Wait for race conditions
		rStorage.Events.Regenerated:Fire()
	end)
end

function module.StoreCellInfo()
	-- Fully encodes the current FuelCells info.
	for i, v in pairs(sStorage.FuelCells) do
		if v.ClassName ~= "Folder" then
			continue
		end
		fuelCellInfo[i] = {}
		for name, value in pairs(v:GetChildren()) do
			fuelCellInfo[i][value.Name] = value.Value
		end
	end
end

return module