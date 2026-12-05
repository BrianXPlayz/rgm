local module = {}

local hazards = game.Workspace:WaitForChild("Hazards")
local hazardAudio = game.Workspace:WaitForChild("Audio"):WaitForChild("Hazards")
local sStorage = game:GetService("ServerStorage")
local rStorage = game:GetService("ReplicatedStorage")
local cItems = rStorage:WaitForChild("CombatItems")
local ts = game:GetService("TweenService")
local run = game:GetService("RunService")

local infoIn = TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

local oPositions = {}
local oColors = {}
local oOpacities = {}

local pipeTweens = {}
local pipeSpins = {}

local destructibleConnections = {}

function whyHaveAiDoneThis(startPos: Vector3, endPos: Vector3, offset)
	-- Returns a point x studs along in the direction of (endPos - startPos).
	local dir = endPos - startPos
	return startPos + (dir/dir.Magnitude * offset)
end

function togglePipe(inst, stat) -- Helper function
	if inst:FindFirstChild("Endpoint") == nil then
		return nil
	end
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end
	--[[
	We've changed up our system a bit! Now we're no longer using angles!
	If we did use angles, just figuring out the RAYCASTING, let alone the HITBOXES,
	would be cruel and unusual development, and I wouldn't wish that on
	anyone. Now, you simply set an ENDPOINT for the pipe to aim towards, and the
	leak will aim towards that point! If you guys really want it, though,
	I'll add in support for a Vector3Value for angle...
	]]--

	inst.Debounce.Value = true
	inst.Enabled.Value = stat
	if stat == true then -- From a DISABLED state, enable the pipe.
		local blinking = task.spawn(function()
			for i = 1, 10 do -- Looks familiar?
				inst.BreakPart.Color = Color3.new(1, 0, 0)
				task.wait(0.095)
				inst.BreakPart.Color = Color3.fromRGB(163, 162, 165)
				task.wait(0.095)
			end
		end)
		-- Start sounds and effects
		inst.BreakPart.BreakWarn:Play()
		inst.BreakPart.BreakWarn2:Play()
		task.wait(1.9) -- 1.9 second windup

		-- There goes Hawaii, the island is gone!
		task.cancel(blinking)
		inst.BreakPart.Color = Color3.fromRGB(163, 162, 165)
		inst.BreakPart.Break:Play()
		inst.BreakPart.Break2:Play()
		inst.Emitter.BreakParticle:Emit(15)
		inst.Emitter.BreakShockwave:Emit(1)
		
		-- Remove the previous leak particle, if present.
		if inst.Emitter:FindFirstChild("LeakParticle") then
			inst.Emitter.LeakParticle:Destroy()
		end
		-- Add the new particle.
		local particle = rStorage.Particles.Hazards:FindFirstChild(inst.LeakType.Value)
		if particle == nil then
			particle = rStorage.Particles.Hazards.CoolantLeak
		end
		particle = particle:Clone()
		particle.Name = "LeakParticle"
		particle.Parent = inst.Emitter
		-- Tween the break part to its position...
		local tween = ts:Create(inst.BreakPart,
			TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{CFrame = CFrame.new(whyHaveAiDoneThis(inst.BreakJoint.Position, inst.Endpoint.Position, 2), inst.Endpoint.Position) * CFrame.Angles(0, math.rad(90), 0)}
		)
		tween:Play()
		tween.Completed:Wait()
		tween:Destroy()
		-- Add the actual hitbox.
		local hitbox = rStorage.CombatItems.Hitbox:Clone()
		hitbox.Size = Vector3.new((inst.BreakJoint.Position - inst.Endpoint.Position).Magnitude - 4, 0.9, 0.9)
		hitbox.Transparency = 1
		hitbox.Material = Enum.Material.Neon
		hitbox.Anchored = true
		hitbox.Shape = Enum.PartType.Cylinder
		hitbox.CFrame = CFrame.new(whyHaveAiDoneThis(inst.BreakJoint.Position, inst.Endpoint.Position, hitbox.Size.X/2 + 4), inst.Endpoint.Position) * CFrame.Angles(0, math.rad(90), 0)
		hitbox.Owner.Value = inst
		hitbox:SetAttribute("Parryable", false)
		hitbox:SetAttribute("PenalizeParry", false)
		hitbox.CanQuery = false
		hitbox.CanTouch = false
		hitbox:SetAttribute("Debounce", 0.25)
		hitbox:SetAttribute("Uses", 99999)
		hitbox.Name = "LeakHitbox"
		hitbox.Parent = inst
		-- Create attachments, then a beam.
		local front = Instance.new("Attachment")
		front.Position = Vector3.new(-1 * hitbox.Size.X / 2, 0, 0)
		front.Parent = hitbox
		local back = Instance.new("Attachment")
		back.Position = Vector3.new(hitbox.Size.X / 2, 0, 0)
		back.Parent = hitbox
		-- Based on the LEAK TYPE apply specific effects.
		if inst.LeakType.Value == "HeatantLeak" then
			hitbox:SetAttribute("Damage", 10)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Burn", 2, 4},
					}
				)
			end)
			hitbox.Color = Color3.new(1, 0.5, 0)
		elseif inst.LeakType.Value == "ShieldLeak" then
			hitbox:SetAttribute("Damage", 0)
			hitbox:SetAttribute("Debounce", 30)
			hitbox.Color = Color3.new(1, 1, 1)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Shield", 1, 20},
					}
				)
			end)
			hitbox.Script.HitSound.SoundId = ""
		else
			hitbox:SetAttribute("Damage", 20)
			hitbox:SetAttribute("Debounce", 5)
			hitbox.Color = Color3.new(0, 0.5, 1)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Freeze", 2, 5},
					}
				)
			end)
		end
		-- Implement the beam.
		local beam = rStorage.Particles.Hazards:WaitForChild("LeakBeam"):Clone()
		beam.Color = ColorSequence.new(hitbox.Color)
		beam.Attachment0 = front
		beam.Attachment1 = back
		beam.Parent = hitbox
		local second = rStorage.Particles.Hazards:WaitForChild("SecondaryLeak"):Clone()
		second.Color = particle.Color
		second.Parent = hitbox
		-- Tween it to full, then activate!
		tween = ts:Create(hitbox, TweenInfo.new(0.4, Enum.EasingStyle.Linear), {Transparency = 0.6})
		tween:Play()
		tween.Completed:Wait()
		tween:Destroy()
		hitbox.CanQuery = true
		hitbox.CanTouch = true
	else -- From an ENABLED state, disable the pipe.
		-- Remove the previous leak particle, if present.
		if inst.Emitter:FindFirstChild("LeakParticle") then
			inst.Emitter.LeakParticle:Destroy()
		end
		-- Destroy the hitbox if applicable.
		local tween2 = nil
		if inst:FindFirstChild("LeakHitbox") then
			inst.LeakHitbox.DisableHitbox:Fire()
			tween2 = ts:Create(inst.LeakHitbox, TweenInfo.new(0.3), {Transparency = 1})
			tween2:Play()
		end
		inst.BreakPart.Reform:Play()
		-- Tween the break part to its position...
		local tween = ts:Create(inst.BreakPart,
			TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{CFrame = CFrame.new(whyHaveAiDoneThis(inst.BreakJoint.Position, inst.NormalJoint.Position, 2), inst.NormalJoint.Position) * CFrame.Angles(0, math.rad(90), 0)}
		)
		tween:Play()
		tween.Completed:Wait()
		tween:Destroy()
		if tween2 then
			tween2:Destroy()
		end
	end
	inst.Debounce.Value = false
