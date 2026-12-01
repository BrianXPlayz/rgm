local sounds = game:GetService("SoundService")
local ts = game:GetService("TweenService")
local plr = game:GetService("Players").LocalPlayer
local contentProvider = game:GetService("ContentProvider")

local playFrame = script.Parent:WaitForChild("PlayingFrame")

local TweenInfors = {
	SplashIn = TweenInfo.new(1,Enum.EasingStyle.Circular,Enum.EasingDirection.Out),
	SplashOut = TweenInfo.new(1,Enum.EasingStyle.Circular,Enum.EasingDirection.In),
	BackgroundMove = TweenInfo.new(1,Enum.EasingStyle.Back,Enum.EasingDirection.In),
}
local TweenSequencers = {
	SplashIn = ts:Create(playFrame,TweenInfors.SplashIn,{AnchorPoint = Vector2.new(0,0.5)}),
	SplashOuts = {
		Background = ts:Create(playFrame.Splash,TweenInfors.SplashOut,{Size = UDim2.fromScale(0,1)}),
		Text = ts:Create(playFrame.SplashText,TweenInfors.SplashOut,{TextTransparency = 1})
	},
	BackgroundOuts = {
		Frame = ts:Create(playFrame,TweenInfors.BackgroundMove,{AnchorPoint = Vector2.new(1,0.5)}),
		Splash = ts:Create(playFrame.Splash,TweenInfors.SplashOut,{Size = UDim2.fromScale(1,1)}),
	}
}

local lastServer = nil
local originalVolume = 0.5
local intendedVolume = 0

local maxTimePosDiscrepancy = 0.05
local db = false

-- Very sketchy workaround
local lastDelay = {}

function tweenIn()
	playFrame.SplashText.TextTransparency = 0
	TweenSequencers.SplashIn:Play()
	task.wait(0.5)
	for _,v in TweenSequencers.SplashOuts do
		if v:IsA("Tween") then
			v:Play()
		end
	end
end

function tweenOut()
	for _,v in TweenSequencers.BackgroundOuts do
		if v:IsA("Tween") then
			v:Play()
		end
	end
end

function updateVolume(data, key)
	if key == "Music" then
		originalVolume = data * 1.5
		update()
	else
		sounds:FindFirstChild(key).Volume = data * 1.5
		-- Matching fader for sounds using the new audio API (set locally, per client)
		local fader = sounds:FindFirstChild("Faders") and sounds.Faders:FindFirstChild(key)
		if fader then
			fader.Volume = data * 1.5
		end
	end
end

script.UpdateVolume.OnClientEvent:Connect(updateVolume)

function playSong(soundId, volume, author, originals, playpoint, playbackRegion, loopRegion, looping)
	db = true
	if script.Parent.Music.Playing == true then
		stopSong(0.1)
		repeat
			task.wait()
		until script.Parent.Music.Playing == false
	end
	if type(looping) ~= "boolean" then
		looping = false
	end
	script.Parent.Music.SoundId = soundId
	script.Parent.Music.TimePosition = 0
	script.Parent.Music.PlaybackSpeed = 0
	repeat
		task.wait()
	until script.Parent.Music.IsLoaded == true
	script.Parent.Music.PlaybackSpeed = 1
	script.Parent.Music.Looped = looping
	
	if volume == nil then
		volume = 1
	end
	if typeof(playbackRegion) == "NumberRange" then
		script.Parent.Music.PlaybackRegion = playbackRegion
	else
		script.Parent.Music.PlaybackRegion = NumberRange.new(0, 60000)
	end
	if typeof(loopRegion) == "NumberRange" then
		script.Parent.Music.LoopRegion = loopRegion
	else
		script.Parent.Music.LoopRegion = NumberRange.new(0, 60000)
	end
	
	local trueid = string.split(soundId, "rbxassetid://")
	
	-- Set the necessary stuff
	local info = game:GetService("MarketplaceService"):GetProductInfoAsync(tonumber(trueid[2]))
	playFrame.Info.Title.Text = info.Name
	if author == nil or author == "" then
		playFrame.Info.Artist.Text = info.Creator.Name
		if info.Creator.Name ~= "Ball Core Incorporated" then -- Impostor
			originals = "Non-Original Song"
		end
	else
		playFrame.Info.Artist.Text = author
	end
	if originals == nil or originals == "" then
		originals = "BCI Original Song"
	end
	playFrame.Original.List.Text = originals
	script.IntendedVolume.Value = volume
	intendedVolume = volume
	if type(playpoint) == "number" then
		script.Parent.Music.TimePosition = playpoint
	end
	script.Parent.Music:Play()
	db = false
	tweenIn()
	task.wait(5)
	tweenOut()
end

