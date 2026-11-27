local cutscenesFolder = game:GetService("ReplicatedStorage"):WaitForChild("CutsceneManagement")
local events = game:GetService("ReplicatedStorage"):WaitForChild("Events")

local plr = game:GetService("Players").LocalPlayer
local cc = game.Workspace.CurrentCamera

cc.FieldOfView = 70

local current = nil
local dead = false

function loadCutscene(cutscene, ...)
	local cscript = cutscenesFolder.Cutscenes:FindFirstChild(cutscene)
	if cscript ~= nil then
		local init = os.clock()
		
		local flags = {
			Busy = (cscript:FindFirstChild("IgnoreBusy") and cscript.IgnoreBusy.Value == true),
			Combative = (cscript:GetAttribute("Combative") == true),
			Alive = (cscript:GetAttribute("CleanOnDeath") == true)
		}
		if current and current.Parent == script.Parent.Scripts then
			-- Priority check
			if current.Priority.Value >= cscript.Priority.Value then
				print("Cutscene "..cscript.Name.." queued")
				repeat -- Wait until available
					if flags["Alive"] and dead then
						return nil -- Self-explanatory
					end
					task.wait()
				until current == nil or current.Parent ~= script.Parent.Scripts
			end
		end
		
		local success = false
		while os.clock() - init <= cscript.MaxDesync.Value do
			if flags["Alive"] and dead then
				return nil -- Self-explanatory
			end
			if flags["Busy"] and plr.Character and plr.Character:FindFirstChild("CharacterState") then
				if plr.Character.CharacterState.Value ~= "Busy" then
					success = true
					break -- Done!
				end
			else
				success = true
				break
			end
			task.wait()
		end
		if not success then
			return nil
		end
		
		if current and current.Parent == script.Parent.Scripts then
			-- A priority cancel took place
			print("Cutscene "..current.Name.." cancelled")
			if current:FindFirstChild("Cleanup") then
				current.Cleanup:Fire()
			else
				--[[
				Lazy solution for now.
				The other cutscene should override it anyway
				We do need to have a folder client side for
				cutscene items like actors, props, etc that
				we can instantly clear if need be.
				Tweens get stopped by the script being destroyed
				but not those Instances...
				]]
				current:Destroy()
			end
		end
		
		local clone = cscript:Clone()
		clone.Parent = script.Parent.Scripts
		clone.Enabled = true
		current = clone
		if clone:FindFirstChild("SetParams") then -- Add arguments
			if clone:FindFirstChild("Initialized") then
				repeat
					task.wait()
				until clone.Initialized.Value == true
			end
			clone.SetParams:Fire(...)
		end
	end
end

cutscenesFolder:WaitForChild("StartCutscene").OnClientEvent:Connect(loadCutscene)
cutscenesFolder:WaitForChild("StartCutsceneClient").Event:Connect(loadCutscene)

-- Dynamic Intro handling
local ts = game:GetService("TweenService")
local introFrame = script.Parent:WaitForChild("DynamicIntro")
local tInfo = TweenInfo.new(0.3)
local inTweens = {
	ts:Create(introFrame:WaitForChild("BottomGlow"), tInfo, {BackgroundTransparency = 0.5}),
	ts:Create(introFrame:WaitForChild("TopGlow"), tInfo, {BackgroundTransparency = 0.5}),
	ts:Create(introFrame:WaitForChild("Titles"), tInfo, {Size = UDim2.fromOffset(1500, 400)}),
	ts:Create(introFrame:WaitForChild("Logo"), tInfo, {ImageTransparency = 0.5, Size = UDim2.fromOffset(600, 600)}),
}
local outTweens = {
	ts:Create(introFrame:WaitForChild("Titles"), tInfo, {Size = UDim2.new(0, 2000, 0, 800)}),
	ts:Create(introFrame:WaitForChild("TopGlow"), tInfo, {BackgroundTransparency = 1}),
	ts:Create(introFrame:WaitForChild("BottomGlow"), tInfo, {BackgroundTransparency = 1}),
	ts:Create(introFrame:WaitForChild("Logo"), tInfo, {ImageTransparency = 1, Size = UDim2.fromOffset(1000, 1000)}),
}

