local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const sScriptService = game:GetService("ServerScriptService")
const events = rStorage:WaitForChild("Events")
const CollectionService = game:GetService("CollectionService")
const PathfindingService = game:GetService("PathfindingService")
const ts = game:GetService("TweenService")

const Scorer = require(sScriptService:WaitForChild("Scorer"))
const FacilityPack = require(script.Parent)
local link = Scorer:GetLink()

const enemyModule = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))
const enemyInfo = enemyModule:GetEnemyInfo()
local cancelWait = require(rStorage.Modules.CancelWait)
const util = require(rStorage.Modules.Utility)

-- Storages
const Audio = game.Workspace:WaitForChild("Audio")
local cItems = rStorage:WaitForChild("CombatItems")
local eFolder = sStorage:WaitForChild("NPCs")
const warnings = {
	Red = {
		Color = Color3.new(1, 0, 0),
		Sound = Audio.Attacks.RedPing
	},
	Blue = {
		Color = Color3.new(0, 1, 1),
		Sound = Audio.Attacks.BluePing
	}
}

-- CONFIG
const testingVariety = false

-- Helpers
function fTime(inst, attack, state, hitNum, variant)
	local search = enemyInfo[inst:GetAttribute("MobClass")]
	if not search then return 0 end
	
	search = search.Attacks[attack]
	if not search then return 0 end
	
	search = search.Frames
	if variant then
		search = search[variant]
	end
	if not search then return 0 end
	
	search = search[hitNum or 1]
	if not search then return 0 end
	
	search = search[state]
	return search and search/60 or 0
end
function fCancelWait(inst, attack, state, hitNum, variant)
	return cancelWait(inst,
		fTime(inst, attack, state, hitNum, variant),
		state
	)
end

