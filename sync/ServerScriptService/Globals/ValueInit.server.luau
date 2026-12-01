local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")

local CharPack = ServerStorage:WaitForChild("CharPack")

--// MODULES
local ProfileStore = require(script.Parent.ProfileStore)
local modules = game:GetService("ServerScriptService"):WaitForChild("Modules")
local bullet = require(ReplicatedStorage.Modules.Buffers)
local DSHandler = require(ReplicatedStorage.DataStoreHandler)
local Scorer = require(modules.Parent.Scorer)
--// STATE
local initiated = {}
local initiating = {}

--// LOGGER
local function log(system, msg, plr)
	print(("[Server:%s] %s -> %s"):format(system, msg, plr and plr.Name or "global"))
end

--// CONFIG
local initValues = {
	{Name = "HitTeam", Value = "Players", Type = "StringValue"},
	{Name = "Flow", Value = 100, Type = "NumberValue"},
	{Name = "Surge", Value = 0, Type = "NumberValue"},
	{Name = "Stress", Value = 0, Type = "NumberValue"},
	{Name = "RankPoints", Value = 0, Type = "NumberValue"},
	{Name = "MouseHit", Value = Vector3.zero, Type = "Vector3Value"}
}

local seals = {
	"Dash", "Kicks"
}

--// COLLISIONS + GLOBAL INIT
const KEEP_FOLDERS = {
	Audio = true,
	Terrain = true,
	Buffers = true,
	Camera = true,
	Facilities = true,
}
local facilities = {}
local facilityTemplate = Instance.new("Model")
local function setupGlobals()
	log("Init", "Setting up collision groups", nil)

	if not PhysicsService:IsCollisionGroupRegistered("Characters") then
		PhysicsService:RegisterCollisionGroup("Characters")
		PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", false)
	end

	Players.CharacterAutoLoads = false

	log("Init", "Sound groups", nil)

	local faders = SoundService:FindFirstChild("Faders")
	if not faders then
		faders = Instance.new("Folder")
		faders.Name = "Faders"
		faders.Parent = SoundService
	end

	for _, name in ipairs({"SFX", "Voicelines"}) do
		local group = SoundService:FindFirstChild(name)
		if not group then
			group = Instance.new("SoundGroup")
			group.Name = name
			group.Parent = SoundService
		end
		-- Matching fader for sounds using the new audio API
		local fader = faders:FindFirstChild(name)
		if not fader then
			fader = Instance.new("AudioFader")
			fader.Name = name
			fader.Parent = faders
		end
	end
	
	-- Create the facility template
	for i, v in ipairs(game.Workspace:GetChildren()) do
		if KEEP_FOLDERS[v.Name] == true or v:GetAttribute("KeepInWorkspace") then
			continue
		end
		v.Parent = facilityTemplate
	end
	facilityTemplate.WorldPivot = CFrame.new()
	facilityTemplate.Parent = ServerStorage
end

setupGlobals()

--// PLAYER VALUES
local function setupPlayerValues(plr)
	log("Player", "Creating values", plr)

	for _, data in ipairs(initValues) do
		if not plr:FindFirstChild(data.Name) then
			local v = Instance.new(data.Type)
			v.Name = data.Name
			v.Value = data.Value
			v.Parent = plr
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "Seals"
	folder.Parent = plr

	for _, s in ipairs(seals) do
		local b = Instance.new("BoolValue")
		b.Name = s
		b.Value = false
		b.Parent = folder
	end
end

--// CHARACTER SYSTEM
local function setupCharacter(plr, char)
	if not char then return end

	log("Character", "Init", plr)

	local hitTeam = Instance.new("StringValue")
	hitTeam.Name = "HitTeam"
	hitTeam.Value = plr.HitTeam.Value
	hitTeam.Parent = char

	local state = Instance.new("StringValue")
	state.Name = "CharacterState"
	state.Value = "Idle"
	state.Parent = char

	-- scripts
	local clone = CharPack.CharacterHandler:Clone()
	clone.Parent = char

	-- physics
	for _, v in ipairs(char:GetChildren()) do
		if v:IsA("Accessory") then
			local h = v:FindFirstChild("Handle")
			if h then h.CanQuery = false end
		elseif v:IsA("BasePart") then
			v.CollisionGroup = "Characters"
		end
	end
	
	-- For collision purposes
	CollectionService:AddTag(char, "Player")
	CollectionService:AddTag(char, "Character")
	
	task.wait()
	if char:FindFirstChild("Humanoid") then
		char.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

--// LOADOUT SYSTEM
local function setupLoadout(plr, char)
	log("Loadout", "Loading", plr)

	-- temp
	local k = ReplicatedStorage.Kicks:FindFirstChild("Stride")
	if k then
		k:Clone().Parent = char
		ReplicatedStorage.Events.ChangeKicksScript:FireClient(plr, "Stride")
	end
end

-- random helper
function onMouse(plr, pos)
	if plr:FindFirstChild("MouseHit") then
		plr.MouseHit.Value = pos
	end
end
ReplicatedStorage:WaitForChild("Events"):WaitForChild("MousePos").OnServerEvent:Connect(onMouse)

--// PLAYER INIT
local function onAdded(plr)
	if table.find(initiating, plr) then return end
	table.insert(initiating, plr)

	log("Player", "Starting init", plr)

	repeat task.wait() until plr:FindFirstChild("PlayerGui") or not plr
	if not plr then return end

	DSHandler.Initiate(plr)
	
	if not plr or plr.Parent ~= Players then
		return
	end

	setupPlayerValues(plr)
	
	plr.CharacterAdded:Connect(function(char)
		setupCharacter(plr, char)
		setupLoadout(plr, char)
		
		local target = game.Workspace.Facilities:FindFirstChild(plr.Name)
		if target then
			plr:RequestStreamAroundAsync(target.WorldPivot.Position, 3000)
			char:MoveTo(target:FindFirstChildOfClass("SpawnLocation").Position)
		end
	end)
	plr.CharacterRemoving:Connect(function(char)
		char:Destroy()
	end)
	
	-- Generate facility
	local lowest = 1
	for i = 1, 12 do
		if facilities[i] == nil or facilities[i].Parent == nil then
			facilities[i] = plr
			lowest = i
			break
		end
	end
	local clone = facilityTemplate:Clone()
	clone:PivotTo(CFrame.new(vector.create(
		-4500 + (3000 * ((lowest - 1) % 4)),
		0,
		-3000 + (3000 * math.floor((lowest - 1) / 4))
	)))
	clone.Name = plr.Name
	clone.Parent = game.Workspace.Facilities
	
	plr:LoadCharacterAsync()

	table.insert(initiated, plr)

	log("Player", "Init complete", plr)
end

for i, plr in pairs(Players:GetPlayers()) do
	task.spawn(function()
		onAdded(plr)
	end)
end
Players.PlayerAdded:Connect(onAdded)

function onRemoved(plr)
	for i = 1, 12 do
		if facilities[i] == plr then
			facilities[i] = nil
			break
		end
	end
	if game.Workspace.Facilities:FindFirstChild(plr.Name) then
		game.Workspace.Facilities[plr.Name]:Destroy()
	end
end
Players.PlayerRemoving:Connect(onRemoved)