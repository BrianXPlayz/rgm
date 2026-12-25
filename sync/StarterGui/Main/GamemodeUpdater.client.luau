-- Services
local rStorage = game:GetService("ReplicatedStorage")
local events = rStorage:WaitForChild("Events")
local gEvents = events:WaitForChild("Gamemodes")
local cService = game:GetService("CollectionService")
local ts = game:GetService("TweenService")
local uis = game:GetService("UserInputService")

-- Modules
local gInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("ModeInfo"))
local IntResolve = require(rStorage.Modules:WaitForChild("IntervalResolve"))
local rBank = require(rStorage.Modules.RankHandler)
local uiBank = rStorage.UIDatabase
const util = require(rStorage.Modules.Utility)

-- Models & Elements
local plr = game:GetService("Players").LocalPlayer
local facility = nil
local frame = script.Parent
local radar = frame.RWR
local popups = script.Parent:WaitForChild("Popups")

local camera = game.Workspace.CurrentCamera
local radarBlips = {}

-- Stylesheets
const beepTones = {
	Hammer = 1, -- C
	Wrench = 1.26, -- E
	Drill = 1.5, -- G
	Saw = 1.89 -- B
}
const images = {
	Hammer = "rbxassetid://10723405360",
	Wrench = "rbxassetid://10747383470",
	Drill = "rbxassetid://10734933222",
	Saw = "rbxassetid://10709754204"
}
const ranks = rBank:GetRanks()
const degrees = {
	[1] = {
		Name = "FIRST DEGREE",
		Symbol = "I",
		Color = Color3.new(0.5, 1, 0.5),
		Accent = Color3.new(0, 0, 0)
	},
	[2] = {
		Name = "SECOND DEGREE",
		Symbol = "II",
		Color = Color3.new(1, 1, 0.50),
		Accent = Color3.new(0, 0, 0)
	},
	[3] = {
		Name = "THIRD DEGREE",
		Symbol = "III",
		Color = Color3.new(1, 0.5, 0),
		Accent = Color3.new(0, 0, 0)
	},
	[4] = {
		Name = "FOURTH DEGREE",
		Symbol = "IV",
		Color = Color3.new(1, 0.2, 0.2),
		Accent = Color3.new(0, 0, 0)
	},
	[5] = {
		Name = "FIFTH DEGREE",
		Symbol = "V",
		Color = Color3.new(0.6, 0.2, 1),
		Accent = Color3.new(1, 1, 1)
	},
	[6] = {
		Name = "SIXTH DEGREE",
		Symbol = "X",
		Color = Color3.new(),
		Accent = Color3.new(1, 1, 1)
	},
	LimitedRush = {
		Name = "LIMITED RUSH",
		Symbol = "LR",
		Color = Color3.new(0.392157, 0.392157, 0.392157),
		Accent = Color3.new(1, 1, 1)
	},
	PowerlessRush = {
		Name = "POWERLESS RUSH",
		Symbol = "PR",
		Color = Color3.new(0, 0, 0),
		Accent = Color3.new(1, 0, 1)
	},
	InfinityWar = {
		Name = "INFINITY WAR",
		Symbol = "!!",
		Color = Color3.new(0.5, 0, 1),
		Accent = Color3.new(1, 1, 1)
	},
}

-- Tweens
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoLine = TweenInfo.new(0.25)
local infoPulse = TweenInfo.new(0.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, -1)

local tweens = {
	UI = {
		In = {
			Grading = ts:Create(frame.Grading, infoIn, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0)}),
			Info = ts:Create(frame.Info, infoIn, {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -20)}),
			Intensity = ts:Create(frame.Intensity, infoIn, {AnchorPoint = Vector2.new(0.5, 1)}),
			IntensityWarn = ts:Create(frame.Intensity.Warning, infoIn, {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20)}),
			IntensityBG = ts:Create(frame.Intensity.Background, infoIn, {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -15, 1, -10)}),
			Surge = ts:Create(frame.Surge, infoIn, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0.5, 0)})
		},
		Out = {
			Grading = ts:Create(frame.Grading, infoIn, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, -0.05, 0)}),
			Info = ts:Create(frame.Info, infoIn, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, -20, 1, 20)}),
			Intensity = ts:Create(frame.Intensity, infoIn, {AnchorPoint = Vector2.new(0.5, 0)}),
			IntensityWarn = ts:Create(frame.Intensity.Warning, infoIn, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 1, 20)}),
			IntensityBG = ts:Create(frame.Intensity.Background, infoIn, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 1, 10)}),
			Surge = ts:Create(frame.Surge, infoIn, {AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, 20, 0.5, 0)})
		}
	},
	Split = {
		In = ts:Create(popups.SplitTime, infoIn, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}),
		Out = ts:Create(popups.SplitTime, infoOut, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(-0.05, 0.5)}),
	},
	Ready = {
		Phase1 = {
			TopIn = ts:Create(popups.Start.TopBar, infoIn, {AnchorPoint = Vector2.new(0, 0)}),
			BotIn = ts:Create(popups.Start.BottomBar, infoIn, {AnchorPoint = Vector2.new(0, 1)}),
			CamIn = ts:Create(game.Workspace.CurrentCamera, infoIn, {FieldOfView = 50})
		},
		Phase2 = {
			TopOut = ts:Create(popups.Start.TopBar, infoOut, {AnchorPoint = Vector2.new(0, 1)}),
			BotOut = ts:Create(popups.Start.BottomBar, infoOut, {AnchorPoint = Vector2.new(0, 0)}),
			CamOut = ts:Create(game.Workspace.CurrentCamera, infoOut, {FieldOfView = 70}),
			TextOut = ts:Create(popups.Start.ModeDescription, infoOut, {Position = UDim2.new(-0.05, 0, 0.8, -10), AnchorPoint = Vector2.new(1, 1)})
		},
		Count = {
			GoIn = ts:Create(popups.Start.Count.Go, infoLine, {Position = UDim2.fromScale(0, 0)}),
			ReadyOut = ts:Create(popups.Start.Count.Ready, infoLine, {Position = UDim2.fromScale(0, -1)}),
		}
	},
	Clear = {
		In = {
			Frame = ts:Create(popups.Clear, infoOut, {Size = UDim2.fromOffset(1750, 500)}),
			Label = ts:Create(popups.Clear.Label, infoOut, {TextTransparency = 0}),
			LabelS = ts:Create(popups.Clear.Label.UIStroke, infoOut, {Transparency = 0}),
			Gamemode = ts:Create(popups.Clear.Gamemode, infoOut, {TextTransparency = 0}),
			GamemodeS = ts:Create(popups.Clear.Gamemode.UIStroke, infoOut, {Transparency = 0}),
		},
		Out = {
			Frame = ts:Create(popups.Clear, infoOut, {Size = UDim2.fromOffset(3500, 1000)}),
			Label = ts:Create(popups.Clear.Label, infoOut, {TextTransparency = 1}),
			LabelS = ts:Create(popups.Clear.Label.UIStroke, infoOut, {Transparency = 1}),
			Gamemode = ts:Create(popups.Clear.Gamemode, infoOut, {TextTransparency = 1}),
			GamemodeS = ts:Create(popups.Clear.Gamemode.UIStroke, infoOut, {Transparency = 1}),
		}
	},
	Hint = {
		PopIn = ts:Create(popups.Hint.Popup, infoIn, {Position = UDim2.fromScale(0, 0)}),
		PopOut = ts:Create(popups.Hint.Popup, infoOut, {Position = UDim2.fromScale(-1, 0)}),
	}
}
function playGroup(group)
	if typeof(group) == "Instance" then
		group = group:GetChildren()
	end
	if type(group) ~= "table" then
		group = {group}
	end
	for i, v in pairs(group) do
		v:Play()
	end
