function onDeath()
	if script.Parent:FindFirstChild("Humanoid") == nil then
		return -- No humanoid, no death
	end
	if script.Parent:FindFirstChild("Attacks") then
		script.Parent.Attacks:Destroy() -- Stops attacks
	end
	if script.Parent.PrimaryPart then
		script.Parent.PrimaryPart:SetNetworkOwner(nil)
	end
	
	for i, v in pairs(script.Parent.Humanoid:GetPlayingAnimationTracks()) do
		v:Stop()
	end
	repeat
		script.Parent.Humanoid.Health = -100
		script.Parent:BreakJoints()
		script.Parent.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
		task.wait()
	until script.Parent.Humanoid:GetState() == Enum.HumanoidStateType.Dead
	task.wait(5)
	script.Parent:Destroy()
end

script.Died.Event:Connect(onDeath)
script.Parent.Destroying:Connect(function()
	script.Died:Fire()
end)
if script.Parent.PrimaryPart then
	script.Parent.PrimaryPart.Destroying:Connect(function()
		script.Died:Fire()
	end)
end