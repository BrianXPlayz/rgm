local plr = game:GetService("Players").LocalPlayer
local ts = game:GetService("TweenService")
local uis = game:GetService("UserInputService")
local images = {
	["false"] = "rbxassetid://10747384394",
	["true"] = "rbxassetid://10709790644"
}
local gui = script.Parent
local inputFrame = gui:WaitForChild("InputFrame")
local lists = gui:WaitForChild("Frame"):WaitForChild("Page")
local sHandler = script.Parent:WaitForChild("ServerHandler")
local popup = game:GetService("ReplicatedStorage"):WaitForChild("Events")
local DSHandler = require(game:GetService("ReplicatedStorage"):WaitForChild("DataStoreHandler"))

local setList = nil
local refreshers = {}
local ranges = DSHandler:GetSettingRange()

-- Tweens
local tIn = ts:Create(inputFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	{Position = UDim2.new(0, 0, 0, 0)})
local tOut = ts:Create(inputFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
	{Position = UDim2.new(1, 0, 0, 0)})

-- Values
local db = false -- Not currently changing a bind.
local choice = nil -- Player choice for reassigning keybinds
local request = nil

sHandler:WaitForChild("SetPlayer"):FireServer()

function setSettings(val)
	setList = val
	for _, refresh in pairs(refreshers) do
		refresh()
	end
end
script:WaitForChild("SetValues").OnClientEvent:Connect(setSettings)

function onChoice(name)
	choice = name
end
inputFrame:WaitForChild("Actions"):WaitForChild("KeepOld").Activated:Connect(function()
	onChoice("KeepOld")
end)
inputFrame.Actions:WaitForChild("KeepNew").Activated:Connect(function()
	onChoice("KeepNew")
end)
inputFrame.Actions:WaitForChild("Retry").Activated:Connect(function()
	onChoice("Retry")
end)

function onInput(obj) -- Change a keybind.
	if db == true then
		return nil
	end
	db = true

	tOut:Pause()
	inputFrame.Position = UDim2.new(-1, 0, 0, 0)
	tIn:Play()

	inputFrame.Target.Text = obj.Text.Heading.Text

	local bind = nil
	local processed = nil
	while true do -- This doesn't actually forever loop.
		-- Reset GUI
		inputFrame.Actions.Visible = false
		inputFrame.Keybinds.New.Visible = false
		inputFrame.Conflicts.Visible = false
		inputFrame.Keybinds.Old.Text = obj.Option.TriggerButton.Text
		-- Wait for an input
		bind, processed = uis.InputBegan:Wait()
		local kCode = bind.KeyCode
		if processed == true or bind.KeyCode == Enum.KeyCode.Unknown then
			if bind.UserInputType == Enum.UserInputType.MouseButton1 or bind.UserInputType == Enum.UserInputType.Touch then
				-- M1
				kCode = Enum.KeyCode.MouseLeftButton
			elseif bind.UserInputType == Enum.UserInputType.MouseButton2 then
				kCode = Enum.KeyCode.MouseRightButton
			elseif bind.UserInputType == Enum.UserInputType.MouseButton3 then
				kCode = Enum.KeyCode.MouseMiddleButton
			else
				continue -- Invalid input or game processed input (for example, they typed that key in chat) so they didn't mean to input it as their choice. Loop again.
			end
		end
		-- Strikethrough and reveal
		inputFrame.Keybinds.New.Text = kCode.Name
		inputFrame.Keybinds.New.Visible = true
		inputFrame.Keybinds.Old.Text = "<s>"..obj.Option.TriggerButton.Text.."</s>"
		inputFrame.Actions.Visible = true
		-- Find conflicts
		local text = "NO CONFLICTS"
		for name, frame in ipairs(lists.Keybinds:GetChildren()) do
			if frame.ClassName ~= "Frame" or frame:FindFirstChild("Option") == nil then
				continue
			end
			if frame.Option.TriggerButton.Text == kCode.Name then
				if text == "NO CONFLICTS" then
					text = "CONFLICTS WITH "
				end
				text = text..string.upper(frame.Text.Heading.Text)..", "
			end
		end
		if text == "NO CONFLICTS" then
			inputFrame.Conflicts.TextColor3 = Color3.new(0, 1, 0)
		else
			inputFrame.Conflicts.TextColor3 = Color3.new(1, 0, 0)
			text = string.sub(text, 1, -3) -- Cut out the last comma and space
		end
		inputFrame.Conflicts.Text = text
		inputFrame.Conflicts.Visible = true

		-- Wait for player choice
		choice = nil
		repeat
			task.wait()
		until choice ~= nil
		if choice == "Retry" then
			continue -- Reassign
		elseif choice == "KeepNew" then -- Update player keybind
			sHandler.UpdateKeybind:FireServer(obj.Name, kCode.Name)
		end
		break
	end

	if tIn.PlaybackState == Enum.PlaybackState.Playing then
		tIn:Pause()
	end
	tOut:Play()
	db = false -- Allow inputs again
