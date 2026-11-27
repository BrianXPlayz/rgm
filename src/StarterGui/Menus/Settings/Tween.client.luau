local ts = game:GetService("TweenService")
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local frame = script.Parent

local tween = ts:Create(frame, infoOut, {Position = UDim2.new(0, 0, -1, 0)})
local tween2 = ts:Create(frame, infoIn, {Position = UDim2.new(0, 0, 0, 0)})

frame.Position = UDim2.new(0, 0, -1, 0)

function tweenOut()
	tween2:Pause()
	frame.Active = false
	game.ReplicatedStorage.Events.EnableTooltips:Fire()
	tween:Play()
end

function tweenIn()
	tween:Pause()
	game.ReplicatedStorage.Events.DisableTooltips:Fire()
	frame.Active = true
	tween2:Play()
end

script.TweenOut.Event:Connect(tweenOut)
script.TweenIn.Event:Connect(tweenIn)

tweenOut()

frame:WaitForChild("Frame"):WaitForChild("Exit"):WaitForChild("TextButton").Activated:Connect(tweenOut)