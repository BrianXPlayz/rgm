local rate = 0
local speedchange = 0
local standstill = false
local active = true
local checkSlow = false

local lastVel = nil
local cValues = require(game:GetService("ReplicatedStorage").Modules.ValueTables):GetValue()

-- Friction handling
const loader = script.Parent
const char = loader.Parent
local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
local vf = nil
if plr == nil then
	vf = Instance.new("LinearVelocity")
	vf.Parent = char:WaitForChild("HumanoidRootPart") -- Honeypots any anchored bosses and stuff
	vf.Name = "FrictionReduce"
	attach = char.HumanoidRootPart:FindFirstChild("Center")
	if attach == nil then
		attach = Instance.new("Attachment")
		attach.Name = "Center"
		attach.Parent = char:WaitForChild("HumanoidRootPart")
	end
	vf.Attachment0 = attach
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	vf.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	vf.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	vf.SecondaryTangentAxis = Vector3.new(0, 0, 1)
end

function slow(target, duration)
	active = false
	checkSlow = true
	script.TempSpeed.Value = math.min(target, script.TempSpeed.Value)
	local last = os.clock()
	repeat
		task.wait()
	until os.clock() - last >= 0.2 or checkSlow == false -- Prevents overlap
	
	-- Physics have replicated
	last = 0
	repeat
		local originalvel = char.PrimaryPart.AssemblyLinearVelocity
		local velnoy = Vector3.new(originalvel.X, 0, originalvel.Z)
		if char:FindFirstChild("Humanoid") ~= nil then
			char:FindFirstChild("Humanoid").WalkSpeed = target
		end
		if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
			task.wait()
		else
			last += task.wait()
		end
	until last > duration or checkSlow == false -- Prevents overlap
	checkSlow = false
	active = true
end

script.ReduceSpeed.Event:Connect(slow)

function cancelSlow()
	checkSlow = false
end

script.CancelSlowdown.Event:Connect(cancelSlow)

function update(diff)
	if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
		return -- Hitstopped
	end
	
	if active == true and char.PrimaryPart ~= nil then -- For the slow function
		local originalvel = char.PrimaryPart.AssemblyLinearVelocity
		local velnoy = Vector3.new(originalvel.X, 0, originalvel.Z)
		if standstill == true or velnoy.Magnitude > script.TempSpeed.Value + 5 then
			script.TempSpeed.Value = velnoy.Magnitude
		end
		rate = (script.TempSpeed.Value - script.InitialTopSpeed.Value) * cValues.MDecayFactor
		if char:FindFirstChild("Humanoid") ~= nil then
			if char:FindFirstChild("Humanoid").MoveDirection.Magnitude == 0 then
				standstill = true
			else
				standstill = false
			end
		end
		if rate > cValues.MDeadzone then
			speedchange = (rate * diff)
		else
			speedchange = (cValues.MDeadzone * diff)
		end
		
		if script.TempSpeed.Value - speedchange < script.InitialTopSpeed.Value then
			script.TempSpeed.Value = script.InitialTopSpeed.Value
		else
			script.TempSpeed.Value = script.TempSpeed.Value - speedchange
		end
		
		-- Cap the speed
		script.TempSpeed.Value = math.clamp(script.TempSpeed.Value, script.InitialTopSpeed.Value, cValues.SpeedCap)
		
		if loader.StateManager.ActionStates.CanMove.Value == false then
			script.TempSpeed.Value = 0
		end
		
		if char:FindFirstChild("Humanoid") ~= nil then
			char:FindFirstChild("Humanoid").WalkSpeed = script.TempSpeed.Value
		end
	end
	
	script.Slowing.Value = not active
	
	-- Friction reduction
	if plr == nil and vf and loader.StateManager.ActionStates.CanMove.Value == false then
		if char:FindFirstChild("HumanoidRootPart") == nil then
			vf.MaxForce = 0
			return nil
		end
		local humanoid = char:FindFirstChild("Humanoid")
		if humanoid:GetState() == Enum.HumanoidStateType.Seated then
			vf.MaxForce = 0
			return nil
		end
		
		local temp = char.HumanoidRootPart.AssemblyLinearVelocity
		local hFlag = false
		if char.HumanoidRootPart:FindFirstChild("KnockbackForce") and char.HumanoidRootPart.KnockbackForce.Enabled then
			hFlag = true
			temp = char.HumanoidRootPart.KnockbackForce.VectorVelocity
			lastVel = temp
		end
		if temp.Magnitude < cValues.FDeadzone and lastVel then
			temp = lastVel -- Temporary measure
		elseif temp.Magnitude > cValues.FDeadzone then
			lastVel = nil
		end
		
		local vel = Vector2.new(temp.X, temp.Z)
		local multiplier = 1

		-- Calculations
		if vel.Magnitude > cValues.FDeadzone then
			if vel.Magnitude > cValues.SpeedCap then
				vel *= (cValues.SpeedCap/vel.Magnitude)
			end
		else
			vf.PlaneVelocity = Vector2.new(0, 0)
		end

		multiplier *= cValues.FFrictionReduce

		if char:FindFirstChild("Airborne") and char.Airborne.Value == true then
			multiplier *= cValues.FAirMultiplier
		else
			multiplier *= cValues.FNormalMultiplier
		end
		multiplier /= 0.975

		multiplier = multiplier^((1/60) / diff)
		-- This may not make sense at first, 1/60 is a frame and dt is how long since the previous tick.
		-- But essentially, this is SUPPOSED to run at 60FPS.
		-- However. This runs on the CLIENT. The client can LAG.
		-- If this happens they get an unfair amt of speed, but...
		-- This averts it. If dt is, say, 2 frames, this essentially updates
		-- the target speed of the VectorVelocity to be what it would be 2 frames
		-- after the last update, if it had updated on the frame in between.
		-- Similarly, this also prevents unusually fast slowdowns at >60FPS.

		if hFlag then
			multiplier = 1
		end

		vel *= multiplier
		vf.PlaneVelocity = vel
		
		if vf.PlaneVelocity.Magnitude > cValues.MDeadzone then
			vf.MaxForce = cValues.FForce
		else
			vf.MaxForce = 0
		end
	elseif vf then
		lastVel = nil
		vf.MaxForce = 0
	end
end

return function()
	game:GetService("RunService").Heartbeat:Connect(update)
end