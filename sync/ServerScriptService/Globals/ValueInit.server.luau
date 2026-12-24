local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")
local Terrain = game.Workspace.Terrain

local CharPack = ServerStorage:WaitForChild("CharPack")

-- Modules
local ProfileStore = require(script.Parent.ProfileStore)
local modules = game:GetService("ServerScriptService"):WaitForChild("Modules")
local bullet = require(ReplicatedStorage.Modules.Buffers)
local DSHandler = require(ReplicatedStorage.DataStoreHandler)
local Scorer = require(modules.Parent.Scorer)
local util = require(ReplicatedStorage.Modules.Utility)
-- State
local initiated = {}
local initiating = {}

-- Logger
function log(system, msg, plr)
	print(string.format(
		"[Server: %*] %* > %*",
		system, msg, plr and plr.Name or "global"
	))
end

-- Config
local initValues = {
	{Name = "HitTeam", Value = "Players", Type = "StringValue"},
	{Name = "Flow", Value = 100, Type = "NumberValue"},
	{Name = "Surge", Value = 0, Type = "NumberValue"},
	{Name = "Stress", Value = 0, Type = "NumberValue"},
	{Name = "RankPoints", Value = 0, Type = "NumberValue"},
	{Name = "MouseHit", Value = Vector3.zero, Type = "Vector3Value"},
	{Name = "InRun", Value = false, Type = "BoolValue"},
	
	{Name = "ChainFrom", Value = "", Type = "StringValue"},
	{Name = "ChainTo", Value = "", Type = "StringValue"},
}

local seals = {
	"Dash", "Kicks"
}

-- Collisions, global init
const KEEP_FOLDERS = {
	Audio = true,
	Terrain = true,
	Buffers = true,
	Camera = true,
	Facilities = true,
}
local facilities = {}
local facilityTemplate = Instance.new("Model")

local Vector3Bounds = {
	{
		vector.create(-480, 24, -232),
		vector.create(-168, 92, -36)
	}
}
local copies = {}
for i, region in ipairs(Vector3Bounds) do
	copies[i] = Terrain:CopyRegion(Region3int16.new(
		Vector3int16.new(region[1].x/4, region[1].y/4, region[1].z/4),
		Vector3int16.new(region[2].x/4, region[2].y/4, region[2].z/4)
	))
	Terrain:FillRegion(Region3.new(
		region[1], region[2]
	), 4, Enum.Material.Air)
end

function setupGlobals()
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

function setupPlayerValues(plr, facility)
	log("Player", "Creating values", plr)

	-- By now the player SHOULD have a facility, so...
	local fValue = Instance.new("ObjectValue")
	fValue.Value = facility
	fValue.Name = "Facility"
	fValue.Parent = plr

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

-- Character values
function setupCharacter(plr, char)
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

-- """loadouts"""
function setupLoadout(plr, char)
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

-- Player values
function onAdded(plr)
	if table.find(initiating, plr) then return end
	table.insert(initiating, plr)

	log("Player", "Starting init", plr)

	repeat task.wait() until plr:FindFirstChild("PlayerGui") or not plr
	if not plr then return end

	DSHandler.Initiate(plr)
	
	-- Datastore checks
	if util.ShouldShowTutorial(DSHandler:GetValue(plr, "LastLogin"), DSHandler:GetValue(plr, "LicensedRank")) then
		DSHandler.SetTableValue(plr, "Settings", {"Gameplay", "ShowKeybinds"}, true)
	end
	
	if not plr or plr.Parent ~= Players then
		return
	end

	-- Generate a facility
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
	-- Clone terrain too
	local offset = clone:GetPivot().Position
	for i, region in ipairs(Vector3Bounds) do
		Terrain:PasteRegion(copies[i], Vector3int16.new(
			region[1].x/4 + offset.x/4,
			region[1].y/4 + offset.y/4,
			region[1].z/4 + offset.z/4
		), true)
	end
	
	setupPlayerValues(plr, clone)
	
	plr.CharacterAdded:Connect(function(char)
		setupCharacter(plr, char)
		setupLoadout(plr, char)
		
		local target = plr.Facility.Value
		if target then
			plr:RequestStreamAroundAsync(target.WorldPivot.Position, 3000)
			char:MoveTo(target:FindFirstChildOfClass("SpawnLocation").Position)
		end
	end)
	plr.CharacterRemoving:Connect(function(char)
		char:Destroy()
	end)
	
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
	local facility = game.Workspace.Facilities:FindFirstChild(plr.Name)
	for i, v in ipairs(Players:GetPlayers()) do
		-- Reset facility values that used to point at it
		if v:FindFirstChild("Facility") and v.Facility.Value == facility then
			v.Facility.Value = game.Workspace.Facilities:FindFirstChild(v.Name)
		end
	end
	-- EXECUTE.
	if facility then
		task.delay(1, function()
			local offset = facility:GetPivot().Position
			facility:Destroy()
			for i, region in ipairs(Vector3Bounds) do
				Terrain:FillRegion(
					Region3.new(offset + region[1], offset + region[2]),
					4,
					Enum.Material.Air
				)
			end
		end)
	end
end
Players.PlayerRemoving:Connect(onRemoved)