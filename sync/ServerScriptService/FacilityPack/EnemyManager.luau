local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const sScriptService = game:GetService("ServerScriptService")
const events = rStorage:WaitForChild("Events")
const CollectionService = game:GetService("CollectionService")
const PathfindingService = game:GetService("PathfindingService")

const Scorer = require(sScriptService:WaitForChild("Scorer"))
local link = Scorer:GetLink()

const enemyInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("CombatInfo")):GetEnemyInfo()

-- Storages
const Audio = game.Workspace:WaitForChild("Audio")
local cItems = rStorage:WaitForChild("CombatItems")
local eFolder = sStorage:WaitForChild("NPCs")

-- Enemy logics
local enemySteps = {
	["Generic"] = function(inst, info)
		-- Aggressively home in on the target. When in range, do an attack.
		if info.Target == nil or info.Target.PrimaryPart == nil then
			-- No longer needed
			inst.CharacterHandler.Died:Fire()
			return
		end
		if inst.PrimaryPart == nil then
			return -- wat dhe he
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
			info.PathInfo = PathfindingService:CreatePath()
		end
		if not info.Path then
			-- Show an effect to show enemy has locked on
		end
		if os.clock() - info.LastLock >= 0.25 then
			-- Update path
			info.LastLock = os.clock()
			if info.LastPos == nil or (info.Target.PrimaryPart.Position - info.LastPos).Magnitude > 15 then
				info.Path = info.PathInfo:ComputeAsync(inst.PrimaryPart.Position, info.Target.PrimaryPart.Position)
				info.LastPos = info.Target.PrimaryPart.Position
				info.Waypoints = info.Path:GetWaypoints()
				info.StepNum = 0
			end
			
			-- Update move direction
			for i, v in ipairs(info.Waypoints) do
				if info.StepNum > i then
					continue -- Already done
				end
				
				-- Check for proximity
				if (inst.PrimaryPart.Position - v.Position).Magnitude < 1 then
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
				end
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
		local actualClass = "Generic"
		for i, v in ipairs(quotas) do
			if v.Value >= v.Max then
				actualClass = i -- Quota met! But is there higher?
			end
		end
		
		actualClass = classOverride or quotas[actualClass].Name
		
		local enemyPool = eFolder:FindFirstChild(actualClass) and eFolder[actualClass]:GetChildren()
		if not enemyPool then
			return -- Nope.
		end
		
		local enemy = enemyPool[math.random(1, #enemyPool)]:Clone()
		enemy:PivotTo(point.CFrame)
		enemy.Parent = facility
		
		enemies[enemy] = {
			Info = {},
			Target = plr and plr.Character,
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
			end)
		end)
		
		return enemy
	end
	
	function retState.Update(dt)
		for i, v in pairs(enemies) do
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