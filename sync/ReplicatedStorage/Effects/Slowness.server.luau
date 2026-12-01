local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

-- Initialize effects (server side)
local speedclone = Instance.new("NumberValue")
speedclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
speedclone.Parent = manager.Speed
speedclone.Value = math.max(0, (1 - 0.1 * script.Intensity.Value)) -- Slows the player's walkspeed by 20% * intensity, capped at 100%
local pclone = game:GetService("ReplicatedStorage").Particles.Slowness:Clone()

function playSound(sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = char.PrimaryPart
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if speedclone ~= nil then
		speedclone:Destroy()
	end
	if pclone ~= nil then
		pclone:Destroy()
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
	speedclone.Value = math.max(0, (1 - 0.1 * script.Intensity.Value))
end

local weld = Instance.new("WeldConstraint")
weld.Part0 = pclone
weld.Parent = pclone
weld.Part1 = char.PrimaryPart

pclone.CFrame = char.PrimaryPart.CFrame
pclone.Parent = char.PrimaryPart

playSound(script.Apply)

task.spawn(function()
	task.wait(1/30)
	pclone.Arrows:Emit(15)
end)

game:GetService("RunService").Heartbeat:Connect(update)
local attempts = 0

repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
removeClones()
script.Parent = char
task.wait() -- JUST. IN. CASE.

script:Destroy()