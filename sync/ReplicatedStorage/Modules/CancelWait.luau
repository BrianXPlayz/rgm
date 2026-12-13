return function(char, wTime, state)
	-- CancelWait but aware of hitstop
	local timeLeft = wTime
	-- Prevent a zero wait
	if char:FindFirstChild("CharacterState") == nil or char.CharacterState.Value ~= state then
		task.wait()
	end
	
	-- Main wait
	while timeLeft > 0 do
		if char:FindFirstChild("CharacterState") and char.CharacterState.Value ~= state then
			return false
		end
		local hCheck = char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0
		local hTime = task.wait()
		if hCheck ~= true then
			timeLeft -= hTime
		end
	end
	
	return (char:FindFirstChild("CharacterState") and char.CharacterState.Value == state)
end