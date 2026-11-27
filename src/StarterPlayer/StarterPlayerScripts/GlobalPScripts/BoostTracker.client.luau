local cService = game:GetService("CollectionService")
local char = nil
local part = nil
local plr = game:GetService("Players").LocalPlayer

local oParams = OverlapParams.new()
oParams.FilterType = Enum.RaycastFilterType.Include
local alreadyHit = {}

function onChar(c)
	part = c:WaitForChild("HumanoidRootPart")
	char = c
end
plr.CharacterAdded:Connect(onChar)
if plr.Character then
	onChar(plr.Character)
end

function boostObj(object)
	oParams:AddToFilter(object:WaitForChild("Hitbox"))
end

cService:GetInstanceAddedSignal("BoostObject"):Connect(boostObj)
local children = cService:GetTagged("BoostObject")
for i = 1, #children do
	boostObj(children[i])
end

local lastPos = nil
local function onStep(dt)
	if char == nil or part == nil then
		return nil
	end
	if (char:FindFirstChild("CharacterHandler") and char.CharacterHandler:FindFirstChild("StateManager")) and char.CharacterHandler.StateManager:FindFirstChild("ActionStates") and char.CharacterHandler.StateManager.ActionStates:FindFirstChild("CanMove")
		and char.CharacterHandler.StateManager.ActionStates.CanMove.Value == false then
		return nil
	end
	
	local targetPart = nil
	-- Overlap check first
	local list = game.Workspace:GetPartBoundsInBox(part.CFrame, part.Size, oParams)
	if lastPos and (list == {} or list == nil or #list == 0) then -- 2-stud steps
		local diff = part.Position - lastPos
		if diff.Magnitude < 2 then
			return nil -- nope
		end
		local testPart = Instance.new("Part")
		testPart.Size = part.Size
		testPart.CFrame = part.CFrame
		testPart.Position = lastPos
		testPart.Anchored = true
		testPart.CanCollide = false
		testPart.CanTouch = false
		testPart.CanQuery = false
		testPart.Parent = game.Workspace
		for i = 1, math.ceil(2/diff.Magnitude) do
			list = game.Workspace:GetPartBoundsInBox(testPart.CFrame, testPart.Size, oParams)
			if list[1] then
				break
			end
			testPart.Position += diff / (diff.Magnitude/2)
		end
		testPart:Destroy()
	end
	lastPos = part.Position -- The next time lastPos is checked this will be from LAST FRAME
	
	local frame = os.clock()
	if #list > 0 then -- Check for boost objects
		for i, object in ipairs(list) do -- Iterate through the list
			if alreadyHit[object] == nil or frame - alreadyHit[object] >= 1 then
				-- Boost the player
				alreadyHit[object] = frame
				task.spawn(function()
					-- Fully remove any existing dash velocity rather than just disabling
					-- it in place, so the boost isn't fighting a leftover force and
					-- ActionInputs' own bVel reference correctly sees it as gone.
					local targets = part:GetChildren()
					for i, target in ipairs(targets) do
						if target:IsA("LinearVelocity") then
							target.Enabled = false
						end
					end
					local vel = Instance.new("LinearVelocity")
					local att = Instance.new("Attachment")
					att.Parent = part
					vel.MaxForce = 1000000
					vel.VectorVelocity = object.CFrame.LookVector * object.Parent.Speed.Value
					vel.Attachment0 = att
					vel.Parent = part
					-- A single frame isn't enough physics time to reach the target
					-- velocity under extra mass (e.g. a held item), so hold it briefly.
					task.wait(0.1)
					vel:Destroy()
					att:Destroy()
				end)
				break -- Only 1 boost object at a time
			end
		end
	end
end
game:GetService("RunService").Heartbeat:Connect(onStep)