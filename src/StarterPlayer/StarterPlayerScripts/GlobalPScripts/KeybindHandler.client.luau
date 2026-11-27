--[[
Non-resetting, reliable storage for keybinds
Styling is handled by a separate LocalScript in every Main screengui
bc styles differ between each UI style.
]]

local plr = game:GetService("Players").LocalPlayer

local rStorage = game:GetService("ReplicatedStorage")
local events = rStorage:WaitForChild("Events"):WaitForChild("Keybinds")
local keybinds = {
	
}
local used = {
	
}

-- THIS IS A UNIVERSAL THING
local layoutOrders = { -- HIGHER = closer to bottom
	CameraLock = 999,
	Kicks = 10,
	Jump = 10,
	Dash = 9,
	FastFall = 9,
	Parry = 8,
	Attack = 7,
	Reload = 6,
	Ability1 = 5,
	Ability2 = 4,
	Ability3 = 3,
	Ultimate = 2,
	-- idk if anything else will even be needed
}
local redirects = { -- If multiple keybinds to the same bind exist, this list shows the specific keybind per owner
	
}

function syncOwner(name, owner)
	-- Owner is a tool. The keybind is only active when the tool is
	-- Keybind can still be edited in BG, but will not return
	-- in lists of active keybinds
	if typeof(owner) ~= "Instance" then
		return nil
	end
	if owner.ClassName ~= "Tool" and owner.ClassName ~= "Script" then
		return nil
	end
	
	local eCon = nil
	local function disconnect()
		removeFrame(name, owner)
		eCon:Disconnect()
	end
	local function equip()
		if owner.Parent == plr.Character then
			used[name] = keybinds[name] -- Equipped
		elseif owner.Parent ~= nil then
			used[name] = nil -- Not active
		else -- Destroyed
			disconnect()
		end
		events.Updated:Fire(used)
	end
	eCon = owner.AncestryChanged:Connect(equip)
	
	-- Wait for player character
	while plr.Character == nil do
		task.wait()
	end
	plr.CharacterRemoving:Once(disconnect)
	plr.Character:WaitForChild("Humanoid").Died:Once(disconnect)
	
	equip()
end

function addFrame(name, bind, cooldown, mode, owner)
	if layoutOrders[name] and owner == nil then
		-- something
		for i = 1, 60 do
			print("Waiting for owner on "..tostring(name).." ("..tostring(i)..")")
			task.wait(0.1)
			if owner then
				break
			end
		end
		if owner == nil then
			return nil -- This wasn't supposed to happen.
		end
	end
	local key = name
	if typeof(owner) == "Instance" then
		name = name..owner.Name
	end
	if keybinds[name] == nil then
		keybinds[name] = {
			Cooldown = cooldown,
			LastUsed = 0,
			Name = key, -- Original name
			Bind = bind,
			LayoutOrder = layoutOrders[bind] or 0,
			Owner = owner
		}
		if mode == true or mode == "Toggle" then
			keybinds[name]["Ready"] = true
			keybinds[name]["LastUsed"] = nil
		end
		if owner then
			if redirects[bind] == nil then
				redirects[bind] = {}
			end
			redirects[bind][owner.Name] = key
			syncOwner(name, owner)
		else
			used[name] = keybinds[name]
		end
		events.Updated:Fire(used)
	end
end

function removeFrame(name, owner)
	if typeof(owner) == "Instance" then
		if keybinds[name] == nil and redirects[name] then -- Search for a redirect
			name = redirects[name][owner.Name]
		elseif keybinds[name] == nil then
			name = name..owner.Name
		end
	end
	if keybinds[name] ~= nil then
		if keybinds[name]["Owner"] then -- Remove the redirect
			redirects[keybinds[name]["Bind"]][keybinds[name]["Owner"].Name] = nil
		end
		keybinds[name] = nil
		used[name] = nil
		events.Updated:Fire(used)
	end
end

function update(name, key, value, owner)
	if typeof(owner) == "Instance" then
		if keybinds[name] == nil and redirects[name] and redirects[name][owner.Name] then -- Search for a redirect
			name = redirects[name][owner.Name]
		end
		name = name..owner.Name
	end
	
	if keybinds[name] ~= nil and keybinds[name][key] ~= nil then
		keybinds[name][key] = value
		if key == "Bind" then -- Also update LayoutOrder
			keybinds[name]["LayoutOrder"] = layoutOrders[keybinds[name]["Bind"]] or 0
		end
		if used[name] then -- Only update the used counterpart if active/exists
			used[name] = keybinds[name]
		end
		events.Updated:Fire(used)
	end
end

function getBinds()
	return used
end

events:WaitForChild("AddFrame").OnClientEvent:Connect(addFrame)
events:WaitForChild("RemoveFrame").OnClientEvent:Connect(removeFrame)
events:WaitForChild("UpdateProperty").OnClientEvent:Connect(update)
events:WaitForChild("GetBinds").OnInvoke = getBinds

addFrame("Lock Camera", "CameraLock", 0)