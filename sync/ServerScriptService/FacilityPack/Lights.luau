local module = {}

-- Services
const CollectionService = game:GetService("CollectionService")
const Audio = game.Workspace:WaitForChild("Audio")

function module.Initiate(facility)
	local retState = {}
	
	function retState.LightsOn(color)
		if typeof(color) ~= "Color3" then
			color = Color3.new(1, 1, 1)
		end
		
		local tagged = CollectionService:GetTagged("Light")
		for i, v in pairs(tagged) do
			if v:IsDescendantOf(facility) then
				
			end
		end
	end
	function retState.LightsOff(color)
		
	end
	
	return retState
end

return module