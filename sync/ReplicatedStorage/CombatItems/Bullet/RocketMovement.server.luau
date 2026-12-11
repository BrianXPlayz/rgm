local speed = Instance.new("LinearVelocity")  -- Adds speed
speed.Name = "BulletSpeed"
speed.ForceLimitMode = Enum.ForceLimitMode.PerAxis
speed.ForceLimitsEnabled = true
speed.Attachment0 = script.Parent.Center
speed.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
speed.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
speed.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
speed.VectorVelocity = Vector3.new(0, 0, 0)
local force = Instance.new("VectorForce") -- Makes the bullet antigravity
force.RelativeTo = Enum.ActuatorRelativeTo.World
force.Force = Vector3.new(0, script.Parent:GetMass() * game.Workspace.Gravity * script.Parent:GetAttribute("Antigrav"), 0)
force.Attachment0 = script.Parent.Center
force.ApplyAtCenterOfMass = true
local alreadyhit = {} -- Players that have already been hit
local pending = {} -- times of players pending detection
local ahTable = {}
local inertiahit = {} -- Parts that have already slowed down the part
local used = false
local lastPos = nil
local hitPos = nil -- Last hit position
local h, s, v = nil

local db = false
local trackStart = os.clock() -- When server-side collisions started for the current owner
local SERVER_TRACK_TIME = 0.2 -- Server-side collisions only cover this long if the owner's client hasn't linked

local effects = {}

local cValues = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()

script.Parent.Transparency = 1
script.Parent.Anchored = true -- Wait until functions initialize

local box = script.Parent

function setEffects(list)
	if type(list) == "table" then -- Because someone's gonna try it.
		effects = list
	elseif type(list) == "string" then
		effects = {{list, 1, 1}}
	end
end

box.SetEffects.Event:Connect(setEffects)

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

function setTeam(plr)
	plr = box.Owner.Value
	if plr.Parent == game:GetService("Players") then
		box.HitTeam.Value = plr.Character:FindFirstChild("HitTeam").Value
	elseif plr:FindFirstChild("HitTeam") ~= nil then
		box.HitTeam.Value = plr:FindFirstChild("HitTeam").Value
	else
		box.HitTeam.Value = "None"
	end
	if hitPos then
		lastPos = hitPos
	end
end
box.Owner.Changed:Connect(setTeam)
box:SetAttribute("Initialized", true)

local init = box:GetAttribute("Pierces")
local initS = box:GetAttribute("Speed")

function removespeed(part, pos)
	if box:GetAttribute("Pierces") == 1 then
		used = true
		box:SetAttribute("Stopped", true)
		force.Enabled = false
		box.Anchored = false
	else
		box:SetAttribute("Pierces", box:GetAttribute("Pierces") - 1)
		box:SetAttribute("Speed", initS * (box:GetAttribute("Pierces")/init))
		box.Anchored = false
		box:SetAttribute("Stopped", false)
		force.Enabled = true
	end
end

