local char = script.Parent
local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
local kbEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Keybinds")

local RunService = game:GetService("RunService")

local animator = char:WaitForChild("Humanoid"):FindFirstChild("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = char.Humanoid
end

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
const strideAdd = 15 -- Added to your current velocity after a successful Stride
const fullStride = 20 -- Full Stride does this instead of strideAdd
const strideTime = 0.5 -- Time to charge a Stride
const cooldown = 0.5

const slideDecay = 0.99 -- How much your velocity decays
const brakeDecay = 0.5 -- How much braking decays

-- actual usefulness
local held = false -- Are you striding
local boosted = false -- did you press back
local charge = 0 -- If you wa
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

-- helper
function getDirection()
	local dir = char.Humanoid.MoveDirection
	if dir.Magnitude == 0 then
		dir = char.PrimaryPart.CFrame.LookVector
	end
	return dir
end
-- Actual functionality
function onHold()
	if held == true then return end -- Debounce
	
	held = true
	boosted = false
	charge = 0
	
	-- UNLIKE BCEGC-slide, you keep your current vel
	slideVel.Enabled = true
	
	-- Find out where to start off the planevel
	local direction = getDirection()
	local speed = math.max(baseSpeed, char.CharacterHandler.MomentumController.TempSpeed.Value)
	slideVel.PlaneVelocity = Vector2.new(direction.X, direction.Z) * speed
	
	boostConnect = RunService.Heartbeat:Connect(function(dt)
		slideVel.PlaneVelocity *= slideDecay ^ dt
		
		if char.Humanoid.MoveDirection.Magnitude <= 0.01 and charge < strideTime then
			charge += dt
			if charge >= strideTime then
				print("Charged")
				-- emit
			end
		end
		
		-- Anti turn assist. Get rotated lol if you're going a different direction, WITHOUT CHANGING MAGNITUDE
		-- UNLIKE BCEGC, doesn't change magnitude, uses vector math
		direction = getDirection()
		local projectedVector = CFrame.new(vector.zero, vector.create(slideVel.PlaneVelocity.X, 0, slideVel.PlaneVelocity.Z))
			:PointToObjectSpace(char.PrimaryPart.Position + direction) * Vector3.new(1, 0, 1)
		local angle = math.atan2(projectedVector.X, -1 * projectedVector.Z)
		angle = math.deg(angle) -- correct it a bit
		local mathyAngle = (90 - angle)
		
		-- Backwards check
		if boosted == false and (math.abs(angle - 180) <= 15 or math.abs(angle + 180) <= 15) then
			boosted = true -- Full stride!
			print("Boosting")
			charge = 0
		end
		
		if angle > 180 then
			angle = angle - 360
		end
		
		-- If the angle is between 90 and 270,
		-- Treat it as if it were flipped over the Y axis
		-- Apply a slowdown effect based on sin(angle) too as an extra tick of planevel
		local brake = math.max(0, math.sin(math.rad(mathyAngle)) * -1)
		
		slideVel.PlaneVelocity *= (brakeDecay ^ (brake * dt))
		
		-- Deadzone 10 deg
		if math.abs(angle) <= 10 then
			return
		end
		if math.abs(angle) > 90 then
			angle = (180 - math.abs(angle)) * (angle/math.abs(angle))
		end
		angle *= -0.3
		local unprojectedVector = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(
			vector.create(slideVel.PlaneVelocity.X, 0, slideVel.PlaneVelocity.Y)
		)
		slideVel.PlaneVelocity = Vector2.new(unprojectedVector.X, unprojectedVector.Z)
	end)
end

function onRelease()
	if held == false then return end -- Debounce
	
	held = false
	
	if boostConnect then
		boostConnect:Disconnect()
	end
	
	lastRelease = os.clock()
	
	slideVel.Enabled = false
	
	if charge >= strideTime then -- Stride!
		local original = slideVel.PlaneVelocity.Magnitude
		local direction = getDirection()
		
		if boosted then
			print("FULL stride")
			original += fullStride
		else
			print("Stride")
			original += strideAdd
		end
		
		char.CharacterHandler.MomentumController.TempSpeed.Value = original
	end
end

script.Trigger.OnServerEvent:Connect(onHold)
script.Release.OnServerEvent:Connect(onRelease)