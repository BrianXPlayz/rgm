local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")
const Players = game:GetService("Players")

const Scorer = require(sScriptService:WaitForChild("Scorer"))
const util = require(rStorage.Modules.Utility)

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
		MaintenanceJunction = "EdgeBC",
	},
	MaintenanceJunction = {
		ReacOpsHQ = "EdgeF",
		MainLobby = "EdgeC",
		Cafeteria = "EdgeG",
		MaintenanceHQ = "EdgeH",
		MiscLabs = "EdgeBC",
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
		Entrance = "EdgeO",
		StorageB = "EdgeAA", -- how EXCELlent
	},
	StorageB = {
		FuelLabs = "EdgeN",
		Entrance = "EdgeQ",
		BreakRoom = "EdgeS",
		Turbine = "EdgeAA",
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
	EdgeA = {"EdgeA"}, -- ReactorControl - MainLobby
	EdgeB = {"MainToEng", "MainToLabs"}, -- MainLobby - MiscLabs
	EdgeC = {"MainToEng", "MainToMaint"}, -- MainLobby - MaintenanceJunction
	EdgeBC = {"MainToLabs", "MainToMaint"}, -- MiscLabs - MaintenanceJunction
	EdgeD = {"EdgeD"}, -- MainLobby - FuelLabs
	EdgeE = {"EdgeE"}, -- MiscLabs - SciJunction
	EdgeF = {"EdgeF"}, -- ReacOpsHQ - MaintenanceJunction
	EdgeG = {"EdgeG"}, -- MaintenanceJunction - Cafeteria
	EdgeH = {"EdgeH"}, -- MaintenanceJunction - MaintenanceHQ
	EdgeI = {"EdgeI"}, -- ReacOpsHQ - StorageA
	EdgeJ = {"EdgeJ"}, -- ReacOpsHQ - LiquidTanks
	EdgeK = {"EdgeK"}, -- FuelLabs - SciJunction
	EdgeL = {"EdgeL"}, -- SciJunction - Server
	EdgeM = {"EdgeM"}, -- SciJunction - Turbine
	EdgeN = {"EdgeN"}, -- StorageB - FuelLabs
	EdgeO = {"TurbToETS", "ETS", "EntToETS"}, -- Turbine - Entrance
	EdgeQ = {"StoToETS", "ETS", "EntToETS"}, -- StorageB - Entrance
	-- Edge P and R went missing because we don't have any PR department
	-- these dad jokes are gonna get me DQed from Taiyaki
	EdgeS = {"EdgeS"}, -- BreakRoom - StorageB
	EdgeT = {"BreakToECBM", "ECBM", "EntToECBM"}, -- BreakRoom - Entrance
	EdgeU = {"BreakToECBM", "ECBM", "MineToECBM"}, -- MiningOps - BreakRoom
	EdgeV = {"ConfToECBM", "ECBM", "BreakToECBM"}, -- Conference - BreakRoom
	EdgeW = {"ConfToECBM", "ECBM", "MineToECBM"}, -- MiningOps - Conference
	EdgeX = {"ConfToECBM", "ECBM", "EntToECBM"}, -- Conference - Entrance
	EdgeY = {"EntToECBM", "ECBM", "MineToECBM"}, -- MiningOps - Entrance
	EdgeZ = {"EdgeZ"}, -- StorageA - MiningOps
	EdgeAA = {"StoToETS", "ETS", "TurbToETS"},
}
const roomWeights = {
	
}

