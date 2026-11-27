local uis = game:GetService("UserInputService")
local cService = game:GetService("CollectionService")
local plr = game:GetService("Players").LocalPlayer
local mouse = plr:GetMouse()
local rStorage = game:GetService("ReplicatedStorage")
local last = os.clock()
local currentKicks = nil
local kicksClient = rStorage:WaitForChild("Kicks"):WaitForChild("Client")

local setList = nil
local jumping = false
function dataUpdate(key, tablekey, val)
	if key == nil then
		setList = tablekey.Settings
	elseif key == "Settings" and type(tablekey) == "table" and #tablekey == 2 then
		setList[tablekey[1]][tablekey[2]] = val
	end
end
rStorage.Events:WaitForChild("Datastore"):WaitForChild("OnUpdateClient").OnClientEvent:Connect(dataUpdate)

local char = plr.Character

local states = {
	Attack = false,
	Ability1 = false,
	Ability2 = false,
	Ability3 = false,
	Ultimate = false,
}
local altText = {
	MouseLeftButton = "M1",
	MouseRightButton = "M2",
	MouseMiddleButton = "M3",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Eight = "8",
	Seven = "7",
	Nine = "9",
	Zero = "0",
	Plus = "+",
	Minus = "-",
	Question = "?",
	Period = ".",
	KeypadPeriod = ".",
	RightAlt = "RALT",
	RightShift = "RSHIFT",
	RightControl = "LCTRL",
	LeftAlt = "LALT",
	LeftShift = "LSHIFT",
	LeftControl = "LCTRL",
}

local keybinds = nil
local tool = nil
local hitParams = RaycastParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Exclude

function getHit()
	-- Custom raycasting
	local ray = mouse.UnitRay
	-- Start level with the gun, so nothing between the camera and the player can be aimed at
	local skip = 0
	local from = (tool and tool:FindFirstChild("FirePart")) or (char and char.PrimaryPart)
	if from then
		skip = math.max(0, (from.Position - ray.Origin):Dot(ray.Direction))
	end
	local origin = ray.Origin + (ray.Direction * skip)
	local pos = ray.Origin + (ray.Direction * 1000)
	while true do
		local temp = game.Workspace:Raycast(origin, ray.Direction * (1000 - skip), hitParams)
		if temp then -- There was a result!
			if temp.Instance.CanTouch == false then -- Add to filter, and retry
				hitParams:AddToFilter(temp.Instance)
				continue -- Retry
			end
			pos = temp.Position
			break
		end
		break -- Default position
	end
	return CFrame.new(pos)
end

function onKicks(value)
	currentKicks = value
end

rStorage.Events.ChangeKicksScript.OnClientEvent:Connect(onKicks)

local items = cService:GetTagged("KeybindLabel")
function updateGUIs(obj)
	if keybinds == nil then
		return nil
	end
	-- Changes all relevant text objects with keybinds
	-- to show your new keybinds.
	items = cService:GetTagged("KeybindLabel")
	if obj then
		-- Only update for that object.
		items = {obj}
	end
	for i, label in ipairs(items) do
		local name = label:GetAttribute("Keybind")
		if name == nil then
			name = label.Name
		end
		if keybinds[name] == nil then
			continue -- invalid
		end

		local template = "%s"
		if label:GetAttribute("FormatTemplate") then
			template = label:GetAttribute("FormatTemplate")
		end
		if altText[keybinds[name]] then
			label.Text = string.format(template, altText[keybinds[name]])
		else
			label.Text = string.format(template, keybinds[name])
		end
	end
end
cService:GetInstanceAddedSignal("KeybindLabel"):Connect(updateGUIs)

function bindUpdate(key, tablekey, value)
	if key == nil then
		keybinds = tablekey.Keybinds
	elseif key == "Keybinds" then
		keybinds = keybinds or {}
		keybinds[tablekey] = value
	else
		return
	end
	
	if keybinds["CameraLock"] == nil then
		return nil
	end
	plr.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("CameraModule"):WaitForChild("MouseLockController"):WaitForChild("BoundKeys").Value = keybinds["CameraLock"]
	updateGUIs()