function playSound(parent, sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = parent
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end
function attackWarn(parent: Instance, target: Instance, color: string, timer, state)
	task.spawn(function()
		parent.AttackWarn.Color = ColorSequence.new(warnings[color].Color)
		parent.AttackWarn:Emit(1)
		
		local s = warnings[color].Sound:Clone()
		s.Parent = parent
		s:Play()
		local tele = rStorage.CombatItems.LineTelegraph:Clone()
		for i, v in ipairs(tele:GetChildren()) do
			v.Attachment0 = parent.Parent.PrimaryPart.RootAttachment
			v.Attachment1 = target.PrimaryPart.RootAttachment
		end
 		tele.Edges.Width0 = timer * 2 + 0.2
		tele.Edges.Width1 = timer * 2 + 0.2
		tele.Center.Color = parent.AttackWarn.Color
		tele.Parent = parent.Parent
		
		local tween = ts:Create(tele.Edges, TweenInfo.new(timer, Enum.EasingStyle.Linear), {
			Width0 = 0.2,
			Width1 = 0.2
		})
		tween:Play()
		
		cancelWait(parent.Parent, timer, state or "Startup")
		-- Cleanup
		tween:Destroy()
		s:Destroy()
		tele:Destroy()
	end)
end
function pathFind(inst, info, target)
	-- edit in place
	-- Calculate a path to 
	if not info.PathInfo then
		info.PathInfo = PathfindingService:CreatePath(enemyInfo.Generic.Pathfinding)
	end
	if not info.Path then
		-- Show an effect to show enemy has locked on
	end
	if not info.LastLock or os.clock() - info.LastLock >= 0.25 then
		-- Update path
		info.LastLock = os.clock()
		if info.LastPos == nil or (target - info.LastPos).Magnitude > 10 then
			info.Path = true
			info.LastPos = target
			info.PathInfo:ComputeAsync(inst.PrimaryPart.Position, target)
			info.Waypoints = info.PathInfo:GetWaypoints()

			if info.Waypoints == nil or #info.Waypoints == 0 then
				-- Direct move
				info.Waypoints = {PathWaypoint.new(info.LastPos)}
			end

			info.StepNum = 0
		end
	end

	-- Update move direction
	if info.Waypoints then
		for i, v in ipairs(info.Waypoints) do
			-- Check for proximity
			if i == #info.Waypoints then
				-- Directly chase CURRENT position
				inst.Humanoid:MoveTo(target)
				break
			end

			if info.StepNum > i then
				continue -- Already done
			end

			-- More standard checks
			if ((inst.PrimaryPart.Position - v.Position) * vector.create(1, 0, 1)).Magnitude < 1 then
				-- Its next target is up ahead
				info.StepNum = i + 1
				-- Jump if need be
				if v.Action == Enum.PathWaypointAction.Jump then
					inst.Humanoid.Jump = true
					task.defer(function()
						inst.Humanoid.Jump = false
					end)
				end
			else
				inst.Humanoid:MoveTo(v.Position)
				break
			end
		end
	end
end
function predictivePos(inst, target, wTime, rTime, moveTime, state)
	local proceed = cancelWait(inst, wTime - rTime, state)
	if not proceed then
		return
	end
	
	local vel = vector.zero
	if typeof(target) == "Instance" then
		if target.ClassName == "Model" then
			if target.PrimaryPart then
				vel = target.PrimaryPart.AssemblyLinearVelocity
			end
			target = target.PrimaryPart.Position or target:GetPivot().Position
		elseif target:IsA("BasePart") then
			vel = target.AssemblyLinearVelocity
			target = target.Position
		else
			return
		end
	end
	
	return target + (vel * (rTime + moveTime)) -- Given the current velocity, where WOULD the target be after 0.1 seconds?
end

-- Enemy logics
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
rayParams.FilterDescendantsInstances = CollectionService:GetTagged("Enemy")

function updateParams()
	rayParams.FilterDescendantsInstances = CollectionService:GetTagged("Enemy")
end
CollectionService:GetInstanceAddedSignal("Enemy"):Connect(updateParams)
CollectionService:GetInstanceRemovedSignal("Enemy"):Connect(updateParams)

function genSequence(inst, info)
	-- generic homing enemy
	local class = inst:GetAttribute("MobClass")
	
	-- Aggressively home in on the target. When in range, do an attack.
	local actualTarget = info.Target
	local dist = (inst.PrimaryPart.Position - info.Target.PrimaryPart.Position).Magnitude
	if inst:FindFirstChild("Override") and inst.Override.ClassName == "ObjectValue" then
		if (inst.PrimaryPart.Position - actualTarget.PrimaryPart.Position).Magnitude < dist + 25 then
			actualTarget = inst.Override.Value
			dist = (inst.PrimaryPart.Position - actualTarget.PrimaryPart.Position).Magnitude
		end
	end
	if dist > enemyInfo[class].Stats.HomingRange then
		info.Path = nil
		info.LastPos = nil
		info.LastLock = 0
		info.StepNum = 0
		return -- nothin
	end
	
	pathFind(inst, info, actualTarget.PrimaryPart.Position)

	-- Attack checks
	if inst.CharacterHandler.StateManager.ActionStates.CanAttack.Value and os.clock() - info.LastUsed.Basic >= info.Cooldowns.Basic then
		-- ??? attacks in a row
		local dist = (actualTarget.PrimaryPart.Position - inst.PrimaryPart.Position)
		local raycast = game.Workspace:Shapecast(
			inst.PrimaryPart,
			dist,
			rayParams
		)
		local lineOfSight = enemyInfo[class].Stats.Wallhack or not raycast or raycast.Instance.Parent == actualTarget

		if not lineOfSight then
			return
		end

		info.LastUsed.Basic = os.clock()

		for i = 1, (enemyInfo[class].Attacks.Basic.Hits or 1) do
			-- Check for line of sight
			dist = (actualTarget.PrimaryPart.Position - inst.PrimaryPart.Position)
			raycast = game.Workspace:Shapecast(
				inst.PrimaryPart,
				dist,
				rayParams
			)
			lineOfSight = enemyInfo[class].Stats.Wallhack or not raycast or raycast.Instance.Parent == actualTarget
			local parryable = (enemyInfo[class].Attacks.Basic.Stats.Parryable == nil or enemyInfo[class].Attacks.Basic.Stats.Parryable[i] ~= false)
			if lineOfSight then
				-- Basic attack.
				inst.CharacterHandler.StateManager.SetState:Fire("Startup")
				if not parryable then
					inst.CharacterHandler.EffectsManager.Inflict:Fire("Dodge", 1, fTime(inst, "Basic", "Startup", i))
				end
				attackWarn(
					inst.Head, actualTarget,
					parryable and "Blue" or "Red",
					fTime(inst, "Basic", "Startup", i)
				)

				-- Find lock on position
				local targetPos = actualTarget.PrimaryPart.Position -- Failsafe
				task.spawn(function()
					targetPos = predictivePos(
						inst,
						actualTarget,
						fTime(inst, "Basic", "Startup", i), -- Time until lockin
						enemyInfo[class].Stats.ReactionTime,
						0.2, -- Time to move to target
						"Startup"
					) or targetPos
				end)
				local proceed = fCancelWait(inst, "Basic", "Startup", i)
				if not proceed then
					return -- No cleanup here
				end

				-- Attack
				dist = (targetPos - inst.PrimaryPart.Position)
				dist = vector.create(dist.X, math.max(dist.Y, 0), dist.Z)
				inst.CharacterHandler.StateManager.SetState:Fire("Attacking")
				inst:PivotTo(CFrame.new(
					inst.PrimaryPart.Position,
					inst.PrimaryPart.Position + (dist * vector.create(1, 0, 1))
					))
				local raycast = game.Workspace:Shapecast(
					inst.PrimaryPart,
					dist,
					rayParams
				)
				local hitbox = enemyModule:CreateEnemyHitbox(inst, class, "Basic", inst.PrimaryPart, i)
				ts:Create(inst.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
					CFrame = CFrame.new(
						(raycast and (inst.PrimaryPart.Position + (dist.Unit * raycast.Distance)) or targetPos),
						(raycast and (inst.PrimaryPart.Position + (dist.Unit * raycast.Distance)) or targetPos) + (dist * vector.create(1, 0, 1))
					)
				}):Play()
				local proceed = fCancelWait(inst, "Basic", "Attacking", i)
				hitbox.DisableHitbox:Fire()
				if not proceed then
					return -- No cleanup here
				end

				inst.CharacterHandler.StateManager.SetState:Fire("Recovery")
				local proceed = fCancelWait(inst, "Basic", "Recovery", i)
				if not proceed then
					return -- No cleanup here
				end
			end

			if i == enemyInfo[class].Attacks.Basic.Hits or 1 then
				info.LastUsed.Basic = os.clock()
			end
		end
		if inst.CharacterState.Value == "Recovery" then
			inst.CharacterHandler.StateManager.SetState:Fire("Idle")
		end
	end
