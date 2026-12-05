local module = {}

local folder = game.Workspace:WaitForChild("EPanels")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local cStats = ServerStorage.CoreStats
local dStats = ReplicatedStorage.DisasterValues
local players = game:GetService("Players")
local ts = game:GetService("TweenService")
local tInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local cValues = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()
local trackers = require(game:GetService("ServerScriptService"):WaitForChild("PerformanceTrackers"):WaitForChild("Scorer"))
local logs = nil
task.spawn(function()
	require(script.Parent.Reactor.Logs)
end)

local panels = {}

-- Questions database
local questions = {
	{
		Text = "Two trains, train A and train B, depart from Station A and Station B respectively. Both stations are 120 miles apart. If Train A is traveling at 25mph and Train B is traveling at 20mph, how many hours will it take for the two trains to meet?",
		Answers = {"3", "2.5", "7/3", "8/3", "2"},
		Correct = "8/3",
		Source = "\"Stonewall\" Stellehuban113"
	},
	{
		Text = "A right triangle has two non-hypotenuse sides of length 3 and √10. What is the length of the hypotenuse?",
		Answers = {"√21", "21", "√19", "√109"},
		Correct = "√19",
		Source = "MyonSlash"
	},
	{
		Text = "An <i>Elite: Dangerous</i> player is scooping fuel from a star that is 2Mm away. According to Newton's Law Of Heating, how much faster does the ship heat up than if it were 1Mm away?",
		Answers = {"(√2)x", "4x", "1.5x", "2x", "0.5x"},
		Correct = "0.5x",
		Source = "BrianXPlayz"
	},
	{
		Text = "After seeing 0 donations again in her donation box, Reimu slams her gohei at a 1.5kg brick. If the gohei weighs 0.5kg and is travelling at 20m/s, slowing to 5m/s upon impact, how fast will the brick be launched? Assume no other collisions.",
		Answers = {"5m/s", "7.5m/s", "10m/s", "2.5m/s", "15m/s"},
		Correct = "5m/s",
		Source = "Stelle"
	},
	{
		Text = "If a BCI employee jumps through the Fuel Cell Labs/Liquid Tanks shortcut with an initial Y velocity of 0m/s, and g = 9.8m/s, how fast are they falling after 3 seconds? Assume freefall.",
		Answers = {"29.4m/s", "21m/s", "9.8m/s", "19.6m/s", "29.0m/s"},
		Correct = "29.4m/s",
		Source = "Brian Xu"
	},
	{
		Text = "If a developer made their models with <b>0.015 studs grid snap</b>, which side length (studs) cube can they spawn that, when made, can be made to a 1x1x1 cube with ONLY the Scale tool, without changing grid snap?",
		Answers = {"0.998", "1.320", "1.145", "1.15", "0.885"},
		Correct = "1.15",
		Source = "Bob"
	},
	{
		Text = "Since the reactor's dying, why not do a reactor-related problem? If the reactor temperature is 4,500 degrees, then increases to 4,509 degrees in 3 seconds, assuming a quadratic regression, what is the second derivative of the function representing the temperature?",
		Answers = {"2", "3", "1.5", "2.2"},
		Correct = "2",
		Source = "Frank"
	},
	{
		Text = "An <i>Elite: Dangerous</i> player is travelling at 1.5c directly towards a star system 150Ls away. However, every 30 seconds they travel at this speed, another player interdicts the player- slowing them to a stop for 15 seconds. 30 seconds after the first player flies again, the next interdiction occurs, and so on. How long is the journey for the first player?",
		Answers = {"130s", "145s", "115s", "160s"},
		Correct = "145s",
		Source = "Steve"
	},
	{
		Text = "An engineer accidentally unfixes a 20kg power laser panel, dropping it from 15 meters directly to the ground. How much kinetic energy does it have at impact? Assume g = 10m/s, no air resistance, no friction, etc.",
		Answers = {"300J", "200J", "225J", "200W", "300W"},
		Correct = "300J",
		Source = "Stelle"
	},
	{
		Text = "5 people shake hands with each other such that each person shakes hands with every other person exactly once. How many handshakes occur?",
		Answers = {"10", "15", "20", "14", "30"},
		Correct = "10",
		Source = "Stelle"
	},
	{
		Text = "Which of these statements is NOT equal to 1?",
		Answers = {"1(1)", "1¹", "1/1", "√1", "∫1 dx"},
		Correct = "∫1 dx",
		Source = "Stelle"
	},
}

