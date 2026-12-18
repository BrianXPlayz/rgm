local db = {}
local char = script.Parent.Parent.Parent
local buff = require(game:GetService("ReplicatedStorage").Modules.Buffers)
local iInfo = require(game:GetService("ReplicatedStorage").Modules.Databases.CombatInfo)

local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
local start = 0
local secondPos = nil

const EFFECT_RADIUS = 2

function effects(perf, inst)
	task.spawn(function()
		-- Check if instance is welded (to see what to rotate effects to)
		local target = inst
		local instWeld = inst:FindFirstChildOfClass("WeldConstraint")
		if instWeld then
			if inst.Parent.ClassName == "Model" then
				target = inst.Parent.PrimaryPart
			elseif instWeld.Part0 == inst then
				target = instWeld.Part1
			else
				target = instWeld.Part0
			end
		end
		-- change attachment relative cframes
		script.Parent.PerfectParticlesRadial.CFrame = script.Parent.CFrame:ToObjectSpace(
			CFrame.new(script.Parent.Position, target.Position) * CFrame.new(0, 0, -EFFECT_RADIUS)
		)
		script.Parent.SourParticlesRadial.CFrame = script.Parent.PerfectParticlesRadial.CFrame
		
		if perf then
			if script.Parent:FindFirstChild("Perfect") == nil then
				local clonesound = script.Perfect:Clone()
				clonesound.Parent = script.Parent
				clonesound.Loaded:Wait()
			end
			local sound = script.Parent:FindFirstChild("Perfect")
			sound.PlayOnRemove = true
			task.wait(1/30)
			for i, v in ipairs(script.Parent.PerfectParticles:GetDescendants()) do
				v:Emit(v:GetAttribute("EmitCount") or 4)
			end
			for i, v in ipairs(script.Parent.PerfectParticlesRadial:GetDescendants()) do
				v:Emit(v:GetAttribute("EmitCount") or 1)
			end
			sound:Destroy()
			local clonesound = script.Perfect:Clone()
			clonesound.Parent = script.Parent
		else
			if script.Parent:FindFirstChild("Block") == nil then
				local clonesound = script.Block:Clone()
				clonesound.Parent = script.Parent
				clonesound.Loaded:Wait()
			end
			local sound = script.Parent:FindFirstChild("Block")
			sound.PlayOnRemove = true
			task.wait(1/30)
			for i, v in ipairs(script.Parent.SourParticles:GetDescendants()) do
				v:Emit(v:GetAttribute("EmitCount") or 4)
			end
			for i, v in ipairs(script.Parent.SourParticlesRadial:GetDescendants()) do
				v:Emit(v:GetAttribute("EmitCount") or 1)
			end
			sound:Destroy()
			local clonesound = script.Block:Clone()
			clonesound.Parent = script.Parent
		end
	end)
end

function refresh()
	start = 0
end
script.Parent.Parent.Refresh.Event:Connect(refresh)

