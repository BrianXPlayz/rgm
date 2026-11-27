function onUpdate()
	if script.Parent.BackgroundTransparency >= 0.9 then
		script.Parent.Active = false
	else
		script.Parent.Active = script.Parent.Visible
	end
end

script.Parent.Changed:Connect(onUpdate)

onUpdate()