end

local enemySteps = {
	["Generic"] = genSequence,
	["Rusher"] = genSequence,
	["Tank"] = genSequence,
	["Sniper"] = function(inst, info)
		-- Keep a preferred distance of [AttackRange] or higher. Quickly retreat if in range
		local dist = (inst.PrimaryPart.Position - info.Target.PrimaryPart.Position) * vector.create(1, 0, 1)
		if dist.Magnitude > enemyInfo.Sniper.Stats.HomingRange then
			info.Path = nil
			info.LastPos = nil
			info.LastLock = 0
			info.StepNum = 0
			return -- nothin
		end

		if dist.Magnitude < enemyInfo.Sniper.Stats.AttackRange then -- RETREAT
			-- wip
			pathFind(inst, info, inst.PrimaryPart.Position + dist.Unit * 50)
		else -- Advance
			pathFind(inst, info, info.Target.PrimaryPart.Position)
		end
		
		if inst.CharacterHandler.StateManager.ActionStates.CanAttack.Value and os.clock() - info.LastUsed.Basic >= info.Cooldowns.Basic then
			-- ??? attacks in a row
			local dist = (info.Target.PrimaryPart.Position - inst.PrimaryPart.Position)
			local raycast = game.Workspace:Raycast(
				inst.PrimaryPart.Position,
				dist,
				rayParams
			)
			local lineOfSight = enemyInfo.Sniper.Stats.Wallhack or not raycast or raycast.Instance.Parent == info.Target

			if not lineOfSight then
				return
			end

			info.LastUsed.Basic = os.clock()
			playSound(inst.PrimaryPart, Audio.Attacks.Shot)
			
			local gun = rStorage.CombatItems.Bullet:Clone()
			gun.CFrame = CFrame.new(
				inst.RightHand.Position,
				raycast and raycast.Position or inst.PrimaryPart.Position
			) * CFrame.Angles(0, math.rad(90), 0)
			gun.Shape = Enum.PartType.Ball
			gun.Material = Enum.Material.Neon
			gun.Color = Color3.new(1, 0, 0)
			enemyModule:InitBullet(inst, "Sniper", "Basic", gun)
		end
	end,
	["Sapper"] = function(inst, info)
		if info.Sapped then -- my job is done
			genSequence(inst, info)
			inst.PrimaryPart.Sapping:Stop()
			return
		end
		if inst.Health.Value <= 0 then
			inst.PrimaryPart.Sapping:Stop()
		end
		
		-- Mark an obstacle and sap
		if info.Origin == nil then
			info.Origin = os.clock()
		end
		if info.StoredAnim == nil then
			info.StoredAnim = inst.Humanoid.Animator:LoadAnimation(rStorage.CombatItems.Animations["Gigaton Punch"])
		end
		
		if os.clock() - info.Origin <= 1.5 then
			genSequence(inst, info)
			return -- Does no sap for the first 1.5 seconds
		end
		
		if info.SapTarget == nil then
			local candidates = inst.Parent.Obstacles[inst:GetAttribute("HomeEdge")]:GetChildren()
			candidates = util.skibidiShuffle(candidates)
			for i = 1, #candidates do
				if candidates[i].ClassName == "Model" and candidates[i].PrimaryPart then
					if candidates[i].PrimaryPart:GetAttribute("State") == "Idle" then
						info.SapTarget = candidates[i].PrimaryPart
						break
					end
				end
			end
			if info.SapTarget == nil then
				for i = 1, #candidates do
					if candidates[i].ClassName == "Model" and candidates[i].PrimaryPart then
						info.SapTarget = candidates[i].PrimaryPart
						break
					end
				end
			end
		end
		
		if info.SapTarget == nil then
			genSequence(inst, info)
			return
		end
		
		pathFind(inst, info, info.SapTarget.Position)
		
		local dist = (info.SapTarget.Position - inst.PrimaryPart.Position) * vector.create(1, 0, 1)
		if dist.Magnitude < 25 and inst.CharacterState.Value == "Idle" then
			if info.SapTime == 0 or info.SapTime == nil then
				info.SapTime = os.clock() -- One time set on positive edge
				inst.PrimaryPart.Sapping:Play()
				info.StoredAnim:Play(0, 2)
			end
			-- TODO: VERY CLEAR indiactor that something evil is about to happen
			if os.clock() - info.SapTime >= 5 then -- Sapped
				info.Sapped = true
				local target = FacilityPack:Get(inst.Parent)
				if target then
					target.ObstacleManager.BoostObstacle(info.SapTarget.Parent, info.Owner)
				end
			end
		elseif info.SapTime ~= 0 then
			info.SapTime = 0
			inst.PrimaryPart.Sapping:Stop()
			info.StoredAnim:Stop()
		end
	end,
}

