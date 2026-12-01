local ts = game:GetService("TweenService")
local rStorage = game:GetService("ReplicatedStorage")
local animFolder = rStorage:WaitForChild("CombatItems"):WaitForChild("Animations")
local specFolder = animFolder:WaitForChild("Eikito")
local sStorage = game:GetService("ServerStorage")
local kbEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Keybinds")

local tool = script.Parent
local cValues = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()
local iModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))
local info = iModule:GetItem(tool.Name)
local cooldowns = iModule:GetCooldowns(tool.Name)
local attacks = info.Attacks

local plr = tool.Parent.Parent
local isPlayer = (plr.Parent == game:GetService("Players"))
repeat
	task.wait()
until tool.Parent:FindFirstChild("Humanoid") ~= nil
local char = tool.Parent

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

	Lunge = animator:LoadAnimation(animFolder:WaitForChild("Lunge (1-Hand)")),
	DSWindup = animator:LoadAnimation(specFolder:WaitForChild("Windup (Decisive Slice)")),
	DSSwing = specFolder:WaitForChild("Swing (Decisive Slice)"),
	DSEnd = specFolder:WaitForChild("Swing (Decisive Slice End)"),
	Ult1 = animator:LoadAnimation(specFolder:WaitForChild("UltStart")),
	UltWindup = animator:LoadAnimation(specFolder:WaitForChild("Eikito (Ult Windup)")),
	UltSwing = animator:LoadAnimation(specFolder:WaitForChild("Eikito (Ult Activate)")),
	UltFail = animator:LoadAnimation(specFolder:WaitForChild("Eikito (Ult Fail)")),
	UltMid = animator:LoadAnimation(specFolder:WaitForChild("UltMid")),
	UltB1 = animator:LoadAnimation(specFolder:WaitForChild("UltB1")),
	UltB2 = animator:LoadAnimation(specFolder:WaitForChild("UltB2")),
}

local combo = 1
local lastUsed = { -- For Ultimates set it to os.clock()
	Attack = 0,
	Ability1 = 0,
	Ability2 = 0,
	Ultimate = 0
}
local pos = nil
local states = {
	Attack = false,
	Ability1 = false,
	Ability2 = false,
	Ability3 = false,
	Ultimate = false
}

local rParams = RaycastParams.new()
rParams.FilterType = Enum.RaycastFilterType.Exclude
rParams.RespectCanCollide = true
rParams.FilterDescendantsInstances = char:GetChildren()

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
		kbEvents.UpdateProperty:FireClient(plr, key, "LastUsed", val, tool)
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

function lunge(state)
	if state == false then -- Input released
		return nil
	end
	-- Ability 1: Lunge
	-- 1.5x damage, but the hitbox stays for 6 frames. Lunges for 0.05 seconds, at 10x speed.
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

				-- RED flash means unparryable
				char.Head.AttackWarn:Emit(1)

				animations["Windup"]:Play(0.05, 2, 4) -- Faster and weighted more
				setCooldown("Ability1", game.Workspace:GetServerTimeNow())
				cancelWait(fTime("Ability1", "Startup"), "Startup")

				animations["Windup"]:Stop() -- Stops the animation
				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				animations["Lunge"]:Play(0, 5)
				tool.Handle.Lunge:Play()

				tool.ParticlePart.Trail.Enabled = true
				dash(120, 0.1, fTime("Ability1", "Recovery")) -- 3x Speed

				local clone = iModule:CreateHitbox(plr, tool.Name, "Ability1", char.PrimaryPart)
				cancelWait(fTime("Ability1", "Attacking"), "Attacking")

				clone.DisableHitbox:Fire()
				if char.CharacterState.Value ~= "Attacking" then -- Cancel
					animations["Lunge"]:Stop()
					tool.ParticlePart.Trail.Enabled = false
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end

				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				clone.Transparency = 1
				cancelWait(fTime("Ability1", "Recovery"), "Recovery")
				tool.ParticlePart.Trail.Enabled = false
				animations["Lunge"]:Stop()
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

local jcInput = 0
local jcChain = 0
local canChain = false

