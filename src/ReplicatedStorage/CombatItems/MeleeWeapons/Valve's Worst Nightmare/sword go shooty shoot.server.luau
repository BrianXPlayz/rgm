local animFolder = game:GetService("ReplicatedStorage"):WaitForChild("CombatItems"):WaitForChild("Animations")
local specFolder = animFolder:WaitForChild("Faker's Gohei")
local sStorage = game:GetService("ServerStorage")
local rStorage = game:GetService("ReplicatedStorage")
local ts = game:GetService("TweenService")
local buff = require(game:GetService("ReplicatedStorage").Modules.Buffers)
local kbEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Keybinds")
local cValues = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()

local tool = script.Parent
local iModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))
local info = iModule:GetItem(tool.Name)
local cooldowns = iModule:GetCooldowns(tool.Name)
local attacks = info.Attacks

local plr = tool.Parent.Parent
repeat
	task.wait()
until tool.Parent:FindFirstChild("Humanoid") ~= nil
local char = tool.Parent

local isPlayer = game:GetService("Players"):GetPlayerFromCharacter(char) ~= nil
if not isPlayer then
	plr = char
end

local animator = char.Humanoid:FindFirstChild("Animator")
if animator == nil then
	animator = Instance.new("Animator")
	animator.Parent = char.Humanoid
end
local animations = {
	Windup = animator:LoadAnimation(animFolder:WaitForChild("Windup (1-Hand) (Right)")),
	Swing1 = animator:LoadAnimation(animFolder:WaitForChild("Swing 1 (1-Hand)")),
	Swing2 = animator:LoadAnimation(animFolder:WaitForChild("Swing 2 (1-Hand)")),
	Lunge = animator:LoadAnimation(animFolder:WaitForChild("Lunge (1-Hand)")),
	Launch = animator:LoadAnimation(animFolder:WaitForChild("Swing (1-Hand) (Launch)")),
	Spike = animator:LoadAnimation(animFolder:WaitForChild("Swing (1-Hand) (Spike)")),
}

local combo = 1
local lastUsed = { -- For Ultimates set it to os.clock()
	Attack = 0,
	Ability1 = 0,
	Ability2 = 0,
	Ability3 = 0,
	Ultimate = 0,
}
local pos = nil
local states = {
	Attack = false,
	Ability1 = false,
	Ability2 = false,
	Ability3 = false,
	Ultimate = false
}

local canAttack = char:WaitForChild("CharacterHandler"):WaitForChild("StateManager"):WaitForChild("ActionStates").CanAttack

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
		kbEvents.UpdateProperty:FireClient(plr, key, "LastUsed", val, script.Parent)
	end
end

function fTime(aName, state, hitNum, variant) -- Return a frame duration
	if type(hitNum) ~= "number" then
		hitNum = 1 -- Default to 1st hit
	end
	if attacks[aName] == nil then
		return 0
	end

	if variant and attacks[aName].Frames[variant] then -- attack variant
		if attacks[aName].Frames[variant][hitNum] and attacks[aName].Frames[variant][hitNum][state] then
			return attacks[aName].Frames[variant][hitNum][state] / 60
		end
		-- If this doesn't work it will default to the non-variant if it exists
	end

	if attacks[aName].Frames[hitNum] == nil or attacks[aName].Frames[hitNum][state] == nil then
		return 0 -- Don't say it
	end

	return attacks[aName].Frames[hitNum][state] / 60
end

function dash(magnitude, dashTime, recTime) -- Stuff
	local function actual()
		if math.abs(magnitude) > cValues.SpeedCap then
			local ratio = math.abs(magnitude)/cValues.SpeedCap
			magnitude /= ratio -- Set to hard cap
		end
		local linearVel = Instance.new("LinearVelocity")
		local attach = Instance.new("Attachment")
		attach.Parent = char.PrimaryPart
		linearVel.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		linearVel.MaxAxesForce = Vector3.new(80000, 0, 80000)
		linearVel.RelativeTo = Enum.ActuatorRelativeTo.Attachment0 -- Ensures proper dash UNLIKE LAST TIME
		linearVel.VectorVelocity = Vector3.new(0, 0, -1 * magnitude)
		linearVel.Attachment0 = attach
		linearVel.Parent = char.PrimaryPart
		
		local origin = os.clock()
		local cancelled = false
		local connect = char.CharacterHandler.MomentumController.CancelSlowdown.Event:Once(function()
			cancelled = true
		end)
		repeat
			task.wait()
		until os.clock() - origin >= dashTime or cancelled
		linearVel:Destroy()
		attach:Destroy()
		if not cancelled then -- Prevents a reducespeed from firing when already cancelled
			char.CharacterHandler.MomentumController.ReduceSpeed:Fire(0, recTime)
		end
	end
	task.spawn(actual)
