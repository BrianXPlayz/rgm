local dataEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Datastore")
local DSHandler = require(game:GetService("ReplicatedStorage"):WaitForChild("DataStoreHandler"))
local plr = script.Parent.Parent.Parent

function update(p, key)
	if plr == nil or p ~= plr then
		return nil -- Not for this player
	end
	if key ~= nil and key ~= "Settings" then
		return nil
	end
	
	local musicVol = DSHandler:GetTableValue(plr, "Settings", {"Audio", "MusicVolume"})
	if typeof(musicVol) == "number" then
		script.Parent.MusicManager.UpdateVolume:FireClient(plr, musicVol, "Music")
	end
	
	local sfxVol = DSHandler:GetTableValue(plr, "Settings", {"Audio", "SFXVolume"})
	if typeof(sfxVol) == "number" then
		script.Parent.MusicManager.UpdateVolume:FireClient(plr, sfxVol, "SFX")
	end
	
	local voiceVol = DSHandler:GetTableValue(plr, "Settings", {"Audio", "VoicelinesVolume"})
	if typeof(voiceVol) == "number" then
		script.Parent.MusicManager.UpdateVolume:FireClient(plr, voiceVol, "Voicelines")
	end
end

dataEvents:WaitForChild("OnUpdate").Event:Connect(update)

update(plr)