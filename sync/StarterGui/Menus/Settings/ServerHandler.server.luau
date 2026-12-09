local rStorage = game:GetService("ReplicatedStorage")

local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))
local dataEvents = rStorage:WaitForChild("Events"):WaitForChild("Datastore")
local plr = nil

local scrollFrame = script.Parent:WaitForChild("Frame"):WaitForChild("Page")
local keyFrame = scrollFrame:WaitForChild("Keybinds")
local uis = game:GetService("UserInputService")

local uiBin = rStorage:WaitForChild("UIDatabase")

-- Connections
function onPlr(value)
	plr = value
end
script.SetPlayer.OnServerEvent:Connect(onPlr)

repeat
	task.wait()
until plr ~= nil

function updateValue(plr, parent, key, value)
	DSHandler.SetTableValue(plr, "Settings", {parent, key}, value)
end

script.Update.OnServerEvent:Connect(updateValue)

function updateKeybind(plr, key, value)
	DSHandler.SetTableValue(plr, "Keybinds", key, value)
end

script.UpdateKeybind.OnServerEvent:Connect(updateKeybind)

-- Main
local bindOrder = {
	-- MOVEMENT & COMBAT
	Dash = 0,
	Parry = 1,
	Stride = 2,
	FastFall = 3,
	CameraLock = 4,
	
	-- TOOLS
	Hammer = 6,
	Wrench = 7,
	Drill = 8,
	Saw = 9,
	
	-- MENUS
	Pause = 11,
	OpenSettings = 12,
	QuickRetry = 13,
}
function updateAll(p, key, val)
	if plr == nil or p ~= plr then
		return nil -- Not for this player
	end
	if key ~= nil and key ~= "Settings" and key ~= "Keybinds" then
		return nil
	end

	local info = DSHandler:GetValue(plr, "Settings")
	script.Parent:WaitForChild("LocalHandler").SetValues:FireClient(plr, info)

	-- Set everything else
	for category, set in pairs(info) do
		if type(set) == "table" then
			for name, value in pairs(set) do
				if scrollFrame:FindFirstChild(category) and scrollFrame:FindFirstChild(category):FindFirstChild(name) == nil then
					local range = DSHandler:GetSettingRange(name)
					local desc = DSHandler:GetSettingDescription(name)
					local longhand = DSHandler:GetSettingName(name)
						
					local clone = nil
					if type(range) == "table" then
						if range["Minimum"] ~= nil then
							clone = uiBin.InputTemplate:Clone()
							clone:SetAttribute("Minimum", range["Minimum"])
							clone:SetAttribute("Maximum", range["Maximum"])
						else
							clone = uiBin.DropdownTemplate:Clone()
							for i, ch in pairs(range) do
								local opt = uiBin.DropdownOption:Clone()
								opt.Name = i
								if tonumber(i) then
									opt.LayoutOrder = tonumber(i)
								end
								opt.TextLabel.Text = tostring(ch)
								opt.Parent = clone.Option.Dropdown.Context
							end
						end
					else
						clone = uiBin.BoolTemplate:Clone()
					end
					clone.Name = name
					clone.Text.Heading.Text = longhand
					if desc then
						clone.Text.Description.Visible = true
						clone.Text.Description.Text = desc
					else
						clone.Text.Description.Visible = false
					end
					clone.Parent = scrollFrame:FindFirstChild(category)
				end
			end
		end
		local cat = scrollFrame:FindFirstChild(category)
		if cat then
			local ch = scrollFrame:FindFirstChild(category):GetChildren()
			for i = 1, #ch do
				if ch[i]:GetAttribute("Protected") then
					continue
				end
				if set[ch[i].Name] == nil and ch[i].ClassName == "Frame" then
					ch[i]:Destroy()
				end
			end
		end
	end

	-- Set keybinds
	local binds = DSHandler:GetValue(plr, "Keybinds")
	for name, value in pairs(binds) do
		local obj = keyFrame:FindFirstChild(name)
		if obj == nil then
			local clone = uiBin.KeybindTemplate:Clone() -- Make new thing
			clone.Name = name
			clone.Text.Heading.Text = DSHandler:GetSettingName(name)
			clone.Parent = keyFrame
			obj = clone -- Updates instantly w/o another O(n) search
		end
		-- Update the text to reflect current value
		obj.LayoutOrder = bindOrder[obj.Name]
		obj.Option.TriggerButton.Text = uis:GetStringForKeyCode(value, Enum.KeyCodeStringFormat.Abbreviated)
	end
	local ch = keyFrame:GetChildren()
	for i = 1, #ch do
		if ch[i]:GetAttribute("Protected") then
			continue
		end
		if binds[ch[i].Name] == nil and ch[i].ClassName == "Frame" then
			ch[i]:Destroy()
		end
	end

	game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("KeybindUpdate"):FireClient(plr, binds)
end

dataEvents:WaitForChild("OnUpdate").Event:Connect(updateAll)

updateAll(plr)