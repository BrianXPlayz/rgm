local module = {}

local rStorage = game:GetService("ReplicatedStorage")

function module.AddBullets(plr, num)
	if num == nil then -- Default
		num = 1
	end
	for i = 1, num do
		local clone = rStorage.CombatItems.Bullet:Clone()
		clone:SetAttribute("Speed", 0)
		clone.CanQuery = false
		clone.CanTouch = false
		clone.Transparency = 1
		clone.Position = Vector3.new(0, 10000, 0)
		clone.RocketMovement.Enabled = true
		clone.Parent = game.Workspace.Buffers:FindFirstChild(plr.Name)
		clone.Owner.Value = plr
		clone:SetNetworkOwner(plr)
		if i % 10 == 0 then
			task.wait()
		end
	end
end

function module.CreateBuffer(plr, storage)
	local folder = nil
	for i = 1, 10 do
		folder = game.Workspace.Buffers:FindFirstChild(plr.Name)
		if folder ~= nil then
			break
		end
		task.wait()
	end
	if folder == nil then
		local fold = Instance.new("Folder")
		fold.Name = plr.Name
		fold.Parent = game.Workspace.Buffers
	end
	module.AddBullets(plr, storage)
end

function module:GetBullet(plr)
	local folder = game.Workspace.Buffers:FindFirstChild(plr.Name)
	if folder ~= nil then
		local target = folder:FindFirstChild("Bullet")
		if target == nil then
			module.AddBullets(plr, 10)
			target = folder:WaitForChild("Bullet")
		end
		module.AddBullets(plr)
		return target
	else
		return rStorage.CombatItems.Bullet:Clone()
	end
end

return module