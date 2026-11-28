--[[
	
	> Lighting System.
	Very Advanced. Do not touch unless you know what you are doing.
	Made by FusionX
	
--]]

Audio = game.Workspace:FindFirstChild("Audio")
Tween = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

lightList = {}
math.randomseed(tick())

local FlashCheckDebounce = false

for i, c in pairs(workspace.Systems.Lights:GetChildren()) do
	if c.Name == "Light" and c:IsA("Model") then
		for i, cc in pairs(c:GetChildren()) do
			if cc.Name == 'Bulb' then
				table.insert(lightList,cc)
			end
		end
	elseif c.Name == 'Light' and c:IsA('BasePart') then
		table.insert(lightList,c)
	end
end
game.Workspace.Systems.Lights.ChildAdded:Connect(function(c)
	if c.Name == "Light" and c:IsA("Model") then
		for i, cc in pairs(c:GetChildren()) do
			if cc.Name == 'Bulb' then
				table.insert(lightList,cc)
			end
		end
	elseif c.Name == 'Light' and c:IsA('BasePart') then
		table.insert(lightList,c)
	end
end)
-- Bind the tag
for i, c in pairs(CollectionService:GetTagged("Light")) do
	if c.Name == "Light" and c:IsA("Model") then
		for i, cc in pairs(c:GetChildren()) do
			if cc.Name == 'Bulb' then
				table.insert(lightList,cc)
			end
		end
	elseif c.Name == 'Light' and c:IsA('BasePart') then
		table.insert(lightList,c)
	end
end
game:GetService("CollectionService"):GetInstanceAddedSignal("Light"):Connect(function(c)
	if c.Name == "Light" and c:IsA("Model") then
		for i, cc in pairs(c:GetChildren()) do
			if cc.Name == 'Bulb' then
				table.insert(lightList,cc)
			end
		end
	elseif c.Name == 'Light' and c:IsA('BasePart') then
		table.insert(lightList,c)
	end
end)

local module = {}

function module.RestoreLights(color:Color3, instant)
	if color == nil then
		color = Color3.new(1, 1, 1)
	end
	Audio.Sounds.power_on:Play()
	for i, l in pairs(lightList) do
		if l.Parent == nil then
			continue
		end
		
		task.spawn(function()
			l.Material = "SmoothPlastic"
			local ll = l.Parent.Base:FindFirstChildWhichIsA("Light")
			if ll == nil then
				return nil
			end
			if not instant then
				ll.Enabled = false
				l.Color = color
				l.Parent.Base.SurfaceLight.Color = color
				task.wait(math.random(35,40)/100)
				for i=1, math.random(1,3) do
					ll.Enabled = false
					l.Material = "SmoothPlastic"
					l.Parent.Base.Switch:play()
					task.wait(0.2)
				end
			end
			ll.Enabled = true
			l.Material = "Neon"
		end)
	end
end

function module.KillLights(instant)
	Audio.Sounds.power_off:Play()
	for i, l in pairs(lightList) do
		if l.Parent == nil then
			continue
		end
		
		task.spawn(function()
			l.Material = "Neon"
			l.Color = Color3.new(0, 0, 0)
			local ll = l.Parent.Base:FindFirstChildWhichIsA("Light")
			if ll == nil then
				return nil
			end
			if not instant then
				ll.Enabled = true
				task.wait(math.random(35,40)/100)
				for i=1, math.random(1,3) do
					ll.Enabled = true
					l.Material = "Neon"
					l.Parent.Base.Switch:play()
					task.wait(0.2)
				end
			end
			ll.Enabled = false
			l.Material = "SmoothPlastic"
		end)
	end
end

function module.MainLaserMode(Color34:Color3)
	FlashCheckDebounce = false
	for i,v in pairs(game.Workspace.MLTop.Lights:GetDescendants()) do
		if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
			Tween:Create(v, TweenInfo.new(1), {Color=Color34}):Play()
		end
	end
	for i,v in pairs(game.Workspace.MLBottom.Lights:GetDescendants()) do
		if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
			Tween:Create(v, TweenInfo.new(1), {Color=Color34}):Play()
		end
	end
end

function module.FlashLaserMode(Color34:Color3)
	FlashCheckDebounce = true
	task.spawn(function() -- To, you know, NOT DESYNC WHY WAS THIS A GOOD IDEA
		repeat 
			for i,v in pairs(game.Workspace.MLTop.Lights:GetDescendants()) do
				if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
					Tween:Create(v, TweenInfo.new(.5), {Color=Color34}):Play()
				end
			end
			for i,v in pairs(game.Workspace.MLBottom.Lights:GetDescendants()) do
				if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
					Tween:Create(v, TweenInfo.new(.5), {Color=Color34}):Play()
				end
			end
			task.wait(.75)
			for i,v in pairs(game.Workspace.MLTop.Lights:GetDescendants()) do
				if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
					Tween:Create(v, TweenInfo.new(.5), {Color=Color3.new(0, 0, 0)}):Play()
				end
			end
			for i,v in pairs(game.Workspace.MLBottom.Lights:GetDescendants()) do
				if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
					Tween:Create(v, TweenInfo.new(.5), {Color=Color3.new(0, 0, 0)}):Play()
				end
			end
			task.wait(.75)
		until FlashCheckDebounce == false
		-- Reset to black
		for i,v in pairs(game.Workspace.MLTop.Lights:GetDescendants()) do
			if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
				Tween:Create(v, TweenInfo.new(.5), {Color=Color3.new(0, 0, 0)}):Play()
			end
		end
		for i,v in pairs(game.Workspace.MLBottom.Lights:GetDescendants()) do
			if v.ClassName == "Part" or v.ClassName == "UnionOperation" then -- Valid!
				Tween:Create(v, TweenInfo.new(.5), {Color=Color3.new(0, 0, 0)}):Play()
			end
		end
	end)
end

function module.FlashStop()
	FlashCheckDebounce = false
end

return module