end
function resetTweens(group, pause)
	group = group or tweens
	for i, v in pairs(group) do
		if typeof(v) == "table" then
			resetTweens(v, pause)
		else
			if pause then
				v:Pause()
			else
				v:Cancel()
			end
		end
	end
end
local function moveFrame(fr, pos, ap)
	if ap == nil then
		ap = Vector2.new(0.5, 0.5)
	end
	task.spawn(function()
		local tw = ts:Create(fr, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {
			Position = pos,
			AnchorPoint = ap
		})
		tw:Play()
		tw.Completed:Wait()
		tw:Destroy()
	end)
end

-- Tagged elements to update
local cached = {
	
}

-- Actual important shi hide
const toolTypes = {
	"Hammer", "Wrench", "Drill", "Saw"
}
local keybinds = script.Parent:WaitForChild("ServerSyncer"):WaitForChild("GetBinds"):InvokeServer()
local pSettings = script.Parent:WaitForChild("ServerSyncer"):WaitForChild("GetSettings"):InvokeServer()
local kbFrame = frame.Info.Keybinds
local hideFlags = {} -- UI elements that should be hidden

local runStats = {}
local reconstructedTiming = {}
local reconstructedTime = 0
local runInfo = nil
local latest = 0
local currentStart = 0

-- Helpers
local kbFormats = {
	Dash = "<b>%*</b> Dash / Redash",
	FastFall = "<b>%*</b> Fast Fall",
	StrideChg = "<b>%* (Hold)</b> Charge Stride",
	Stride = "<b>%* (Release)</b> Stride",
	CameraLock = "<b>%*</b> Lock Camera",
	Pause = "<b>%*</b> Pause",
	QuickRetry = "<b>%* (Hold)</b> Quick Retry",
}
function keyName(str)
	return uis:GetStringForKeyCode(Enum.KeyCode:FromName(str), Enum.KeyCodeStringFormat.Abbreviated)