end
rStorage.Events:WaitForChild("Datastore"):WaitForChild("OnUpdateClient").OnClientEvent:Connect(bindUpdate)

local ts = game:GetService("TweenService")
local rStorage = rStorage.CombatItems
local rParams = RaycastParams.new()
rParams.FilterType = Enum.RaycastFilterType.Exclude

function desc(part)
	local s, _ = pcall(function()
		part.Size = part.Size
	end)
	if s then
		rParams:AddToFilter(part)
	end
end

local seals = plr:WaitForChild("Seals")
repeat
	char = plr.Character
	task.wait()
until char ~= nil
char.DescendantAdded:Connect(desc)
for i, part in ipairs(char:GetDescendants()) do
	desc(part)
end

-- DASHING
-- Sends the character flying downwards if activated midair. On the ground, sends the character sliding.
local midair = false
local dodgeUsed = false
local lastDash = 0
local cooldown = 1

local speed = 100 -- Speed of fastfalling
local dashSpeed = 60 -- Speed of dashing
local redashSpeed = 85 -- Speed of redash

function update(old, state)
	if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.FallingDown then
		midair = true
		if dodgeUsed == true then
			dodgeUsed = false
		end
	elseif midair == true or dodgeUsed == true then
		midair = false
		dodgeUsed = false
	end
end

local bVel = nil
local bRoutine = nil
local lastRedash = 0
local rFlag = false

function dash(state, override)
	local rTime = os.clock()
	if state == Enum.HumanoidStateType.Seated then
		return nil
	end
	if char.StateManager.ActionStates.CanKicks.Value == false and char.StateManager.ActionStates.CanCancel.Value == false then
		return nil
	end
	
	if override and not midair then
		return nil -- Fastfall is disabled on the ground when a separate key is set
	end
	
	-- Fast fall check for when both keybinds are the same
	if keybinds and keybinds["Dash"] == keybinds["FastFall"] then
		if setList and setList["Gameplay"]["AirdashControl"] == "Alternate" then
			override = (char.Humanoid.MoveDirection.Magnitude < 0.1)
		else
			override = (char.Humanoid.Jump == false)
		end
	end
	
	local lastPos = char.PrimaryPart.Position
	if midair == true and dodgeUsed == false and override then -- Down
		if char.StateManager.ActionStates.CanCancel.Value == true then
			if char.StateManager.CancelRequestClient:InvokeServer() == false then
				return nil
			end
		end
		task.spawn(function()
			char.FastFall.Trigger:FireServer(state, lastPos, true)
		end)
		dodgeUsed = true

		local attach = Instance.new("Attachment")
		attach.Parent = char.PrimaryPart
		local vel = Instance.new("LinearVelocity")
		vel.VectorVelocity = Vector3.new(0, speed * -1, 0)
		vel.RelativeTo = Enum.ActuatorRelativeTo.World
		if char.Humanoid.MoveDirection.Magnitude <= 0.1 then -- Full stop
			vel.ForceLimitMode = Enum.ForceLimitMode.Magnitude
			vel.MaxForce = 10000
		else -- Keep momentum
			vel.ForceLimitMode = Enum.ForceLimitMode.PerAxis
			vel.MaxAxesForce = Vector3.new(0, 10000, 0)
		end
		vel.Attachment0 = attach
		vel.Parent = char.PrimaryPart

		task.wait(1/6)
		vel:Destroy()
		attach:Destroy()
	elseif (rTime - lastDash >= cooldown or (rTime - lastDash <= 1/6 + 0.2 and rTime - lastRedash >= cooldown)) and (midair == false or override ~= true) then
		if char.StateManager.ActionStates.CanCancel.Value == true then
			if char.StateManager.CancelRequestClient:InvokeServer() == false then
				return nil
			end
		end
		if rTime - lastDash <= 1/6 + 0.2 then -- Redashing
			if plr.Flow.Value < 25 then -- Insufficient cost
				return nil
			end
			lastRedash = rTime
			if bVel ~= nil and bVel.Parent ~= nil then
				rFlag = true
				bVel:Destroy()
			end
			if bRoutine then
				coroutine.close(bRoutine)
			end
			task.spawn(function()
				char.FastFall.Trigger:FireServer(state, lastPos, false, true)
			end)
		else
			task.spawn(function()
				char.FastFall.Trigger:FireServer(state, lastPos, false)
			end)
		end

		lastDash = rTime

		local direction = char.Humanoid.MoveDirection
		if char.StateManager.ActionStates.CanMove.Value == false then
			direction = Vector3.new(0, 0, 0)
		end

		local attach = Instance.new("Attachment")
		attach.Parent = char.PrimaryPart
		bVel = Instance.new("LinearVelocity")
		bVel.VectorVelocity = direction * (lastRedash == rTime and redashSpeed or dashSpeed)
		bVel.RelativeTo = Enum.ActuatorRelativeTo.World
		bVel.MaxForce = 100000
		bVel.Attachment0 = attach
		bVel.Parent = char.PrimaryPart

		-- Wallbounce coroutine
		local flag = false
		bRoutine = coroutine.create(function()
			local lastPos = char.PrimaryPart.Position
			for i = 1, 30 do
				local rc = game.Workspace:Raycast(
					lastPos,
					char.PrimaryPart.CFrame.LookVector * 5 + (lastPos - char.PrimaryPart.Position),
					rParams
				)
				lastPos = char.PrimaryPart.Position
				if rc then
					if table.find(cService:GetTags(rc.Instance), "Wallbounce") then -- wall
						char.FastFall.Wallbounce:FireServer()
						if bVel then bVel:Destroy() end -- Clear out the old velocity

						bVel = Instance.new("LinearVelocity") -- new vel
						bVel.VectorVelocity = Vector3.new(0, 100, 0)
						bVel.RelativeTo = Enum.ActuatorRelativeTo.World
						bVel.MaxForce = 100000
						bVel.Attachment0 = attach
						bVel.Parent = char.PrimaryPart
						task.wait(1/30)
						bVel:Destroy()
						break
					end
				end
				task.wait()
			end
		end)
		coroutine.resume(bRoutine)
		task.wait(1/6)
		if rFlag == true then -- Reset redashing status
			rFlag = false
			return nil -- Cleanup already done
		end
		if bVel then
			bVel:Destroy()
		end
	end
