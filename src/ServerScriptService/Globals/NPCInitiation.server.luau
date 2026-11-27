local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharPack = ServerStorage:WaitForChild("CharPack")
local NPCFolder = ServerStorage:WaitForChild("NPCs")

--// LOGGER
local function log(system, action, inst)
	print(("[CharacterSystem:%s] %s -> %s"):format(system, action, inst and inst.Name or "nil"))
end

--// CONFIG
local hpValues = {
	Health = {InstType = "NumberValue", Value = 100},
	HealthBars = {InstType = "IntValue", Value = 1},
	MaxHealth = {InstType = "NumberValue", Value = 100},
	Stamina = {InstType = "NumberValue", Value = 0},
	StaminaBars = {InstType = "IntValue", Value = 0},
	MaxStamina = {InstType = "NumberValue", Value = 0},
}

local excludeList = {
	[CharPack:WaitForChild("FastFall")] = true,
	[CharPack:WaitForChild("MomentumController")] = true,
	[CharPack:WaitForChild("SPManager")] = true,
}

--// TAG INIT
local function ensureCharacterTags()
	log("Tags", "Init", nil)

	for _, npc in ipairs(NPCFolder:GetChildren()) do
		if not CollectionService:HasTag(npc, "Character") then
			CollectionService:AddTag(npc, "Character")
			log("Tags", "Added", npc)
		end
	end
end

NPCFolder.Changed:Connect(ensureCharacterTags)
ensureCharacterTags()

--// HELPERS
local function waitForCharPackReady()
	log("CharPack", "WaitingForReady", nil)

	repeat
		task.wait()
	until #CharPack:GetChildren() == CharPack:WaitForChild("IntendedChildren").Value

	log("CharPack", "Ready", nil)
end

local function shouldSkipMomentum(inst)
	return inst:GetAttribute("Immobile") == true
		or inst.ClassName ~= "Model"
		or not inst.PrimaryPart
		or inst.PrimaryPart.Anchored == true
end

--// SYSTEMS
local function injectScripts(inst)
	log("Scripts", "InjectStart", inst)

	for _, src in ipairs(CharPack:GetChildren()) do
		local existing = inst:FindFirstChild(src.Name)

		if existing and existing:IsA("Script") then
			continue
		end

		if src.ClassName ~= "Script" then
			continue
		end

		if excludeList[src] and not inst:GetAttribute(src.Name) then
			continue
		end

		if src.Name == "MomentumController" and shouldSkipMomentum(inst) then
			log("Scripts", "SkipMomentum", inst)
			continue
		end

		src:Clone().Parent = inst
		log("Scripts", "Injected " .. src.Name, inst)
	end
end

local function applyStats(inst)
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

local function applyPhysicsRules(inst)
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

--// PIPELINE
local function setupCharacter(inst)
	log("Character", "SetupStart", inst)

	waitForCharPackReady()

	injectScripts(inst)
	applyStats(inst)
	applyPhysicsRules(inst)
	
	if inst:FindFirstChild("Humanoid") then
		inst.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	log("Character", "SetupComplete", inst)
end

--// SIGNALS
CollectionService:GetInstanceAddedSignal("Character"):Connect(setupCharacter)

for _, inst in ipairs(CollectionService:GetTagged("Character")) do
	setupCharacter(inst)
end