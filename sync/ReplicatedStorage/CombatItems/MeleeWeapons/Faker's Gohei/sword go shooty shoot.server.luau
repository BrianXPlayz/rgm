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
	Launch = animator:LoadAnimation(animFolder:WaitForChild("Swing (1-Hand) (Launch)")),
	Spike = animator:LoadAnimation(animFolder:WaitForChild("Swing (1-Hand) (Spike)")),
	Spin = animator:LoadAnimation(animFolder:WaitForChild("Parry Spin")),
	Recover = animator:LoadAnimation(animFolder:WaitForChild("Swing 1 (1-Hand)")),
	KickWindup = animator:LoadAnimation(specFolder:WaitForChild("Kick Windup")),
	Kick = animator:LoadAnimation(specFolder:WaitForChild("Kick")),
	UltWindup = animator:LoadAnimation(specFolder:WaitForChild("Ult Windup")),
	UltActivate = animator:LoadAnimation(specFolder:WaitForChild("Ult Activate")),
	UltSCharge = animator:LoadAnimation(specFolder:WaitForChild("Ult Swing Charge")),
	UltSwing = animator:LoadAnimation(specFolder:WaitForChild("Ult Swing")),
}

local combo = 1
local lastUsed = { -- For Ultimates set it to os.clock()
	Attack = 0,
	Ability1 = 0,
	Ability2 = 0,
	Ultimate = os.clock() - cooldowns["Ultimate"]
}
local pos = nil
local states = {
	Attack = false,
	Ability1 = false,
	Ability2 = false,
	Ability3 = false,
	Ultimate = false
}

local ready = true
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

function dashVector(dir: Vector3, dashTime)
	local linearVel = Instance.new("LinearVelocity")
	local attach = Instance.new("Attachment")
	attach.Parent = char.PrimaryPart
	linearVel.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	linearVel.MaxForce = 80000
	linearVel.RelativeTo = Enum.ActuatorRelativeTo.World -- Ensures proper dash UNLIKE LAST TIME
	linearVel.VectorVelocity = dir
	linearVel.Attachment0 = attach
	linearVel.Parent = char.PrimaryPart
	task.wait(dashTime)
	linearVel:Destroy()
	attach:Destroy()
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
				tool.Handle.Swing:Play()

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

				cancelWait(aDuration, "Attacking")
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

local spinning = false

function spin(state)
	if state == true and canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Ability1"] > cooldowns["Ability1"] then
				if spinning == false and states["Ability1"] == true then -- Spin spin spin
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

					animations["Windup"]:Play(0.05, 1, 2) -- Faster and weighted more
					cancelWait(fTime("Ability1", "Startup"), "Startup")
					animations["Windup"]:Stop(0.001) -- Stops the animation
					animations["Spin"]:Play(0.05, 2)
					if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
						animations["Spin"]:Stop()
						if char.CharacterState.Value == "Startup" then
							char.CharacterHandler.StateManager.SetState:Fire("Idle")
						end
						return nil
					end
					spinning = true
					
					setCooldown("Ability1", game.Workspace:GetServerTimeNow())
					script.Parent.Handle.Tornado:Play()
					char.CharacterHandler.EffectsManager.Inflict:Fire("Float", 9, 5)
					script.Parent.ParticlePart.Trail.Enabled = true
					char.CharacterHandler.StateManager.SetState:Fire("Attacking")
					local clone = iModule:CreateHitbox(plr, tool.Name, "Ability1", char.PrimaryPart)
					
					local lastClock = os.clock()
					repeat
						task.wait()
					until os.clock() - lastClock >= fTime("Ability1", "Attacking") or char.CharacterState.Value ~= "Attacking" or spinning == false
					clone.DisableHitbox:Fire()
					script.Parent.Handle.Tornado:Stop()
					
					if char.CharacterState.Value ~= "Attacking" then -- Cancel
						animations["Spin"]:Stop()
						char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
						return nil
					end
					char.CharacterHandler.StateManager.SetState:Fire("Recovery")
					clone.Transparency = 1
					animations["Spin"]:Stop(0.5)
					animations["Recover"]:Play(0.5, 5)
					cancelWait(fTime("Ability1", "Recovery"), "Recovery")
					char.CharacterHandler.EffectsManager.Clear:Fire("Float")
					script.Parent.ParticlePart.Trail.Enabled = false
					if char.CharacterState.Value ~= "Recovery" then -- No cancel
						spinning = false
						char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
						animations["Recover"]:Stop()
						return nil
					end
					animations["Recover"]:Stop()
					-- Insert unstun data
					spinning = false
					char.CharacterHandler.StateManager.SetState:Fire("Idle")
				end
			end
		end
	elseif state == false and spinning == true and states["Ability1"] == false then
		char.CharacterHandler.EffectsManager.Clear:Fire("Float")
		spinning = false
	end