local introOngoing = false
function dynamicIntro(name, titles, duration, image)
	if introOngoing == true then
		return nil
	end
	if type(name) ~= "string" then
		name = tostring(name)
		if name == nil then
			return nil
		end
	end
	if type(titles) ~= "table" then
		titles = {}
	end
	if type(duration) ~= "number" or duration < 0.6 then
		duration = 5
	end
	if type(image) ~= "string" then
		image = "rbxassetid://75858660425691"
	end

	-- Reset values
	introOngoing = true
	introFrame.Visible = false
	local tempTweens = {}
	introFrame.Titles.BossName.Text = name
	table.insert(tempTweens, ts:Create(introFrame.Titles.BossName, tInfo, {TextTransparency = 0}))
	table.insert(tempTweens, ts:Create(introFrame.Titles.BossName.UIStroke, tInfo, {Transparency = 0}))
	-- Remove existing titles
	for i, title in ipairs(introFrame.Titles:GetChildren()) do
		if title.Name ~= "BossName" and title.ClassName == "TextLabel" then
			title:Destroy() -- Remove existing titles
		end
	end

	for i = 1, #titles do
		local clone = script.TitleLine:Clone()
		clone.Text = titles[i]
		clone.Parent = introFrame.Titles
		table.insert(tempTweens, ts:Create(clone, tInfo, {TextTransparency = 0}))
		table.insert(tempTweens, ts:Create(clone.UIStroke, tInfo, {Transparency = 0}))
	end

	-- Tween IN
	introFrame.Visible = true
	for i = 1, #inTweens do
		inTweens[i]:Play()
	end
	for i = 1, #tempTweens do
		task.spawn(function()
			tempTweens[i]:Play()
			tempTweens[i].Completed:Wait()
			tempTweens[i]:Destroy()
		end)
	end

	task.spawn(function() -- Other effects
		task.wait(0.3)
		local temp = introFrame.Logo:Clone()
		local exTween = ts:Create(temp, tInfo, {Size = UDim2.fromOffset(1000, 1000), ImageTransparency = 1})
		temp.ZIndex = 1
		temp.Parent = introFrame
		exTween:Play()
		exTween.Completed:Wait()
		exTween:Destroy()
		temp:Destroy()
	end)

	task.wait(duration)

	for i, title in ipairs(introFrame.Titles:GetChildren()) do
		if title.ClassName ~= "TextLabel" then
			continue -- Not tweenable
		end
		table.insert(tempTweens, ts:Create(title, tInfo, {TextTransparency = 1}))
		table.insert(tempTweens, ts:Create(title.UIStroke, tInfo, {Transparency = 1}))
	end

	-- Tween OUT
	for i = 1, #outTweens do
		outTweens[i]:Play()
	end
	for i = 1, #tempTweens do
		task.spawn(function()
			tempTweens[i]:Play()
			tempTweens[i].Completed:Wait()
			tempTweens[i]:Destroy()
		end)
	end
	task.wait(0.3)
	introFrame.Visible = false
	introOngoing = false
end
events:WaitForChild("DynamicIntroLocal").Event:Connect(dynamicIntro)
events:WaitForChild("DynamicIntro").OnClientEvent:Connect(dynamicIntro)

function onDeath()
	-- Cleanup any cutscenes marked as cleaning up on death
	dead = true
	for _, obj in ipairs(script.Parent.Scripts:GetChildren()) do
		if obj:GetAttribute("CleanOnDeath") == true and obj:FindFirstChild("Cleanup") then
			obj.Cleanup:Fire()
		end
	end
end

local char = plr.Character
if char then
	char:WaitForChild("Humanoid").Died:Once(onDeath)
end
plr.CharacterAdded:Connect(function(c)
	dead = false
	char = c
	char:WaitForChild("Humanoid").Died:Once(onDeath)
end)