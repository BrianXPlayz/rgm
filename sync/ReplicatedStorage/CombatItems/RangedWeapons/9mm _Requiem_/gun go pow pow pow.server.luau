local tool = script.Parent
local iModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))
local info = iModule:GetItem(tool.Name)
local cooldowns = iModule:GetCooldowns(tool.Name)
local attacks = info.Attacks
cooldowns["Reload"] = info.Stats["Reload Time"]

local magazine = info.Stats.Magazine
local ammo = magazine
tool.Ammo.Value = magazine
tool.Ammo:SetAttribute("MaxValue", magazine)

local animFolder = game:GetService("ReplicatedStorage").CombatItems.Animations
local buff = require(game:GetService("ReplicatedStorage").Modules.Buffers)
local kbEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Keybinds")
local plr = tool.Parent.Parent

repeat
	task.wait()
until tool.Parent:FindFirstChild("Humanoid") ~= nil
local char = tool.Parent
local isPlayer = game:GetService("Players"):GetPlayerFromCharacter(char) ~= nil
if not isPlayer then
	plr = tool.Parent
	char = tool.Parent
end

local animator = char.Humanoid:FindFirstChild("Animator")
if animator == nil then
	animator = Instance.new("Animator")
	animator.Parent = char.Humanoid
end
local track = animator:LoadAnimation(animFolder:WaitForChild("Reload (Light)"))

local canAttack = char:WaitForChild("CharacterHandler"):WaitForChild("StateManager"):WaitForChild("ActionStates").CanAttack

local lastUsed = { -- For Ultimates set it to os.clock()
	Attack = 0,
	Reload = 0,
	Ability1 = 0
}
local pos = nil
local target = nil
local states = {
	Attack = false,
	Ability1 = false,
	Ability2 = false,
	Ability3 = false,
	Ultimate = false,
	Reload = false
}

function cancelWait(timer, state)
	local lastClock = os.clock()
	if os.clock() - lastClock <= timer then
		if char.CharacterState.Value ~= state then
			task.wait() -- 1F forgiveness
		end
		repeat
			task.wait()
		until os.clock() - lastClock > timer or char.CharacterState.Value ~= state
	end
end

function setCooldown(key, val)
	lastUsed[key] = val
	if isPlayer then
		kbEvents.UpdateProperty:FireClient(plr, key, "LastUsed", val, tool)
	end
end

function fire(state)
	if state == false then -- Input released
		return nil
	end
	if canAttack.Value == true and game.Workspace:GetServerTimeNow() - lastUsed["Attack"] >= cooldowns["Attack"] then
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and ammo > 0 then
				setCooldown("Attack", game.Workspace:GetServerTimeNow())
				ammo = ammo - 1
				local animator = char.Humanoid:FindFirstChild("Animator")
				if animator == nil then
					animator = Instance.new("Animator")
					animator.Parent = char.Humanoid
				end
				
				tool.Ammo.Value = ammo
				local clone = buff:GetBullet(plr)
				clone.Color = Color3.new(0, 1, 1)
				clone.Trail.Color = ColorSequence.new(Color3.new(0, 1, 1))
				clone.CFrame = CFrame.new(pos, target.Position) * CFrame.Angles(0, math.rad(90), 0)
				tool.Handle.Shoot:Play()
				tool.FirePart.MuzzleFlash:Emit(1)
				iModule:InitBullet(plr, tool.Name, "Attack", clone)
				
				if ammo <= 0 then
					reloadGun()
				end
			elseif char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Reload"] >= cooldowns["Reload"] then
				reloadGun()
			end
		end
	end
end