end

function fire(state)
	if state == false then -- Input released
		return nil
	end
	if canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Attack"] >= cooldowns["Attack"] then
				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				local tracks = char.Humanoid.Animator:GetPlayingAnimationTracks()
				for _, v in tracks do
					v:Stop() 
				end

				local track = animations["Swing"..tostring(combo)] -- Loads a combo specific animation

				-- Swaps animations
				if combo == 2 then
					combo = 1
				else
					combo = 2
				end
				local altTrack = animations["Swing"..tostring(combo)]

				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				-- Find attack variant and direction
				local mDirection = nil
				local airborne = (char:FindFirstChild("Airborne") and char.Airborne.Value == true)
				local angle = 90
				local function setAngle()
					mDirection = char.Humanoid.MoveDirection
					local pVector = nil
					if mDirection.Magnitude <= 0.01 and not isPlayer then
						if char.Humanoid.WalkToPoint then
							mDirection = (char.Humanoid.WalkToPoint - char.PrimaryPart.Position).Unit
						elseif char.Humanoid.WalkToPart then
							mDirection = (char.Humanoid.WalkToPart.Position - char.PrimaryPart.Position).Unit
						end
					end
					if mDirection.Magnitude > 0.01 then
						pVector = char.PrimaryPart.CFrame:PointToObjectSpace(char.PrimaryPart.Position + mDirection) * Vector3.new(1, 0, 1)
						angle = math.atan2(pVector.Z, pVector.X)
						angle = math.deg(angle) + 90 -- correct it a bit
					end
					if angle > 180 then
						angle = angle - 360
					end
					if math.abs(angle) >= 135 then
						track = animations["Launch"]
					elseif math.abs(angle) <= 45 and airborne then
						track = animations["Spike"]
					end
				end

				local startup = fTime("Attack", "Startup")
				if game.Workspace:GetServerTimeNow() - lastUsed["Attack"] <= (cooldowns["Attack"] + 0.2) then -- Chained M1s
					startup = fTime("ChainAttack", "Startup")
				end
				-- Startup (Windup)
				animations["Windup"]:Play(0.05, 1, 2) -- Faster and weighted more
				cancelWait(math.max(startup - 0.05, 0), "Startup")
				animations["Windup"]:Stop(0.001) -- Stops the animation
				altTrack:Stop(0) -- Stop old animation
				-- 0.05s of preswing
				tool.ParticlePart.Trail.Enabled = true
				setAngle()
				track:Play(0, 2)
				cancelWait(0.05, "Startup")

				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					tool.ParticlePart.Trail.Enabled = false
					track:Stop()
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end

				-- Attacking phase
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				setCooldown("Attack", game.Workspace:GetServerTimeNow())
				tool.SoundPart.Swing:Play()

				local aName = "Attack"
				local variant = "Grounded"
				if airborne then
					variant = "Aerial"
				end
				if math.abs(angle) <= 45 then -- Power
					aName = "PowerAttack"
					dash(47, 0.1, fTime("Attack", "Attacking") + fTime("Attack", "Recovery")) -- 3x Speed
				elseif math.abs(angle) >= 135 then -- Launcher
					aName = "UpAttack"
					dash(32, 0.1, fTime("Attack", "Attacking") + fTime("Attack", "Recovery")) -- 3x Speed
				else
					dash(22, 0.1, fTime("Attack", "Attacking") + fTime("Attack", "Recovery")) -- 3x Speed
				end

				local clone = iModule:CreateHitbox(plr, tool.Name, aName, char.PrimaryPart, 1, variant)
				local tipper = iModule:CreateHitbox(plr, tool.Name, aName, char.PrimaryPart, 2, variant)
				-- Change properties based on attack variant
				local rDuration = fTime(aName, "Recovery", 1, variant)
				local aDuration = fTime(aName, "Attacking", 1, variant)
				if tipper then
					tipper.Color = Color3.new(0, 1, 0)
				end
				tool.Charge.Value += 1
				if tool.Charge.Value == 3 then -- a SHOCKING outcome
					clone:SetAttribute("Damage", clone:GetAttribute("Damage") * 2)
					clone:SetAttribute("Knockback", clone:GetAttribute("Knockback") * 2)
					if tipper then
						tipper:SetAttribute("Damage", tipper:GetAttribute("Damage") * 2)
						tipper:SetAttribute("Knockback", tipper:GetAttribute("Knockback") * 2)
					end
					tool.SoundPart.Shock:Play()
					tool.ParticlePart.ChargeParticles.Enabled = false
				elseif tool.Charge.Value == 2 then -- foreshadowing a SHOCKING surprise
					tool.SoundPart.Charge:Play()
					tool.ParticlePart.ChargeParticles.Enabled = true
				end

				cancelWait(aDuration, "Attacking")
				if tool.Charge.Value >= 3 then
					tool.Charge.Value = 0 -- Reset charge
				end
				
				clone.DisableHitbox:Fire()
				if tipper then
					tipper.DisableHitbox:Fire()
				end
				if char.CharacterState.Value ~= "Attacking" then -- No cancel
					tool.ParticlePart.Trail.Enabled = false
					track:Stop(0)
					setCooldown("Attack", 0)
					return nil
				end

				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				cancelWait(rDuration, "Recovery")

				tool.ParticlePart.Trail.Enabled = false
				track:Stop()
				if char.CharacterState.Value ~= "Recovery" then -- No cancel
					setCooldown("Attack", 0)
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Idle")

				repeat
					task.wait()
				until game.Workspace:GetServerTimeNow() - lastUsed["Attack"] >= cooldowns["Attack"]
				if states["Attack"] == true then -- Held down! Attack again
					fire(true)
					return nil
				end
				task.wait(0.2)
				if game.Workspace:GetServerTimeNow() - lastUsed["Attack"] >= cooldowns["Attack"] then
					-- Reset combo
					combo = 1
				end
			end
		end
	end
