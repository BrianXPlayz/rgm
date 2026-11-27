local ts = game:GetService("TweenService")
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local tween = ts:Create(script.Parent, infoOut, {Position = UDim2.new(0.5, 0, 1.5, 0)})
local tween2 = ts:Create(script.Parent, infoIn, {Position = UDim2.new(0.5, 0, 0.5, 0)})

function tweenOut()
	script.Parent.Active = false
	tween2:Pause()
	tween:Play()
	game.ReplicatedStorage.Events.EnableTooltips:Fire()
	tween.Completed:Wait()
	script.Parent:Destroy()
end

function tweenIn()
	tween:Pause()
	tween2:Play()
	tween2.Completed:Wait()
	script.Parent.Active = true
	game.ReplicatedStorage.Events.DisableTooltips:Fire()
end

script.TweenOut.Event:Connect(tweenOut)
script.TweenIn.Event:Connect(tweenIn)