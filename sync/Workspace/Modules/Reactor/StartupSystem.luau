--[[

	Startup System.
	- FusionX
	
	Your basically doing the same thing when scripting in workspace, except this will make it harder for people to exploit. *impossible usually ~ Unforetold
	*you're ~ Unfore
	hi guys - demon
	hey demon ~ unfor
	hey unfor, when's the last four voicelines......
	shhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh
	finally done
	what just happened ~ FusionX
	startup failure happened ~ "Stonewall" Stellehuban113 aka Brian
	
--]]

--- shockwave in reactor core tween size to 30,30,30 with shockwave sound

-- Change these locals to the correct locations

local Controls = game.Workspace.ControlPanels.Reactor.StartupControlPanel
--local TweenModule = require(game.ServerScriptService.Modules.TweenModule)
local TS = game:GetService("TweenService")
local Players = game:GetService("Players")
local linear = TweenInfo.new(0.5, Enum.EasingStyle.Linear)
local quart = TweenInfo.new(0.5, Enum.EasingStyle.Quart)
local tween = nil
local Audio = workspace.Audio
local sScriptService = game.ServerScriptService
local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local cStats = sStorage:WaitForChild("CoreStats")
local taskProgress = rStorage.TaskProgresses.Startup
local dValues = rStorage.DisasterValues
local core = game.Workspace:WaitForChild("ReactorCore")
local CoreEvents = rStorage:WaitForChild("Events"):WaitForChild("CoreEvents")

local skip = false
local override = false
local verified = false
local alarms = require(script.Parent.Parent.Alarm)
local annunciators = script.Parent.Annunciators
local Announcements = require(script.Parent.Parent.Announcements)
local lights = require(script.Parent.Parent.Lights)
local panels = require(script.Parent.Parent.Panels)
local hazards = require(script.Parent.Parent.HazardManager)
local shake = require(rStorage.Modules.CamShake)
local regen = require(script.Parent.Regen)
local Music = require(script.Parent.Parent.Music)
local shutdown = require(script.Parent.Shutdown)
local screens = require(script.Parent.Parent.StatusScreens)
local startstatus = game.Workspace.ReactorLogs.SurfaceGui.StartStatus
local logs = require(script.Parent.Logs)
local dTracker = require(sScriptService.PerformanceTrackers.Scorer)
local SBA = require(sScriptService.Modules.SimpleBadgeAwarder)
local db = false
local chimelength = Audio.LoudspeakerRoot.AnnouncementChime.TimeLength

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

--Returns time in Seconds.

local player = nil

local Data = {
	-- Input any vars into here
}

local module = {}

local statusboard = game.Workspace.PrimaryInfoBoard
local panel1 = Controls.PanelStep1.SurfaceGui