-- Actual module stuff
function module.Initiate(facility)
	local retState = {}
	
	local obstacles = facility:WaitForChild("Obstacles")
	
	local enemies = {}
	local quotas = {
		-- Defaults to Generic
		{Name = "Rusher", Value = 0, Max = 3}, -- THREE attacks in a row, glass cannon
		{Name = "Tank", Value = 0, Max = 5}, -- Attacks must be EVADED, then countered
		{Name = "Sniper", Value = 0, Max = 7}, -- Projectile attacks. Parry them back
		{Name = "Sapper", Value = 0, Max = 10}, -- Enables an obstacle if allowed to get to one uninterrupted for 5 seconds, then behaves as Generic.
	}
	if testingVariety then
		for i, v in ipairs(quotas) do
			v.Max = 1
		end
	end
	
	-- Module functions
	function retState.Spawn(point, plr, classOverride)
		if point.Parent.Parent ~= obstacles then
			return -- NO
		end
		
		-- Find and reset applicable quota
		local actualClass = nil
		for i, v in ipairs(quotas) do
			if v.Value >= v.Max then
				actualClass = i -- Quota met! But is there higher?
			end
		end
		
		if actualClass then
			quotas[actualClass].Value -= quotas[actualClass].Max
		end
		
		actualClass = classOverride or (actualClass and quotas[actualClass].Name) or "Generic"
		
		local enemyPool = eFolder:FindFirstChild(actualClass) and eFolder[actualClass]:GetChildren()
		if not enemyPool then
			return -- Nope.
		end
		
		local enemy = enemyPool[math.random(1, #enemyPool)]:Clone()
		enemy:PivotTo(point.CFrame)
		
		for i, v in pairs(enemyInfo[actualClass].Stats) do
			if enemy:FindFirstChild(i) then
				enemy[i].Value = v
			end
		end
		
		enemy.Parent = facility
		enemy:SetAttribute("HomeEdge", point.Parent.Name)

		enemy.PrimaryPart:SetNetworkOwner(nil)
		
		enemies[enemy] = {
			Info = {
				Target = plr and plr.Character,
				Owner = plr,
			},
			Step = enemySteps[actualClass]
		}
		
		-- TODO: play spawn effect
		
		for i, v in ipairs(quotas) do
			if v.Name == actualClass then continue end
			v.Value += 1 or 0 -- TODO: actually make this scale with intensity
		end
		
		task.spawn(function()
			enemy:WaitForChild("CharacterHandler"):WaitForChild("DeathManager"):WaitForChild("Died").Event:Once(function()
				enemies[enemy] = nil
				
				if enemy:FindFirstChild("CharacterHandler") then
					local credit = enemy.CharacterHandler.DamageManager.GetLastHit:Invoke()
					facility.Events.EnemyClear:Fire(enemy, credit and credit.owner)
				end
			end)
		end)
		
		return enemy
	end
	
	function retState.Reset()
		for i, v in pairs(enemies) do
			enemies[i] = nil
			i:Destroy()
		end
		
		for i, v in pairs(quotas) do
			v.Value = 0
		end
	end
	
	function retState.Update(dt)
		for i, v in pairs(enemies) do
			if i:FindFirstChild("Hitstop") and i.Hitstop.Value > 0 then
				continue -- do nothin
			end
			
			if v.Info.Target == nil or v.Info.Target.PrimaryPart == nil then
				-- No longer needed
				i.CharacterHandler.DeathManager.Died:Fire()
				continue
			end
			if i.PrimaryPart == nil then
				continue -- wat dhe he
			end

			if v.Info.Cooldowns == nil then
				v.Info.Cooldowns = enemyModule:GetEnemyCooldowns(i:GetAttribute("MobClass"))
				v.Info.LastUsed = {}
				for name, value in pairs(v.Info.Cooldowns) do
					v.Info.LastUsed[name] = os.clock()
				end
			end
			
			task.spawn(v.Step, i, v.Info)
		end
	end
	
	-- After the player leaves
	local function cleanup()
		for i, v in pairs(enemies) do
			enemies[i] = nil
			i:Destroy()
		end
		-- not much you have to do, the entire thing is destroyed
	end

	facility.Destroying:Once(cleanup)
	
	return retState
end

return module