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
const slideDecay = 0.99 -- How much your velocity decays
const strideTime = 0.5 -- Time to charge a Stride
const cooldown = 0.5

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
	if os.clock() - lastRelease < cooldown then return end
	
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
		
		if char.Humanoid.MoveDirection.Magnitude <= 0.01 then
			charge += dt
		end
		
		-- Anti turn assist. Get rotated lol if you're going a different direction, WITHOUT CHANGING MAGNITUDE
		-- UNLIKE BCEGC, doesn't change magnitude, uses vector math
		direction = getDirection()
		local projectedVector = char.PrimaryPart.LookVector:PointToObjectSpace(char.PrimaryPart.Position + mDirection) * Vector3.new(1, 0, 1)
		local angle = math.atan2(projectedVector.Z, projectedVector.X)
		angle = math.deg(angle) + 90 -- correct it a bit
		
		print(angle) -- debug later
	end)
end

function onRelease()
	if held == false then return end -- Debounce
	
	if boostConnect then
		boostConnect:Disconnect()
	end
	
	lastRelease = os.clock()
	
	if charge >= strideTime then -- Stride!
		local original = slideVel.PlaneVelocity.Magnitude
		local direction = getDirection()
		
		if boosted then
			original += fullStride
		else
			original += strideAdd
		end
		
		slideVel.PlaneVelocity = Vector2.new(direction.X, direction.Z) * original
		task.wait(1/30)
	end
	
	slideVel.Enabled = false
end

script.Trigger.OnServerEvent:Connect(onHold)
script.Release.OnServerEvent:Connect(onRelease)