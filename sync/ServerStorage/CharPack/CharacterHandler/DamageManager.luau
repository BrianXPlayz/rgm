return function()
	const loader = script.Parent
	const char = loader.Parent

	local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
	local ts = game:GetService("TweenService")
	local cValues = require(game:GetService("ReplicatedStorage").Modules.ValueTables):GetValue()
	local combatInfo = require(game:GetService("ReplicatedStorage").Modules.Databases.CombatInfo)

	local lastTime = os.clock()
	local lastOwner = nil
	local lastDamage = nil
	local processing = false -- Data safety

	local groups = { -- Groups of hitboxes that still exist.
		-- For any group, a hit can only land when the last debounce has expired.
		-- When Objects is empty the table is destroyed
	--[[
	[GroupName] = {
		Objects = {},
		NextHit = os.clock(),
	}
	]]
	}
	local hitRequests = {
		-- A list of all hitboxes that connected on THIS frame by owner
	--[[
	[Owner] = {
		[1] = { -- priority level
			{
				Owner = blahblahblah,
				Effects = blahblahblah,
				etc.
			},
			{
				
			},
		}
	}
	]]
		Universal = {

		}
	}

	local rng = Random.new()
	function linkHitbox(obj, group, subgroup, frame)
		local id = rng:NextNumber()
		if groups[group] == nil then -- Initialize the group
			groups[group] = {}
			subgroup = 1
		end
		if groups[group][subgroup] == nil then
			groups[group][subgroup] = { -- Subgroups if necessary
				Objects = {},
				NextHit = frame + obj:GetAttribute("Debounce"),
				EndFrame = false,
				ID = id,
			}
		end
		-- Add the hitbox as an object
		table.insert(groups[group][subgroup].Objects, obj)

		local endFrame = nil
		local function unLink(final)
			-- Cleanup if groups[group] still exists
			if groups[group] then
				-- Sync to nearest frame
				game:GetService("RunService").Heartbeat:Wait()
				endFrame = os.clock()

				-- Reassign the subgroup if necessary
				local tsg = nil -- Target subgroup
				for i, the in ipairs(groups[group]) do
					if the.ID == id then
						tsg = i
						break
					end
				end
				if tsg == nil then -- Cleanup already done
					return nil
				end
				subgroup = tsg

				local index = table.find(groups[group][subgroup].Objects, obj)
				if index then -- Remove the hitbox from the group if it exists
					table.remove(groups[group][subgroup].Objects, index)
				end
				if #(groups[group][subgroup].Objects) == 0 then
					if final then -- Hitbox destroyed
						table.remove(groups[group], subgroup)
					else
						groups[group][subgroup].EndFrame = endFrame
					end
				end
			end
		end

		obj.Destroying:Once(function()
			unLink(true)
		end)
		obj:WaitForChild("DisableHitbox").Event:Once(unLink)
		obj:WaitForChild("StopConnections").Event:Once(unLink)
	end

	local billboard = nil
	local flash = nil
	local info = TweenInfo.new(0.15)
	function updateUI(force)
		if char.PrimaryPart == nil then
			return
		end
		billboard = char.PrimaryPart:FindFirstChild("StatusUI")
		if billboard == nil then
			return -- No billboard to update
		elseif char:FindFirstChild("Head") == nil and char:GetAttribute("ShowHealth") ~= true then
			billboard:Destroy()
			return -- no billboard
		end
		billboard.Enabled = true

		local content = billboard.Content.HealthBars
		local stati = {}
		local current = "Health"
		if plr then
			stati["Health"] = {char.Humanoid.Health, char.Humanoid.MaxHealth, 1}
			for i = 1, 3 do
				if stati[current][i] <= 0.001 then
					continue -- No need to show 0 or 0.001
				end

				-- The closer you are to death, the less it is rounded
				local precision = math.max(math.ceil(math.log(stati[current][i], 0.1) + 1), 0)
				stati[current][i] = math.ceil(stati[current][i] * 10^precision)/10^precision
			end
		else
			for i, hType in ipairs(cValues.HealthTypes) do
				-- Set values for each health type
				stati[hType] = {100, 100, 1}
				if char:FindFirstChild(hType) then
					stati[hType][1] = char[hType].Value
				end
				if char:FindFirstChild("Max"..hType) then
					stati[hType][2] = char["Max"..hType].Value
				end
				if char:FindFirstChild(hType.."Bars") then
					stati[hType][3] = char[hType.."Bars"].Value
					if char[hType.."Bars"].Value > 0 then
						current = hType -- Most prioritized active health bar
					end

					-- Overlay on health bar showing # of health bars left of each type
					billboard.Content.HealthBars.HP.BarsLeft[hType].Visible = (char[hType.."Bars"].Value > 1)
					billboard.Content.HealthBars.HP.BarsLeft[hType].Count.Text = "x"..tostring(char[hType.."Bars"].Value)
				end

				for i = 1, 3 do
					if stati[hType][i] <= 0.001 then
						continue -- No need to show 0 or 0.001
					end

					local precision = math.max(math.ceil(math.log(stati[hType][i], 0.1) + 1), 0)
					stati[hType][i] = math.ceil(stati[hType][i] * 10^precision)/10^precision
				end
			end
		end
		billboard.Content.PlayerInfo.Status.Text = string.format("<b>%*</b>/<font size='50'>%* %*</font>", stati[current][1], stati[current][2], cValues.HealthInfos[current].Abbreviation)
		-- Set gradients
		for i, grad in pairs(billboard.Content.PlayerInfo.Status:GetChildren()) do
			grad.Enabled = (grad.Name == current)
		end
		content.HP.BackgroundTransparency = 1

		local targetColor = Color3.fromRGB(255, 55, 55)
		content.HP.Bar.Size = UDim2.new(stati[current][1]/stati[current][2], 0, 1, 0)

		if not plr then
			if current == "Stamina" then
				targetColor = Color3.fromRGB(155, 255, 255)
				content.HP.BackgroundColor3 = Color3.fromRGB(155, 0, 0)
				if char.StaminaBars.Value > 1 then
					content.HP.BackgroundTransparency = 0.5
					content.HP.BackgroundColor3 = Color3.fromRGB(0, 155, 155)
				elseif char.HealthBars.Value > 1 then
					content.HP.BackgroundTransparency = 0.5
				end
			elseif current == "Health" then
				targetColor = Color3.fromRGB(255, 55, 55)
				content.HP.BackgroundColor3 = Color3.fromRGB(155, 0, 0)
				if char.HealthBars.Value > 1 then
					content.HP.BackgroundTransparency = 0.5
				end
			end
		end

		if force then -- tween HP bar to flash
			if flash then
				flash:Destroy()
			end
			content.HP.Bar.BackgroundColor3 = Color3.new(1, 1, 1)
			local origin = ts:Create(content.HP.Bar, info, {BackgroundColor3 = targetColor})
			flash = origin
			flash:Play()
			task.wait(0.15)
			if flash == origin then -- Cleanup
				flash:Destroy()
			end
		else
			content.HP.Bar.BackgroundColor3 = targetColor
		end
	end

	function processHit(obj)
		lastOwner = obj.Owner
		lastDamage = obj.Damage
		lastTime = os.clock()

		local basedamage = obj.Damage
		local lethal = false
		-- Calculate damage from effects
		local realdamage = loader.EffectsManager.CalculateDamage:Invoke(basedamage)
		if obj.IgnoreEffects then
			realdamage = basedamage
		end
		local recordeddamage = realdamage

		-- Check if damage is lethal
		if plr then
			if char.Humanoid.Health <= realdamage then
				recordeddamage = char.Humanoid.Health
				lethal = true
			else
				char.Humanoid.Health = char.Humanoid.Health - realdamage
			end
		elseif char:FindFirstChild("StaminaBars") and char:FindFirstChild("HealthBars") then
			if char.StaminaBars.Value > 0 then -- Actually take damage
				if char.Stamina.Value - realdamage < 0.0000000001 then
					recordeddamage = char.Stamina.Value
					if char.StaminaBars.Value == 1 then
						char.Stamina.Value = 0
					else
						char.Stamina.Value = char.MaxStamina.Value
					end
					char.StaminaBars.Value = char.StaminaBars.Value - 1
				else
					char.Stamina.Value = char.Stamina.Value - realdamage
				end
			else
				if char.Health.Value <= realdamage then
					recordeddamage = char.Health.Value
					if char.HealthBars.Value == 1 then
						char.Health.Value = 0
						lethal = true
					else
						char.Health.Value = char.MaxHealth.Value
					end
					char.HealthBars.Value = char.HealthBars.Value - 1
				else
					char.Health.Value = char.Health.Value - realdamage
				end
			end
		end

		if lethal == true then -- Death save
			local result = false
			task.spawn(function()
				result = script.DeathOverride:Invoke()
			end)
			task.wait() -- Wait just in case

			if result == true then -- Death overriden!
				recordeddamage -= 0.01
				realdamage = recordeddamage
				lethal = false
			end
		end

		-- Knockback/hitstun
		if obj.Hitbox then
			local box = obj.Hitbox
			local stateManager = loader:FindFirstChild("StateManager")
			local stunTime = nil
			if box:GetAttribute("Hitstun") >= 0 then
				stunTime = box:GetAttribute("Hitstun")
			end
			if box:GetAttribute("Knockback") > 0 and stateManager then
				local dir = nil
				if box:GetAttribute("KnockbackDirectionFixed")== true then -- When fixed, uses only the direction of the hitbox
					dir = box.CFrame
				else
					local scrNoY = Vector3.new(box.Position.X, 0, box.Position.Z)
					local primNoY = Vector3.new(char.PrimaryPart.Position.X, 0, char.PrimaryPart.Position.Z)
					dir = CFrame.new(scrNoY, primNoY)
					if (scrNoY - primNoY).Magnitude < 0.001 then -- Prevents a nan component
						dir = box.CFrame
					end
				end
				local kaboom = (dir * CFrame.Angles(math.rad(box:GetAttribute("KnockbackAngle")), 0, 0))
				if box:GetAttribute("KnockbackPartVelPercent") > 0 then
					kaboom += (box.AssemblyLinearVelocity * box:GetAttribute("KnockbackPartVelPercent"))
				end
				
				stateManager.Knockback:Fire(kaboom.LookVector, box:GetAttribute("Knockback"), box.HitTeam.Value, stunTime, box:GetAttribute("NoHitstunScaling"))
			elseif stunTime then
				stateManager.Hitstun:Fire(stunTime, "Hitstun", box:GetAttribute("NoHitstunScaling"))
			end
		end
		if loader:FindFirstChild("SurgeManager") then
			if lethal == true then
				loader.SurgeManager.SetSurge:Fire(0)
				loader.SurgeManager.Enabled.Value = false
			else
				loader.SurgeManager.RemoveSurge:Fire(recordeddamage)
			end

			if char.Humanoid.Health / char.Humanoid.MaxHealth > 0.2 and (char.Humanoid.Health - recordeddamage) / char.Humanoid.MaxHealth <= 0.2 then -- DANGER popup
				loader.SurgeManager.Popup:Fire("<b>- Danger!</b>", Color3.new(1, 0, 0))
			end
		end

		if lethal == true then -- kablammers
			if plr then
				char.Humanoid.Health = -900
				char.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
				repeat
					char.Humanoid.Health = -900
					char.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
					task.wait()
				until char.Humanoid:GetState() == Enum.HumanoidStateType.Dead and char.Humanoid.Health <= 0
			else -- let things go in their own hands
				loader.DeathManager.Died:Fire()
			end
		end

		obj.Lethal = lethal

		if obj.Owner ~= nil then -- There is an owner to credit
			if obj.Owner.Parent == game:GetService("Players") then -- Owner is a player
				obj.Owner.Character.CharacterHandler.DamageManager.CreditDamage:Fire(obj)
				if plr == nil and char:GetAttribute("Immobile") ~= true and char.PrimaryPart and char.PrimaryPart.Anchored == false then -- Character is an NPC
					task.spawn(function()
						local connect = game:GetService("RunService").Heartbeat:Connect(function()
							char.Archivable = true
							char.PrimaryPart:SetNetworkOwner(obj.Owner)
						end)
						task.wait(0.1)
						connect:Disconnect()
					end)
				end
			else -- Owner is an NPC
				if obj.Owner:FindFirstChild("CharacterHandler") ~= nil then
					obj.Owner.CharacterHandler.DamageManager.CreditDamage:Fire(obj)
				end
			end
		end

		-- Inflict effects
		if type(obj.Effects) == "table" then -- Show the icon
			if #obj.Effects > 0 then
				for i = 1, #obj.Effects do -- Inflict effects
					loader.EffectsManager.Inflict:Fire(obj.Effects[i][1], obj.Effects[i][2], obj.Effects[i][3])
				end
			end
		end
		-- Make the damage marker
		if basedamage > 0 then
			local hitMarker = game:GetService("ReplicatedStorage").CombatItems.DamagePopup:Clone()
			hitMarker.BaseDamage.Value = basedamage
			hitMarker.Damage.Value = realdamage
			if basedamage ~= realdamage then -- Switch GUI
				hitMarker.BillboardGui.CompoundDamage.Visible = true
				hitMarker.BillboardGui.Damage.Visible = false
				hitMarker.BillboardGui.CompoundDamage.BaseDamage.Text = tostring(math.floor(basedamage * 10) / 10)
				hitMarker.BillboardGui.CompoundDamage.Damage.Text = tostring(math.floor(realdamage * 10) / 10)
			else -- Switch GUI
				hitMarker.BillboardGui.CompoundDamage.Visible = false
				hitMarker.BillboardGui.Damage.Visible = true
				hitMarker.BillboardGui.Damage.Text = tostring(math.floor(realdamage * 10) / 10)
			end
			if type(obj.Effects) == "table" then -- Show the icon
				if #obj.Effects > 0 then
					local info = combatInfo:GetEffectInfo(obj.Effects[1][1])
					if info ~= nil then
						hitMarker.BillboardGui.Effect.Image = info.Image
					else -- No effect
						hitMarker.BillboardGui.Effect.Image = ""
					end
				else
					hitMarker.BillboardGui.Effect.Image = ""
				end
			else -- No effect
				hitMarker.BillboardGui.Effect.Image = ""
			end
			if obj.Position ~= nil then -- Specific position
				hitMarker.Position = obj.Position
			else -- Auto inflict based on owner
				hitMarker.Position = char.PrimaryPart.Position
			end
			hitMarker.Parent = game.Workspace
		end

		-- Update the billboards
		task.spawn(function()
			updateUI(true)
		end)

		-- Play a sound if applicable
		if obj.Hitbox and obj.Hitbox:FindFirstChild("Script") then
			local sound = obj.Hitbox.Script.HitSound:Clone()
			sound.Parent = char.PrimaryPart
			sound.PlayOnRemove = true
			if obj.Hitbox:GetAttribute("PitchCorrection") == true then
				if char:FindFirstChild("StaminaBars") then -- Hit an NPC
					if char.StaminaBars.Value > 0 then
						sound.PlaybackSpeed = (1 - (char.Stamina.Value - realdamage)/char.MaxStamina.Value) + 1
					else
						sound.PlaybackSpeed = (1 - (char.Health.Value - realdamage)/char.MaxHealth.Value) + 1
					end
				elseif char:FindFirstChild("Humanoid") then -- Hit a player
					local humanoid = char:FindFirstChild("Humanoid")
					sound.PlaybackSpeed = (1 - (humanoid.Health - realdamage)/humanoid.MaxHealth) + 1
				end
			end

			task.spawn(function()
				task.wait(1/30)
				sound:Destroy()
			end)
		end

		-- Counter/Punish effects
		local effect = nil
		if obj.State == "Startup" then
			effect = game:GetService("ReplicatedStorage").Particles.Counter:Clone()
		elseif obj.State == "Recovery" or obj.State == "Attacking" then
			effect = game:GetService("ReplicatedStorage").Particles.PunishCounter:Clone()
		end
		if effect then
			effect.CFrame = char.PrimaryPart.CFrame
			local weld = Instance.new("WeldConstraint")
			weld.Parent = char.PrimaryPart
			weld.Part0 = char.PrimaryPart
			weld.Part1 = effect
			effect.Parent = char
			task.spawn(function()
				task.wait(1/30)
				for i, v in ipairs(effect.Center:GetChildren()) do
					v:Emit(v:GetAttribute("EmitCount") or 1)
				end
				effect.Sound:Destroy()
				task.wait(0.6)
				effect:Destroy()
			end)
		end

		script.HitEventExternal:Fire(obj)
	end

	function takeDamage(damage, owner, effects, position, state, ignoreEff, priority, frame, hitPart)
		if char:FindFirstChild("Humanoid") then
			if char.Humanoid:GetState() == Enum.HumanoidStateType.Dead then
				return nil
			end
		elseif plr ~= nil then -- No humanoid BUT yes player, this is a BUG not a FEATURE
			return nil
		end
		if plr and plr:FindFirstChild("Survived") and plr.Survived.ClassName == "BoolValue" and plr.Survived.Value == true then
			return nil
		end
		if state == nil then
			state = char.CharacterState.Value
		end
		local box = nil

		if typeof(damage) == "table" then
			local info = damage
			damage = info.Damage
			owner = info.Owner
			priority = info.Priority
			hitPart = info.HitPart
			position = info.Position
			state = info.State
			ignoreEff = info.IgnoreEffects
			effects = info.Effects
			box = info.Instance
			frame = info.Frame
		elseif typeof(damage) == "Instance" then
			box = damage -- References a hitbox object
		end
		if box then -- Fill in missing values
			if not damage then
				damage = box:GetAttribute("Damage")
			end
			if not owner then
				owner = box.Owner.Value
			end
			if not priority then
				priority = box:GetAttribute("Priority")
			end
			if ignoreEff == nil then
				ignoreEff = box:GetAttribute("IgnoreEffects")
			end

			if position == nil then
				position = box.Position
			end
		end

		if type(frame) ~= "number" then
			frame = os.clock()
		end

		if type(priority) ~= "number" or priority < -1 then
			priority = -1 -- Will always hit
		end

		-- Add a hit request
		if processing == true then -- HIGHLY unlikely, but will delay a hit by 1F
			repeat
				task.wait()
			until processing == false
		end

		if typeof(owner) ~= "Instance" or priority == -1 then
			table.insert(hitRequests.Universal, {
				Damage = damage,
				Owner = owner,
				Effects = effects,
				Position = position,
				State = state,
				Hitbox = box,
				IgnoreEffects = ignoreEff,
				HitPart = hitPart,
				Frame = frame,
			})
		else
			if hitRequests[owner] == nil then
				hitRequests[owner] = {
					Highest = -1, -- Highest priority attack for that frame		
				} -- Initiate a semi-hashtable
			end
			if hitRequests[owner][priority] == nil then
				hitRequests[owner][priority] = {} -- Initiate a list
			end

			-- Find the group of the hit
			local group = box:GetAttribute("Group") or owner.Name
			if priority > hitRequests[owner].Highest then
				-- Do I even need to explain this?
				hitRequests[owner].Highest = priority
			end

			table.insert(hitRequests[owner][priority], {
				Damage = damage,
				Owner = owner,
				Effects = effects,
				Position = position,
				State = state,
				Hitbox = box,
				Frame = frame,
				Group = group,
				IgnoreEffects = ignoreEff,
				HitPart = hitPart,
			})
		end
	end

	function creditDamage(obj)
		if loader:FindFirstChild("SurgeManager") then
			local value = obj.Damage * 0.45
			if obj.State == "Startup" then
				loader.SurgeManager.Popup:Fire("<b>+ COUNTER!</b>", Color3.new(1, 0, 0))
				value *= 2.5
			elseif obj.State == "Recovery" or obj.State == "Attacking" then
				loader.SurgeManager.Popup:Fire("<b>+ PUNISH!</b>", Color3.new(1, 0.7, 0))
				value *= 2.5
			end

			loader.SurgeManager.AddSurge:Fire(value)
		end
	end

	function getLast()
		return {owner = lastOwner, damage = lastDamage, elapsed = os.clock() - lastTime}
		-- literally only used for death effects lol
		--Update: Also used for checking for hits in FastFall
	end

	function countHits(dt)
		for name, list in pairs(hitRequests) do
			-- The original hit objects will be deleted instantly,
			-- So we use clones instead while keeping the speed

			if name == "Universal" then
				-- Process ALL hits here
				for i, hit in ipairs(list) do
					task.spawn(function()
						processHit(table.clone(hit))
					end)
				end
				-- Clear list
				hitRequests[name] = {}
			else -- Process highest priority hit
				if list.Highest > -1 and list[list.Highest] == nil then -- Safety fallback, O(n)
					list.Highest = -1
					for i, hit in pairs(list) do
						if type(i) == "number" and i > list.Highest then
							list.Highest = i
						end
					end
				end
				if list.Highest > -1 and list[list.Highest] then
					for i, hitObj in ipairs(list[list.Highest]) do
						task.spawn(function()
							local subgroup = nil
							if groups[hitObj.Group] then
								subgroup = #groups[hitObj.Group] + 1 -- Default to the LAST one
								for i, the in ipairs(groups[hitObj.Group]) do
									if the.EndFrame ~= false and hitObj.Frame > (the.EndFrame + 1/60) then
										-- We add an extra 1/60 to EndFrame to prevent overlap
										continue -- Not applicable
									end
									if hitObj.Frame < the.NextHit then
										-- The subgroup is not available
										return nil
									else
										subgroup = i
										break
									end
								end
							end
							task.spawn(function()
								linkHitbox(hitObj.Hitbox, hitObj.Group, subgroup, hitObj.Frame)
							end)
							processHit(table.clone(hitObj))
						end)
					end
				end
				hitRequests[name] = { -- Clear list
					Highest = -1
				}
			end
		end
	end

	script.GetLastHit.OnInvoke = getLast

	script.TakeDamage.Event:Connect(takeDamage)
	script.CreditDamage.Event:Connect(creditDamage)

	game:GetService("RunService").Heartbeat:Connect(countHits)

	updateUI()
	if char.PrimaryPart then
		char.PrimaryPart.ChildAdded:Connect(function(child)
			if child.ClassName == "NumberValue" or child.ClassName == "IntValue" then
				child:GetPropertyChangedSignal("Value"):Connect(updateUI)
				updateUI()
			elseif child.ClassName == "Humanoid" then
				child:GetPropertyChangedSignal("Health"):Connect(updateUI)
				child:GetPropertyChangedSignal("MaxHealth"):Connect(updateUI)
				updateUI()
			elseif child.ClassName == "BillboardGui" then
				updateUI()
			end
		end)
	end

	for _, child in ipairs(char:GetChildren()) do
		if child.ClassName == "NumberValue" or child.ClassName == "IntValue" then
			child:GetPropertyChangedSignal("Value"):Connect(updateUI)
		elseif child.ClassName == "Humanoid" then
			child:GetPropertyChangedSignal("Health"):Connect(updateUI)
			child:GetPropertyChangedSignal("MaxHealth"):Connect(updateUI)
		end
	end
end