function slice(state)
	if state == false then -- Input released
		return nil
	end
	-- Ability 2: Decisive Slice
	-- The storm that is approaching.
	if jcChain >= 1 and os.clock() - jcInput >= 0.2 then
		jcInput = os.clock()
	end
	if canAttack.Value == true then
		char = tool.Parent
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid.Health > 0 and (game.Workspace:GetServerTimeNow() - lastUsed["Ability2"] > cooldowns["Ability2"] or canChain == true) then
				if jcChain >= 1 and os.clock() - jcInput >= 0.05 then
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Startup")
				jcChain = math.clamp(jcChain, 0, 2) -- Safety
				jcChain += 1
				local animator = char.Humanoid:FindFirstChild("Animator")
				if animator == nil then
					animator = Instance.new("Animator")
					animator.Parent = char.Humanoid
				end
				local tracks = char.Humanoid.Animator:GetPlayingAnimationTracks()
				for _, v in tracks do
					v:Stop(0) 
				end

				local track = nil
				if jcChain == 3 then  -- Loads a combo specific animation
					track = animator:LoadAnimation(animations["DSEnd"])
				else
					track = animator:LoadAnimation(animations["DSSwing"])
				end

				-- RED flash means unparryable
				char.Head.AttackWarn:Emit(1)

				animations["DSWindup"]:Play(0.05, 2, 4) -- Faster and weighted more
				setCooldown("Ability2", game.Workspace:GetServerTimeNow())
				cancelWait(fTime("Ability2", "Startup", jcChain), "Startup")
				animations["DSWindup"]:Stop() -- Stops the animation
				if (jcChain == 1 and char.CharacterState.Value ~= "Startup") or tool.Parent ~= char then -- Cancel
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					jcChain = 1
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				track:Play(0, 5)

				tool.ParticlePart.Trail.Enabled = true
				dash(68.75, 0.1, fTime("Ability2", "Recovery")) -- 3x Speed

				local clone = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, jcChain)
				if jcChain == 3 then
					tool.Handle.CutEnd:Play()
				else
					tool.Handle.Cut:Play()
				end

				local effectsTable = {}
				-- funny effect
				for i = 1, 8 do
					local part = Instance.new("Part")
					if jcChain == 3 then
						part.Size = Vector3.new(0.1, 0.1, 10)
						part.Color = Color3.new(0.5, 1, 1)
					else
						part.Size = Vector3.new(0.1, 0.1, 5)
						part.Color = Color3.new(1, 1, 1)
					end
					part.Material = Enum.Material.Neon
					part.Orientation = Vector3.new(math.random(0, 360), math.random(0, 360), math.random(0, 360))
					part.Position = clone.CFrame * Vector3.new(0, 0, -10)
					part.CanCollide = false
					part.CanQuery = false
					part.Parent = game.Workspace
					table.insert(effectsTable, part)
				end

				cancelWait(fTime("Ability2", "Attacking", jcChain), "Attacking")

				clone.DisableHitbox:Fire()
				if char.CharacterState.Value ~= "Attacking" then -- Cancel
					track:Stop(0)
					tool.ParticlePart.Trail.Enabled = false
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				char.CharacterHandler.StateManager.SetState:Fire("Recovery")

				-- Extra kick hit
				if jcChain == 3 then
					jcChain += 1
					cancelWait(15/60, "Recovery")
					if char.CharacterState.Value ~= "Recovery" then -- Cancel
						track:Stop(0)
						char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
						jcChain = 0
						return nil
					end

					char.CharacterHandler.StateManager.SetState:Fire("Attacking")
					local clone = iModule:CreateHitbox(plr, tool.Name, "Ability2", char.PrimaryPart, jcChain)
					dash(50, 0.1, fTime("Ability2", "Recovery", jcChain)) -- 3x Speed

					cancelWait(fTime("Ability2", "Attacking", jcChain), "Attacking")

					clone.DisableHitbox:Fire()
					if char.CharacterState.Value ~= "Attacking" then -- Cancel
						jcChain = 0
						tool.ParticlePart.Trail.Enabled = false
						char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
						return nil
					end
					char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				end

				cancelWait(fTime("Ability2", "Recovery", jcChain), "Recovery")
				tool.ParticlePart.Trail.Enabled = false
				if char.CharacterState.Value ~= "Recovery" then -- Cancel
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					jcChain = 0
					return nil
				end
				-- Insert unstun data
				char.CharacterHandler.StateManager.SetState:Fire("Idle")

				if jcChain < 3 then
					local hl = Instance.new("Highlight")
					hl.FillColor = Color3.new(1, 1, 0)
					hl.OutlineColor = Color3.new(1, 1, 1)
					hl.FillTransparency = 0.2
					hl.OutlineTransparency = 0
					hl.Parent = tool
					canChain = true
					local lastClock = os.clock()
					local origChain = jcChain
					repeat
						task.wait()
					until os.clock() - lastClock >= 0.1 or char.CharacterState.Value ~= "Idle" or canChain == false
					hl:Destroy()
					canChain = false
					task.wait()
					if jcChain <= origChain then
						jcChain = 0
					end
				else
					jcChain = 0
				end
				track:Stop()
				task.wait(1)
				track:Destroy()
				for i = 1, #effectsTable do
					effectsTable[i]:Destroy()
				end
			end
		end
	end