end

function oneTwo(state)
	if state == false then -- Input released
		return nil
	end
	-- Ability 1: One-Two Slash
	-- Two single hits, one dash.
	if canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Ability1"] > cooldowns["Ability1"] then
				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				local animator = char.Humanoid:FindFirstChild("Animator")
				if animator == nil then
					animator = Instance.new("Animator")
					animator.Parent = char.Humanoid
				end
				local tracks = char.Humanoid.Animator:GetPlayingAnimationTracks()
				for _, v in tracks do
					v:Stop() 
				end
				
				animations["Windup"]:Play(0.05, 1, 2) -- Faster and weighted more
				cancelWait(fTime("Ability1", "Startup") - 0.05, "Startup")
				animations["Windup"]:Stop(0.001) -- Stops the animation
				animations["Swing1"]:Play(0.05, 2, 5)
				cancelWait(0.05, "Startup")
				setCooldown("Ability1", game.Workspace:GetServerTimeNow())
				tool.ParticlePart.Trail.Enabled = true
				
				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					tool.ParticlePart.Trail.Enabled = false
					animations["Swing1"]:Stop()
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				
				for i = 1, 2 do
					char.CharacterHandler.StateManager.SetState:Fire("Attacking")
					dash(32, 0.1, 0)

					local clone = iModule:CreateHitbox(plr, tool.Name, "Ability1", char.PrimaryPart, i)
					tool.SoundPart.OneTwo:Play()
					animations["Swing"..tostring(i)]:Play(0, 4, 5)

					tool.Charge.Value += 1
					if tool.Charge.Value == 3 then -- a SHOCKING outcome
						clone:SetAttribute("Damage", clone:GetAttribute("Damage") * 2)
						clone:SetAttribute("Knockback", clone:GetAttribute("Knockback") * 2)
						tool.SoundPart.Shock:Play()
						tool.ParticlePart.ChargeParticles.Enabled = false
					elseif tool.Charge.Value == 2 then -- foreshadowing a SHOCKING surprise
						tool.SoundPart.Charge:Play()
						tool.ParticlePart.ChargeParticles.Enabled = true
					end

					cancelWait(fTime("Ability1", "Attacking", i), "Attacking")
					clone.DisableHitbox:Fire()
					if tool.Charge.Value >= 3 then
						tool.Charge.Value = 0
					end
					animations["Swing"..tostring(i)]:Stop()
					if char.CharacterState.Value ~= "Attacking" then -- Cancel
						tool.ParticlePart.Trail.Enabled = false
						char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
						return nil
					end
				end
				
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				cancelWait(fTime("Ability1", "Recovery", 2), "Recovery")
				tool.ParticlePart.Trail.Enabled = false
				animations["Swing2"]:Stop()
				if char.CharacterState.Value ~= "Recovery" then -- Cancel
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				-- Insert unstun data
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
			end
		end
	end
