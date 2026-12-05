local module = {}
local VoicelineManager = require(game:GetService("ServerScriptService").Modules.VoicelineManager)
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")

local root = game.Workspace:WaitForChild("Audio"):WaitForChild("LoudspeakerRoot")
local faders = SoundService:WaitForChild("Faders")

local function connect(source, target, parent)
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = target
	wire.Parent = parent
	return wire
end

-- Shared audio graph: one chime and one voice, played through every tagged loudspeaker.
-- Chime -> Faders.SFX -> Reverb -> each speaker's emitter
-- Voice -> Faders.Voicelines -> Reverb -> each speaker's emitter
local reverb = Instance.new("AudioReverb")
reverb.Name = "Reverb"
reverb.DecayTime = 1
reverb.Density = 1
reverb.Diffusion = 1
reverb.DryLevel = -4
reverb.WetLevel = 1
reverb.Parent = root

local chime = Instance.new("AudioPlayer")
chime.Name = "Chime"
chime.Asset = root.AnnouncementChime.SoundId
chime.Parent = root

local voice = Instance.new("AudioPlayer")
voice.Name = "Voice"
voice.Parent = root

connect(chime, faders:WaitForChild("SFX"), chime)
connect(voice, faders:WaitForChild("Voicelines"), voice)
connect(faders.SFX, reverb, reverb)
connect(faders.Voicelines, reverb, reverb)

local function addSpeaker(model)
	if not model:IsDescendantOf(game.Workspace) then
		return -- Prefabs stay silent
	end
	local speaker = model:WaitForChild("Speaker")
	if speaker:FindFirstChild("LoudspeakerEmitter") then
		return
	end
	local emitter = Instance.new("AudioEmitter")
	emitter.Name = "LoudspeakerEmitter"
	emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
	emitter.DistanceAttenuationBounds = NumberRange.new(200, 500)
	emitter.Parent = speaker
	connect(reverb, emitter, emitter)
end

local function removeSpeaker(model)
	local speaker = model:FindFirstChild("Speaker")
	local emitter = speaker and speaker:FindFirstChild("LoudspeakerEmitter")
	if emitter then
		emitter:Destroy()
	end
end

CollectionService:GetInstanceAddedSignal("Loudspeaker"):Connect(addSpeaker)
CollectionService:GetInstanceRemovedSignal("Loudspeaker"):Connect(removeSpeaker)
for _, model in CollectionService:GetTagged("Loudspeaker") do
	task.spawn(addSpeaker, model)
end

local function chimeLength()
	-- The AudioPlayer's length is only known once it's loaded, so fall back on the legacy chime.
	if chime.IsReady and chime.TimeLength > 0 then
		return chime.TimeLength
	end
	return root.AnnouncementChime.TimeLength
end

local function broadcast(sound, playchime, overlap) -- Plays the chime, then the sound, through every loudspeaker.
	if playchime == true then
		chime.TimePosition = 0
		chime:Play()
		task.wait(chimeLength())
	end
	if sound == nil then
		return
	end

	local player = voice
	if overlap == true then
		-- Overlapping announcements get their own temporary player.
		player = Instance.new("AudioPlayer")
		player.Name = "OverlapVoice"
		player.Parent = root
		connect(player, faders.Voicelines, player)
	else
		voice:Stop() -- Stops the current announcement first.
	end

	if type(sound) == "string" then
		player.Asset = "rbxassetid://"..sound
		player.PlaybackRegion = NumberRange.new(0, 0) -- Equal bounds play the whole asset
	elseif type(sound) == "table" then
		player.Asset = sound[1]
		player.PlaybackRegion = sound[2]
	end
	player.TimePosition = player.PlaybackRegion.Min

	local start = os.clock()
	repeat
		task.wait()
	until player.IsReady or os.clock() - start > 10
	player:Play()

	if player ~= voice then
		-- IsPlaying doesn't fire a change signal when playback finishes, but Ended does.
		player.Ended:Once(function()
			player:Destroy()
		end)
	end
end

