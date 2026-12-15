local Players = game:GetService("Players")

const loader = script.Parent
const char = loader.Parent

local plr = game:GetService("Players"):GetPlayerFromCharacter(char)

local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage").CombatItems
local kbEvents = game:GetService("ReplicatedStorage").Events.Keybinds
local RunService = game:GetService("RunService")
local CService = game:GetService("CollectionService")
local rParams = RaycastParams.new()
rParams.FilterType = Enum.RaycastFilterType.Exclude

const cInfo = require(rStorage.Parent:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))

return function()
	-- Initiate keybind
	if plr ~= nil and plr.Parent == Players then
		kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Dodge", "Dash", 1)
		kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Fast Fall", "FastFall", nil, true)
	end

	function desc(part)
		local s, _ = pcall(function()
			part.Size = part.Size
		end)
		if s then
			rParams:AddToFilter(part)
		end
	end

	char.DescendantAdded:Connect(desc)

	-- init graze particles
	local gPart = rStorage.Parent.Particles.Graze:Clone()
	gPart.CFrame = char:WaitForChild('HumanoidRootPart').CFrame
	local gWeld = Instance.new("WeldConstraint")
	gWeld.Part0 = char.HumanoidRootPart
	gWeld.Part1 = gPart
	gWeld.Parent = gPart
	gPart.Parent = char.HumanoidRootPart

	-- Sends the character flying downwards if activated midair. On the ground, sends the character sliding.
	local midair = false
	local dodgeUsed = false
	local lastDash = 0
	local cooldown = 1
	local dashPos = nil
	
	local parry = nil
	local hitbox = nil

	local a = char.Humanoid:FindFirstChild("Animator")
	if a == nil then
		local clone = Instance.new("Animator")
		clone.Parent = char.Humanoid
		a = clone
	end
	local fall = a:LoadAnimation(script.Success)
	local dodge = a:LoadAnimation(script.Dodge)

	function toFormatted(timer)
		local h = 0
		if timer == math.round(timer) then -- Integer
			h = tostring(timer)..".00s"
		elseif timer * 10 == math.round(timer * 10) then -- Tenths
			h = tostring(timer).."0s"
		else -- Hundredths
			h = tostring(timer).."s"
		end
		return h
	end

	function playSound(inst)
		task.spawn(function()
			local s = inst:Clone()
			s.Parent = char.PrimaryPart
			s:Play()
			s.Ended:Wait()
			s:Destroy()
		end)
	end

	local checked = {}

	function wb(p)
		if plr ~= p then
			return nil
		end
		if os.clock() - lastDash >= 1 then
			return nil -- Illegitimate request
		end
		char.CharacterHandler.SurgeManager.AddSurge:Fire(50)
		char.CharacterHandler.SurgeManager.Popup:Fire("+ Wallbounce!", Color3.new(0.5, 1, 1), true)
	end

	script.Wallbounce.OnServerEvent:Connect(wb)

	local rFlag = false
	-- Shared upvalue for the active ground-dodge LinearVelocity.
	-- Held across calls so a redash can destroy the previous one before creating its own,
	-- mirroring the bVel pattern in ActionInputs.
	local activeDVel = nil
	local activeDAttach = nil

	-- Returns the direction to use for dashing.
	-- For players, uses MoveDirection as normal.
	-- For NPCs, falls back to the direction toward WalkToPoint when MoveDirection
	-- is zero (e.g. between pathfinding waypoints or when the NPC has stopped).
	local function getDashDirection(owner)
		local moveDir = char.Humanoid.MoveDirection
		if plr == nil and moveDir.Magnitude <= 0.1 then
			local target = char.Humanoid.WalkToPoint
			local toTarget = (target - char.PrimaryPart.Position) * Vector3.new(1, 0, 1)
			if toTarget.Magnitude > 0.1 then
				return toTarget.Unit
			end
		end
		return moveDir
	end

	local ffAttach, ffVel, dAttach, dVel
	
	local function createHitbox(aType, initSpeed)
		if hitbox and hitbox:FindFirstChild("DisableHitbox") then
			hitbox.DisableHitbox:Fire()
		end
		hitbox = cInfo:CreateEnemyHitbox(plr or char, "Player", aType, char.PrimaryPart)
		
		if aType == "DashAttack" then -- PARRY
			hitbox:SetAttribute("Knockback", initSpeed + 20)
			hitbox:SetAttribute("Damage", initSpeed * 0.75)
			if parry and parry.Parent ~= nil and parry.PrimaryPart.CanTouch then
				parry.Refresh:Fire()
			else
				parry = rStorage.Sugarcoaters.Classic:Clone()
				parry:PivotTo(char.PrimaryPart.CFrame)
				parry.Parent = char
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = parry.PrimaryPart
				weld.Part1 = char.PrimaryPart
				weld.Parent = parry.PrimaryPart
			end
		end
	end
	
	function dash(owner, pos, state, override, redash, actualSpeed)
		if pos == nil then
			pos = char.PrimaryPart.Position
		end
		while char.Hitstop.Value > 0 do
			task.wait()
		end
		
		if state then
			update(state)
		end
		
		local initSpeed = actualSpeed or char.CharacterHandler.MomentumController.TempSpeed.Value
		local rawSpeed = char.CharacterHandler.MomentumController.TempSpeed.Value
		
		-- Spend 10 Flow, if possible, to additionally gain iframes.
		-- NPCs use a Flow IntValue on the character if present, otherwise skip.
		local flowVal = nil
		if owner ~= nil and owner:IsA("Player") then
			flowVal = owner:FindFirstChild("Flow")
		else
			flowVal = char:FindFirstChild("Flow")
		end
		local intangible = (flowVal ~= nil and flowVal.Value >= 10)
		if flowVal ~= nil then
			flowVal.Value = math.max(flowVal.Value - 10, 0)
		end
		
		dashPos = pos
		
		if override then
			local pClone = Instance.new("Part")
			pClone.Size = Vector3.new(4, 5, 2)
			pClone.Transparency = 1
			pClone.CanCollide = false
			pClone.CanTouch = false
			pClone.CanQuery = false
			pClone.Massless = true
			pClone.CFrame = char.PrimaryPart.CFrame
			pClone.Parent = char
			local weld = Instance.new("WeldConstraint")
			weld.Parent = pClone
			weld.Part0 = pClone
			weld.Part1 = char.PrimaryPart
			local particles = rStorage.Parent.Particles.DashParticles:Clone()
			particles.Parent = pClone

			dodgeUsed = true
			if owner ~= nil and owner:IsA("Player") and owner.Parent == Players then
				kbEvents.UpdateProperty:FireClient(owner, "Fast Fall", "Ready", false)
			end

			char.CharacterHandler.StateManager.SetState:Fire("Fall")
			if intangible then
				playSound(script.DashSound)
				char.CharacterHandler.EffectsManager.Inflict:Fire("Dodge", 1, 1/6 + 0.2)
			else
				playSound(script.EmptyDash)
			end

			fall:Play(0.1, 5)

			-- Fast-fall LinearVelocity (mirrors ActionInputs client logic)
			if plr == nil then
				ffAttach = Instance.new("Attachment")
				ffAttach.Parent = char.PrimaryPart
				ffVel = Instance.new("LinearVelocity")
				ffVel.VectorVelocity = Vector3.new(0, -100, 0)
				ffVel.RelativeTo = Enum.ActuatorRelativeTo.World
				if char.Humanoid.MoveDirection.Magnitude <= 0.1 then
					ffVel.ForceLimitMode = Enum.ForceLimitMode.Magnitude
					ffVel.MaxForce = 10000
				else
					ffVel.ForceLimitMode = Enum.ForceLimitMode.PerAxis
					ffVel.MaxAxesForce = Vector3.new(0, 10000, 0)
				end
				ffVel.Attachment0 = ffAttach
				ffVel.Parent = char.PrimaryPart
			end
			
			createHitbox("Stomp")
			local currentHitbox = hitbox
			
			local originTime = 0
			repeat
				if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
					task.wait()
				else
					originTime += task.wait()
				end
			until originTime >= 1/6
			if plr == nil then
				ffVel:Destroy()
				ffAttach:Destroy()
			end
			fall:Stop(0.3)
			
			currentHitbox.DisableHitbox:Fire()

			particles.Enabled = false
			task.wait(0.25)
			pClone:Destroy()
			weld:Destroy()
		else
			if redash then
				-- Destroy the previous dodge's LinearVelocity immediately, mirroring
				-- ActionInputs' bVel:Destroy() on redash. Set rFlag so dash() skips
				-- ReduceSpeed after the new vel expires.
				if activeDVel ~= nil and activeDVel.Parent ~= nil then
					rFlag = true
					activeDVel:Destroy()
					activeDAttach:Destroy()
					activeDVel = nil
					activeDAttach = nil
				end
				char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
				if flowVal ~= nil then
					flowVal.Value -= 15
				end
			end
			lastDash = os.clock()
			if owner ~= nil and owner:IsA("Player") and owner.Parent == Players then
				kbEvents.UpdateProperty:FireClient(owner, "Dodge", "LastUsed", game.Workspace:GetServerTimeNow())
			end

			local direction = getDashDirection(owner)
			if char.CharacterHandler.StateManager.ActionStates.CanMove.Value == false then
				direction = Vector3.new(0, 0, 0)
			end

			local pClone = Instance.new("Part")
			pClone.Size = Vector3.new(4, 5, 2)
			pClone.Transparency = 1
			pClone.CanCollide = false
			pClone.CanTouch = false
			pClone.CanQuery = false
			pClone.Massless = true
			local particles = rStorage.Parent.Particles.DashParticles:Clone()
			particles.Parent = pClone
			particles.EmissionDirection = Enum.NormalId.Back
			if direction.Magnitude > 0 then
				pClone.CFrame = CFrame.new(char.PrimaryPart.Position, char.PrimaryPart.Position + direction)
			else
				initSpeed = 0
				pClone.CFrame = char.PrimaryPart.CFrame
			end
			pClone.Parent = char
			local weld = Instance.new("WeldConstraint")
			weld.Parent = pClone
			weld.Part0 = pClone
			weld.Part1 = char.PrimaryPart
			
			local init = char.CharacterHandler.MomentumController.TempSpeed.Value

			char.CharacterHandler.StateManager.SetState:Fire("Dash")
			if intangible then
				playSound(script.DashSound)
				char.CharacterHandler.EffectsManager.Inflict:Fire("Dodge", 1, 1/6 + 0.2)
			else
				playSound(script.EmptyDash)
			end
			if redash then
				local rClone = script.Redash:Clone()
				rClone.Parent = pClone
				rClone.PlayOnRemove = true
				local rEffect = rStorage.Parent.Particles.Shockwave:Clone()
				rEffect.Parent = pClone
				rEffect.EmissionDirection = Enum.NormalId.Bottom
				rEffect.Lifetime = NumberRange.new(0.25)
				if direction.Magnitude > 0 then
					rEffect.EmissionDirection = Enum.NormalId.Front
				end
				task.spawn(function()
					task.wait(1/30)
					rEffect:Emit(1)
					rClone:Destroy()
				end)
			end

			-- Ground dodge LinearVelocity. Stored in activeDVel/activeDAttach so a
			-- subsequent redash can destroy it before it expires naturally.
			local dAttach, dVel
			if plr == nil then
				local dashSpeed = actualSpeed
				dAttach = Instance.new("Attachment")
				dAttach.Parent = char.PrimaryPart
				dVel = Instance.new("LinearVelocity")
				dVel.VectorVelocity = direction * dashSpeed
				dVel.RelativeTo = Enum.ActuatorRelativeTo.World
				dVel.MaxForce = 100000
				dVel.Attachment0 = dAttach
				dVel.Parent = char.PrimaryPart
				activeDVel = dVel
				activeDAttach = dAttach
			end

			local anim2 = dodge
			anim2:Play(0.05, 5)

			createHitbox("DashAttack", initSpeed)
			local currentHitbox = hitbox

			local originTime = 0
			repeat
				if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
					task.wait()
				else
					originTime += task.wait()
				end
			until rFlag or originTime >= 1/6
			-- Only destroy if a redash hasn't already claimed and replaced it.
			if activeDVel == dVel and dVel then
				dVel:Destroy()
				dAttach:Destroy()
				activeDVel = nil
				activeDAttach = nil
			end
			if rFlag == false then
				char.CharacterHandler.MomentumController.ReduceSpeed:Fire(math.max(32, 32 + (rawSpeed - 32) * 0.5), 0.4)
			end
			rFlag = false
			anim2:Stop(0.1)
			
			currentHitbox.DisableHitbox:Fire()

			particles.Enabled = false
			task.wait(0.25)
			pClone:Destroy()
			weld:Destroy()
		end
	end

	script.Trigger.OnServerEvent:Connect(dash)

	-- NPC DASH AI (only runs when parented to an NPC, not a player)
	if plr == nil then
		local npcCooldown = 1
		local npcLastDash = 0
		local npcLastRedash = 0
		local npcDodgeUsed = false
		local REDASH_WINDOW = 1/6 + 0.2

		local function npcDash(override)
			local now = os.clock()
			local airborne = char.Airborne.Value

			if airborne and override and not npcDodgeUsed then
				-- Fast-fall: override=true pushes the NPC straight down.
				npcDodgeUsed = true
				dash(char, nil, nil, override)
			else -- normal dash
				local sinceLastDash = now - npcLastDash
				local sinceLastRedash = now - npcLastRedash

				-- Redash window: within REDASH_WINDOW of the last normal dash,
				-- AND enough time has passed since the last redash (npcCooldown),
				-- AND the NPC has enough Flow (mirrors the >= 25 check in ActionInputs).
				local canRedash = (sinceLastDash <= REDASH_WINDOW and sinceLastRedash >= npcCooldown)
				local canDodge = (sinceLastDash >= npcCooldown)
				local initSpeed = char.CharacterHandler.MomentumController.TempSpeed.Value

				if canRedash and char.Flow.Value >= 25 then
					-- Sync lastDash so dash()'s internal rFlag calculation is correct.
					lastDash = npcLastDash
					-- Only npcLastRedash advances; npcLastDash stays as the original
					-- dodge time so the window check expires correctly next call.
					npcLastRedash = now
					dash(char, nil, nil, override, true, initSpeed + 40)
				elseif canDodge then
					npcLastDash = now
					dash(char, nil, nil, override, false, initSpeed + 30)
				end
			end
		end

		script.ServerTrigger.Event:Connect(npcDash)

		-- Reset fast-fall use when NPC lands
		char:WaitForChild("Airborne"):GetPropertyChangedSignal("Value"):Connect(function()
			if char.Airborne.Value == false then
				npcDodgeUsed = false
			end
		end)
	end
	
	function update(sta)
		if char:FindFirstChild("Airborne") and char.Airborne.Value == true then
			midair = true
		elseif midair == true then
			midair = false
			dodgeUsed = false
			if plr ~= nil and plr.Parent == Players then
				kbEvents.UpdateProperty:FireClient(plr, "Fast Fall", "Ready", true)
			end
			if string.find(char.CharacterState.Value, "Fall") ~= nil then
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
			end
		else
			if string.find(char.CharacterState.Value, "Fall") ~= nil then
				char.CharacterHandler.StateManager.SetState:Fire("Idle")
			end
		end

		-- GRAZE/PDODGE BAHAVIOR
		if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
			return
		end

		local vel = char.PrimaryPart.AssemblyLinearVelocity
		if loader:FindFirstChild("SurgeManager") and vel.Magnitude > 1 then
			local PartsInRadius = nil
			local isPerf = (char.CharacterState.Value == "Fall" or char.CharacterState.Value == "Dash")

			if dashPos and isPerf then
				PartsInRadius = game.Workspace:GetPartBoundsInRadius(dashPos, 8)
			else
				PartsInRadius = game.Workspace:GetPartBoundsInRadius(char.PrimaryPart.Position, 8)
			end

			for _, part in pairs(PartsInRadius) do
				if not checked[part] and (CService:HasTag(part, "Bullet") or CService:HasTag(part, "Hitbox")) then
					task.spawn(function()
						task.wait(part:GetAttribute("MercyTime") + 0.2)
						if part:FindFirstChild("HitTeam") == nil or part.HitTeam.Value == char.HitTeam.Value or checked[part] or part.CanQuery == false or table.find(part.GetHits:Invoke(), char) then
							return -- Already hit or blocked
						end

						checked[part] = true
						-- stand in vfx/sfx
						local value = 5
						if part:GetAttribute("Speed") then
							value += part:GetAttribute("Speed") / 10
						else
							value += part:GetAttribute("Damage") / 2.5
						end
						playSound(script.Graze.Normal)
						if isPerf then -- Perfect dodge!
							char.CharacterHandler.SurgeManager.Popup:Fire("<b>+ Perfect Dodge!</b>", Color3.new(0, 1, 1), true)
							value *= 1.5
							playSound(script.Graze.Perfect)
							gPart.Center.Perfect:Emit(1)
						else
							char.CharacterHandler.SurgeManager.Popup:Fire("+ Graze!", Color3.new(0.8, 1, 1), true)
							gPart.Center.Normal:Emit(1)
						end
						char.CharacterHandler.SurgeManager.AddSurge:Fire(value)
						task.wait(part:GetAttribute("Debounce"))
						checked[part] = nil -- multigraze is OK
					end)
				end
			end
		end
	end

	game:GetService("RunService").Heartbeat:Connect(update)
end