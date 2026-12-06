-- Services
const rStorage = game:GetService("ReplicatedStorage")
const ts = game:GetService("TweenService")
local plr = game:GetService("Players").LocalPlayer

-- Modules
const modeInfo = require(rStorage.Modules.Databases.ModeInfo)
const uiBank = rStorage.UIDatabase

-- Items
local gui = script.Parent
local preview = gui:WaitForChild("ModePreview"):WaitForChild("Content")
local selectedMode = nil

-- Tweens
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoPulse = TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, -1)

local tweens = {
	Preview = {
		Pulse = ts:Create(preview.Play.Pulse, infoPulse, {Size = UDim2.fromScale(1, 1)}),
		In = ts:Create(preview.Parent, infoIn, {Position = UDim2.fromScale(0, 0)}),
		Out = ts:Create(preview.Parent, infoOut, {Position = UDim2.fromScale(1, 0)}),
	}
}
local flags = {}

-- Helpers
function formatTime(val)
	local mins = math.floor(val/60)
	local secs = math.fmod(math.floor(val), 60)
	local msec = math.fmod(math.floor(val * 1000), 1000)
	local mString = tostring(msec)

	if secs < 10 then
		secs = "0"..tostring(secs)
	end
	for i = 1, 2 do
		if msec < 10^i then
			mString = "0"..mString
		end
	end
	return tostring(mins)..":"..tostring(secs).."."..mString
end

function format_int(number, places) -- credit to Bart Kiers
	if type(places) == "number" then
		number = math.floor(number * 10^places)/10^places
		local cutoffs = places
		for i = 0, places do
			if number == math.floor(number * 10^i)/10^i then -- round check
				cutoffs = places - i
				break
			end
		end

		number = tostring(number)
		if cutoffs == places and places > 0 then -- add decimal
			number = number.."."
		end

		-- Now add zeroes
		for i = 1, cutoffs do
			number = number.."0"
		end
	end

	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end

-- Main functionality
function preMode(mode)
	if flags.Preview == true then return end -- Overlap
	
	local tempInfo = modeInfo:GetMode(mode)
	if not tempInfo then
		return nil
	end
	
	selectedMode = mode
	
	flags.Preview = true
	tweens.Preview.Pulse:Play()
	tweens.Preview.In:Play()
	
	preview.Heading.Text = tempInfo.FullName
	preview.Description.Text = tempInfo.FullName
	
	-- WIP: timeline, preferences (once I actually get to them)
end

function undoMode()
	if flags.Preview == false then return end -- Overlap
	
	flags.Preview = false
	tweens.Preview.Out:Play()
end

function playMode()
	if flags.Preview == false then return end
	
	rStorage.Events.Gamemodes.StartRequest:FireServer(selectedMode)
	undoMode()
end

-- Connections
script.PreviewMode.Event:Connect(preMode)
preview.Back.Activated:Connect(undoMode)
preview.Play.Button.Activated:Connect(playMode)