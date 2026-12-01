function onDeath()
	if script.Parent.Parent:FindFirstChild("Humanoid") == nil then
		return -- No humanoid, no death
	end
	if script.Parent.Parent:FindFirstChild("Attacks") then
		script.Parent.Parent.Attacks:Destroy() -- Stops attacks
	end
	if script.Parent.Parent.PrimaryPart then
		script.Parent.Parent.PrimaryPart:SetNetworkOwner(nil)
	end
	
	for _, v in script.Parent.Parent.Humanoid:GetPlayingAnimationTracks() do
		v:Stop()
	end
	repeat
		script.Parent.Parent.Humanoid.Health = -100
		script.Parent.Parent:BreakJoints()
		script.Parent.Parent.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
		task.wait()
	until script.Parent.Parent.Humanoid:GetState() == Enum.HumanoidStateType.Dead
	task.wait(5)
	script.Parent.Parent:Destroy()
end

return function()
	script.Died.Event:Connect(onDeath)
	script.Parent.Parent.Destroying:Connect(function()
		script.Died:Fire()
	end)
	if script.Parent.Parent.PrimaryPart then
		script.Parent.Parent.PrimaryPart.Destroying:Connect(function()
			script.Died:Fire()
		end)
	end
end