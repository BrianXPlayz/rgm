local module = {}

local gamemodes = {
	
}

function module:GetMode(name)
	return gamemodes[name]
end

return module