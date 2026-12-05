local module = {}
local sStorage = game:GetService("ServerStorage")
local stat = sStorage:WaitForChild("CoreStats")
local annunciators = game:GetService("ServerScriptService"):FindFirstChild("Modules"):FindFirstChild("Reactor"):FindFirstChild("Annunciators")
local logs = require(script.Parent.Logs)

module.ChangeThermal = function(thermaltype, level)
	local folder = sStorage.CoreStats.RateChangers:FindFirstChild(thermaltype)
	local stress = sStorage.Liquids:FindFirstChild(thermaltype)
	local stressFlag = false
	if folder then -- Folder exists
		if stress then -- Liquids folder, set a flag for stress!
			if stress:FindFirstChild("OutDisabled") then
				stressFlag = stress:FindFirstChild("OutDisabled").Value
			end
		end
		if stat.CoreOnline.Value == true and stressFlag == false then -- Change the thermal!
			local clamped = math.clamp(level, 0, 5)
			if clamped ~= level then
				warn("As it turns out... "..tostring(level).." isn't between 0 and 5. We fixed your request to Level "..tostring(clamped)..".")
			end
			folder.Value = clamped
			
			logs.MakeEntry(thermaltype.." set to Level "..tostring(clamped))
			
			if clamped > 0 then
				annunciators.ToggleAnnunciator:Fire(thermaltype.."Active", true)
			else 
				annunciators.ToggleAnnunciator:Fire(thermaltype.."Active", false)
			end
		end
	else
		error("Someone thought \""..thermaltype.."\" was a real thermal. It's not. Report this in the server, please.")
	end
end

module.ChangePump = function(thermaltype, level)
	local folder = sStorage.Liquids:FindFirstChild(thermaltype)
	local stressFlag = false
	if folder then -- Folder exists
		if folder:FindFirstChild("InDisabled") then
			stressFlag = folder:FindFirstChild("InDisabled").Value
		end

		if stat.CoreOnline.Value == true and stressFlag == false then -- Change the pump!
			local clamped = math.clamp(level, 0, 5)
			if clamped ~= level then
				warn("As it turns out... "..tostring(level).." isn't between 0 and 5. We fixed your request to Level "..tostring(clamped)..".")
			end

			folder.Level.Value = clamped

			logs.MakeEntry(thermaltype.." Pump set to Level "..tostring(clamped))

			if annunciators then
				if clamped > 0 then
					annunciators.ToggleAnnunciator:Fire(thermaltype.."PumpActive", true)
				else 
					annunciators.ToggleAnnunciator:Fire(thermaltype.."PumpActive", false)
				end
			end
		end
	else
		error("Someone thought \""..thermaltype.."\" was a real thermal/pump. It's not. Report this in the server, please.")
	end
end

return module