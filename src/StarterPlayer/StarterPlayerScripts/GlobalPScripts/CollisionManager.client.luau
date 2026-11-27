local plr = game:GetService("Players").LocalPlayer
local totalBullets = {}
local collections = game:GetService("CollectionService")
local rStorage = game:GetService("ReplicatedStorage")
local allHandles = {}

local instList = collections:GetTagged("Character")
local hitParams = OverlapParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Include

collections:GetInstanceAddedSignal("Character"):Connect(function(inst)
	table.insert(instList, 1, inst)
	hitParams.FilterDescendantsInstances = instList
end)
collections:GetInstanceRemovedSignal("Character"):Connect(function(inst)
	local index = table.find(instList, inst)
	if index then
		table.remove(instList, index)
	end
	hitParams.FilterDescendantsInstances = instList
end)

hitParams.FilterDescendantsInstances = instList

function hasProperty(obj, name)
	local success, v = pcall(function()
		obj[name] = obj[name]
	end)
	return success
end

function GetOverlapArea(part1, part2): (Vector3)
	local part1Position = part1.Position
	local part1Size = part1.Size

	local part2Position = part2.Position
	local part2Size = part2.Size

	local overlapMin = Vector3.new(
		math.max(part1Position.X - part1Size.X/2, part2Position.X - part2Size.X/2),
		math.max(part1Position.Y - part1Size.Y/2, part2Position.Y - part2Size.Y/2),
		math.max(part1Position.Z - part1Size.Z/2, part2Position.Z - part2Size.Z/2)
	)

	local overlapMax = Vector3.new(
		math.min(part1Position.X + part1Size.X/2, part2Position.X + part2Size.X/2),
		math.min(part1Position.Y + part1Size.Y/2, part2Position.Y + part2Size.Y/2),
		math.min(part1Position.Z + part1Size.Z/2, part2Position.Z + part2Size.Z/2)
	)

	local overlapSize = overlapMax - overlapMin
	local overlapPosition = overlapMin + (overlapSize / 2)
	return overlapPosition
end

function visualizeLine(start, dist, toggle)
	local clone = Instance.new("Part")
	clone.CanCollide = false
	clone.CanTouch = false
	clone.CanQuery = false
	clone.Anchored = true
	clone.Material = Enum.Material.Neon
	clone.Color = Color3.new(1, 0, 0)
	if toggle then
		clone.Color = Color3.new(0, 1, 0)
	end
	clone.CFrame = CFrame.new(start + (dist/2), start + dist)
	clone.Size = Vector3.new(0.1, 0.1, dist.Magnitude)
	clone.Parent = game.Workspace
	task.spawn(function()
		local tween = game:GetService("TweenService"):Create(clone, TweenInfo.new(2), {Transparency = 1})
		tween:Play()
		tween.Completed:Wait()
		clone:Destroy()
	end)
end

function onWorkaround(part, origin)
	if part == nil then
		return false
	end
	
	task.spawn(function()
		local initial = part:GetAttribute("Parryable")
		local alreadyhit = {} -- Players that have already been hit

		local owner = nil
		local cutoff = math.huge

		local function onTouched(hit, frame)
			if (hit.Parent:FindFirstChild("CharacterHandler") and hit.Parent.CharacterHandler:FindFirstChild("DamageManager")) ~= nil and string.find(hit.Name, "Parry") == nil and frame < cutoff then -- Hit an entity
				if (hit.Parent.HitTeam.Value ~= part.HitTeam.Value and part:GetAttribute("HitEnemies") == true) or (hit.Parent.HitTeam.Value == part.HitTeam.Value and part:GetAttribute("HitTeammates") == true) then -- Hit an enemy AND HitEnemies on or hit a teammate AND HitTeammates on
					if hit.Parent.CharacterHandler.StateManager.ActionStates.CanDamage.Value == true then
						-- 2 frame buffer
						local check = false
						for i = 1, 3 do
							if alreadyhit[hit.Parent] == nil or game.Workspace:GetServerTimeNow() - alreadyhit[hit.Parent] >= part:GetAttribute("Debounce") then
								check = true
								break
							elseif i == 3 then
								break
							end
							task.wait()
						end
						if hit.Parent == nil then
							return nil
						end
						if check == true then -- No dodge effects
							alreadyhit[hit.Parent] = frame
							part.SanityCheck:FireServer(hit, frame)
						end
					end
				end
			end
		end
		local function update(actualPos)
			if part.CanTouch == true then
				local lastframe = game.Workspace:GetServerTimeNow()
				local list
				if typeof(actualPos) == "CFrame" then -- Usually first frame interpolation
					if part.Shape == Enum.PartType.Ball then
						list = game.Workspace:GetPartBoundsInRadius(actualPos.Position, part.Size.X/2, hitParams)
					elseif part.Shape == Enum.PartType.Block then
						list = game.Workspace:GetPartBoundsInBox(actualPos, part.Size, hitParams)
					else
						local clone = part:Clone()
						clone.CFrame = actualPos
						clone.Parent = game.Workspace
						list = game.Workspace:GetPartsInPart(clone, hitParams)
						clone:Destroy()
					end
				else
					if part.Shape == Enum.PartType.Ball then
						list = game.Workspace:GetPartBoundsInRadius(part.Position, part.Size.X/2, hitParams)
					elseif part.Shape == Enum.PartType.Block then
						list = game.Workspace:GetPartBoundsInBox(part.CFrame, part.Size, hitParams)
					else
						list = game.Workspace:GetPartsInPart(part, hitParams)
					end
				end
				
				local parents = {}
				
				for i = 1, #list do
					if not collections:HasTag(list[i].Parent, "Character") then
						continue -- Not an entity OR is myself
					end
					if parents[list[i].Parent] ~= nil then
						continue -- Already checked this ENTITY
					end
					parents[list[i].Parent] = true
					task.spawn(onTouched, list[i], lastframe)
				end
			end
		end
		local connect = game:GetService("RunService").Heartbeat:Connect(update)
		local function onDestroy()
			cutoff = game.Workspace:GetServerTimeNow()
			connect:Disconnect()
		end
		local connect2 = part.Destroying:Once(onDestroy)
		local connect3 = part.DisableHitbox.Event:Once(onDestroy)
		
		part.Link:FireServer() -- Server stops its own collision checks
		if origin then
			update(origin)
		end
	end)
	return true
