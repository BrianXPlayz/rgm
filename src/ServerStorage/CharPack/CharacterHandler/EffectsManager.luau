--[[
THE EFFECTS CALCULATIONS AND STUFF

For each stackable effect the base value is stored, first all CONSTANT values
are added to the base value, then the multiplier gets all of the ADD values
added to it, then the multiplier is multiplied by all of the MULTIPLY values
multiplied with each other, finally the base is multiplied by the multiplier
to get the TRUE value.

tl;dr:

base = base + (sum of constants)
multiplier = 1
multiplier = multiplier + (sum of adds)
for i = 1, #multipliers do
	multiplier = multiplier * multipliers[i]
end

base = base * multiplier

PLEASE read the documentation in the Grimoire of Shameimaru.
https://docs.google.com/document/d/1mkIQ-bnRRadJZZqKKPQxKTVnehPM0oijG1xU_cnDGbU/edit?usp=sharing
]]--

return function()
	local folder = game:GetService("ReplicatedStorage").Effects
	const loader = script.Parent
	local sManager = loader.StateManager

	const function inflictEffect(effect, intensity, duration, owner)
		if folder:FindFirstChild(effect) ~= nil then -- Checks if effect exists
			if folder:FindFirstChild(effect).ClassName == "Script" then -- Checks if effect is a script
				local original = folder:FindFirstChild(effect)
				-- Check for duplicates
				if original.StackType.Value ~= "None" then -- Stacking is in effect
					if script.EffectScripts:FindFirstChild(effect) ~= nil then -- There's a duplicate
						local current = script.EffectScripts:FindFirstChild(effect)
						if original.StackType.Value == "Merge" then -- ???
							current.Intensity.Value = current.Intensity.Value + intensity
							current.Duration.Value = math.max(duration, current.Duration.Value)
							current.InitialDuration.Value = math.max(duration, current.InitialDuration.Value)
						elseif original.StackType.Value == "Craft" then -- Minecraft system
							current.Intensity.Value = math.max(intensity, current.Intensity.Value)
							current.Duration.Value = math.max(duration, current.Duration.Value)
							current.InitialDuration.Value = math.max(duration, current.InitialDuration.Value)
						end
					else -- No duplicates, no logic
						local clone = original:Clone()
						clone.Intensity.Value = intensity
						clone.Duration.Value = duration
						clone.InitialDuration.Value = duration
						clone.Parent = script.EffectScripts
						if clone:FindFirstChild("Owner") then
							clone.Owner.Value = owner
						end
						clone.Enabled = true
					end
				else -- No stacking, no logic
					local clone = original:Clone()
					clone.Intensity.Value = intensity
					clone.Duration.Value = duration
					clone.InitialDuration.Value = duration
					clone.Parent = script.EffectScripts
					if clone:FindFirstChild("Owner") then
						clone.Owner.Value = owner
					end
					clone.Enabled = true
				end
			end
		end
	end

	script.Inflict.Event:Connect(inflictEffect)

	const function clearEffect(target)
		local targets = {}
		if type(target) == "string" then -- ONE target
			table.insert(targets, target)
		elseif type(target) == "table" then -- MULTIPLE targets
			targets = target
		end

		for i = 1, #targets do
			if script.EffectScripts:FindFirstChild(targets[i]) ~= nil then -- Found target!
				local found = script.EffectScripts:FindFirstChild(targets[i])
				found.Duration.Value = 0 -- JUST. IN. CASE.
			end
		end
	end

	script.Clear.Event:Connect(clearEffect)

	const function clearAll()
		local targets = script.EffectScripts:GetChildren()

		for i = 1, #targets do
			targets[i].Duration = 0 -- JUST. IN. CASE.
		end
	end

	script.ClearAll.Event:Connect(clearAll)

	const loader = script.Parent
	const char = loader.Parent

	local mController = nil
	if game:GetService("Players"):GetPlayerFromCharacter(char) then
		mController = loader:WaitForChild("MomentumController") -- Delays so all references are okay
	end

	local humanoid = char:FindFirstChild("Humanoid")

	local checkFolders = {
		script.Speed, -- Walkspeed
		script.Jump, -- Jump power
	}

	const function update(folder) -- Update actual stats
		if humanoid == nil then
			humanoid = char:FindFirstChild("Humanoid")
		end

		local values = folder:GetChildren()
		local base = folder.Base.Value
		local adds = 1
		local multis = 1
		for i = 1, #values do
			if values[i].Name == "Constant" then
				base = base + values[i].Value
			elseif values[i].Name == "Add" then
				adds = adds + values[i].Value
			elseif values[i].Name == "Multiply" then
				multis = multis * values[i].Value
			end
		end

		folder.True.Value = base * adds * multis

		if humanoid then
			if folder.Name == "Speed" then
				if loader:FindFirstChild("MomentumController") then
					if loader.StateManager.ActionStates.CanMove.Value == true then
						loader.MomentumController.InitialTopSpeed.Value = folder.True.Value
					else
						loader.MomentumController.InitialTopSpeed.Value = 0
					end
				else
					if loader.StateManager.ActionStates.CanMove.Value == true then
						char.Humanoid.WalkSpeed = folder.True.Value
					else
						char.Humanoid.WalkSpeed = 0
					end
				end
			elseif folder.Name == "Jump" then
				if loader.StateManager.ActionStates.CanMove.Value == true then
					char.Humanoid.JumpPower = folder.True.Value
				else
					char.Humanoid.JumpPower = 0
				end
			end
		end
	end

	for i = 1, #checkFolders do -- Links EVERYTHING
		checkFolders[i].ChildAdded:Connect(function(child)
			update(checkFolders[i])
			child.Changed:Connect(function()
				update(checkFolders[i])
			end)
		end)
		checkFolders[i].ChildRemoved:Connect(function()
			update(checkFolders[i])
		end)
		checkFolders[i].Base.Changed:Connect(function()
			update(checkFolders[i])
		end)

		update(checkFolders[i])
	end

	local aStates = loader.StateManager.ActionStates:GetChildren()
	for i = 1, #aStates do
		aStates[i].Changed:Connect(function()
			for i = 1, #checkFolders do
				update(checkFolders[i])
			end
		end)
	end

	const function checkDamage(damage)
		local folder = script.Damage
		local values = folder:GetChildren()
		local base = damage
		local adds = 1
		local multis = 1
		for i = 1, #values do
			if values[i].Name == "Constant" then
				base = base + values[i].Value
			elseif values[i].Name == "Add" then
				adds = adds + values[i].Value
			elseif values[i].Name == "Multiply" then
				multis = multis * values[i].Value
			end
		end
		return base * adds * multis
	end

	script.CalculateDamage.OnInvoke = checkDamage

	const function checkKB(kb)
		local folder = script.Knockback
		local values = folder:GetChildren()
		local base = kb
		local adds = 1
		local multis = 1
		for i = 1, #values do
			if values[i].Name == "Constant" then
				base = base + values[i].Value
			elseif values[i].Name == "Add" then
				adds = adds + values[i].Value
			elseif values[i].Name == "Multiply" then
				multis = multis * values[i].Value
			end
		end
		return base * adds * multis
	end

	script.CalculateKnockback.OnInvoke = checkKB
end