local owner = nil
local ts = game:GetService("TweenService")

function setOwner(target)
	owner = target
end

script.SetOwner.OnClientEvent:Connect(setOwner)

function kill()
	owner = nil
end

script.Kill.OnClientEvent:Connect(kill)

repeat
	task.wait()
until owner ~= nil

local clone = Instance.new("BlurEffect")
clone.Size = owner.Intensity.Value * 2.5
clone.Parent = game.Lighting
local clone2 = Instance.new("BloomEffect")
clone2.Size = owner.Intensity.Value * 6
clone2.Threshold = 0.2
clone2.Intensity = owner.Intensity.Value * 0.6
clone2.Parent = game.Lighting

script.Ring:Play()

function onDestroy()
	owner = nil
	clone:Destroy()
	clone2:Destroy()
end
script.Destroying:Connect(onDestroy)

local out = ts:Create(clone, TweenInfo.new(0.3), {Size = 0})
local out2 = ts:Create(clone2, TweenInfo.new(0.3), {Intensity = 0})

repeat
	if owner ~= nil then
		clone.Size = owner.Intensity.Value * 2.5
		clone2.Size = owner.Intensity.Value * 6
		clone2.Intensity = owner.Intensity.Value * 0.6
	end
	task.wait()
until owner == nil

local fade = ts:Create(script.Ring, TweenInfo.new(0.3), {Volume = 0})

out:Play()
out2:Play()
fade:Play()
fade.Completed:Wait()
clone:Destroy()
script:Destroy()