end

function ultimate(state)
	if state == false then
		return nil
	end
	-- Ultimate: 「Grandmaster’s Perfected Flurry Of Blades」
	-- A cutscene attack. Discombobulate.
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

				animations["UltWindup"]:Play(0.05, 2, 0.8) -- Faster and weighted more
				-- Startup VFX/SFX
				tool.Handle.UltActivate:Play()
				tool.ParticlePart.Glow.Enabled = true
				tool.ParticlePart.Charge.Enabled = true
				tool.ParticlePart.ChargeInner.Enabled = true

				cancelWait(fTime("Ultimate", "Startup"), "Startup")

				tool.ParticlePart.Glow.Enabled = false
				tool.ParticlePart.Charge.Enabled = false
				tool.ParticlePart.ChargeInner.Enabled = false
				animations["UltWindup"]:Stop() -- Stops the animation
				if char.CharacterState.Value ~= "Startup" or tool.Parent ~= char then -- Cancel
					if char.CharacterState.Value == "Startup" then
						char.CharacterHandler.StateManager.SetState:Fire("Idle")
					end
					return nil
				end

				setCooldown("Ultimate", game.Workspace:GetServerTimeNow() - (cooldowns["Ultimate"] * 0.7))
				char.CharacterHandler.StateManager.SetState:Fire("Attacking")
				animations["UltSwing"]:Play(0, 5)
				tool.Handle.UltSwing:Play()

				tool.ParticlePart.Trail.Enabled = true
				dash(200, fTime("Ultimate", "Attacking"), fTime("Ultimate", "Recovery")) -- 3x Speed

				local clone = iModule:CreateHitbox(plr, tool.Name, "Ultimate", char.PrimaryPart)
				cancelWait(fTime("Ultimate", "Attacking"), "Attacking")
				clone.DisableHitbox:Fire()
				tool.ParticlePart.Trail.Enabled = false
				local hitList = nil
				task.spawn(function()
					hitList = clone.GetHits:Invoke()
				end)

				local recoveryTime = fTime("Attack", "Recovery")
				animations["UltSwing"]:Stop()
				animations["UltFail"]:Play(0, 5)
				local success = false

				task.spawn(function()
					for i = 1, 30 do
						if char == nil or char:FindFirstChild("Humanoid") == nil or char.Humanoid.Health <= 0 then
							return nil -- dead
						end
						hitList = clone.GetHits:Invoke()
						if hitList ~= nil and #hitList > 0 then
							break
						end
						task.wait()
					end
					if hitList ~= nil and #hitList > 0 then
						success = true
						animations["UltFail"]:Stop()
						char.CharacterHandler.EffectsManager.Inflict:Fire("Dodge", 1, 99)
						setCooldown("Ultimate", game.Workspace:GetServerTimeNow())
						table.insert(hitList, 1, plr)
						local connections = {} -- To remove players from hitlist
						for i = 1, #hitList do -- Activate all cutscenes
							local hitPlr = game:GetService("Players"):GetPlayerFromCharacter(hitList[i])
							local parts = nil
							if hitList[i].Parent == game:GetService("Players") then
								hitList[i].Character.CharacterHandler.StateManager.SetState:Fire("Ultimate")
								hitList[i].Character.CharacterHandler.StateManager.SetLastIdle:Fire("Ultimate")
								rStorage.CutsceneManagement.StartCutscene:FireClient(hitList[i], "EikitoUlt", hitList)
								parts = hitList[i].Character:GetChildren()

								table.insert(connections, hitList[i].Character.Destroying:Once(function()
									table.remove(hitList, table.find(hitList, hitList[i]))
								end))
							else
								hitList[i].CharacterHandler.StateManager.SetState:Fire("Ultimate")
								hitList[i].CharacterHandler.StateManager.SetLastIdle:Fire("Ultimate")
								if hitPlr then
									rStorage.CutsceneManagement.StartCutscene:FireClient(hitPlr, "EikitoUlt", hitList)
								end
								parts = hitList[i]:GetChildren()

								table.insert(connections, hitList[i].Destroying:Once(function()
									table.remove(hitList, table.find(hitList, hitList[i]))
								end))
							end

							for i = 1, #parts do
								if parts[i].ClassName == "BasePart" then
									rParams:AddToFilter(parts[i])
								end
							end
						end

						local startTime = os.clock()
						local target = 0
						local function syncWait(timer)
							target += timer
							repeat
								task.wait()
							until os.clock() - startTime >= target
						end

						local function hitbox(s: Vector3, e: Vector3, sizeAdd: Vector3, hitnum, sound)
							task.spawn(function()
								local mp = (s + e)/2
								local clone = iModule:CreateHitbox(plr, tool.Name, "Ultimate", CFrame.new(mp, e), hitnum)
								clone.Size = Vector3.new(0, 0, (s - e).Magnitude) + sizeAdd
								if sound then
									clone.Script.HitSound.SoundId = "rbxassetid://"..tostring(sound)
								end
								task.wait(0.1)
								clone.DisableHitbox:Fire()
							end)
						end

						local function drawGhosts(origin: CFrame, cFrame: CFrame, ghosts: number)
							if ghosts > 0 then
								task.spawn(function()
									for i = 1, ghosts do
										task.spawn(function()
											char.Archivable = true
											local gTemplate = char:Clone()
											local tweens = {}
											for i, part in pairs(gTemplate:GetDescendants()) do
												if part.ClassName == "BasePart" or part.ClassName == "MeshPart" then
													part.Transparency = 0.5
													part.Color = Color3.new(0.5, 1, 1)
													part.CanCollide = false
													part.CanTouch = false
													part.CanQuery = false
													part.Anchored = true
													local t = ts:Create(part, TweenInfo.new(0.3), {Transparency = 1})
													t:Play()
													table.insert(tweens, t)
												else
													part:Destroy()
												end
											end
											gTemplate.Parent = game.Workspace
											gTemplate:PivotTo(origin:Lerp(cFrame, i/(ghosts + 1)))
											-- For example, this creates a ghost at 1/2 for 1 ghost,
											-- 2 ghosts at 1/3 and 2/3 for 2 ghosts, etc.
											task.wait(0.3)
											for i = 1, #tweens do
												tweens[i]:Destroy()
											end
											gTemplate:Destroy()
										end)
										task.wait(0.2/ghosts)
									end
								end)
							end
						end

						local function pivot(cFrame: CFrame, ghosts: number)
							-- creates like a ghost effect every time you teleport
							local origin = char.PrimaryPart.CFrame
							char:PivotTo(cFrame)
							-- the actual ghost stuff
							if ghosts > 0 then
								drawGhosts(origin, cFrame, ghosts)
							end
						end

						local originalCF = hitList[2]:GetPivot()
						local originalPos = originalCF.Position
						
						local function updateCF()
							for i = 2, #hitList do
								if hitList[i]:FindFirstChild("Humanoid") and hitList[i].Humanoid.Health <= 0 then
									continue -- dead
								end
								
								originalCF = hitList[i]:GetPivot()
								originalPos = originalPos
							end
						end

						syncWait(0.75 + plr:GetNetworkPing())
						-- Put the player in position, 30 studs away
						local originalPlrCF = char.PrimaryPart.CFrame

						local available = {}

						for i = 0, 11 do
							local rCast = game.Workspace:Raycast(originalPos,
								(originalCF * CFrame.Angles(0, math.rad(i * 30), 0)).LookVector * 30,
								rParams
							)
							if rCast == nil then -- Clear!
								available[i * 30] = true
								char:PivotTo(CFrame.new(
									originalPos + ((originalCF * CFrame.Angles(0, math.rad(i * 45), 0)).LookVector * -30),
									originalPos
									))
							end
						end
						syncWait(0.25)

						-- Ult animation starts
						-- NOTE: ALL animation tracks are temporary
						char.PrimaryPart.Anchored = true
						tool.ParticlePart.Mang:Emit(1)
						animations["Ult1"]:Play(0, 5)
						syncWait(1.5)
						-- Windup and zoom out
						tool.Handle.UltCharge:Play()
						syncWait(1)
						-- 6 small swings, 3 groups of forward and back
						local hCount = 1
						for i = 0, 2 do
							hCount += 1
							-- Forward...
							updateCF()
							animations["Swing1"]:Play()
							tool.Handle.UltSmallSwing:Play()
							tool.ParticlePart.Trail.Enabled = true
							local tw = nil

							local startPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(i * 60), 0) * Vector3.new(0, 0, 30),
								originalPos)
							local endPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(i * 60), 0) * Vector3.new(0, 0, -30),
								originalCF * CFrame.Angles(0, math.rad(i * 60), 0) * Vector3.new(0, 0, -60))
							if available[i * 60] == nil or available[math.fmod(i * 60 + 180, 360)] == nil then
								startPoint = CFrame.new(originalPlrCF.Position,
									originalPos)
								endPoint = CFrame.new(originalPos,
									originalCF * Vector3.new(0, 0, -1))
							end

							pivot(startPoint, 3)
							tw = ts:Create(char.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
								{CFrame = endPoint}
							)
							tw:Play()
							syncWait(0.05)

							hitbox(
								startPoint.Position,
								endPoint.Position,
								Vector3.new(5, 5, 5),
								hCount
							)
							drawGhosts(startPoint, 
								endPoint,
								4
							)

							tw.Completed:Wait()
							tool.ParticlePart.Trail.Enabled = false
							syncWait(0.2)
							tw:Destroy()

							-- And back!
							hCount += 1
							updateCF()
							animations["Swing2"]:Play()
							tool.Handle.UltSmallSwing:Play()
							tool.ParticlePart.Trail.Enabled = true
							if available[i * 60] and available[math.fmod(i * 60 + 180, 360)] then
								startPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(i * 60), 0) * Vector3.new(0, 0, -30),
									originalPos)
								endPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(i * 60), 0) * Vector3.new(0, 0, 30),
									originalPos)
							else
								startPoint = CFrame.new(originalPlrCF.Position,
									originalPos)
								endPoint = CFrame.new(originalPos,
									originalCF * Vector3.new(0, 0, -1))
							end

							pivot(startPoint, 3)
							tw = ts:Create(char.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
								{CFrame = endPoint}
							)
							tw:Play()
							syncWait(0.05)

							hitbox(
								startPoint.Position,
								endPoint.Position,
								Vector3.new(5, 5, 5),
								hCount
							)
							drawGhosts(startPoint, 
								endPoint,
								4
							)

							syncWait(1/30)
							if i == 2 then
								tool.Handle.UltScreech:Play()
								-- Windup 2 animation
								animations["Swing2"]:Stop(0.2)
								animations["UltMid"]:Play(0, 5)
							end
							tw.Completed:Wait()
							tool.ParticlePart.Trail.Enabled = false
							syncWait(1/6)
							tw:Destroy()
						end
						-- Windup 2
						-- give the plr AURA (an AURA) for next 3 swings
						tool.ParticlePart.Mang:Emit(2)
						tool.Handle.UltCharge2:Play()
						syncWait(2)
						-- 2 big swings
						for i = 0, 1 do
							hCount += 1
							updateCF()
							char.Head.AttackWarn:Emit(1)
							animations["UltB"..tostring(i + 1)]:Play()
							tool.Handle.UltBigSwing:Play()
							tool.ParticlePart.Trail.Enabled = true
							local tw = nil
							local startPoint = CFrame.new(originalPlrCF.Position,
								originalPos)
							local endPoint = CFrame.new(originalPos,
								originalCF * Vector3.new(0, 0, -1))
							if available[0] and available[180] then
								startPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(180 * i), 0) * Vector3.new(0, 0, -30),
									originalPos)
								endPoint = CFrame.new(originalCF * CFrame.Angles(0, math.rad(180 * i), 0) * Vector3.new(0, 0, 30),
									originalCF * CFrame.Angles(0, math.rad(180 * i), 0) * Vector3.new(0, 0, 60))
							end

							pivot(startPoint, 1 - i)
							tw = ts:Create(char.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
								{CFrame = endPoint}
							)
							tw:Play()
							syncWait(0.05)

							hitbox(
								startPoint.Position,
								endPoint.Position,
								Vector3.new(5, 7, 5),
								hCount,
								"3802270141"
							)
							drawGhosts(
								startPoint,
								endPoint,
								4
							)
							tw.Completed:Wait()
							tool.ParticlePart.Trail.Enabled = false
							syncWait(0.6)
							tw:Destroy()
						end
						-- finisher
						hCount += 1
						updateCF()
						char.Head.AttackWarn:Emit(1)
						animations["Lunge"]:Play()
						tool.Handle.UltFinisher:Play()
						tool.ParticlePart.Trail.Enabled = true

						local tw = nil
						local startPoint = CFrame.new(originalPlrCF.Position,
							originalPos)
						local endPoint = CFrame.new(originalPos,
							originalCF * Vector3.new(0, 0, -1))
						if available[0] and available[180] then
							startPoint = CFrame.new(originalCF * Vector3.new(0, 0, -30),
								originalPos)
							endPoint = CFrame.new(originalCF * Vector3.new(0, 0, 30),
								originalCF * Vector3.new(0, 0, 60))
						end

						pivot(startPoint, 0)
						tw = ts:Create(char.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
							{CFrame = endPoint}
						)
						tw:Play()
						syncWait(0.05)

						drawGhosts(
							startPoint,
							endPoint,
							4
						)
						hitbox(
							startPoint.Position,
							endPoint.Position,
							Vector3.new(5, 7, 5),
							hCount,
							"4418405082"
						)
						tw.Completed:Wait()
						tool.ParticlePart.Trail.Enabled = false
						syncWait(0.95)
						char:PivotTo(originalPlrCF)
						char.PrimaryPart.Anchored = false
						char.CharacterHandler.EffectsManager.Clear:Fire("Dodge")
						tool.ParticlePart.Mang:Clear()

						for i, con in ipairs(connections) do -- Clear all connections
							con:Disconnect()
						end
						-- destroy particles part with AURA
						task.spawn(function() -- Set everyone back to Idle
							for i = 1, #hitList do
								if hitList[i].Parent == game:GetService("Players") then
									if hitList[i].Character:FindFirstChild("CharacterState") == nil then
										return nil
									end
									task.spawn(function()
										repeat
											task.wait()
										until hitList[i].Character.CharacterState.Value == "Ultimate"
										hitList[i].Character.CharacterHandler.StateManager.SetLastIdle:Fire("Idle")
										hitList[i].Character.CharacterHandler.StateManager.SetState:Fire("Idle")
									end)
								else
									if hitList[i]:FindFirstChild("CharacterState") == nil then
										return nil
									end
									task.spawn(function()
										repeat
											task.wait()
										until hitList[i].CharacterState.Value == "Ultimate"
										hitList[i].CharacterHandler.StateManager.SetLastIdle:Fire("Idle")
										hitList[i].CharacterHandler.StateManager.SetState:Fire("Idle")
									end)
								end
							end
						end)
						return
					end
				end)

				char.CharacterHandler.StateManager.SetState:Fire("Recovery")
				clone.Transparency = 1
				cancelWait(recoveryTime, "Recovery")
				animations["UltFail"]:Stop(0.25)
				if char.CharacterState.Value ~= "Recovery" then -- Cancel
					char.CharacterHandler.MomentumController.CancelSlowdown:Fire()
					return nil
				end
				-- Insert unstun data
				if success == false then
					char.CharacterHandler.StateManager.SetState:Fire("Idle")
				end
			end
		end
	end
end

-- attack handling lol
local functions = {
	Attack = fire,
	Ability1 = lunge,
	Ability2 = slice,
	Ultimate = ultimate,
}
if isPlayer then
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Swing", "Attack", cooldowns["Attack"], nil, tool)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Lunge", "Ability1", cooldowns["Ability1"], nil, tool)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "Decisive Slice", "Ability2", cooldowns["Ability2"], nil, tool)
	kbEvents:WaitForChild("AddFrame"):FireClient(plr, "「Grandmaster’s Perfected Flurry Of Blades」", "Ultimate", cooldowns["Ultimate"], nil, tool)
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
tool.Attack.OnServerEvent:Connect(onAttack)
tool.AttackServer.Event:Connect(onAttack)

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