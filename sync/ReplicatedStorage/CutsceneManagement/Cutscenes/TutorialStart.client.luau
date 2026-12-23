local plr = game:GetService("Players").LocalPlayer
local pGui = plr.PlayerGui

local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
const runService = game:GetService("RunService")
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

script.Initialized.Value = true

function cleanup()
	fadeOutShort:Play()
	camera.CameraType = Enum.CameraType.Custom -- Resets the camera to default
	gui.BottomBar.Visible = false
	gui.TopBar.Visible = false
	for _, tween in pairs(barsOut) do
		tween:Cancel()
	end
	gui.TopBar.AnchorPoint = Vector2.new(0, 1)
	gui.BottomBar.AnchorPoint = Vector2.new(0, 0)
	task.wait(0.1)
	script:Destroy()
end

-- Actual cutscene
local function orbitTween(focus: CFrame, tInfo, values)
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
		camera.CFrame = focus * CFrame.fromOrientation(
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
	syncWait(0.5)
	gui.BottomBar.Visible = true
	gui.TopBar.Visible = true
	fadeOutShort:Play()
	
	camValues.Radius.Value = 50
	camValues.CamY.Value = 180
	camValues.CamX.Value = -30
	orbitTween(facility.Nodes.Container.Entrance.CFrame * CFrame.new(0, 3, 0),
		TweenInfo.new(3.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
		{Radius = 10, CamX = 0, CamY = 0}
	)
	barsOut[1]:Play()
	barsOut[2]:Play()
	
	task.wait(0.5)
	cleanup()
end)

function onDeath()
	task.cancel(cr)
	cleanup()
end

script:WaitForChild("Cleanup").Event:Connect(onDeath)