end

function refire(new) -- Whenever a new tool is equipped.
	if new.ClassName ~= "Tool" then
		return nil -- Not a tool
	end

	tool = new
	local pos = tool:FindFirstChild("FirePart")
	local hit = nil
	if pos then -- For ranged attack firing stuff
		pos = pos.Position
		hit = getHit()
	end
	if tool == nil or tool:FindFirstChild("Attack") == nil then
		return nil -- No tool for attack checks
	end
	for key, val in pairs(states) do
		tool.Attack:FireServer(key, val, pos, hit)
	end
end

function onInput(key, processed)
	if keybinds == nil then
		return nil -- No keybinds yet
	end
	-- Find the ACTUAL input of the player
	local inputCode = key.KeyCode
	if inputCode == Enum.KeyCode.Unknown then -- Mouse input?
		if key.UserInputType == Enum.UserInputType.Touch or key.UserInputType == Enum.UserInputType.MouseButton1 then
			inputCode = Enum.KeyCode.MouseLeftButton
		elseif key.UserInputType == Enum.UserInputType.MouseButton2 then
			inputCode = Enum.KeyCode.MouseRightButton
		elseif key.UserInputType == Enum.UserInputType.MouseButton3 then
			inputCode = Enum.KeyCode.MouseMiddleButton
		else -- Invalid
			return nil
		end
	end
	inputCode = inputCode.Name

	-- GUI quick key checks
	if processed == false then
		if inputCode == keybinds["OpenClipboard"] then
			plr.PlayerGui:WaitForChild("Clipboard"):WaitForChild("Tween"):WaitForChild("TweenIn"):Fire()
		elseif inputCode == keybinds["OpenSettings"] then
			plr.PlayerGui:WaitForChild("Menus"):WaitForChild("Settings"):WaitForChild("Tween"):WaitForChild("TweenIn"):Fire()
		elseif inputCode == keybinds["ExtendedBackpack"] then
			-- plr.PlayerGui:WaitForChild("Backpack"):WaitForChild("Backpack"):WaitForChild("ShowOthers"):WaitForChild("Toggle"):Fire()
		end
	end

	-- Jumping update
	if (inputCode == "Space" or inputCode == "ButtonA" or inputCode == "ButtonX") and processed == false then
		jumping = true
		char = plr.Character
		if currentKicks ~= nil and char ~= nil and char:FindFirstChild(currentKicks) and char:FindFirstChild(currentKicks):FindFirstChild("JumpingUpdate") then
			char:FindFirstChild(currentKicks).JumpingUpdate:FireServer(true)
		end
	end

	-- Movement checks
	if processed == false then
		if inputCode == keybinds["Kicks"] and processed == false and not (seals:FindFirstChild("Kicks") and seals.Kicks.Value == true) then
			if currentKicks ~= nil then
				char = plr.Character
				if char:FindFirstChild(currentKicks) then
					local predictor = kicksClient:FindFirstChild(currentKicks)
					if predictor then
						task.spawn(function()
							pcall(function()
								require(predictor).Trigger(char)
							end)
						end)
					end
					if char:FindFirstChild(currentKicks):FindFirstChild("Trigger") then
						char:FindFirstChild(currentKicks).Trigger:FireServer()
					end
				end
			end
		elseif inputCode == keybinds["Dash"] and not (seals:FindFirstChild("Dash") and seals.Dash.Value == true) then
			char = plr.Character
			if char:FindFirstChild("Humanoid") then
				dash(char.Humanoid:GetState())
			end
		elseif inputCode == keybinds["FastFall"] and not (seals:FindFirstChild("Dash") and seals.Dash.Value == true) then
			char = plr.Character
			if char:FindFirstChild("Humanoid") then
				dash(char.Humanoid:GetState(), true)
			end
		elseif inputCode == keybinds["Parry"] and not (seals:FindFirstChild("Sugarcoater") and seals.Sugarcoater.Value == true) then
			plr.PlayerGui:WaitForChild("Sugarcoater"):WaitForChild("ParryEvent"):FireServer()
		end
	end

	-- Tool equip checks
	if processed == true then
		return nil
	end
	if inputCode == keybinds["EquipMelee"] then
		plr.PlayerGui:WaitForChild("Backpack"):WaitForChild("LocalHandler"):WaitForChild("EquipTool"):Fire(
			"Melee"
		)
	elseif inputCode == keybinds["EquipRanged1"] then
		plr.PlayerGui:WaitForChild("Backpack"):WaitForChild("LocalHandler"):WaitForChild("EquipTool"):Fire(
			"Ranged"
		)
	elseif inputCode == keybinds["EquipRanged2"] then
		plr.PlayerGui:WaitForChild("Backpack"):WaitForChild("LocalHandler"):WaitForChild("EquipTool"):Fire(
			"Ranged2"
		)
	elseif inputCode == keybinds["EquipSpecial"] then
		plr.PlayerGui:WaitForChild("Backpack"):WaitForChild("LocalHandler"):WaitForChild("EquipTool"):Fire(
			"Special"
		)
	end

	-- Attack checks
	tool = char:FindFirstChildOfClass("Tool")
	if tool == nil or tool:FindFirstChild("Attack") == nil then
		return nil -- No tool for attack checks
	end
	local pos = tool:FindFirstChild("FirePart")
	local hit = nil
	if pos then -- For ranged attack firing stuff
		pos = pos.Position
		hit = getHit()
	end

	local action = nil
	for name, v in pairs(states) do
		if keybinds[name] == inputCode then
			action = name
			break
		end
	end
	if action == nil then
		return nil
	end

	tool.Attack:FireServer(action, true, pos, hit)
	states[action] = true

	if keybinds["Reload"] == inputCode then
		tool.Attack:FireServer("Reload", true, pos, hit)
	end