end

function onBullet(part, actualOrigin)
	if part == nil then
		return false
	end
	
	task.spawn(function()
		local initial = part:GetAttribute("Parryable")

		local owner = nil
		local cutoff = math.huge

		local lastPos = part.Position
		if actualOrigin then
			lastPos = actualOrigin.Position
		end

		local alreadyhit = {}
		local function onTouched(hit, frame, original)
			-- 2 frame buffer
			local check = false
			for i = 1, 3 do
				if alreadyhit[hit.Parent] == nil or game.Workspace:GetServerTimeNow() - alreadyhit[hit.Parent] >= part:GetAttribute("Debounce") then
					check = true
					break
				elseif i == 3 then
					break
				end
				task.wait()
			end
			if check == false then
				return nil
			end
			alreadyhit[hit.Parent] = frame
			part.Anchored = true
			part.SanityCheck:FireServer(hit, frame, original)
			part.Position = original
			repeat
				task.wait()
			until part:FindFirstChild("BulletSpeed") == nil or part:FindFirstChild("BulletSpeed").Enabled == true
			part.Anchored = false
		end

		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.RespectCanCollide = false
		rayParams:AddToFilter(part)
		local oParams = OverlapParams.new()
		oParams.FilterType = Enum.RaycastFilterType.Exclude
		oParams.RespectCanCollide = false
		oParams:AddToFilter(part)
		for i = 1, #allHandles do
			rayParams:AddToFilter(allHandles[i])
		end
		if plr.Character ~= nil then
			local children = plr.Character:GetDescendants()
			for i = 1, #children do
				if children[i].ClassName == "BasePart" or children[i].ClassName == "MeshPart" then
					rayParams:AddToFilter(children[i])
				end
			end
		end

		part.Link:FireServer() -- Server stops its own collision checks
		repeat
			task.wait()
		until part.Anchored == false and part:GetAttribute("LinkedClient") == true

		local function find(amog, delta)
			local diff = part.Position - lastPos
			if part.Anchored == true then
				return nil
			end

			local hitTime = game.Workspace:GetServerTimeNow()
			lastPos = part.Position

			local raycast = nil
			repeat
				raycast = game.Workspace:Shapecast(part, diff * -1, rayParams)
				if raycast then
					rayParams:AddToFilter(raycast.Instance)
					task.spawn(function()
						onTouched(raycast.Instance, hitTime, raycast.Position)
					end)
				end
			until raycast == nil
		end
		local connect = game:GetService("RunService").Heartbeat:Connect(find)

		local function onDestroy()
			connect:Disconnect()
		end
		part.Destroying:Once(onDestroy)
		part.Owner.Changed:Connect(function()
			if part.Owner.Value ~= plr then
				onDestroy()
			end
		end)
	end)
	return true
end

local linked = setmetatable({}, {__mode = "k"}) -- Parts this client has already started tracking

local function watch(part, start)
	local owner = part:WaitForChild("Owner")
	local function link()
		if owner.Value ~= plr then
			return
		end
		local origin = not linked[part] and part:GetAttribute("Origin") or nil -- Only valid for the first link
		linked[part] = true
		start(part, origin)
	end
	owner.Changed:Connect(link) -- Parried bullets change owner
	link()
end

local function watchTag(tag, start)
	collections:GetInstanceAddedSignal(tag):Connect(function(part)
		watch(part, start)
	end)
	for _, part in collections:GetTagged(tag) do
		task.spawn(watch, part, start)
	end
end

watchTag("ClientHitbox", onWorkaround)
watchTag("ClientBullet", onBullet)

game.Workspace.ChildAdded:Connect(function(child)
	if child:FindFirstChild("RocketMovement") and child:FindFirstChild("LinkedClient") then
		table.insert(totalBullets, child)
	end
end)

game.Workspace.ChildRemoved:Connect(function(child)
	if child:FindFirstChild("RocketMovement") and child:FindFirstChild("LinkedClient") then
		table.remove(totalBullets, table.find(totalBullets, child))
	end
end)

local npcs = collections:GetTagged("Character")
for i = 1, #npcs do
	local ch = npcs[i]:GetDescendants()
	for q = 1, #ch do
		if hasProperty(ch[q], "CanCollide") and ch[q].Parent.ClassName == "Accessory" then
			table.insert(allHandles, ch[q])
		end
	end
end
collections:GetInstanceAddedSignal("Character"):Connect(function(model)
	local ch = model:GetDescendants()
	for q = 1, #ch do
		if hasProperty(ch[q], "CanCollide") and ch[q].Parent.ClassName == "Accessory" then
			table.insert(allHandles, ch[q])
		end
	end
end)