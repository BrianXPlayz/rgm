local TweenService = game:GetService("TweenService")
local TweenInfos = {
	UIMove = TweenInfo.new(1,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
	TabMove = TweenInfo.new(0.2,Enum.EasingStyle.Circular,Enum.EasingDirection.InOut)
}

local DebounceTab = false
local DebounceFrame = false

local BackgroundColors = {
	-- // WIP OPTION
}

function HideAllTabs(Exclude)
	for _,v in script.Parent.Page:GetChildren() do
		if v:IsA("ScrollingFrame") or v:IsA("Frame") and v.Name ~= Exclude then
			v.Visible = false
		end
	end
end

function SwitchTab(TabName)
	for _,v in script.Parent.Page:GetChildren() do
		if v:IsA("ScrollingFrame") and v.Name == TabName then
			HideAllTabs(TabName)
			v.Visible = true
		end
	end
end

function SelectorMove(TabName,Position)
	for _,v in script.Parent.Choices.Selector:GetChildren() do
		if v:IsA("Frame") and v.Name == TabName then
			local Tween1 = TweenService:Create(script.Parent.Choices.Selector2,TweenInfos.TabMove,{Position = UDim2.fromScale(0,(Position - 1) / 7)})
			local Tween2 = TweenService:Create(script.Parent.Choices.Selector2.Frame,TweenInfos.TabMove,{Position = UDim2.fromScale(0,-(Position - 1))})
			Tween1:Play()
			Tween2:Play()
			task.wait(0.2)
			Tween1:Destroy()
			Tween2:Destroy()
		end
	end
end

function TabSwitch(TabName,Position)
	if DebounceTab == false then
		DebounceTab = true
		SwitchTab(TabName)
		SelectorMove(TabName,Position)
		task.wait(0.2)
		DebounceTab = false
	end
end

script.Parent.Choices.Selector.Audio.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Audio",1)
end)
script.Parent.Choices.Selector.Gameplay.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Gameplay",2)
end)
script.Parent.Choices.Selector.General.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("General",3)
end)
script.Parent.Choices.Selector.Graphics.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Graphics",4)
end)
script.Parent.Choices.Selector.Keybinds.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Keybinds",5)
end)
script.Parent.Choices.Selector.Story.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Story",6)
end)
script.Parent.Choices.Selector.Advanced.TextButton.MouseButton1Click:Connect(function()
	TabSwitch("Advanced",7)
end)

script.Parent.Exit.TextButton.MouseButton1Click:Connect(function()
	script.Parent.Parent.Tween.TweenOut:Fire()
end)