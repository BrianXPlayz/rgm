client, service = nil, nil

return function(data, env)
	if env then
		setfenv(1, env)
	end
	
	local gTable
	local tLimit = 0
	local sImg
	
	local isMuted = false

	local tock = service.New("Sound", {
		Volume = 0.3; Looped = false; SoundId = "rbxassetid://9116285673";
	})

	local textSize = service.TextService:GetTextSize(tLimit, 100, Enum.Font.Ubuntu, Vector2.new(math.huge,math.huge))	
	if textSize.X < 150 then textSize = Vector2.new(175, textSize.Y) end

	local window = client.UI.Make("Window", {
		Name = "Stopwatch";
		Title = "Stopwatch";
		Icon = client.MatIcons["Hourglass full"];
		Size = {textSize.X + 40, textSize.Y + 20};
		Position = UDim2.new(0, 10, 1, -(textSize.Y + 30));
		OnClose = function()
			tock:Stop()
			tock:Destroy()
		end
	})

	local label = window:Add("TextLabel", {
		Text = tLimit;
		BackgroundTransparency = 1;
		TextScaled = true;
	})

	local muteButton = window:AddTitleButton({
		Text = "";
		OnClick = function()
			if isMuted then
				tock.Volume = 0.25
				sImg.Image = "rbxassetid://1638551696"
				isMuted = false
			else
				tock.Volume = 0
				sImg.Image = "rbxassetid://1638584675"
				isMuted = true
			end
		end
	})

	sImg = muteButton:Add("ImageLabel", {
		Size = UDim2.new(1,0,1,0);
		Position = UDim2.new(0,0,0,0);
		ScaleType = Enum.ScaleType.Fit;
		Image = "rbxassetid://1638551696";
		BackgroundTransparency = 1;
	})

	tock.Parent = label
	gTable = window.gTable
	gTable:Ready()
	
	local startTime = os.clock()
	local ctime = 0
	
	task.spawn(function()
		while task.wait(1) do
			if not gTable.Active then break end
			tock:Play()
		end
	end)
	
	while task.wait(0.01) do -- Update every 0.01 seconds for smoother timing
		if not gTable.Active then break end

		-- Calculate elapsed time
		local elapsedTime = os.clock() - startTime
		local hours = math.floor(elapsedTime / 3600)
		local minutes = math.floor((elapsedTime % 3600) / 60)
		local seconds = math.floor(elapsedTime % 60)
		local milliseconds = math.floor((elapsedTime % 1) * 1000)

		-- Format as h:mm:ss.m
		local formattedTime = string.format(
			"%d:%02d:%02d.%1d",  -- Only one digit for milliseconds
			hours, minutes, seconds, math.floor(milliseconds / 100)
		)

		label.Text = formattedTime
	end

end