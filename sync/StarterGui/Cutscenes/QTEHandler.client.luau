local db = false
local uis = game:GetService("UserInputService")
local plr = game:GetService("Players").LocalPlayer
local mouse = plr:GetMouse()
local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage")

local frame = script.Parent:WaitForChild("QTEFrame")
local keybinds = {}

local specialText = {
	Left = "←",
	Right = "→",
	Up = "↑",
	Down = "↓",
	Period = ".",
	Comma = ",",
	Colon = ":",
	Semicolon = ";",
}

local normalSounds = {
	Fail = "rbxassetid://15321925193",
	Input = "rbxassetid://9114559389",
	PartialInput = "rbxassetid://16480550412",
	Start = "rbxassetid://1837834198",
	Success = "rbxassetid://1646327903"
}

-- Tweens (presets)
local resIn = ts:Create(frame:WaitForChild("Result"), TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	{Size = UDim2.new(1, 0, 1, 0), TextTransparency = 0, Rotation = 5})
local resOut = ts:Create(frame.Result, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
	{Size = UDim2.new(1, 0, 0.2, 0), TextTransparency = 1, Rotation = -20})
local sIn = ts:Create(frame.Result:WaitForChild("UIStroke"), TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Transparency = 0})
local sOut = ts:Create(frame.Result.UIStroke, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {Transparency = 1})

local bgIn = ts:Create(frame:WaitForChild("TimeLeft"), TweenInfo.new(0.1), {BackgroundTransparency = 0.5})
local bgOut = ts:Create(frame.TimeLeft, TweenInfo.new(0.1), {BackgroundTransparency = 1})
local barIn = ts:Create(frame.TimeLeft:WaitForChild("Progress"), TweenInfo.new(0.1), {BackgroundTransparency = 0})
local barOut = ts:Create(frame.TimeLeft.Progress, TweenInfo.new(0.1), {BackgroundTransparency = 1})
local stIn = ts:Create(frame.TimeLeft:WaitForChild("UIStroke"), TweenInfo.new(0.1), {Transparency = 0})
local stOut = ts:Create(frame.TimeLeft.UIStroke, TweenInfo.new(0.1), {Transparency = 1})
local timeIn = ts:Create(frame:WaitForChild("TimeLabel"), TweenInfo.new(0.1), {TextTransparency = 0})
local timeOut = ts:Create(frame.TimeLabel, TweenInfo.new(0.1), {TextTransparency = 1})
local taskIn = ts:Create(frame:WaitForChild("Inputs"):WaitForChild("TaskDesc"), TweenInfo.new(0.1), {TextTransparency = 0})
local taskOut = ts:Create(frame.Inputs.TaskDesc, TweenInfo.new(0.1), {TextTransparency = 1})

-- INFORMATION ON FORMATTING
--[[
A simple QTE of the Konami Code would pass
{
	Enum.KeyCode.Up,
	Enum.KeyCode.Up,
	Enum.KeyCode.Down,
	...and so on...
}
into the sequence argument. But for stuff like mashing...
{
	{Enum.KeyCode.Space, 50}
}
...you can simply do that to make the user press SPACE 50 times!

But we're not settling for that. What about Order-Sol's Dragon Install: Sakkai,
from Guilty Gear: Accent Core? You'd have to pass an input of...
{
	{"632146", "Ability2"},
	Enum.KeyCode.MouseRightButton,
	"Ability1",
	"Ability2",
	"Ability3",
	Enum.KeyCode.MouseLeftButton,
	"Ability1",
	"Ability2",
	{"632146", "Ability3"}
}!
This introduces three new formatting things:
- DIRECTIONAL CHAINS: If you include a STRING which consists of ALL NUMBERS
  from 1-9, it'll be converted into a series of directional inputs which
  must be done in order, using number pad notation. For example, "632146"
  would translate to RIGHT, DOWN-RIGHT, DOWN, DOWN-LEFT, LEFT, RIGHT. In
  other words, a half circle. These must be done in order or they will
  reset from the first step.
- KEYBINDS: If you include a STRING which is a valid key for a keybind, the
  input for that keybind will replace the string in the list. For example,
  Ability1 would be replaced with E by default.
- INPUT GROUPS: If you include a TABLE within the table, it will generate
  an INPUT GROUP. To pass an INPUT GROUP step, the player must successfully
  have all inputs completed. For example, {"632146", "Ability2"} would
  require a fully complete half circle, then while holding the last direction
  needed, R would need to be pressed. If the direction is released for too
  long it'll reset! (There IS a buffer window, though.)
That is all.

- Brian "Stellehuban113", 6/16/2025
    also going by Stelle
]]

