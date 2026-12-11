return function()
	local runService = game:GetService("RunService")
	const loader = script.Parent
	const char = loader.Parent
	local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
	local humanoid = char:FindFirstChild("Humanoid")
	if plr == nil then
		plr = char
	end

	local rStorage = game:GetService("ReplicatedStorage")
	local sStorage = game:GetService("ServerStorage")
	local cService = game:GetService("CollectionService")
	local Players = game:GetService("Players")
	local DSHandler = require(rStorage.DataStoreHandler)
	local cValues = require(rStorage.Modules.ValueTables):GetValue()
	local cancelWait = require(rStorage.Modules.CancelWait)

	local kbForce = nil
	local an = nil
	local hitstunTrack = nil
	local tumbleTrack = nil
	local tumbleLand = nil
	local tumbleRec = nil

	local stateFolder = script.ActionStates

	local charStateValue = char:FindFirstChild("CharacterState")
	if charStateValue == nil then
		charStateValue = Instance.new("StringValue")
		charStateValue.Name = "CharacterState"
		charStateValue.Parent = char
		charStateValue.Value = "Idle"
	else
		charStateValue = char:FindFirstChild("CharacterState")
	end
	local airborne = char:FindFirstChild("Airborne")
	if airborne == nil then
		airborne = Instance.new("BoolValue")
		airborne.Name = "Airborne"
		airborne.Parent = char
		airborne.Value = false
	else
		airborne = char:FindFirstChild("Airborne")
	end

	local airParams = RaycastParams.new()
	airParams.FilterType = Enum.RaycastFilterType.Exclude
	airParams.FilterDescendantsInstances = {char}
	airParams.RespectCanCollide = true
	airParams.CollisionGroup = "Characters"

	local counter = nil
	-- Character specifics
	if char.PrimaryPart then
		counter = char.PrimaryPart:FindFirstChild("ComboCounter")
		if counter == nil then
			counter = rStorage.Particles.ComboCounter:Clone()
			counter.Parent = char.PrimaryPart
		end
		local status = char.PrimaryPart:FindFirstChild("StatusUI")
		if status == nil and (char:FindFirstChild("Head") or char:GetAttribute("ShowHealth")) then
			status = rStorage.Particles.StatusUI:Clone()
			if plr.ClassName == "Player" then
				status.PlayerToHideFrom = plr
			end
			status.Content.PlayerInfo.Heading.Text = plr.Name
			if humanoid and humanoid.DisplayName ~= "" then
				status.Content.PlayerInfo.Heading.Text = humanoid.DisplayName
			end
			status.Parent = char.PrimaryPart
		end
	end

	local hitstunTimer = 0

	if char:FindFirstChild("ComboTimes") == nil then
		local c = Instance.new("IntValue")
		c.Value = 0
		c.Name = "ComboTimes"
		c.Parent = char
	end

	local idleStates = {
		"Idle", "Broken", "Helpless", "Ultimate"
	}
	local lastIdle = "Idle"

	local states = {
		Idle = {
			CanCancel = false,
			CanDialogue = true,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = true,
			CanParry = true,
			CanAttack = true,
			CanKicks = true,
			CanMove = true,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Startup = {
			CanCancel = true,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = true,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Attacking = {
			CanCancel = true,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = true,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Recovery = {
			CanCancel = true,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = false,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Parry = {
			CanCancel = false,
			CanDialogue = true,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = true,
			CanParry = true,
			CanAttack = false,
			CanKicks = "Skip",
			CanMove = "Skip",
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Hitstun = {
			CanCancel = true,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = false,
			CanSurgeDecay = true,
			CanSurgeGain = false,
			CanDamage = true,
		},
		Tumbling = {
			CanCancel = true,
			CanDialogue = false,
			CanEmote = false,
			CanHeal = false,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = false,
			CanSurgeDecay = true,
			CanSurgeGain = false,
			CanDamage = true,
		},
		Broken = {
			CanCancel = false,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = false,
			CanMove = true,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Helpless = {
			CanCancel = false,
			CanDialogue = false,
			CanEmote = false,
			CanHeal = false,
			CanSwitchTools = false,
			CanParry = false,
			CanAttack = false,
			CanKicks = false,
			CanMove = true,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Fall = {
			CanCancel = false,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = true,
			CanParry = true,
			CanAttack = true,
			CanKicks = "Skip",
			CanMove = "Skip",
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Dash = {
			CanCancel = false,
			CanDialogue = false,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = true,
			CanParry = true,
			CanAttack = true,
			CanKicks = "Skip",
			CanMove = "Skip",
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Kicks = {
			CanCancel = false,
			CanDialogue = true,
			CanEmote = true,
			CanHeal = true,
			CanSwitchTools = true,
			CanParry = true,
			CanAttack = true,
			CanKicks = true,
			CanMove = false,
			CanSurgeDecay = true,
			CanSurgeGain = true,
			CanDamage = true,
		},
		Busy = {
			CanCancel = false,
			CanDialogue = false,
			CanEmote = false,
			CanHeal = false,
			CanSwitchTools = false,
			CanParry = false,
			CanAttack = false,
			CanKicks = false,
			CanMove = false,
			CanSurgeDecay = false,
			CanSurgeGain = false,
			CanDamage = false,
		},
		Ultimate = {
			CanCancel = false,
			CanDialogue = true,
			CanEmote = false,
			CanHeal = false,
			CanSwitchTools = false,
			CanParry = true,
			CanAttack = false,
			CanKicks = true,
			CanMove = false,
			CanSurgeDecay = false,
			CanSurgeGain = true,
			CanDamage = true,
		}
	}
	local cancelTypes = {
		Startup = {
			Cost = 25,
			Particle = rStorage.Particles.RedCancel
		},
		Attacking = {
			Cost = 50,
			Particle = rStorage.Particles.PurpleCancel
		},
		Recovery = {
			Cost = 50,
			Particle = rStorage.Particles.PurpleCancel
		},
		Hitstun = {
			Cost = 65,
			Particle = rStorage.Particles.YellowCancel
		},
		Tumbling = {
			Cost = 80,
			Particle = rStorage.Particles.BlueCancel
		},
	}
	local bufferOrder = { -- Priority of buffered actions
		SwitchTools = 1,
		Attack = 2,
		-- All there is for now.
	}
	local buffers = {} -- List of buffered actions

	local db = false
	local trueCombo = true
	local bBillboard = nil
	local hitstop = Instance.new("NumberValue")
	hitstop.Name = "Hitstop"
	hitstop.Value = 0
	hitstop.Parent = char

	function reloadAnims()
		if humanoid and hitstunTrack then
			return nil
		end

		humanoid = char:FindFirstChild("Humanoid")
		if humanoid and hitstunTrack == nil then
			if humanoid:FindFirstChild("Animator") then
				an = humanoid:FindFirstChild("Animator")
			else
				an = Instance.new("Animator")
				an.Parent = humanoid
			end

			hitstunTrack = an:LoadAnimation(rStorage.CombatItems.Animations.Hitstun)
			tumbleTrack = an:LoadAnimation(rStorage.CombatItems.Animations.Tumbling)
			tumbleLand = an:LoadAnimation(rStorage.CombatItems.Animations["Tumbling (Landed)"])
			tumbleRec = an:LoadAnimation(rStorage.CombatItems.Animations["Tumble Recovery"])

			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
		end
	end


	local lastAttack = script.ActionStates.CanAttack.Value
	function bufferAction(name: string)
		-- Delay if necessary, then check if the action is available.
		if script.ActionStates:FindFirstChild("Can"..name) == nil then
			return nil
		end
		if table.find(buffers, bufferOrder[name]) then
			-- Action already in progress
			return nil
		end

		-- A buffer is necessary. Do every action in order...
		table.insert(buffers, bufferOrder[name])
		while script.ActionStates["Can"..name].Value == false or hitstop.Value > 0 do -- Wait until first chance
			task.wait()
		end

		-- If a buffer becomes unavailable, it needs to be reinputted
		while script.ActionStates["Can"..name].Value == true or hitstop.Value > 0 do
			-- Check for the lowest order action
			if math.min(table.unpack(buffers)) == bufferOrder[name] and hitstop.Value <= 0 then
				-- Remove the action from the buffer, and return true
				table.remove(buffers, 1)
				return true
			end
			task.wait()
		end
		return false -- Action is unavailable
	end
	script.Buffer.OnInvoke = bufferAction

	function setState(state, ref) -- Thanks Pio for optimizing!
		if db == true then
			return nil
		end
		if states[state] then -- State does exist
			db = true
			if state == "Idle" then
				state = lastIdle
			end
			charStateValue.Value = state
			local ch = stateFolder:GetChildren()
			local stateCurr = states[state]

			for i = 1, #ch do
				if stateCurr[ch[i].Name] ~= true and stateCurr[ch[i].Name] ~= false then
					if ref and states[ref][ch[i].Name] then -- Use the backup state's value instead.
						ch[i].Value = states[ref][ch[i].Name]
					end
					continue -- Either "Skip" or nil. Preserve previous value
				end
				ch[i].Value = stateCurr[ch[i].Name]
			end

			if state == "Fall" or state == "Dash" then
				cancelWait(char, 10/60, state)
				if state == char.CharacterState.Value then -- Failsafe
					db = false
					setState(lastIdle)
				end
			end
			if state == "Busy" and char:FindFirstChild("Head") then -- AFK
				if bBillboard == nil then
					bBillboard = rStorage.Particles:WaitForChild("BusyBillboard"):Clone()
					bBillboard.Parent = char.Head
				end
			elseif bBillboard then
				bBillboard:Destroy()
			end
			db = false

			-- Refire, if switching from can't to can attack
			if lastAttack == false and stateCurr.CanAttack == true and char:FindFirstChildOfClass("Tool") and char:FindFirstChildOfClass("Tool"):FindFirstChild("Refire") then
				if bufferAction("Attack") == true then
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then tool.Refire:Fire() end -- Continue your attack string from where it left off
				end
			end
			lastAttack = stateCurr.CanAttack

			return true
		end
	end

	script.SetState.Event:Connect(setState)

	function setLastIdle(state)
		if table.find(idleStates, state) then
			lastIdle = state
		end
	end

	script.SetLastIdle.Event:Connect(setLastIdle)

	function setAction(typeSDesuWa, target: boolean)
		if states[charStateValue.Value][typeSDesuWa] == "Skip" then
			script.ActionStates[typeSDesuWa].Value = target
		end
	end

	script.SetAction.Event:Connect(setAction)

	function update()
		local ch = stateFolder:GetChildren()
		local stateCurr = states[char.CharacterState.Value]
		for i = 1, #ch do
			if stateCurr[ch[i].Name] == nil then continue end
			ch[i].Value = stateCurr[ch[i].Name]
		end
	end

	script.ActionStates.Changed:Connect(update)

	setState(lastIdle)

	function cancel(target) -- Asks whether an action is possible (1F delay)
		local old = char.CharacterState.Value
		if cancelTypes[old] then -- Red, costs 25% Flow
			local obj = cancelTypes[old]
			if plr.Flow.Value >= obj["Cost"] then
				plr.Flow.Value -= obj["Cost"]
				hitstunTimer = 0
				loader.MomentumController.CancelSlowdown:Fire()
				task.spawn(function()
					local clone = obj["Particle"]:Clone()
					clone.Parent = char.PrimaryPart
					clone:Emit(1)
					local sound = clone.Cancel
					sound.Parent = clone.Parent
					sound:Play()
					task.wait(0.5)
					clone:Destroy()
					sound:Destroy()
				end)
				if states[target] then
					setState(target, lastIdle)
				end
				return true
			else
				return false
			end
		else
			return false
		end
	end

	script.CancelRequest.OnInvoke = cancel
	script.CancelRequestClient.OnServerInvoke = function(plr, target)
		return cancel(target or "Idle")
	end

	function hitstun(stunTime, typeOf, info)
		if stunTime == 0 then
			return nil
		end
		
		reloadAnims()
		
		local noScale = info.Hitbox and info.Hitbox:GetAttribute("NoHitstunScaling")
		
		local track = nil
		local length = 0

		local originTime = os.clock()
		local originalState = nil
		if typeOf == "Tumbling" then
			setState("Tumbling")
			originalState = "Tumbling"
			track = tumbleTrack
			length = 1
		else
			setState("Hitstun")
			originalState = "Hitstun"
			track = hitstunTrack
			length = 1/3
		end

		if char:WaitForChild("ComboTimes").Value == 0 then
			trueCombo = true
		end
		char.ComboTimes.Value += 1

		if hitstunTimer == 0 or stunTime >= hitstunTimer then -- replace
			if char:FindFirstChild("StunHighlight") == nil then
				local cl = rStorage.Particles.StunHighlight:Clone()
				cl.Parent = char
			end

			if humanoid and track then
				local tracks = char.Humanoid.Animator:GetPlayingAnimationTracks()
				for i = 1, #tracks do
					tracks[i]:Stop()
				end
				track:Play(0, 2, length/(stunTime + 0.25)) -- Accurate!
			end


			if char.ComboTimes.Value > 0 and noScale ~= true then -- Combo!
				hitstunTimer = stunTime * cValues.HitstunScaling^(char.ComboTimes.Value - 1)
			else
				hitstunTimer = stunTime
			end
			hitstunTimer = math.floor(hitstunTimer * 60)/60 -- Round down to the nearest frame
			
			-- Check for hitSTOP
			local hitstopTime = math.clamp(
				hitstunTimer * cValues.HitstopMultiplier,
				cValues.MinHitstop,
				cValues.MaxHitstop
			)
			hitstop.Value = math.max(hitstopTime, hitstop.Value)
			-- Apply back to owner if appl.
			if info.Owner and info.Hitbox then
				local char = info.Owner.Parent == Players and info.Owner.Character or info.Owner
				if char:FindFirstChild("Hitstop") and cService:HasTag(info.Hitbox, "Hitbox") then
					char.Hitstop.Value = math.max(hitstopTime, char.Hitstop.Value)
				end
			end
			
			counter.Enabled = true
			task.spawn(function() -- Threads now only yield until here.
				local landed = false
				local unstunning = false
				local last = hitstunTimer
				local oCombo = char.ComboTimes.Value
				local stunReset = false
				local hConnect = game:GetService("RunService").Heartbeat:Connect(function(frame)
					if hitstunTimer > last then
						stunReset = true -- A stronger attack occured
					end
					if hitstop.Value > 0 then
						return -- Don't update while in hitstop
					end
					hitstunTimer -= frame
					last = hitstunTimer

					-- Update counter
					counter.Progress.Bar.Size = UDim2.new(1, 0, 
						math.min(hitstunTimer * 2, 1), 0
					)
					counter.Progress.Bar.Normal.Enabled = (originalState == "Hitstun")
					counter.Progress.Bar.Tumbling.Enabled = (originalState == "Tumbling")
					counter.Count.Text = tostring(char.ComboTimes.Value)
					counter.Factor.Text = string.format("<b>%.2fx</b> STUN", cValues.HitstunScaling^(char.ComboTimes.Value - 1))
					if trueCombo then
						counter.Count.TextColor3 = Color3.new(1, 1, 1)
					else
						counter.Count.TextColor3 = Color3.new(0.784314, 0.678431, 0.478431)
					end
					counter.Factor.TextColor3 = counter.Count.TextColor3
					counter.Caption.TextColor3 = counter.Count.TextColor3

					if humanoid then -- person-specific animations
						if landed == false and airborne.Value == true and originalState == "Tumbling" then
							landed = true
							track:Stop(0.3)
							tumbleLand:Play(0.3, 2)
						end
						if hitstunTimer <= 0.15 and stunReset == false and unstunning == false then
							unstunning = true
							if originalState == "Tumbling" then -- Recovery
								tumbleRec:Play(0, 4)
								track:Stop(0)
								tumbleLand:Stop(0)
								task.spawn(function()
									task.wait(0.25)
									tumbleRec:Stop(0.25)
								end)
							else
								track:Stop(0.25)
								tumbleLand:Stop(0.25)
							end
						end
					end
				end)
				repeat
					task.wait()
				until hitstunTimer <= 0 or (char.CharacterState.Value ~= "Hitstun" and char.CharacterState.Value ~= "Tumbling") or stunReset == true -- Adaptive wait
				hitstunTimer = math.max(hitstunTimer, 0)
				hConnect:Disconnect()

				if stunReset == false then -- Unstunned!
					if char:FindFirstChild("StunHighlight") then
						char.StunHighlight:Destroy()
					end
					hitstunTimer = 0

					if char.CharacterState.Value == originalState then
						setState(lastIdle)
					else
						if humanoid then
							track:Stop(0)
							tumbleLand:Stop(0)
							local attch = Instance.new("Attachment")
							attch.Parent = char:FindFirstChild("HumanoidRootPart")
							if char.PrimaryPart:FindFirstChild("KnockbackForce") then
								char.PrimaryPart.KnockbackForce.Enabled = false
							end
							local lf = Instance.new("LinearVelocity")
							lf.RelativeTo = Enum.ActuatorRelativeTo.World -- Not making that mistake again
							lf.MaxForce = math.huge
							lf.Attachment0 = attch
							lf.VectorVelocity = Vector3.zero
							originTime = 0
							repeat
								char.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
								if hitstop.Value > 0 then
									task.wait()
								else
									originTime += task.wait()
								end
							until originTime >= 0.1
							lf:Destroy()
							attch:Destroy()
						end
						setState(lastIdle)
					end
					trueCombo = false
					originTime = 0
					repeat
						if hitstop.Value > 0 then
							task.wait()
						else
							originTime += task.wait()
						end
					until originTime >= 0.2
					if char.ComboTimes.Value <= oCombo then -- Break combo
						char.ComboTimes.Value = 0
						counter.Enabled = false
					end
				end
			end)
		else
			hitstunTimer += (stunTime * cValues.HitstunCompoundFactor)
		end
	end

	script.Hitstun.Event:Connect(hitstun)

	function kb(direction, magnitude, hitTeam, hitstunTime, info)
		reloadAnims()
		if humanoid == nil or char:GetAttribute("Immobile") == true then
			return nil
		end

		local stunTime = magnitude * cValues.StunTimeMultiplier
		local originalState = char.CharacterState.Value
		humanoid = char:FindFirstChild("Humanoid")
		local an = nil
		if humanoid:FindFirstChild("Animator") then
			an = humanoid:FindFirstChild("Animator")
		else
			an = Instance.new("Animator")
			an.Parent = humanoid
		end
		local track = nil
		local length = 0

		if magnitude >= cValues.TumbleThreshold then
			originalState = "Tumbling"
		elseif magnitude >= cValues.HitstunThreshold then
			originalState = "Hitstun"
		end

		stunTime = math.clamp(stunTime, cValues.MinStun, cValues.MaxStun)
		if type(hitstunTime) == "number" then -- Replace current value
			stunTime = hitstunTime
		end

		if direction.Magnitude == 0 then
			direction = char.PrimaryPart.CFrame.LookVector * -1
		end
		if direction.Magnitude ~= 1 then
			direction /= direction.Magnitude
		end

		local vecto = direction * magnitude
		if math.abs(vecto.X) < 0.001 then -- Floating point error
			vecto = Vector3.new(0, vecto.Y, vecto.Z)
		end
		if math.abs(vecto.Y) < 0.001 then -- Floating point error
			vecto = Vector3.new(vecto.X, 0, vecto.Z)
		end
		if math.abs(vecto.Z) < 0.001 then -- Floating point error
			vecto = Vector3.new(vecto.X, vecto.Y, 0)
		end

		local attch = Instance.new("Attachment")
		attch.Parent = char:FindFirstChild("HumanoidRootPart")
		
		if kbForce then -- Passively stop the previous kbForce
			kbForce.Enabled = false
		end
		kbForce = Instance.new("LinearVelocity")
		kbForce.Name = "KnockbackForce"
		kbForce.Enabled = false
		kbForce.MaxForce = 100000
		kbForce.Attachment0 = attch
		kbForce.RelativeTo = Enum.ActuatorRelativeTo.World -- Not making that mistake again
		kbForce.VectorVelocity = vecto

		local originTime = os.clock()
		local hitstunFlag = (magnitude >= cValues.HitstunThreshold and hitTeam ~= char.HitTeam.Value and stunTime > 0)
		
		if hitstunFlag then
			-- Hitstun time!
			hitstun(stunTime, originalState, info)
		end
		
		task.spawn(function()
			local thisKB = kbForce -- Prevents any conflicts
			thisKB.Parent = attch.Parent
			repeat
				task.wait()
			until hitstop.Value <= 0
			if thisKB ~= kbForce then
				thisKB:Destroy()
				attch:Destroy()
				return -- nope.
			end
			thisKB.Enabled = true
			task.wait(0.15)
			local tween = game:GetService("TweenService"):Create(thisKB, TweenInfo.new(0.1, Enum.EasingStyle.Linear),
				{MaxForce = 0} -- Force drops off over time
			)
			tween:Play()
			tween.Completed:Wait()
			thisKB:Destroy()
			attch:Destroy()
		end)
		
		if hitstunFlag then -- Hitstun!
			-- Rotate to match
			if Vector3.new(vecto.X, 0, vecto.Z).Magnitude > 0 then
				char.PrimaryPart.CFrame = CFrame.new(char.PrimaryPart.Position, char.PrimaryPart.Position - Vector3.new(vecto.X, 0, vecto.Z))
			end

			-- Make the particle parts
			local pClone = Instance.new("Part")
			pClone.Size = Vector3.new(4, 5, 2)
			pClone.Transparency = 1
			pClone.CanCollide = false
			pClone.CanTouch = false
			pClone.CanQuery = false
			pClone.Massless = true
			pClone.CFrame = CFrame.new(char.PrimaryPart.Position, char.PrimaryPart.Position + vecto)
			pClone.Parent = char
			local weld = Instance.new("WeldConstraint")
			weld.Parent = pClone
			weld.Part0 = pClone
			weld.Part1 = char.PrimaryPart

			-- Now clone the particles
			local particles = rStorage.Particles.DashParticles:Clone()
			particles.LockedToPart = false
			particles.Rate = magnitude
			particles.Parent = pClone
			particles.EmissionDirection = Enum.NormalId.Back
			local smoke = nil
			if originalState == "Tumbling" then
				smoke = rStorage.Particles.Smoke:Clone()
				smoke.LockedToPart = false
				smoke.Rate = magnitude
				smoke.Transparency = NumberSequence.new(math.max(1 - magnitude/120, 0), 1)
				--[[ 
				This makes it so the transparency of smoke always fades out
				But always starts at a value that goes down linearly
				from 1 to 0, max opacity is at 120sps knockback
				]]--
				smoke.Parent = pClone
				smoke.EmissionDirection = Enum.NormalId.Back
			end

			local thisOrigin = originTime
			repeat
				local vel = char.PrimaryPart.AssemblyLinearVelocity
				task.wait()
			until os.clock() - originTime >= stunTime or char.CharacterState.Value ~= originalState or thisOrigin ~= originTime -- Adaptive wait

			particles.Enabled = false
			if smoke then
				smoke.Enabled = false
			end

			task.wait(0.25) -- Wait for preexisting stuff to clear out.

			pClone:Destroy()
			particles:Destroy()

			if smoke then
				smoke:Destroy()
			end

			weld:Destroy()
		end
	end

	script.Knockback.Event:Connect(kb)

	local sealTypes = {
		Melee = "Weapon",
		Ranged = "Weapon",
		Special = "Weapon"
	}

	function updateSeal(name, state)
		repeat
			task.wait()
		until charStateValue.Value == lastIdle -- Wait until best moment
		local bp = DSHandler:GetValue(plr, "Backpack")
		local slots = {name}
		if name == "Ranged" then
			slots = {"Ranged1", "Ranged2"}
		end
		if state == true then -- Remove
			for i, slot in ipairs(slots) do
				if bp[slot] == nil then
					continue
				end
				if char:FindFirstChild(bp[slot]) then -- Remove tool
					char:FindFirstChild(bp[slot]):Destroy()
				end
				if plr == char then -- No backpack
					return nil
				end
				if plr.Backpack:FindFirstChild(bp[slot]) then -- Remove tool
					plr.Backpack:FindFirstChild(bp[slot]):Destroy()
				end
			end
		else -- Reassign
			for i, slot in ipairs(slots) do
				if bp[slot] == nil then
					continue
				end
				if rStorage.CombatItems[name.."Weapons"]:FindFirstChild(bp[slot]) == nil then
					continue -- Tool invalid
				end
				if plr == char then -- No backpack
					return nil
				end
				if char:FindFirstChild(bp[slot]) == nil and plr.Backpack:FindFirstChild(bp[slot]) == nil then -- Add tool
					local clone = rStorage.CombatItems[name.."Weapons"]:FindFirstChild(bp[slot]):Clone()
					clone.Parent = plr.Backpack
				end
			end
		end
	end

	function toggleSeal(name, state, reconfigure) -- TRUE = sealed
		if plr:FindFirstChild("Seals") == nil then
			return nil -- not applicable to this character
		end
		local changed = false -- Whether the state was actually changed

		local target = plr.Seals:FindFirstChild(name)
		if target == nil and name ~= nil then
			return nil -- This seal doesn't exist
		elseif type(name) ~= "string" then -- Universally seal everything
			for i, v in ipairs(plr.Seals:GetChildren()) do
				toggleSeal(v, state)
			end
		end
		if target.Value ~= state then
			changed = true
			target.Value = state
		end
		if type(reconfigure) ~= "boolean" then
			reconfigure = true
		end

		-- State-specific handling
		if reconfigure and changed and sealTypes[name] == "Weapon" then -- Remove/reassign weapons
			updateSeal(name, state)
		end
	end

	script.ToggleSeal.Event:Connect(toggleSeal)

	-- Airborne checking
	local unstoppedVel = nil
	local function updateDT(dt)
		-- Update hitstop
		if not plr then -- Delegated to the client in ActionInputs for players
			if hitstop.Value > 0 and not unstoppedVel then
				-- Save velocity
				unstoppedVel = char.PrimaryPart.AssemblyLinearVelocity
				char.PrimaryPart.AssemblyLinearVelocity = vector.zero -- no conveyoring
			elseif hitstop.Value <= 0 and unstoppedVel then
				-- Restore velocity
				char.PrimaryPart.AssemblyLinearVelocity = unstoppedVel
				unstoppedVel = nil
			end

			char.PrimaryPart.Anchored = (hitstop.Value > 0) or char:GetAttribute("Immobile")
		end
		hitstop.Value = math.max(0, hitstop.Value - dt)
		
		-- Update airborne
		if char:FindFirstChild("Humanoid") and not char:GetAttribute("Immobile") then
			local state = char.Humanoid:GetState()
			if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.FallingDown then
				airborne.Value = true
			elseif state == Enum.HumanoidStateType.Freefall then
				-- Backup raycast check for groundedness
				task.wait(0.2)
				local res = game.Workspace:Raycast(char.PrimaryPart.Position, vector.create(0, -4, 0), airParams)
				if res then
					airborne.Value = false
				elseif char.Humanoid:GetState() == Enum.HumanoidStateType.Freefall then
					airborne.Value = true
				end
			else
				airborne.Value = false
			end
		end
	end
	
	game:GetService("RunService").Heartbeat:Connect(updateDT)
end