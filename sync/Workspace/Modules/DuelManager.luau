local module = {}

local arenas = {}
local sStorage = game:GetService("ServerStorage")
local events = game:GetService("ReplicatedStorage").Events.Duels

local dueling = {}
local db = false

function module:SendChallenge(plr1, plr2, ft)
	if not (plr1 and plr2) then
		return nil
	end
	
	if table.find(dueling, plr1) or table.find(dueling, plr2) then
		return "Busy"
	end
	
	-- send a challenge
	return events.Parent.Popup:InvokeClient(plr2, "Challenge incoming!", plr1.Name.." has challenged you to a FT"..tostring(ft).." duel! Do you accept?", {"Yes", "No"}, nil, nil, true, 30)
end

function getLowGap()
	local lowestgap = #arenas + 1
	if #arenas > 1 then
		if arenas[1] ~= 1 then
			lowestgap = 1
		end
		for i = 2, #arenas - 1 do -- A precaution
			if arenas[i] - arenas[i - 1] > 1 then
				lowestgap = arenas[i - 1] + 1
				break
			end
		end
	elseif #arenas == 1 then
		if arenas[1] ~= 1 then
			lowestgap = 1
		end
	end
	return lowestgap
end

function module.Duel(player1, player2, firstTo)
	if not (player1 and player2 and firstTo) then
		return nil
	end
	
	if table.find(dueling, player1) or table.find(dueling, player2) then
		return nil
	end
	
	local players = game:GetService("Players")
	if not (players:FindFirstChild(tostring(player1)) and players:FindFirstChild(tostring(player2))) then
		return nil
	end
	
	repeat
		task.wait()
	until db == false
	-- Now that we know everything is in place, start the duel!
	db = true
	table.insert(dueling, player1)
	table.insert(dueling, player2)
	local names = {player1.Name, player2.Name}
	
	local clone = sStorage.Arena:Clone()
	local lowestGap = getLowGap()
	clone.Parent = game.Workspace
	clone:MoveTo(Vector3.new(100000, 0, 0 + (lowestGap * 500)))
	table.insert(arenas, lowestGap)
	
	local ragequit = false
	
	local p1Score = 0
	local p2Score = 0
	events.StartDuel:FireClient(player1, player2, firstTo)
	events.StartDuel:FireClient(player2, player1, firstTo)
	
	local function onRage(plr, source)
		print(tostring(plr).." ragequitted!")
		if plr == player1 then
			ragequit = true
			p2Score = firstTo
			table.remove(dueling, table.find(dueling, player1))
			if source ~= "button" then
				player1 = nil
			end
		elseif plr == player2 then
			ragequit = true
			p1Score = firstTo
			table.remove(dueling, table.find(dueling, player2))
			if source ~= "button" then
				player2 = nil
			end
		end
	end
	local p1Connect = player1.Destroying:Connect(function()
		onRage(player1)
	end)
	local p2Connect = player2.Destroying:Connect(function()
		onRage(player2)
	end)
	local genConnect = events.RageQuit.OnServerEvent:Connect(function(plr)
		onRage(plr, "button")
	end)
	
	local p1Respawn = player1.CharacterAdded:Connect(function(char)
		repeat
			char:PivotTo(CFrame.new(clone.BlueStart.Position + Vector3.new(0, 2.5, 0)))
			task.wait()
		until (char.PrimaryPart.Position - (clone.BlueStart.Position + Vector3.new(0, 2.5, 0))).Magnitude < 10
	end)
	local p2Respawn = player2.CharacterAdded:Connect(function(char)
		repeat
			char:PivotTo(CFrame.new(clone.RedStart.Position + Vector3.new(0, 2.5, 0)))
			task.wait()
		until (char.PrimaryPart.Position - (clone.RedStart.Position + Vector3.new(0, 2.5, 0))).Magnitude < 10
	end)
	
	db = false
	player1:LoadCharacterAsync()
	player2:LoadCharacterAsync()
	repeat
		task.wait()
	until player1.Character and player2.Character
	local char1 = player1.Character
	local char2 = player2.Character
	
	char1.CharacterHandler.StateManager.SetState:Fire("Busy")
	char2.CharacterHandler.StateManager.SetState:Fire("Busy")
	char1.PrimaryPart.Anchored = true
	char2.PrimaryPart.Anchored = true
	char1:PivotTo(CFrame.new(clone.BlueStart.Position + Vector3.new(0, 2.5, 0)))
	char2:PivotTo(CFrame.new(clone.RedStart.Position + Vector3.new(0, 2.5, 0)))
	task.wait(7)
	
	local winner = nil
	local uiText = clone.GUICircle.SurfaceGui
	
	-- Combat loop
	repeat
		print("Round start")
		uiText.BluePoints.Text = tostring(p1Score)
		uiText.RedPoints.Text = tostring(p2Score)
		uiText.BlueMatchPoint.Visible = (firstTo - p1Score == 1)
		uiText.RedMatchPoint.Visible = (firstTo - p2Score == 1)
		
		local char1 = player1.Character
		local char2 = player2.Character
		if player1 and player1.Parent == game:GetService("Players") then
			player1.Flow.Value = 100
		else
			onRage(player1)
		end
		if player2 and player2.Parent == game:GetService("Players") then
			player2.Flow.Value = 100
		else
			onRage(player2)
		end
		if ragequit then break end
		
		-- Initialize both players. Make sure they are both set to BUSY
		char1:WaitForChild("CharacterState")
		char2:WaitForChild("CharacterState")
		repeat
			char1:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetState:Fire("Ultimate")
			char2:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetState:Fire("Ultimate")
			char1:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetLastIdle:Fire("Ultimate")
			char2:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetLastIdle:Fire("Ultimate")
			task.wait()
		until char1.CharacterState.Value == "Ultimate" and char2.CharacterState.Value == "Ultimate"
		char1.PrimaryPart.Anchored = true
		char2.PrimaryPart.Anchored = true
		char1:PivotTo(CFrame.new(clone.BlueStart.Position + Vector3.new(0, 2.5, 0)))
		char2:PivotTo(CFrame.new(clone.RedStart.Position + Vector3.new(0, 2.5, 0)))
		char1.HitTeam.Value = player1.Name
		char2.HitTeam.Value = player2.Name
		task.wait()
		char1.PrimaryPart.Anchored = false
		char2.PrimaryPart.Anchored = false
		
		if p1Score == 0 and p2Score == 0 then
			events.CountText:FireClient(player1, "You know", "rbxassetid://6425216149")
			events.CountText:FireClient(player2, "You know", "rbxassetid://6425216149")
			task.wait(1)
			if ragequit then break end
			events.CountText:FireClient(player1, "when the", "rbxassetid://82157847569386")
			events.CountText:FireClient(player2, "when the", "rbxassetid://82157847569386")
			task.wait(1)
			if ragequit then break end
			events.CountText:FireClient(player1, "sigmas", "rbxassetid://133014492553616")
			events.CountText:FireClient(player2, "sigmas", "rbxassetid://133014492553616")
			task.wait(1)
			if ragequit then break end
		else
			events.CountText:FireClient(player1, "Sigmas", "rbxassetid://133014492553616")
			events.CountText:FireClient(player2, "Sigmas", "rbxassetid://133014492553616")
			task.wait(1)
			if ragequit then break end
		end
		events.CountText:FireClient(player1, "in ohio", "rbxassetid://3546992780")
		events.CountText:FireClient(player2, "in ohio", "rbxassetid://3546992780")
		task.wait(1)
		if ragequit then break end
		events.CountText:FireClient(player1, "be like:", "rbxassetid://717392973")
		events.CountText:FireClient(player2, "be like:", "rbxassetid://717392973")
		task.wait(1)
		if ragequit then break end
		events.CountText:FireClient(player1, "🤯", "rbxassetid://8080941676")
		events.CountText:FireClient(player2, "🤯", "rbxassetid://8080941676")
		if ragequit then break end
		char1:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetLastIdle:Fire("Idle")
		char2:WaitForChild("CharacterHandler"):WaitForChild("StateManager").SetLastIdle:Fire("Idle")
		char1.CharacterHandler.StateManager.SetState:Fire("Idle")
		char2.CharacterHandler.StateManager.SetState:Fire("Idle")
		
		local roundEnd = false
		
		local function onDeath(playe)
			print(tostring(playe).." has died!")
			if playe == player1 then
				p2Score += 1
				winner = player2
			elseif playe == player2 then
				p1Score += 1
				winner = player1
			end
			roundEnd = true
		end
		local p1Die = char1:WaitForChild("Humanoid").Died:Connect(function()
			onDeath(player1)
		end)
		local p2Die = char2:WaitForChild("Humanoid").Died:Connect(function()
			onDeath(player2)
		end)
		
		while ragequit == false do
			if roundEnd then
				break
			end
			if player1 == nil or player1.Parent ~= game:GetService("Players") then
				onRage(player1)
			end
			if player2 == nil or player2.Parent ~= game:GetService("Players") then
				onRage(player1)
			end
			if char1:FindFirstChild("Humanoid") == nil then
				onDeath(player1)
			elseif char1.Humanoid.Health <= 0 then
				onDeath(player1)
			end
			if char2:FindFirstChild("Humanoid") == nil then
				onDeath(player2)
			elseif char2.Humanoid.Health <= 0 then
				onDeath(player2)
			end
			task.wait()
		end
		
		p1Die:Disconnect()
		p2Die:Disconnect()
		
		p1Score = math.min(p1Score, firstTo)
		p2Score = math.min(p2Score, firstTo)
		
		print("Score is now "..tostring(p1Score).."-"..tostring(p2Score))
		
		uiText.BluePoints.Text = tostring(p1Score)
		uiText.RedPoints.Text = tostring(p2Score)
		uiText.BlueMatchPoint.Visible = (firstTo - p1Score == 1)
		uiText.RedMatchPoint.Visible = (firstTo - p2Score == 1)
		
		if p1Score >= firstTo or p2Score >= firstTo then
			break
		end
		
		if ragequit then break end
		
		if player1 and player1.Parent == game:GetService("Players") then
			events.PointScored:FireClient(player1, winner, {[player1.Name] = p1Score, [player2.Name] = p2Score})
		else
			onRage(player1)
		end
		if player2 and player2.Parent == game:GetService("Players") then
			events.PointScored:FireClient(player2, winner, {[player1.Name] = p1Score, [player2.Name] = p2Score})
		else
			onRage(player2)
		end
		task.wait(5)
		if ragequit then break end
		
		-- Wait until NEW characters in
		local ready = 0
		
		if player1 and player1.Parent == game:GetService("Players") then
			player1.CharacterAdded:Once(function()
				ready += 1
			end)
			player1:LoadCharacterAsync()
		else
			onRage(player1)
		end
		if player2 and player2.Parent == game:GetService("Players") then
			player2.CharacterAdded:Once(function()
				ready += 1
			end)
			player2:LoadCharacterAsync()
		else
			onRage(player2)
		end
		if ragequit then break end
		
		repeat
			task.wait()
		until ready == 2
	until p1Score >= firstTo or p2Score >= firstTo or ragequit
	
	print("Game!")
	p1Connect:Disconnect()
	p2Connect:Disconnect()
	p1Respawn:Disconnect()
	p2Respawn:Disconnect()
	genConnect:Disconnect()
	
	if p1Score > p2Score or player2 == nil then
		uiText.BlueMatchPoint.Visible = false
		uiText.BlueWin.Visible = true
	elseif p2Score > p1Score or player1 == nil then
		uiText.RedMatchPoint.Visible = false
		uiText.RedWin.Visible = true
	end
	
	if player1 then
		player1.HitTeam.Value = "Players"
		if player1.Character then
			player1.Character.HitTeam.Value = "Players"
		end
		events.CountText:FireClient(player1, "end", "rbxassetid://9119354037")
		events.PointScored:FireClient(player1, winner, {[names[1]] = p1Score, [names[2]] = p2Score}, true)
	end
	if player2 then
		player2.HitTeam.Value = "Players"
		if player2.Character then
			player2.Character.HitTeam.Value = "Players"
		end
		events.CountText:FireClient(player2, "end", "rbxassetid://9119354037")
		events.PointScored:FireClient(player2, winner, {[names[1]] = p1Score, [names[2]] = p2Score}, true)
	end
	-- win
	task.wait(3)
	db = true
	if table.find(dueling, player1) then
		table.remove(dueling, table.find(dueling, player1))
	end
	if table.find(dueling, player2) then
		table.remove(dueling, table.find(dueling, player2))
	end
	clone:Destroy()
	table.remove(arenas, table.find(arenas, lowestGap))
	db = false
	
	if player1 then
		player1:LoadCharacterAsync()
		repeat
			task.wait()
		until player1.Character ~= nil or player1 == nil
	end
	if player2 then
		player2:LoadCharacterAsync()
		repeat
			task.wait()
		until player2.Character ~= nil or player2 == nil
	end
	
	if player1 then
		local char1 = player1.Character
		char1.CharacterHandler.StateManager.SetState:Fire("Busy")
		if p1Score > p2Score or player2 == nil then
			events.EndDuel:FireClient(player1, true)
		elseif p2Score > p1Score then
			events.EndDuel:FireClient(player1, false)
		end
	end
	if player2 then
		local char2 = player2.Character
		char2.CharacterHandler.StateManager.SetState:Fire("Busy")
		if p1Score > p2Score then
			events.EndDuel:FireClient(player1, true)
			events.EndDuel:FireClient(player2, false)
		elseif p2Score > p1Score or player1 == nil then
			events.EndDuel:FireClient(player2, true)
			events.EndDuel:FireClient(player1, false)
		end
	end
end

return module