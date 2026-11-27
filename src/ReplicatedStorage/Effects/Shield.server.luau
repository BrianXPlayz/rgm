local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)
local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage")

-- Initialize effects (server side)
local shield = Instance.new("NumberValue")
shield.Name = script.Mode.Value -- Use Add for adding percents, Multiply for multiplying, Constant for adding constant values
shield.Parent = manager.Damage
shield.Value = 0 -- Blocks ALL damage!
local light = script.Highlight:Clone()
light.Parent = char
local tIn = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 0.75, OutlineTransparency = 0})
local tOut = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 1, OutlineTransparency = 1})
local pclone = game:GetService("ReplicatedStorage").Particles.Shield:Clone()
local weld = Instance.new("WeldConstraint")
weld.Part0 = pclone
weld.Parent = pclone
weld.Part1 = char.PrimaryPart

pclone.CFrame = char.PrimaryPart.CFrame
pclone.Parent = char.PrimaryPart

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
end

local last = -1 * math.huge
function onAdd()
	if script.Intensity.Value > last then
		if last < 0 then
			task.wait(1/30)
		end
		last = script.Intensity.Value
		playSound(script.Apply)
		pclone.GuardBack:Emit(1)
	end
end
local changeConnect = script.Intensity.Changed:Connect(onAdd)
onAdd()

game:GetService("RunService").Heartbeat:Connect(update)

function onHit(obj)
	if char:WaitForChild("CharacterHandler"):WaitForChild("StateManager").ActionStates.CanDamage.Value == false then
		return nil
	end
	
	if obj.Damage > 0 then -- Actually saved
		playSound(script.Used)
		script.Intensity.Value = script.Intensity.Value - 1
		pclone.Lines:Emit(10)
	end
end
local hitConnect = char:WaitForChild("CharacterHandler"):WaitForChild("DamageManager").HitEventExternal.Event:Connect(onHit)

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if shield ~= nil then
		shield:Destroy()
	end
	if hitConnect then
		hitConnect:Disconnect()
	end
	if changeConnect then
		changeConnect:Disconnect()
	end
	if pclone then
		pclone:Destroy()
	end
	if light then
		light:Destroy()
	end
end

script.Destroying:Connect(removeClones)

tIn:Play()
repeat
	task.wait()
until script.Duration.Value <= 0 or script.Intensity.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
if script.Intensity.Value > 0 then
	playSound(script.Fade)
else
	playSound(script.Break)
	pclone.NOW:Emit(1)
end
shield:Destroy()
hitConnect:Disconnect()
tOut:Play()
script.Parent = char
task.wait() -- JUST. IN. CASE.
removeClones()
script:Destroy()