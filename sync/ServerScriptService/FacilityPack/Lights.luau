local module = {}

-- Services
const CollectionService = game:GetService("CollectionService")
const Audio = game.Workspace:WaitForChild("Audio")

function playSound(part, sound)
	local clone = sound:Clone()
	clone.Parent = part
	clone:Play()
	task.wait(sound.TimeLength)
	clone:Destroy()
end

function module.Initiate(facility)
	local retState = {}
	
	function retState.LightsOn(color)
		if typeof(color) ~= "Color3" then
			color = Color3.new(1, 1, 1)
		end
		local _, _, val = color:ToHSV()
		
		local tagged = CollectionService:GetTagged("Light")
		for i, v in pairs(tagged) do
			if v:IsDescendantOf(facility) then
				for _, Light in ipairs(v:GetDescendants()) do
					if Light:IsA("Light") then
						Light.Enabled = true
						Light.Color = color
						Light.Parent.Color = color
						task.spawn(playSound, Light, val >= 0.5 and Audio.Sounds["power_on"] or Audio.Sounds["power_off"])
					end
				end
			end
		end
	end
	function retState.LightsOff(color)
		local tagged = CollectionService:GetTagged("Light")
		for i, v in pairs(tagged) do
			if v:IsDescendantOf(facility) then
				for _, Light in ipairs(v:GetDescendants()) do
					if Light:IsA("Light") then
						Light.Enabled = false
						task.spawn(playSound, Light, Audio.Sounds["power_off"])
					end
				end
			end
		end
	end
	
	function retState.Reset()
		local tagged = CollectionService:GetTagged("Light")
		for i, v in pairs(tagged) do
			if v:IsDescendantOf(facility) then
				for _, Light in ipairs(v:GetDescendants()) do
					if Light:IsA("Light") then
						Light.Enabled = true
						Light.Color = Color3.new(1, 1, 1)
						Light.Parent.Color = Color3.new(1, 1, 1)
					end
				end
			end
		end
	end
	
	return retState
end

return module