local activations = {}
local activeQuestions = {}

-- Helper functions
function updateCounts()
	local count = 0
	local display = nil
	local list = nil
	for name, val in pairs(activations) do
		if dStats.Panels:FindFirstChild(name) then
			dStats.Panels:FindFirstChild(name).Value = #val
			-- basically just a count of whoever activated lol
			if dStats.Panels[name].Value >= dStats.ActivationThreshold.Value then
				count += 1
			end
			-- update la lists
			display = folder[name].Panel.BillboardGui.UsersPressed
			list = {}
			for i, v in ipairs(display:GetChildren()) do -- Get all CURRENT elements
				if v.ClassName == "ImageLabel" and v.Visible == true and v.ImageTransparency == 0 then
					table.insert(list, v.Name)
				end
			end
			for i = 1, #val do -- Add all NON existent things
				if table.find(list, val[i].Name) then
					table.remove(list, table.find(list, val[i].Name))
				else -- Create a new item
					local clone = Instance.new("ImageLabel")
					clone.BackgroundTransparency = 1
					clone.ImageTransparency = 0
					clone.Size = UDim2.new(1, 0, 1, 0)
					clone.SizeConstraint = Enum.SizeConstraint.RelativeYY
					clone.Name = val[i].Name
					clone.Image = players:GetUserThumbnailAsync(val[i].UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
					if display:FindFirstChild(val[i].Name) then -- Get rid of ping copy
						display:FindFirstChild(val[i].Name):Destroy()
					end
					clone.Parent = display
					tweenImage(clone)
				end
			end
			for i = 1, #list do -- Remove dupes
				display:FindFirstChild(list[i]):Destroy()
			end
		end
	end
	dStats.PanelsActive.Value = count
end

function pingPanel(plr, name)
	if folder:FindFirstChild(name) == nil then
		return nil
	end
	local display = folder[name].Panel.BillboardGui.UsersPressed
	if display:FindFirstChild(plr.Name) then -- No dupes
		return nil
	end
	
	-- add sfx here
	local clone = Instance.new("ImageLabel")
	clone.BackgroundTransparency = 1
	clone.ImageTransparency = 0.5
	clone.ImageColor3 = Color3.new(0, 1, 1)
	clone.Size = UDim2.new(1, 0, 1, 0)
	clone.SizeConstraint = Enum.SizeConstraint.RelativeYY
	clone.Name = plr.Name
	clone.Image = players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
	if display:FindFirstChild(plr.Name) then -- Get rid of ping copy
		display:FindFirstChild(plr.Name):Destroy()
	end
	clone.Parent = display
	ReplicatedStorage.Events.Disasters.PingPanel:FireAllClients()
	tweenImage(clone)
end
ReplicatedStorage.Events.Disasters.PingPanel.OnServerEvent:Connect(pingPanel)

function shuffleQuestion(panel)
	if folder:FindFirstChild(panel) == nil then
		return nil
	end
	
	-- Shuffles out the question to a random one
	local count = 0
	local rand = math.random(1, #questions)
	repeat
		rand = math.random(1, #questions)
		count += 1
	until rand ~= activeQuestions[panel] or count > 4 -- Timeout protection
	activeQuestions[panel] = rand
	-- Replace text
	folder:FindFirstChild(panel).Panel.SurfaceGui.Challenge.Question.Text = questions[activeQuestions[panel]]["Text"]
	folder:FindFirstChild(panel).Panel.SurfaceGui.Challenge.Source.Text = "Source: "..questions[activeQuestions[panel]]["Source"]
	ReplicatedStorage.Events.Disasters.PanelShuffled:FireAllClients(panel)
end

function verifyPanel(plr, name, answer, override)
	-- Override is whether the alt option was used
	if type(override) ~= "boolean" then
		override = false
	end
	-- Check if the player is alive
	if plr.Character == nil or plr.Character.PrimaryPart == nil then
		return nil
	end
	-- Check if the panel is fake
	if activations[name] == nil then
		return nil
	end
	-- Check if the player already activated the panel
	if table.find(activations[name], plr) then
		return nil
	end
	-- Check if the panel is even active lol
	if activeQuestions[name] <= 0 then
		return nil
	end
	-- Check if the player is in range
	if override == false and (plr.Character.PrimaryPart.Position - folder:FindFirstChild(name).Panel.Position).Magnitude > 50 then
		return nil
	end
	
	local display = folder:FindFirstChild(name).Panel.SurfaceGui.Challenge
	-- ACTUAL checks now
	if override == true or answer == questions[activeQuestions[name]]["Correct"] then
		table.insert(activations[name], plr)
		ReplicatedStorage.Events.Disasters.PanelActivated:FireAllClients(plr)
		trackers:CreditPanel(plr)
		-- Award SP
		if override == false and (plr.Character:FindFirstChild("CharacterHandler") and plr.Character.CharacterHandler:FindFirstChild("SPManager")) then
			plr.Character.CharacterHandler.SPManager.AddSP:Fire(100)
			plr.Character.CharacterHandler.SPManager.Popup:Fire("<b>+ Panel Activation (Math)!</b>", Color3.new(0, 1, 1))
		end
		if logs then
			logs.MakeEntry("Panel ID "..name.." activated by "..plr.Name.."! "..string.format("(%i/%i to count)", #activations[name], dStats.ActivationThreshold.Value), Color3.new(0, 1, 0))
		end
		
		-- SFX & VFX
		folder:FindFirstChild(name).Panel.Activated:Play()
		if override then
			display.Activation.TextColor3 = Color3.new(1, 1, 0)
			display.Activation.Text = "ok buddy ("
				..tostring(#activations[name]).."/"..tostring(dStats.ActivationThreshold.Value)..")"
		else
			display.Activation.TextColor3 = Color3.new(0, 1, 0)
			display.Activation.Text = "Correct! ("
				..tostring(#activations[name]).."/"..tostring(dStats.ActivationThreshold.Value)..")"
		end
		display.Activation.Size = UDim2.new(0.65, 0, 0.15, 0)
		local tNorm = ts:Create(display.Activation, tInfo, {Size = UDim2.new(0.55, -10, 0.1, 0)})
		tNorm:Play()
		updateCounts()
		tNorm.Completed:Wait()
		tNorm:Destroy()
	elseif override == false then -- Incorrect answer
		-- SFX & VFX
		folder:FindFirstChild(name).Panel.Wrong:Play()
		display.Activation.TextColor3 = Color3.new(0.3, 0, 0)
		display.Activation.Text = "WRONG ("
			..tostring(#activations[name]).."/"..tostring(dStats.ActivationThreshold.Value)..")"
		local clone = ServerStorage.GameItems.Flashbang:Clone()
		clone:PivotTo(CFrame.new(display.Parent.Parent.CFrame * Vector3.new(0, 0, -1)))
		clone.Parent = game.Workspace
		clone.ExplodeHandler.Enabled = true
		display.Incorrect.Visible = true
		task.wait(1.242)
		display.Incorrect.Visible = false
	end
	
	if override == false then
		shuffleQuestion(name)
	end
end
ReplicatedStorage.Events.Disasters.ActivatePanel.OnServerEvent:Connect(verifyPanel)

function playerAdded(plr) -- Wait until the player is ACTIVE.
	while true do -- First, wait until they're busy
		if plr.Character then
			if plr.Character:WaitForChild("CharacterState").Value == "Busy" then
				break
			end
		end
		task.wait()
	end
	while true do -- then until they're active
		if plr.Character then
			if plr.Character:WaitForChild("CharacterState").Value ~= "Busy" then
				break
			end
		end
		task.wait()
	end
	for i = 1, #panels do
		ReplicatedStorage.Events.Disasters.PanelShuffled:FireClient(plr, panels[i])
	end
	updateCounts()
end
function playerRemoved(plr) -- Player activations are removed on leave.
	for i, tables in pairs(activations) do
		local count = table.find(tables, plr)
		if count then
			table.remove(tables, count)
		end
		activations[i] = tables
	end
	updateCounts()
end
players.PlayerRemoving:Connect(playerRemoved)
players.PlayerAdded:Connect(playerAdded)

function tweenImage(image)
	if typeof(image) ~= "Instance" then
		return nil
	end
	if image.ClassName == "ImageLabel" then
		local clone = image:Clone()
		clone.Size = UDim2.new(1, 0, 1, 0)
		clone.Position = UDim2.new(0.5, 0, 0.5, 0)
		clone.AnchorPoint = Vector2.new(0.5, 0.5)
		clone.Name = "Impact"
		clone.ZIndex = 0
		clone.Parent = image
		-- Tween
		local tween = ts:Create(clone, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(1.5, 0, 1.5, 0)})
		local tTransparent = ts:Create(clone, TweenInfo.new(0.6, Enum.EasingStyle.Linear), {ImageTransparency = 1})
		tween:Play()
		tTransparent:Play()
		task.spawn(function()
			tTransparent.Completed:Wait()
			tween:Destroy()
			tTransparent:Destroy()
			clone:Destroy()
		end)
	end
end

-- Module functions
function module:Activate()
	local display = nil
	for i = 1, #panels do
		display = panels[i]:FindFirstChild("Panel")
		if display == nil then
			continue
		end
		-- Stuff
		if display:FindFirstChild("SurfaceGui") then
			display.SurfaceGui.Challenge.Visible = true
			display.SurfaceGui.Challenge.Activation.Text = "No activations yet"
			display.SurfaceGui.Challenge.Activation.TextColor3 = Color3.new(1, 1, 1)
			shuffleQuestion(panels[i].Name)
		end
		if display.Parent:FindFirstChild("AltBag") then
			display = display.Parent.AltBag
			display.Screen.SurfaceGui.Challenge.Visible = true
			display.DamageCounter.Enabled = true
		end
	end
	updateCounts()
end

function module:Deactivate(final)
	if type(final) ~= "boolean" then
		final = false
	end
	
	local display = nil
	for i = 1, #panels do
		-- Reset
		activeQuestions[panels[i].Name] = 0
		
		display = panels[i]:FindFirstChild("Panel")
		if display == nil then
			continue
		end
		-- Stuff
		if display:FindFirstChild("SurfaceGui") then
			display.SurfaceGui.Challenge.Visible = false
			display.SurfaceGui.Final.Visible = final
		end
		if display.Parent:FindFirstChild("AltBag") then
			display = display.Parent.AltBag
			display.Screen.SurfaceGui.Challenge.Visible = false
			display.Screen.SurfaceGui.Final.Visible = final
			display.DamageCounter.Enabled = false
		end
	end
	updateCounts()
end

function module:AltVerify(owner, panel)
	verifyPanel(owner, panel, nil, true)
end

function module:ToggleMarkers(state)
	if type(state) ~= "boolean" then
		state = true
	end
	
	local display = nil
	for i = 1, #panels do
		display = panels[i]:FindFirstChild("Panel")
		if display == nil then
			continue
		end
		-- Stuff
		if display:FindFirstChild("BillboardGui") then
			display.BillboardGui.Enabled = state
		end
	end
end

function module:Reset() -- Reset activations
	for i = 1, #panels do
		-- Reset
		activations[panels[i].Name] = {}
	end
	updateCounts()
end

function module:GetActivations(name)
	if activations[name] == nil then
		return activations
	else
		return activations[name]
	end
end

function module:GetQuestion(name)
	if activeQuestions[name] == nil or activeQuestions[name] <= 0 then
		return nil
	else
		return questions[activeQuestions[name]]
	end
end

for i, child in ipairs(folder:GetChildren()) do
	if child.ClassName == "Model" then
		table.insert(panels, child)
		activeQuestions[child.Name] = 0
		activations[child.Name] = {}
	end
end
folder.ChildAdded:Connect(function(child)
	if child.ClassName == "Model" then
		table.insert(panels, child)
		activeQuestions[child.Name] = 0
		activations[child.Name] = {}
	end
end)

return module