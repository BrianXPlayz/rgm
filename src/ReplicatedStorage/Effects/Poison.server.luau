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
local particle = game:GetService("ReplicatedStorage").Particles.Poison:Clone()
particle.Parent = char.PrimaryPart
local tag = game:GetService("CollectionService")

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
	if light ~= nil then
		light:Destroy()
	end
	if particle ~= nil then
		particle:Destroy()
	end
	tOut:Play()
end

script.Destroying:Connect(removeClones)

local lastSecond = math.floor(script.Duration.Value)
function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
end

game:GetService("RunService").Heartbeat:Connect(update)
local attempts = 0
playSound(script.Apply)
tIn:Play()

repeat
	if math.floor(script.Duration.Value) ~= lastSecond then
		playSound(script.Tick)
		if math.floor(script.Duration.Value) < lastSecond then -- burn tick
			local remainingHP = char.Humanoid.Health
			if char:FindFirstChild("HealthBars") then
				remainingHP = char.Health.Value + (char.MaxHealth.Value * (char.HealthBars.Value - 1))
			end
			if (remainingHP - script.Intensity.Value) <= 0.1 then -- Cap damage
				char.CharacterHandler.DamageManager.TakeDamage:Fire(remainingHP - 0.1, script.Owner.Value, nil, nil, nil, true)
			else
				char.CharacterHandler.DamageManager.TakeDamage:Fire(script.Intensity.Value, script.Owner.Value, nil, nil, nil, true)
			end
		end
		lastSecond = math.floor(script.Duration.Value)
	end
	particle.Rate = script.Intensity.Value
	task.wait()
until script.Duration.Value <= 0 or char.Humanoid.Health <= 0
-- One last burn tick
local remainingHP = char.Humanoid.Health
if char:FindFirstChild("HealthBars") then
	remainingHP = char.Health.Value + (char.MaxHealth.Value * (char.HealthBars.Value - 1))
end
if remainingHP > 0 then
	if (remainingHP - script.Intensity.Value) <= 0.1 then -- Cap damage
		char.CharacterHandler.DamageManager.TakeDamage:Fire(remainingHP - 0.1, script.Owner.Value, nil, nil, nil, true)
	else
		char.CharacterHandler.DamageManager.TakeDamage:Fire(script.Intensity.Value, script.Owner.Value, nil, nil, nil, true)
	end
end

script.Parent = char
tOut:Play()
particle.Rate = 0

removeClones()
script:Destroy()