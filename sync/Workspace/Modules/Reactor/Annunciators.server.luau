local panel = game.Workspace.AnnunciatorPanel.Annunciators
local statuses = {
	-- stuff here
}
local colors = {

}
local deSatColors = {

}

function initPanel(obj)
	statuses[obj.Name] = false
	local h, s, v = obj.Color:ToHSV()
	colors[obj.Name] = Color3.fromHSV(h, s, v * 0.6)
	deSatColors[obj.Name] = obj.Color
	if obj.Name == "PowerSupply" then
		statuses[obj.Name] = true
	end
end
local ch = panel:GetChildren()
for i = 1, #ch do
	initPanel(ch[i])
end
panel.ChildAdded:Connect(initPanel)

function ToggleAnnunciator(name, state)
	if statuses[name] == nil then
		if panel:FindFirstChild(name) then
			statuses[name] = false
		else
			return nil
		end
	end
	if typeof(state) ~= "boolean" then
		state = not statuses[name]
	end

	statuses[name] = state
end

function ToggleAll(state)
	for name, object in pairs(statuses) do
		if name ~= "PowerSupply" then
			statuses[name] = state
		end
	end
end

function GetAnnState(name)
	if statuses[name] == nil then
		if panel:FindFirstChild(name) then
			return false
		else
			return nil
		end
	end
	return statuses[name]
end

script.ToggleAnnunciator.Event:Connect(ToggleAnnunciator)
script.ToggleAll.Event:Connect(ToggleAll)
script.GetAnnState.OnInvoke = GetAnnState

task.spawn(function() -- Main annunciator loop
	while true do
		for name, state in pairs(statuses) do
			if state == true then
				panel[name].Material = Enum.Material.Neon
				panel[name].Color = deSatColors[name]
			else
				panel[name].Color = colors[name]
			end
		end
		task.wait(0.25)
		for name, state in pairs(statuses) do
			if name == "PowerSupply" then
				continue
			end
			panel[name].Material = Enum.Material.SmoothPlastic
			panel[name].Color = colors[name]
		end
		task.wait(0.25)
	end
end)