local char = script.Parent
local handler = char:WaitForChild("CharacterHandler")
local plr = game:GetService("Players"):GetPlayerFromCharacter(char)

local RunService = game:GetService("RunService")
local rStorage = game:GetService("ReplicatedStorage")
local kbEvents = rStorage:WaitForChild("Events"):WaitForChild("Keybinds")

local animator = char:WaitForChild("Humanoid"):FindFirstChild("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = char.Humanoid
end

local windup = animator:LoadAnimation(script:WaitForChild("Windup"))
local release = animator:LoadAnimation(script:WaitForChild("Step"))
local ke = script.KicksEvent

--[[
STRIDE
The default kit. 
You have a few functions available, but mainly:
- Hold to enter your Slide Stance
- During Slide Stance, Slide -> Neutral -> Unslide -> Forward to Stride
- FULL STRIDE with Slide -> Backward -> Neutral -> Unslide -> Forward
]]

-- CONFIG
const baseSpeed = 45 -- Minimum velocity from entering stance
const strideAdd = 25 -- Added to your current velocity after a successful Stride
const fullStride = 70 -- Full Stride does this instead of strideAdd
const addlMult = 1.1 -- Multiplies velocity on Stride (applied twice on FS)
const strideTime = 0.5 -- Time to charge a Stride
const cooldown = 0.5

const slideDecay = 0.975 -- How much your velocity decays
const brakeDecay = 0.5 -- How much braking decays

-- actual usefulness
local held = false -- Are you striding
local charging = false -- are you charging a stride
local boosted = false -- did you press back
local charge = 0 -- If you wa
local supercharge = 0
local boostConnect = nil
local lastRelease = 0 -- Last time you released the stance

local slideAttach = Instance.new("Attachment")
slideAttach.Parent = char.PrimaryPart
local slideVel = Instance.new("LinearVelocity")
slideVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
slideVel.ForceLimitMode = Enum.ForceLimitMode.Magnitude
slideVel.MaxForce = 99999
slideVel.Attachment0 = slideAttach
slideVel.RelativeTo = Enum.ActuatorRelativeTo.World
slideVel.PrimaryTangentAxis = Vector3.new(1, 0, 0)
slideVel.SecondaryTangentAxis = Vector3.new(0, 0, 1)
slideVel.Enabled = false
slideVel.Parent = char.PrimaryPart

local particlePart = rStorage:WaitForChild("Particles"):WaitForChild("StrideKicks"):Clone()
particlePart:PivotTo(char.PrimaryPart.CFrame)
local weld = Instance.new("WeldConstraint")
weld.Part0 = particlePart.PrimaryPart
weld.Part1 = char.PrimaryPart
weld.Parent = particlePart
particlePart.Parent = char

-- helper
function emitAll(par: Instance, state: boolean)
	for _, v in ipairs(par:GetDescendants()) do
		if v:IsA("ParticleEmitter") then
			if v.Rate > 0 then
				v.Enabled = state or false
			else
				v:Emit(v:GetAttribute("EmitCount") or 1)
			end
		elseif v:IsA("Beam") then
			v.Enabled = state or false
		elseif v:IsA("Sound") then
			if state then
				v:Play()
			else
				v:Stop()
			end
		end
	end
end
function getDirection()
	local dir = char.Humanoid.MoveDirection
	if dir.Magnitude == 0 then
		dir = char.PrimaryPart.CFrame.LookVector
	end
	return dir
end
-- Actual functionality
function onHold()
	if held == true then return end
	if handler.StateManager.ActionStates.CanKicks.Value == false then
		return
	end
	
	handler.StateManager.SetState:Fire("Kicks")
	ke:Fire("Activated")
	
	held = true
	boosted = false
	charge = 0
	supercharge = 0
	
	-- UNLIKE BCEGC-slide, you keep your current vel
	slideVel.Enabled = true
	
	-- Find out where to start off the planevel
	local direction = getDirection()
	local speed = math.max(baseSpeed, handler.MomentumController.TempSpeed.Value)
	slideVel.PlaneVelocity = Vector2.new(direction.X, direction.Z) * speed
	
	windup:Play(0.5, 2)
	particlePart.RootPart.Loop:Play()
	emitAll(particlePart.Waves, true)
	
	boostConnect = RunService.Heartbeat:Connect(function(dt)
		slideVel.PlaneVelocity *= slideDecay ^ dt
		
		if char.Humanoid.MoveDirection.Magnitude <= 0.01 and charge < strideTime then
			if charging == false then
				particlePart.ChargePart.ChargeSound:Play()
				particlePart.ChargePart.Normal.Enabled = true
				ke:Fire("Charging")
			end
			charging = true
			charge += dt
			if charge >= strideTime then
				ke:Fire("Ready")
				emitAll(particlePart.RootPart.Ready, true)
			end
		else
			if charging == true and charge < strideTime then
				particlePart.ChargePart.ChargeSound:Pause()
				ke:Fire("Uncharged")
			end
			charging = false
			particlePart.ChargePart.Normal.Enabled = false
		end
		
		-- Anti turn assist. Get rotated lol if you're going a different direction, WITHOUT CHANGING MAGNITUDE
		-- UNLIKE BCEGC, doesn't change magnitude, uses vector math
		direction = getDirection()
		local projectedVector = CFrame.new(vector.zero, vector.create(slideVel.PlaneVelocity.X, 0, slideVel.PlaneVelocity.Y))
			:PointToObjectSpace(direction) * Vector3.new(1, 0, 1)
		local angle = math.atan2(projectedVector.X, -1 * projectedVector.Z)
		angle = math.deg(angle) -- correct it a bit
		local mathyAngle = (90 - angle)
		
		-- Backwards check
		if angle > 180 then
			angle = angle - 360
		end
		local backFlag = ((math.abs(angle - 180) <= 50 or math.abs(angle + 180) <= 50))
		if supercharge < strideTime and backFlag then
			if boosted == false then
				particlePart.ChargePart.Supercharge:Play()
				particlePart.ChargePart.Super.Enabled = true
				boosted = true -- Full stride!
				ke:Fire("Boosting")
			end
			charge += dt
			supercharge += dt
			if supercharge >= strideTime then
				ke:Fire("SuperReady")
				emitAll(particlePart.RootPart.ReadySuper, true)
			end
		else
			if boosted == true and supercharge < strideTime then
				particlePart.ChargePart.Supercharge:Pause()
				ke:Fire("Unready")
			end
			particlePart.ChargePart.Super.Enabled = false
			boosted = false
		end
		
		-- If the angle is between 90 and 270,
		-- Treat it as if it were flipped over the Y axis
		-- Apply a slowdown effect based on sin(angle) too as an extra tick of planevel
		local brake = math.max(0, math.sin(math.rad(mathyAngle)) * -1)
		
		slideVel.PlaneVelocity *= (brakeDecay ^ (brake * dt))
		
		-- Deadzone 10 deg
		if math.abs(angle) <= 10 or (math.abs(angle - 180) <= 20 or math.abs(angle + 180) <= 20) then
			return
		end
		if math.abs(angle) > 90 then -- For example, 110 deg counts as 80 deg for steering
			angle = (180 - math.abs(angle)) * (angle/math.abs(angle))
		end
		
		-- Turn rate: 180 deg/sec
		angle = (angle / math.abs(angle)) * 180 * dt * -1
		if backFlag then
			angle *= 0.5
		end
		
		-- Finally, do the actual steering
		local unprojectedVector = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(
			vector.create(slideVel.PlaneVelocity.X, 0, slideVel.PlaneVelocity.Y)
		)
		slideVel.PlaneVelocity = Vector2.new(unprojectedVector.X, unprojectedVector.Z)
	end)
end

function onRelease()
	if held == false then return end -- Debounce
	
	if boostConnect then
		boostConnect:Disconnect()
	end
	
	lastRelease = os.clock()
	
	windup:Stop(0.1)
	particlePart.RootPart.Loop:Pause()
	emitAll(particlePart.Waves, false)
	emitAll(particlePart.ChargePart, false)
	
	if charge >= strideTime or supercharge >= strideTime then -- Stride!
		local mag = math.max(slideVel.PlaneVelocity.Magnitude, handler.MomentumController.TempSpeed.Value)
		local lv = char.PrimaryPart.CFrame.LookVector
		
		if supercharge >= strideTime then
			mag += fullStride
			mag *= addlMult
			emitAll(particlePart.RootPart.FullStride, true)
			ke:Fire("FullStride")
		else
			mag += strideAdd
			ke:Fire("Stride")
		end
		mag *= addlMult
		
		emitAll(particlePart.RootPart.Splash, true)
		emitAll(particlePart.RootPart.Stride, true)
		release:Play(0.1, 2)
		task.delay(0.25, function()
			release:Stop(0.4)
		end)
		
		handler.MomentumController.TempSpeed.Value = mag
		local count = 0
		repeat
			-- You are guaranteed 4 ticks of full speed
			slideVel.PlaneVelocity = Vector2.new(lv.X, lv.Z) * mag
			handler.MomentumController.TempSpeed.Value = mag
			count += 1
			task.wait()
		until count >= 4 and (char.Humanoid.MoveDirection.Magnitude > 0.01 or count >= 20) -- can stop
	end
	
	ke:Fire("Release")
	handler.StateManager.SetState:Fire("Idle")
	slideVel.Enabled = false
	
	held = false
end

script.Trigger.OnServerEvent:Connect(onHold)
script.Release.OnServerEvent:Connect(onRelease)

char:WaitForChild("Humanoid").Died:Connect(function()
	script:Destroy()
end)