end

function GUIPopup(obj, old, new)
	if request then -- Cancel
		setList[obj.Parent.Name][obj.Name] = old
		sHandler.Update:FireServer(obj.Parent.Name, obj.Name, old)
		return nil
	end
	request = {
		Category = obj.Parent.Name,
		Key = obj.Name,
		Old = old,
		New = new,
	}
	local confirm =
		popup.PopupLocal:Invoke("NOTICE!", "You're trying to change "..
			obj.Text.Heading.Text.." from "..tostring(old).." to "..tostring(setList[obj.Parent.Name][obj.Name])..". You sure?"..
			"\n<b>Ignore this prompt for 10 seconds to reset.</b>", {"Confirm", "Cancel"}, nil, "Caution", true, 10
		)
	request = nil
	if confirm ~= "Confirm" then
		setList[obj.Parent.Name][obj.Name] = old
		sHandler.Update:FireServer(obj.Parent.Name, obj.Name, old)
	end
end

function initOption(obj)
	if obj.ClassName ~= "Frame" or obj:GetAttribute("InputType") == nil then
		return nil -- Not a settings thing
	end
	
	local connections = {}
	local tweens = {}
	
	local upFunction = nil -- Called on either manual/auto update
	-- Make connections
	if obj:GetAttribute("InputType") == "Bool" then
		-- simple checkmark toggle
		upFunction = function(value, a)
			if type(value) ~= "boolean" then
				setList[obj.Parent.Name][obj.Name] = not setList[obj.Parent.Name][obj.Name]
				sHandler.Update:FireServer(obj.Parent.Name, obj.Name, setList[obj.Parent.Name][obj.Name])
			end
			
			if setList[obj.Parent.Name][obj.Name] then
				obj.Option.TriggerButton.BackgroundColor3 = Color3.fromRGB(155, 255, 155)
			else
				obj.Option.TriggerButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
			end
			obj.Option.TriggerButton.On.Visible = setList[obj.Parent.Name][obj.Name]
		end
		table.insert(connections, obj.Option.TriggerButton.Activated:Connect(upFunction))
	elseif obj:GetAttribute("InputType") == "Range" then
		upFunction = function(value, a)
			local targetVal = tonumber(obj.Option.TextBox.Text)
			if type(value) ~= "number" and targetVal then
				if DSHandler:GetSettingFormat(obj.Name) and DSHandler:GetSettingFormat(obj.Name)["Multiplier"] then
					targetVal /= DSHandler:GetSettingFormat(obj.Name)["Multiplier"]
				end
				local old = setList[obj.Parent.Name][obj.Name]
				setList[obj.Parent.Name][obj.Name] = math.clamp(targetVal, obj:GetAttribute("Minimum"), obj:GetAttribute("Maximum"))
				sHandler.Update:FireServer(obj.Parent.Name, obj.Name, setList[obj.Parent.Name][obj.Name])
				if string.find(obj.Name, "GUI") ~= nil then -- Confirm Popup
					GUIPopup(obj, old, setList[obj.Parent.Name][obj.Name])
				end
			end

			obj.Option.TextBox.Text = DSHandler:FormatSetting(obj.Name, setList[obj.Parent.Name][obj.Name])
			obj.Option.TextBox.PlaceholderText = obj.Option.TextBox.Text
		end
		table.insert(connections, obj.Option.TextBox.FocusLost:Connect(upFunction))
	elseif obj:GetAttribute("InputType") == "List" then
		upFunction = function(key, source)
			if source ~= "Manual" then
				setList[obj.Parent.Name][obj.Name] = ranges[obj.Name][tonumber(key)]
				sHandler.Update:FireServer(obj.Parent.Name, obj.Name, setList[obj.Parent.Name][obj.Name])
			end
			
			obj.Option.Frame.TextLabel.Text = DSHandler:FormatSetting(obj.Name, setList[obj.Parent.Name][obj.Name])
		end
		
		local function toggleDropdown(target)
			if target == nil then -- toggle
				obj.Option.Dropdown.Visible = not obj.Option.Dropdown.Visible
			else -- set
				obj.Option.Dropdown.Visible = false
				upFunction(target)
			end
			
			if obj.Option.Dropdown.Visible then
				obj.ZIndex = 2
				obj.Option.Frame.ImageLabel.Rotation = 90
			else
				obj.ZIndex = 1
				obj.Option.Frame.ImageLabel.Rotation = 0
			end
		end
		table.insert(connections, obj.Option.TriggerButton.Activated:Connect(function()
			toggleDropdown()
		end))
		table.insert(connections, obj.Option.Dropdown.Context.ChildAdded:Connect(function(ch)
			if ch.ClassName ~= "TextButton" then
				return nil -- Not a valid child
			end
			table.insert(connections, ch.Activated:Connect(function()
				toggleDropdown(ch.Name)
			end))
		end))
		for i, ch in ipairs(obj.Option.Dropdown.Context:GetChildren()) do
			if ch.ClassName ~= "TextButton" then
				continue -- Not a valid child
			end
			table.insert(connections, ch.Activated:Connect(function()
				toggleDropdown(ch.Name)
			end))
		end
	elseif obj:GetAttribute("InputType") == "Keybind" then
		table.insert(connections, obj.Option.TriggerButton.Activated:Connect(function()
			onInput(obj)
		end))
	end
	
	-- First update
	if upFunction ~= nil then
		local function refresh()
			if setList and setList[obj.Parent.Name] and setList[obj.Parent.Name][obj.Name] ~= nil then
				upFunction(setList[obj.Parent.Name][obj.Name], "Manual")
			end
		end
		refreshers[obj] = refresh
		refresh()
	end
	
	obj.Destroying:Connect(function() -- Cleanup
		refreshers[obj] = nil
		for i, connection in ipairs(connections) do
			connection:Disconnect()
		end
		for i, tween in ipairs(tweens) do
			tween:Destroy()
		end
	end)
end

function initFrame(fObj)
	if fObj.ClassName ~= "ScrollingFrame" then
		return nil -- Not a settings thing
	end
	
	fObj.ChildAdded:Connect(initOption)
	for i, ch in ipairs(fObj:GetChildren()) do
		initOption(ch)
	end
end

for i, ch in ipairs(lists:GetChildren()) do
	initFrame(ch)
end
lists.ChildAdded:Connect(initFrame)

-- choices link
function setChoice(obj)
	if obj.ClassName ~= "TextButton" then
		return
	end
	
	obj.Activated:Connect(function()
		for i, v in ipairs(lists:GetChildren()) do
			v.Visible = (v.Name == obj.Name)
		end
	end)
end

for i, ch in ipairs(gui.Frame.Choices:GetChildren()) do
	setChoice(ch)
end
gui.Frame.Choices.ChildAdded:Connect(setChoice)

-- special binds
game:GetService("Players").PlayerRemoving:Connect(function(tar)
	if tar == plr and request then
		sHandler.Update:FireServer(request.Category, request.Key, request.Old)
	end
end)