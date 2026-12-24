local alreadyhit = {} -- Players that have already been hit
local ahTable = {}

local box = script.Parent
local initial = box:GetAttribute("Parryable")

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = false
local oParams = OverlapParams.new()
oParams.FilterType = Enum.RaycastFilterType.Include
oParams.RespectCanCollide = false

local origin = box.CFrame

const CollectionService = game:GetService('CollectionService')

local cValues = require(game:GetService("ReplicatedStorage").Modules.ValueTables):GetValue()

local lastClient = 0
local cutoff = math.huge
local spawned = os.clock()
local SERVER_TRACK_TIME = 0.2 -- Server-side collisions only cover this long if the owner's client hasn't linked

local effects = {}

function setTeam(plr)
	plr = box.Owner.Value
	if plr.Parent == game:GetService("Players") then
		box.HitTeam.Value = plr.Character:FindFirstChild("HitTeam").Value
	elseif plr:FindFirstChild("HitTeam") ~= nil then
		box.HitTeam.Value = plr:FindFirstChild("HitTeam").Value
	else
		box.HitTeam.Value = "None"
	end
end
box.Owner.Changed:Connect(setTeam)

function setEffects(list)
	if type(list) == "table" then -- Because someone's gonna try it.
		effects = list
	elseif type(list) == "string" then
		effects = {{list, 1, 1}}
	end
end

box.SetEffects.Event:Connect(setEffects)

box:SetAttribute("Initialized", true)
repeat
	task.wait()
until box.Owner.Value ~= nil
setTeam(box.Owner.Value) -- Assigns the hitTeam

function onTouched(hit, frame) -- Fires when the hitbox touches something, part touched is "hit"
	local check = false
	if alreadyhit[hit.Parent] ~= nil and game.Workspace:GetServerTimeNow() - alreadyhit[hit.Parent] < box:GetAttribute("Debounce") then
		return nil
	end
	
	if hit.Parent:FindFirstChild("Humanoid") then
		if hit.Parent.Humanoid:GetState() == Enum.HumanoidStateType.Dead then
			return nil -- Don't even consider it
		end
	end
	
	if frame >= cutoff then
		return nil -- Hit was after hitbox was disabled
	end
	
	const charHandler = hit.Parent:FindFirstChild('CharacterHandler')
	if not charHandler then
		return nil -- Not an entity
	end
	if (hit.Parent.HitTeam.Value ~= script.Parent.HitTeam.Value and box:GetAttribute("HitEnemies") == false) or (hit.Parent.HitTeam.Value == script.Parent.HitTeam.Value and box:GetAttribute("HitTeammates") == false) then -- Hit an enemy AND HitEnemies off or hit a teammate AND HitTeammates off
		return nil -- Hit a non-target entity
	end
	
	local state = nil
	if hit.Parent:FindFirstChild("CharacterState") then
		state = hit.Parent.CharacterState.Value
	end
	
	local origin = 0
	local paCheck = ((charHandler.EffectsManager.EffectScripts:FindFirstChild("Parry") ~= nil or hit.Parent:FindFirstChild("Parry") ~= nil) and box:GetAttribute("Parryable") == true) or hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Dodge") ~= nil
	
	repeat
		paCheck = ((charHandler.EffectsManager.EffectScripts:FindFirstChild("Parry") ~= nil or hit.Parent:FindFirstChild("Parry") ~= nil) and box:GetAttribute("Parryable") == true) or hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Dodge") ~= nil
		if hit.Parent:FindFirstChild("Hitstop") and hit.Parent.Hitstop.Value > 0 then
			task.wait()
		else
			origin += task.wait()
		end
	until paCheck == true or origin >= box:GetAttribute("MercyTime") or charHandler.StateManager.ActionStates.CanDamage.Value == false

	if hit.Parent:FindFirstChild("Parry") and box:GetAttribute("Parryable") then
		-- Parried
		hit.Parent.Parry.ManualTrigger:Fire(box)
		return nil
	end

	if charHandler.StateManager.ActionStates.CanDamage.Value == true and paCheck == false then -- No dodge effects
		if alreadyhit[hit.Parent] == nil or frame - alreadyhit[hit.Parent] >= box:GetAttribute("Debounce") then -- Hit a NEW entity
			alreadyhit[hit.Parent] = frame
			if table.find(ahTable, hit.Parent) == nil then
				table.insert(ahTable, hit.Parent)
			end

			if box:GetAttribute("PenalizeParry") == true and hit.Parent:FindFirstChild("Parry") ~= nil and box:GetAttribute("Parryable") == false then
				if hit.Parent.Parry:FindFirstChild("ParryPerfect") ~= nil then -- Someone will try it.
					table.insert(effects, {"Guard Break", 4, box:GetAttribute("Damage") * cValues.BreakTimePerDamage})
					charHandler.EffectsManager.Clear:Fire("Parry")
					if box.Parent:FindFirstChild("CharacterHandler") and box.Parent.CharacterHandler:FindFirstChild('SurgeManager') then
						box.Parent.CharacterHandler.SurgeManager.Popup:Fire("<b>+ GUARD BREAK!!</b>", Color3.new(0, 0.5, 1))
						box.Parent.CharacterHandler.SurgeManager.AddSurge:Fire(100)
					end
				end
			end

			charHandler.DamageManager.TakeDamage:Fire({
				Instance = box,
				HitPart = hit,
				Position = hit.Position,
				Effects = effects,
				Frame = frame,
				State = state,
			})

			box:SetAttribute("Uses", box:GetAttribute("Uses") - 1)
			if box:GetAttribute("Uses") < 1 then
				onDestroy()
			end
		end
	end