const classes = {
	-- [ClassName] = {Warning, Active}
	PipeLeak = {
		Tool = "Hammer", -- What tool is needed to clear (ignored in seismic shuffle)
	
		WarnTime = 2,
		ActiveTime = 12.5,
		DamageRate = true, -- Damage is dealt PER SECOND
		Damage = 2, -- Per second. Otherwise a 1-time decrease
		
		ActiveDrain = 0.025, -- % of total power gen
		DamagingDrain = 0.05, -- % of total power gen
	},
	FuseBox = {
		Tool = "Wrench",
		
		WarnTime = 1,
		ActiveTime = 8.5,
		DamageRate = true,
		Damage = 1,
		
		ActiveDrain = 0.035,
		DamagingDrain = 0.1,
	},
	FloorPanel = {
		Tool = "Drill",
		
		WarnTime = 2.5,
		ActiveTime = 10,
		DamageRate = true,
		Damage = 1.5,
		
		ActiveDrain = 0,
		DamagingDrain = 0
	},
	ReliefValve = {
		Tool = "Saw",

		WarnTime = 1.5,
		ActiveTime = 15,
		DamageRate = true,
		Damage = 3,

		ActiveDrain = 0.01,
		DamagingDrain = 0.05
	},
	FloorWire = {
		-- mainly player & power damage
		Tool = "Hammer",
		WarnTime = 2,
		
		ActiveDrain = 0.1,
	},
	Terminal = {
		Tool = "Wrench",
		WarnTime = 2.5,
		ActiveTime = 25,
		
		DamageRate = false,
		Damage = 50,
		ActiveDrain = 0.05,
	},
	Vent = { -- more of a nuisance
		Tool = "Drill",
		WarnTime = 1.25,
		
		ActiveDrain = 0,
	},
	CeilingPlank = {
		Tool = "Saw",
		WarnTime = 1,
		ActiveTime = 20,
		
		DamageRate = false,
		Damage = 30,
		ActiveDrain = 0
	},
	
	-- Capstones
	LiquidTanks = {
		Capstone = true,
		
		Tool = "Drill",
		WarnTime = 0,
		ActiveTime = 7.5,

		DamageRate = true,
		Damage = 7.5,
		ActiveDrain = 0.25,
		DamagingDrain = 0.5,
	},
	FuelLabs = {
		-- THE MACHINE breaks. Power is DRASTICALLY reduced.
		Capstone = true,
		
		Tool = "Hammer",
		WarnTime = 0,
		ActiveTime = 5,

		DamageRate = true,
		Damage = 5,
		ActiveDrain = 0.5,
		DamagingDrain = 1,
	},
	MiningOps = {
		Capstone = true,
		DamageRate = false,
		Damage = 85,
		ActiveDrain = 0,
		
		WarnTime = 0,
		ActiveTime = 10,
		Tool = "Saw"
	},
	Turbine = {
		Capstone = true,
		
	},
	Server = {
		Capstone = true,

	},
	ReacOpsHQ = {
		Capstone = true,

	},
	Cafeteria = {
		Capstone = true,

	},
}

const states = {
	Idle = true,
	Warning = true,
	Active = true,
	Damaging = true
}

local link = Scorer:GetLink()

function clearEff(parent, group)
	local clone = rStorage.Particles.Tools:FindFirstChild(group)
	if clone then
		-- chai tea
		clone = clone:Clone()
		
		clone.Parent = parent
		for i, v in pairs(clone:GetDescendants()) do
			if v:IsA("ParticleEmitter") then
				v:Emit(v:GetAttribute("EmitCount") or 1)
			elseif v:IsA("Sound") then
				v:Play()
			end
		end
		task.wait(1)
	end
end