end
function dataUpdate(key, tablekey, val)
	if key == nil and tablekey ~= nil then
		keybinds = tablekey.Keybinds
		pSettings = tablekey.Settings
	elseif key == "Keybinds" then
		keybinds[tablekey] = val
	elseif key == "Settings" then
		if type(tablekey) == "string" then
			pSettings[tablekey] = val
		elseif type(tablekey) == "table" then
			local refs = {pSettings}
			for num, v in ipairs(tablekey) do
				refs[num + 1] = refs[num][v]
				if refs[num + 1] == nil then
					warn("something went wrong in GamemodeUpdater")
					warn("original table:")
					warn(refs)
					warn("failed at num = "..tostring(num))
					return -- Cancel operation
				end
			end
			refs[#refs] = val
			for i = #refs - 1, 1, -1 do
				refs[i][tablekey[i]] = refs[i + 1]
			end
			pSettings = refs[1]
		end
	end
	
	for name, v in pairs(hideFlags) do
		if frame:FindFirstChild(name) then
			frame[name].Visible = not v
		end
	end
	kbFrame.Visible = (not hideFlags.Keybinds and pSettings.Gameplay.ShowKeybinds or false)
	if kbFrame.Visible == false then
		return
	end
	
	for _, v in ipairs(kbFrame:GetChildren()) do
		if kbFormats[v.Name] == nil then continue end
		v.Text = string.format(kbFormats[v.Name], keyName(keybinds[v:GetAttribute("Key")]))
	end
end
rStorage.Events:WaitForChild("Datastore"):WaitForChild("OnUpdateClient").OnClientEvent:Connect(dataUpdate)
dataUpdate(nil, {Keybinds = keybinds, Settings = pSettings})

-- Scene handling
-- instead of cutscene handler, everything is inline
function split(thisInfo)
	-- Workspace UI
	local sScreen = facility.StatusScreens.MainScreen:WaitForChild("SurfaceGui"):WaitForChild("Popups")
	local tempTweens = {
		ts:Create(sScreen[thisInfo.Type], infoIn, {Position = UDim2.fromScale(0, 0)}),
		ts:Create(sScreen[thisInfo.Type], infoOut, {Position = UDim2.fromScale(-1, 0)}),
	}
	sScreen[thisInfo.Type].Position = UDim2.fromScale(1, 0)
	
	-- Set time
	for i, ch in ipairs(popups.SplitTime:GetChildren()) do
		if ch.ClassName == "Frame" then
			ch.Visible = (ch.Name == thisInfo.Type)
		end
	end
	popups.SplitTime[thisInfo.Type].Time.Text = util.formatTime(thisInfo.Time).." / "..util.formatTime(thisInfo.Goal)
	sScreen[thisInfo.Type].Time.Text = popups.SplitTime[thisInfo.Type].Time.Text
	popups.SplitTime.AnchorPoint = Vector2.new(0, 0.5)
	popups.SplitTime.Position = UDim2.fromScale(1.05, 0.5)
	popups.SplitTime.Visible = true
	
	frame.Sounds[thisInfo.Type]:Play()
	
	tempTweens[1]:Play()
	tweens.Split.In:Play()
	task.wait(2)
	tweens.Split.Out:Play()
	tempTweens[2]:Play()
	task.delay(0.5, function()
		popups.SplitTime.Visible = false
	end)

	for i, tween in ipairs(tempTweens) do
		tween:Destroy()
	end
end

function ready(startTime, gamemode)
	startTime = startTime or game.Workspace:GetServerTimeNow() + 2.5
	script.Parent.Enabled = true
	
	task.spawn(function()
		-- Workspace UI
		local tempTweens = {}
		game.Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		table.insert(tempTweens,
			ts:Create(game.Workspace.CurrentCamera, TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
				{
					CFrame = CFrame.new(
						facility.SpawnLocation.CFrame * Vector3.new(0, 20, 40),
						facility.StatusScreens.MainScreen.Position
					)
				}
			)
		)
		if gamemode then
			tempTweens[1]:Play()
		end
		
		local sScreen = facility.StatusScreens.MainScreen:WaitForChild("SurfaceGui")
		if gamemode then
			sScreen.Popups.Idle.Visible = true
		end
		
		task.wait(1.5)
		if gamemode then
			sScreen.Popups.Idle.Visible = false
		end
		
		game.Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		task.spawn(function()
			game.Workspace.CurrentCamera.CameraSubject = (plr.Character or plr.CharacterAdded:Wait()):WaitForChild("Humanoid")
		end)
		
		-- READY
		sScreen.Popups.Ready.Circle.Size = UDim2.fromScale(0, 0)
		sScreen.Popups.Ready.Visible = true
		table.insert(tempTweens, 
			ts:Create(sScreen.Popups.Ready.Circle, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.fromScale(0.8, 0.8)})
		)
		tempTweens[2]:Play()
		repeat
			task.wait()
		until game.Workspace:GetServerTimeNow() >= startTime - 0.25
		
		sScreen.Popups.Go.Circle.Size = UDim2.fromScale(0, 0)
		sScreen.Popups.Go.Circle.Visible = false
		sScreen.Popups.Go.BackgroundTransparency = 1
		sScreen.Popups.Go.Left.AnchorPoint = Vector2.new(1, 0.5)
		sScreen.Popups.Go.Right.AnchorPoint = Vector2.new(0, 0.5)
		tempTweens[2] = ts:Create(sScreen.Popups.Go.Left, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {AnchorPoint = Vector2.new(0, 0.5)})
		tempTweens[3] = ts:Create(sScreen.Popups.Go.Right, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {AnchorPoint = Vector2.new(1, 0.5)})
		tempTweens[2]:Play()
		tempTweens[3]:Play()
		
		sScreen.Popups.Go.Visible = true
		task.wait(0.25)
		sScreen.Popups.Ready.Visible = false
		sScreen.Popups.Go.BackgroundTransparency = 0
		sScreen.Popups.Go.Circle.Visible = true
		sScreen.Popups.Go.Circle.UIStroke.Transparency = 0
		tempTweens[4] = ts:Create(sScreen.Popups.Go.Circle, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.fromScale(0.6, 0.6)})
		tempTweens[5] = ts:Create(sScreen.Popups.Go.Circle.UIStroke, TweenInfo.new(0.5), {Transparency = 1})
		
		tempTweens[4]:Play()
		tempTweens[5]:Play()
		task.wait(0.75)
		sScreen.Popups.Go.Visible = false
		for i, tween in ipairs(tempTweens) do
			tween:Destroy()
		end
	end)

	-- reset state
	popups.Start.Count.Visible = false
	popups.Start.Count.Go.Position = UDim2.fromScale(0, 1)
	popups.Start.Count.Ready.Position = UDim2.fromScale(0, 0)
	popups.Start.TopBar.AnchorPoint = Vector2.new(0, 1)
	popups.Start.BottomBar.AnchorPoint = Vector2.new(0, 0)
	popups.Start.ModeDescription.Text1.Visible = false
	popups.Start.ModeDescription.Text2.Visible = false
	popups.Start.ModeDescription.Text3.Visible = false
	popups.Start.ModeDescription.Position = UDim2.new(0.05, 0, 0.8, -10)
	popups.Start.ModeDescription.AnchorPoint = Vector2.new(0, 1)
	popups.Start.ModeDescription.Text3.Text = string.upper(gamemode or "")

	popups.Start.Visible = true

	-- do stuff
	resetTweens()
	playGroup(tweens.UI.Out)
	if gamemode then
		playGroup(tweens.Ready.Phase1)
		for i = 1, 3 do
			frame.Sounds["switch"..tostring(i)]:Play()
			popups.Start.ModeDescription["Text"..i].Visible = true
			task.wait(0.3)
		end
		task.wait(0.6)
	end
	popups.Start.Count.Visible = true
	playGroup(tweens.Ready.Phase2)
	playGroup(frame.Sounds.Ready)
	repeat
		task.wait()
	until game.Workspace:GetServerTimeNow() >= startTime - 0.25
	playGroup(tweens.Ready.Count)
	task.wait(0.25)
	playGroup(frame.Sounds.Go)
	if gamemode then
		playGroup(tweens.UI.In)
	end
	
	task.wait(0.75)
	popups.Start.Visible = false
end

function clear()
	popups.Clear.Visible = false
	popups.Clear.Size = UDim2.fromOffset(3500, 1000)
	popups.Clear.Label.TextTransparency = 1
	popups.Clear.Label.UIStroke.Transparency = 1
	popups.Clear.Gamemode.TextTransparency = 1
	popups.Clear.Gamemode.UIStroke.Transparency = 1
	popups.Clear.Gamemode.Text = string.upper(runInfo.FullName or "NIL").." MODE"
	popups.Clear.Visible = true
	playGroup(tweens.Clear.In)
	task.wait(5)
	playGroup(tweens.Clear.Out)
	task.wait(0.5)
	popups.Clear.Visible = false
	plr.PlayerGui.Results.Handler.ShowResult:Fire()
end

local function updatePopup(head, desc, click, repeatCount, binds)
	popups.Hint.Content.Heading.Text = head
	popups.Hint.Content.Description.Text = desc
	popups.Hint.Content.ClickToCont.Visible = click
	popups.Hint.Content.Keybinds.Visible = (type(binds) == "table")
	popups.Hint.Content.Repeat.Visible = (type(repeatCount) == "number")
	if type(repeatCount) == "number" then
		popups.Hint.Content.Repeat.Text = "Do "..tostring(repeatCount).." more time(s)!"
	end
	if type(binds) == "table" then
		for i = 1, 5 do
			popups.Hint.Content.Keybinds["Input"..tostring(i)].Visible = (binds[i] ~= nil)
			if binds[i] then
				popups.Hint.Content.Keybinds["Input"..tostring(i)].Text = tostring(binds[i])
			end
		end
	end
