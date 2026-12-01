local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

-- Initialize effects (server side)
local blockClone = Instance.new("NumberValue")
blockClone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
blockClone.Parent = manager.Damage
blockClone.Value = math.max(0, (1 + 0.01 * script.Intensity.Value)) -- Slows the player's walkspeed by 20% * intensity, capped at 100%

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if blockClone ~= nil then
		blockClone:Destroy()
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
	blockClone.Value = math.max(0, (1 + 0.01 * script.Intensity.Value))
end

game:GetService("RunService").Heartbeat:Connect(update)

repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
removeClones()
script.Parent = char
task.wait() -- JUST. IN. CASE.

script:Destroy()