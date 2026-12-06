local rStorage = game:GetService("ReplicatedStorage")
local pGUI = script.Parent.Parent
local plr = game:GetService("Players").LocalPlayer

local db = false

local icons = { -- Dictionary of default icon images
	CONFIRM = "rbxassetid://10709790644",
	OK = "rbxassetid://10709790644",
	YES = "rbxassetid://10709790644",
	
	CANCEL = "rbxassetid://10747384394",
	NO = "rbxassetid://10747384394",
}
local colors = {
	Default = Color3.new(1, 1, 1),
	Caution = Color3.new(1, 0.788235, 0.419608),
	Danger = Color3.new(1, 0.329412, 0.329412),
	SuperDanger = Color3.new(1, 0, 0),
	Success = Color3.new(0.329412, 1, 0.329412)
}

function doDialogue(heading, text, choices, image, color, overlap, timeout)
	if overlap == nil then
		overlap = false
	end
	if tostring(text) == nil then
		return nil
	end
	if tostring(heading) == nil then
		heading = "Notice"
	end
	heading = tostring(heading):upper()
	
	local origin = os.clock()
	
	if type(text) ~= "table" then
		text = {text} -- Only 1 TextLabel will be used
	end
	if typeof(color) ~= "Color3" then
		if colors[color] then
			-- If the color is a string, see if it refers to one of the default colors
			color = colors[color]
		else
			color = colors["Default"]
		end
	end
	
	if db == false or overlap == true then
		db = true
		local container = script:WaitForChild("Container"):Clone()
		container.ZIndex = #(script.Parent:GetChildren()) - 1
		container.Parent = script.Parent
		local choice = container.Choice
		local generic = container.Generic
		container:WaitForChild("Tween"):WaitForChild("TweenIn"):Fire()
		task.spawn(function()
			while true do
				task.wait(0.5)
				if container.Position.Y.Scale == 1.5 then
					container:WaitForChild("Tween"):WaitForChild("TweenIn"):Fire()
				else
					break
				end
			end
		end)
		
		local override = false
		local target = nil
		
		if type(choices) == "table" then -- Use the choice UI
			target = choice
		else
			target = generic
		end
		choice.Visible = (target == choice)
		generic.Visible = (target == generic)
		
		if type(image) == "string" then -- Image present
			target.Content.Image.Visible = true
			target.Content.Image.Image = "rbxassetid://"..image
		else
			target.Content.Image.Visible = false
		end
		
		target.Heading.Text = heading
		-- Set color
		target.Heading.TextColor3 = color
		target.Content.BackgroundColor3 = color
		target.DividerB.BackgroundColor3 = color
		target.DividerT.BackgroundColor3 = color
		-- Add text
		for i = 1, #text do
			local clone = script.PopText:Clone()
			clone.Name = "Text"..tostring(i)
			clone.Text = text[i]
			clone.LayoutOrder = i
			clone.Parent = target.Content.Text
		end
		
		local selected = nil
		
		local function skip()
			override = true
		end

		generic.ExitButton.Activated:Once(skip)
		
		if target == choice then
			if type(choices) ~= "table" then
				choices = {"OK"} -- Backup table of choices
			end
			for i = 1, #choices do
				if type(choices[i]) ~= "table" and tostring(choices[i]) then
					-- Set up an icon for the choice
					choices[i] = {
						Text = tostring(choices[i]):upper(),
						Value = choices[i],
					}
				end
				choices[i].Icon = icons[choices[i].Text]
				
				local clone = script:WaitForChild("Choice"):Clone()
				clone.Caption.Text = choices[i].Text
				if choices[i].Icon then -- Add an icon
					clone.Icon.Visible = true
					clone.Icon.Image = choices[i].Icon
				end
				clone.Parent = choice.Choices
				clone.Activated:Once(function()
					selected = choices[i]["Value"]
					override = true
				end)
			end
		end
		
		repeat
			if timeout and os.clock() - origin >= timeout then
				break
			end
			task.wait()
		until override == true

		container.Tween.TweenOut:Fire()
		db = false
		
		return selected
	else
		return nil
	end
end

rStorage.Events.Popup.OnClientInvoke = doDialogue
rStorage.Events.PopupLocal.OnInvoke = doDialogue

local validTypes = {
	"string", "number"
}

function getInput(heading, text, rType, image, color, overlap, frameType, timeout)
	if overlap == nil then
		overlap = true
	end
	if tostring(text) == nil then
		return nil
	end
	if tostring(heading) == nil then
		heading = "Notice"
	end
	heading = tostring(heading):upper()
	
	local origin = os.clock()
	
	if type(text) ~= "table" then
		text = {text} -- Only 1 TextLabel will be used
	end
	if frameType == nil then
		frameType = "Generic"
	elseif script:WaitForChild("InputContainer"):FindFirstChild(frameType) == nil then
		frameType = "Generic"
	end
	if typeof(color) ~= "Color3" then
		if colors[color] then
			-- If the color is a string, see if it refers to one of the default colors
			color = colors[color]
		else
			color = colors["Default"]
		end
	end
	if type(rType) ~= "string" then
		rType = "string"
	elseif table.find(validTypes, string.lower(rType)) == nil then
		rType = "string"
	end
	rType = string.lower(rType)
	
	if db == false or overlap == true then
		db = true

		local container = script:WaitForChild("InputContainer"):Clone()
		container.ZIndex = #(script.Parent:GetChildren()) - 1
		container.Parent = script.Parent
		local target = container:FindFirstChild(frameType)
		container.Tween.TweenIn:Fire()

		local override = false
		
		if type(image) == "string" then -- Image present
			target.Content.Image.Visible = true
			target.Content.Image.Image = "rbxassetid://"..image
		else
			target.Content.Image.Visible = false
		end

		target.TextBox.PlaceholderText = "Input a "..rType.."..."
		target.Heading.Text = heading
		-- Set color
		target.Heading.TextColor3 = color
		target.Content.BackgroundColor3 = color
		target.DividerB.BackgroundColor3 = color
		target.DividerT.BackgroundColor3 = color
		-- Add text
		for i = 1, #text do
			local clone = script.PopText:Clone()
			clone.Name = "Text"..tostring(i)
			clone.Text = text[i]
			clone.LayoutOrder = i
			clone.Parent = target.Content.Text
		end

		local selected = nil
		local flag = false
		
		local function skip()
			if target.TextBox.Text ~= "" then
				override = true
			end
		end

		target.Confirm.Activated:Once(skip)
		
		local function cancel()
			override = true
			flag = true
		end

		target.ExitButton.Activated:Once(cancel)

		repeat
			if timeout and os.clock() - origin >= timeout then
				break
			end
			task.wait()
		until override == true

		container.Tween.TweenOut:Fire()
		
		db = false
		if flag == false then
			if rType == "string" then
				selected = tostring(target.TextBox.Text)
			elseif rType == "number" then
				selected = tonumber(target.TextBox.Text)
			end

			return selected
		else
			return nil
		end
	else
		return nil
	end
end

rStorage.Events.GetInput.OnClientInvoke = getInput
rStorage.Events.GetInputLocal.OnInvoke = getInput