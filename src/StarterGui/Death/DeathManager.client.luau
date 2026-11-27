local plr = game:GetService("Players").LocalPlayer
local pGui = plr.PlayerGui
local gui = script.Parent

function onCharacter(char)
	if char == nil then return end
	
	char:WaitForChild("Humanoid").Died:Wait()
	for i = 19, 0, -1 do
		local black = Instance.new("Frame")
		black.Size = UDim2.fromScale(1, 0.05)
		black.Position = UDim2.fromScale(0, i * 0.05)
		black.BackgroundColor3 = Color3.new()
		black.BackgroundTransparency = 0
		black.BorderSizePixel = 0
		black.Parent = gui
		task.wait(0.1)
	end
end

plr.CharacterAdded:Connect(onCharacter)

onCharacter(plr.Character)