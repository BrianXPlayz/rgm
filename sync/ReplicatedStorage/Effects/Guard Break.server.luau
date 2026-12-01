local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

-- Initialize effects (server side)
local speedclone = Instance.new("NumberValue")
speedclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
speedclone.Parent = manager.Speed
speedclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value)) -- Slows the player's walkspeed by 20% * intensity, capped at 100%
local jumpclone = Instance.new("NumberValue")
jumpclone.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
jumpclone.Parent = manager.Jump
jumpclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value)) -- Shortens the player's jump by 20% * intensity, capped at 100%
local pclone = game:GetService("ReplicatedStorage").Particles.GuardBreak:Clone()

function playSound(sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = char.PrimaryPart
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end

local scriptclone = nil
if player ~= nil then
	-- Initialize effect (client side)
	scriptclone = script.BlurScript:Clone()
	scriptclone.Parent = player.PlayerGui
	scriptclone.Enabled = true
end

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
	speedclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value))
	jumpclone.Value = math.max(0, (1 - 0.2 * script.Intensity.Value))
end

game:GetService("RunService").Heartbeat:Connect(update)
local attempts = 0

local weld = Instance.new("WeldConstraint")
weld.Part0 = pclone
weld.Parent = pclone
weld.Part1 = char.PrimaryPart

pclone.CFrame = char.PrimaryPart.CFrame
pclone.Parent = char.PrimaryPart

playSound(script.Shatter)

task.spawn(function()
	task.wait(1/30)
	pclone.NOW:Emit(1)
	pclone.Shockwave:Emit(1)
	pclone.Shield:Emit(1)
end)

char.CharacterHandler.StateManager.SetLastIdle:Fire("Broken")
repeat
	task.wait()
	if attempts < 5 and scriptclone ~= nil then
		attempts = attempts + 1
		scriptclone.SetOwner:FireClient(player, script)
	end
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
jumpclone:Destroy()
speedclone:Destroy()

local dead = char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0
if not dead then
	repeat
		task.wait()
		dead = char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0
	until char.CharacterState.Value == "Broken" or char.CharacterState.Value == "Idle" or dead
end

if not dead then
	char.CharacterHandler.StateManager.SetLastIdle:Fire("Idle")
	char.CharacterHandler.StateManager.SetState:Fire("Idle")

	local newClone = game:GetService("ReplicatedStorage").Particles.GuardBack:Clone()
	newClone.Parent = pclone

	if scriptclone ~= nil then
		scriptclone.Kill:FireClient(player)
	end
	task.wait(1/30) -- JUST. IN. CASE.
	newClone:Emit(1)

	script.Parent = char
	task.wait(0.5)
end

removeClones()
script:Destroy()