function serverPlay(soundId, volume, author, originals) -- for server side stuff
	local trueid = string.split(soundId, "rbxassetid://")

	-- Set the necessary stuff
	local info = game:GetService("MarketplaceService"):GetProductInfoAsync(tonumber(trueid[2]))
	playFrame.Info.Title.Text = info.Name
	if author == nil or author == "" then
		playFrame.Info.Artist.Text = info.Creator.Name
		if info.Creator.Name ~= "Ball Core Incorporated" then -- Impostor
			originals = "Non-Original Song"
		end
	else
		playFrame.Info.Artist.Text = author
	end
	if originals == nil or originals == "" then
		originals = "BCI Original Song"
	end
	playFrame.Original.List.Text = originals
	script.ServerVolume.Value = volume
	changeServerVolume(volume)
	db = false
	tweenIn()
	task.wait(5)
	tweenOut()
end

function stopSong(fadeTime)
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		local tweenMusic = ts:Create(script.IntendedVolume, TweenInfo.new(fadeTime), {Value = 0})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	script.Parent.Music:Stop()
	db = false
end

function pauseSong(fadeTime)
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		local tweenMusic = ts:Create(script.IntendedVolume, TweenInfo.new(fadeTime), {Value = 0})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	end
	script.Parent.Music:Pause()
	db = false
end

function resumeSong(fadeTime)
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	script.Parent.Music:Resume()
	if fadeTime > 0 then
		local tweenMusic = ts:Create(script.IntendedVolume, TweenInfo.new(fadeTime), {Value = intendedVolume})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	else
		script.IntendedVolume.Value = intendedVolume
	end
	db = false
end

function changeVolume(volume, fadeTime)
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	intendedVolume = volume
	if fadeTime > 0 then
		local tweenMusic = ts:Create(script.IntendedVolume, TweenInfo.new(fadeTime), {Value = volume})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	else
		script.IntendedVolume.Value = volume
	end
	db = false
end

function changeServerVolume(volume, fadeTime)
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		local tweenMusic = ts:Create(script.ServerVolume, TweenInfo.new(fadeTime), {Value = volume})
		tweenMusic:Play()
		task.wait(fadeTime)
		tweenMusic:Destroy()
	else
		script.ServerVolume.Value = volume
	end
	db = false
end

function changePosition(position, fadeTime)
	local init = os.clock()
	db = true
	if typeof(fadeTime) ~= "number" then
		fadeTime = 0
	end
	if fadeTime > 0 then
		if position <= script.Parent.Music.PlaybackRegion.Min or position >= script.Parent.Music.PlaybackRegion.Max then
			script.Parent.Music.PlaybackRegion = NumberRange.new(0, 60000)
		end
		if position <= script.Parent.Music.LoopRegion.Min or position >= script.Parent.Music.LoopRegion.Max then
			script.Parent.Music.LoopRegion = NumberRange.new(0, 60000)
		end
		local clone = script.Parent.Music:Clone()
		clone.Name = "Temp"
		clone.TimePosition = script.Parent.Music.TimePosition
		clone.Parent = script.Parent
		clone:Play()
		local initVol = script.IntendedVolume.Value
		changeVolume(0, 0)
		local co = coroutine.create(function()
			local t = ts:Create(clone, TweenInfo.new(fadeTime, Enum.EasingStyle.Linear), {Volume = 0})
			t:Play()
			t.Completed:Wait()
			t:Destroy()
		end)
		coroutine.resume(co)
		-- Cycle back
		local avg = 0
		for i = 1, #lastDelay do
			avg += lastDelay[i]
		end
		if #lastDelay > 0 then
			avg /= #lastDelay
		end
		script.Parent.Music.PlaybackRegion = NumberRange.new(position + (os.clock() - init) + avg, 60000)
		script.Parent.Music:Stop()
		script.Parent.Music:Play()
		coroutine.resume(coroutine.create(function()
			changeVolume(initVol, fadeTime)
		end))
		task.wait(fadeTime)
		if #lastDelay == 5 then
			table.remove(lastDelay, 1)
		end
		table.insert(lastDelay, avg + (position + (os.clock() - init) - script.Parent.Music.TimePosition))
		clone:Destroy()
	else
		script.Parent.Music.PlaybackRegion = NumberRange.new(position + (os.clock() - init), 60000)
		script.Parent.Music:Stop()
		script.Parent.Music:Play()
	end
	db = false
end

script.PlaySong.Event:Connect(playSong)
script.PauseSong.Event:Connect(pauseSong)
script.StopSong.Event:Connect(stopSong)
script.ResumeSong.Event:Connect(resumeSong)
script.ChangeVolume.Event:Connect(changeVolume)
script.ChangePosition.Event:Connect(changePosition)

function update()
	script.Parent.Music.Volume = script.IntendedVolume.Value * originalVolume
end

script.IntendedVolume.Changed:Connect(update)