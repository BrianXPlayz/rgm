local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharPack = ServerStorage:WaitForChild("CharPack")
local NPCFolder = ServerStorage:WaitForChild("NPCs")

const ATTACK_WARN = ReplicatedStorage:WaitForChild("Particles"):WaitForChild("AttackWarn")

-- Logger
function log(system, action, inst)
	print(("[CharInitiation / %s] %s -> %s"):format(system, action, inst and inst.Name or "nil"))
end

-- Config
local hpValues = {
	Health = {InstType = "NumberValue", Value = 100},
	HealthBars = {InstType = "IntValue", Value = 1},
	MaxHealth = {InstType = "NumberValue", Value = 100},
	Stamina = {InstType = "NumberValue", Value = 0},
	StaminaBars = {InstType = "IntValue", Value = 0},
	MaxStamina = {InstType = "NumberValue", Value = 0},
}

local excludeList = {
	["FastFall"] = true,
	["SurgeManager"] = true,
}

-- Initiate tags
function ensureCharacterTags()
	log("Tags", "Init", nil)

	for _, npc in ipairs(NPCFolder:GetDescendants()) do
		if npc.ClassName ~= "Model" then continue end -- Only characters
		
		if not CollectionService:HasTag(npc, "Character") then
			CollectionService:AddTag(npc, "Character")
			log("Tags", "Added", npc)
		end
		if not CollectionService:HasTag(npc, "Enemy") then
			CollectionService:AddTag(npc, "Enemy")
			log("Tags", "Enemy", npc)
		end
	end
end

NPCFolder.Changed:Connect(ensureCharacterTags)
ensureCharacterTags()

-- Helpers
function shouldSkipMomentum(inst)
	return inst:GetAttribute("Immobile") == true
		or inst.ClassName ~= "Model"
		or not inst.PrimaryPart
		or inst.PrimaryPart.Anchored == true
end

-- Main func
function injectHandler(inst)
	log("Scripts", "InjectStart", inst)

	local cHandler = CharPack.CharacterHandler:Clone()
	for _, src in ipairs(cHandler:GetChildren()) do
		if excludeList[src.Name] and not inst:GetAttribute(src.Name) then
			src:Destroy()
		end

		if src.Name == "MomentumController" and shouldSkipMomentum(inst) then
			log("Scripts", "SkipMomentum", inst)
			src:Destroy()
			continue
		end
	end
	cHandler.Parent = inst
end

function applyStats(inst)
	log("Stats", "ApplyStart", inst)

	if inst:GetAttribute("CustomHealth") == true then
		log("Stats", "SkippedCustomHealth", inst)
		return
	end

	for name, data in pairs(hpValues) do
		if not inst:FindFirstChild(name) then
			local value = Instance.new(data.InstType)
			value.Name = name
			value.Value = data.Value
			value.Parent = inst

			log("Stats", "Created " .. name, inst)
		end
	end
end

function applyPhysicsRules(inst)
	log("Physics", "ApplyStart", inst)

	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("Accessory") then
			local handle = child:FindFirstChild("Handle")
			if handle then
				handle.CanQuery = false
				log("Physics", "AccessoryFixed", inst)
			end

		elseif inst:FindFirstChild("Humanoid") and child:IsA("BasePart") then
			child.CollisionGroup = "Characters"
		end
	end
end

function addAttackWarn(inst)
	log("FX", "AttackWarnStart", inst)

	if not inst:FindFirstChild("Head") and not inst.PrimaryPart then
		log("FX", "SkippedNoRoot", inst)
		return
	end

	local warn = ATTACK_WARN:Clone()

	if inst:FindFirstChild("Head") then
		warn.Parent = inst.Head
	else
		warn.Parent = inst.PrimaryPart
	end

	log("FX", "AttackWarnAdded", inst)
end

function setupCharacter(inst)
	if CollectionService:HasTag(inst, "Player") then
		log("Character", "SetupSkipped", inst)
		return
	end
	
	log("Character", "SetupStart", inst)
	
	-- Set up everything
	injectHandler(inst)
	applyStats(inst)
	applyPhysicsRules(inst)
	addAttackWarn(inst)
	
	if inst:FindFirstChild("Humanoid") then
		inst.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	log("Character", "SetupComplete", inst)
end

-- Wiring
CollectionService:GetInstanceAddedSignal("Character"):Connect(setupCharacter)

for _, inst in ipairs(CollectionService:GetTagged("Character")) do
	setupCharacter(inst)
end