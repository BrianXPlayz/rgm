local plr = game:GetService("Players").LocalPlayer
local pGui = plr.PlayerGui

local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
const runService = game:GetService("RunService")
local Controller = require(game.Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
local camera = game.Workspace.CurrentCamera
local gui = script.Parent.Parent

repeat
	camera = game.Workspace.CurrentCamera
until camera ~= nil -- Sets the camera

local plr = game:GetService("Players").LocalPlayer
local facility = plr.Facility.Value
local camValues = script.CameraTweens

local fadeIn = ts:Create(gui.Fade, TweenInfo.new(0.5), {BackgroundTransparency = 0})
local fadeOutShort = ts:Create(gui.Fade, TweenInfo.new(0.5), {BackgroundTransparency = 1})

local barsOut = {
	ts:Create(gui.TopBar, TweenInfo.new(0.3), {AnchorPoint = Vector2.new(0, 1)}),
	ts:Create(gui.BottomBar, TweenInfo.new(0.3), {AnchorPoint = Vector2.new(0, 0)}),
}

-- Read the Cutscene Tutorial in CutsceneManagement.Cutscenes for help.
local startTime = os.clock()
local target = 0
function syncWait(timer)
	target += timer
	repeat
		task.wait()
	until os.clock() - startTime >= target
end

local flag = false
function onProps(f)
	flag = f
end
script.SetParams.Event:Connect(onProps)
script.Initialized.Value = true

local subthreads = {}
function cleanup()
	Controller:Enable(true)
	fadeOutShort:Play()
	gui.BottomBar.Visible = false
	gui.TopBar.Visible = false
	for _, tween in pairs(barsOut) do
		tween:Cancel()
	end
	for _, thread in pairs(subthreads) do
		task.cancel(thread)
	end
	gui.TopBar.AnchorPoint = Vector2.new(0, 0)
	gui.BottomBar.AnchorPoint = Vector2.new(0, 1)
	plr:Move(vector.zero)
	task.wait(0.1)
	script:Destroy()
end

-- Actual cutscene
local function orbitTween(tInfo, values)
	--[[
	Camera takes the CFrame of "focus"
	Transforms it by CamX, CamY, CamZ, and then backs up by Radius
	]]
	local tweens = {}
	for key, info in pairs(values) do
		tweens[key] = ts:Create(camValues[key], tInfo, {Value = info})
		tweens[key]:Play()
	end
	local function onStep(dt)
		camera.CFrame = camValues.Focus.Value * CFrame.fromOrientation(
			math.rad(camValues.CamX.Value),
			math.rad(camValues.CamY.Value),
			math.rad(camValues.CamZ.Value)
		) * CFrame.new(0, 0, camValues.Radius.Value)
	end
	local connect = runService.Heartbeat:Connect(onStep)
	task.wait(tInfo.Time)
	connect:Disconnect()
	for _, tween in pairs(tweens) do
		tween:Destroy()
	end
end

local cr = task.spawn(function()
	fadeIn:Play()
	plr.PlayerGui.Main.GamemodeUpdater.TweenOut:Fire()
	syncWait(0.5)
	Controller:Disable()
	plr.Character:PivotTo(facility.Nodes.Container.ReactorControl.CFrame * CFrame.new(0, 0, 50))
	table.insert(subthreads, task.spawn(function()
		repeat
			task.wait()
		until plr.DevComputerMovementMode == Enum.DevComputerMovementMode.Scriptable
		local targetDir = (facility.Nodes.Container.ReactorControl.CFrame * Vector3.new(0, 0, -15)) - plr.Character.PrimaryPart.Position
		while targetDir.Magnitude > 2 do
			targetDir = (facility.Nodes.Container.ReactorControl.CFrame * Vector3.new(0, 0, -15)) - plr.Character.PrimaryPart.Position
			plr:Move(targetDir.Unit, false)
			task.wait()
		end
		plr:Move(vector.zero)
	end))
	gui.BottomBar.Visible = true
	gui.TopBar.Visible = true
	camera.CameraType = Enum.CameraType.Scriptable
	fadeOutShort:Play()
	
	camValues.Radius.Value = 10
	camValues.CamY.Value = -160
	camValues.CamX.Value = 0
	camValues.Focus.Value = facility.Nodes.Container.ReactorControl.CFrame
		* CFrame.new(2, 0, 0)
	orbitTween(
		TweenInfo.new(8, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
		{Radius = 40, CamX = 0, CamY = 0, Focus = facility.Nodes.Container.ReactorControl.CFrame
			* CFrame.new(0, 30, 0)}
	)
	
	task.wait(1.5)
	if not flag then
		fadeIn:Play()
		task.wait(0.5)
		plr.PlayerGui.TitleScreen.TitleManager.Start:Fire("MainMenu")
		fadeOutShort:Play()
	end
	cleanup()
end)

function onDeath()
	task.cancel(cr)
	cleanup()
end

script:WaitForChild("Cleanup").Event:Connect(onDeath)