function onTouch(hit)
	if db[hit] then return end
	db[hit] = true
	if hit:FindFirstChild("HitTeam").Value ~= char.HitTeam.Value then
		if hit:GetAttribute("Parryable") == true then
			script.Parent.Parent.Success.Value = true
			local dist = (hit.Position - script.Parent.Position).Magnitude
			local perfFlag = false
			if hit.Name == "Bullet" and hit:FindFirstChild("DisableHitbox") ~= nil then -- Projectile
				if dist > 1.5 then -- Perfect
					perfFlag = true
				end
			else -- Melee
				if start <= (0.15) then -- Perfect
					perfFlag = true
				end
			end
			effects(perfFlag, hit)
			if perfFlag == true then -- SWEET parry
				if hit.Name == "Bullet" then
					local targetCFrame = CFrame.new(hit.Position, hit.Position - hit.CFrame.lookVector)
					if script.Parent.Parent.Targeting.Value == true then
						targetCFrame = CFrame.new(hit.Position, plr.MouseHit.Value) * CFrame.Angles(0, math.rad(90), 0)
					end
					
					hit.CFrame = targetCFrame
					hit:SetAttribute("Speed", hit:GetAttribute("Speed") * 3)
					hit:SetAttribute("Damage", hit:GetAttribute("Damage") + 30)
					hit:SetAttribute("Hitstun", math.max(0, hit:GetAttribute("Hitstun")) + 0.75)
					hit:SetAttribute("NoHitstunScaling", true)
					hit.Material = Enum.Material.Neon
					hit.Color = Color3.new(0, 1, 1)
					if hit:FindFirstChild("Trail") then
						hit.Trail.Color = ColorSequence.new(Color3.new(0, 1, 1))
					end
					hit.Owner.Value = plr or char
					hit:SetAttribute("LinkedClient", false)
					if plr then
						iInfo:InitBulletInPlace(plr, hit)
					end
					
					-- Restart bullet
					if char:FindFirstChild("SurgeManager", true) then
						if hit.Revive:Invoke() then -- Revenge Parry
							char.CharacterHandler.SurgeManager.AddSurge:Fire(hit:GetAttribute("Speed")/10)
							char.CharacterHandler.SurgeManager.Popup:Fire("<b>- REVENGE Parry! (Projectile) [x0.5 SP]</b>", Color3.new(1, 1, 0), true)
							script.Parent.Revenge:Play()
						else
							char.CharacterHandler.SurgeManager.AddSurge:Fire(hit:GetAttribute("Speed")/5)
							char.CharacterHandler.SurgeManager.Popup:Fire("<b>+ PERFECT Parry! (Projectile)</b>", Color3.new(0, 1, 0.7), true)
						end
					end
				else
					if char:FindFirstChild("SurgeManager", true) then
						char.CharacterHandler.SurgeManager.AddSurge:Fire(30 + hit:GetAttribute("Damage")/3)
						char.CharacterHandler.SurgeManager.Popup:Fire("<b>+ PERFECT Parry! (Melee)</b>", Color3.new(0, 1, 0), true)
					end
					hit.DisableHitbox:Fire()
				end
				char.CharacterHandler.EffectsManager.Clear:Fire("Stun")
			else -- SOUR parry
				if hit.Name == "Bullet" and hit:FindFirstChild("DisableHitbox") ~= nil then
					if char:FindFirstChild("SurgeManager", true) then
						char.CharacterHandler.SurgeManager.AddSurge:Fire(hit:GetAttribute("Speed")/10)
						char.CharacterHandler.SurgeManager.Popup:Fire("<b>+ Parry! (Projectile)</b>", Color3.new(0.6, 1, 0.88), true)
					end
					hit.DisableHitbox:Fire()
				else
					if char:FindFirstChild("SurgeManager", true) then
						char.CharacterHandler.SurgeManager.AddSurge:Fire(15 + hit:GetAttribute("Damage")/6)
						char.CharacterHandler.SurgeManager.Popup:Fire("<b>+ Parry! (Melee)</b>", Color3.new(0.6, 1, 0.6), true)
					end
					hit.DisableHitbox:Fire()
				end
				char.CharacterHandler.EffectsManager.Clear:Fire("Stun")
			end
		end
		
		local theTarget = hit.Owner.Value
		if theTarget and theTarget.Parent == game:GetService("Players") then
			theTarget = theTarget.Character
		end
		
		if hit.Name ~= "Bullet" then
			char.Hitstop.Value = math.max(0.15, char.Hitstop.Value)
			if theTarget and theTarget:FindFirstChild("Hitstop") then
				theTarget.Hitstop.Value = math.max(0.15, char.Hitstop.Value)
			end
		end
		
		if hit.Owner.Value == plr then
			repeat
				task.wait()
			until hit.HitTeam.Value == char.HitTeam.Value
		end
		hit:SetAttribute("Parryable", false)
	end
	db[hit] = nil
end

function update(dt)
	if script.Parent.CanTouch == false then
		return nil
	end
	
	if char:FindFirstChild("Hitstop") and char.Hitstop.Value <= 0 then
		start += dt
	end
	
	local parts = game.Workspace:GetPartBoundsInRadius(script.Parent.Position, script.Parent.Size.X/2)
	for i = 1, #parts do
		if parts[i]:GetAttributes()["Parryable"] then
			if parts[i]:FindFirstChild("HitTeam") then
				onTouch(parts[i])
			end
		end
	end
end

game:GetService("RunService").Heartbeat:Connect(update)

script.Parent.Parent.ManualTrigger.Event:Connect(onTouch)