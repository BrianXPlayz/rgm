local module = {}

local storage = game:GetService("ReplicatedStorage").ServerMusic
local ts = game:GetService("TweenService")
local players = game:GetService("Players")
local originVolume = 0

function module.PlaySong(soundId, volume, author, originals, playpoint, playbackRegion, loopRegion)
	if storage.Music.Playing == true then
		module.StopSong(0.1)
	end
	storage.Music.SoundId = soundId
	storage.Music.TimePosition = 0
	repeat
		task.wait()
	until storage.Music.IsLoaded == true

	if volume == nil then
		volume = 1
	end
	if typeof(playbackRegion) == "NumberRange" then
		storage.Music.PlaybackRegion = playbackRegion
	else
		storage.Music.PlaybackRegion = NumberRange.new(0, 60000)
	end
	if typeof(loopRegion) == "NumberRange" then
		storage.Music.LoopRegion = loopRegion
		storage.Music.Looped = true
	else
		storage.Music.LoopRegion = NumberRange.new(0, 60000)
		storage.Music.Looped = false
	end

	local trueid = string.split(soundId, "rbxassetid://")

	-- Set the necessary stuff
	local info = game:GetService("MarketplaceService"):GetProductInfo(tonumber(trueid[2]))
	if author == nil or author == "" then
		storage.Author.Value = info.Creator.Name
		if info.Creator.Name ~= "Ball Core Incorporated" then -- Impostor
			originals = "Non-Original Song"
		end
	else
		storage.Author.Value = author
	end
	if originals == nil or originals == "" then
		originals = "BCI Original Song"
	end
	storage.Originals.Value = originals
	storage.Volume.Value = volume
	originVolume = volume
	
	if type(playpoint) == "number" then
		storage.Music.TimePosition = playpoint
	end
	storage.Music:Play()
end

function module.StopSong(fadeTime)
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		local tweenMusic = ts:Create(storage.Volume, TweenInfo.new(fadeTime), {Value = 0})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	storage.Music:Stop()
end

function module.PauseSong(fadeTime)
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		local tweenMusic = ts:Create(storage.Volume, TweenInfo.new(fadeTime), {Value = 0})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	storage.Music:Pause()
end

function module.ResumeSong(fadeTime)
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	storage.Music:Resume()
	if fadeTime > 0 then
		local tweenMusic = ts:Create(storage.Volume, TweenInfo.new(fadeTime), {Value = originVolume})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	storage.Volume.Value = originVolume
end

function module.ChangeVolume(volume, fadeTime)
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	originVolume = volume
	if fadeTime > 0 then
		local tweenMusic = ts:Create(storage.Volume, TweenInfo.new(fadeTime), {Value = volume})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	storage.Volume.Value = volume
end

function module.ChangePosition(position, fadeTime)
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		if position <= storage.Music.PlaybackRegion.Min or position >= storage.Music.PlaybackRegion.Max then
			storage.Music.PlaybackRegion = NumberRange.new(0, 60000)
		end
		if position <= storage.Music.LoopRegion.Min or position >= storage.Music.LoopRegion.Max then
			storage.Music.LoopRegion = NumberRange.new(0, 60000)
		end
		-- Create a clone of the CURRENTLY playing music
		local clone = storage.Music:Clone()
		clone.Name = "Temp"
		clone.TimePosition = storage.Music.TimePosition
		clone.Parent = storage
		local intended = Instance.new("NumberValue")
		intended.Value = originVolume
		intended.Name = "TempVolume"
		intended.Parent = clone
		clone:Play()
		-- And fade in the now-shifted music
		storage.Volume.Value = 0
		storage.Music.TimePosition = position
		task.spawn(function() -- The actual fade
			module.ChangeVolume(originVolume, fadeTime)
		end)
		
		-- Fading out the cloned music
		task.spawn(function()
			local t = ts:Create(intended, TweenInfo.new(fadeTime, Enum.EasingStyle.Linear), {Value = 0})
			t:Play()
			t.Completed:Wait()
			t:Destroy()
			clone:Destroy()
		end)
	else
		storage.Music.TimePosition = position
	end
end

return module