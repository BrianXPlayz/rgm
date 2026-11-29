local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")
const Scorer = require(sScriptService:WaitForChild("Scorer"))

-- VERY IMPORTANT: Adjacency Matrix (?)
const matrix = {
	ReactorControl = {
		MainLobby = "EdgeA"
	},
	MainLobby = {
		ReactorControl = "EdgeA",
		MiscLabs = "EdgeB",
		MaintenanceJunction = "EdgeC",
		FuelLabs = "EdgeD",
	},
	MiscLabs = {
		MainLobby = "EdgeB",
		SciJunction = "EdgeE",
	},
	MaintenanceJunction = {
		ReacOpsHQ = "EdgeF",
		MainLobby = "EdgeC",
		Cafeteria = "EdgeG",
		MaintenanceHQ = "EdgeH",
	},
	MaintenanceHQ = {
		MaintenanceJunction = "EdgeH"
	},
	Cafeteria = {
		MaintenanceJunction = "EdgeG"
	},
	ReacOpsHQ = {
		MaintenanceJunction = "EdgeF",
		StorageA = "EdgeI",
		LiquidTanks = "EdgeJ",
	},
	SciJunction = {
		MiscLabs = "EdgeE",
		FuelLabs = "EdgeK",
		Server = "EdgeL",
		Turbine = "EdgeM",
	},
	FuelLabs = {
		SciJunction = "EdgeK",
		MainLobby = "EdgeD",
		StorageB = "EdgeN",
	},
	Server = {
		SciJunction = "EdgeL",
	},
	Turbine = {
		SciJunction = "EdgeM",
		Entrance = "EdgeO"
	},
	StorageB = {
		FuelLabs = "EdgeN",
		Entrance = "EdgeQ",
		BreakRoom = "EdgeS",
	},
	BreakRoom = {
		StorageB = "EdgeS",
		Entrance = "EdgeT",
		MiningOps = "EdgeU",
		Conference = "EdgeV",
	},
	Conference = {
		BreakRoom = "EdgeV",
		MiningOps = "EdgeW",
		Entrance = "EdgeX",
	},
	MiningOps = {
		Conference = "EdgeW",
		BreakRoom = "EdgeU",
		Entrance = "EdgeY",
		StorageA = "EdgeZ",
	},
	StorageA = {
		ReacOpsHQ = "EdgeI",
		MiningOps = "EdgeZ",
	},
	LiquidTanks = {
		ReacOpsHQ = "EdgeJ"
	},
	Entrance = {
		MiningOps = "EdgeY",
		Conference = "EdgeX",
		BreakRoom = "EdgeT",
		StorageB = "EdgeQ",
		Turbine = "EdgeO"
	},
	
}
const edges = {
	EdgeA = {}, -- ReactorControl - MainLobby
	EdgeB = {}, -- MainLobby - MiscLabs
	EdgeC = {}, -- MainLobby - MaintenanceJunction
	EdgeD = {}, -- MainLobby - FuelLabs
	EdgeE = {}, -- MiscLabs - SciJunction
	EdgeF = {}, -- ReacOpsHQ - MaintenanceJunction
	EdgeG = {}, -- MaintenanceJunction - Cafeteria
	EdgeH = {}, -- MaintenanceJunction - MaintenanceHQ
	EdgeI = {}, -- ReacOpsHQ - StorageA
	EdgeJ = {}, -- ReacOpsHQ - LiquidTanks
	EdgeK = {}, -- FuelLabs - SciJunction
	EdgeL = {}, -- SciJunction - Server
	EdgeM = {}, -- SciJunction - Turbine
	EdgeN = {}, -- StorageB - FuelLabs
	EdgeO = {}, -- Turbine - Entrance
	EdgeQ = {}, -- StorageB - Entrance
	EdgeS = {}, -- BreakRoom - StorageB
	EdgeT = {}, -- BreakRoom - Entrance
	EdgeU = {}, -- MiningOps - BreakRoom
	EdgeV = {}, -- Conference - BreakRoom
	EdgeW = {}, -- MiningOps - Conference
	EdgeX = {}, -- Conference - Entrance
	EdgeY = {}, -- MiningOps - Entrance
	EdgeZ = {}, -- StorageA - MiningOps
}

const classes = {
	-- [ClassName] = {Warning, Active}
	PipeLeak = {
		WarnTime = 2,
		ActiveTime = 10,
		DamageRate = true, -- Damage is dealt PER SECOND
		Damage = 2.5, -- Per second. Otherwise a 1-time decrease
		
		ActiveDrain = 0.025, -- % of total power gen
		DamagingDrain = 0.05, -- % of total power gen
	}
}

const states = {
	Idle = true,
	Warning = true,
	Active = true,
	Damaging = true
}

