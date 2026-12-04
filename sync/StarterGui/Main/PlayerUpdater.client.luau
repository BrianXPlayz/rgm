local plr = game:GetService("Players").LocalPlayer
local char = plr.Character or plr.CharacterAdded:Wait()
local frame = script.Parent
local info = frame.Info
local surge = frame.Surge
local CoreGui = game:GetService("StarterGui")

local cValues = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()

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
		if cutoffs == places then -- add decimal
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

function onChar(c)
	char = c
	local lastHealth = math.huge
	local function updateHealth()
		if not char:FindFirstChild("Health") or char.Health.ClassName ~= "NumberValue" then return end

		info.HealthBar.Text.Text = tostring(math.round(char.Health.Value))
		info.HealthBar.Value.Size = UDim2.fromScale(char.Health.Value / char.MaxHealth.Value, 1)
	end

	-- Wait for children
	local function onChild(child)
		if child.Name == "Health" or child.Name == "MaxHealth" then
			child.Changed:Connect(updateHealth)
			updateHealth()
		end
	end

	char.ChildAdded:Connect(onChild)
	for _, child in pairs(char:GetChildren()) do
		onChild(child)
	end
	updateHealth()
end

local lastFlow = 100
local function updateFlow()
	info.Flow.Text = string.format("<b>%*</b><font size='40'> FLOW</font>", format_int(plr.Flow.Value, 2))
	info.FlowBar.Value.Size = UDim2.fromScale(plr.Flow.Value / 100, 1)
	frame.Vignettes.Flow.ImageTransparency = math.clamp(plr.Flow.Value/50, 0, 1)
end
plr:WaitForChild("Flow").Changed:Connect(updateFlow)
updateFlow()

onChar(char)
plr.CharacterAdded:Connect(onChar)

function onStep()
	local speed = char and char.PrimaryPart and char.PrimaryPart.AssemblyLinearVelocity.Magnitude or 0
	speed = math.floor(speed)
	
	info.Speed.Text = string.format("<b>%*</b><font size='40'> SPD</font>", speed)
	surge.SurgeBar.Value.Size = UDim2.fromScale(plr.Surge.Value / cValues.SurgeCap, 1)
	local leadingDigit = math.floor(plr.Surge.Value / 100)
	local otherDigits = format_int((plr.Surge.Value / 100) % 1, 2)
	otherDigits = string.sub(otherDigits, 3)
	surge.Value.Text = string.format("<b>%*</b><font size='60' color='#66cccc'>.%*x</font>", leadingDigit, otherDigits)
	
	surge.SurgeBar.Stress.Size = UDim2.fromScale(plr.Stress.Value / cValues.SurgeCap, 1)
	surge.Stress.Text = string.format("<b>%*</b> STRESS", format_int(plr.Stress.Value, 2))
end

game:GetService("RunService").Heartbeat:Connect(onStep)

-- Generate a thumbnail of plr for the image label
local snapshot = game:GetService("Players"):GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size352x352)
info.Player.Image = snapshot

function toggleReset(toggleto)
	repeat 
		local success = pcall(function() 
			CoreGui:SetCore("ResetButtonCallback", toggleto) 
		end)
		task.wait(0.2)
	until success == true
end

function updateEnabled()
	script.Parent.ServerSyncer.SetBusy:FireServer(char, script.Parent.Enabled)
	toggleReset(script.Parent.Enabled)
end
script.Parent:GetPropertyChangedSignal("Enabled"):Connect(updateEnabled)

updateEnabled()