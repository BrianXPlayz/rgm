-- Reverse engineered by yours truly~
-- Took out like 90% of the fluff and made it only handle the bare basics
local Client = game:GetService("Players").LocalPlayer
local cService = game:GetService("CollectionService")
local rService = game:GetService("RunService")

const smallButNotZero = 0.0001
const HumanoidHipHeight = 2

local function getRigScale(ch)
	return ch:GetScale()
end

local animNames = {
	idle = {
		id = "http://www.roblox.com/asset/?id=507766388",
		Priority = Enum.AnimationPriority.Idle,
		Looped = true
	},
	walk = {
		id = "http://www.roblox.com/asset/?id=81235444288364",
		Looped = true
	},
	run = {
		id = "http://www.roblox.com/asset/?id=86859795749222",
		Looped = true
	},
	jump = {
		id = "http://www.roblox.com/asset/?id=507765000"
	},
	fall = {
		id = "http://www.roblox.com/asset/?id=507767968",
		Looped = true
	},
	climb = {
		id = "http://www.roblox.com/asset/?id=507765644",
		Looped = true
	},
}
local animTable = {}
for name, fileList in pairs(animNames) do
	local anim = Instance.new("Animation")
	anim.Name = name
	anim.AnimationId = fileList.id
	animTable[name] = anim
end

local activeEnemies = {}

