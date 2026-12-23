local presets = {
	Default = {},
	-- LimitedRush dont do nothin
	PowerlessRush = { -- temp
		Ambient = Color3.fromRGB(50, 50, 50),
	},
	AdvancePowerlessRush = {
		Ambient = Color3.new(0, 0, 0),
		Brightness = 0,
		EnvironmentDiffuseScale = 0,
		EnvironmentSpecularScale = 0,
		ColorCorrection = {
			Brightness = -0.75,
		}
	},
	InfinityWar = {
		Ambient = Color3.new(0.5, 0, 1), -- THANOS PURPLE
		
	}
}
local plr = game:GetService("Players").LocalPlayer
local Lighting = game:GetService("Lighting")

-- Set defaults via recursion loop
function setDefault(list, searchParent, setParent)
	for key, info in pairs(list) do
		if typeof(info) == "table" then -- Recursion
			if setParent[key] == nil then
				setParent[key] = {} -- To ensure there's something to fill
			end
			setDefault(info, searchParent[key], setParent[key])
		else
			setParent[key] = searchParent[key]
		end
	end
end
for _, info in pairs(presets) do
	setDefault(info, Lighting, presets["Default"])
end

function applyPreset(list, parent)
	for key, value in pairs(list) do
		if type(value) == "table" and parent:FindFirstChild(key) then
			applyPreset(value, parent[key])
		else
			-- Changes apply to Lighting
			parent[key] = value
		end
	end
end

function onChange()
	local preset = presets[plr:GetAttribute("LightingPreset")] or presets.Default
	
	-- reset first
	applyPreset(presets.Default, Lighting)
	-- then apply
	applyPreset(preset, Lighting)
end

plr:GetAttributeChangedSignal("LightingPreset"):Connect(onChange)
onChange()