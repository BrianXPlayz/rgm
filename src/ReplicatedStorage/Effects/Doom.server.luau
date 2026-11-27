local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)
local ts = game:GetService("TweenService")

-- Initialize effects (server side)
local light = script.Highlight:Clone()
light.Parent = char
local tIn = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 0.4, OutlineTransparency = 0})
local tWarning = ts:Create(light, TweenInfo.new(script.Duration.Value, Enum.EasingStyle.Linear), {FillColor = Color3.new(1, 0, 0), OutlineColor = Color3.new(1, 0.3, 0.3)})
local tOut = ts:Create(light, TweenInfo.new(0.05), {FillTransparency = 1, OutlineTransparency = 1})

local pclone = game:GetService("ReplicatedStorage").Particles.Doom:Clone()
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

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if light ~= nil then
		light:Destroy()
	end
	if pclone ~= nil then
		pclone:Destroy()
	end
end

script.Destroying:Connect(removeClones)

if script.Intensity.Value >= 70 then
	playSound(script.HeavyGarbage)
else
	playSound(script.LightGarbage)
end

local origin = script.Intensity.Value

function reduce(obj)
	local damage = obj.Damage
	script.Intensity.Value -= damage
	playSound(script.CancelGarbage)
	light.OutlineTransparency = 0.5 - (script.Intensity.Value/origin) * 0.5
	light.FillTransparency = 0.6 - (script.Intensity.Value/origin) * 0.3
	pclone.Lines:Emit(math.ceil(damage/5))
	local clone = game:GetService("ReplicatedStorage").CombatItems.CancelledDamagePopup:Clone()
	clone.Damage.Value = damage
	clone.BillboardGui.Damage.Text = "-"..tostring(damage)
	clone.CFrame = char.PrimaryPart.CFrame
	clone.Parent = game.Workspace
end
local reduceDamage = char.CharacterHandler.DamageManager.CreditDamage.Event:Connect(reduce)

local lastSecond = math.floor(script.Duration.Value)
function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
	pclone.Passive.Rate = script.Intensity.Value / 10
	pclone.Passive.Color = ColorSequence.new(light.OutlineColor, Color3.new(0, 0, 0))
end

local connect = game:GetService("RunService").Heartbeat:Connect(update)

tIn:Play()
tWarning:Play()

repeat
	task.wait()
until script.Duration.Value <= 0 or script.Intensity.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
reduceDamage:Disconnect()
connect:Disconnect()
-- KILL.
local dead = char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0
if not dead then
	if script.Intensity.Value > 0 then
		char.CharacterHandler.DamageManager.TakeDamage:Fire(script.Intensity.Value, script.Owner.Value, nil, nil, nil, true)
	else
		script.Intensity.Value = 0
		playSound(script.FullCancel)
		pclone.Shockwave:Emit(1)
	end
end
script.Duration.Value = 0
pclone.Passive.Enabled = false

script.Parent = char
tOut:Play()

removeClones()
task.wait(0.5)
script:Destroy()