end
local function mpOfFrame(frame, sizesOffset)
	if typeof(sizesOffset) ~= "Vector2" then
		sizesOffset = Vector2.zero
	end
	local abspos = frame.AbsolutePosition - script.Parent.AbsolutePosition
	return UDim2.new(
		0,
		abspos.X + frame.AbsoluteSize.X * (0.5 + sizesOffset.X),
		0,
		abspos.Y + frame.AbsoluteSize.Y * (0.5 + sizesOffset.Y)
	)
end

local lastStep = 0
local lastSubStep = 0
local db = false

function tutorial(step, substep, greens)
	if db then
		repeat
			task.wait()
		until lastStep > step or db == false
		if lastStep > step then
			return
		end
	end
	db = true
	
	local positiveFlag = (lastStep ~= step)
	if lastStep ~= step and not popups.Hint.Content.ClickToCont.Visible then
		if step > 1 then
			plr.PlayerGui.Music.GlobalSounds.Confirm:Play()
			tweens.Hint.PopIn:Play()
			task.wait(1)
			tweens.Hint.PopOut:Play()
		else
			popups.Hint.Position = UDim2.fromScale(-1.5, 0.5)
			popups.Hint.Visible = true
			moveFrame(popups.Hint, UDim2.fromScale(0.25, 0.5))
		end
	end
	if lastStep == step and substep < lastSubStep then
		plr.PlayerGui.Music.GlobalSounds.Click:Play()
	end
	lastStep = step
	lastSubStep = substep
	
	-- For input detection
	if type(greens) ~= "number" or greens > 5 then
		greens = 0
	end
	for i = 1, 5 do
		popups.Hint.Content.Keybinds["Input"..tostring(i)].TextColor3 = (i <= greens and Color3.new(0, 1, 0) or Color3.new(1, 1, 1))
	end
	
	-- get ready for the worst casework ever
	if step == 1 then
		-- Dash tutorial
		tweens.UI.In.Info:Play()
		updatePopup(
			"Dash",
			"A quick burst in the direction you're moving.",
			false,
			substep,
			{keyName(keybinds.Dash)}
		)
	elseif step == 2 then
		updatePopup(
			"Redash",
			"Dash again <b>right after</b> dashing to go faster and change direction! <b>Costs 35% FLOW (both dashes combined).</b>",
			false,
			substep,
			{keyName(keybinds.Dash).." (2x)"}
		)
	elseif step == 3 then
		updatePopup(
			"Fast Fall",
			"While midair, slam to the ground!",
			false,
			substep,
			{keyName(keybinds.FastFall)}
		)
	elseif step == 4 then
		if positiveFlag then
			frame.Info.Keybinds.Visible = false
			moveFrame(popups.Hint, mpOfFrame(frame.Info, Vector2.new(0, -0.65)), Vector2.new(0.5, 1))
			updatePopup(
				"Flow Bar",
				"A stamina bar. Spent when <b>dashing</b> or <b>fast falling</b> to briefly avoid all damage.",
				true
			)
			popups.Hint.Activated:Wait()
			frame.Info.Keybinds.Visible = true
		end
		moveFrame(popups.Hint, UDim2.fromScale(0.75, 0.5))
		
		updatePopup(
			"Stride",
			"A <b>charge ability</b>. Release to <b>boost forward!</b>",
			false,
			substep,
			{keyName(keybinds.Stride).." (HOLD)", "  Release WASD", "  Wait for YELLOW ring", "  W (HOLD)", keyName(keybinds.Stride).." (RELEASE)"}
		)
	elseif step == 5 then
		updatePopup(
			"Full Stride",
			"<b>Move BACKWARDS</b> while sliding for a <b>faster Stride!</b> Use it in open spaces to get up to speed faster.",
			false,
			substep,
			{keyName(keybinds.Stride).." (HOLD)", "  S (Hold)", "  Wait for BLUE ring", "  W (HOLD)", keyName(keybinds.Stride).." (RELEASE)"}
		)
	elseif step == 6 then
		updatePopup(
			"Navigation",
			"Use Strides, Fast Fall, and Dash to get to the waypoint!",
			false
		)
	elseif step == 7 then
		tweens.UI.In.Grading:Play()
		moveFrame(popups.Hint, UDim2.fromScale(0.25, 0.5))
		updatePopup(
			"Repairs",
			"When near a hazard, press the key on the prompt to repair it.",
			false
		)
	elseif step == 8 then
		tweens.UI.In.Grading:Play()
		moveFrame(popups.Hint, UDim2.fromScale(0.5, 0.25))
		updatePopup(
			"Scoring",
			"Repairing hazards and defeating enemies gives <b>Rank Points (RP)</b> and generates <b>power.</b>",
			true
		)
		popups.Hint.Activated:Wait()
		if lastStep == 8 then
			db = false
			tutorial(9)
		end
	elseif step == 9 then
		tweens.UI.In.Grading:Play()
		updatePopup(
			"Integrity",
			"But if a hazard is <b>left alone,</b> it'll eventually drain <b>Reactor Integrity.</b> The reactor <b>explodes</b> at 0% Integrity.",
			false
		)	
	elseif step == 10 then
		moveFrame(popups.Hint, mpOfFrame(frame.Grading, Vector2.new(0, 0.65)), Vector2.new(0.5, 0))
		updatePopup(
			"Power",
			"Your shift ends successfully if you <b>reach the final Power goal.</b>",
			false
		)
	elseif step == 11 then
		tweens.UI.In.Surge:Play()
		task.wait(0.5)
		moveFrame(popups.Hint, mpOfFrame(frame.Surge, Vector2.new(-0.65, 0)), Vector2.new(1, 0.5))
		updatePopup(
			"Surge",
			"Repair hazards and defeat enemies <b>quickly</b> to gain <b>Surge.</b> Surge multiplies most sources of RP.",
			true
		)
		popups.Hint.Activated:Wait()
		if lastStep == 11 then
			db = false
			tutorial(12)
		end
	elseif step == 12 then
		updatePopup(
			"Stress",
			"A <b>red zone</b> on your Surge bar. If your <b>Surge</b> is in that zone, RP gained <b>sharply decreases</b>.",
			false
		)
	elseif step == 13 then
		moveFrame(popups.Hint, UDim2.fromScale(0.25, 0.5))
		updatePopup(
			"Attack!",
			"<b>Dash</b> or <b>Fast Fall</b> into enemies to <b>attack!</b>",
			false
		)
	elseif step == 14 then
		updatePopup(
			"Defend!",
			"Dashing also <b>parries</b> incoming attacks with <b>blue indicators.</b> Other attacks will simply be dodged.<br></br><b>Parry the dummy's attacks!</b>",
			false,
			substep,
			{keyName(keybinds.Dash).." (right when enemy attacks)"}
		)
	elseif step == 15 then
		updatePopup(
			"Final Exam",
			"Clear a group of hazards AND enemies!",
			false
		)
	else
		popups.Hint.Visible = false
	end
	
	db = false
