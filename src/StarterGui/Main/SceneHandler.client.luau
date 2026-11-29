local rStorage = game:GetService("ReplicatedStorage")
local events = rStorage:WaitForChild("Events")
local ts = game:GetService("TweenService")

local plr = game:GetService("Players").LocalPlayer
local facility = game.Workspace:WaitForChild("Facilities"):WaitForChild(plr.Name)

local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoLine = TweenInfo.new(0.5)

local popups = script.Parent:WaitForChild("Popups")
local tweens = {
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
	}
}
function playGroup(group)
	for i, v in pairs(group) do
		v:Play()
	end
end

-- instead of cutscene handler, everything is inline
function ready(startTime)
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
	
	-- do stuff
	playGroup(tweens.Ready.Phase1)
	for i = 1, 3 do
		popups.Start.ModeDescription["Text"..i].Visible = true
		task.wait(0.3)
	end
	task.wait(0.6)
	playGroup(tweens.Ready.Phase2)
	repeat
		task.wait()
	until game.Workspace:GetServerTimeNow() >= startTime - 0.5
	playGroup(tweens.Ready.Phase3)
end

const binds = {
	ReadyGo = ready
}

function startScene(name, ...)
	if binds[name] then
		task.spawn(binds[name], ...)
	end
end

events:WaitForChild("Gamemodes"):WaitForChild("Scene").OnClientEvent:Connect(startScene)