end

function kickCombo(state)
	if state == false then -- Input released
		return nil
	end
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
				
				local pClone = rStorage.Particles.AscensionKick:Clone()
				pClone:PivotTo(char.PrimaryPart.CFrame)
				local weldP = Instance.new("WeldConstraint")
				weldP.Part0 = char.PrimaryPart
				weldP.Part1 = pClone.DashPart
				weldP.Parent = char.PrimaryPart
				pClone.Parent = game.Workspace
				script.Parent.Handle.KickCharge:Play()
				animations["KickWindup"]:Play(0.05, 1, 1) -- Faster and weighted more
				cancelWait(fTime("Ability2", "Startup"), "Startup")
				animations["KickWindup"]:Stop(0.001) -- Stops the animation

				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					script.Parent.Handle.KickCharge:Stop()
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					pClone:Destroy()
					weldP:Destroy()
					return nil
				end
				setCooldown("Ability2", game.Workspace:GetServerTimeNow())
				
				animations["Kick"]:Play(0.05, 2, 1)
				script.Parent.ParticlePart.Trail.Enabled = true

				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
								
				-- First UPWARD ascension kick
				dashVector(Vector3.new(0, 50, 0), 0.1)
				local clone = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, 1)
				pClone.BottomPart.Shockwave:Emit(1)
				cancelWait(fTime("Ability2", "Attacking"), "Attacking")
				clone.DisableHitbox:Fire()
				clone.Transparency = 1
				if char.CharacterState.Value ~= "Attacking" then -- Cancel
					animations["Kick"]:Stop()
					script.Parent.ParticlePart.Trail.Enabled = false
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				
				-- RED flash means unparryable
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				char.Head.AttackWarn:Emit(1)
				cancelWait(fTime("Ability2", "Recovery"), "Recovery")
				if char.CharacterState.Value ~= "Recovery" then -- Cancel
					animations["Kick"]:Stop()
					script.Parent.ParticlePart.Trail.Enabled = false
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				
				-- Second downward kick (frame 25)
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				script.Parent.Handle.KickDown:Play()
				local clone = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, 2)
				local tipper = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, 3)
				tipper.Color = Color3.new(0, 1, 0)
				
				dashVector(Vector3.new(0, -180, 0), 0.1)
				cancelWait(fTime("Ability2", "Attacking", 2), "Attacking")
				clone.DisableHitbox:Fire()
				tipper.DisableHitbox:Fire()
				script.Parent.ParticlePart.Trail.Enabled = false
				pClone.BottomPart.Falling.Enabled = false
				pClone.BottomPart.Falling2.Enabled = false
				if char.CharacterState.Value ~= "Attacking" then -- Cancel
					animations["Kick"]:Stop()
					script.Parent.ParticlePart.Trail.Enabled = false
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				
				-- Insert unstun data
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				cancelWait(fTime("Ability2", "Recovery", 2), "Recovery")
				if char.CharacterState.Value ~= "Recovery" or tool.Parent ~= char then -- Cancel
					if char.CharacterState.Value == "Recovery" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
				task.wait(0.5)
				pClone:Destroy()
				weldP:Destroy()
			end
		end
	end
end

