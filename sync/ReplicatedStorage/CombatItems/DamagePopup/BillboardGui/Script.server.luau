local ts = game:GetService("TweenService")

repeat
	task.wait()
until script.Parent.Parent.Damage.Value > 0 or script.Parent.Parent.BaseDamage.Value > 0

local origin = script.Parent.Parent.Position
-- Random burst
local rng = Random.new()
script.Parent.Parent.Position = Vector3.new(origin.X + (rng:NextNumber() - 1), origin.Y + (rng:NextNumber() - 1), origin.Z + (rng:NextNumber() - 1)) -- Randoms between -1/2 and 1/2

local fadetime = 0.3
local staytime = 0
local percent = 0

if script.Parent.Parent.Damage.Value >= 200 then -- Change fadeout and stay time based on damage
	percent = 1
	script.Parent.Damage.TextColor3 = Color3.new(0.3, 0, 0)
	script.Parent.CompoundDamage.Damage.TextColor3 = Color3.new(0.3, 0, 0)
elseif script.Parent.Parent.Damage.Value >= 75 then
	percent = (script.Parent.Parent.Damage.Value - 75)/125
	script.Parent.Damage.TextColor3 = Color3.new(1 - (percent * 0.7), 0, 0)
	script.Parent.CompoundDamage.Damage.TextColor3 = Color3.new(1 - (percent * 0.7), 0, 0)
else
	percent = script.Parent.Parent.Damage.Value/75
	script.Parent.Damage.TextColor3 = Color3.new(1, 1 - percent, 1 - percent)
	script.Parent.CompoundDamage.Damage.TextColor3 = Color3.new(1, 1 - percent, 1 - percent)
end

if script.Parent.Parent.BaseDamage.Value >= 200 then
	fadetime = 0.75
	staytime = 3
	script.Parent.Size = UDim2.new(4.5, 0, 3, 0)
elseif script.Parent.Parent.BaseDamage.Value >= 75 then
	fadetime = 0.75
	staytime = (script.Parent.Parent.Damage.Value - 75)/125 * 2.75 + 0.25 -- Linear scaling from 0.25 to 3 based on damage
	script.Parent.Size = UDim2.new(3 + (percent * 1.5), 0, 2 + percent, 0)
else
	fadetime = script.Parent.Parent.Damage.Value/75 * 0.45 + 0.3 -- Linear scaling from 0.3 to 0.75 based on damage
	staytime = 0.25
	script.Parent.Size = UDim2.new(1.5 + (percent * 1.5), 0, 1 + percent, 0)
end

local info = TweenInfo.new(fadetime, Enum.EasingStyle.Linear)

local tOne = ts:Create(script.Parent.Damage, info, {TextTransparency = 1, TextStrokeTransparency = 1})
local tTwo = ts:Create(script.Parent.CompoundDamage.BaseDamage, info, {TextTransparency = 1, TextStrokeTransparency = 1})
local tThree = ts:Create(script.Parent.CompoundDamage.Damage, info, {TextTransparency = 1, TextStrokeTransparency = 1})
local tFour = ts:Create(script.Parent.Effect, info, {ImageTransparency = 1})

task.wait(staytime)
tOne:Play()
tTwo:Play()
tThree:Play()
tFour:Play()
tFour.Completed:Wait()

script.Parent.Parent:Destroy()