-- Formatting/helper functions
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

function onUpdate(binds)
	keybinds = binds
end
script.UpdateBinds.OnClientEvent:Connect(onUpdate)

script.UpdateBinds:FireServer()

function tweenAll(state, clash)
	if state == true then
		bgIn:Play()
		barIn:Play()
		timeIn:Play()
		stIn:Play()
		if clash then
			taskIn:Play()
		end
	else
		bgOut:Play()
		barOut:Play()
		timeOut:Play()
		stOut:Play()
		taskOut:Play()
	end
end

function playSound(sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = script.Parent
		clone:Play()
		clone.Ended:Wait()
		clone:Destroy()
	end)
end

function keyInput(name, fail, endTime)
	local lastInput = nil
	local function onInput(obj, processed)
		lastInput = obj.KeyCode
	end
	local connect = uis.InputBegan:Connect(onInput)
	lastInput = nil
	repeat
		if lastInput ~= nil and lastInput ~= name and fail then
			connect:Disconnect()
			return false
		elseif os.clock() >= endTime then
			connect:Disconnect()
			return false
		end
		task.wait()
	until lastInput == name
	connect:Disconnect()
	return true
end

function dirInput(seq, fail, endTime, obj, inGroup)
	local currentSeq = "5"
	local kToString = {
		[Enum.KeyCode.W] = Vector3.new(0, 1, 0),
		[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
		[Enum.KeyCode.S] = Vector3.new(0, -1, 0),
		[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
		[Enum.KeyCode.Up] = Vector3.new(0, 1, 0),
		[Enum.KeyCode.Left] = Vector3.new(-1, 0, 0),
		[Enum.KeyCode.Down] = Vector3.new(0, -1, 0),
		[Enum.KeyCode.Right] = Vector3.new(1, 0, 0),
	}
	local posToKey = {
		[Vector3.new(0, 0, 0)] = "5",
		[Vector3.new(1, 0, 0)] = "6",
		[Vector3.new(1, 1, 0)] = "9",
		[Vector3.new(0, 1, 0)] = "8",
		[Vector3.new(-1, 1, 0)] = "7",
		[Vector3.new(-1, 0, 0)] = "4",
		[Vector3.new(-1, -1, 0)] = "1",
		[Vector3.new(0, -1, 0)] = "2",
		[Vector3.new(1, -1, 0)] = "3",
	}
	local keyToPos = {
		["5"] = Vector3.new(0, 0, 0),
		["6"] = Vector3.new(1, 0, 0),
		["9"] = Vector3.new(1, 1, 0),
		["8"] = Vector3.new(0, 1, 0),
		["7"] = Vector3.new(-1, 1, 0),
		["4"] = Vector3.new(-1, 0, 0),
		["1"] = Vector3.new(-1, -1, 0),
		["2"] = Vector3.new(0, -1, 0),
		["3"] = Vector3.new(1, -1, 0),
	}
	
	local holding = {}
	local success = 0
	local db = false
	local function reCalc()
		local state = nil
		local pos = nil
		if #holding == 0 then
			state = "5"
			pos = Vector3.new(0, 0, 0)
		elseif #holding > 1 then
			pos = holding[1] + holding[2]
			state = posToKey[holding[1] + holding[2]]
		else
			pos = holding[1]
			state = posToKey[holding[1]]
		end
		
		local prev = string.sub(currentSeq, -1)
		if state ~= prev then -- Adds to seq
			local prevPos = keyToPos[prev]
			if prevPos and (prevPos - pos).Magnitude == 2 then
				-- It's common to drop a 2 between a 1 and 3, for example-
				-- hence we have interpolation!
				currentSeq = currentSeq..posToKey[(prevPos + pos)/2]
				obj.ActualFrame["Step"..tostring(string.len(currentSeq) - 2)].BackgroundTransparency = 0.8
			end
			currentSeq = currentSeq..state
		end
		if currentSeq ~= string.sub(seq, 1, string.len(currentSeq)) then
			-- BACK TO LEVEL 1
			for i = 1, math.max(1, string.len(currentSeq) - 1) do
				obj.ActualFrame["Step"..tostring(i)].BackgroundTransparency = 0
			end
			currentSeq = "5"
		elseif #currentSeq > 1 then
			obj.ActualFrame["Step"..tostring(string.len(currentSeq) - 1)].BackgroundTransparency = 0.8
			if seq == currentSeq then
				success = 1
			end
		end
		
		obj.ActualFrame.Pointer.Position = obj.ActualFrame[state].Position
	end
	local function onInput(obj, processed)
		if kToString[obj.KeyCode] and table.find(holding, kToString[obj.KeyCode]) == nil then
			table.insert(holding, kToString[obj.KeyCode])
			reCalc()
		end
	end
	local function onEnded(obj)
		if kToString[obj.KeyCode] then
			local index = table.find(holding, kToString[obj.KeyCode])
			if index then
				table.remove(holding, index)
				reCalc()
			end
		end
	end
	
	-- Reset colors
	obj.ActualFrame.Pointer.BackgroundColor3 = Color3.new(1, 1, 1)
	obj.ActualFrame.Pointer.Position = UDim2.new(0.5, 0, 0.5, 0)
	for i = 1, #seq - 1 do
		if i >= 11 then
			obj.ActualFrame["Step"..tostring(i)].BackgroundColor3 = Color3.new(1, 0, (i - 10) * 0.125)
		else
			obj.ActualFrame["Step"..tostring(i)].BackgroundColor3 = Color3.new(1, 1 - (i - 2) * 0.125, 0)
		end
		obj.ActualFrame["Step"..tostring(i)].BackgroundTransparency = 0
	end
	local connect = uis.InputBegan:Connect(onInput)
	local connect2 = uis.InputEnded:Connect(onEnded)
	
	repeat
		if os.clock() >= endTime then
			success = -1
		end
		task.wait()
	until success ~= 0
	connect:Disconnect()
	connect2:Disconnect()
	if success == 1 then
		for i = 1, math.max(1, string.len(currentSeq) - 1) do
			obj.ActualFrame["Step"..tostring(i)].BackgroundColor3 = Color3.new(0, 1, 0)
			obj.ActualFrame["Step"..tostring(i)].BackgroundTransparency = 0.8
		end
		obj.ActualFrame.Pointer.BackgroundColor3 = Color3.new(0, 1, 0)
		-- If in a GROUP, return the final held keys req'd
		-- Otherwise, return true
		if inGroup == true then
			return keyToPos[string.sub(seq, -1)]
		else
			return true
		end
	else
		return false
	end
end

function bounceTween(obj, state) -- now a tween converter
	task.spawn(function()
		if obj:FindFirstChild("ActualFrame") then
			if state ~= true and state ~= "Deactivate" then
				if obj.ActualFrame:FindFirstChild("KeyCode") then
					if state == nil then
						obj.ActualFrame.BackgroundColor3 = Color3.new(0.5, 0.5, 0.5)
						obj.ActualFrame.KeyCode.TextColor3 = Color3.new(0, 1, 0)
					elseif state == false then
						obj.ActualFrame.BackgroundColor3 = Color3.new(0.5, 0.3, 0.3)
						obj.ActualFrame.KeyCode.TextColor3 = Color3.new(1, 0, 0)
					end
				end
				obj.ActualFrame.Size = UDim2.new(0.75, 0, 0.75, 0)
				local tween = ts:Create(obj.ActualFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0.9, 0, 0.9, 0)})
				tween:Play()
				tween.Completed:Wait()
				tween:Destroy()
			else
				local tween = nil
				if state == true then
					tween = ts:Create(obj.ActualFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
						{Size = UDim2.new(0.75, 0, 0.75, 0)})
					obj.ActualFrame.BackgroundColor3 = Color3.new(0.5, 0.5, 0.5)
					obj.ActualFrame.KeyCode.TextColor3 = Color3.new(0, 1, 0)
				else
					tween = ts:Create(obj.ActualFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
						{Size = UDim2.new(0.9, 0, 0.9, 0)})
					obj.ActualFrame.BackgroundColor3 = Color3.new(1, 1, 1)
					obj.ActualFrame.KeyCode.TextColor3 = Color3.new(0, 0, 0)
				end
				tween:Play()
				tween.Completed:Wait()
				tween:Destroy()
			end
		else -- Input GROUP
			local size = obj.Size
			obj.BackgroundColor3 = Color3.new(0, 0.5, 0)
			local tween = ts:Create(obj, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{Size = size})
			obj.Size = UDim2.new(size.X.Scale * 0.8, 0, size.Y.Scale * 0.8, 0)
			tween:Play()
			tween.Completed:Wait()
			tween:Destroy()
		end
	end)
