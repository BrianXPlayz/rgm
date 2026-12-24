local ts = game:GetService("TweenService")
local requests = game:GetService("ReplicatedStorage").Events.Gamemodes
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local frame = script.Parent
local plr = game:GetService("Players").LocalPlayer

local tween = ts:Create(frame, infoOut, {Position = UDim2.new(0.5, 0, 1, 0)})
local tween2 = ts:Create(frame, infoIn, {Position = UDim2.new(0.5, 0, 0, 0)})

frame.Position = UDim2.new(0, 0, -1, 0)

function tweenOut()
	tween2:Pause()
	frame.Interactable = false
	tween:Play()
end

function tweenIn()
	if plr.InRun.Value == false then
		return
	end
	tween:Pause()
	frame.Interactable = true
	tween2:Play()
end

script.TweenOut.Event:Connect(tweenOut)
script.TweenIn.Event:Connect(tweenIn)

tweenOut()

frame:WaitForChild("Content"):WaitForChild("Options"):WaitForChild("Resume").Activated:Connect(tweenOut)
frame.Content.Options:WaitForChild("Quit").Activated:Connect(function()
	requests.QuitRequest:FireServer()
	plr.PlayerGui.Cutscenes.CutsceneLoader.Cleanup:Fire()
	plr.PlayerGui.TitleScreen.TitleManager.Start:Fire("MainMenu")
end)
frame.Content.Options:WaitForChild("Restart").Activated:Connect(function()
	requests.RestartRequest:FireServer()
end)

plr.InRun.Changed:Connect(function()
	if plr.InRun.Value == false then
		tweenOut()
	end
end)