end

function credits()
	-- Credits dynamically scrolls with remaining length among rush segments.
	hideFlags.Keybinds = true
	dataUpdate()
	popups.Credits.Visible = true
	local progress = 0
	local rushSections = {}
	local rushStart = runStats.Power -- INFINITY WAR guard (if we do it as a Rush)
	rushSections[0] = {
		Power = rushStart,
		Time = 0,
		Percent = 0
	}
	for i, v in ipairs(runInfo.Sections) do
		if v.SectionType == "Rush" then
			table.insert(rushSections, {
				Power = v.Goal,
				Time = v.Limit,
				Percent = (v.Goal - rushStart) / (runInfo.TrueGoal - rushStart),
				Section = i
			})
		end
	end
	local thisRun = currentStart
	repeat
		progress = 1 -- Reset first
		-- Loop through every rush section
		for order, info in ipairs(rushSections) do
			if runStats.Power > info.Power then
				continue
			end
			-- The first noncontinue means you're in this part
			progress = math.max(
				(runStats.Power - rushSections[order - 1].Power)/(info.Power - rushSections[order - 1].Power),
				info.Time and reconstructedTiming[info.Section] and (reconstructedTiming[info.Section].Total/info.Time) or 0
			)
			progress *= (info.Percent - rushSections[order - 1].Percent) -- Bounds of this part
			progress += rushSections[order - 1].Percent -- Starting from the end of last part
			break
		end
		
		-- Set actual positions
		popups.Credits.Content.Position = UDim2.fromScale(0, 1)
		popups.Credits.Content.AnchorPoint = Vector2.new(0, math.min(progress * 1/0.95, 1))
		task.wait()
	until plr.InRun.Value == false or thisRun ~= currentStart
	popups.Credits.Visible = false
	hideFlags.Keybinds = false
	dataUpdate()
end

const binds = {
	ReadyGo = ready,
	Split = split,
	Clear = clear,
	Tutorial = tutorial,
	Credits = credits,
}

function startScene(name, ...)
	if binds[name] then
		task.spawn(binds[name], ...)
	end
end

events:WaitForChild("Gamemodes"):WaitForChild("Scene").OnClientEvent:Connect(startScene)
gEvents.Finished.OnClientEvent:Connect(function(opts, mode)
	playGroup(tweens.UI.Out)
	frame.Alarms.Abnormal:Stop()
	frame.Alarms.High:Stop()
	frame.Alarms.Critical:Stop()
	if opts.Alive and not opts.Discard then
		startScene("Clear", mode)
	end
end)
popups.Hint.MouseEnter:Connect(function()
	popups.Hint.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
end)
popups.Hint.MouseLeave:Connect(function()
	popups.Hint.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
end)

-- Updates
function preservedUpdate(newInfo, parent)
	-- Put ONLY changes in newInfo into parent
	for i, v in pairs(newInfo) do
		local trueKey = tonumber(i) or i
		if type(v) == "table" then
			parent[trueKey] = parent[trueKey] or {}
			preservedUpdate(v, parent[trueKey])
		else
			parent[trueKey] = v
		end
	end
	-- Because luau does pointers, it's edited in plce
end