end

function createObj(number, value, parent)
	if typeof(value) == "string" then -- Either a directional input or keybind
		if keybinds[value] ~= nil then -- Convert to a KEYBIND input
			local clone = script.KeyInput:Clone()
			clone.ActualFrame.KeyCode.Text = keybinds[value]
			if specialText[keybinds[value]] then
				clone.ActualFrame.KeyCode.Text = specialText[keybinds[value]]
			end
			clone.LayoutOrder = number
			clone.Name = tostring(number)
			clone.Parent = parent
			return {Enum.KeyCode:FromName(keybinds[value]), 1}
		elseif string.len(value) >= 1 and tonumber(value) then -- DIRECTIONAL input
			local clone = script.DirInput:Clone()
			clone.LayoutOrder = number
			clone.Name = tostring(number)
			local actualString = "5"..value
			for i = 2, string.len(actualString) do
				-- draw line between bars
				local line = script.DirLine:Clone()
				line.ZIndex = string.len(actualString) + 3 - i
				local originPos = Vector2.new(clone.ActualFrame[string.sub(actualString, i - 1, i - 1)].Position.X.Scale, clone.ActualFrame[string.sub(actualString, i - 1, i - 1)].Position.Y.Scale)
				local targetPos = Vector2.new(clone.ActualFrame[string.sub(actualString, i, i)].Position.X.Scale, clone.ActualFrame[string.sub(actualString, i, i)].Position.Y.Scale)
				local diff = targetPos - originPos
				line.Position = UDim2.new((originPos.X + targetPos.X)/2, 0, (originPos.Y + targetPos.Y)/2, 0)
				line.Rotation = math.deg(math.atan((targetPos.Y - originPos.Y)/(targetPos.X - originPos.X)))
				line.Size = UDim2.new((diff.X^2 + diff.Y^2)^0.5 + 0.1, 0, 0.1, 0)
				if i >= 11 then
					line.BackgroundColor3 = Color3.new(1, 0, (i - 10) * 0.125)
				else
					line.BackgroundColor3 = Color3.new(1, 1 - (i - 2) * 0.125, 0)
				end
				line.Name = "Step"..tostring(i - 1)
				line.Parent = clone.ActualFrame
			end
			clone.ActualFrame.Pointer.ZIndex = string.len(actualString) + 1
			clone.Parent = parent
			return {actualString}
		end
	elseif typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then -- literally what it says on the label
		local clone = script.KeyInput:Clone()
		clone.ActualFrame.KeyCode.Text = value.Name
		if specialText[value.Name] then
			clone.ActualFrame.KeyCode.Text = specialText[value.Name]
		end
		clone.LayoutOrder = number
		clone.Name = tostring(number)
		clone.Parent = parent
		return {value, 1}
	elseif typeof(value) == "table" then -- Either an INPUT GROUP or a multihit thing
		if typeof(value[2]) == "number" then -- multihit thing
			local clone = script.KeyInput:Clone()
			if typeof(value[1]) == "string" and keybinds[value[1]] then
				clone.ActualFrame.KeyCode.Text = keybinds[value[1]]
			elseif typeof(value[1]) == "EnumItem" and value[1].EnumType == Enum.KeyCode then
				clone.ActualFrame.KeyCode.Text = value[1].Name
			else -- invalid
				return nil
			end
			clone.ActualFrame.Times.Visible = true
			clone.ActualFrame.Times.Text = "x"..tostring(value[2])
			clone.Name = tostring(number)
			clone.LayoutOrder = number
			clone.Parent = parent
			local origin = clone.ActualFrame.KeyCode.Text
			if specialText[origin] then
				clone.ActualFrame.KeyCode.Text = specialText[origin]
			end
			
			return {Enum.KeyCode:FromName(origin), value[2]}
		else -- input group
			local clone = script.InputGroup:Clone()
			clone.Size = UDim2.new(#value, (#value + 1) * 5, 1, 0)
			clone.Name = tostring(number)
			clone.LayoutOrder = number
			clone.Parent = parent
			local listOfInputs = {}
			for numberTwo, values in ipairs(value) do
				table.insert(listOfInputs, createObj(numberTwo, values, clone))
			end
			return listOfInputs
		end
	end
	return nil
end

function classicQTE(sequence, window, failOnWrong, customText, customSounds)
	if typeof(sequence) ~= "table" then
		return false
	end
	if typeof(window) ~= "number" then
		window = #sequence * 0.5
	end
	if typeof(failOnWrong) ~= "boolean" then
		failOnWrong = false
	end
	-- Set custom sounds, if applicable
	if customSounds then
		
	end
	-- Clear previous stuff
	local ch = frame.Inputs:GetChildren()
	for i = 1, #ch do
		if ch[i].ClassName == "Frame" then
			ch[i]:Destroy()
		end
	end
	
	local inputs = {}
	-- Decode and generate the sequence
	for number, value in ipairs(sequence) do
		table.insert(inputs, createObj(number, value, frame.Inputs))
	end
	
	script.Start:Play()
	db = true
	frame.Visible = true
	if typeof(customText) == "table" and customText["Prompt"] ~= nil then
		frame.Inputs.TaskDesc.Text = customText["Prompt"]
		tweenAll(true, true)
	else
		frame.Inputs.TaskDesc.Text = ""
		tweenAll(true)
	end
	
	-- Make the player actually do it
	local success = false
	local totalFail = false
	local origin = os.clock()
	local actualProcess = task.spawn(function()
		for number, value in ipairs(inputs) do
			local object = frame.Inputs:FindFirstChild(tostring(number))
			if typeof(value) ~= "table" then -- Malformed instructions
				continue
			else -- value[1] is the input itself, value[2] is reps
				if typeof(value[1]) == "EnumItem" and value[1].EnumType == Enum.KeyCode then -- KEY input
					for count = 1, value[2] do
						totalFail = not keyInput(value[1], failOnWrong, origin + window)
						if totalFail == true then
							break
						elseif value[2] > 1 and object then -- update the count
							playSound(script.PartialInput)
							object.ActualFrame.Times.Text = "x"..tostring(value[2] - count)
							bounceTween(object, "Partial")
						end
					end
				elseif typeof(value[1]) == "string" then -- Dir. input
					totalFail = not dirInput(value[1], failOnWrong, origin + window, object)
					if totalFail == true then
						break
					end
				elseif typeof(value[1]) == "table" then -- Input sequence
					--[[
					To fully activate an INPUT GROUP, ALL elements of the group
					must be ACTIVATED at the same time.
					Keypresses will remain active for 150ms, and
					directional inputs will remain active as long as the
					LAST direction required is being held. But they will
					become INACTIVE 150ms after if the player lets go of
					said direction.
					]]
					local actives = {} -- ACTUAL activation state of every input
					local holding = {} -- Keys being held
					local validity = {} -- For total failure calc
					local dirTarget = {}
					local dirKeys = {
						[Enum.KeyCode.W] = Vector3.new(0, 1, 0),
						[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
						[Enum.KeyCode.S] = Vector3.new(0, -1, 0),
						[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
						[Enum.KeyCode.Up] = Vector3.new(0, 1, 0),
						[Enum.KeyCode.Left] = Vector3.new(-1, 0, 0),
						[Enum.KeyCode.Down] = Vector3.new(0, -1, 0),
						[Enum.KeyCode.Right] = Vector3.new(1, 0, 0),
					}
					
					local success = 0
					local function reCalc()
						-- First do directional inputs...
						local pos = nil
						if #holding == 0 then
							pos = Vector3.new(0, 0, 0)
						elseif #holding > 1 then
							pos = holding[1] + holding[2]
						else
							pos = holding[1]
						end
						
						if dirTarget["Value"] then -- Exists!
							if pos ~= dirTarget["Value"] then
								actives[dirTarget["Index"]] = false
								if failOnWrong then
									success = -1
								end
							end
						end
						
						-- Then evaluate overall success
						for i = 1, #value[1] do
							if actives[i] ~= true then
								return nil
							end
						end
						success = 1 -- Win!
					end
					local function inputBegan(key)
						if validity[key.KeyCode] then
							if validity[key.KeyCode] ~= true then
								if actives[validity[key.KeyCode]] ~= true then
									bounceTween(object[tostring(validity[key.KeyCode])], true)
								end
								actives[validity[key.KeyCode]] = true
								playSound(script.PartialInput)
								reCalc()
								for i = 1, 6 do
									task.wait()
									if actives[validity[key.KeyCode]] == false then
										return nil
									end
								end
								actives[validity[key.KeyCode]] = false
								if success == 0 then
									bounceTween(object[tostring(validity[key.KeyCode])], "Deactivate")
								end
								reCalc()
							elseif dirKeys[key.KeyCode] and table.find(holding, dirKeys[key.KeyCode]) == nil then
								table.insert(holding, dirKeys[key.KeyCode])
								reCalc()
							end
						elseif failOnWrong then
							success = -1
						end
					end
					local function inputEnded(key)
						if validity[key.KeyCode] then
							local index = table.find(holding, dirKeys[key.KeyCode])
							if dirKeys[key.KeyCode] and index then
								table.remove(holding, index)
								reCalc()
							end
						end
					end
					local connect1 = uis.InputBegan:Connect(inputBegan)
					local connect2 = uis.InputEnded:Connect(inputEnded)
					
					for subIndex, subItem in value do
						if typeof(subItem[1]) == "EnumItem" and subItem[1].EnumType == Enum.KeyCode then -- key input
							validity[subItem[1]] = subIndex -- yes
						elseif typeof(subItem[1]) == "string" then -- Dir. input
							for key, val in pairs(dirKeys) do
								if validity[key] == nil then
									validity[key] = true
								end
							end
							-- start validation loop
							task.spawn(function()
								repeat
									dirTarget = {}
									local subFail = dirInput(subItem[1], failOnWrong, origin + window, object[tostring(subIndex)], true)
									if subFail == false and failOnWrong then
										success = -1
									else -- the thing!!!
										playSound(script.PartialInput)
										dirTarget = {Value = subFail, Index = subIndex}
										actives[subIndex] = true
									end
									repeat
										task.wait()
									until actives[subIndex] == false or success ~= 0
								until success ~= 0
							end)
						end
					end
					
					repeat
						task.wait()
					until success ~= 0 or os.clock() >= origin + window
					connect1:Disconnect()
					connect2:Disconnect()
					if success == -1 then
						totalFail = true
					end
				end
			end
			if totalFail == true or os.clock() >= origin + window then
				if object and totalFail == true then
					bounceTween(object)
				end
				return nil
			else -- Mark as complete
				playSound(script.Input)
				if object then
					bounceTween(object)
				end
			end
		end
		success = true
	end)
	
	repeat
		frame.TimeLabel.Text = format_int(window - (os.clock() - origin), 3).." / "..format_int(window, 3)
		local percent = 1 - ((os.clock() - origin)/window)
		frame.TimeLeft.Progress.Size = UDim2.new(percent, 0, 1, 0)
		local tables = {
			ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(math.min(1, 0.5/percent), Color3.new(1, math.min(percent * 2, 1), 0)),
		}
		if percent > 0.5 then -- keep the green
			table.insert(tables, ColorSequenceKeypoint.new(math.min(1, 1/percent), Color3.new(1, 1, 0):Lerp(Color3.new(0, 1, 0), (percent - 0.5) * 2)))
		end
		frame.TimeLeft.Progress.UIGradient.Color = ColorSequence.new(tables)
		task.wait()
	until os.clock() - origin >= window or totalFail == true or success
	task.spawn(function() -- Waits for subprocesses to finish
		task.wait(0.1)
		task.cancel(actualProcess)
	end)
	
	-- Show results
	if success then -- Adjust text and colors
		playSound(script.Success)
		frame.Result.TextColor3 = Color3.new(0, 1, 1)
		if typeof(customText) == "table" and customText["Success"] then
			frame.Result.Text = customText["Success"]
		else
			frame.Result.Text = "cool"
		end
	else
		playSound(script.Fail)
		frame.Result.TextColor3 = Color3.new(1, 0, 0)
		if typeof(customText) == "table" and customText["Failure"] then
			frame.Result.Text = customText["Failure"]
		else
			frame.Result.Text = "idiot"
		end
	end
	if typeof(customSounds) == "table" then -- Reset sounds
		for name, val in pairs(normalSounds) do
			script[name].SoundId = val
		end
	end
	tweenAll(false)
	db = false
	
	task.spawn(function() -- Aftereffects
		frame.Result.TextTransparency = 0.5
		frame.Result.Size = UDim2.new(1, 0, 0.85, 0)
		frame.Result.Rotation = 0
		local clone = frame.Result:Clone()
		clone.UIStroke:Destroy()
		clone.TextTransparency = 0
		clone.ZIndex = 3
		clone.Name = "Effect"
		clone.Parent = frame
		local tIn = ts:Create(clone, TweenInfo.new(0.25), {Size = UDim2.new(1, 0, 1.5, 0), TextTransparency = 1})
		tIn:Play()
		sIn:Play()
		resIn:Play()
		resIn.Completed:Wait()
		tIn:Destroy()
		clone:Destroy()
		resOut:Play()
		sOut:Play()
		resOut.Completed:Wait()
		frame.Visible = false
	end)
	return success -- The actual thing
end

function clashQTE(keys, failOnWrong, customText, customSounds, pushRate, decayRate, startPos)
	if typeof(keys) ~= "table" and not (typeof(keys) == "EnumItem" and keys.EnumType == Enum.KeyCode) and not (typeof(keys) == "string" and keybinds[keys]) then
		return false
	end
	if typeof(decayRate) ~= "number" then
		decayRate = 0.3
	end
	if typeof(pushRate) ~= "number" then
		pushRate = 0.05
	end
	if typeof(startPos) ~= "number" then
		startPos = 0.5
	end
	if typeof(failOnWrong) ~= "boolean" then
		failOnWrong = false
	end
	-- Set custom sounds, if applicable
	if typeof(customSounds) == "table" then
		for name, val in pairs(customSounds) do
			if script:FindFirstChild(name) and script[name].ClassName == "Sound" then
				if string.find(val, "rbxassetid://") then
					script[name].SoundId = val
				else
					script[name].SoundId = "rbxassetid://"..val
				end
			end
		end
	end
	-- Clear previous stuff
	local ch = frame.Inputs:GetChildren()
	for i = 1, #ch do
		if ch[i].ClassName == "Frame" then
			ch[i]:Destroy()
		end
	end
	
	local progress = startPos
	local success = false
	local totalFail = false
	frame.Visible = true
	script.Start:Play()
	db = true
	
	-- Bind stuff
	if typeof(keys) ~= "table" then
		keys = {keys}
	end
	if typeof(customText) == "table" and customText["Prompt"] ~= nil then
		frame.Inputs.TaskDesc.Text = customText["Prompt"]
	elseif #keys == 1 then
		frame.Inputs.TaskDesc.Text = "MASH!"
	else
		frame.Inputs.TaskDesc.Text = "MASH ANY BELOW KEY!"
	end
	tweenAll(true, true)
	
	-- Initiate objects
	for i = 1, #keys do
		local clone = script.KeyInput:Clone()
		if typeof(keys[i]) == "string" then
			if keybinds[keys[i]] then
				keys[i] = Enum.KeyCode:FromName(keybinds[keys[i]])
			else
				continue
			end
		end
		local origin = keys[i].Name
		clone.ActualFrame.KeyCode.Text = origin
		if specialText[origin] then
			clone.ActualFrame.KeyCode.Text = specialText[origin]
		end
		clone.LayoutOrder = i
		clone.Name = origin
		clone.Parent = frame.Inputs
	end
	
	local function onInput(key)
		if table.find(keys, key.KeyCode) then
			progress += pushRate
			if progress >= 1 then
				success = true
			end
			bounceTween(frame.Inputs[key.KeyCode.Name], "Partial")
			playSound(script.PartialInput)
		elseif failOnWrong then
			totalFail = true
		end
	end
	local connect = uis.InputBegan:Connect(onInput)
	
	-- Clash in prog
	local function update(dt)
		if progress <= 0 then
			progress = 0
			totalFail = true
			return nil
		elseif progress >= 1 then
			progress = 1
			success = true
			return nil
		end
		progress -= decayRate * dt
		frame.TimeLabel.Text = format_int(progress * 100, 2).."%"
		frame.TimeLeft.Progress.Size = UDim2.new(progress, 0, 1, 0)
		local tables = {
			ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(math.min(1, 0.5/progress), Color3.new(1, math.min(progress * 2, 1), 0)),
		}
		if progress > 0.5 then -- keep the green
			table.insert(tables, ColorSequenceKeypoint.new(math.min(1, 1/progress), Color3.new(1, 1, 0):Lerp(Color3.new(0, 1, 0), (progress - 0.5) * 2)))
		end
		frame.TimeLeft.Progress.UIGradient.Color = ColorSequence.new(tables)
	end
	local connect2 = game:GetService("RunService").Heartbeat:Connect(update)
	
	repeat
		task.wait()
	until totalFail == true or success
	
	-- Show results
	connect:Disconnect()
	connect2:Disconnect()
	for i = 1, #keys do -- Tweens
		if success then
			bounceTween(frame.Inputs[keys[i].Name])
		else
			bounceTween(frame.Inputs[keys[i].Name], false)
		end
	end
	if success then -- Adjust text and colors
		playSound(script.Success)
		frame.Result.TextColor3 = Color3.new(0, 1, 1)
		if typeof(customText) == "table" and customText["Success"] then
			frame.Result.Text = customText["Success"]
		else
			frame.Result.Text = "cool"
		end
	else
		playSound(script.Fail)
		frame.Result.TextColor3 = Color3.new(1, 0, 0)
		if typeof(customText) == "table" and customText["Failure"] then
			frame.Result.Text = customText["Failure"]
		else
			frame.Result.Text = "idiot"
		end
	end
	if typeof(customSounds) == "table" then -- Reset sounds
		for name, val in pairs(normalSounds) do
			script[name].SoundId = val
		end
	end
	tweenAll(false)
	db = false

	task.spawn(function() -- Aftereffects
		frame.Result.TextTransparency = 0.5
		frame.Result.Size = UDim2.new(1, 0, 0.85, 0)
		frame.Result.Rotation = 0
		local clone = frame.Result:Clone()
		clone.UIStroke:Destroy()
		clone.TextTransparency = 0
		clone.ZIndex = 3
		clone.Name = "Effect"
		clone.Parent = frame
		local tIn = ts:Create(clone, TweenInfo.new(0.25), {Size = UDim2.new(1, 0, 1.5, 0), TextTransparency = 1})
		tIn:Play()
		sIn:Play()
		resIn:Play()
		resIn.Completed:Wait()
		tIn:Destroy()
		clone:Destroy()
		resOut:Play()
		sOut:Play()
		resOut.Completed:Wait()
		frame.Visible = false
	end)
	return success -- The actual thing
end

function qte(inputtype, sequence, window, failOnWrong, customText, customSounds, param1, param2, param3)
	if inputtype == "Clash" then
		return clashQTE(sequence, failOnWrong, customText, customSounds, param1, param2, param3)
	else
		return classicQTE(sequence, window, failOnWrong, customText, customSounds)
	end
end
rStorage:WaitForChild("Events"):WaitForChild("QTE").OnClientInvoke = qte
rStorage.Events:WaitForChild("QTELocal").OnInvoke = qte

--[[
local str = "one day after dinner while my younger sister and I were"
	str = string.upper(str)
	local tables = {}
	for i = 1, string.len(str) do
		if string.sub(str, i, i) == " " then
			table.insert(tables, Enum.KeyCode.Space)
		elseif string.sub(str, i, i) == "." then
			table.insert(tables, Enum.KeyCode.Period)
		elseif string.sub(str, i, i) == "," then
			table.insert(tables, Enum.KeyCode.Comma)
		elseif string.sub(str, i, i) == "?" then
			table.insert(tables, Enum.KeyCode.Question)
		elseif string.sub(str, i, i) == "-" then
			table.insert(tables, Enum.KeyCode.Minus)
		else
			table.insert(tables, Enum.KeyCode:FromName(string.sub(str, i, i)))
		end
	end
]]

--[[
qte("Clash",
	Enum.KeyCode.Q,
	10, false,
	{
		Prompt = "Ball Core Incorporated... GOES OUT ON ITS OWN TERMS!",
		Success = "PASS!",
		Failure = "Failed..."
	},
	{
		PartialInput = "rbxassetid://123456789",
		Success = "rbxassetid://123456789",
		Fail = "rbxassetid://123456789",
		Start = "rbxassetid://123456789",
		Input = "rbxassetid://123456789",
	},
	0.05, 0.4, 0.7)
]]
--[[
qte("Normal",
	{
		{"632146", "Ability2"},
		Enum.KeyCode.P,
		"Ability1",
		"Ability2",
		{"Ability3", "Ability2"},
		Enum.KeyCode.D,
		"Ability1",
		{"Ability2", 10},
		{"632146", "Ability3"}
	},
	10, false,
	{
		Prompt = "Ball Core Incorporated... GOES OUT ON ITS OWN TERMS!",
		Success = "PASS!",
		Failure = "Failed..."
	},
	{
		PartialInput = "rbxassetid://123456789",
		Success = "rbxassetid://123456789",
		Fail = "rbxassetid://123456789",
		Start = "rbxassetid://123456789",
		Input = "rbxassetid://123456789",
	}
	)
]]