function ability1(state)
	if state == false then -- Input released
		return nil
	end
	if canAttack.Value == true and game.Workspace:GetServerTimeNow() - lastUsed["Ability1"] >= cooldowns["Ability1"] then
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and ammo > 1 then
				setCooldown("Ability1", game.Workspace:GetServerTimeNow())
				
				local stored = ammo
				ammo = 0
				local animator = char.Humanoid:FindFirstChild("Animator")
				if animator == nil then
					animator = Instance.new("Animator")
					animator.Parent = char.Humanoid
				end
				
				tool.Ammo.Value = ammo
				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				tool.Handle.Charge:Play()
				tool.FirePart.Charge.Enabled = true
				cancelWait(stored * 0.05, "Startup")
				tool.FirePart.Charge.Enabled = false
				tool.Handle.Charge:Stop()
				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					if tool.Parent ~= char then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
				tool.Handle.ChargeShot:Play()
				tool.FirePart.Wave:Emit(1)
				tool.FirePart.Wave2:Emit(1)
				tool.FirePart.MuzzleFlash:Emit(1)
				
				task.wait(plr:GetNetworkPing())
				local clone = buff:GetBullet(plr)
				clone.Color = Color3.new(1, 0, 1)
				clone.Trail.Color = ColorSequence.new(Color3.new(1, 0, 1))
				clone.CFrame = CFrame.new(pos, target.Position) * CFrame.Angles(0, math.rad(90), 0)
				iModule:InitBullet(plr, tool.Name, "Ability1", clone)
				clone:SetAttribute("Speed", clone:GetAttribute("Speed") + (20 * stored))
				clone:SetAttribute("Antigrav", clone:GetAttribute("Antigrav"))
				clone:SetAttribute("HeadshotMulti", clone:GetAttribute("HeadshotMulti"))
				clone:SetAttribute("Damage", clone:GetAttribute("Damage") + (8 * stored))
				clone:SetAttribute("Pierces", math.floor(0.25 * stored))
				clone.CanQuery = true
				clone.CanTouch = true
				clone:SetAttribute("LinkedClient", true)
				if ammo <= 0 then
					reloadGun()
				end
			elseif char.Humanoid.Health > 0 then
				reloadGun()
			end
		end
	end
end

function reloadGun(state)
	if state == false then -- Input released
		return nil
	end
	if canAttack.Value == true then
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and ammo < magazine then
				setCooldown("Reload", game.Workspace:GetServerTimeNow())
				ammo = 0
				
				tool.Handle.Reload:Play()
				local duration = 0.66/info.Stats["Reload Time"]
				track:Play(0.1, 100, duration)
				cancelWait(info.Stats["Reload Time"], "Idle")
				if char.CharacterState.Value == "Idle" and tool.Parent == char then
					ammo = magazine
					tool.Ammo.Value = ammo
					char.CharacterHandler.StateManager.SetState:Fire("Idle")
				else
					setCooldown("Reload", 0)
				end
				track:Stop()
			end
		end
	end
end

local functions = {
	Attack = fire,
	Ability1 = ability1,
	Reload = reloadGun
}
if isPlayer then
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Fire", "Attack", cooldowns["Attack"], nil, tool)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Reload", "Reload", info.Stats["Reload Time"], nil, tool)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Divine Purge 「NOW!」", "Ability1", cooldowns["Ability1"], nil, tool)
	kbEvents:WaitForChild("UpdateProperty") -- prevents stuff
end
function onAttack(pl, aType, state, position, a1, a2)
	if pl ~= plr then
		return nil
	end
	if position then
		pos = position
	end
	if a1 then
		target = a1
	end
	if states[aType] == nil then
		return nil -- Invalid!
	end

	if states[aType] == not state and functions[aType] then
		states[aType] = state
		-- Execute an attack
		task.spawn(functions[aType], states[aType], a1, a2)
	end
end
tool.Attack.OnServerEvent:Connect(onAttack)
tool.AttackServer.Event:Connect(onAttack)

function setPos(pl, position, a1)
	if pl ~= plr then
		return nil
	end
	if position then
		pos = position
	end
	if a1 then
		target = a1
	end
end
tool.SetPos.OnServerEvent:Connect(setPos)

function refire()
	-- Called to resume any attack chains left behind, for example
	-- After parrying
	for aType, val in pairs(states) do
		if functions[aType] == nil then
			continue -- This weapon doesn't have that function
		end
		-- Check if buffer is necessary
		if val == true then
			if aType == "Attack" and game.Workspace:GetServerTimeNow() - lastUsed["Attack"] < cooldowns["Attack"] then
				repeat
					task.wait()
				until states[aType] == false or game.Workspace:GetServerTimeNow() - lastUsed["Attack"] >= cooldowns["Attack"]
			elseif aType == "Ultimate" and game.Workspace:GetServerTimeNow() - lastUsed["Ultimate"] < cooldowns["Ultimate"] then
				repeat
					task.wait()
				until states[aType] == false or game.Workspace:GetServerTimeNow() - lastUsed["Ultimate"] >= cooldowns["Ultimate"]
			elseif aType ~= "Attack" and game.Workspace:GetServerTimeNow() - lastUsed[aType] < cooldowns[aType] then
				repeat
					task.wait()
				until states[aType] == false or game.Workspace:GetServerTimeNow() - lastUsed[aType] >= cooldowns[aType]
			end
		end
		task.spawn(functions[aType], val)
		if val == true then
			-- Only restart the lightest action.
			break
		end
	end
end
tool.Refire.Event:Connect(refire)