-- Main loop
function update(theInfo, reliable)
	if not reliable then
		if theInfo.Origin and theInfo.Origin < latest then
			return -- OUT OF ORDER
		elseif theInfo.Origin then
			latest = theInfo.Origin
		end
	end
	-- ID check
	if theInfo.ID ~= currentStart then
		return
	end
	
	if theInfo.Section and theInfo.Section > runStats.Section then
		frame.Sounds.LevelUp:Play()
	end
	preservedUpdate(theInfo, runStats)
	
	-- Update section times
	if theInfo.Stats == nil then
		return -- No stats yet
	end
	for i, v in ipairs(runStats.Stats) do
		if v.Intervals then
			reconstructedTiming[i] = {
				Banked = IntResolve.GetTime(v.Intervals, true),
				Running = (v.Intervals[#v.Intervals] and (v.Intervals[#v.Intervals][2] == nil)),
				Total = 0
			}
		end
	end
end
gEvents:WaitForChild("UpdateData").OnClientEvent:Connect(update)
gEvents:WaitForChild("ReliableUpdateData").OnClientEvent:Connect(function(run)
	update(run, true)
end)

function reset(gamemode, id)
	runStats = {
		Section = 1,
	}
	reconstructedTiming = {}
	runInfo = gInfo:GetMode(gamemode)
	reconstructedTime = 0
	latest = 0
	currentStart = id
	popups.Hint.Visible = false
	popups.SplitTime.Visible = false
	popups.Clear.Visible = false
	
	db = false
	lastStep = 0
end
gEvents:WaitForChild("ModeStarted").OnClientEvent:Connect(reset)

-- GUI specific functionality
function mainUpdate(inst)
	-- Integrity update
	if runStats.Integrity <= 25 then
		inst.HP.TextColor3 = Color3.new(1, 0.2, 0.2)
	else
		inst.HP.TextColor3 = Color3.new(1, 1, 1)
	end
	inst.IntegBG.BackgroundTransparency = math.min(1, runStats.Integrity/50)

	local rawInteg = util.format_int(runStats.Integrity, 2)
	local rawTime = util.formatTime(reconstructedTime)
	
	inst.HP.Text = string.format(
		"%*<font size='40'>%*%%</font>",
		string.sub(rawInteg, 1, -4),
		string.sub(rawInteg, -3)
	)
	inst.Time.Text = string.format(
		"%*<font size='40'>%*</font>",
		string.sub(rawTime, 1, -5),
		string.sub(rawTime, -4)
	)
	
	-- Sections update
	inst.Split.Text = tostring(runStats.Section).."/"..tostring(#runInfo.Sections)
	
	-- Rank update
	inst.Rank.Text = (runStats.Rank and ranks[runStats.Rank] and (ranks[runStats.Rank].Symbol or runStats.Rank)) or "-"
	inst.RValue.Text = string.format(
		"%*<font size='20'> <b>RP</b></font>",
		util.format_int(runStats.RankPoints or 0, 2)
	)
end

function splitUpdate(inst)
	-- generate shi (hide) per section
	inst.Power.Text = util.format_int(runStats.Power or 0, 2).." / "..util.format_int(
		math.max(runInfo.Goal, runInfo.Sections[runStats.Section].Goal), 2).." GW"
	local statsNow = reconstructedTiming[runStats.Section].Total
	if statsNow and runInfo.Sections[runStats.Section] then
		inst.TimeLeft.Visible = (runInfo.Sections[runStats.Section].Limit)
		if runInfo.Sections[runStats.Section].Limit then
			if runInfo.Sections[runStats.Section].Survival then
				-- Survive to win
				inst.TimeLeft.Text = "SURVIVE "..util.formatTime(runInfo.Sections[runStats.Section].Limit - statsNow)
			else
				inst.TimeLeft.Text = util.formatTime(runInfo.Sections[runStats.Section].Limit - statsNow).." LEFT"
			end
		end
	end
	for i, v in ipairs(runInfo.Sections) do
		if v.Goal == nil then
			continue -- Untimed
		end
		
		if inst.List:FindFirstChild(tostring(i)) == nil then
			local clone = script.SplitTemplate:Clone()
			clone.Name = tostring(i)
			clone.Parent = inst.List
		end
		local lastGoal = runInfo.Sections[i - 1] and runInfo.Sections[i - 1].Goal or 0
		inst.List[tostring(i)].Size = UDim2.fromScale(
			math.clamp((v.Goal - lastGoal) / (runInfo.Goal), 0, 1),
			1
		)
		inst.LayoutOrder = i
		
		if runStats.Stats[i] then
			inst.List[tostring(i)].BackgroundTransparency = 0.5
			if runStats.Stats[i].Cool then
				inst.List[tostring(i)].BackgroundColor3 = Color3.new(0, 1, 0)
			elseif runStats.Stats[i].Stale then
				inst.List[tostring(i)].BackgroundColor3 = Color3.new(1, 0, 0)
			else
				inst.List[tostring(i)].BackgroundColor3 = Color3.new(1, 1, 0)
			end
		else
			inst.List[tostring(i)].BackgroundColor3 = Color3.new(1, 1, 0)
			inst.List[tostring(i)].BackgroundTransparency = 1
			inst.List[tostring(i)].Progress.Size = UDim2.fromScale(0, 1)
			continue -- Not yet tracked
		end
		
		inst.List[tostring(i)].Progress.BackgroundColor3 = inst.List[tostring(i)].BackgroundColor3
		inst.List[tostring(i)].Progress.Size = UDim2.fromScale(
			math.clamp((runStats.Power - lastGoal) / (v.Goal - lastGoal), 0, 1),
			1
		)
	end
end

function integUpdate(inst)
	inst.Abnormal.BackgroundTransparency = (runStats.Integrity < 50) and 0 or 0.75
	inst.High.BackgroundTransparency = (runStats.Integrity < 25) and 0 or 0.75
	inst.Critical.BackgroundTransparency = (runStats.Integrity < 10) and 0 or 0.75
end

const updateBinds = {
	Grading = mainUpdate,
	Splits = splitUpdate,
	Integrity = integUpdate
}

function onRunGUI(gui)
	if gui:GetAttribute("GUIType") == nil then
		return nil
	end
	
	if cached[gui:GetAttribute("GUIType")] == nil then
		cached[gui:GetAttribute("GUIType")] = {}
	end
	cached[gui:GetAttribute("GUIType")][gui] = true
end
function onStreamOut(gui)
	if gui:GetAttribute("GUIType") == nil then
		return nil
	end
	
	cached[gui:GetAttribute("GUIType")][gui] = nil
end

for _, gui in pairs(cService:GetTagged("RunGUI")) do
	onRunGUI(gui)
end
cService:GetInstanceAddedSignal("RunGUI"):Connect(onRunGUI)
cService:GetInstanceRemovedSignal("RunGUI"):Connect(onStreamOut)

-- Hazards update
local cInstances = {}
local oConnections = {}
local trackedOs = {} -- Tracked obstacles
function input(inst)
	if not trackedOs[inst] then
		return -- Not active, CHEATER.
	end
	if inst:GetAttribute("State") == "Idle" then
		return -- neither
	end
	
	facility.Events.ObstacleTrigger:FireServer(inst)
end
function playSound(sound, parent, opts)
	task.spawn(function()
		local s = sound:Clone()
		s.Parent = parent
		if opts then
			if opts.PlaybackSpeed then
				s.PlaybackSpeed = opts.PlaybackSpeed
			end
		end
		
		s.Playing = true
		task.wait(s.TimeLength)
		s:Destroy()
	end)
end

local lastSoundCue = 0
function trackObstacle(inst, key)
	if inst.ClassName ~= "Model" or inst.PrimaryPart == nil then
		return -- Not an obstacle
	end
	if inst.Parent.Parent ~= facility.Obstacles then
		return -- Something nested inside or on the wrong layer otherwise
	end
	
	local pPart = inst.PrimaryPart
	local wPart = uiBank.Indicator:Clone()
	wPart.Parent = inst:WaitForChild("WarnPart")
	table.insert(cInstances, wPart)
	local pulse = {
		ts:Create(wPart:WaitForChild("Squares"):WaitForChild("DangerOutline"), infoPulse, {
			Size = UDim2.new(1, 0, 1, 0)
		}), 
		ts:Create(wPart.Squares.DangerOutline.UIStroke, infoPulse, {
			Thickness = 0
		})
	}
	local done = {
		ts:Create(wPart.Squares:WaitForChild("PressOutline"), infoIn, {
			Size = UDim2.new(1, 0, 1, 0)
		}),
		ts:Create(wPart.Squares.PressOutline.UIStroke, infoIn, {
			Thickness = 0
		})
	}
	
	local expand = {
		ts:Create(wPart.Squares, infoIn, {
			Size = UDim2.fromScale(0.6, 0.6),
			Rotation = 45
		})
	}
	local contract = {
		ts:Create(wPart.Squares, infoIn, {
			Size = UDim2.fromScale(0.5, 0.5),
			Rotation = 0
		})
	}
	local dangerSound = frame.Sounds.Danger:Clone()
	dangerSound.Playing = false
	dangerSound.Parent = wPart
	
	for i, v in ipairs(wPart.Squares:GetChildren()) do
		if v:FindFirstChild("UIGradient") then
			table.insert(expand, ts:Create(v.UIGradient, infoIn, {Rotation = -45}))
			table.insert(contract, ts:Create(v.UIGradient, infoIn, {Rotation = 0}))
		end
	end
	done[1].Completed:Connect(function()
		if done[1].PlaybackState == Enum.PlaybackState.Completed then
			wPart.Squares.PressOutline.Visible = false
		end
	end)
	
	
	local lastState = pPart:GetAttribute("State")
	local toolType = nil
	
	local function stateChange()
		local state = pPart:GetAttribute("State")
		if not state then
			state = "Idle"
		end
		
		if pPart:GetAttribute("Target") ~= nil and pPart:GetAttribute("Target") ~= 0 and pPart:GetAttribute("Target") ~= plr.UserId then
			lastState = "Idle"
			state = "Idle" -- Shortcut for turning it all off
		end
		
		-- Danger pulse
		wPart.Squares.DangerOutline.Visible = (state == "Damaging")
		if state ~= "Damaging" then
			dangerSound:Stop()
			resetTweens(pulse)
			wPart.Squares.DangerOutline.UIStroke.Thickness = 4
			wPart.Squares.DangerOutline.Size = UDim2.new(2/3, 0, 2/3, 0)
		else
			dangerSound:Play()
			playGroup(pulse)
		end
		
		trackedOs[inst] = ((state ~= "Idle") and true or nil)
		inst.PrimaryPart.Prompt.Enabled = (state ~= "Idle")
		
		if lastState ~= "Idle" and state == "Idle" then
			wPart.Squares.PressOutline.Visible = true
			wPart.Squares.PressOutline.Size = UDim2.fromScale(2/3, 2/3)
			wPart.Squares.PressOutline.UIStroke.Thickness = 4
			if radarBlips[inst] then
				radarBlips[inst]:Destroy()
				radarBlips[inst] = nil
			end
			resetTweens(done)
			playGroup(done)
		end
		
		if lastState == "Idle" or lastState == nil then
			if runInfo and runInfo.Sections[runStats.Section].SeismicShift then
				-- Scrambled eggs
				toolType = toolTypes[math.random(1, #toolTypes)]
			else
				toolType = pPart:GetAttribute("Tool") or "Saw"
			end
			pPart.Prompt.KeyboardKeyCode = Enum.KeyCode:FromName(keybinds[toolType])
			wPart.Bind.Text = uis:GetStringForKeyCode(pPart.Prompt.KeyboardKeyCode, Enum.KeyCodeStringFormat.Abbreviated)
			-- Set images
			for i, v in ipairs(wPart.Squares:GetChildren()) do
				if v:IsA("ImageLabel") and images[pPart:GetAttribute("Tool")] then
					v.Image = images[pPart:GetAttribute("Tool")]
				end
			end
			
			-- Play cue
			if state ~= "Idle" and state ~= nil then
				if os.clock() - lastSoundCue >= 0.05 then
					playSound(frame.Sounds.NextPiece:FindFirstChild(pPart:GetAttribute("Tool")) or frame.Sounds.NextPiece.Hammer, pPart)
					lastSoundCue = os.clock()
				end
			end
		end
		
		lastState = state
		
		-- Warn/active times
		wPart.Squares.Activated.Visible = (state == "Activated")
		wPart.Squares.Warning.Visible = (state == "Warning")
		wPart.Squares.Damaging.Visible = (state == "Damaging")
	end
	
	local function promptChange(showing)
		for i, v in ipairs(wPart.Squares:GetDescendants()) do
			if v:IsA("TextLabel") then
				-- The ?, !, and !!
				v.Visible = (not showing)
			end
		end
		
		wPart.Bind.Visible = showing
		
		if showing then
			resetTweens(contract, true)
			resetTweens(expand, true)
			playSound(game.Workspace.Audio.Hazards.LockOn, pPart, {
				PlaybackSpeed = beepTones[toolType]
			})
			task.wait()
			playGroup(expand)
		else
			resetTweens(expand, true)
			resetTweens(contract, true)
			task.wait()
			playGroup(contract)
		end
	end
	
	table.insert(oConnections, pPart:WaitForChild("Prompt").PromptShown:Connect(function()
		promptChange(true)
	end))
	table.insert(oConnections, pPart:WaitForChild("Prompt").PromptHidden:Connect(function()
		promptChange(false)
	end))
	
	table.insert(oConnections, pPart:GetAttributeChangedSignal("State"):Connect(stateChange))
	table.insert(oConnections, pPart:WaitForChild("Prompt").Triggered:Connect(function()
		input(inst)
	end))

	stateChange()
end

function updateToFroms()
	if facility == nil or cInstances.FromInd == nil or cInstances.ToInd == nil then
		return -- nothin
	end
	
	facility:WaitForChild("Nodes"):WaitForChild("Container")
	
	cInstances.FromInd.Parent = facility.Nodes.Container:FindFirstChild(plr.ChainFrom.Value) or nil
	cInstances.ToInd.Parent = facility.Nodes.Container:FindFirstChild(plr.ChainTo.Value) or nil
	cInstances.FromInd.Enabled = (plr.ChainTo.Value ~= plr.ChainFrom.Value)
end

function updateFacility()
	local key = plr:WaitForChild("Facility").Value
	if key then -- ONLY override if facility hasn't been wiped
		facility = key
	end
	
	-- Remove stuff from ye olde facility
	for _, inst in ipairs(oConnections) do
		inst:Disconnect()
	end
	for _, inst in pairs(cInstances) do
		inst:Destroy()
	end
	for _, inst in pairs(radarBlips) do
		inst:Destroy()
	end
	
	-- Didn't catch this at first.
	table.clear(oConnections)
	table.clear(trackedOs)
	table.clear(cInstances)
	table.clear(radarBlips)
	
	if not facility then
		return
	end
	
	-- Create new indicators
	local fromInd = uiBank.PosIndicator:Clone()
	fromInd.Outline.UIStroke.Color = Color3.new(0, 1, 1)
	fromInd.TextLabel.TextColor3 = Color3.new(0, 1, 1)
	fromInd.TextLabel.Text = "PREV"
	local toInd = uiBank.PosIndicator:Clone()
	toInd.TextLabel.Text = "NEXT"
	
	-- Tweens
	ts:Create(toInd.Outline, infoPulse, {Size = UDim2.fromScale(1, 1)}):Play()
	
	cInstances["FromInd"] = fromInd
	cInstances["ToInd"] = toInd
	
	updateToFroms()
	
	for _, obst in pairs(facility.Obstacles:GetDescendants()) do
		trackObstacle(obst, key)
	end
	table.insert(oConnections, facility.Obstacles.DescendantAdded:Connect(function(obst)
		trackObstacle(obst, key)
	end))
end

-- Initial tracking
updateFacility()
plr:WaitForChild("Facility"):GetPropertyChangedSignal("Value"):Connect(updateFacility)
plr:WaitForChild("ChainFrom"):GetPropertyChangedSignal("Value"):Connect(updateToFroms)
plr:WaitForChild("ChainTo"):GetPropertyChangedSignal("Value"):Connect(updateToFroms)

function tickUpdate(dt)
	if not plr:FindFirstChild("InRun") or plr.InRun.Value == false or runStats == nil or runStats.Stats == nil then
		frame.Alarms.Abnormal:Stop()
		frame.Alarms.High:Stop()
		frame.Alarms.Critical:Stop()
		frame.Vignettes.Integrity.ImageTransparency = 1
		
		frame.Grading.Splits.TimeLeft.Visible = false
		return -- Not in a run
	end

	-- Recalculate total time
	local gst = game.Workspace:GetServerTimeNow()
	local tempSum = 0
	for i, v in ipairs(reconstructedTiming) do
		tempSum += v.Banked
		if v.Running and runStats.Stats[i].Intervals then
			tempSum += (gst - runStats.Stats[i].Intervals[#runStats.Stats[i].Intervals][1])
			v.Total = v.Banked + (gst - runStats.Stats[i].Intervals[#runStats.Stats[i].Intervals][1])
		else
			v.Total = v.Banked
		end
	end
	reconstructedTime = tempSum

	-- Recheck GUIs
	for name, list in pairs(cached) do
		for gui, _ in pairs(list) do
			updateBinds[name](gui)
		end
	end
	
	-- Integrity alarms
	frame.Alarms.Abnormal.Playing = (runStats.Alive ~= false) and (runStats.Integrity < 50)
	frame.Alarms.High.Playing = (runStats.Alive ~= false) and (runStats.Integrity < 25)
	frame.Alarms.Critical.Playing = (runStats.Alive ~= false) and (runStats.Integrity < 10)
	frame.Vignettes.Integrity.ImageTransparency = math.clamp(runStats.Integrity/50 - 0.1, 0, 1)
	
	-- Tracking obstacles
	for inst, _ in pairs(trackedOs) do
		local tPercent = -1 -- Default to no change
		local state = inst.PrimaryPart:GetAttribute("State")
		if state == "Warning" then
			tPercent = (inst.PrimaryPart:GetAttribute("ActiveTime") - gst)
				/(inst.PrimaryPart:GetAttribute("ActiveTime") - inst.PrimaryPart:GetAttribute("StartTime"))
			tPercent = math.clamp(1 - tPercent, 0, 1)
		elseif state == "Activated" then
			if inst.PrimaryPart:GetAttribute("DamageTime") then
				tPercent = (inst.PrimaryPart:GetAttribute("DamageTime") - gst)
					/(inst.PrimaryPart:GetAttribute("DamageTime") - inst.PrimaryPart:GetAttribute("ActiveTime"))
			else
				tPercent = 1
			end
			
			tPercent = math.clamp(1 - tPercent, 0, 1)
		end
		
		if tPercent >= 0 then
			local progress = inst.WarnPart.Indicator.Squares[inst.PrimaryPart:GetAttribute("State")]
			local cosSign = math.sign(math.cos(math.rad(progress.UIGradient.Rotation)))
			local sinSign = math.sign(math.sin(math.rad(progress.UIGradient.Rotation)))
			
			progress.UIGradient.Offset = Vector2.new(
				(-0.5 + tPercent) * cosSign,
				(-0.5 + tPercent) * sinSign
			)
			--[[
			Let's break this down. The UIGradient X/Y moves along the axis of the square
			When the tween for square & ui gradient both play
			the UI Gradient's direction then is along the X/Y we know.
			Offset is measured in side lengths of the square.
			Let theta be the angle of the square
			
			Imagine the square rotated. You want to travel from 1 corner to the opposite one.
			The distance you has to go is, in the square's coordinate system,
			exactly 1 unit across and 1 unit up.
			So from the center, the coordinates of the corners-
			relative to the square- are (-0.5, -0.5) and (0.5, 0.5).
			
			BUT, going from "bottom left" to "top right" isn't always going from
			cartesian left to cartesian right! So we determine which 2 corners
			to ACTUALLY move from using sin and cos.
			]]
		end
		
		-- Now we set the radars.
		local pos, onScreen = camera:WorldToViewportPoint(inst.PrimaryPart.Position)
		pos -= vector.create(
			camera.ViewportSize.X / 2,
			camera.ViewportSize.Y / 2,
			0
		)
		if pos.Z < 0 then
			pos *= -1
		end
		
		if onScreen == false and radarBlips[inst] == nil then
			radarBlips[inst] = script.Hazard:Clone()
			radarBlips[inst].Parent = radar
		elseif onScreen and radarBlips[inst] then
			radarBlips[inst]:Destroy()
			radarBlips[inst] = nil
		end
		
		if radarBlips[inst] then
			-- Depth is minimum at 50 studs away, max at 300 studs away
			local depth = math.clamp((pos.Z - 50)/500 + 0.5, 0, 1)
			-- By basic trig, set orientation.
			radarBlips[inst].Rotation = 90 + math.deg(math.atan2(pos.Y, pos.X))
			radarBlips[inst].Size = UDim2.new(0, depth * 100, depth, 0)
			radarBlips[inst].Dot.BackgroundColor3 = (state == "Warning") and Color3.new(1, 1, 0)
				or (state == "Activated") and Color3.new(1, 0.5, 0)
				or Color3.new(1, 0, 0)
			radarBlips[inst].Dot.UIShadow.Color = radarBlips[inst].Dot.BackgroundColor3
		end
	end
	
	-- Set intensity info
	local degree = runStats.IntensityInfo and runStats.IntensityInfo.Degree or 1
	degree = degrees[degree] -- chai tea
	frame.Intensity.BackgroundColor3 = degree.Color
	frame.Intensity.Warning.Title.Text = degree.Name
	frame.Intensity.Warning.Value.Text = util.format_int(runStats.Intensity or 0, 2)
	frame.Intensity.Background.Text = degree.Symbol
	
	for i, v in ipairs(frame.Intensity:GetDescendants()) do
		if v:IsA("TextLabel") then
			v.TextColor3 = degree.Color
			v.TextStrokeColor3 = degree.Accent
		end
	end
end
game:GetService("RunService").Heartbeat:Connect(tickUpdate)

playGroup(tweens.UI.Out)
plr:WaitForChild("InRun").Changed:Connect(function()
	if plr.InRun.Value == false then
		playGroup(tweens.UI.Out)
		popups.Credits.Visible = false
	end
end)

game.Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = game.Workspace.CurrentCamera
end)

script.TweenIn.Event:Connect(function()
	playGroup(tweens.UI.In)
end)
script.TweenOut.Event:Connect(function()
	playGroup(tweens.UI.Out)
end)