function module.Initiate(facility)
	local retState = {}
	local connections = {}
	
	local obstacles = facility:WaitForChild("Obstacles")
	local active = {} -- Active obstacles
	
	local chains = {} -- For players chaining obstacles
	local chaining = {}
	local lastUsedUp = {}
	local cancelRequests = {}
	
	local fPack = require(script.Parent):Get(facility)
	
	local SUSpicion = {}
	
	-- LITERALLY everything is in here
	function retState.ToggleObstacle(inst, state, plr, failed)
		if inst.PrimaryPart == nil then
			return nil
		end
		
		local pPart = inst.PrimaryPart
		if pPart:GetAttribute("State") == nil then
			pPart:SetAttribute("State", "Idle")
		end
		local class = classes[pPart:GetAttribute("Class")]
		if class == nil then
			warn("Obstacle "..inst.Name.." is an invalid class, "..tostring(pPart:GetAttribute("Class")))
			return
		end
		
		local aMult, dMult
		if plr and link[plr] then
			aMult = link[plr].IntensityInfo.WarnMultiplier or 1
			dMult = link[plr].IntensityInfo.GraceMultiplier or 1
		end
		
		local origin = game.Workspace:GetServerTimeNow()
		
		pPart:SetAttribute("Tool", class.Tool)
		
		if state == true then -- Set deadlines
			pPart:SetAttribute("Target", plr and plr.UserId or 0)
			if plr then
				inst:AddPersistentPlayer(plr)
			end
			
			pPart:SetAttribute("State", "Warning")
			pPart:SetAttribute("StartTime", origin)
			pPart:SetAttribute("ActiveTime", origin + 
				class.WarnTime * (aMult or 1)
			)
			if class.ActiveTime then
				pPart:SetAttribute("DamageTime", origin + 
					class.WarnTime * (aMult or 1) + class.ActiveTime * (dMult or 1)
				)
			else
				pPart:SetAttribute("DamageTime", nil)
			end
			active[inst] = true
		else
			if pPart:GetAttribute("State") ~= "Idle" then
				local user = pPart:GetAttribute("Target")
				if plr and user ~= 0 and user ~= nil and user ~= plr.UserId then
					-- WRONG PERSON
					return
				end
				fPack.HazardManager.ToggleHazard(inst, false, failed)
			end
			if pPart:GetAttribute("Target") and pPart:GetAttribute("Target") ~= 0 then
				inst:RemovePersistentPlayer(Players:GetPlayerByUserId(pPart:GetAttribute("Target")))
			end
			pPart:SetAttribute("Target", nil)
			pPart:SetAttribute("State", "Idle")
			pPart:SetAttribute("StartTime", nil)
			pPart:SetAttribute("ActiveTime", nil)
			pPart:SetAttribute("DamageTime", nil)
			
			active[inst] = nil
		end
		
		return true -- Success
	end
	
	function retState.ToggleMultiple(group, state, plr)
		for _, inst in ipairs(group) do
			if inst.ClassName == "Model" then
				retState.ToggleObstacle(inst, state, plr)
			end
		end
	end
	
	function retState.BoostObstacle(inst, plr)
		if inst.PrimaryPart == nil then
			return nil
		end

		local pPart = inst.PrimaryPart
		if pPart:GetAttribute("State") == "Idle" or pPart:GetAttribute("State") == nil then
			retState.ToggleObstacle(inst, true, plr)
		else
			-- Make it worse
			local class = pPart:GetAttribute("Class")
			if classes[class].ActiveTime == nil then
				pPart:SetAttribute("StartTime", 0)
				pPart:SetAttribute("ActiveTime", 1)
			else
				pPart:SetAttribute("StartTime", 0)
				pPart:SetAttribute("ActiveTime", 1)
				pPart:SetAttribute("DamageTime", 2)
			end
		end
	end
	
	function retState.Chain(plr, length, percent, override, noEnemies)
		if chaining[plr] == true then return end -- Chaining in progress
		
		if override ~= nil and type(override) ~= "table" then
			override = {tostring(override)}
		end
		
		local success, res = pcall(function()
			chaining[plr] = true
			lastUsedUp[plr] = lastUsedUp[plr] or {}

			if chains[plr] == nil then
				chains[plr] = "ReactorControl"
				plr.ChainFrom.Value = chains[plr]
			end

			local usedUp = {} -- Do not repeat segments
			local sequence = {} -- Sequence of edges
			local triggers = {} -- Groups to trigger, in order.
			for i = 1, length do -- Length is CONTINUOUS.
				-- Current = the VERTEX
				local current = matrix[sequence[i - 1] or chains[plr]]
				-- Get all the connections there are
				local possibilities = {}
				for key, val in pairs(current) do -- O(n) sadly
					table.insert(possibilities, key)
				end
				local finalSet = {} -- Possible destinations to go to
				
				if not override or not override[i] or current[override[i]] == nil then -- Automatically choose possibilities
					local blockedByOnlyLast = {} -- Edges you only visited from 2 chains ago.
					for j = 1, #possibilities do -- Check for open segments
						-- Current[possibilities[index]] is an EDGE
						-- possibilities[index] is a ROOM
						-- Remember, key = ROOM, val = EDGE that gets you there (in edges)

						local clear = true -- Is this edge clear?
						local lastOnly = true
						for _, subSegment in ipairs(edges[current[possibilities[j]]]) do
							-- Search every subsegment.
							local findPos = table.find(usedUp, subSegment)
							local lastFindPos = table.find(lastUsedUp[plr], subSegment)
							if findPos == nil and lastFindPos == nil then
								continue
							else
								clear = false
								if lastOnly and lastFindPos == nil then
									lastOnly = false -- This edge was one you just came from
								end
							end
						end
						if clear == true then -- This edge is clear, always prefer it
							table.insert(finalSet, possibilities[j])
						elseif lastOnly then -- Every part of this edge was only visited two chains back or earlier.
							table.insert(blockedByOnlyLast, possibilities[j])
						end
					end

					if #finalSet == 0 then
					--[[
					No completely new paths to take.
					So either every edge is back as a possibility,
					or only the edges you revisited the longest time ago are.
					]]
						if #blockedByOnlyLast > 0 then
							-- You have edges that are completely separate from the last path you took.
							finalSet = blockedByOnlyLast
						else
							-- Usually just a dead end. Every path you have is one you just took.
							finalSet = possibilities
						end
					end
				else
					finalSet = {override[i]}
				end
				
				local sumOfWeights = 0
				local index = math.random(1, #finalSet) -- Fallback
				local probabilities = {} -- Stored weights per 
				
				--[[
				Do a weighted pick among the new possibilities.
				]]
				for room, path in pairs(finalSet) do -- Sum up, and...
					sumOfWeights += roomWeights[room] or 1
				end
				
				-- Fallback ensures there IS a target. This is safe.
				sequence[i] = finalSet[index]
				triggers[i] = edges[current[finalSet[index]]]
				for _, subSegment in ipairs(edges[current[finalSet[index]]]) do
					table.insert(usedUp, subSegment)
				end
			end

			local total = {}
			local enemies = {}
			-- O(n^??????)
			for i = 1, #triggers do
				-- Ugly but it's the only way
				for order, groupName in ipairs(triggers[i]) do
					if obstacles:FindFirstChild(groupName) == nil then
						continue -- nope
					end
					for _, inst in ipairs(obstacles[groupName]:GetChildren()) do
						if inst.ClassName == "Part" then -- ENEMY spawn point
							if not table.find(enemies, inst) then
								table.insert(enemies, inst)
							end
							continue
						end
						if inst.PrimaryPart:GetAttribute("State") and inst.PrimaryPart:GetAttribute("State") ~= "Idle" then
							continue -- Only count inactives
						end
						if not table.find(total, inst) then
							table.insert(total, inst)
						end
					end
				end
			end

			total = util.skibidiShuffle(total)
			if noEnemies then
				enemies = {}
			end
			enemies = util.skibidiShuffle(enemies)
			
			plr.ChainTo.Value = sequence[#sequence]
			
			local count = 0
			local remaining = 0
			for i, inst in ipairs(enemies) do
				-- Enemies don't contribute to the count anymore
				local targetMob = fPack.EnemyManager.Spawn(inst, plr)

				if i >= math.ceil(#enemies * percent) then
					break -- Done
				end
			end
			for i, inst in ipairs(total) do
				local genSuccess = retState.ToggleObstacle(inst, true, plr)
				if genSuccess then
					remaining += 1
				end

				-- MAXIMUM SCUFFED ACTIVATE
				local waitOnComp
				waitOnComp = inst.PrimaryPart:GetAttributeChangedSignal("State"):Connect(function()
					if inst.PrimaryPart:GetAttribute("State") == "Idle" then
						remaining -= 1
						if table.find(connections, waitOnComp) then
							table.remove(connections, table.find(connections, waitOnComp)) -- Remove connection
						end
						waitOnComp:Disconnect()
					end
				end)
				table.insert(connections, waitOnComp)
				task.wait(0.1)
				if cancelRequests[plr] then
					break
				end
				count += 1 -- Only idle counts

				if count >= math.ceil(#total * percent) then
					break -- Done
				end
			end

			-- Thanks to MAXIMUM SCUFF this is 0 when all hazards go idle by any way
			repeat
				task.wait()
			until remaining == 0 or cancelRequests[plr]

			for i, inst in ipairs(total) do
				if inst.PrimaryPart:GetAttribute("Target") == 0 or inst.PrimaryPart:GetAttribute("Target") == plr.UserId then
					retState.ToggleObstacle(inst, false)
				end
			end

			if remaining == 0 then
				chains[plr] = sequence[#sequence]
				plr.ChainFrom.Value = chains[plr]
				lastUsedUp[plr] = usedUp
			else
				plr.ChainFrom.Value = ""
				plr.ChainTo.Value = ""
				return
			end
			
			-- If applicable, a capstone.
			if classes[chains[plr]] and obstacles:FindFirstChild(chains[plr]) then
				remaining = 0
				local pool = obstacles[chains[plr]]:GetChildren()
				for i, v in pairs(pool) do
					if not v:IsA("Model") then continue end
					if v.PrimaryPart:GetAttribute("State") and v.PrimaryPart:GetAttribute("State") ~= "Idle" then continue end
					
					if retState.ToggleObstacle(v, true, plr) then
						remaining += 1
					else
						continue
					end
					
					local waitOnComp
					waitOnComp = v.PrimaryPart:GetAttributeChangedSignal("State"):Connect(function()
						if v.PrimaryPart:GetAttribute("State") == "Idle" then
							remaining -= 1
							if table.find(connections, waitOnComp) then
								table.remove(connections, table.find(connections, waitOnComp)) -- Remove connection
							end
							waitOnComp:Disconnect()
						end
					end)
					table.insert(connections, waitOnComp)
				end
				repeat
					task.wait()
				until remaining == 0 or cancelRequests[plr]
				retState.ToggleMultiple(pool, false)
			end
		end)
		
		cancelRequests[plr] = nil
		chaining[plr] = false
		
		if res then
			warn("ObstacleManager chaining errored: "..res)
		end
		
		return success -- Chain complete. Ready for next.
	end
	
	function retState.CancelChain(plr)
		if chaining[plr] then
			cancelRequests[plr] = true
		end
	end
	
	function retState.UpdateOrigin(plr, origin)
		chains[plr] = origin
		plr.ChainFrom.Value = origin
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
				rStats[ID] = {Power = 0, Damage = 0}
			end
			
			if state == "Warning" then
				if st >= inst.PrimaryPart:GetAttribute("ActiveTime") then
					-- Starts sapping power
					inst.PrimaryPart:SetAttribute("State", "Activated")
					fPack.HazardManager.ToggleHazard(inst, true)
				end
			elseif state == "Activated" then
				if inst.PrimaryPart:GetAttribute("DamageTime") and st >= inst.PrimaryPart:GetAttribute("DamageTime") then
					if not class.DamageRate then -- One-off damage
						rStats[ID].Damage += (class.Damage)
						retState.ToggleObstacle(inst, false, nil, true)
					else
						inst.PrimaryPart:SetAttribute("State", "Damaging")
					end
				end
				-- Add up to total damage
				rStats[ID].Power += (class.ActiveDrain)
			elseif state == "Damaging" then
				rStats[ID].Power += (class.DamagingDrain)
				if class.DamageRate then
					rStats[ID].Damage += (class.Damage * dt)
				end
			end
		end
		return rStats
	end
	
	function retState.Reset(plr)
		if typeof(plr) == "Instance" then
			plr = {plr}
		end
		
		for i, v in plr do
			if typeof(v) == "Instance" then
				task.spawn(function()
					if chaining[v] then
						cancelRequests[v] = true
						repeat
							task.wait()
						until chaining[v] == false
					end
					chaining[v] = false
					cancelRequests[v] = nil
					chains[v] = nil
					lastUsedUp[v] = {}
					
					v.ChainFrom.Value = ""
					v.ChainTo.Value = ""
				end)
			end
		end
		
		local edges = obstacles:GetChildren()
		for i, v in ipairs(edges) do
			retState.ToggleMultiple(v:GetChildren(), false)
		end
	end
	
	local function sus(credit)
		-- Rate limit
		SUSpicion[credit] += 1
		task.wait(0.25)
		SUSpicion[credit] -= 1
	end
	
	local function onClear(credit, inst)
		if SUSpicion[credit] == nil then
			SUSpicion[credit] = 0
		elseif SUSpicion[credit] >= 20 then
			return nil -- rate limited
		end
		
		if typeof(inst) ~= "Instance" or inst.ClassName ~= "Model" then
			task.spawn(sus, credit)
			return nil -- Not an instance therefore not an obstacle
		end
		if inst.PrimaryPart == nil or inst.PrimaryPart:GetAttribute("State") == "Idle" then
			task.spawn(sus, credit)
			return nil -- Not clearable
		end
		if inst.Parent.Parent ~= obstacles then
			task.spawn(sus, credit)
			return nil -- WRONG
		end
		
		if inst.PrimaryPart:GetAttribute("Target") and credit then
			if inst.PrimaryPart:GetAttribute("Target") ~= 0
				and inst.PrimaryPart:GetAttribute("Target") ~= credit.UserId then
				task.spawn(sus, credit)
				return nil -- Not the owner
			end
		end
		
		if credit.Character == nil or credit.Character.PrimaryPart == nil then
			task.spawn(sus, credit)
			return nil
		end
		if (inst.PrimaryPart.Position - credit.Character.PrimaryPart.Position).Magnitude > 90 then
			task.spawn(sus, credit)
			return nil -- Failed the sanity check
		end
		
		local origin = inst.PrimaryPart:GetAttribute("State")
		-- Play clear effects
		if inst:FindFirstChild("ClearPart") then
			task.spawn(clearEff, inst.ClearPart, inst.PrimaryPart:GetAttribute("Tool") or "Hammer")
		end
		facility.Events.ObstacleClear:Fire(inst, credit, origin)
		retState.ToggleObstacle(inst, false, credit)
	end
	table.insert(connections, facility:WaitForChild("Events"):WaitForChild("ObstacleTrigger").OnServerEvent:Connect(onClear))
	
	table.insert(connections, Players.PlayerRemoving:Connect(function(plr)
		SUSpicion[plr] = nil
		chains[plr] = nil
		chaining[plr] = nil
		cancelRequests[plr] = nil
		lastUsedUp[plr] = nil
	end))
	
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