function module.Announce(sound, text, color, timetoshow, playchime, overlap) -- The basic announcement function. Fires to all clients.
	-- Default value handling
	if type(playchime) ~= "boolean" then
		playchime = true
	end
	if type(overlap) ~= "boolean" then
		overlap = false
	end

	if type(sound) == "string" then -- In this case, just play the sound directly
		sound = sound
	elseif type(sound) == "table" then -- In this case, use voicelinemanager
		-- local soundNameGroup = sound
		sound = VoicelineManager.GetVoiceline(sound[1], sound[2])
	end
	task.spawn(broadcast, sound, playchime, overlap)
	if playchime == true then
		task.wait(chimeLength())
	end
	game:GetService("ReplicatedStorage").Events.Caption:FireAllClients(nil, text, color, timetoshow, false, overlap)
end

function module.AnnounceLocal(sound, text, color, timetoshow, playchime, overlap, clients) -- The same thing, but it fires for a list of clients
	-- Default value handling
	if type(playchime) ~= "boolean" then
		playchime = true
	end
	if type(overlap) ~= "boolean" then
		overlap = false
	end

	if type(sound) == "string" then -- In this case, just play the sound directly
		sound = sound
	elseif type(sound) == "table" then -- In this case, use voicelinemanager
		-- local soundNameGroup = sound
		sound = VoicelineManager.GetVoiceline(sound[1], sound[2])
	end
	if type(clients) == "table" then
		for i in clients do
			game:GetService("ReplicatedStorage").Events.Caption:FireClient(game:GetService("Players"):FindFirstChild(clients[i]), sound, text, color, timetoshow, playchime, overlap)
		end
	elseif type(clients) == "string" then
		game:GetService("ReplicatedStorage").Events.Caption:FireClient(game:GetService("Players"):FindFirstChild(clients), sound, text, color, timetoshow, playchime, overlap)
	else -- Error handling in case BOBBBBB tries screwing up the framework for the 1,000th time
		game:GetService("ReplicatedStorage").Events.Caption:FireAllClients(sound, text, color, timetoshow, playchime, overlap)
	end
end

function module.AnnounceVoiceline(group, name, text, color, timetoshow, playchime, overlap) -- The basic announcement function. Fires to all clients.
	-- Default value handling
	if type(playchime) ~= "boolean" then
		playchime = true
	end
	if type(overlap) ~= "boolean" then
		overlap = false
	end
	local sound = VoicelineManager.GetVoiceline(group, name)
	task.spawn(broadcast, sound, playchime, overlap)
	if playchime == true then
		task.wait(chimeLength())
	end
	game:GetService("ReplicatedStorage").Events.Caption:FireAllClients(nil, text, color, timetoshow, false, overlap)
end

function module.AnnounceVoicelineLocal(sound, text, color, timetoshow, playchime, overlap, clients) -- The same thing, but it fires for a list of clients
	-- Default value handling
	if type(playchime) ~= "boolean" then
		playchime = true
	end
	if type(overlap) ~= "boolean" then
		overlap = false
	end
	local sound = VoicelineManager.GetVoiceline(sound[1], sound[2])
	if type(clients) == "table" then
		for i in clients do
			game:GetService("ReplicatedStorage").Events.Caption:FireClient(game:GetService("Players"):FindFirstChild(clients[i]), sound, text, color, timetoshow, playchime, overlap)
		end
	elseif type(clients) == "string" then
		game:GetService("ReplicatedStorage").Events.Caption:FireClient(game:GetService("Players"):FindFirstChild(clients), sound, text, color, timetoshow, playchime, overlap)
	else -- Error handling in case BOBBBBB tries screwing up the framework for the 1,000th time
		game:GetService("ReplicatedStorage").Events.Caption:FireAllClients(sound, text, color, timetoshow, playchime, overlap)
	end
end

function module.Notification(heading, text, color, duration)

end

return module


-- note to DEMON (me): THE 'sound' LOCAL IS A TABLE SUPPLIED AS AN ARGUMENT IN THE FORM {group,name} JUST LIKE YOU INTENDED IT TO BE! SHUSH.
-- sound[1] represents the voiceline group
-- sound[2] represents the voiceline inside the dictionary 