end

function superCut(state)
	if state == false then -- Input released
		return nil
	end
	-- Ability 2: Essence Of The Forgotten
	-- The storm that is approaching.
	if canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Ability2"] > cooldowns["Ability2"] then
				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				local animator = char.Humanoid:FindFirstChild("Animator")
				if animator == nil then
					animator = Instance.new("Animator")
					animator.Parent = char.Humanoid
				end
				local tracks = char.Humanoid.Animator:GetPlayingAnimationTracks()
				for _, v in tracks do
					v:Stop() 
				end
				
				-- RED flash means unparryable
				char.Head.AttackWarn:Emit(1)

				animations["Windup"]:Play(0.05, 2, 4) -- Faster and weighted more
				cancelWait(fTime("Ability2", "Startup") - 0.05, "Startup")
				animations["Windup"]:Stop() -- Stops the animation
				animations["Lunge"]:Play(0, 5)
				cancelWait(0.05, "Startup")
				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					animations["Lunge"]:Stop()
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				setCooldown("Ability2", game.Workspace:GetServerTimeNow())
				
				tool.ParticlePart.Trail.Enabled = true
				dash(75, 0.1, fTime("Ability2", "Recovery") + 0.1) -- 5x Speed

				local clone = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart)
				local tipper = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, 2)
				tipper.Color = Color3.new(0, 1, 0)
				
				tool.Charge.Value += 1
				if tool.Charge.Value == 3 then -- a SHOCKING outcome
					clone:SetAttribute("Damage", clone:GetAttribute("Damage") * 2)
					clone:SetAttribute("Knockback", clone:GetAttribute("Knockback") * 2)
					tool.SoundPart.Shock:Play()
					tool.ParticlePart.ChargeParticles.Enabled = false
				elseif tool.Charge.Value == 2 then -- foreshadowing a SHOCKING surprise
					tool.SoundPart.Charge:Play()
					tool.ParticlePart.ChargeParticles.Enabled = true
				end
				tool.SoundPart.SuperSwing:Play()
				
				cancelWait(fTime("Ability2", "Attacking"), "Attacking")
				clone.DisableHitbox:Fire()
				tipper.DisableHitbox:Fire()
				if char.CharacterState.Value ~= "Attacking" then -- No cancel
					tool.ParticlePart.Trail.Enabled = false
					animations["Lunge"]:Stop()
					return nil
				end
				
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				tool.ParticlePart.Trail.Enabled = false
				animations["Lunge"]:Stop()
				cancelWait(fTime("Ability2", "Recovery"), "Recovery")
				if tool.Charge.Value >= 3 then
					tool.Charge.Value = 0
				end
				if char.CharacterState.Value ~= "Recovery" then -- Cancel
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				-- Insert unstun data
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
			end
		end
	end
end

local functions = {
	Attack = fire,
	Ability1 = oneTwo,
	Ability2 = superCut,
}
if isPlayer then
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Swing", "Attack", cooldowns["Attack"], nil, script.Parent)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "One-Two Slash", "Ability1", cooldowns["Ability1"], nil, script.Parent)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Essence Of The Forgotten", "Ability2", cooldowns["Ability2"], nil, script.Parent)
	kbEvents:WaitForChild("UpdateProperty") -- prevents stuff
end
function onAttack(pl, aType, state, position, a1, a2)
	if pl ~= plr then
		return nil
	end
	if states[aType] == nil then
		return nil -- Invalid!
	end
	if position then
		pos = position
	end

	if states[aType] == not state and functions[aType] then
		states[aType] = state
		-- Execute an attack
		task.spawn(functions[aType], states[aType], a1, a2)
	end
end
script.Parent.Attack.OnServerEvent:Connect(onAttack)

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
script.Parent.Refire.Event:Connect(refire)