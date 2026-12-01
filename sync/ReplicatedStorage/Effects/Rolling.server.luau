local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

-- Initialize effects (server side)
local speedclone = Instance.new("NumberValue")
speedclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
speedclone.Parent = manager.Speed
speedclone.Value = 5 * script.Intensity.Value -- +5 base walkspeed per intensity

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if speedclone ~= nil then
		speedclone:Destroy()
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	speedclone.Value = 5 * script.Intensity.Value
end

script.Intensity.Changed:Connect(update)

repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)

speedclone:Destroy()
script.Parent = char
task.wait() -- JUST. IN. CASE.

script:Destroy()