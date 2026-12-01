local start = os.clock()
local manager = script.Parent.Parent
local char = manager.Parent.Parent
local player = game:GetService("Players"):GetPlayerFromCharacter(char)

-- Initialize effects (server side)
local pclone = game:GetService("ReplicatedStorage").Particles.Float:Clone()
local force = Instance.new("VectorForce")
local attach = Instance.new("Attachment")
attach.Parent = char.PrimaryPart
force.Attachment0 = attach
force.Enabled = true
force.Parent = char.PrimaryPart
force.RelativeTo = Enum.ActuatorRelativeTo.World

function playSound(sound)
	task.spawn(function()
		local clone = sound:Clone()
		clone.Parent = char.PrimaryPart
		clone:Play()
		task.wait(clone.TimeLength)
		clone:Destroy()
	end)
end

function removeClones() -- A safeguard because I KNOW FOR SURE someone's gonna directly destroy effects.
	if pclone ~= nil then
		pclone:Destroy()
	end
	if force ~= nil then
		force:Destroy()
	end
	if attach ~= nil then
		attach:Destroy()
	end
end

script.Destroying:Connect(removeClones)

function update(dt) -- Update duration
	script.Duration.Value = script.Duration.Value - dt
	if script.Duration.Value > script.InitialDuration.Value then
		script.Duration.Value = script.InitialDuration.Value
	end
	-- Get mass of character
	local mass = 0
	local ch = char:GetChildren()
	for i = 1, #ch do
		if ch[i].ClassName == "BasePart" or ch[i].ClassName == "MeshPart" then
			mass += ch[i]:GetMass()
		end
	end
	force.Force = Vector3.new(0, mass * game.Workspace.Gravity * math.clamp(script.Intensity.Value, 0, 10) * 0.1, 0)
end

pclone.CFrame = char.PrimaryPart.CFrame * CFrame.Angles(math.rad(90), 0, 0)

local weld = Instance.new("WeldConstraint")
weld.Part0 = pclone
weld.Parent = pclone
weld.Part1 = char.PrimaryPart
pclone.Parent = char.PrimaryPart

playSound(script.Apply)

task.spawn(function()
	task.wait(1/30)
	pclone.Cloud:Emit(10)
end)

game:GetService("RunService").Heartbeat:Connect(update)

repeat
	task.wait()
until script.Duration.Value <= 0 or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0)
removeClones()
script.Parent = char
task.wait() -- JUST. IN. CASE.

script:Destroy()