function onTouched(hit, frame, original, sCheck) -- Fires when the bullet touches something, part touched is "hit"
	local check = false
	hitPos = original
	local entity = nil
	local currEntity = hit
	local hitFlag = false -- If an entity was hit
	repeat
		if currEntity.Parent:FindFirstChild("DamageManager", true) ~= nil then
			entity = currEntity.Parent
			break
		end
		currEntity = currEntity.Parent
	until currEntity.Parent == nil
	
	if hit.Parent:FindFirstChild("Humanoid") and sCheck ~= true then
		if hit.Parent.Humanoid:GetState() == Enum.HumanoidStateType.Dead then
			box:SetAttribute("Stopped", false)
			force.Enabled = true
			box.Anchored = false -- Resume movement
			return nil -- Don't even consider it
		end
	end
	
	if hit.Parent:FindFirstChild("DamageManager", true) and (pending[hit.Parent] == nil or pending[hit.Parent] > frame) then -- Entity checks
		if (hit.Parent.HitTeam.Value ~= script.Parent.HitTeam.Value and box:GetAttribute("HitEnemies") == false) or (hit.Parent.HitTeam.Value == script.Parent.HitTeam.Value and box:GetAttribute("HitTeammates") == false) then -- Hit an enemy AND HitEnemies off or hit a teammate AND HitTeammates off
			box:SetAttribute("Stopped", false)
			force.Enabled = true
			box.Anchored = false -- Resume movement
			return nil -- Don't even consider it
		end
		pending[hit.Parent] = frame
		
		local state = nil
		if hit.Parent:FindFirstChild("CharacterState") then
			state = hit.Parent.CharacterState.Value
		end

		local origin = 0
		local paCheck = ((hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Parry") ~= nil or hit.Parent:FindFirstChild("Parry") ~= nil) and box:GetAttribute("Parryable") == true) or hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Dodge") ~= nil
		repeat
			paCheck = ((hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Parry") ~= nil or hit.Parent:FindFirstChild("Parry") ~= nil) and box:GetAttribute("Parryable") == true) or hit.Parent.CharacterHandler.EffectsManager.EffectScripts:FindFirstChild("Dodge") ~= nil
			if hit.Parent:FindFirstChild("Hitstop") and hit.Parent.Hitstop.Value > 0 then
				task.wait()
			else
				origin += task.wait()
			end
		until paCheck == true or origin >= box:GetAttribute("MercyTime") or hit.Parent.CharacterHandler.StateManager.ActionStates.CanDamage.Value == false or pending[hit.Parent] ~= frame

		if (alreadyhit[hit.Parent] ~= nil and frame - alreadyhit[hit.Parent] < box:GetAttribute("Debounce")) then
			box:SetAttribute("Stopped", false)
			force.Enabled = true
			box.Anchored = false -- Resume movement
			return nil
		end
		
		if hit.Parent:FindFirstChild("Parry") and box:GetAttribute("Parryable") then
			-- Parried
			hit.Parent.Parry.ManualTrigger:Fire(box)
			return nil
		end

		if hit.Parent.CharacterHandler.StateManager.ActionStates.CanDamage.Value == true and hit.Parent:FindFirstChild("EffectsManager", true).EffectScripts:FindFirstChild("Dodge") == nil and paCheck == false then -- No dodge effects
			box.Anchored = true
			box:SetAttribute("Stopped", true)
			force.Enabled = false
			box.Position = original
			pending[hit.Parent] = nil
			
			alreadyhit[hit.Parent] = frame
			if table.find(ahTable, hit.Parent) == nil then
				table.insert(ahTable, hit.Parent)
			end

			if box:GetAttribute("PenalizeParry") == true and hit.Parent:FindFirstChild("Parry") ~= nil and box:GetAttribute("Parryable") == false then
				if hit.Parent.Parry:FindFirstChild("ParryPerfect") ~= nil then -- Someone will try it.
					table.insert(effects, {"Guard Break", 4, box:GetAttribute("Damage") * cValues.BreakTimePerDamage})
					hit.Parent.CharacterHandler.EffectsManager.Clear:Fire("Parry")
				end
			end
			hitFlag = true

			local damageValue = box:GetAttribute("Damage")
			local clone = nil
			if hit.Name == "Head" then -- Headshot
				damageValue *= box:GetAttribute("HeadshotMulti")
				clone = script.CritSound:Clone()
				clone.Parent = box
			else -- Bodyshot
				clone = script.HitSound:Clone()
				clone.Parent = box
			end

			hit.Parent:FindFirstChild("DamageManager", true).TakeDamage:Fire({
				Instance = box,
				Damage = damageValue,
				HitPart = hit,
				Position = original,
				Effects = effects,
				Frame = frame,
				State = state,
			})

			if hit.Parent:FindFirstChild("StaminaBars") ~= nil then -- Hit an NPC
				if hit.Parent.StaminaBars.Value > 0 then
					clone.PlaybackSpeed = (1 - (hit.Parent.Stamina.Value - damageValue)/hit.Parent.MaxStamina.Value) + 1
				else
					clone.PlaybackSpeed = (1 - (hit.Parent.Health.Value - damageValue)/hit.Parent.MaxHealth.Value) + 1
				end
			elseif hit.Parent:FindFirstChild("Humanoid") then -- Hit a player
				local humanoid = hit.Parent:FindFirstChild("Humanoid")
				clone.PlaybackSpeed = (1 - (humanoid.Health - (damageValue))/humanoid.MaxHealth) + 1
			end
			clone.PlayOnRemove = true
			task.spawn(function()
				task.wait(1/30)
				clone:Destroy()
			end)

			-- Knockback
			local stunTime = nil
			if box:GetAttribute("Hitstun") >= 0 then
				stunTime = box:GetAttribute("Hitstun")
			end
			if box:GetAttribute("Knockback") > 0 and hit.Parent:FindFirstChild("StateManager", true) ~= nil then
				local dir = nil
				if box:GetAttribute("KnockbackDirectionFixed")== true then -- When fixed, uses only the direction of the hitbox
					dir = box.CFrame
				else
					local scrNoY = Vector3.new(box.Position.X, 0, box.Position.Z)
					local primNoY = Vector3.new(hit.Parent.PrimaryPart.Position.X, 0, hit.Parent.PrimaryPart.Position.Z)
					dir = CFrame.new(scrNoY, primNoY)
				end

				local kaboom = (dir * CFrame.Angles(math.rad(box:GetAttribute("KnockbackAngle")), 0, 0))
				hit.Parent.CharacterHandler.StateManager.Knockback:Fire(kaboom.LookVector, box:GetAttribute("Knockback"), box.HitTeam.Value, stunTime, box:GetAttribute("NoHitstunScaling"))
			elseif stunTime then
				hit.Parent.CharacterHandler.StateManager.Hitstun:Fire(stunTime, "Hitstun", box:GetAttribute("NoHitstunScaling"))
			end
		end
	end

	if not (string.find(hit.Name, "Parry") ~= nil and hit.Parent:FindFirstChild("DestroyParry") ~= nil) then -- Slowdowns and stops
		if entity == nil and hit ~= box then -- A part
			if game:GetService("ReplicatedStorage").CombatItems:FindFirstChild(hit.Name) ~= nil then -- Maybe a combat item?
				if hit:FindFirstChild("HitTeam") ~= nil then
					if hit.HitTeam.Value == box.HitTeam.Value then -- Friendly item, DO NOT STOP!
						box:SetAttribute("Stopped", false)
						force.Enabled = true
						box.Anchored = false -- Resume movement
						return nil
					end
				end
			end
			if hit.CanCollide == false then
				box:SetAttribute("Stopped", false)
				force.Enabled = true
				box.Anchored = false
				return nil
			end
			used = true
			box:SetAttribute("Stopped", true)
			force.Enabled = false
			box.Position = original
			box.Position = (box.CFrame * Vector3.new(box.Size.X * -0.5, 0, 0))
			box.CanCollide = true
			box.Anchored = false
		else
			if hitFlag == true then
				table.insert(inertiahit, hit.Parent)
				removespeed(hit, original)
			else
				box:SetAttribute("Stopped", false)
				force.Enabled = true
				box.Anchored = false -- Resume movement
			end
		end
	end
	box.Anchored = false -- Resume movement
end

function sanityCheck(plr, hit, frame, original)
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
			box:SetAttribute("Stopped", false)
			force.Enabled = true
			box.Anchored = false -- Resume movement
			return nil -- Don't even consider it
		end
	end
	
	for i = 1, 12 do -- To account for movement delay, add a 0.2s buffer
		if (original - box.Position).Magnitude <= maxDist + cValues.SanityForgiveness then -- Distance
			onTouched(hit, frame, original, true)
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

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = false
rayParams:AddToFilter(box)
local oParams = OverlapParams.new()
oParams.FilterType = Enum.RaycastFilterType.Exclude
oParams.RespectCanCollide = false
oParams:AddToFilter(box)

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

function find(amog, delta)
	if used == true or box:GetAttribute("LinkedClient") == true or box.Parent ~= game.Workspace then
		return nil
	end
	if box.Owner.Value.Parent == game:GetService("Players") and os.clock() - trackStart > SERVER_TRACK_TIME then
		return nil
	end

	local diff = box.Position - lastPos
	local hitTime = game.Workspace:GetServerTimeNow()
	lastPos = box.Position

	local list = {}
	local raycast = nil
	repeat
		raycast = game.Workspace:Shapecast(box, diff * -1, rayParams)
		if raycast then
			rayParams:AddToFilter(raycast.Instance)
			task.spawn(function()
				onTouched(raycast.Instance, hitTime, raycast.Position)
			end)
		end
	until raycast == nil
end

function disable()
	used = true
	box.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	box.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
end
box.DisableHitbox.Event:Connect(disable)

local connections = {}

function onDestroy() -- To prevent errors, use instead of :Destroy()
	box.CanQuery = false
	box.CanTouch = false
	box.Anchored = false
	box.Transparency = 1
	box.Trail:Destroy()
	speed:Destroy()
	force:Destroy()
	for i, con in ipairs(connections) do
		con:Disconnect()
	end
	task.wait(0.5)
	box:Destroy()
end

-- Now initialize the bullet
speed.Parent = box
force.Parent = box
box.Transparency = 0
box.Anchored = false

repeat
	task.wait()
until box.Owner.Value ~= nil
setTeam(box.Owner.Value) -- Assigns the hitTeam

box.Owner.Value.Destroying:Connect(onDestroy)

function getHits()
	return ahTable
end

box.GetHits.OnInvoke = getHits

local connect = nil
local origin = box:GetAttribute("Speed")
local firstTick = os.clock()

function resetMass()
	force.Force = Vector3.new(0, box:GetMass() * game.Workspace.Gravity * box:GetAttribute("Antigrav"), 0)
end

function resetSpeed()
	if not (box.Anchored or box:GetAttribute("Stopped")) then
		speed.VectorVelocity = Vector3.new(box:GetAttribute("Speed"), 0, 0)
	else
		speed.VectorVelocity = Vector3.new(0, 0, 0)
		if box.Anchored == true and box:GetAttribute("Stopped") == false then
			box:SetAttribute("Stopped", true)
		end
	end
end

function clientConnect()
	if (box:GetAttribute("Stopped") == true or box:GetAttribute("LinkedClient")) and connect then
		connect:Disconnect()
		connect = nil
		lastPos = nil
	elseif used == false and box:GetAttribute("Stopped") == false and box:GetAttribute("LinkedClient") == false and connect == nil then
		lastPos = box.Position
		connect = game:GetService("RunService").Heartbeat:Connect(find)
	end
end

local active = false

function activeTime()
	active = true
	firstTick = os.clock()
	trackStart = firstTick
	clientConnect()
	repeat
		if box.Anchored or box:GetAttribute("Stopped") then
			task.wait() -- Yield before continuing, otherwise this becomes a tight loop
			continue -- Network ownership can't be called when anchored
		end
		if box:GetAttribute("LinkedClient") == true then -- Consistent physics
			box:SetNetworkOwner(box.Owner.Value)
		else
			box:SetNetworkOwner(nil)
		end
		task.wait()
	until used == true or os.clock() - firstTick > box:GetAttribute("MaxTime") -- Waits until the bullet touches something
	if connect then
		connect:Disconnect()
	end
	box:SetNetworkOwner(nil)
	h, s, v = box.Color:ToHSV()
	box.Color = Color3.fromHSV(h, s, v * 0.5)
	box.Trail.Color = ColorSequence.new(box.Color, Color3.fromHSV(h, s, v * 0.25))
	force.Enabled = false
	used = true
	box.Anchored = false
	box.CanCollide = true
	box.CanQuery = false
	box.CanTouch = false
	local origin = os.clock()
	repeat
		task.wait()
	until os.clock() - origin >= 0.5 or used == false
	if used then
		onDestroy()
	end
end

function briefRest()
	if box.Parent == nil then
		return nil -- dead
	end
	box:SetAttribute("Stopped", true)
	if box.Parent == game.Workspace and active == false then
		box.Trail.Enabled = true
	end
	if box:FindFirstChild("Owner") and box.Owner.Value.Parent == game:GetService("Players") then
		task.wait(math.max(1/30, box.Owner.Value:GetNetworkPing()))
	else
		task.wait(1/30)
	end
	if box.Parent == game.Workspace and active == false then
		lastPos = box.Position
	end
	speed.Enabled = true
	box:SetAttribute("Stopped", false)
	if box.Parent == game.Workspace and active == false then
		activeTime()
	end
end

box.AncestryChanged:Connect(briefRest)

function revive()
	if used and box.CanQuery then
		used = false
		force.Enabled = true
		box:SetAttribute("Pierces", math.max(box:GetAttribute("Pierces"), 1))
		box.CanQuery = true
		box.CanTouch = true
		box.Anchored = false
		active = false
		task.spawn(briefRest)
		return true
	end
	return false
end
box.Revive.OnInvoke = revive

table.insert(connections, box:GetPropertyChangedSignal("Mass"):Connect(resetMass))
table.insert(connections, box:GetAttributeChangedSignal("Speed"):Connect(resetSpeed))
table.insert(connections, box:GetPropertyChangedSignal("Anchored"):Connect(resetSpeed))
table.insert(connections, box:GetAttributeChangedSignal("LinkedClient"):Connect(clientConnect))
table.insert(connections, speed:GetPropertyChangedSignal("Enabled"):Connect(clientConnect))
table.insert(connections, box:GetAttributeChangedSignal("Stopped"):Connect(resetSpeed))
table.insert(connections, box.Owner.Changed:Connect(function()
	trackStart = os.clock()
	clientConnect()
end))
resetMass()
resetSpeed()
briefRest() -- In case