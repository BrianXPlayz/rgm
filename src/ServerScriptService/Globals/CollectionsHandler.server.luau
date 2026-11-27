--// Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Modules
local DSHandler = require(ReplicatedStorage:WaitForChild("DataStoreHandler"))
local LogService = require(game.ServerScriptService.Modules.LogService)

--// Helpers
local function is(obj, class)
	return obj:IsA(class)
end

local function tween(obj, info, props)
	local temp = TweenService:Create(obj, info, props)
	temp:Play()
	task.spawn(function() -- Cleanup (auto)
		temp.Completed:Wait()
		temp:Destroy()
	end)
	return temp
end

local function pressTween(part)
	local pos = part.Position
	return
		tween(part, TweenInfo.new(0.3), {Position = pos - Vector3.new(0,0.1,0)}),
		tween(part, TweenInfo.new(0.3), {Position = pos})
end

local function press(a, b)
	a:Play()
	task.wait(0.3)
	b:Play()
end

--// Tag Binder (core system)
local function bind(tag, fn)
	task.spawn(function()
		for _, obj in ipairs(CollectionService:GetTagged(tag)) do
			task.spawn(fn, obj)
			if _ % 50 == 0 then task.wait() end
		end

		CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	end)
end

--// Player HRP overlap filter
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include

local function addChar(char)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		overlap:AddToFilter(hrp)
	end
end

local function setupPlayer(plr)
	if plr.Character then addChar(plr.Character) end
	plr.CharacterAdded:Connect(addChar)
end

for _, p in ipairs(Players:GetPlayers()) do setupPlayer(p) end
Players.PlayerAdded:Connect(setupPlayer)

LogService.Info("OverlapFilter", "Initialized")

--// SOUND SYSTEM (data-driven)
local SOUND_GROUPS = {
	SoundEffect = "SFX",
	Voiceline = "Voicelines"
}

bind("SoundEffect", function(obj)
	if is(obj, "Sound") then
		obj.SoundGroup = SoundService[SOUND_GROUPS.SoundEffect]
	end
end)

bind("Voiceline", function(obj)
	if is(obj, "Sound") then
		obj.SoundGroup = SoundService[SOUND_GROUPS.Voiceline]
	end
end)