function ultimate(state)
	if state == false then -- Input released
		return nil
	end
	if canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and game.Workspace:GetServerTimeNow() - lastUsed["Ultimate"] > cooldowns["Ultimate"] then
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
				
				script.Parent.ParticlePart.Glow.Enabled = true
				script.Parent.ParticlePart.ChargeInner.Enabled = true
				script.Parent.ParticlePart.Charge.Enabled = true
				script.Parent.Handle.UltCharge:Play()
				animations["UltWindup"]:Play(0.05, 5, 1) -- Faster and weighted more
				
				local orb = nil
				local sDuration = fTime("Ultimate", "Startup")
				task.spawn(function() -- Animate the Yin-Yang Orb
					orb = Instance.new("Part")
					orb.CanCollide = false
					orb.CanTouch = false
					orb.CanQuery = false
					orb.Anchored = false
					orb.Shape = Enum.PartType.Ball
					orb.Size = Vector3.new(0, 0, 0)
					orb.Color = Color3.new(1, 0, 0)
					orb.Material = Enum.Material.SmoothPlastic
					orb.Massless = true
					orb.CFrame = CFrame.new(
						char.LeftHand.CFrame * Vector3.new(0.5, 0, 0),
						char.LeftHand.Position
					)
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = char.LeftHand
					weld.Part1 = orb
					weld.Parent = orb
					orb.Parent = game.Workspace
					
					local tween = ts:Create(orb, TweenInfo.new(sDuration * 10/27, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(1, 1, 1)})
					tween:Play()
					cancelWait(sDuration * 10/27, "Startup")
					weld:Destroy()
					
					-- Ball is now moving in "freefall"
					local placeholder = Instance.new("Vector3Value")
					placeholder.Value = char.PrimaryPart.CFrame:ToObjectSpace(orb.CFrame).Position
					placeholder.Parent = orb -- Relative position from the PrimaryPart CFrame
					tween:Destroy()
					tween = ts:Create(placeholder, TweenInfo.new(sDuration * 9/27, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = Vector3.new(0, 8, -1.5)})
					local tween2 = ts:Create(orb, TweenInfo.new(sDuration * 17/27, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {Size = Vector3.new(4, 4, 4)})
					tween:Play()
					tween2:Play()
					
					local function update()
						orb.Position = char.PrimaryPart.CFrame * placeholder.Value
					end
					local connect = game:GetService("RunService").Stepped:Connect(update)
					cancelWait(sDuration * 9/27, "Startup")
					tween:Destroy()
					tween = ts:Create(placeholder, TweenInfo.new(sDuration * 9/27, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Value = Vector3.new(0, 2, -3.25)})
					tween:Play()
					cancelWait(sDuration * 8/27, "Startup")
					connect:Disconnect()
					if orb then
						orb.Position = char.PrimaryPart.CFrame * Vector3.new(0, 2, -3.25)
						orb.Anchored = true
					end
				end)
				
				cancelWait(sDuration, "Startup")
				animations["UltWindup"]:Stop(0.001) -- Stops the animation
				script.Parent.ParticlePart.Glow.Enabled = false
				script.Parent.ParticlePart.ChargeInner.Enabled = false
				script.Parent.ParticlePart.Charge.Enabled = false

				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					orb:Destroy()
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				script.Parent.Handle.UltActivate:Play()
				script.Parent.Handle.UltActivate2:Play()
				setCooldown("Ultimate", game.Workspace:GetServerTimeNow() - cooldowns["Ultimate"] * 0.7)
				animations["UltActivate"]:Play(0.05, 5, 1)
				script.Parent.ParticlePart.Trail.Enabled = true

				-- Make the actual Yin-Yang orb as a BULLET
				local clone = buff:GetBullet(plr)
				clone.Color = Color3.new(1, 0, 0)
				clone.Shape = Enum.PartType.Ball
				clone.Trail.Color = ColorSequence.new(Color3.new(0, 1, 1))
				clone.CFrame = CFrame.new(char.PrimaryPart.CFrame * Vector3.new(0, 3, -3.25), char.PrimaryPart.CFrame * Vector3.new(0, 3, -5)) * CFrame.Angles(0, math.rad(90), 0)
				iModule:InitBullet(plr, tool.Name, "Ultimate", clone, 1)
				orb.Transparency = 1
				
				-- Go IMMEDIATELY into recovery
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				
				-- Check the hit list EVERY TIME someone is hit,
				-- and activate the cutscene as soon as ANYONE gets hit
				local hitList = nil
				local function onCredited(obj)
					if char == nil or char:FindFirstChild("Humanoid") == nil or char.Humanoid.Health <= 0 then
						return nil
					end
					hitList = clone.GetHits:Invoke()
					-- CreditDamage no longer passes the target directly; recover it via
					-- the hit part's parent character, same as the old "t" argument.
					local target = obj and obj.HitPart and obj.HitPart.Parent or nil
					if #hitList > 0 then
						if table.find(hitList, target) or target == nil then
							char.CharacterHandler.StateManager.SetState:Fire("Ultimate")
							char.CharacterHandler.StateManager.SetLastIdle:Fire("Ultimate")
						end
					end
				end
				local connect = char.CharacterHandler.DamageManager.CreditDamage.Event:Connect(onCredited)
				
				cancelWait(0.75, "Recovery")
				connect:Disconnect()
				onCredited() -- Last check to see if anything registered!
				script.Parent.ParticlePart.Trail.Enabled = false
				if char.CharacterState.Value == "Recovery" then -- NO ult
					orb:Destroy()
					char.CharacterHandler.StateManager.SetState:Fire("Idle")
				else -- oh boyo poyo, someone is about to get cross countered
					setCooldown("Ultimate", game.Workspace:GetServerTimeNow())
					-- Full invincibility for the ENTIRE cutscene
					char.CharacterHandler.EffectsManager.Inflict:Fire("Dodge", 1, 99)
					
					orb.Transparency = 0
					clone.Transparency = 1
					orb.CFrame = clone.CFrame -- essentially replaces the two
					table.insert(hitList, 1, plr)
					for i = 1, 2 do -- Activate all cutscenes
						local hitPlr = game:GetService("Players"):GetPlayerFromCharacter(hitList[i])
						local parts = nil
						if hitList[i].Parent == game:GetService("Players") then
							hitList[i].Character.CharacterHandler.StateManager.SetState:Fire("Ultimate")
							rStorage.CutsceneManagement.StartCutscene:FireClient(hitList[i], "GoheiUlt", hitList)
						else
							hitList[i].CharacterHandler.StateManager.SetState:Fire("Ultimate")
							if hitPlr then
								rStorage.CutsceneManagement.StartCutscene:FireClient(hitPlr, "GoheiUlt", hitList)
							end
						end
					end

					local startTime = os.clock()
					local target = 0
					local bpm = 147
					local beatlength = 60/bpm
					local origin = char.PrimaryPart.CFrame
					local orbPos = orb.Position
					local function syncWait(timer)
						target += timer
						repeat
							task.wait()
						until os.clock() - startTime >= target
					end
					syncWait(1)
					char:PivotTo(CFrame.new(char.PrimaryPart.Position, hitList[2]:GetPivot().Position))
					
					-- Actual ult begins
					syncWait(1)
					-- Animation start
					animations["UltSCharge"]:Play(0.05, 2) -- Faster and weighted more
					syncWait(0.5)
					local outcome = nil
					task.spawn(function() -- in case of pingspike
						if isPlayer then
							outcome = rStorage.Events.QTE:InvokeClient(plr,
								"Normal",
								{
									{"47896", "Ultimate"},
								},
								1, false,
								{
									Prompt = "It's HOME RUN TIME!"
								}
							)
						else
							outcome = true
						end
					end)
					syncWait(1.5)
					if outcome == nil then
						outcome = false
					end
					-- Outcome
					script.Parent.Handle.UltFinalCharge:Play()
					animations["UltSwing"]:Play(0.05, 2)
					local tween = nil
					if outcome == false then
						tween = ts:Create(orb, TweenInfo.new(beatlength * 4, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
							{Position = char.PrimaryPart.CFrame * Vector3.new(0, 0, -2)}
						)
					else
						tween = ts:Create(orb, TweenInfo.new(beatlength * 4, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
							{Position = char.PrimaryPart.CFrame * Vector3.new(2, 0, -2.3)}
						)
					end
					tween:Play()
					syncWait(beatlength * 4)
					-- particles
					script.Parent.Handle.UltFinalSwing:Play()
					syncWait(beatlength * 4)
					-- damage dealt
					tween:Destroy()
					local weldPart = nil
					local owner = nil 
					if outcome == false then
						animations["UltSwing"]:Stop()
						char.CharacterHandler.EffectsManager.Clear:Fire("Dodge")
						owner = hitList[2]
						if hitList[1].Parent == game:GetService("Players") then
							weldPart = hitList[1].Character:GetPivot()
						else
							weldPart = hitList[1]:GetPivot()
						end
						weldPart *= CFrame.Angles(0, math.rad(180), 0)
					else
						owner = hitList[1]
						if hitList[2].Parent == game:GetService("Players") then
							weldPart = hitList[2].Character:GetPivot()
						else
							weldPart = hitList[2]:GetPivot()
						end
						orb.Position = orbPos
						weldPart = CFrame.new(weldPart.Position, char:GetPivot().Position) * CFrame.Angles(0, math.rad(180), 0)
					end
					local finalHit = iModule:CreateHitbox(owner, tool.Name, "Ultimate", weldPart, 2)
					tween = ts:Create(orb, TweenInfo.new(0.5, 0), {Transparency = 1})
					tween:Play()
					
					task.wait(fTime("Ultimate", "Attacking", 2))
					finalHit.DisableHitbox:Fire()
					syncWait(beatlength * 2)
					
					char.CharacterHandler.EffectsManager.Clear:Fire("Dodge")
					task.spawn(function() -- Set everyone back to Idle
						for i = 1, #hitList do -- Activate all cutscenes
							if hitList[i].Parent == game:GetService("Players") then
								hitList[i].Character.CharacterHandler.StateManager.SetLastIdle:Fire("Idle")
								hitList[i].Character.CharacterHandler.StateManager.SetState:Fire("Idle")
							else
								hitList[i].CharacterHandler.StateManager.SetLastIdle:Fire("Idle")
								hitList[i].CharacterHandler.StateManager.SetState:Fire("Idle")
							end
						end
					end)
					orb:Destroy()
				end
			end
		end
	end
end

local functions = {
	Attack = fire,
	Ability1 = spin,
	Ability2 = kickCombo,
	Ultimate = ultimate,
}
if isPlayer then
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Swing", "Attack", cooldowns["Attack"], nil, script.Parent)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Category F1 Tornado", "Ability1", cooldowns["Ability1"], nil, script.Parent)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Ascension Kick Combo", "Ability2", cooldowns["Ability2"], nil, script.Parent)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Divine Sign 「Highly Responsive Slash」", "Ultimate", cooldowns["Ultimate"], nil, script.Parent)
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