end

function sanityCheck(plr, hit, frame)
	if plr ~= box.Owner.Value then
		return nil -- Only the owner can report hits
	end
	local maxDist = (box.Size.X^2 + box.Size.Y^2 + box.Size.Z^2)^0.5 -- sqrt(x^2 + y^2 + z^2) = the max length of a corner to corner diagonal
	maxDist *= 0.5 -- Calculates from the CENTER of the hitbox

	-- Do the same now with the part that was hit.
	local partDiag = (hit.Size.X^2 + hit.Size.Z^2)^0.5
	local partDist = (partDiag^2 + hit.Size.Y^2)^0.5
	partDist *= 0.5

	-- Overall, from CORNER TO CORNER, the max distance between the hitbox position and part position should be...
	maxDist += partDist
	-- This method has errors, but it's the best we've got.

	if hit.Parent:FindFirstChild("Humanoid") then
		if hit.Parent.Humanoid:GetState() == Enum.HumanoidStateType.Dead then
			return nil -- Don't even consider it
		end
	end

	if alreadyhit[hit.Parent] ~= nil and frame - alreadyhit[hit.Parent] < box:GetAttribute("Debounce") then
		return nil
	end
	local origin = hit.Position
	for i = 1, 12 do -- To account for movement delay, add a 0.2s buffer
		if (origin - box.Position).Magnitude <= maxDist + cValues.SanityForgiveness then -- Distance
			onTouched(hit, frame)
			break
		end
		task.wait()
	end
end

box.SanityCheck.OnServerEvent:Connect(sanityCheck)

box.Link.OnServerEvent:Connect(function(plr)
	if plr == box.Owner.Value then
		box:SetAttribute("LinkedClient", true)
	end
end)

function onDestroy() -- To prevent errors, use instead of :Destroy()
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.Transparency = 1
	task.wait(1)
	box:Destroy()
end

box.DisableHitbox.Event:Connect(onDestroy)
box.Owner.Value.Destroying:Connect(onDestroy)

function stopConnections()
	cutoff = game.Workspace:GetServerTimeNow()
end

box.StopConnections.Event:Connect(stopConnections)

function update()
	local lastframe = game.Workspace:GetServerTimeNow()
	if box ~= nil then
		if initial == true and box:GetAttribute("Parryable") == false then
			box.CanTouch = false
			task.wait()
			if box ~= nil then
				onDestroy()
			end
			return nil -- Emergency stop
		end
	end
	if box.CanTouch == true then
		if box:GetAttribute("LinkedClient") == true or (box.Owner.Value.Parent == game:GetService("Players") and os.clock() - spawned > SERVER_TRACK_TIME) then
			return nil
		end
		
		rayParams.FilterDescendantsInstances = {}
		oParams.FilterDescendantsInstances = CollectionService:GetTagged('Character')
		
		local list = game.Workspace:GetPartsInPart(box, oParams)
		local raycast = nil

		repeat
			raycast = game.Workspace:Shapecast(box, (origin.Position - box.Position), rayParams)
			if raycast then
				rayParams:AddToFilter(raycast.Instance)
				table.insert(list, raycast.Instance)
			end
		until raycast == nil
		origin = box.CFrame
		
		local parents = {}
		for i = 1, #list do
			if not CollectionService:HasTag(list[i].Parent, "Character") then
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

game:GetService("RunService").Heartbeat:Connect(update)

function getHits()
	return ahTable
end

box.GetHits.OnInvoke = getHits