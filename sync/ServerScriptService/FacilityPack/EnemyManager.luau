local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const sScriptService = game:GetService("ServerScriptService")
const events = rStorage:WaitForChild("Events")
const CollectionService = game:GetService("CollectionService")

const Scorer = require(sScriptService:WaitForChild("Scorer"))
local link = Scorer:GetLink()

-- Storages
const Audio = game.Workspace:WaitForChild("Audio")
local cItems = rStorage:WaitForChild("CombatItems")
local eFolder = sStorage:WaitForChild("NPCs")

-- Enemy logics
local enemySteps = {
	["Generic"] = function(inst, info)
		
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
			Target = plr,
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