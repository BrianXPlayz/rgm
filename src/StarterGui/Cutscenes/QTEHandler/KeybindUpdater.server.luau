local dataEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Datastore")
local DSHandler = require(game:GetService("ReplicatedStorage").DataStoreHandler)
local plr = nil

function setPlayer(player)
	plr = player
end

script.Parent.UpdateBinds.OnServerEvent:Connect(setPlayer)
repeat
	wait()
until plr ~= nil -- Wait for player to be set

function format_int(number) -- credit to Bart Kiers
	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end

function update()
	local result = DSHandler:GetFiles(plr)
	if result == nil or typeof(result) ~= "table" or result == {} then
		return nil
	end

	local init = DSHandler:GetValue(plr, "Keybinds")
	if init ~= nil then
		script.Parent.UpdateBinds:FireClient(plr, init)
	end
end

dataEvents.OnUpdate.Event:Connect(update)

update()