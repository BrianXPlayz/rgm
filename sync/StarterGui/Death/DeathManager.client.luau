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
	task.wait(0.25)
	plr.PlayerGui.Results.Handler.ShowResult:Fire()
end

plr.CharacterAdded:Connect(onCharacter)

function onKaboom(opts)
	if opts.Reason == "Reactor" then
		-- kaboom
		game:GetService("TweenService"):Create(script.Parent.kaboom, TweenInfo.new(0.25), {BackgroundTransparency = 0}):Play()
		-- Memory management? Actual organization? NEVER HEARD OF IT
		task.wait(2.5)
		script.Parent.kaboom.Visible = false
	end
end
game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Gamemodes"):WaitForChild("Finished").OnClientEvent:Connect(onKaboom)

onCharacter(plr.Character)

function fadeOut()
	local ch = script.Parent:GetChildren()
	for i, v in ipairs(ch) do
		if v.ClassName == "Frame" then
			v.BackgroundTransparency = 1
			if v.Name ~= "kaboom" then
				v:Destroy()
			end
		end
	end
end

script.Fadeout.Event:Connect(fadeOut)