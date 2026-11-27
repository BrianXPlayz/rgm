local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

local scriptclone = nil
if player ~= nil then
	-- Initialize effect (client side)
	scriptclone = script.BlurScript:Clone()
	scriptclone.Parent = player.PlayerGui
	scriptclone.Enabled = true
end

function removeClones()
	if scriptclone ~= nil then
		scriptclone.Kill:FireClient(player)
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
end

game:GetService("RunService").Heartbeat:Connect(update)

local attempts = 0

repeat
	task.wait()
	if attempts < 5 and scriptclone ~= nil then
		attempts = attempts + 1
		scriptclone.SetOwner:FireClient(player, script)
	end
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
if scriptclone ~= nil then
	scriptclone.Kill:FireClient(player)
end

script.Parent = char
task.wait() -- JUST. IN. CASE.
script:Destroy()