end

function toggleFloorPipe(inst, stat)
	if inst:FindFirstChild("Endpoint") == nil then
		return nil
	end
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end

	inst.Debounce.Value = true
	inst.Enabled.Value = stat
	if stat == true then -- From a DISABLED state, enable the pipe
		local emitter = inst.Pipe.Emitter
		-- Rotate the emitter around the pipe's axis to face the endpoint.
		-- The leak aims at the endpoint slid along the pipe to be level with the emitter.
		local rel = emitter.CFrame:PointToObjectSpace(inst.Endpoint.Position)
		local aim = inst.Endpoint.Position - emitter.CFrame.RightVector * rel.X
		emitter.CFrame *= CFrame.Angles(math.atan2(rel.Y, -rel.Z), 0, 0)
		emitter.VisibleBox.CFrame = emitter.CFrame
		
		-- Telegraph initial pos
		local warnPart = Instance.new("Part")
		warnPart.Anchored = true
		warnPart.CanCollide = false
		warnPart.CanQuery = false
		warnPart.CanTouch = false
		warnPart.Color = Color3.new(1, 0, 0)
		warnPart.Material = Enum.Material.Neon
		warnPart.Transparency = 1
		warnPart.Size = Vector3.new((emitter.Position - aim).Magnitude - 1.5, 1, 1)
		warnPart.CFrame = CFrame.new(whyHaveAiDoneThis(emitter.Position, aim, warnPart.Size.X/2 + 1.5), aim) * CFrame.Angles(0, math.rad(90), 0)
		warnPart.Parent = emitter
		
		emitter.BreakWarn:Play()
		emitter.BreakWarn2:Play()
		local flashing = task.spawn(function()
			while true do
				warnPart.Transparency = 0
				task.wait(0.095)
				warnPart.Transparency = 1
				task.wait(0.095)
			end
		end)
		task.wait(1.9)
		task.cancel(flashing)
		warnPart:Destroy()
		
		-- There goes Hawaii, the island is gone!
		emitter.VisibleBox.Decal.Transparency = 0
		emitter.Break:Play()
		emitter.Break2:Play()
		emitter.Loop:Play()
		emitter.Effects.BreakParticle:Emit(15)
		emitter.Effects.BreakShockwave:Emit(1)
		-- Enable smoke
		for i, v in ipairs(inst.Pipe.MainPart:GetDescendants()) do
			if v:IsA("ParticleEmitter") then
				v.Enabled = true
			end
		end
		-- Remove the previous leak particle, if present.
		if emitter:FindFirstChild("LeakParticle") then
			emitter.LeakParticle:Destroy()
		end
		-- Add the new particle.
		local particle = rStorage.Particles.Hazards:FindFirstChild(inst.LeakType.Value)
		if particle == nil then
			particle = rStorage.Particles.Hazards.CoolantLeak
		end
		particle = particle:Clone()
		particle.Name = "LeakParticle"
		particle.Parent = emitter
		
		-- Add the VISIBLE hitbox...
		local length = (inst.SpinRate.Value ~= 0 and 50) or (emitter.Position - aim).Magnitude - 1.5
		local falseBox = Instance.new("Part")
		falseBox.Size = Vector3.new(length, 1, 1)
		falseBox.CFrame = CFrame.new(whyHaveAiDoneThis(emitter.Position, aim, length/2 + 1.5), aim) * CFrame.Angles(0, math.rad(90), 0)
		falseBox.Material = Enum.Material.Neon
		falseBox.Shape = Enum.PartType.Cylinder
		falseBox.CanCollide = false
		falseBox.CanTouch = false
		falseBox.CanQuery = false
		falseBox.Transparency = 1
		falseBox.Name = "FalseBox"
		falseBox.Parent = emitter.VisibleBox
		local falseWeld = Instance.new("WeldConstraint")
		falseWeld.Part0 = falseBox
		falseWeld.Part1 = emitter.VisibleBox
		falseWeld.Parent = falseBox
		
		-- And the actual COLLISION.
		local hitbox = rStorage.CombatItems.Hitbox:Clone()
		hitbox.Transparency = 1
		hitbox.Size = falseBox.Size
		hitbox.CFrame = falseBox.CFrame
		hitbox.Shape = Enum.PartType.Cylinder
		hitbox.Owner.Value = inst
		hitbox:SetAttribute("Parryable", false)
		hitbox:SetAttribute("PenalizeParry", false)
		hitbox.Anchored = false
		hitbox.CanQuery = false
		hitbox.CanTouch = false
		hitbox:SetAttribute("Debounce", 0.25)
		hitbox:SetAttribute("Uses", 99999)
		hitbox.Name = "LeakHitbox"
		hitbox.Parent = emitter
		local trueWeld = Instance.new("WeldConstraint")
		trueWeld.Part0 = hitbox
		trueWeld.Part1 = emitter
		trueWeld.Parent = hitbox
		
		-- Create attachments, then a beam.
		local front = Instance.new("Attachment")
		front.Position = Vector3.new(-1 * falseBox.Size.X / 2, 0, 0)
		front.Parent = falseBox
		local back = Instance.new("Attachment")
		back.Position = Vector3.new(falseBox.Size.X / 2, 0, 0)
		back.Parent = falseBox
		-- Based on the LEAK TYPE apply specific effects.
		if inst.LeakType.Value == "HeatantLeak" then
			hitbox:SetAttribute("Damage", 10)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Burn", 2, 4},
					}
				)
			end)
			falseBox.Color = Color3.new(1, 0.5, 0)
		elseif inst.LeakType.Value == "ShieldLeak" then
			hitbox:SetAttribute("Damage", 0)
			hitbox:SetAttribute("Debounce", 30)
			falseBox.Color = Color3.new(1, 1, 1)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Shield", 1, 20},
					}
				)
			end)
			hitbox.Script.HitSound.SoundId = ""
		else
			hitbox:SetAttribute("Damage", 20)
			hitbox:SetAttribute("Debounce", 5)
			falseBox.Color = Color3.new(0, 0.5, 1)
			task.spawn(function()
				repeat
					task.wait()
				until hitbox:GetAttribute("Initialized") == true
				hitbox.SetEffects:Fire(
					{
						{"Freeze", 2, 5},
					}
				)
			end)
		end
		-- Implement the beam.
		local beam = rStorage.Particles.Hazards:WaitForChild("LeakBeam"):Clone()
		beam.Color = ColorSequence.new(falseBox.Color)
		beam.Attachment0 = front
		beam.Attachment1 = back
		beam.Parent = falseBox
		local second = rStorage.Particles.Hazards:WaitForChild("SecondaryLeak"):Clone()
		second.Color = particle.Color
		second.Parent = falseBox
		
		-- Swing the emitter and hitbox back and forth across the pipe, if applicable.
		if inst.SpinRate.Value ~= 0 then
			local up = inst.Pipe.MainPart.CFrame.UpVector
			local axis = emitter.CFrame.RightVector
			local range = 90
			
			-- Signed angle (around the pipe's axis) between the pipe's up and the current aim.
			local current = math.deg(math.atan2(axis:Dot(up:Cross(emitter.CFrame.LookVector)), up:Dot(emitter.CFrame.LookVector)))
			local base = emitter.CFrame * CFrame.Angles(math.rad(-current), 0, 0)
			
			-- Triangle wave: constant speed, instantly reverses at +-range.
			local function toAngle(p)
				return range - math.abs(p % (4 * range) - 2 * range)
			end
			local phase = math.clamp(current, -range, range) + range
			local elapsed = 0
			pipeSpins[inst] = run.Heartbeat:Connect(function(dt)
				elapsed += dt
				phase = (phase + inst.SpinRate.Value * dt) % (4 * range)
				-- The emitter (and real hitbox) trails the visible box by 0.2 seconds.
				-- Until 0.2 seconds have passed, it holds its starting angle.
				local lagged = phase - inst.SpinRate.Value * math.min(elapsed, 0.2)
				emitter.VisibleBox.CFrame = base * CFrame.Angles(math.rad(toAngle(phase)), 0, 0)
				emitter.CFrame = base * CFrame.Angles(math.rad(toAngle(lagged)), 0, 0)
			end)
		end
		-- Tween it to full, then activate!
		local tween = ts:Create(falseBox, TweenInfo.new(0.4, Enum.EasingStyle.Linear), {Transparency = 0.6})
		tween:Play()
		tween.Completed:Wait()
		tween:Destroy()
		hitbox.CanQuery = true
		hitbox.CanTouch = true
	else -- From an ENABLED state, disable the pipe.
		local emitter = inst.Pipe.Emitter
		emitter.VisibleBox.Decal.Transparency = 1
		-- Stop swinging, if applicable.
		if pipeSpins[inst] then
			pipeSpins[inst]:Disconnect()
			pipeSpins[inst] = nil
		end
		-- Disable smoke
		for i, v in ipairs(inst.Pipe.MainPart:GetDescendants()) do
			if v:IsA("ParticleEmitter") then
				v.Enabled = false
			end
		end
		-- Remove the previous leak particle, if present.
		if emitter:FindFirstChild("LeakParticle") then
			emitter.LeakParticle:Destroy()
		end
		emitter.Loop:Stop()
		emitter.Reform:Play()
		-- Destroy the hitbox if applicable.
		if emitter:FindFirstChild("LeakHitbox") then
			emitter.LeakHitbox.DisableHitbox:Fire()
		end
		if emitter.VisibleBox:FindFirstChild("FalseBox") then
			emitter.VisibleBox.FalseBox:Destroy()
		end
	end
	inst.Debounce.Value = false
end

function toggleFloor(inst, stat) -- Helper function
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end

	inst.Debounce.Value = true
	inst.Enabled.Value = stat
	if stat == true then -- From a DISABLED state, enable the pipe.
		oColors[inst] = {
			Color = inst.Cover.Color,
			Material = inst.Cover.Material,
			MaterialVariant = inst.Cover.MaterialVariant
		}
		local blinking = task.spawn(function()
			for i = 1, 11 do -- Looks familiar?
				inst.Cover.Color = Color3.new(1, 0, 0)
				inst.Cover.Material = Enum.Material.Neon
				task.wait(0.1)
				inst.Cover.Color = oColors[inst].Color
				inst.Cover.Material = oColors[inst].Material
				inst.Cover.MaterialVariant = oColors[inst].MaterialVariant
				task.wait(0.1)
			end
		end)
		-- Start sounds and effects
		inst.Cover.BreakWarn:Play()
		inst.Cover.BreakWarn2:Play()
		inst.Cover.BreakWarn3:Play()
		task.wait(2.2) -- 2.2 second windup

		-- There goes Hawaii, the island is gone!
		task.cancel(blinking)
		inst.Cover.Color = oColors[inst].Color
		inst.Cover.Material = oColors[inst].Material
		inst.Cover.MaterialVariant = oColors[inst].MaterialVariant
		inst.Cover.Break:Play()
		inst.Cover.Break2:Play()
		-- Make particles!
		inst.Cover.Center.Orange:Emit(5)
		inst.Cover.Center.Fire:Emit(5)
		inst.Cover.Center.Shockwave:Emit(1)
		inst.Cover.Center.Smoke:Emit(10)
		-- Add the explosion!
		local kaboom = rStorage.CombatItems.Hitbox:Clone()
		kaboom.Size = Vector3.new(10, 10, 10)
		kaboom.Anchored = true
		kaboom.Shape = Enum.PartType.Ball
		kaboom.Position = inst.Cover.Position
		kaboom.Material = Enum.Material.Neon
		kaboom:SetAttribute("Damage", 70)
		kaboom:SetAttribute("Parryable", false)
		kaboom:SetAttribute("PenalizeParry", true)
		kaboom:SetAttribute("KnockbackDirectionFixed", false)
		kaboom:SetAttribute("KnockbackAngle", 10)
		kaboom:SetAttribute("Knockback", 150)
		kaboom:SetAttribute("Debounce", 10000)
		kaboom:SetAttribute("HitTeammates",  true)
		kaboom.Owner.Value = inst
		kaboom.Color = Color3.new(1, 0.5, 0)
		kaboom.Transparency = 0.5
		kaboom.Parent = inst
		local trsTween = ts:Create(kaboom, TweenInfo.new(0.6, Enum.EasingStyle.Linear), {Transparency = 1})
		local sTween = ts:Create(kaboom, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = Vector3.new(20, 20, 20)})
		sTween:Play()

		inst.Cover.Transparency = 1
		inst.Cover.CanCollide = false
		inst.Cover.CanTouch = false
		inst.Cover.CanQuery = false
		-- Add the actual hitbox.
		local hitbox = rStorage.CombatItems.Hitbox:Clone()
		hitbox.Size = Vector3.new(17, 0.6, 15)
		hitbox.Transparency = 0.8
		hitbox.Material = Enum.Material.Neon
		hitbox.Anchored = true
		hitbox:SetAttribute("MercyTime", 0)
		hitbox.CFrame = inst.BottomFloor.CFrame
		hitbox.Position += Vector3.new(0, 0.6, 0)
		hitbox.Color = Color3.new(1, 0, 0)
		hitbox.Owner.Value = inst
		hitbox:SetAttribute("Parryable", false)
		hitbox:SetAttribute("PenalizeParry", false)
		hitbox:SetAttribute("Debounce", 3)
		hitbox:SetAttribute("Damage", 40)
		hitbox:SetAttribute("Knockback", 0)
		hitbox:SetAttribute("Uses", 99999)
		hitbox.Name = "FloorHitbox"
		hitbox.Parent = inst
		if inst.GroundObjects:FindFirstChild("Hitbox") then
			hitbox.Transparency = 1
		end
		-- Activate all items in the ground hazards.
		local ch = inst.GroundObjects:GetDescendants()
		for i = 1, #ch do
			if ch[i].ClassName == "Part" or ch[i].ClassName == "UnionOperation" or ch[i].ClassName == "MeshPart" then
				ch[i].Transparency = 0
				if ch[i]:FindFirstChild("OriginalTransparency") then
					ch[i].Transparency = ch[i].OriginalTransparency.Value
				end
			elseif ch[i].ClassName == "ParticleEmitter" then
				ch[i].Enabled = true
			end
			if i % 10 == 0 then
				task.wait()
			end
		end
		task.wait(0.4)
		kaboom.DisableHitbox:Fire()
		trsTween:Play()
		sTween:Destroy()
		task.wait(0.6)
		trsTween:Destroy()
	else -- From an ENABLED state, disable the pipe.
		-- Destroy the hitbox if applicable.
		local tween2 = nil
		if inst:FindFirstChild("FloorHitbox") then
			inst.FloorHitbox.DisableHitbox:Fire()
		end
		inst.Cover.Reform:Play()
		inst.Cover.Transparency = 0
		inst.Cover.CanCollide = true
		inst.Cover.CanTouch = true
		inst.Cover.CanQuery = true
		-- Deactivate all items in the ground hazards.
		local ch = inst.GroundObjects:GetDescendants()
		for i = 1, #ch do
			if ch[i].ClassName == "Part" or ch[i].ClassName == "UnionOperation" or ch[i].ClassName == "MeshPart" then
				ch[i].Transparency = 1
			elseif ch[i].ClassName == "ParticleEmitter" then
				ch[i].Enabled = false
			end
			if i % 10 == 0 then
				task.wait()
			end
		end
	end
	inst.Debounce.Value = false
