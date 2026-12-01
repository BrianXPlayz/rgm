client = nil
Pcall = nil
Routine = nil
service = nil
GetEnv = nil
gTable = nil

--// All global vars will be wiped/replaced except script

return function(data, env)
	if env then
		setfenv(1, env)
	end
	
	local tween_service = game:GetService("TweenService")
	local playergui = service.PlayerGui
	local localplayer = service.Players.LocalPlayer
	
	local frame = script.Parent.Parent
	local nFrame = frame
	local iconF = nFrame:WaitForChild("icon");
	local main = nFrame:WaitForChild("description");
	local close = nFrame:WaitForChild("close");
	--local title = nFrame:WaitForChild("Title");
	local timer = nFrame:WaitForChild("timeline");
	
	local gTable = data.gTable
	local clickfunc = data.OnClick
	local closefunc = data.OnClose
	local ignorefunc = data.OnIgnore
	
	local name = data.Title
	local text = data.Message or data.Text or ""
	local time = data.Time
	local icon = data.Icon or client.MatIcons.Info
	
	local totalTime = data.Time or nil
	local defaultTweenTime = 0.2
	
	local returner = nil
	
	if clickfunc and type(clickfunc)=="string" then
		clickfunc = client.Core.LoadCode(clickfunc, GetEnv())
	end
	if closefunc and type(closefunc)=="string" then
		closefunc = client.Core.LoadCode(closefunc, GetEnv())
	end
	if ignorefunc and type(ignorefunc)=="string" then
		ignorefunc = client.Core.LoadCode(ignorefunc, GetEnv())
	end
	
	local holder = client.UI.Get("NotificationHolder",nil,true)
	
	if not holder then
		client.UI.Make("NotificationHolder")
		holder = client.UI.Get("NotificationHolder",nil,true)
		holder.Object.ScrollingFrame.Active = false
	end
	
	holder = holder.Object.ScrollingFrame
	--title.Text = name
	main.Text = name..": "..text
	iconF.Image = icon
	
	local log  = {
		Type = "Notification";
		Title = name;
		Message = text;
		Icon = icon or 0;
		Time = os.date("%X");
		Function = clickfunc;
	}
	
	table.insert(client.Variables.CommunicationsHistory, log) 
	service.Events.CommsPanel:Fire(log)
	
	nFrame.MouseButton1Click:Connect(function()
		if frame and frame.Parent then
			if clickfunc then
				returner = clickfunc()
			end
			local dur_info = TweenInfo.new(defaultTweenTime, Enum.EasingStyle.Sine)
			tween_service:Create(nFrame.UIScale, dur_info, {Scale = 0}):Play()
			task.wait(defaultTweenTime)
			frame:Destroy()
		end
	end)
	
	close.MouseButton1Click:Connect(function()
		if frame and frame.Parent then
			if closefunc then
				returner = closefunc()
			end
			local dur_info = TweenInfo.new(defaultTweenTime, Enum.EasingStyle.Sine)
			tween_service:Create(nFrame.UIScale, dur_info, {Scale = 0}):Play()
			task.wait(defaultTweenTime)
			gTable:Destroy()
		end
	end)
	
	frame.Parent = holder
	
	task.spawn(function()
		local sound = Instance.new("Sound",service.LocalContainer())
		sound.SoundId = 'rbxassetid://15675043410'--client.NotificationSound
		sound.Volume = 0.2
		sound:Play()
		task.wait(0.5)
		sound:Destroy()
	end)
	
	local dur_info = TweenInfo.new(defaultTweenTime, Enum.EasingStyle.Sine)
	tween_service:Create(nFrame.UIScale, dur_info, {Scale = 1}):Play()
	
	if time then
		timer.Visible = true
		
		local dur_info = TweenInfo.new(time, Enum.EasingStyle.Sine)
		tween_service:Create(timer.bar, dur_info, {Size = UDim2.fromScale(1, 1)}):Play()
		
		repeat
			task.wait(1)
			time = time-1
		until time<=0 or not frame or not frame.Parent
		
		if frame and frame.Parent then
			if frame then
				local dur_info = TweenInfo.new(defaultTweenTime, Enum.EasingStyle.Sine)
				tween_service:Create(nFrame.UIScale, dur_info, {Scale = 0}):Play()
				task.wait(defaultTweenTime)
				frame:Destroy()
			end
			if ignorefunc then
				returner = ignorefunc()
			end
		end
	end
	
	return returner
end