function onChar(Character)
	if activeEnemies[Character] then
		return nil -- dedupe
	end
	
	-- Spinoff of Roblox default anim
	local Humanoid = Character:WaitForChild("Humanoid", 30)
	if not Humanoid then
		return
	end
	
	local animator = Humanoid:WaitForChild("Animator", 30)
	if not animator then
		return
	end
	
	if activeEnemies[Character] then
		return nil -- dedupe again becase of yielding
	end
	
	local pose = "Standing"

	local currentAnim = ""
	local currentAnimInstance = nil
	local currentAnimTrack = nil
	local currentAnimSpeed = 1.0

	local runAnimTrack = nil

	local PreloadedAnims = {}

	------------------------------------------------------------------------------------------------------------

	for name, fileList in pairs(animNames) do
		PreloadedAnims[name] = animator:LoadAnimation(animTable[name])
		PreloadedAnims[name].Looped = fileList.Looped or false
		PreloadedAnims[name].Priority = fileList.Priority or Enum.AnimationPriority.Movement
		if PreloadedAnims[name].Looped then
			PreloadedAnims[name]:Play(0, name == "idle" and 1 or smallButNotZero)
		end
	end

	-- ANIMATION

	local jumpAnimTime = 0
	local jumpAnimDuration = 0.31

	local fallTransitionTime = 0.2

	-- functions

	local function stopAllAnimations()
		local oldAnim = currentAnim

		currentAnim = ""
		currentAnimInstance = nil

		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop()
		end

		if (runAnimTrack ~= nil) then
			runAnimTrack:Stop()
		end

		return oldAnim
	end

	local function getHeightScale()
		if Humanoid then
			if not Humanoid.AutomaticScalingEnabled then
				-- When auto scaling is not enabled, the rig scale stands in for
				-- a computed scale.
				return getRigScale(Character)
			end

			local scale = Humanoid.HipHeight / HumanoidHipHeight
			return scale
		end
		return getRigScale(Character)
	end

	local function rootMotionCompensation(speed)
		local speedScaled = speed * 1.25
		local heightScale = getHeightScale()
		local runSpeed = speedScaled / heightScale
		return runSpeed
	end

	local function setRunSpeed(speed)
		local normalizedWalkSpeed = 0.5 -- established empirically using current `913402848` walk animation
		local normalizedRunSpeed  = 1
		local runSpeed = rootMotionCompensation(speed)

		local walkAnimationWeight = smallButNotZero
		local runAnimationWeight = smallButNotZero
		local timeWarp = 1

		if runSpeed <= normalizedWalkSpeed then
			walkAnimationWeight = 1
			timeWarp = runSpeed/normalizedWalkSpeed
		elseif runSpeed < normalizedRunSpeed then
			local fadeInRun = (runSpeed - normalizedWalkSpeed)/(normalizedRunSpeed - normalizedWalkSpeed)
			walkAnimationWeight = 1 - fadeInRun
			runAnimationWeight  = fadeInRun
		else
			timeWarp = runSpeed/normalizedRunSpeed
			runAnimationWeight = 1
		end
		currentAnimTrack:AdjustWeight(walkAnimationWeight)
		runAnimTrack:AdjustWeight(runAnimationWeight)
		currentAnimTrack:AdjustSpeed(timeWarp)
		runAnimTrack:AdjustSpeed(timeWarp)
	end

	local function setAnimationSpeed(speed)
		if currentAnim == "walk" then
			setRunSpeed(speed)
		else
			if speed ~= currentAnimSpeed then
				currentAnimSpeed = speed
				currentAnimTrack:AdjustSpeed(currentAnimSpeed)
			end
		end
	end

	local function switchToAnim(anim, animName, transitionTime, humanoid)
		-- switch animation
		if (anim ~= currentAnimInstance) then

			if (currentAnimTrack ~= nil) then
				currentAnimTrack:Stop(transitionTime)
			end

			if (runAnimTrack ~= nil) then
				runAnimTrack:Stop(transitionTime)
				runAnimTrack = nil
			end

			currentAnimSpeed = 1.0

			-- load it to the humanoid; get AnimationTrack
			currentAnimTrack = anim

			-- play the animation
			currentAnimTrack:Play(transitionTime)
			currentAnim = animName
			currentAnimInstance = anim

			-- check to see if we need to blend a walk/run animation
			if animName == "walk" then
				local runAnimName = "run"

				runAnimTrack = PreloadedAnims.run
				runAnimTrack:Play(transitionTime)
			end
		end
	end

	local function playAnimation(animName, transitionTime, humanoid)
		local anim = PreloadedAnims[animName]

		switchToAnim(anim, animName, transitionTime, humanoid)
	end
	-------------------------------------------------------------------------------------------
	-------------------------------------------------------------------------------------------
	-- STATE CHANGE HANDLERS

	local function onRunning(speed)
		local heightScale = getHeightScale()

		local speedThreshold = 0.75
		if speed > speedThreshold * heightScale then
			local scale = 32.0
			playAnimation("walk", 0.2, Humanoid)
			setAnimationSpeed(speed / scale)
			pose = "Running"
		else
			playAnimation("idle", 0.2, Humanoid)
			pose = "Standing"
		end
	end

	local function onDied()
		pose = "Dead"
	end

	local function onJumping()
		playAnimation("jump", 0.1, Humanoid)
		jumpAnimTime = jumpAnimDuration
		pose = "Jumping"
	end

	local function onClimbing(speed)
		speed /= getHeightScale()
		local scale = 5.0
		playAnimation("climb", 0.1, Humanoid)
		setAnimationSpeed(speed / scale)
		pose = "Climbing"
	end

	local function onGettingUp()
		pose = "GettingUp"
	end

	local function onFreeFall()
		if (jumpAnimTime <= 0) then
			playAnimation("fall", fallTransitionTime, Humanoid)
		end
		pose = "FreeFall"
	end

	local function onFallingDown()
		pose = "FallingDown"
	end

	local function onPlatformStanding()
		pose = "PlatformStanding"
	end

	-------------------------------------------------------------------------------------------
	-------------------------------------------------------------------------------------------

	local function onSwimming(speed)
		speed /= getHeightScale()
		if speed > 1.00 then
			local scale = 10.0
			playAnimation("swim", 0.4, Humanoid)
			setAnimationSpeed(speed / scale)
			pose = "Swimming"
		else
			playAnimation("swimidle", 0.4, Humanoid)
			pose = "Standing"
		end
	end

	local function stepAnimate(deltaTime)
		if (jumpAnimTime > 0) then
			jumpAnimTime = jumpAnimTime - deltaTime
		end
		
		local state = Humanoid:GetState()
		if state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics or state == Enum.HumanoidStateType.Landed then
			local speed = Character.PrimaryPart.Velocity
			speed = vector.create(speed.X, 0, speed.Z).Magnitude
			onRunning(speed)
		end
		
		if (pose == "FreeFall" and jumpAnimTime <= 0) then
			playAnimation("fall", fallTransitionTime, Humanoid)
		elseif (pose == "Seated") then
			playAnimation("sit", 0.5, Humanoid)
			return
		elseif (pose == "Running") then
			playAnimation("walk", 0.2, Humanoid)
		elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
			stopAllAnimations()
		end
	end

	-- connect events
	local conns = {
		Humanoid.Died:Connect(onDied),
		Humanoid.Jumping:Connect(onJumping),
		Humanoid.Climbing:Connect(onClimbing),
		Humanoid.GettingUp:Connect(onGettingUp),
		Humanoid.FreeFalling:Connect(onFreeFall),
		Humanoid.FallingDown:Connect(onFallingDown),
		Humanoid.PlatformStanding:Connect(onPlatformStanding)
	}

	if Character.Parent ~= nil then
		-- initialize to idle
		playAnimation("idle", 0.1, Humanoid)
		pose = "Standing"
	end
	
	activeEnemies[Character] = {
		Step = stepAnimate,
		Connections = conns,
		Preloaded = PreloadedAnims,
	}
end

for _, v in ipairs(cService:GetTagged("Enemy")) do
	task.spawn(onChar, v)
end
cService:GetInstanceAddedSignal("Enemy"):Connect(onChar)

function onDestroyed(char)
	if activeEnemies[char] then
		for _, v in pairs(activeEnemies[char].Connections) do
			v:Disconnect()
		end
		for _, v in pairs(activeEnemies[char].Preloaded) do
			v:Destroy()
		end
		
		activeEnemies[char] = nil
	end
end
cService:GetInstanceRemovedSignal("Enemy"):Connect(onDestroyed)

for i, v in ipairs(cService:GetTagged("Enemy")) do
	onChar(v)
end

rService.PreAnimation:Connect(function(dt)
	for char, info in pairs(activeEnemies) do
		if char.PrimaryPart == nil then
			onDestroyed(char)
			continue
		end

		if Client.Character and Client.Character.PrimaryPart then
			-- Only render enemies in distance
			if (char.PrimaryPart.Position - Client.Character.PrimaryPart.Position).Magnitude > 200 then
				continue -- No step
			end
		end

		-- Step
		info.Step(dt)
	end
end)