end

uis.InputBegan:Connect(onInput)

function stopInput(key, processed)
	if keybinds == nil then
		return nil -- No keybinds yet
	end
	-- Find the ACTUAL input of the player
	local inputCode = key.KeyCode
	if inputCode == Enum.KeyCode.Unknown then -- Mouse input?
		if key.UserInputType == Enum.UserInputType.Touch or key.UserInputType == Enum.UserInputType.MouseButton1 then
			inputCode = Enum.KeyCode.MouseLeftButton
		elseif key.UserInputType == Enum.UserInputType.MouseButton2 then
			inputCode = Enum.KeyCode.MouseRightButton
		elseif key.UserInputType == Enum.UserInputType.MouseButton3 then
			inputCode = Enum.KeyCode.MouseMiddleButton
		else -- Invalid
			return nil
		end
	end
	inputCode = inputCode.Name

	-- Jumping update (released)
	if inputCode == "Space" or inputCode == "ButtonA" or inputCode == "ButtonX" then
		jumping = false
		char = plr.Character
		if currentKicks ~= nil and char ~= nil and char:FindFirstChild(currentKicks) and char:FindFirstChild(currentKicks):FindFirstChild("JumpingUpdate") then
			char:FindFirstChild(currentKicks).JumpingUpdate:FireServer(false)
		end
	end

	-- Kicks release (for hold-based abilities, e.g. Slide Soles)
	if inputCode == keybinds["Kicks"] and not (seals:FindFirstChild("Kicks") and seals.Kicks.Value == true) then
		char = plr.Character
		if currentKicks ~= nil and char ~= nil and char:FindFirstChild(currentKicks) and char:FindFirstChild(currentKicks):FindFirstChild("Release") then
			char:FindFirstChild(currentKicks).Release:FireServer()
		end
	end

	if processed == true then
		return nil
	end
	tool = char:FindFirstChildOfClass("Tool")
	if tool == nil or tool:FindFirstChild("Attack") == nil then
		return nil -- No tool for attack checks
	end
	local pos = tool:FindFirstChild("FirePart")
	if pos then -- For ranged attack firing stuff
		pos = pos.Position
	end

	local action = nil
	for name, v in pairs(states) do
		if keybinds[name] == inputCode then
			action = name
			break
		end
	end
	if action == nil then
		return nil
	end

	tool.Attack:FireServer(action, false, pos)
	states[action] = false

	if keybinds["Reload"] == inputCode then
		tool.Attack:FireServer("Reload", false, pos)
	end
