local plr = game:GetService("Players").LocalPlayer

function onClick()
	plr.PlayerGui.Menus.Settings.Tween.TweenOut:Fire()
	plr.PlayerGui.OffsetCalibration.Enabled = true
	plr.PlayerGui.OffsetCalibration.ClientScript.Begin:Fire()
end

script.Parent.Activated:Connect(onClick)