module.PreStartup = function()
	local confirmStartup = false
	
	task.spawn(function()
		startstatus.Step1.Text1.TextColor3 = Color3.new(0,1,0)
		task.wait(2)
		panel1.Loading.Progressbar.Bar.Size = UDim2.new(0, 0, 1, 0)
		panel1.Loading.ProgressText.TextColor3 = Color3.new(1, 1, 1)
		
		-- Start the dialup sequence and stuff
		panel1.Parent.Dialup.SoundId = "rbxassetid://9113894528"
		panel1.Parent.Dialup:Play()
		panel1.Parent.ui_loading:Play()
		panel1.Loading.Visible = true
		panel1.Loading.Heading.Visible = true
		task.wait(0.4)
		panel1.Loading.Progressbar.Visible = true
		task.wait(1.5)
		panel1.Loading.ProgressText.Visible = true
		panel1.Parent.Dialup:Stop()
		panel1.Parent.Dialup.SoundId = "rbxassetid://9113894671"
		panel1.Parent.Dialup.Looped = true
		panel1.Parent.Dialup:Play()
		panel1.Loading.ProgressText.Text = "STARTING SERVERS"
		tween = TS:Create(panel1.Loading.Progressbar.Bar, TweenInfo.new(3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0.5, 0, 1, 0)})
		tween:Play()
		tween.Completed:Wait()
		task.wait(1)
		panel1.Loading.ProgressText.Text = "EVALUATING REQUIRED STEPS"
		tween = TS:Create(panel1.Loading.Progressbar.Bar, TweenInfo.new(2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Size = UDim2.new(-5.38, 0, 1, 0)})
		tween:Play()
		tween.Completed:Wait()
		panel1.Loading.ProgressText.Text = "PREPARING USER INTERFACE FOR STARTUP"
		tween = TS:Create(panel1.Loading.Progressbar.Bar, TweenInfo.new(2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0.997, 0, 1, 0)})
		tween:Play()
		tween.Completed:Wait()

		-- Start verification
		panel1.Parent.Dialup:Stop()
		panel1.Parent.ui_loading:Stop()
		panel1.Loading.ProgressText.TextColor3 = Color3.new(1,0,0)
		panel1.Parent["Windows XP Error"]:Play()
		panel1.Loading.ProgressText.Text = "ERROR: LEGITIMACY OF STARTUP REQUEST CANNOT BE VERIFIED"
		task.wait(3)
		panel1.Parent["Windows XP Error"]:Play()
		panel1.Loading.ProgressText.Text = "ERROR: HUMAN VERIFICATION REQUIRED"
		task.wait(3)
		panel1.Loading.ProgressText.Text = "HUMAN VERIFICATION STARTS IN: 3"
		panel1.Parent.Click:Play()
		task.wait(1)
		panel1.Loading.ProgressText.Text = "HUMAN VERIFICATION STARTS IN: 2"
		panel1.Parent.Click:Play()
		task.wait(1)
		panel1.Loading.ProgressText.Text = "HUMAN VERIFICATION STARTS IN: 1"
		panel1.Parent.Click:Play()
		task.wait(1)
		panel1.Loading.Visible = false
		task.wait(2)

		-- Actually start verification
		panel1.HumanVerification.Visible = true
		local hv = panel1.HumanVerification
		hv.StepCaptcha.Visible = true
		hv.StepCaptcha.reCaptcha.Click.MouseButton1Click:Wait()
		panel1.Parent.Click:Play()
		panel1.Parent.Success:Play()
		hv.StepCaptcha.reCaptcha.Click.ImageLabel.Visible = true
		task.wait(2)
		hv.StepCaptcha.Visible = false
		task.wait(0.5)
		hv.Step1.Visible = true
		verified = false
		override = false
		hv.Step1.ForceManual.Visible = true

		-- Override function
		local function overridePlr()
			override = true
		end
		local overConnect = script.ForceManual.Event:Connect(overridePlr)

		repeat
			task.wait()
		until player ~= nil or override == true
		hv.Step1.ForceManual.Visible = false
		panel1.Parent.Click:Play()
		local random = math.random(1, 20)
		local success = nil
		-- TEMPORARY MEASURE UNTIL REVAMPED
		override = false

		if override == true then -- Start voluntary manual verification
			hv.Step1.Visible = false
			task.wait(0.3)
			manualVerify()
			repeat
				task.wait()
			until verified == true
		else -- Check for auto verification: 85% chance of failing for raiders and 20% for normal
			panel1.Parent.ui_loading:Play()
			for i = 1, math.random(15, 21) do
				local scanTween = TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(0.52, 0.89, 1)})
				scanTween:Play()
				scanTween.Completed:Wait()
			end
			panel1.Parent.ui_loading:Stop()
			if player == game.Teams.Raiders then
				if random > 17 then
					success = true
				else
					success = false
				end
			else
				if random > 4 then
					success = true
				else
					success = false
				end
			end
			if success == true then -- Success
				panel1.Parent.Success:Play()
				TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(0.61, 1, 0.61)}):Play()
				hv.Step1.Result.TextColor3 = Color3.new(0,1,0)
				hv.Step1.Result.Text = "Identity verified. System startup authorized."
				task.wait(2)
				hv.Step1.Visible = false
				hv.Visible = false
				task.wait(0.5)
			else -- Attempt again
				panel1.Parent["Windows XP Error"]:Play()
				TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(1, 0.21, 0.21)}):Play()
				hv.Step1.Result.TextColor3 = Color3.new(1,0,0)
				hv.Step1.Result.Text = "ERROR: Identity could not be verified. Try again or use manual verification."
				player = nil
				override = false
				hv.Step1.ForceManual.Visible = true
				repeat
					task.wait()
				until player ~= nil or override == true
				-- TEMPORARY MEASURE
				override = false

				panel1.Parent.Click:Play()
				hv.Step1.ForceManual.Visible = false
				if override == true then -- Start forced manual verification
					hv.Step1.Visible = false
					task.wait(0.3)
					manualVerify()
					repeat
						task.wait()
					until verified == true
				else -- Attempt auto verification again
					random = 20 -- TEMPORARY MEASURE
					success = nil
					panel1.Parent.ui_loading:Play()
					TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(0.70, 0.97, 1)}):Play()
					task.wait(0.3)
					hv.Step1.reCaptcha.Click.ImageLabel.ImageColor3 = Color3.new(1, 1, 1)
					for i = 1, math.random(14, 20) do
						local scanTween = TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(0.70, 0.97, 1)})
						scanTween:Play()
						scanTween.Completed:Wait()
					end
					panel1.Parent.ui_loading:Stop()
					if player == game.Teams.Raiders then
						if random > 17 then
							success = true
						else
							success = false
						end
					else
						if random > 4 then
							success = true
						else
							success = false
						end
					end
					if success == true then -- Success
						panel1.Parent.Success:Play()
						TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(0.61, 1, 0.61)}):Play()
						hv.Step1.Result.TextColor3 = Color3.new(0,1,0)
						hv.Step1.Result.Text = "Identity verified. System startup authorized."
						task.wait(2)
						hv.Step1.Visible = false
						hv.Visible = false
						task.wait(0.5)
					else -- Force manual verification
						panel1.Parent["Windows XP Error"]:Play()
						TS:Create(hv.Step1.reCaptcha.Click.ImageLabel,TweenInfo.new(0.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{ImageColor3 = Color3.new(1, 0.21, 0.21)}):Play()
						hv.Step1.Result.TextColor3 = Color3.new(1,0,0)
						hv.Step1.Result.Text = "Manual verification required."
						task.wait(2)
						hv.Step1.Visible = false
						task.wait(0.3)
						manualVerify()
						repeat
							task.wait()
						until verified == true
					end
				end
			end
		end
		overConnect:Disconnect()
		task.wait(2)

		-- Start phase 2 of Step 1
		tween = TS:Create(sStorage.CoreStats.StatusColor1, linear, {Value = Color3.new(0.478431, 0.419608, 0.937255)})
		tween:Play()
		tween = TS:Create(sStorage.CoreStats.StatusColor0, linear, {Value = Color3.new(0, 0, 0.168627)})
		tween:Play()
		local c = statusboard:GetChildren()
		for i = 1, #c do
			if string.find(c[i].Name, "Screen") ~= nil then
				c[i].Display.Enabled = true
				c[i].Display.Offline.Visible = false
				c[i].Display.OSReboot.Visible = true
				c[i].Display.OSReboot.StartSystem.Event:Fire()
			end
			task.wait()
		end
		hv.Visible = false
		panel1.BG.Visible = true
		local step1 = panel1.Step1
		step1.Visible = true
		panel1.Parent.Success:Play()
		startstatus.Step1.Text2.TextColor3 = Color3.new(0,1,0)
		local connect = nil
		local connect2 = nil

		-- Enable chamber lights
		script.Parent.ChamberLightsManager.Enabled = true
		local function prewarn()
			if db == false then
				db = true
				Announcements.AnnounceVoiceline("Startup", "PreStartupWrongScript", "Attention, the startup has been engaged. Please evacuate from- oh, wait, wrong script…", Color3.new(1,1,1), 8, true)
				task.wait(5.5)
				Announcements.Announce(nil, "Attention, the pre-startup sequence is now in progress. Please split up, ‘cause you’ve all got tasks to do.", Color3.new(1,1,1), 4.5, false)
				task.wait(4.5)
				db = 1
			end
		end
		connect = step1.PreStartupWarn.Heading.MouseButton1Click:Connect(prewarn) -- Connect part 3
		connect2 = step1.PreStartupWarn.Instruction.MouseButton1Click:Connect(prewarn) -- Connect part 3
		repeat
			task.wait()
		until db == true

		-- Start the warning
		tween = TS:Create(step1.PreStartupWarn.UIStroke, linear, {Color = Color3.new(130/255, 130/255, 130/255)})
		local tween2 = TS:Create(step1.PreStartupWarn.Heading, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		local tween3 = TS:Create(step1.PreStartupWarn.Instruction, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		panel1.Parent.Click:Play()
		tween:Play()
		tween2:Play()
		tween3:Play()
		repeat
			task.wait()
		until db == 1

		panel1.Parent.Success:Play()
		startstatus.Step1.Text3.TextColor3 = Color3.new(0,1,0)
		tween = TS:Create(step1.PreStartupWarn.UIStroke, linear, {Color = Color3.new(0,0.8,0)})
		tween2 = TS:Create(step1.PreStartupWarn.Heading, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween3 = TS:Create(step1.PreStartupWarn.Instruction, linear, {TextColor3 = Color3.new(0,0.8,0)})
		local tween4 = TS:Create(step1.ShieldCreate.UIStroke, linear, {Color = Color3.new(1,1,1)})
		local tween5 = TS:Create(step1.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(1,1,1)})
		local tween6 = TS:Create(step1.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(1,1,1)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		tween4:Play()
		tween5:Play()
		tween6:Play()
		tween6.Completed:Wait()	
		connect:Disconnect()
		connect2:Disconnect()
		db = false

		local function shieldprime() -- Part 4: Prime shield
			db = true
		end
		connect = step1.ShieldCreate.Heading.MouseButton1Click:Connect(shieldprime)
		connect2 = step1.ShieldCreate.Instruction.MouseButton1Click:Connect(shieldprime)
		repeat
			task.wait()
		until db == true

		panel1.Parent.Click:Play()
		tween = TS:Create(step1.ShieldCreate.UIStroke, linear, {Color = Color3.new(130/255, 130/255, 130/255)})
		tween2 = TS:Create(step1.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		tween3 = TS:Create(step1.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		Announcements.AnnounceVoiceline("Startup", "StabLasersPriming", "Stabilization lasers are priming. Stand by.", Color3.new(0.72549, 1, 1), 5, true, false)
		alarms.AlarmStart(Color3.new(1, 1, 0), Audio.Alarms["Startup Alarm"].SoundId)
		game.Workspace.SL1Holder.SL1Extension.Enabled = true
		game.Workspace.SL2Holder.SL2Extension.Enabled = true
		task.wait(13)

		alarms.StopAlarms()
		connect:Disconnect()
		connect2:Disconnect()
		tween = TS:Create(step1.ShieldCreate.UIStroke, linear, {Color = Color3.new(0,0.8,0)})
		tween2 = TS:Create(step1.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween3 = TS:Create(step1.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		db = false

		-- End Step 1
		panel1.Step1.Position = UDim2.new(0, 0, 0, 0)
		panel1.Parent.Success:Play()
		startstatus.Step1.Text4.TextColor3 = Color3.new(0, 1, 0)
		startstatus.Step1.Step1Heading.TextColor3 = Color3.new(0, 1, 0)
		game.Workspace.TaskBillboards.LockCells.BillboardGui.Enabled = true
		game.Workspace.TaskBillboards.AimLasers.PLBillboard.Enabled = true
		game.Workspace.TaskBillboards.AimLasers.SLBillboard.Enabled = true
		panel1.Step2.Position = UDim2.new(1, 0, 0, 0)

		-- Tween to step 2
		tween = TS:Create(panel1.Step1, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(-1, 0, 0, 0)})
		tween2 = TS:Create(panel1.Step2, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(0, 0, 0, 0)})
		panel1.Step2.Visible = true
		tween:Play()
		tween2:Play()
		tween2.Completed:Wait()
		panel1.Step1.Visible = false

		-- If step 2 is already complete, do the special voiceline
		if taskProgress.Cells.Value == 4 and taskProgress.PLs.Value == 8 and taskProgress.SLs.Value == 2 then
			Announcements.AnnounceVoiceline("Startup", "Step2Skipped", "Stabilization lasers are pr- okay, seems like you’re already done! Wow, you’re gonna put me out of a job!", Color3.new(1, 1, 1), 9, true, false)
		else
			Announcements.AnnounceVoiceline("Startup", "Step1Complete", "Stabilization lasers are primed! Check the startup panel for three new tasks!", Color3.new(1, 1, 1), 9, true, false)
			-- Wait for all tasks
			repeat
				for i = 1, 3 do
					panel1.Step2["Task"..tostring(i)].Text = startstatus.Step2["Text"..tostring(i)].Text
				end
				task.wait()
			until taskProgress.Cells.Value == 4 and taskProgress.PLs.Value == 8 and taskProgress.SLs.Value == 2
			Announcements.AnnounceVoiceline("Startup", "AllTasksCompleted", "That’s all of them! Now just pray that this thing works!", Color3.new(1, 1, 1), 9, true, false)
		end

		-- End step 2
		sStorage.FuelCells.Finalized.Value = true
		startstatus.Step2.Step2Heading.TextColor3 = Color3.new(0, 1, 0)
		panel1.Parent.Success:Play()
		game.Workspace.TaskBillboards.LockCells.BillboardGui.Enabled = false
		game.Workspace.TaskBillboards.AimLasers.PLBillboard.Enabled = false
		game.Workspace.TaskBillboards.AimLasers.SLBillboard.Enabled = false
		panel1.Step3.Position = UDim2.new(1, 0, 0, 0)

		-- Tween to step 3
		tween = TS:Create(panel1.Step2, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(-1, 0, 0, 0)})
		tween2 = TS:Create(panel1.Step3, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(0, 0, 0, 0)})
		panel1.Step3.Visible = true
		tween:Play()
		tween2:Play()
		tween2.Completed:Wait()
		panel1.Step2.Visible = false
		panel1.Step2.Position = UDim2.new(0, 0, 0, 0)

		-- Initialize stabilization computer
		local scomp = game.Workspace.StabilizationLaptop.Screen
		local window = scomp.BallOS.UI.Stabilization.Window
		window.Parent.Visible = true
		window.Step1.Visible = true
		window.Step1.Advance.MouseButton1Click:Wait() -- Wait until click
		scomp.Click:Play()
		window.Step2.Position = UDim2.new(1, 0, 0, 0)
		window.Step2.Visible = true
		tween = TS:Create(window.Step1, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(-1, 0, 0, 0)})
		tween2 = TS:Create(window.Step2, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(0, 0, 0, 0)})
		tween:Play()
		tween2:Play()
		tween2.Completed:Wait()
		window.Step1.Visible = false
		window.Step1.Position = UDim2.new(0, 0, 0, 0)

		local pl = sStorage.LaserStats
		local anyCalibrationError = false
		for i = 1, 8 do -- Check each PL and update text based on whether PL limiter is broken
			scomp.Click:Play()
			window.Step2.Status.TextColor3 = Color3.new(1, 1, 1)
			window.Step2.Status.Text = "Searching for PL"..tostring(i).."..."
			task.wait(0.5)
			if pl:FindFirstChild("PL"..tostring(i)).MaxPower.Value <= 100 then
				scomp.Success:Play()
				window.Step2.Status.TextColor3 = Color3.new(0, 1, 0)
				window.Step2.Status.Text = "PL"..tostring(i).." linked and safe."
				if i < 5 then
					window.Step2.Back:FindFirstChild("PL"..tostring(i)).ImageColor3 = Color3.new(0, 1, 0)
					window.Step2.Back:FindFirstChild("PL"..tostring(i)).Number.TextColor3 = Color3.new(0, 1, 0)
				else
					window.Step2.Front:FindFirstChild("PL"..tostring(i)).ImageColor3 = Color3.new(0, 1, 0)
					window.Step2.Front:FindFirstChild("PL"..tostring(i)).Number.TextColor3 = Color3.new(0, 1, 0)
				end
			else
				scomp:FindFirstChild("Windows XP Error"):Play()
				window.Step2.Status.TextColor3 = Color3.new(1, 0, 0)
				window.Step2.Status.Text = "PL"..tostring(i).." linked; limiter missing or broken!"
				anyCalibrationError = true
				if i < 5 then
					window.Step2.Back:FindFirstChild("PL"..tostring(i)).ImageColor3 = Color3.new(1, 0, 0)
					window.Step2.Back:FindFirstChild("PL"..tostring(i)).Number.TextColor3 = Color3.new(1, 0, 0)
				else
					window.Step2.Front:FindFirstChild("PL"..tostring(i)).ImageColor3 = Color3.new(1, 0, 0)
					window.Step2.Front:FindFirstChild("PL"..tostring(i)).Number.TextColor3 = Color3.new(1, 0, 0)
				end
			end
			task.wait(0.5)
		end

		window.Step2.Status.TextColor3 = Color3.new(1, 1, 1)
		window.Step2.Status.Text = "All PLs linked! Calibration will be finalized when startup starts, you can fight all you want until then."
		if anyCalibrationError then
			annunciators.ToggleAnnunciator:Fire("CalibrationError", true)
		end
		startstatus.Step3.Text1.TextColor3 = Color3.new(0,1,0)
		tween = TS:Create(panel1.Step3.StabComputer.UIStroke, linear, {Color = Color3.new(0,0.8,0)})
		tween2 = TS:Create(panel1.Step3.StabComputer.Heading, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween3 = TS:Create(panel1.Step3.StabComputer.Instruction, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween4 = TS:Create(panel1.Step3.ChamberWarn.UIStroke, linear, {Color = Color3.new(1,1,1)})
		tween5 = TS:Create(panel1.Step3.ChamberWarn.Heading, linear, {TextColor3 = Color3.new(1,1,1)})
		tween6 = TS:Create(panel1.Step3.ChamberWarn.Instruction, linear, {TextColor3 = Color3.new(1,1,1)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		tween4:Play()
		tween5:Play()
		tween6:Play()
		tween6.Completed:Wait()

		local function chamberwarn()
			if db == false then
				db = true
				Announcements.AnnounceVoiceline("Startup", "StartupWarning", "Attention, we’re starting the PBR soon.", Color3.new(1,1,1), 6, true, false)
				task.wait(3)
				Announcements.Announce(nil, "You may want to get into- wait… no… Get out of the reactor chamber…", Color3.new(1,1,1), 4, false, false)
				task.wait(4)
				db = 1
			end
		end
		connect = panel1.Step3.ChamberWarn.Heading.MouseButton1Click:Connect(chamberwarn) -- Connect part 3
		connect2 = panel1.Step3.ChamberWarn.Instruction.MouseButton1Click:Connect(chamberwarn) -- Connect part 3
		repeat
			task.wait()
		until db == true

		-- Start the warning
		tween = TS:Create(panel1.Step3.ChamberWarn.UIStroke, linear, {Color = Color3.new(130/255, 130/255, 130/255)})
		local tween2 = TS:Create(panel1.Step3.ChamberWarn.Heading, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		local tween3 = TS:Create(panel1.Step3.ChamberWarn.Instruction, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		panel1.Parent.Click:Play()
		tween:Play()
		tween2:Play()
		tween3:Play()
		repeat
			task.wait()
		until db == 1

		panel1.Parent.Success:Play()
		startstatus.Step3.Text2.TextColor3 = Color3.new(0,1,0)
		tween = TS:Create(panel1.Step3.ChamberWarn.UIStroke, linear, {Color = Color3.new(0,0.8,0)})
		tween2 = TS:Create(panel1.Step3.ChamberWarn.Heading, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween3 = TS:Create(panel1.Step3.ChamberWarn.Instruction, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween4 = TS:Create(panel1.Step3.ShieldCreate.UIStroke, linear, {Color = Color3.new(1,1,1)})
		tween5 = TS:Create(panel1.Step3.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(1,1,1)})
		tween6 = TS:Create(panel1.Step3.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(1,1,1)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		tween4:Play()
		tween5:Play()
		tween6:Play()
		tween6.Completed:Wait()
		connect:Disconnect()
		connect2:Disconnect()
		db = false

		local function shieldcreate() -- Part 3
			if db == false then
				db = true
				local fail = false
				alarms.AlarmStart(Color3.new(1, 1, 0), Audio.Alarms["Startup Alarm"].SoundId)
				Announcements.AnnounceVoiceline("Startup", "ShieldBeingFormed", "Attention, the core shield is being formed. You may want to evacuate the core chamber...", Color3.new(1,1,1), 6, true, false)
				task.wait(4.2)
				Announcements.Announce(nil, "...since this means startup will be activated soon and if you stay in there… well, you’ll die.", Color3.new(1,1,1), 7, false, false)
				task.wait(15)
				rStorage.StartFailFactors.DrainedShield.Value = math.max(0, 50 - sStorage.Liquids.Shield.Remaining.Value) -- Used later, calculates how much shield reserves were missing.
				if sStorage.Liquids.Shield.Remaining.Value < 50 then
					core.Shield.Color = Color3.fromRGB(148, 49, 0)
					local perc = sStorage.Liquids.Shield.Remaining.Value/50
					tween = TS:Create(core.Shield, TweenInfo.new(8, Enum.EasingStyle.Linear), {Transparency = 1 - perc})
					sStorage.Liquids.Shield.Remaining.Value = 0
					sStorage.CoreStats.Integrity.Value = (perc * 75) + 25
					fail = true
				else
					core.Shield.Color = Color3.fromRGB(66, 107, 148)
					tween = TS:Create(core.Shield, TweenInfo.new(8, Enum.EasingStyle.Linear), {Transparency = 0})
					sStorage.Liquids.Shield.Remaining.Value = sStorage.Liquids.Shield.Remaining.Value - 50
				end
				Announcements.AnnounceVoiceline("Startup", "FormingShieldNow", "Alright, is everyone out? We're forming the shield now...", Color3.new(1,1,1), 7, false, false)
				tween:Play()
				sStorage.LaserStats.SL1.Power.Value = 20
				sStorage.LaserStats.SL2.Power.Value = 20
				game.Workspace.StabilizationLasers.SL1.ParticlePart.FormShield.Enabled = true
				game.Workspace.StabilizationLasers.SL2.ParticlePart.FormShield.Enabled = true
				game.Workspace.StabilizationLasers.SL1.ParticlePart.FormingSound:Play()
				game.Workspace.StabilizationLasers.SL2.ParticlePart.FormingSound:Play()
				TS:Create(game.Workspace.StabilizationLasers.SL1.ParticlePart.FormingSound,TweenInfo.new(3),{Volume = 1.5}):Play()
				TS:Create(game.Workspace.StabilizationLasers.SL2.ParticlePart.FormingSound,TweenInfo.new(3),{Volume = 1.5}):Play()

				tween.Completed:Wait()
				sStorage.LaserStats.SL1.Power.Value = 0
				sStorage.LaserStats.SL2.Power.Value = 0
				game.Workspace.StabilizationLasers.SL1.ParticlePart.FormShield.Enabled = false
				game.Workspace.StabilizationLasers.SL2.ParticlePart.FormShield.Enabled = false

				TS:Create(game.Workspace.StabilizationLasers.SL1.ParticlePart.FormingSound,TweenInfo.new(3),{Volume = 0}):Play()
				TS:Create(game.Workspace.StabilizationLasers.SL2.ParticlePart.FormingSound,TweenInfo.new(3),{Volume = 0}):Play()
				task.wait(3)
				game.Workspace.StabilizationLasers.SL1.ParticlePart.FormingSound:Stop()
				game.Workspace.StabilizationLasers.SL2.ParticlePart.FormingSound:Stop()
				task.wait(1)
				alarms.StopAlarms()
				if fail == true then
					Announcements.AnnounceVoiceline("Startup", "LowShieldReserves", "Unfortunately, SOMEBODY forgot to fill the shield reserves, or someone drained them.", Color3.new(1,1,1), 7, false, false)
					task.wait(7)
					Announcements.Announce(nil, "The shield will start at less than optimal integrity, raising failure chances!", Color3.new(1,1,1), 4, false, false)
					task.wait(4)
				end
				db = 1
			end
		end

		connect = panel1.Step3.ShieldCreate.Heading.MouseButton1Click:Connect(shieldcreate) -- Connect part 3
		connect2 = panel1.Step3.ShieldCreate.Instruction.MouseButton1Click:Connect(shieldcreate) -- Connect part 3
		repeat
			task.wait()
		until db == true

		-- Start the warning
		tween = TS:Create(panel1.Step3.ShieldCreate.UIStroke, linear, {Color = Color3.new(130/255, 130/255, 130/255)})
		local tween2 = TS:Create(panel1.Step3.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		local tween3 = TS:Create(panel1.Step3.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(130/255, 130/255, 130/255)})
		panel1.Parent.Click:Play()
		tween:Play()
		tween2:Play()
		tween3:Play()
		repeat
			task.wait()
		until db == 1

		panel1.Parent.Success:Play()
		startstatus.Step3.Text3.TextColor3 = Color3.new(0,1,0)
		tween = TS:Create(panel1.Step3.ShieldCreate.UIStroke, linear, {Color = Color3.new(0,0.8,0)})
		tween2 = TS:Create(panel1.Step3.ShieldCreate.Heading, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween3 = TS:Create(panel1.Step3.ShieldCreate.Instruction, linear, {TextColor3 = Color3.new(0,0.8,0)})
		tween:Play()
		tween2:Play()
		tween3:Play()
		tween3.Completed:Wait()
		connect:Disconnect()
		connect2:Disconnect()
		db = false
		Announcements.AnnounceVoiceline("Startup", "ShieldFormed", "Shield formation is done, now all that’s left is to start up the core!", Color3.new(1, 1, 1), 9, true, false)
		panel1.Step4.Position = UDim2.new(1, 0, 0, 0)

		-- Tween to final
		tween = TS:Create(panel1.Step3, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(-1, 0, 0, 0)})
		tween2 = TS:Create(panel1.Step4, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(0, 0, 0, 0)})
		panel1.Step4.Visible = true
		tween:Play()
		tween2:Play()
		tween2.Completed:Wait()
		panel1.Step3.Visible = false
		panel1.Step4.Startup.MouseButton1Click:Wait()
		panel1.Parent.Success:Play()
		confirmStartup = true
	end)

	repeat
		task.wait()
	until confirmStartup == true or cStats.Status.Value ~= "Offline"
	if cStats.Status.Value == "Offline" then -- Cleared for startup!
		module.Startup()
	end
end

function manualVerify()
	local panel1 = Controls.PanelStep1
	local hv = panel1.SurfaceGui.HumanVerification
	hv.Step2.Visible = true
	for i = 1, 10 do
		hv.Step2.StartButton.Text = tostring(11-i)
		if i > 7 then
			panel1.Click:Play()
		end
		task.wait(1)
	end
	hv.Step2.StartButton.Text = "Start"
	hv.Step2.StartButton.MouseButton1Click:Wait()
	panel1.Click:Play()
	hv.Step2.Visible = false
	task.wait(0.5)
	hv.Step3.Visible = true
	hv.Step3.AnswerBoard.Visible = true
	local questions = {
		{
			"Which of the following famous characters is an executive of the facility?",
			"MultipleChoice",
			"Aya Shameimaru (Touhou)",
			"Niko (OneShot)",
			"Hatsune Miku (Vocaloid)"
		},
		{
			"Emergency panels are scattered throughout the facility. How many are there?",
			"MultipleChoice",
			"6",
			"4",
			"7"
		},
		{
			"What type of fuel does the reactor use?",
			"MultipleChoice",
			"Deuterium-Tritium Gas",
			"Uranium-235",
			"Harnessed Deuterium-Tritium Plasma"
		},
		{
			"What is the third word in the \"Miscellaneous\" section of your clipboard?",
			"OpenEnded"
		},
		{
			"Please enter today's startup code:",
			"OpenEnded"
		},
		{
			"Your clipboard shows the exact CFrame of this panel. Enter it below:",
			"CFrameInput"
		},
		{
			"USE YOUR SKIP.",
			"MultipleChoice",
			"I don't have one",
			"I'm a raider",
			"SKIP is in bottom right corner"
		}
	}
	local answers = {
		"Aya Shameimaru (Touhou)", "6", "Harnessed Deuterium-Tritium Plasma", "Neighbor",
		rStorage.StartupCode.Value,
		"(230.5, 91.75, 83.9)|(0, 0, 0)",
		"nil"
	}
	
	local lives = 2
	local skips = 1
	local currChoice = ""
	
	verified = false
	local current = nil
	
	-- Connect Multiple Choice
	local function mcConnect(object)
		print(object)
		print(object.Text)
		currChoice = object.Text
	end
	local mcBoard = hv.Step3.AnswerBoard.MultipleChoice
	local connect1 = mcBoard.Choice1.MouseButton1Click:Connect(function()
		mcConnect(mcBoard.Choice1)
	end)
	local connect2 = mcBoard.Choice2.MouseButton1Click:Connect(function()
		mcConnect(mcBoard.Choice2)
	end)
	local connect3 = mcBoard.Choice3.MouseButton1Click:Connect(function()
		mcConnect(mcBoard.Choice3)
	end)
	
	local function skipQ()
		if skips >= 0 then
			Controls.PanelStep1.Bomb:Play()
			skips -= 1
			skip = true
		end
	end
	local skipConnect = mcBoard.Parent.Skip.MouseButton1Click:Connect(skipQ)
	
	local function onAdorneeInfo(hit, path, value)
		if hit ~= player then return end
		if path == "Workspace.ControlPanels.Reactor.StartupControlPanel.PanelStep1.OpenEnd.AnswerBoard.Submit"
			or path == "Workspace.ControlPanels.Reactor.StartupControlPanel.PanelStep1.CFrameInput.AnswerBoard.CFrameInput.Submit" then
			currChoice = value
		elseif path == "Workspace.ControlPanels.Reactor.StartupControlPanel.PanelStep1.OpenEnd.AnswerBoard.Skip"
			or path == "Workspace.ControlPanels.Reactor.StartupControlPanel.PanelStep1.CFrameInput.AnswerBoard.CFrameInput.Skip" then
			skipQ()
		end
	end
	local adorneeConnect = rStorage.Events.GUI.AdorneeInfo.OnServerEvent:Connect(onAdorneeInfo)
	
	repeat
		hv.Step3.Visible = true
		hv.Step3.AnswerBoard.Visible = true
		lives = 2
		skips = 1
		hv.Step3.AnswerBoard.Result.Text = "Question results appear here"
		hv.Step3.AnswerBoard.Result.TextColor3 = Color3.new(1,1,1)
		for i = 1, #questions do
			if skips == 1 then
				hv.Step3.SkipsText.TextColor3 = Color3.new(1,1,1)
				hv.Step3.SkipsText.Text = "☆ [1] Skips"
			else
				hv.Step3.SkipsText.TextColor3 = Color3.new(1,0,0)
				hv.Step3.SkipsText.Text = "Skip Used"
			end
			
			if lives == 2 then
				hv.Step3.LivesText.TextColor3 = Color3.new(1,1,1)
				hv.Step3.LivesText.Text = "♡♡ [2] Chances"
			elseif lives == 1 then
				hv.Step3.LivesText.TextColor3 = Color3.new(1,1,1)
				hv.Step3.LivesText.Text = "♡ [1] Chances"
			else
				hv.Step3.LivesText.TextColor3 = Color3.new(1,0,0)
				hv.Step3.LivesText.Text = "SECURITY CALLED"
			end
			
			current = questions[i]
			hv.Step3.Question.Text = current[1]
			hv.Step3.QuestionNumber.Text = "SECURITY QUESTION "..tostring(i).."/"..tostring(#questions)
			hv.Step3.AnswerBoard:FindFirstChild(current[2]).Visible = true
			if current[2] == "MultipleChoice" then
				hv.Step3.AnswerBoard.MultipleChoice.Choice1.Text = current[3]
				hv.Step3.AnswerBoard.MultipleChoice.Choice2.Text = current[4]
				hv.Step3.AnswerBoard.MultipleChoice.Choice3.Text = current[5]
			end
			skip = false
			currChoice = ""
			repeat
				task.wait()
			until currChoice ~= "" or skip == true
			
			if skip == true then
				hv.Step3.AnswerBoard.Result.TextColor3 = Color3.new(1,1,0)
				hv.Step3.AnswerBoard.Result.Text = "Question skipped... you may regret this [-1 Skip]"
			else
				if string.lower(currChoice) == string.lower(answers[i]) then
					hv.Step3.AnswerBoard.Result.TextColor3 = Color3.new(0,1,0)
					panel1.Click:Play()
					hv.Step3.AnswerBoard.Result.Text = "Correct"
				else
					hv.Step3.AnswerBoard.Result.TextColor3 = Color3.new(1,0,0)
					panel1["Windows XP Error"]:Play()
					hv.Step3.AnswerBoard.Result.Text = "Incorrect [-1 Chance]"
					if i == #questions then
						lives = 0
					else
						lives -= 1
					end
				end
				if lives == 0 then
					hv.Step3.AnswerBoard:FindFirstChild(current[2]).Visible = false
					break
				end
			end
			hv.Step3.AnswerBoard:FindFirstChild(current[2]).Visible = false
		end
		if lives == 0 then
			hv.Step3.Visible = false
			hv.Step3.AnswerBoard.Visible = false
			hv.StepFailed.Visible = true
			alarms.AlarmStart(Color3.new(1,0,0), Audio.Alarms["Generic Alarm"].SoundId)
			hv.StepFailed.Timer.Text = "YOU CAN RESTART THIS PROCEDURE IN: 30"
			for i = 1, 10 do
				hv.StepFailed.Timer.Text = "YOU CAN RESTART THIS PROCEDURE IN: "..tostring(11-i)
				hv.StepFailed.BackgroundColor3 = Color3.new(1,0,0)
				task.wait(0.5)
				hv.StepFailed.BackgroundColor3 = Color3.new(0,0,0)
				task.wait(0.5)
			end
			alarms.StopAlarms()
			hv.StepFailed.Visible = false
		else
			connect1:Disconnect()
			connect2:Disconnect()
			connect3:Disconnect()
			skipConnect:Disconnect()
			adorneeConnect:Disconnect()
			
			hv.Step3.Visible = false
			hv.Step3.AnswerBoard.Visible = false
			hv.StepSuccess.Visible = true
			hv.StepSuccess.Timer.Text = "This window will close in: 10"
			for i = 1, 10 do
				hv.StepSuccess.Timer.Text = "This window will close in: "..tostring(11-i)
				task.wait(1)
			end
			hv.StepSuccess.Visible = false
			verified = true
		end
	until verified == true
end

function pEvent(hit)
	if player == nil then
		player = hit
	end
end
script.PlayerEvent.Event:Connect(pEvent)

module.Startup = function()
	if dValues.InEvent.Value == true or sStorage.CoreStats.Status.Value == "Startup" then
		return nil
	end
	
	--[[for _,plr in pairs(game.Players:GetPlayers()) do
		if plr:IsA("Player") then
			SBA.AwardBadgeToPlayer(plr.UserId,00000) -- put startup badge id here once the badges get made
		end
	end]]
	
	regen.StoreCellInfo()
	
	annunciators.ToggleAnnunciator:Fire("Startup", true)
	-- Fast startup checks
	if startstatus.Step1.Text4.TextColor3 ~= Color3.new(0, 1, 0) then -- Step 1 incomplete
		game.Workspace.SL1Holder.SL1Extension.Enabled = true
		game.Workspace.SL2Holder.SL2Extension.Enabled = true
	end
	if startstatus.Step2.Step2Heading.TextColor3 ~= Color3.new(0, 1, 0) then
		-- Step 2 skips
		-- Calibrate all PLs
		local pl = game.Workspace.PLAimTerminals:GetChildren()
		for i = 1, #pl do
			if pl[i]:FindFirstChild("Screen") ~= nil then
				pl[i].Screen.SurfaceGui.Main.Visible = false
				pl[i].Screen.SurfaceGui.Handler.AutoCalibrate:Fire()
			end
		end
		-- Calibrate all SLs
		local sl = game.Workspace.SLAimTerminals:GetChildren()
		for i = 1, #sl do
			if sl[i]:FindFirstChild("Screen") ~= nil then
				sl[i].Screen.SurfaceGui.Main.Visible = false
				sl[i].Screen.SurfaceGui.Handler.AutoCalibrate:Fire()
			end
		end
		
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
				clone:SetPrimaryPartCFrame(fc["Slot"..tostring(i)].CellHitbox.CFrame)
				cellfolder.Fuel.Value = 100
				cellfolder.MaxFuel.Value = 100
				cellfolder.TempChange.Value = 1
			end
		end
		-- Lock all fuel cells
		fc = sStorage.FuelCells:GetChildren()
		for i = 1, #fc do
			if fc[i]:FindFirstChild("Active") ~= nil then
				fc[i].Active.Value = true
			end
		end
	end
	if startstatus.Step3.Text3.TextColor3 ~= Color3.new(0, 1, 0) then
		rStorage.StartFailFactors.DrainedShield.Value = math.max(0, 50 - sStorage.Liquids.Shield.Remaining.Value) -- Used later, calculates how much shield reserves were missing.
		if sStorage.Liquids.Shield.Remaining.Value < 50 then
			core.Shield.Color = Color3.fromRGB(148, 49, 0)
			local perc = sStorage.Liquids.Shield.Remaining.Value/50
			tween = TS:Create(core.Shield, TweenInfo.new(8, Enum.EasingStyle.Linear), {Transparency = 1 - perc})
			sStorage.Liquids.Shield.Remaining.Value = 0
		else
			core.Shield.Color = Color3.fromRGB(66, 107, 148)
			tween = TS:Create(core.Shield, TweenInfo.new(8, Enum.EasingStyle.Linear), {Transparency = 0})
			sStorage.Liquids.Shield.Remaining.Value = sStorage.Liquids.Shield.Remaining.Value - 50
		end
		tween:Play()
	end
	for i = 1, 3 do
		local ch = startstatus:FindFirstChild("Step"..tostring(i)):GetChildren()
		for i = 1, #ch do
			if ch[i].ClassName == "TextLabel" then
				ch[i].TextColor3 = Color3.new(0, 1, 0)
			end
		end
	end
	
	local c = statusboard:GetChildren()
	for i = 1, #c do
		if string.find(c[i].Name, "Screen") ~= nil then
			if c[i].Display.Offline.Visible == true then
				c[i].Display.Offline.Visible = false
				c[i].Display.OSReboot.Visible = true
				c[i].Display.OSReboot.StartSystem.Event:Fire()
			end
		end
		task.wait()
	end
	
	-- and also the button!
	if Controls.StartupInitiation.Button.ClickDetector.MaxActivationDistance > 0 then -- STILL ACTIVE
		Controls.StartupInitiation.Enabled.Value = false
		Controls.StartupInitiation.Button.Color = Color3.new(0, 0, 0)
	end
	if panel1.Step4.Visible == false then -- and the panel!
		panel1.Step1.Visible = false
		panel1.Step2.Visible = false
		panel1.Step3.Visible = false
		panel1.HumanVerification.Visible = false
		panel1.Loading.Visible = false
		panel1.Step4.Visible = true
	end
	
	-- And the lights!
	script.Parent.ChamberLightsManager.Enabled = true
	
	-- And now tween!
	panel1.End.Position = UDim2.new(1, 0, 0, 0)
	tween = TS:Create(panel1.Step4, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(-1, 0, 0, 0)})
	local tween2 = TS:Create(panel1.End, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {Position = UDim2.new(0, 0, 0, 0)})
	panel1.End.Visible = true
	tween:Play()
	tween2:Play()
	
	-- Checks end
	sStorage.CoreStats.Status.Value = "Starting"
	alarms.AlarmStart(Color3.new(1, 1, 0), Audio.Alarms:FindFirstChild("Startup Alarm").SoundId)
	lights.FlashLaserMode(Color3.new(1, 1, 0))
	rStorage.CutsceneManagement.StartCutscene:FireAllClients("Startup")
	-- Start music
	Music.PlaySong(Audio.Music.Startup["Like And Subscribe ~ Ignition"].SoundId, 1)
	
	sStorage.MiscValues.LaserAimFinalized.Value = true
	startstatus.Step3.Step3Heading.TextColor3 = Color3.new(0, 1, 0)
	startstatus.Step3.Text4.TextColor3 = Color3.new(0, 1, 0)
	
	local bpm = 170
	local beatlength = 60/bpm
	chimelength = Audio.LoudspeakerRoot.AnnouncementChime.TimeLength
	Announcements.AnnounceVoiceline("Startup", "StartupEngaged", "Attention, the Plasma Ball Reactor startup sequence has been engaged.", Color3.new(1, 1, 1), 7)
	task.wait(3.5)
	
	Announcements.Announce(nil, "This is your last chance to get out of the core chamber!", Color3.new(1, 0, 0), 2.7, false)
	task.wait(beatlength * 40 - 3.5 - chimelength)
	
	local failFolder = rStorage.StartFailFactors
	-- Failchance voiceline
	if sStorage.CoreStats.FailChance.Value == 100 then
		Announcements.AnnounceVoiceline("Startup", "GuaranteedFailureChance", "Oh-kay. We’re screwed. The startup has a 100% chance of overloading. What did you guys do back there? What were you thinking? Are we not gonna like… cancel it, or something??", Color3.new(1, 1, 1), 7, false)
	elseif sStorage.CoreStats.FailChance.Value >= 75 then
		Announcements.AnnounceVoiceline("Startup", "ExtremeFailureChance", "WHO LET THE REACTOR OPERATORS COOK!? We’re looking a 1 in 4 chance of SUCCESS! Stop the sequence!", Color3.new(1, 1, 1), 7, false)
	elseif sStorage.CoreStats.FailChance.Value >= 50 then
		Announcements.AnnounceVoiceline("Startup", "HighFailureChance", "This sequence is a COIN FLIP! I repeat, startup has at least 50% chance of failure! Where’s the cancel button!?", Color3.new(1, 1, 1), 7, false)
	elseif sStorage.CoreStats.FailChance.Value >= 25 then
		Announcements.AnnounceVoiceline("Startup", "PossibleFailureChance", "We’re looking at a 1 in 4 gamble or worse. Time to pray…", Color3.new(1, 1, 1), 7, false)
	elseif sStorage.CoreStats.FailChance.Value > 5 then
		-- Announcements.AnnounceVoiceline("Startup", "LowFailureChance", "The failure chance is low, but not minimal. We should still be fine!", Color3.new(1, 1, 1), 4, false)
		Announcements.Announce(nil, "The failure chance is low, but not minimal. We should still be fine!", Color3.new(1, 1, 1), 4, false)
	else
		Announcements.AnnounceVoiceline("Startup", "MinimalFailureChance", "The failure chance is 5%, the lowest possible. We should be fine!", Color3.new(1, 1, 1), 7, false)
	end
	
	local pls = game.Workspace.PowerLasers:GetChildren()
	for i = 1, #pls do -- Plays the charging sounds
		if pls[i]:FindFirstChild("SoundPart") ~= nil then
			pls[i].SoundPart.LaserWindup:Play()
			pls[i].ParticlesPart.Charge.Enabled = true
		end
	end
	local pllights = game.Workspace.PowerLasers.PLLights
	local lightsorder = {"2", "1", "4", "3", "6", "5", "8", "7"}
	for i, v in ipairs(lightsorder) do -- Switches on all PL lights
		local lightTween = TS:Create(pllights:FindFirstChild("PL"..v.."Light"), TweenInfo.new(0.3), {Color = Color3.new(1, 1, 1)})
		lightTween:Play()
		task.wait(beatlength * 2)
	end
	task.wait(beatlength * 14)
	sScriptService.FailChanceUpdater.Enabled = false
	task.wait(beatlength * 14)
	tween = TS:Create(sStorage.CoreStats.Temp, TweenInfo.new(beatlength * 16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Value = 2000})
	tween:Play()
	
	for i = 1, #pls do -- Fires all lasers
		if pls[i]:FindFirstChild("SoundPart") ~= nil then
			pls[i].SoundPart.LaserFire:Play()
			pls[i].ParticlesPart.Charge.Enabled = false
		end
	end
	local lasers = sStorage.LaserStats:GetChildren()
	for i = 1, #lasers do -- This will overload some lasers if you screw up
		if string.find(lasers[i].Name, "SL") ~= nil then
			if failFolder:FindFirstChild("SL"..tostring(string.sub(lasers[i].Name, -1)).."Shutdown").Value == true then
				lasers[i].Power.Value = 0
			else
				lasers[i].Power.Value = math.min(lasers[i].MaxPower.Value, 200)
			end
		end
		lasers[i].Power.Value = math.min(lasers[i].MaxPower.Value, 200)
	end
	
	tween = TS:Create(core.Inner, TweenInfo.new(0.2), {Transparency = 0})
	tween:Play()
	
	annunciators.ToggleAnnunciator:Fire("LasersOnline", true)
	
	core.Inner.Ignition:Play()
	core.Inner.CoreHum:Play()
	-- Enable ignition particles
	core.Inner.MainIgnition.Enabled = true
	core.InnerSmall:WaitForChild("Main").Enabled = true
	core.Inner.Ignite.Enabled = true
	
	core.Inner.PointLight.Enabled = true
	
	-- Shockwave
	local sw = core.Shockwave:Clone()
	sw.Transparency = 0
	sw.Parent = game.Workspace
	tween2 = TS:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(40, 40, 40), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
	tween2:Play()
	task.spawn(function()
		tween2.Completed:Wait()
		tween2:Destroy()
		sw:Destroy()
	end)
	
	tween = TS:Create(core.Inner.CoreHum, TweenInfo.new(7), {PlaybackSpeed = 3.7})
	tween:Play()
	
	if sStorage.CoreStats.FailChance.Value > 5 then -- Redirect to startup failure checks if any conditions are met
		task.spawn(function()
			Music.StopSong(1)
		end)
		local used = false
		if failFolder.LasersSabotaged.Value > 0 then
			used = true
			Announcements.AnnounceVoiceline("Startup", "PLLimitsDisabled", "The power laser limits were disabled! Who did that?", Color3.new(1, 0.5, 0.5), 7)
			annunciators.ToggleAnnunciator:Fire("LimiterError", true)
			task.wait(3)
		end
		if failFolder.DrainedShield.Value > 0 then
			if used == false then
				used = true
				Announcements.AnnounceVoiceline("Startup", "ShieldNotFormedCorrectly", "The shield wasn’t formed correctly!", Color3.new(1, 0.5, 0.5), 7)
				task.wait(2.05)
			else
				Announcements.AnnounceVoiceline("Startup", "AndShieldNotFormedCorrectly", "...and the shield wasn’t formed correctly!", Color3.new(1, 0.5, 0.5), 7, false)
				task.wait(2.25)
			end
		end
		if failFolder.SL1Shutdown.Value == true or failFolder.SL2Shutdown.Value == true then
			if used == false then
				used = true
				Announcements.AnnounceVoiceline("Startup", "StabLasersSabotaged", "The stabilization lasers were sabotaged!", Color3.new(1, 0.5, 0.5), 7)
				task.wait(2)
			else
				Announcements.AnnounceVoiceline("Startup", "AndStabLasersSabotaged", "...and the stabilization lasers were sabotaged!", Color3.new(1, 0.5, 0.5), 7, false)
				task.wait(2.5)
			end
		end
		if failFolder.EnrichedCells.Value > 0 then
			if used == false then
				used = true
				Announcements.AnnounceVoiceline("Startup", "UsedEnrichedFuelCells", "Someone used enriched fuel cells! Great.", Color3.new(1, 0.5, 0.5), 7)
				task.wait(2.65)
			else
				Announcements.AnnounceVoiceline("Startup", "AndUsedEnrichedFuelCells", "...and someone used enriched fuel cells! Great.", Color3.new(1, 0.5, 0.5), 7, false)
				task.wait(2.75)
			end
		end
		if game.Workspace.flan.Convinced.Value == true then
			if used == false then
				used = true
				Announcements.AnnounceVoiceline("Startup", "KyuudCoreShield", "A… vampire with… crystal wings just… how do I pronounce this?", Color3.new(1, 0.5, 0.5), 7)
				task.wait(4.9)
			else
				Announcements.AnnounceVoiceline("Startup", "AndKyuudCoreShield", "...and a… vampire with… crystal wings just… how do I pronounce this?", Color3.new(1, 0.5, 0.5), 7, false)
				task.wait(6)
			end
			Announcements.Announce(nil, "It's pronounced 'Kyuu'd', or you can just say 'cued'.", Color3.new(0.7, 0.6, 0), 5, false)
			task.wait(2.5)
			Announcements.Announce(nil, "…kyuu’d the core shield!", Color3.new(1, 0.5, 0.5), 2.5, false)
			task.wait(3)
		end
		-- Eggman has not been implemented.
		Announcements.AnnounceVoiceline("Startup", "ResolvingIssues", "We’re trying to resolve the issues right now… please wait…", Color3.new(1, 1, 1), 7, false)
		task.wait(10)
		if sStorage.CoreStats.FailRNGNumber.Value/100 <= sStorage.CoreStats.FailChance.Value then
			module.StartupFailure()
		else
			Announcements.AnnounceVoiceline("Startup", "FailureAverted", "...that actually worked? Reactor online!", Color3.new(1, 1, 1), 7, false)
			for i = 1, #lasers do -- This will normalize the lasers
				lasers[i].Power.Value = 60
			end
			sStorage.MiscValues.LaserAimFinalized.Value = false
			sStorage.FuelCells.Finalized.Value = false
			sStorage.CoreStats.CoreOnline.Value = true
			sStorage.CoreStats.RateChangers.Power.Value = 2
			lights.MainLaserMode(Color3.new(1, 1, 1))
			-- Disable ignition particles
			core.Inner.MainIgnition.Enabled = false
			core.Inner.Ignite.Enabled = false
			
			tween = TS:Create(core.Inner.CoreHum, TweenInfo.new(7), {PlaybackSpeed = 1})
			tween:Play()
			alarms.StopAlarms()
		end
	else -- 5% fail chance
		if sStorage.CoreStats.FailRNGNumber.Value/100 <= sStorage.CoreStats.FailChance.Value then
			module.StartupFailure()
		else
			task.wait(beatlength * 4)
			for i = 1, #lasers do -- This will normalize the lasers
				lasers[i].Power.Value = 60
			end
			-- Disable ignition particles
			core.Inner.MainIgnition.Enabled = false
			core.Inner.Ignite.Enabled = false
			task.wait(beatlength * 12)
			sStorage.MiscValues.LaserAimFinalized.Value = false
			sStorage.FuelCells.Finalized.Value = false
			sStorage.CoreStats.CoreOnline.Value = true
			sStorage.CoreStats.RateChangers.Power.Value = 2
			lights.MainLaserMode(Color3.new(1, 1, 1))
			
			tween = TS:Create(core.Inner.CoreHum, TweenInfo.new(7), {PlaybackSpeed = 1})
			tween:Play()
			alarms.StopAlarms()
			annunciators.ToggleAnnunciator:Fire("Startup", false)
		end
	end
	if sStorage.CoreStats.CoreOnline.Value == true then
		logs.Reboot()
		annunciators.ToggleAnnunciator:Fire("Startup", false)
		annunciators.ToggleAnnunciator:Fire("ReactorOnline", true)
	end
end

module.StartupFailure = function(fast)
	-- Prechecks
	if dValues.InEvent.Value == true then
		return nil
	end
	dValues.InEvent.Value = true
	regen.ForceStartCore()
	
	local bpm = nil
	local beatlength = nil -- The length of ONE beat
	local altTrack = (sStorage.CoreStats.FailChance.Value == 100)
	if sStorage.CoreStats.FailChance.Value == 100 then
		-- Minute To Win It (double time)
		bpm = 280
	else
		-- Your Precious Badges
		bpm = 225
		Music.PlaySong(game.Workspace.Audio.Music.Events:FindFirstChild("Your Precious Badges").SoundId, 1, nil, "Your Precious Moon, Cupcakes [SeanH]")
		if fast == true then
			Music.ChangePosition(60/225 * 80, 0)
		end
	end
	beatlength = 60/bpm
	
	local eventActive = false
	local mTarget = 0
	local target = 0
	
	local function syncWaitShockwave(duration)
		mTarget += duration
		repeat
			task.wait()
		until (rStorage.ServerMusic.Music.TimePosition >= mTarget or not rStorage.ServerMusic.Music.IsPlaying) and rStorage.ServerMusic.Music.SoundId == game.Workspace.Audio.Music.Events:FindFirstChild("Your Precious Badges").SoundId
	end
	local function syncWait(duration)
		target += duration
		repeat
			task.wait()
		until (rStorage.ServerMusic.Music.TimePosition >= target or not rStorage.ServerMusic.Music.IsPlaying) and rStorage.ServerMusic.Music.SoundId == game.Workspace.Audio.Music.Events:FindFirstChild("Your Precious Badges").SoundId
	end
	
	-- Failchance voiceline
	if sStorage.CoreStats.FailChance.Value == 100 then
		Announcements.AnnounceVoiceline("Startup", "FailedGuaranteedChance", "Well, what did we expect? Get the panels and don’t screw this up.", Color3.new(1, 1, 1), 4, false)
		Announcements.Announce(nil, "Still, WHY DID YOU START UP THE CORE?", Color3.new(1, 1, 1), 4, false)
	elseif sStorage.CoreStats.FailChance.Value >= 50 then
		Announcements.AnnounceVoiceline("Startup", "FailedHighChance", "Okay, you shot yourself in the foot with this one!", Color3.new(1, 1, 1), 4, false)
		Announcements.Announce(nil, "We’ll have much less time than usual, get to the panels and I’ll activate them shortly!", Color3.new(1, 1, 1), 4, false)
	elseif sStorage.CoreStats.FailChance.Value > 5 then
		Announcements.AnnounceVoiceline("Startup", "FailedLowChance", "We were unable to resolve any of the issues!", Color3.new(1, 1, 1), 4, false)
		Announcements.Announce(nil, " Emergency panels will be active shortly, good luck with this one!", Color3.new(1, 1, 1), 4, false)
	else
		Announcements.AnnounceVoiceline("Startup", "FailedMinimalChance", "WHAT!? All reactor operators, the core didn’t start up properly!", Color3.new(1, 1, 1), 4, false)
		Announcements.Announce(nil, "Get to the panels as soon as possible, we’re estimating how much time you have…", Color3.new(1, 1, 1), 4, false)
	end
	
	local function normalChart() -- The normal shockwave chart (<100% chance of fail)
		syncWaitShockwave(beatlength * 96) -- Init. sync
		
		-- Countdown start
		syncWaitShockwave(beatlength * 6)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 10)
		-- Second repetition of entire starting part (64 beats)
		CoreEvents.Shockwave:Fire(beatlength * 4, 2, 2, mTarget)
		syncWaitShockwave(beatlength * 9)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 7)
		for i = 1, 2 do
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 5)
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 11)
		end
		
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 5)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 7)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 2, mTarget)
		syncWaitShockwave(beatlength * 4)
		
		-- Calms down for a bit (call and response)
		syncWaitShockwave(beatlength * 64)
		
		-- mogolovonio
		for i = 1, 3 do
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 12)
			CoreEvents.Shockwave:Fire(beatlength * 4, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 20)
		end
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 12)
		CoreEvents.Shockwave:Fire(beatlength * 4, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		
		CoreEvents.Shockwave:Fire(beatlength * 3, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 4)
		
		-- Another repeat of main melody
		syncWaitShockwave(beatlength * 6)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 16)
		CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
		syncWaitShockwave(beatlength * 9)
		
		-- alarm shockwave sync
		for i = 1, 8 do
			CoreEvents.Shockwave:Fire(beatlength * 2, 2, 1, mTarget)
			syncWaitShockwave(beatlength * 8)
		end
		syncWaitShockwave(beatlength)
		
		-- final call and response
		syncWaitShockwave(beatlength * 64)
	end
	
	-- Prechecks
	dValues.Timer.Value = 0
	dValues.ShutdownWindow.Value = 0
	dValues.LockdownWindow.Value = 0
	dValues.TotalTime.Value = 0
	dValues.TotalShutTime.Value = 0
	panels:Reset()
	panels:ToggleMarkers(true)
	sScriptService.Timer.Enabled = true
	
	-- Actual main events (VFX, etc).
	-- Use beatlength for the length of one beat.
	-- Use dValues for rStorage.DisasterValues
	sStorage.CoreStats.Status.Value = "Overload"
	annunciators.ToggleAnnunciator:Fire("Startup", false)
	annunciators.ToggleAnnunciator:Fire("IntegrityLoss", true)
	-- Start shake effect
	local shakeController = shake.new()
	shakeController:SetValue(0.05, 0.1, 4, 2)
	shakeController:Start()

	local soundTween = TS:Create(core.Inner.CoreHum, TweenInfo.new(7), {PlaybackSpeed = 7.3})
	soundTween:Play()
	alarms.AlarmStart(Color3.new(1, 0.5, 0), Audio.Alarms:FindFirstChild("Audio/Emergency Alert 9").SoundId, 2, 1.5)
	lights.FlashStop()
	
	dValues.PhaseName.Value = "Pre-Overload"
	dValues.Subtitle.Value = "Prep all emergency systems"
	dValues.TempThreshold.Value = 6500
	sStorage.CoreStats.StatusColor0.Value = Color3.new(1, 0.333333, 0)
	sStorage.CoreStats.StatusColor1.Value = Color3.new(0.6, 0.470588, 0)
	-- Enable ignition particles
	core.Inner.MainIgnition.Enabled = false
	core.Inner.Ignite.Enabled = true
	core.CenterParticles.Warm.Enabled = true
	
	local tempTween = nil
	tempTween = TS:Create(sStorage.CoreStats.Temp, TweenInfo.new(beatlength * 96, Enum.EasingStyle.Linear), {Value = 3500})
	tempTween:Play()
	if fast ~= true then
		syncWait(beatlength * 64)
		soundTween:Destroy()
		soundTween = TS:Create(core.Inner.CoreHum, TweenInfo.new(beatlength * 24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {PlaybackSpeed = 10.4})
		soundTween:Play()
		shakeController:SetValue(0.05, 0.2, 10, 0.3)
		syncWait(beatlength * 16)
	else
		syncWait(beatlength * 80)
	end
	
	-- Fast start point
	shakeController:SetValue(0.1, 0.5, 50, 0)
	syncWait(beatlength * 7)
	soundTween:Destroy()
	
	rStorage.Events.GrayCount:FireAllClients(4, Color3.new(1, 1, 0), nil, 4, beatlength * 2, -1, beatlength - 0.2)
	syncWait(beatlength)
	
	-- Kill lights and screens
	core.Inner.CoreHum:Stop()
	lights.KillLights()
	screens:ChangeMode("")
	core.Inner["Plasma Gun Fire"]:Play()
	shakeController:Stop()
	core.CenterParticles.Center.Charge.Enabled = true
	core.CenterParticles.Center.ChargeInner.Enabled = true
	core.Inner.Ignite.Enabled = false
	
	syncWait(beatlength * 7)
	rStorage.Events.GrayCount:FireAllClients("START", Color3.new(0, 1, 0), "rbxassetid://92046468094080", 1, beatlength * 2, 0, beatlength - 0.2)
	
	syncWait(beatlength)
	lights.RestoreLights(Color3.new(1, 1, 0))
	
	-- Countdown starts at beat drop
	-- Beat #96 for YPB, #64 for MTWI
	-- Set stats
	sStorage.CoreStats.Temp.Value = 3500
	dValues.FreeRewinds.Value = false
	dValues.PhaseName.Value = "Phase 1"
	dValues.Subtitle.Value = ""
	annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", true)
	annunciators.ToggleAnnunciator:Fire("IntegrityLoss", true)
	annunciators.ToggleAnnunciator:Fire("ShieldFailed", true)
	annunciators.ToggleAnnunciator:Fire("Meltdown", true)
	annunciators.ToggleAnnunciator:Fire("Overheat", true)
	annunciators.ToggleAnnunciator:Fire("ReactorCritical", true)

	-- Begin tracking
	screens:ChangeMode("Emergency", "Phase1")
	dTracker:StartTracking("StartupFailure")
	shutdown.StartTrackingCycle()
	panels:Activate()
	
	--[[ Dynamic timer (disabled for now)
	if sStorage.CoreStats.FailChance.Value == 100 then
		dValues.TotalTime.Value = 120 -- 2:00.00
	elseif sStorage.CoreStats.FailChance.Value > 75 then
		dValues.TotalTime.Value = 140 -- 2:20.00
	elseif sStorage.CoreStats.FailChance.Value > 50 then
		dValues.TotalTime.Value = 150 -- 2:30.00
	elseif sStorage.CoreStats.FailChance.Value > 25 then
		dValues.TotalTime.Value = 160 -- 2:40.00
	elseif sStorage.CoreStats.FailChance.Value > 5 then
		dValues.TotalTime.Value = 170 -- 2:50.00
	else
		dValues.TotalTime.Value = 179.2 -- 2:59.20
	end
	]]
	dValues.TotalTime.Value = 179.2 -- 2:59.20
	dValues.TotalShutTime.Value = dValues.TotalTime.Value - 10
	dValues.Timer.Value = dValues.TotalTime.Value
	dValues.LockdownWindow.Value = dValues.TotalTime.Value - 10
	dValues.ShutdownWindow.Value = dValues.TotalTime.Value - 10
	dValues.ShutdownPanels.Value = 4
	dValues.EscapePanels.Value = 6
	sStorage.CoreStats.StatusColor0.Value = Color3.new(1, 0, 0)
	sStorage.CoreStats.StatusColor1.Value = Color3.new(0.333333, 0, 0)
	
	eventActive = true
	
	local function normalEffects()
		tempTween:Pause()
		tempTween:Destroy()
		tempTween = TS:Create(sStorage.CoreStats.Temp, TweenInfo.new(dValues.TotalTime.Value - 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Value = 6500})
		tempTween:Play()
		soundTween = TS:Create(core.Inner.CoreHum, TweenInfo.new(dValues.TotalTime.Value - 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {PlaybackSpeed = 12})
		soundTween:Play() -- Lasts until end

		alarms.AlarmStart(Color3.new(1, 0, 0), Audio.Alarms:FindFirstChild("Audio/Emergency Alert 9").SoundId, 2, 1.5)

		-- Shield destroyed; integrity tweened
		local sw = core.Shockwave:Clone()
		sw.Transparency = 0
		sw.Parent = game.Workspace
		local tweenSw = TS:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(200, 200, 200), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
		tweenSw:Play()
		task.spawn(function()
			task.wait(1.5)
			tweenSw:Destroy()
			sw:Destroy()
		end)

		local tween = TS:Create(sStorage.CoreStats.Integrity, TweenInfo.new(0.75), {Value = 0})
		local tween2 = TS:Create(core.Shield, TweenInfo.new(0.75), {Transparency = core.Shield.Transparency * 0.5})
		tween:Play()
		tween2:Play()
		local tween3 = TS:Create(game.Lighting,
			TweenInfo.new(beatlength * 2),
			{Ambient = Color3.fromRGB(63, 63, 63), Brightness = 1}
		)
		local act = game:GetService("Players"):GetChildren()
		for i = 1, #act do
			if act[i].Character == nil then
				continue
			end
			if (act[i].Character:FindFirstChild("CharacterHandler") and act[i].Character.CharacterHandler:FindFirstChild("EffectsManager")) == nil then
				continue
			end
			-- You get 1 intensity of Flashbang for every 250 studs you are near the core.
			local pos = (act[i].Character.PrimaryPart.Position - core.PrimaryPart.Position).Magnitude
			if pos >= 1000 then
				continue
			end
			act[i].Character.CharacterHandler.EffectsManager.Inflict:Fire("Flashbang", math.ceil((1000 - pos)/250), beatlength * 4)
		end

		lights.MainLaserMode(Color3.new(1, 0, 0))
		shakeController:SetValue(0.05, 0.1, 2, 0.05)
		shakeController:Start()
		
		hazards:ToggleGroup("Window", true)
		hazards:ToggleGroup("ERoute3", true)
		hazards:ToggleGroup("CR", true)
		hazards:ToggleGroup("Server", true)
		hazards:ToggleGroup("CHallway3", true)
		hazards:ToggleGroup("SHallway3", true)
		hazards:ToggleGroup("BH", true)
		hazards:ToggleAllOfClass("Generic", true)
		hazards:ToggleAllOfClass("Special", true)
		core.Inner.Explosion:Play()
		core.Inner["Average Core Shockwave"]:Play()
		core.Inner.CoreHum.PlaybackSpeed = 7.3
		core.Inner.CoreHum:Play()
		core.CenterParticles.Center.Charge.Enabled = false
		core.CenterParticles.Center.ChargeInner.Enabled = false
		core.Inner.Critical.Enabled = true
		core.CenterParticles.Stars.Enabled = true
		syncWait(beatlength * 2)
		soundTween:Destroy()
		tween:Destroy()
		tween2:Destroy()
		tween3:Destroy()
		core.CenterParticles.Stars.Enabled = false
		syncWait(beatlength * 14)
		hazards:ToggleGroup("FuelLab", true)
		hazards:ToggleGroup("RSector", true)
		syncWait(beatlength * 8)
		hazards:ToggleGroup("Storage", true)
		syncWait(beatlength * 8)
		-- Second repetition of main motif (todo: add more effects)
		hazards:ToggleGroup("LiquidTanks", true)
		syncWait(beatlength * 32)

		-- Third rep (todo: add more effects)
		hazards:ToggleGroup("CafeAnnex", true)
		syncWait(beatlength * 32)

		-- Fourth rep (todo: add more effects)
		hazards:ToggleGroup("MaintenanceExit2", true)
		core.Shield.Transparency = 1
		syncWait(beatlength * 32)

		-- Call and response section
		local sInteg1 = TS:Create(sStorage.LaserStats.SL1.Integrity, TweenInfo.new(64 * beatlength, Enum.EasingStyle.Linear), {Value = 60})
		local sInteg2 = TS:Create(sStorage.LaserStats.SL2.Integrity, TweenInfo.new(64 * beatlength, Enum.EasingStyle.Linear), {Value = 60})
		sInteg1:Play()
		sInteg2:Play()
		sStorage.LaserStats.SL1.Power.Value = 200
		sStorage.LaserStats.SL2.Power.Value = 200
		game.Workspace.StabilizationLasers.SL1.ParticlePart.LaserFire:Play()
		game.Workspace.StabilizationLasers.SL2.ParticlePart.LaserFire:Play()
		shakeController:SetValue(0.1, 0.1, 8, 2)
		-- Shield attempting to reform
		local sw = core.Shockwave:Clone()
		sw.Transparency = 0
		sw.Parent = game.Workspace
		local tweenSw = TS:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(150, 150, 150), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
		tweenSw:Play()
		task.spawn(function()
			task.wait(1.5)
			tweenSw:Destroy()
			sw:Destroy()
		end)

		syncWait(beatlength * 32)
		shakeController:SetValue(0.3, 0.3, 20, beatlength * 32)
		syncWait(beatlength * 32)
		-- Calm Megalovania
		-- Stabilization lasers overheat, shield bye bye
		lights.KillLights()
		sStorage.LaserStats.SL1.Power.Value = 0
		sStorage.LaserStats.SL2.Power.Value = 0
		workspace.StabilizationLasers.SL1.FirePart.ParticleEmitter.Enabled = true
		workspace.StabilizationLasers.SL2.FirePart.ParticleEmitter.Enabled = true
		hazards:ToggleGroup("Elevator3", true)
		hazards:ToggleGroup("ERoute2", true)

		core.Inner.Explosion:Play()
		core.Inner["Average Core Shockwave"]:Play()
		core.CenterParticles.SunThing.Enabled = true
		core.CenterParticles.Stars.Enabled = true
		core.CenterParticles.Hot.Enabled = true

		core.Shield.Transparency = 1
		local act = game:GetService("Players"):GetChildren()
		for i = 1, #act do
			if act[i].Character == nil then
				continue
			end
			if (act[i].Character:FindFirstChild("CharacterHandler") and act[i].Character.CharacterHandler:FindFirstChild("EffectsManager")) == nil then
				continue
			end
			-- You get 1 intensity of Flashbang for every 300 studs you are near the core.
			local pos = (act[i].Character.PrimaryPart.Position - core.PrimaryPart.Position).Magnitude
			if pos >= 1200 then
				continue
			end
			act[i].Character.CharacterHandler.EffectsManager.Inflict:Fire("Flashbang", math.ceil((1200 - pos)/300), beatlength * 16)
		end
		shakeController:SetValue(1.5, 1.5, 0.2, 2)

		syncWait(beatlength * 8)
		core.CenterParticles.Stars.Enabled = false
		syncWait(beatlength * 51)
		local pls = game.Workspace.PowerLasers
		for i = 1, 8 do -- Plays the charging sounds
			if pls["PL"..tostring(i)]:FindFirstChild("SoundPart") ~= nil then
				pls["PL"..tostring(i)].SoundPart.PLOverload:Play()
			end
			if sStorage.LaserStats:FindFirstChild("PL"..tostring(i)) then
				sStorage.LaserStats["PL"..tostring(i)].Power.Value = 0
			end
			if i < 6 then
				syncWait(beatlength)
			elseif i == 6 then
				game.Workspace.MLBottom.SoundPart.LaserFire:Play()
				game.Workspace.MLTop.SoundPart.LaserFire:Play()
			end
		end
		sStorage.CoreStats.RateChangers.Power.Value = 5
		syncWait(beatlength * 64)

		-- Back to full speed
		sStorage.CoreStats.RateChangers.Power.Value = 0
		hazards:ToggleAllOfClass("BlastDoor", true) -- Re-close any doors that were shot down
		dValues.PhaseName.Value = "Phase 2"
		sStorage.CoreStats.StatusColor0.Value = Color3.new(0.5, 0, 0)
		sStorage.CoreStats.StatusColor1.Value = Color3.new(0.166666, 0, 0)
		lights.RestoreLights(Color3.new(1, 0, 0))
		shakeController:SetValue(0.05, 0.05, 2, 2)
		syncWait(beatlength * 128)

		-- Last calmer section, repeat of first call and response
		hazards:ToggleAllOfClass("BrokenPipe", true)
		hazards:ToggleAllOfClass("BrokenFloor", true)
		shakeController:SetValue(0.2, 0.2, 12, 2)
		
		sInteg1:Destroy()
		sInteg2:Destroy()
		sInteg1 = TS:Create(sStorage.LaserStats.SL1.Integrity, TweenInfo.new(64 * beatlength, Enum.EasingStyle.Linear), {Value = 20})
		sInteg2 = TS:Create(sStorage.LaserStats.SL2.Integrity, TweenInfo.new(64 * beatlength, Enum.EasingStyle.Linear), {Value = 20})
		sInteg1:Play()
		sInteg2:Play()
		sStorage.LaserStats.SL1.Power.Value = 200
		sStorage.LaserStats.SL2.Power.Value = 200
		sStorage.CoreStats.RateChangers.Power.Value = 5
		core.Inner["Average Core Shockwave"]:Play()

		local sw = core.Shockwave:Clone()
		sw.Transparency = 0
		sw.Parent = game.Workspace
		local tweenSw = TS:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(150, 150, 150), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
		tweenSw:Play()
		task.spawn(function()
			task.wait(1.5)
			tweenSw:Destroy()
			sw:Destroy()
		end)

		lights.KillLights()
		tween2 = TS:Create(core.Shield, TweenInfo.new(beatlength * 16), {Transparency = 0, Color = Color3.fromRGB(85, 255, 255)})
		tween2:Play()
		syncWait(beatlength * 32)

		shakeController:SetValue(0.3, 0.3, 30, beatlength * 32)
		tween2:Destroy()
		tween2 = TS:Create(core.Shield, TweenInfo.new(beatlength * 31), {Transparency = 0.5, Color = Color3.fromRGB(255, 0, 0)})
		tween2:Play()
		syncWait(beatlength * 32)
		tween2:Destroy()

		-- Cupcakes
		shakeController:SetValue(0.15, 0.15, 10, 0.5)
		core.Inner.Explosion:Play()
		core.CenterParticles.Stars.Enabled = true
		core.Inner.Ignite.Enabled = false
		core.Inner.Leaking.Enabled = true
		core.Inner.MainIgnition.Enabled = true
		core.CenterParticles.Center.Charge.Enabled = true
		core.CenterParticles.Center.ChargeInner.Enabled = true

		sInteg1:Destroy()
		sInteg2:Destroy()
		sStorage.LaserStats.SL1.Power.Value = 0
		sStorage.LaserStats.SL2.Power.Value = 0
		sStorage.LaserStats.SL1.Integrity.Value = 0
		sStorage.LaserStats.SL2.Integrity.Value = 0
		sStorage.CoreStats.RateChangers.Power.Value = 0
		workspace.StabilizationLasers.SL1.FirePart.ParticleEmitter.Enabled = false
		workspace.StabilizationLasers.SL2.FirePart.ParticleEmitter.Enabled = false
		workspace.StabilizationLasers.SL1.Anchored.Value = false
		workspace.StabilizationLasers.SL2.Anchored.Value = false
		core.Shield.Transparency = 1
		local sw = core.Shockwave:Clone()
		sw.Transparency = 0
		sw.Parent = game.Workspace
		local tweenSw = TS:Create(sw, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(150, 150, 150), Orientation = Vector3.new(180, -180, 180), Transparency = 1})
		tweenSw:Play()
		task.spawn(function()
			task.wait(1.5)
			tweenSw:Destroy()
			sw:Destroy()
		end)
		local act = game:GetService("Players"):GetChildren()
		for i = 1, #act do
			if act[i].Character == nil then
				continue
			end
			if (act[i].Character:FindFirstChild("CharacterHandler") and act[i].Character.CharacterHandler:FindFirstChild("EffectsManager")) == nil then
				continue
			end
			-- You get 1 intensity of Flashbang for every 300 studs you are near the core.
			local pos = (act[i].Character.PrimaryPart.Position - core.PrimaryPart.Position).Magnitude
			if pos >= 1200 then
				continue
			end
			act[i].Character.CharacterHandler.EffectsManager.Inflict:Fire("Flashbang", math.ceil((1200 - pos)/300), beatlength * 16)
		end

		-- 128 + 32 = 160 beats until end
		lights.MainLaserMode(Color3.new(0, 0, 0))
		dValues.PhaseName.Value = "Phase 3"
		sStorage.CoreStats.StatusColor0.Value = Color3.new(1, 0, 1)
		sStorage.CoreStats.StatusColor1.Value = Color3.new(0.333333, 0, 0.333333)
		lights.RestoreLights(Color3.new(1, 0, 1))
		alarms.AlarmStart(Color3.new(1, 0, 1), game.Workspace.Audio.Alarms["Fire Alarm"].SoundId, 1, 0.8)
		syncWait(beatlength * 32)
		hazards:ToggleGroup("", true)
		
		syncWait((beatlength * 128) - 20.2) -- Wait until 20.2 seconds left
		
		--core.Inner.PointLight = true
		--TS:Create(core.Inner.PointLight, TweenInfo.new(20, Enum.EasingStyle.Linear), {Range = 120, Brightness = 40}):Play()
		screens:ChangeMode("")
		rStorage.Events.GrayCount:FireAllClients(20, Color3.new(1, 1, 0), nil, 10, 1, -1, 0)

		syncWait(10) -- Wait until 10.2 seconds left
		
		Announcements.AnnounceVoiceline("Startup", "ShutdownExpired", "10 seconds!", Color3.new(1, 0, 0), 1, false)
		
		rStorage.Events.GrayCount:FireAllClients(10, Color3.new(1, 0, 0), nil, 11, 1, -1, 0)
		syncWait(0.2) -- At this point there are 10 seconds left
		tempTween:Destroy()
		tempTween = TS:Create(sStorage.CoreStats.Temp, TweenInfo.new(10, Enum.EasingStyle.Quad), {Value = 120000})
		tempTween:Play()
		soundTween = TS:Create(core.Inner.CoreHum, TweenInfo.new(10, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {PlaybackSpeed = 30})
		soundTween:Play()
		panels:Deactivate(true)
		annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", false)
		annunciators.ToggleAnnunciator:Fire("ItsJoever", true)
		annunciators.ToggleAnnunciator:Fire("HyperloopsDeparting", true)
		annunciators.ToggleAnnunciator:Fire("EscapesImpossible", true)
		screens:ChangeMode("Final")
		shakeController:SetValue(0.1, 1.5, 10, 10)
		syncWait(0.8)
		Announcements.Announce(nil, "Well...you guys are probably screwed.", Color3.new(1, 1, 1), 2, false)

		syncWait(10 - (beatlength * 32)) -- Wait until 32 beats left

		-- Finale
		lights.KillLights()
	end
	-- Start the effects and the shockwave charts.
	-- This weird format is because we had a scrapped variant for this disaster.
	local effectsRoutine = task.spawn(normalChart)
	local shockwaveRoutine = task.spawn(normalEffects)
	local explosionRoutine = function()
		-- KABOOM
		rStorage.CutsceneManagement.StartCutscene:FireAllClients("Explosion")
		core.Inner.CoreHum:Stop()
		core.Inner.FinalExplosion:Play()
		core.Inner.Scream:Play()
		core.Inner.Explosion:Play()
		dTracker:End(nil, {
			Failed = true
		})
		tempTween:Destroy()
		soundTween:Destroy()
		alarms.StopAlarms()

		for i, particle in ipairs(core:GetDescendants()) do
			if particle:IsA("ParticleEmitter") then
				particle.Enabled = false
			end
		end

		shakeController:SetValue(10, 100, 100, 0.5)
		task.wait(3)
		shakeController:SetValue(0, 0, 0, 3)
		task.wait(3)
		shakeController:Stop()
		dValues.InEvent.Value = false
	end
	
	repeat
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
	
	-- Show endings and results
	regen.Regenerate()
	shakeController:Stop()
	shakeController:Remove()
	local act = game:GetService("Players"):GetChildren()
	for i = 1, #act do
		local result = dTracker:FetchResult(act[i])
		if result then -- there is something to show
			rStorage.Events.Disasters.ShowEnding:FireClient(act[i], "StartupFailure")
			rStorage.Events.Disasters.ShowResults:FireClient(act[i], result)
		else
			print("No result for "..tostring(act[i]))
		end
	end
end

function module:InstantBigBooms()
	dValues.InEvent.Value = true
	dTracker:StartTracking("StartupFailure")
	dValues.FreeRewinds.Value = false
	dValues.PhaseName.Value = "Phase 1"
	dValues.Subtitle.Value = ""
	dValues.TotalTime.Value = 5
	dValues.TotalShutTime.Value = 0
	dValues.Timer.Value = dValues.TotalTime.Value
	dValues.LockdownWindow.Value = 0
	dValues.ShutdownWindow.Value = 0
	dValues.ShutdownPanels.Value = 4
	dValues.EscapePanels.Value = 6
	sStorage.CoreStats.StatusColor0.Value = Color3.new(1, 0, 0)
	sStorage.CoreStats.StatusColor1.Value = Color3.new(0.333333, 0, 0)
	repeat
		task.wait()
	until dValues.Timer.Value <= 0
	-- KABOOM
	rStorage.CutsceneManagement.StartCutscene:FireAllClients("Explosion")
	dTracker:End()
	task.wait(6)
	
	-- Show endings and results
	regen.Regenerate()
	local act = game:GetService("Players"):GetChildren()
	for i = 1, #act do
		local result = dTracker:FetchResult(act[i])
		if result then -- there is something to show
			rStorage.Events.Disasters.ShowEnding:FireClient(act[i], "StartupFailure")
			rStorage.Events.Disasters.ShowResults:FireClient(act[i], result)
		else
			print("No result for "..tostring(act[i]))
		end
	end
end

function module.PreAlphaTrailer()
	-- Prechecks
	if dValues.InEvent.Value == true then
		return nil
	end
	dValues.InEvent.Value = true
	
	alarms.AlarmStart(Color3.new(1, 0, 0), Audio.Alarms:FindFirstChild("Audio/Emergency Alert 9").SoundId, 2, 1.5)
	lights.MainLaserMode(Color3.new(1, 0, 0))
	lights.RestoreLights(Color3.new(1, 0, 0))
	
	annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", true)
	annunciators.ToggleAnnunciator:Fire("IntegrityLoss", true)
	annunciators.ToggleAnnunciator:Fire("ShieldFailed", true)
	annunciators.ToggleAnnunciator:Fire("Meltdown", true)
	annunciators.ToggleAnnunciator:Fire("Overheat", true)
	annunciators.ToggleAnnunciator:Fire("ReactorCritical", true)

	-- Begin tracking
	screens:ChangeMode("Emergency", "Phase1")
	shutdown.StartTrackingCycle()
	panels:Activate()
	
	dValues.TotalTime.Value = 92
	dValues.TotalShutTime.Value = dValues.TotalTime.Value - 10
	dValues.Timer.Value = dValues.TotalTime.Value
	dValues.LockdownWindow.Value = dValues.TotalTime.Value - 10
	dValues.ShutdownWindow.Value = dValues.TotalTime.Value - 10
	dValues.ShutdownPanels.Value = 4
	dValues.EscapePanels.Value = 6
	sStorage.CoreStats.StatusColor0.Value = Color3.new(0.5, 0, 0)
	sStorage.CoreStats.StatusColor1.Value = Color3.new(0.166666, 0, 0)
	
	task.wait(1)
	rStorage.CutsceneManagement.StartCutscene:FireAllClients("PreAlphaTrailer")
	
	task.wait(45)
	dValues.InEvent.Value = false
	regen.Regenerate()
end

function onEvent(name, fast) -- Force an event
	if name == "StartupFailure" then
		module.StartupFailure(fast)
	end
end
CoreEvents.ForceDisaster.Event:Connect(onEvent)

return module