end

uis.InputEnded:Connect(stopInput)

function charAdd(y)
	char = y
	local toolCheck = char.ChildAdded:Connect(refire)
	local toolUncheck = char.ChildRemoved:Connect(function(obj)
		if tool == obj then
			tool = nil
		end
	end)

	for i, obj in ipairs(char:GetDescendants()) do
		if pcall(function() obj.CanCollide = obj.CanCollide end) == true then
			hitParams:AddToFilter(obj)
		end
	end
	char.DescendantAdded:Connect(function(obj)
		if pcall(function() obj.CanCollide = obj.CanCollide end) == true then
			hitParams:AddToFilter(obj)
		end
	end)

	local connect = char:WaitForChild("Humanoid").StateChanged:Connect(update)
	char.Destroying:Connect(function()
		connect:Disconnect()
		toolCheck:Disconnect()
		toolUncheck:Disconnect()
	end)
end

plr.CharacterAdded:Connect(charAdd)
charAdd(char)

function onStep(dt)
	local hit = getHit()
	if plr:FindFirstChild("MouseHit") then
		plr.MouseHit.Value = hit.Position
		rStorage.Parent:WaitForChild("Events"):WaitForChild("MousePos"):FireServer(hit.Position)
	end
	if tool == nil or tool:FindFirstChild("FirePart") == nil then return nil end

	local pos = tool.FirePart.Position
	tool.SetPos:FireServer(pos, hit) -- Only update positions
end

game:GetService("RunService").Heartbeat:Connect(onStep)