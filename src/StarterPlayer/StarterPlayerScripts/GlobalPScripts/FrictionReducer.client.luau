local plr = game:GetService("Players").LocalPlayer
local char = plr.Character
local rStorage = game:GetService("ReplicatedStorage")
local cValues = require(rStorage:WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()

local vf = nil
local ta = nil
local attach = nil

function onAdd(chared)
	if chared ~= nil then
		char = chared
	else
		return nil
	end
	vf = char:WaitForChild("HumanoidRootPart"):FindFirstChild("FrictionReduce")
	if vf == nil then
		vf = Instance.new("LinearVelocity")
		vf.Parent = char:WaitForChild("HumanoidRootPart")
		vf.Name = "FrictionReduce"
	end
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
	
	-- Turn assist uses same logic as friction reduction but opposite
	ta = char.HumanoidRootPart:FindFirstChild("TurnAssist")
	if ta == nil then
		ta = vf:Clone()
		ta.Name = "TurnAssist"
		ta.Parent = char.HumanoidRootPart
	end
end

plr.CharacterAdded:Connect(onAdd)
onAdd(char)

local humanoid = nil

function update(dt)
	if char == nil then
		return nil
	end
	if vf == nil then
		return nil
	end
	if plr.Character:FindFirstChild("HumanoidRootPart") == nil then
		vf.MaxForce = 0
		ta.MaxForce = 0
		return nil
	end
	if (plr.Character:FindFirstChild("CharacterHandler") and plr.Character.CharacterHandler:FindFirstChild("MomentumController")) == nil then
		vf.MaxForce = 0
		ta.MaxForce = 0
		return nil
	end
	
	humanoid = char:FindFirstChild("Humanoid")
	if humanoid:GetState() == Enum.HumanoidStateType.Seated then
		vf.MaxForce = 0
		ta.MaxForce = 0
		return nil
	end
	
	local temp = char:WaitForChild("HumanoidRootPart").AssemblyLinearVelocity
	local vel = Vector2.new(temp.X, temp.Z)
	local multiplier = 1
	
	if char.CharacterHandler.StateManager.ActionStates.CanMove.Value == false and char.CharacterHandler.StateManager.ActionStates.CanKicks.Value == false then
		-- Slippery physics
		ta.MaxForce = 0
		if vel.Magnitude > cValues.FDeadzone then
			if vel.Magnitude > cValues.SpeedCap then
				vel *= (cValues.SpeedCap/vel.Magnitude)
			end
		else
			vf.PlaneVelocity = Vector2.new(0, 0)
		end
		
		multiplier *= cValues.FFrictionReduce
		
		if humanoid:GetState() == Enum.HumanoidStateType.Jumping or humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			multiplier *= cValues.FAirMultiplier
		else
			multiplier *= cValues.FNormalMultiplier
		end
		
		multiplier = multiplier^(1/60 / dt)
		-- This may not make sense at first, 1/60 is a frame and dt is how long since the previous tick.
		-- But essentially, this is SUPPOSED to run at 60FPS.
		-- However. This runs on the CLIENT. The client can LAG.
		-- If this happens they get an unfair amt of speed, but...
		-- This averts it. If dt is, say, 2 frames, this essentially updates
		-- the target speed of the VectorVelocity to be what it would be 2 frames
		-- after the last update, if it had updated on the frame in between.
		-- Similarly, this also prevents unusually fast slowdowns at >60FPS.
		
		vel *= multiplier
		vf.PlaneVelocity = vel

		if vf.PlaneVelocity.Magnitude > cValues.FDeadzone then
			vf.MaxForce = cValues.FForce
		else
			vf.MaxForce = 0
		end
	elseif char.CharacterHandler.StateManager.ActionStates.CanMove.Value == true then
		-- High speed turning assist
		vf.MaxForce = 0
		
		local target = char.Humanoid.MoveDirection * char.CharacterHandler.MomentumController.TempSpeed.Value
		target = Vector2.new(target.X, target.Z)
		
		if target.Magnitude > cValues.FDeadzone then
			--[[
			TA's velocity becomes current velocity lerped towards target
			by lerp rate. Current velocity is scaled up to be same magnitude
			as target velocity so it's purely directional lerp
			]]
			local turnFactor = 1 - (1 - cValues.LerpFactor) ^ (60 * dt) -- Framerate-normalized (LerpFactor is a per-frame-at-60fps rate)
			ta.PlaneVelocity = vel:Lerp(target, turnFactor)
			ta.MaxForce = cValues.LerpForce
		elseif target.Magnitude <= 0.001 then
			ta.PlaneVelocity = Vector2.zero
		else
			ta.MaxForce = 0
			return
		end
	end
end

game:GetService("RunService").Heartbeat:Connect(update)