local char = script.Parent
local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
local kbEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Keybinds")

local animator = char:WaitForChild("Humanoid"):FindFirstChild("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = char.Humanoid
end

--[[
STRIDE
The default kit. 
You have a few functions available, but mainly:
- Hold to enter your Slide Stance
- During Slide Stance, HANDS OFF to do a normal Limiter Cut or what
]]

local held = false -- Are you striding
local boosted = false

function onHold()
	if held == true then return end -- Debounce
end

function on