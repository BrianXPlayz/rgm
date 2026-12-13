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
local link = Scorer:GetLink()

const enemyModule = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo"))
const enemyInfo = enemyModule:GetEnemyInfo()
local cancelWait = require(rStorage.Modules.CancelWait)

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
function predictivePos(inst, target, wTime, rTime, moveTime, state)
	local proceed = cancelWait(inst, wTime - rTime, state)
	if not proceed or target.Parent == nil or not target.PrimaryPart then
		return
	end
	
	local cf = target.PrimaryPart.Position
	local vel = target.PrimaryPart.AssemblyLinearVelocity
	return cf + (vel * (rTime + moveTime)) -- Given the current velocity, where WOULD the target be after 0.1 seconds?
end

-- Enemy logics
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = CollectionService:GetTagged("Enemy")

function updateParams()
	rayParams.FilterDescendantsInstances = CollectionService:GetTagged("Enemy")
end
CollectionService:GetInstanceAddedSignal("Enemy"):Connect(updateParams)
CollectionService:GetInstanceRemovedSignal("Enemy"):Connect(updateParams)

local enemySteps = {
	["Generic"] = function(inst, info)
		-- Aggressively home in on the target. When in range, do an attack.
		if info.Target == nil or info.Target.PrimaryPart == nil then
			-- No longer needed
			inst.CharacterHandler.DeathManager.Died:Fire()
			return
		end
		if inst.PrimaryPart == nil then
			return -- wat dhe he
		end
		
		if info.Cooldowns == nil then
			info.Cooldowns = enemyModule:GetEnemyCooldowns("Generic")
			info.LastUsed = {}
			for i, v in pairs(info.Cooldowns) do
				info.LastUsed[i] = os.clock()
			end
		end
		
		local dist = (inst.PrimaryPart.Position - info.Target.PrimaryPart.Position).Magnitude
		if dist > enemyInfo.Generic.Stats.HomingRange then
			info.Path = nil
			info.LastPos = nil
			info.LastLock = 0
			info.StepNum = 0
			return -- nothin
		end
		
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
			if info.LastPos == nil or (info.Target.PrimaryPart.Position - info.LastPos).Magnitude > 10 then
				info.Path = true
				info.LastPos = info.Target.PrimaryPart.Position
				info.PathInfo:ComputeAsync(inst.PrimaryPart.Position, info.Target.PrimaryPart.Position)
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
					inst.Humanoid:MoveTo(info.Target.PrimaryPart.Position)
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
		
		-- Attack checks
		if inst.CharacterHandler.StateManager.ActionStates.CanAttack.Value then
			-- Check for line of sight
			local dist = (info.Target.PrimaryPart.Position - inst.PrimaryPart.Position)
			local raycast = game.Workspace:Raycast(
				inst.PrimaryPart.Position,
				dist,
				rayParams
			)
			local lineOfSight = enemyInfo.Generic.Stats.Wallhack or not raycast or raycast.Instance.Parent == info.Target
			if lineOfSight and dist.Magnitude <= enemyInfo.Generic.Stats.AttackRange and os.clock() - info.LastUsed.Basic >= info.Cooldowns.Basic then
				info.LastUsed.Basic = os.clock()

				-- Basic attack.
				inst.CharacterHandler.StateManager.SetState:Fire("Startup")
				attackWarn(inst.Head, info.Target, "Blue", fTime(inst, "Basic", "Startup"))
				
				-- Find lock on position
				local targetPos = info.Target.PrimaryPart.Position -- Failsafe
				task.spawn(function()
					targetPos = predictivePos(
						inst,
						info.Target,
						fTime(inst, "Basic", "Startup"), -- Time until lockin
						enemyInfo.Generic.Stats.ReactionTime,
						0.2, -- Time to move to target
						"Startup"
					) or targetPos
				end)
				local proceed = fCancelWait(inst, "Basic", "Startup")
				if not proceed then
					return -- No cleanup here
				end

				-- Attack
				dist = (targetPos - inst.PrimaryPart.Position)
				inst.CharacterHandler.StateManager.SetState:Fire("Attacking")
				inst:PivotTo(CFrame.new(
					inst.PrimaryPart.Position,
					inst.PrimaryPart.Position + (dist * vector.create(1, 0, 1))
				))
				local raycast = game.Workspace:Raycast(
					inst.PrimaryPart.Position,
					dist,
					rayParams
				)
				local hitbox = enemyModule:CreateEnemyHitbox(inst, "Generic", "Basic", inst.PrimaryPart)
				ts:Create(inst.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
					CFrame = CFrame.new(
						(raycast and raycast.Position or targetPos),
						(raycast and raycast.Position or targetPos) + (dist * vector.create(1, 0, 1))
					) * CFrame.new(0, 0, 1.5)
				}):Play()
				local proceed = fCancelWait(inst, "Basic", "Attacking")
				hitbox.DisableHitbox:Fire()
				if not proceed then
					return -- No cleanup here
				end
				
				inst.CharacterHandler.StateManager.SetState:Fire("Recovery")
				local proceed = fCancelWait(inst, "Basic", "Recovery")
				if not proceed then
					return -- No cleanup here
				end
				inst.CharacterHandler.StateManager.SetState:Fire("Idle")
			end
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
	}
	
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

		enemy.PrimaryPart:SetNetworkOwner(nil)
		
		enemies[enemy] = {
			Info = {
				Target = plr and plr.Character,
			},
			Step = enemySteps[actualClass]
		}
		
		-- TODO: play spawn effect
		
		for i, v in ipairs(quotas) do
			if v.Name == actualClass then continue end
			v.Value += 1 or 0 -- TODO: actually make this scale with intensity
		end
		
		task.spawn(function()
			enemy:WaitForChild("CharacterHandler"):WaitForChild("DeathManager"):WaitForChild("Died").Event:Connect(function()
				enemies[enemy] = nil
				
				if enemy:FindFirstChild("CharacterHandler") then
					local credit = enemy.CharacterHandler.DamageManager.GetLastHit:Invoke()
					facility.Events.EnemyClear:Fire(enemy, credit and credit.owner)
				end
			end)
		end)
		
		return enemy
	end
	
	function retState.Clear()
		for i, v in pairs(enemies) do
			enemies[i] = nil
			i:Destroy()
		end
	end
	
	function retState.Update(dt)
		for i, v in pairs(enemies) do
			if i:FindFirstChild("Hitstop") and i.Hitstop.Value > 0 then
				continue -- do nothin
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