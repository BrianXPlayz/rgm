return function()

	local runService = game:GetService("RunService")
	local handler = script.Parent
	local char = handler.Parent
	local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
	local humanoid = char:FindFirstChild("Humanoid")
	local eManager = handler:WaitForChild("EffectsManager")

	local rStorage = game:GetService("ReplicatedStorage")
	local cTables = require(rStorage:WaitForChild("Modules"):WaitForChild("ValueTables"))
	local cValues = cTables:GetValue()

	-- Rates
	local normSpeed = 0.25
	local overSpeed = 1.2
	local drainRate = 0.04

	local flowPassiveMult = 0.5
	local flowBonusMult = 0.35 -- From damage doing, etc
	-- Rates end

	-- Base values
	local baseWalk = 16
	local baseJP = 31

	local last = os.clock()
	local diff = 0
	local current = 0
	local flowCurrent = 0

	local lastRank = 1
	local rankUp = 0
	local rTarget = 0

	const defaults = {
		{Name = "Flow", Type = "NumberValue"},
		{Name = "Surge", Type = "NumberValue"},
		{Name = "Stress", Type = "NumberValue"},
	}

	-- Reset values on spawn
	if plr == nil then
		plr = char
		-- Initiate values
		for i = 1, #defaults do
			if plr:FindFirstChild(defaults[i].Name) == nil then
				local val = Instance.new(defaults[i].Type)
				val.Name = defaults[i].Name
				val.Parent = plr
			end
		end
	end
	plr:WaitForChild("Surge").Value = 0
	plr:WaitForChild("Flow").Value = 100

	task.spawn(function()
		-- Disable default health regen, if present
		local hpCheck
		local function check(part)
			if part.Name == "Health" and part:IsA("Script") then
				part:Destroy()
				if hpCheck then
					hpCheck:Disconnect()
				end
			end
		end

		for i, v in pairs(char:GetChildren()) do
			check(v)
		end
		hpCheck = char.ChildAdded:Connect(check)
	end)

	function updateSurge() -- Speed updating
		if script.Enabled.Value == false then
			return
		end
		
		-- Figure out how much time has passed
		diff = os.clock() - last
		last = os.clock()
		current = 0
		flowCurrent = 0

		humanoid = char:FindFirstChild("Humanoid")
		if char ~= nil then -- Add based on speed
			if humanoid ~= nil then -- Check if character is alive
				if humanoid:GetState() ~= Enum.HumanoidStateType.Dead and handler.StateManager.ActionStates.CanSurgeGain.Value == true then -- Check if character is alive 2
					local actualSpeed = Vector3.new(
						char.PrimaryPart.AssemblyLinearVelocity.X,
						char.PrimaryPart.AssemblyLinearVelocity.Y * 0.5,
						char.PrimaryPart.AssemblyLinearVelocity.Z).Magnitude
					local first80 = math.clamp(actualSpeed, 0, 80) -- For normal speed
					local flowClamp = math.clamp(actualSpeed, 60, 80) -- Used for Flow calculations
					local overflow = math.max(actualSpeed - 100, 0) -- For overspeed

					if overflow > 0 then
						current = current + (overflow * overSpeed * diff) -- Overspeed contribution
					end
					current = current + (first80 * normSpeed * diff) -- Normal speed contribution

					-- Flow Calculations
					if overflow > 0 then
						flowCurrent = flowCurrent + (overflow * overSpeed * diff) -- Overspeed contribution
					end
					flowCurrent = flowCurrent + (flowClamp * normSpeed * diff) -- Normal speed contribution
				end
			end

			-- Surge doesn't decay or passively grow during cutscenes
			if handler.StateManager.ActionStates.CanSurgeGain.Value == false then
				current = 0 -- Reset passive gains
				flowCurrent = 0
			end
			if handler.StateManager.ActionStates.CanSurgeDecay.Value == true then
				-- Passive drain
				current = current - (plr.Surge.Value * drainRate * diff)
			end
			plr.Surge.Value = math.clamp(plr.Surge.Value + current, 0, cValues.SurgeCap)

			if flowCurrent > 0 then
				if plr.Flow.Value + (flowCurrent * flowPassiveMult) > 100 then
					plr.Flow.Value = 100
				else
					plr.Flow.Value += (flowCurrent * flowPassiveMult)
				end
			end

			if humanoid ~= nil then -- Now, apply effects based on Surge
			--[[
			if humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
				if char:FindFirstChild("HealthBars") then
					if char.StaminaBars.Value > 0 then
						char.Stamina.Value = math.min(char.Stamina.Value + (plr.Surge.Value * currentBracket["Heal"] * diff), char.MaxStamina.Value)
					else
						char.Health.Value = math.min(char.Health.Value + (plr.Surge.Value * currentBracket["Heal"] * diff), char.MaxHealth.Value)
					end
				else
					humanoid.Health = humanoid.Health + (plr.Surge.Value * currentBracket["Heal"] * diff)
				end
				eManager.Speed.Base.Value = baseWalk + (plr.Surge.Value * currentBracket["Speed"])
			else
				plr.Surge.Value = 0
				plr.Flow.Value = 100
			end
			]]
			else
				plr.Surge.Value = 0
				plr.Flow.Value = 100
			end

			if char.PrimaryPart and char.PrimaryPart:FindFirstChild("StatusUI") then
				char.PrimaryPart.StatusUI.Content.HealthBars.Flow.Visible = true
				char.PrimaryPart.StatusUI.Content.HealthBars.Flow.Bar.Size = UDim2.new(plr.Flow.Value / 100, 0, 1, 0)
			end
		elseif plr then
			plr.Surge.Value = 0
			plr.Flow.Value = 100
		end
	end

	runService.Heartbeat:Connect(updateSurge)

	function addSurge(value)
		if script.Enabled.Value == false then
			return
		end
		
		humanoid = char:FindFirstChild("Humanoid")
		if char ~= nil then -- Add based on speed
			if humanoid ~= nil then -- Check if character is alive
				if humanoid.Health > 0 and handler.StateManager.ActionStates.CanSurgeGain.Value == true and value > 0 then -- Check if character is alive 2
					plr.Surge.Value = math.clamp(plr.Surge.Value + value, 0, cValues.SurgeCap)
					if value > 0 then
						if plr.Flow.Value + (value * flowBonusMult) > 100 then
							plr.Flow.Value = 100
						else
							plr.Flow.Value += (value * flowBonusMult)
						end
					end
				end
			end
		end
	end

	script.AddSurge.Event:Connect(addSurge)

	function removeSurge(value)
		if script.Enabled.Value == false then
			return
		end
		
		humanoid = char:FindFirstChild("Humanoid")
		if char ~= nil then -- Add based on speed
			if humanoid ~= nil then -- Check if character is alive
				if humanoid.Health > 0 and value > 0 then -- Check if character is alive 2
					plr.Surge.Value = math.clamp(plr.Surge.Value - value, 0, cValues.SurgeCap)
				end
			end
		end
	end

	script.RemoveSurge.Event:Connect(removeSurge)

	function setSurge(value)
		if script.Enabled.Value == false then
			return
		end
		
		humanoid = char:FindFirstChild("Humanoid")
		if char ~= nil then -- Add based on speed
			if humanoid ~= nil then -- Check if character is alive
				if humanoid.Health > 0 then -- Check if character is alive 2
					plr.Surge.Value = value
				end
			end
		end
		plr.Surge.Value = math.clamp(value, 0, cValues.SurgeCap)
	end

	script.SetSurge.Event:Connect(setSurge)

	function sendPopup(text, color, addChain)
		if script.Enabled.Value == false then
			return
		end
		
		if addChain == nil then
			addChain = false
		end
		if addChain == true then
			plr.Chain.Value = plr.Chain.Value + 1
		end
		if plr.ClassName == "Player" then
			rStorage.Events.Style.Popup:FireClient(plr, text, color, addChain)
		end
	end

	script.Popup.Event:Connect(sendPopup)

	-- CHAIN/STREAK TRACKING
	function onHit(obj)
		if script.Enabled.Value == false then
			return
		end
		
		if obj.Lethal == true then
			plr.Streak.Value = plr.Streak.Value + 1
		end
		if obj.Damage > 0 then
			plr.Chain.Value = plr.Chain.Value + 1
		end
	end

	char:WaitForChild("CharacterHandler"):WaitForChild("DamageManager"):WaitForChild("CreditDamage").Event:Connect(onHit)

end