local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)
local ts = game:GetService("TweenService")

-- Initialize effects (server side)
local light = script.Highlight:Clone()
light.Parent = char
local tIn = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 0.75, OutlineTransparency = 0})
local tOut = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 1, OutlineTransparency = 1})

local scriptclone = nil

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if light ~= nil then
		light:Destroy()
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
		return
	end
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
end

game:GetService("RunService").Heartbeat:Connect(update)
local attempts = 0

tIn:Play()
repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)

script.Parent = char
tOut:Play()
task.wait(0.5)
removeClones()
script:Destroy()