end

-- BlastDoor weak-point hit detection (consolidated from the old standalone
-- HitManager script). State is tracked per-instance since this module
-- can manage many BlastDoor hazards at once.
local blastDoorHits = {} -- [inst] = {wPoints={}, activePoints={}, broken=false, gateOut=nil, gateFade=nil}

function scrambleBlastDoorPoints(inst)
	local data = blastDoorHits[inst]
	data.activePoints = {}
	local children = table.clone(data.wPoints)
	if #children == 0 then
		return nil
	end
	local randomIndex = math.random(1, #children)
	local randomPoint = children[randomIndex]
	table.insert(data.activePoints, randomPoint)
	randomPoint.Transparency = 0
	randomPoint:SetAttribute("Enabled", true)
end

function updateBlastDoorHitUIs(inst)
	local data = blastDoorHits[inst]
	if #data.activePoints == 0 and inst.Enabled.Value == true then -- BREAK
		inst.Debounce.Value = true
		inst.GuidePart.CanCollide = false
		inst.GuidePart.CanTouch = false
		inst.GuidePart.CanQuery = false
		if data.broken == false then
			data.broken = true
			inst.GuidePart.Break:Play()
			for i, v in ipairs(inst.Door:GetDescendants()) do
				if v:IsA("BasePart") then
					v.Transparency = 1
				end
				if v:IsA("SurfaceGui") then
					v.Enabled = false
				end
				if v:IsA("Decal") then
					v.Transparency = 1
				end
			end
			inst.GuidePart.Transparency = 0
			data.gateOut = ts:Create(inst.GuidePart, TweenInfo.new(0.1), {
				CFrame = inst.Targets.Closed.CFrame * CFrame.new(0, -6, 0) * CFrame.Angles(math.pi/2, 0, 0)
			})
			data.gateFade = ts:Create(inst.GuidePart, TweenInfo.new(1, Enum.EasingStyle.Linear), {Transparency = 1})
			data.gateOut:Play()
			data.gateFade:Play()
		end
		task.wait(1)
		data.gateOut:Destroy()
		data.gateFade:Destroy()
		inst.GuidePart.CFrame = inst.Targets.Open.CFrame
		regenBlastDoorPoints(inst, true)
		inst.Enabled.Value = false
		inst.Debounce.Value = false
	else
		inst.GuidePart.CanCollide = true
		for i, v in ipairs(inst.Door:GetDescendants()) do
			if v:IsA("BasePart") then
				v.Transparency = 0
			end
			if v:IsA("SurfaceGui") then
				v.Enabled = true
			end
			if v:IsA("Decal") then
				v.Transparency = 0
			end
		end
	end
	for i, point in ipairs(data.wPoints) do
		local ui = point:FindFirstChild("BillboardGui")
		if ui then
			ui.Enabled = point:GetAttribute("Enabled")
		end
		point.CanCollide = inst.GuidePart.CanCollide
		point.CanTouch = point.CanCollide
		point.CanQuery = point.CanCollide
	end
	inst.GuidePart.CanTouch = inst.GuidePart.CanCollide
	inst.GuidePart.CanQuery = inst.GuidePart.CanCollide
end

function regenBlastDoorPoints(inst, override)
	-- Only reset if it hasn't been shot down; a destroyed door stays destroyed.
	local data = blastDoorHits[inst]
	if data.broken and not override then
		return nil
	end
	if data.gateFade then data.gateFade:Cancel() end
	if data.gateOut then data.gateOut:Cancel() end

	data.activePoints = {}
	for i, point in ipairs(data.wPoints) do
		point:SetAttribute("Enabled", false)
		point.Transparency = 1
	end
	for i, v in ipairs(inst:GetDescendants()) do
		if v:IsA("BasePart") and v.Parent ~= inst.Targets and v.Name ~= "Label" and v.Name ~= "WeakPoint" and v.Name ~= "GuidePart" then
			v.Transparency = 0
		end
		if v:IsA("SurfaceGui") then
			v.Enabled = true
		end
		if v:IsA("Decal") then
			v.Transparency = 0
		end
	end
end

function playHazardSound(sound, target)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = target
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end

function onBlastDoorDamage(inst, obj)
	if type(obj) ~= "table" then return nil end -- WHAT
	if obj.HitPart == nil then
		return nil -- clank
	end
	local data = blastDoorHits[inst]
	if obj.HitPart.Name == "WeakPoint" then
		if obj.HitPart:GetAttribute("Enabled") == true then
			obj.HitPart:SetAttribute("Enabled", false)
			obj.HitPart.Transparency = 1
			playHazardSound(hazardAudio.BlastDoors.Hit, obj.HitPart)
			playHazardSound(hazardAudio.BlastDoors.DullHit, obj.HitPart)
			playHazardSound(hazardAudio.BlastDoors.DullHit2, obj.HitPart)
			playHazardSound(hazardAudio.BlastDoors.Steam, obj.HitPart)

			-- play broken VFX
			local vfx = rStorage.Particles.StructureCrit:Clone()
			vfx.CFrame = obj.HitPart.CFrame
			vfx.Parent = game.Workspace
			task.spawn(function()
				task.wait(1/30)
				for i, v in ipairs(vfx:GetDescendants()) do
					if v:IsA("ParticleEmitter") then
						v:Emit(v:GetAttribute("EmitCount") or 1)
					end
				end
				task.wait(29/30)
				vfx:Destroy()
			end)
		end
		local index = table.find(data.activePoints, obj.HitPart)
		if index then
			table.remove(data.activePoints, index)
		end
		updateBlastDoorHitUIs(inst)
	end
end

function initBlastDoorHits(inst)
	if blastDoorHits[inst] then
		return nil -- Already wired up
	end
	local data = {
		wPoints = {},
		activePoints = {},
		broken = false,
	}
	blastDoorHits[inst] = data

	for i, v in ipairs(inst:GetChildren()) do
		if v.Name == "WeakPoint" then
			table.insert(data.wPoints, v)
		end
	end
	inst.ChildAdded:Connect(function(v)
		if v.Name == "WeakPoint" then
			table.insert(data.wPoints, v)
		end
	end)

	local dm = (inst:FindFirstChild("CharacterHandler") and inst.CharacterHandler:FindFirstChild("DamageManager"))
	if dm then
		dm:WaitForChild("HitEventExternal").Event:Connect(function(obj)
			onBlastDoorDamage(inst, obj)
		end)
	end

	-- toggleBlastDoor is the only thing that changes Enabled now, so this
	-- mirrors the old standalone script listening for that change directly.
	inst.Enabled:GetPropertyChangedSignal("Value"):Connect(function()
		if inst.Enabled.Value == true then
			data.broken = false
			scrambleBlastDoorPoints(inst)
		else
			regenBlastDoorPoints(inst)
		end
		updateBlastDoorHitUIs(inst)
	end)

	if inst.Enabled.Value == true then
		scrambleBlastDoorPoints(inst)
	else
		regenBlastDoorPoints(inst)
	end
	updateBlastDoorHitUIs(inst)
end

function toggleBlastDoor(inst, stat)
	if inst:FindFirstChild("Targets") == nil then
		return nil
	end
	initBlastDoorHits(inst) -- Lazily wire up weak-point hit detection for this door.
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end

	inst.Debounce.Value = true
	if stat == true then -- From a DISABLED state, enable the roof.
		local blinking = task.spawn(function()
			for i = 1, 10 do -- Looks familiar?
				inst.Targets.WarnZone.Transparency = 0.5
				task.wait(0.1)
				inst.Targets.WarnZone.Transparency = 1
				task.wait(0.1)
			end
		end)
		-- Start sounds and effects

		inst.GuidePart.BreakWarn:Play()
		inst.GuidePart.BreakWarn2:Play()
		task.wait(2) -- 2 second windup
		inst.Enabled.Value = stat

		-- boom
		inst.GuidePart.BreakWarn2:Stop()

		task.cancel(blinking)
		inst.Targets.WarnZone.Transparency = 1
		inst.GuidePart.Fall1:Play()
		inst.GuidePart.Fall2:Play()
		-- Tween each part to its position.
		local tween = ts:Create(inst.GuidePart,
			TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{CFrame = inst.Targets.Closed.CFrame}
		)
		tween:Play()
		-- Create the CRUSH hitbox.
		local hitbox = rStorage.CombatItems.Hitbox:Clone()
		hitbox.Size = inst.Targets.WarnZone.Size
		hitbox:SetAttribute("MercyTime", 0)
		hitbox.CFrame = inst.Targets.Open.CFrame
		hitbox.Owner.Value = inst
		hitbox:SetAttribute("Parryable", false)
		hitbox:SetAttribute("PenalizeParry", false)
		hitbox:SetAttribute("Debounce", 99)
		hitbox:SetAttribute("Damage", 200)
		hitbox:SetAttribute("Uses", 99999)
		hitbox.Name = "CrushHitbox"
		hitbox.Parent = inst
		local tweenH = ts:Create(hitbox,
			TweenInfo.new(0.3, Enum.EasingStyle.Linear),
			{CFrame = inst.Targets.Closed.CFrame}
		)
		tweenH:Play()
		tween.Completed:Wait()

		tween:Destroy()
		hitbox.DisableHitbox:Fire()
	else -- From an ENABLED state, disable the pipe.
		inst.Enabled.Value = stat
		inst.GuidePart.Reform:Play()
		task.wait(0.5)
		-- Tween each part to its position.
		local tween = ts:Create(inst.GuidePart,
			TweenInfo.new(5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{CFrame = inst.Targets.Open.CFrame}
		)
		tween:Play()
		tween.Completed:Wait()
		tween:Destroy()
	end
	inst.Debounce.Value = false
end

function toggleHallway(inst, stat)
	if inst:FindFirstChild("TweenLocations") == nil then
		return nil
	end
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end

	inst.Debounce.Value = true
	inst.Enabled.Value = stat
	if stat == true then
		-- wip sfx
		inst.SoundPart.Buildup:Play()
		-- BOOM.
		local tweens = {}
		for i, part in ipairs(inst:GetChildren()) do
			if not (part:IsA("BasePart") or part:IsA("UnionOperation")) then
				continue
			end
			if inst.TweenLocations:FindFirstChild(part.Name) == nil then
				continue
			end
			if oPositions[part] == nil then -- Set original position
				oPositions[part] = part.CFrame
			end

			-- Start a tween
			local current = ts:Create(part, infoIn, {CFrame = inst.TweenLocations[part.Name].CFrame})
			current:Play()
			table.insert(tweens, current)
		end
		-- DEATH IN BLOOM.
		task.wait(1)
		inst.SoundPart.Buildup:Stop()
		inst.SoundPart.Crash:Play()
		-- Initiate any hitboxes and particles, if necessary
		if inst:FindFirstChild("Hitboxes") then
			for i, hitbox in ipairs(inst.Hitboxes:GetChildren()) do
				-- Make new hitboxes at those positions
				-- Inheriting any attributes
				local new = cItems.Hitbox:Clone()
				new.Size = hitbox.Size
				new.CFrame = hitbox.CFrame
				new.Owner.Value = inst
				new:SetAttribute("MercyTime", 0)
				new:SetAttribute("Parryable", false)
				new:SetAttribute("PenalizeParry", false)
				new:SetAttribute("Debounce", 99)
				new:SetAttribute("Damage", 35)
				new:SetAttribute("Uses", 99999)
				new.Name = "HallwayHitbox"
				new.Parent = inst
			end
		end
		if inst:FindFirstChild("Effects") then
			for i, effect in ipairs(inst.Effects:GetDescendants()) do
				if effect:IsA("ParticleEmitter") then
					effect.Enabled = true
				elseif effect:IsA("Sound") then
					effect:Play()
				elseif effect:IsA("BasePart") then
					effect.Transparency = effect:GetAttribute("TargetTransparency") or 0
				end
			end
		end
		task.wait(1)
		for i, tween in ipairs(tweens) do
			tween:Destroy()
		end
	else
		for i, part in ipairs(inst:GetChildren()) do
			if not (part:IsA("BasePart") or part:IsA("UnionOperation")) then
				continue
			end
			if part.Name == "HallwayHitbox" then
				part.DisableHitbox:Fire()
			end
			if inst.TweenLocations:FindFirstChild(part.Name) == nil then
				continue
			end
			if oPositions[part] == nil then
				continue
			end
			part.CFrame = oPositions[part]
		end
		if inst:FindFirstChild("Effects") then
			for i, effect in ipairs(inst.Effects:GetDescendants()) do
				if effect:IsA("ParticleEmitter") then
					effect.Enabled = false
				elseif effect:IsA("Sound") then
					effect:Stop()
				elseif effect:IsA("BasePart") then
					effect.Transparency = 1
				end
			end
		end
	end
	inst.Debounce.Value = false
end
function toggleWindow(inst, stat) -- Destructible
	if inst:FindFirstChild("Origin") == nil or inst:FindFirstChild("Break") == nil then
		return nil -- Necessary parts not in place
	end
	if inst.Enabled.Value == stat then -- Don't redo animations
		return nil
	end

	inst.Debounce.Value = true
	inst.Enabled.Value = stat
	if stat == true then
		-- Set up original opacities
		oOpacities[inst.Origin] = inst.Origin.Transparency
		for i, desc in ipairs(inst.Origin:GetDescendants()) do
			if pcall(function() desc.Transparency = desc.Transparency end) then
				oOpacities[desc] = desc.Transparency
			end
		end
		inst.Health.Value = inst.MaxHealth.Value
		inst.HealthBars.Value = 1
		destructibleConnections[inst] = inst.CharacterHandler.DamageManager.HitEventExternal.Event:Connect(function()
			-- Gradual glass breaking effect??

			-- Health logic
			if inst.Health.Value <= 0 or inst.HealthBars.Value == 0 then -- Break the window
				destructibleConnections[inst]:Disconnect() -- Only one break
				inst.Break.Transparency = 0
				-- Play break sounds
				inst.Origin.Break:Play()
				inst.Origin.Break2:Play()
				inst.Origin.Break3:Play()
				-- Make the origin transparent
				inst.Origin.CanCollide = false
				inst.Origin.CanTouch = false
				inst.Origin.CanQuery = false
				inst.Origin.Transparency = 1
				for i, desc in ipairs(inst.Origin:GetDescendants()) do
					if pcall(function() desc.Transparency = desc.Transparency end) then
						desc.Transparency = 1
					end
				end
				-- spin spin spin
				local tweenOut = ts:Create(inst.Break, TweenInfo.new(1), {
					Position = inst.Origin.CFrame * vector.create(0, 0, 50),
					Orientation = inst.Break.Orientation + vector.create(0, 0, -1000)
				})
				tweenOut:Play()
				tweenOut.Completed:Wait()
				tweenOut:Destroy()
				inst.Break.Transparency = 1
			end
		end)
	else
		if destructibleConnections[inst] then -- Clean up all functions
			destructibleConnections[inst]:Disconnect()
			destructibleConnections[inst] = nil
		end
		-- Unbreak the window
		inst.Origin.Regen:Play()
		local tweenBack = ts:Create(inst.Break, TweenInfo.new(0.5), {CFrame = inst.Origin.CFrame})
		tweenBack:Play()
		tweenBack.Completed:Wait()
		tweenBack:Destroy()
		inst.Break.Transparency = 1
		-- Make origin visible again
		inst.Origin.CanCollide = true
		inst.Origin.CanTouch = true
		inst.Origin.CanQuery = true
		if oOpacities[inst.Origin] then
			inst.Origin.Transparency = oOpacities[inst.Origin]
		end
		for i, desc in ipairs(inst.Origin:GetDescendants()) do
			if oOpacities[desc] then
				desc.Transparency = oOpacities[desc]
			end
		end
	end
	inst.Debounce.Value = false
end

-- GENERIC
function generic(inst, status)
	if inst.Debounce.Value == true then return nil end
	
	inst.Debounce.Value = true
	inst.Enabled.Value = status
	if status == true then
		-- Set origins
		if inst:FindFirstChild("TweenTargets") then
			for i, v in ipairs(inst.TweenTargets:GetChildren()) do
				local tweenPart = inst:FindFirstChild(v.Name)
				if oPositions[tweenPart] == nil then
					oPositions[tweenPart] = tweenPart.CFrame
				end
				
				-- Tween in
				task.delay(math.max(0, ((inst:FindFirstChild("WarnTime") and inst.WarnTime.Value) or 0) - ((inst:FindFirstChild("TweenTime") and inst.TweenTime.Value) or 0)), function()
					local tween = ts:Create(tweenPart,
						TweenInfo.new((inst:FindFirstChild("TweenTime") and inst.TweenTime.Value) or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{CFrame = v.CFrame}
					)
					tween:Play()
					tween.Completed:Wait()
					tween:Destroy()
				end)
			end
		end
		
		-- Warn time period if necessary
		if inst:FindFirstChild("WarnTime") ~= nil then -- Warn time period if necessary
			-- Play sound effects (warn)
			if inst:FindFirstChild("Sounds") then
				if inst.Sounds:FindFirstChild("WarnPart") then
					for i, v in ipairs(inst.Sounds.WarnPart:GetChildren()) do
						v:Play()
						task.delay(inst.WarnTime.Value, function() v:Stop() end)
					end
				end
			end
			task.wait(inst.WarnTime.Value)
		end
		
		-- Play sound effects (activation)
		if inst:FindFirstChild("Sounds") then
			if inst.Sounds:FindFirstChild("BreakPart") then
				for i, v in ipairs(inst.Sounds.BreakPart:GetChildren()) do
					v:Play()
				end
			end
		end
		-- Enable hitboxes and config
		if inst:FindFirstChild("Hitboxes") then
			if not inst:FindFirstChild("ActiveHitboxes") then
				local folder = Instance.new("Folder", inst)
				folder.Name = "ActiveHitboxes"
			end
			for i, v in ipairs(inst.Hitboxes:GetChildren()) do
				local clone = rStorage.CombatItems.Hitbox:Clone()
				clone.Anchored = true
				clone.Size = v.Size
				clone.CFrame = v.CFrame
				clone.Color = v.Color
				clone.Material = v.Material
				clone.Transparency = v:GetAttribute("Transparency") or 0.9
				
				for name, value in pairs(v:GetAttributes()) do
					clone:SetAttribute(name, value)
				end
				
				clone.Owner.Value = inst
				clone.Parent = inst.ActiveHitboxes
			end
		end
		
		-- Enable effects
		if inst:FindFirstChild("Debris") then
			for i, v in ipairs(inst.Debris:GetDescendants()) do
				if v:IsA("BasePart") then
					v.Transparency = v:GetAttribute("Transparency") or 0
				end
				if v:IsA("ParticleEmitter") then
					v.Enabled = true
				end
			end
		end
		if inst:FindFirstChild("Collisions") then
			for i, v in ipairs(inst.Collisions:GetChildren()) do
				if v:IsA("BasePart") then
					v.Transparency = v:GetAttribute("Transparency") or 0
					v.CanCollide = true
					v.CanTouch = true
					v.CanQuery = true
				end
			end
		end
	else
		-- Play sound effects
		if inst:FindFirstChild("Sounds") then
			if inst.Sounds:FindFirstChild("RegenPart") then
				for i, v in ipairs(inst.Sounds.RegenPart:GetChildren()) do
					v:Play()
				end
			end
		end
		-- Reset tweens
		if inst:FindFirstChild("TweenTargets") then
			for i, v in ipairs(inst.TweenTargets:GetChildren()) do
				if oPositions[inst[v.Name]] then
					inst[v.Name].CFrame = oPositions[inst[v.Name]]
				end
			end
		end
		-- Disable any hitboxes
		if inst:FindFirstChild("ActiveHitboxes") then
			for i, v in ipairs(inst.ActiveHitboxes:GetChildren()) do
				v.DisableHitbox:Fire()
			end
		end
		
		-- Disable effects
		if inst:FindFirstChild("Debris") then
			for i, v in ipairs(inst.Debris:GetDescendants()) do
				if v:IsA("BasePart") then
					v.Transparency = 1
				end
				if v:IsA("ParticleEmitter") then
					v.Enabled = false
				end
			end
		end
		if inst:FindFirstChild("Collisions") then
			for i, v in ipairs(inst.Collisions:GetDescendants()) do
				if v:IsA("BasePart") then
					v.Transparency = 1
					v.CanCollide = false
					v.CanTouch = false
					v.CanQuery = false
				end
			end
		end
	end
	inst.Debounce.Value = false
end

local binds = { -- A list of functions to toggle each hazard.
	["BrokenPipe"] = togglePipe,
	["BrokenFloor"] = toggleFloor,
	["FloorPipe"] = toggleFloorPipe,
	["BlastDoor"] = toggleBlastDoor,
	["BigHallway"] = toggleHallway,
	["Window"] = toggleWindow,
	["Generic"] = generic,
}

function module:ToggleHazard(inst, status)
	if typeof(inst) ~= "Instance" then
		if type(inst) == "string" then
			inst = hazards:FindFirstChild(inst) -- Find the instance
		else
			return nil -- Not an instance
		end
	end
	if not inst or inst.Parent ~= hazards then
		return nil -- Invalid hazard
	end
	-- more typechecks
	if inst:FindFirstChild("HazardType") == nil then
		return nil
	elseif inst.HazardType.ClassName ~= "StringValue" then
		return nil
	end
	if inst:FindFirstChild("Enabled") == nil then
		return nil
	elseif inst.Enabled.ClassName ~= "BoolValue" then
		return nil
	end
	if inst:FindFirstChild("Debounce") == nil then
		return nil
	elseif inst.Debounce.ClassName ~= "BoolValue" then
		return nil
	end
	
	-- Toggle hazard state
	if type(status) ~= "boolean" then
		status = not inst.Enabled.Value
	end

	-- Based on the hazard type, run the function lol
	task.spawn(function()
		if inst.Debounce.Value == true then
			repeat
				task.wait()
			until inst.Debounce.Value == false
		end
		if binds[inst.HazardType.Value] then
			binds[inst.HazardType.Value](inst, status)
		else -- Generic
			if inst.Enabled.Value ~= status and inst:FindFirstChildOfClass("Script") then
				inst.Debounce.Value = true -- Trust it to handle debounces
			end
			inst.Enabled.Value = status
		end
	end)
end

function module:ToggleGroup(name, status)
	local ch = hazards:GetChildren()
	for i = 1, #ch do
		if string.sub(ch[i].Name, 1, string.len(name)) == name then -- Starts with the group name
			module:ToggleHazard(ch[i], status)
		end
	end
end

function module:ToggleAllWithKeyword(keyword, status)
	local ch = hazards:GetChildren()
	for i = 1, #ch do
		if string.find(ch[i].Name, keyword) then -- Starts with the group name
			task.spawn(function()
				module:ToggleHazard(ch[i], status)
			end)
		end
	end
end
function module:ToggleAllOfClass(class, status)
	local ch = hazards:GetChildren()
	for i = 1, #ch do
		if ch[i]:FindFirstChild("HazardType") and ch[i].HazardType.Value == class then
			task.spawn(function()
				module:ToggleHazard(ch[i], status)
			end)
		end
	end
end

return module