local link = Scorer:GetLink()

function module.Initiate(facility)
	local retState = {}
	local connections = {}
	
	local obstacles = facility:WaitForChild("Obstacles")
	local active = {} -- Active obstacles
	
	local chains = {} -- For players chaining obstacles
	
	-- LITERALLY everything is in here
	function retState.ToggleObstacle(inst, state, plr)
		if inst.PrimaryPart == nil then
			return nil
		end
		
		local pPart = inst.PrimaryPart
		if pPart:GetAttribute("State") == nil then
			pPart:SetAttribute("State", "Idle")
		end
		local class = classes[inst:GetAttribute("Class")]
		
		local aMult, dMult
		if plr and link[plr] then
			aMult = link[plr].IntensityInfo.WarnMultiplier or 1
			dMult = link[plr].IntensityInfo.GraceMultiplier or 1
		end
		
		if state == true then -- Set deadlines
			pPart:SetAttribute("State", "Warning")
			pPart:SetAttribute("ActiveTime", game.Workspace:GetServerTimeNow() + 
				class.WarnTime * (aMult or 1)
			)
			pPart:SetAttribute("DammageTime", game.Workspace:GetServerTimeNow() + 
				class.WarnTime * (aMult or 1) + class.ActiveTime * (dMult or 1)
			)
			pPart:SetAttribute("Target", plr and plr.UserId or 0)
			active[inst] = true
		else
			if pPart:GetAttribute("State") ~= "Idle" then
				local user = pPart:GetAttribute("Target")
				if user ~= 0 and user ~= nil and user ~= plr.UserId then
					-- WRONG PERSON
					return
				end
			end
			pPart:SetAttribute("State", "Idle")
			pPart:SetAttribute("ActiveTime", nil)
			pPart:SetAttribute("DamageTime", nil)
			pPart:SetAttribute("Target", nil)
			active[inst] = nil
		end
	end
	
	function retState.Chain(plr, length)
		if chains[plr] == nil then
			chains[plr] = "ReactorControl"
		end
		
		local usedUp = {} -- Do not repeat segments
		local sequence = {} -- Sequence of groups
		local sEdges = {} -- Edges to trigger, in order.
		for i = 1, length do -- Length is CONTINUOUS.
			local current = matrix[chains[plr] or sequence[i - 1]]
			-- Get all the connections there are
			local possibilities = {}
			for key, val in pairs(current) do -- O(n) sadly
				table.insert(possibilities, key)
			end
			
			repeat
				local index = math.random(1, #possibilities)
				if usedUp[index] == nil then
					break
				end
			end
		end
		
		return true -- Chain complete. Ready for next.
	end
	
	function retState.Update(dt)
		-- Change states of every obstacle + calculate damage taken
		local st = game.Workspace:GetServerTimeNow()
		local rStats = {} -- Impact on each
		
		for inst, isActive in pairs(active) do
			local state = inst.PrimaryPart:GetAttribute("State")
			local class = classes[inst.PrimaryPart:GetAttribute("Class")]
			local ID = inst.PrimaryPart:GetAttribute("Target")
			
			if rStats[ID] == nil then
				rStats.ID = {Power = 0, Integrity = 0}
			end
			
			if state == "Warning" then
				if st >= inst.PrimaryPart:GetAttribute("ActiveTime") then
					inst.PrimaryPart:SetAttribute("State", "Active")
				end
			elseif state == "Active" then
				if st >= inst.PrimaryPart:GetAttribute("DammageTime") then
					if not class.DamageRate then -- One-off damage
						rStats.ID.Damage += (class.Damage)
						retState.ToggleObstacle(inst, false)
					else
						inst.PrimaryPart:SetAttribute("State", "Damaging")
					end
				end
				-- Add up to total damage
				rStats.ID.Power += (class.ActiveDrain)
			elseif state == "Damaging" then
				rStats.ID.Power += (class.DamagingDrain)
				if class.DamageRate then
					rStats.ID.Damage += (class.Damage * dt)
				end
			end
		end
		return rStats
	end
	
	local function onClear(inst, credit)
		if inst.PrimaryPart == nil or inst.PrimaryPart:GetAttribute("State") == "Idle" then
			return nil -- Not clearable
		end
		
		facility.Events.ObstacleClear:Fire(inst, credit)
		retState.ToggleObstacle(inst, false, credit)
	end
	table.insert(connections, facility:WaitForChild("Events"):WaitForChild("ObstacleTrigger").Event:Connect(onClear))
	
	-- After the player leaves
	local function cleanup()
		for i, v in pairs(connections) do
			v:Disconnect()
		end
		-- not much you have to do, the entire thing is destroyed
	end
	
	facility.Destroying:Once(cleanup)
	
	return retState
end

return module