local plr = game:GetService("Players").LocalPlayer

function onChar(char)
	local humanoid = char:WaitForChild("Humanoid")
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
end

plr.CharacterAdded:Connect(onChar)