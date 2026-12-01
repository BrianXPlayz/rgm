local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)
local ts = game:GetService("TweenService")

-- Initialize effects (server side)
local speedclone = Instance.new("NumberValue")
speedclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
speedclone.Parent = manager.Speed
speedclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value)) -- Slows the player's walkspeed by 20% * intensity, capped at 100%
local jumpclone = Instance.new("NumberValue")
jumpclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
jumpclone.Parent = manager.Jump
jumpclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value)) -- Shortens the player's jump by 20% * intensity, capped at 100%
local light = script.Highlight:Clone()
light.Parent = char
local tIn = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 0.5, OutlineTransparency = 0})
local tOut = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 1, OutlineTransparency = 1})
local pclone = game:GetService("ReplicatedStorage").Particles.Freeze:Clone()

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if jumpclone ~= nil then
		jumpclone:Destroy()
	end
	if speedclone ~= nil then
		speedclone:Destroy()
	end
	if pclone ~= nil then
		pclone:Destroy()
	end
	light:Destroy()
end

script.Destroying:Connect(removeClones)

function playSound(sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = char.PrimaryPart
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end

function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
	speedclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value))
	jumpclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value))
end

local weld = Instance.new("WeldConstraint")
weld.Part0 = pclone
weld.Parent = pclone
weld.Part1 = char.PrimaryPart

pclone.CFrame = char.PrimaryPart.CFrame
pclone.Parent = char.PrimaryPart

playSound(script.Shatter)
playSound(script.Baka)

task.spawn(function()
	task.wait(1/30)
	pclone.Particles:Emit(30)
	pclone.Cracks:Emit(1)
end)

game:GetService("RunService").Heartbeat:Connect(update)

tIn:Play()
repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
jumpclone:Destroy()
speedclone:Destroy()
pclone:Destroy()
script.Parent = char
task.wait() -- JUST. IN. CASE.
tOut:Play()

script:Destroy()