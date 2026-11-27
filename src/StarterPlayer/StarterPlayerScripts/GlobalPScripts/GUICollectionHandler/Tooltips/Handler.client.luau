local Services = {
	PlayerService = game:GetService("Players"),
	RunService = game:GetService("RunService"),
	CollectionService = game:GetService("CollectionService"),
	ReplicatedStorage = game:GetService("ReplicatedStorage")
}

local Player = Services.PlayerService.LocalPlayer
local Mouse = Player:GetMouse()

local TooltipFrames = {
	Regular = script.Parent.Regular,
	WithHeader = script.Parent.WithHeader
}

local GetTag = "ToolTip"
local ConnectedTooltip = TooltipFrames.Regular
local CurrentFrame = nil
local hidden = false
local ScreenSize = workspace.CurrentCamera.ViewportSize

-- // functions

function Show(Label)
	
	local Text = Label:FindFirstChild("TooltipConfig"):GetAttribute("TooltipText")
	if not Text or Text == "" then return end
	
	local Header = Label:FindFirstChild("TooltipConfig"):GetAttribute("TooltipHeader")
	if Header and Header ~= "" then
		ConnectedTooltip = TooltipFrames.WithHeader
		ConnectedTooltip:FindFirstChild("Header").Text = Header
		ConnectedTooltip:FindFirstChild("Header").TextColor3 = Label:FindFirstChild("TooltipConfig"):GetAttribute("Color")
	else
		ConnectedTooltip = TooltipFrames.Regular
	end
	
	ConnectedTooltip:FindFirstChild("UIStroke").Color = Label:FindFirstChild("TooltipConfig"):GetAttribute("Color")
	ConnectedTooltip.Label.Text = Text
	if ConnectedTooltip.AbsoluteSize.X > 1000 then
		ConnectedTooltip.AutomaticSize = Enum.AutomaticSize.Y
		ConnectedTooltip.Size = UDim2.new(0,1000,0,0)
		for _,v in ConnectedTooltip:GetDescendants() do
			if v:IsA("TextLabel") then
				v.AutomaticSize = Enum.AutomaticSize.Y
		end end
	else
		ConnectedTooltip.AutomaticSize = Enum.AutomaticSize.XY
		ConnectedTooltip.Size = UDim2.new(0,0,0,0)
		for _,v in ConnectedTooltip:GetDescendants() do
			if v:IsA("TextLabel") then
				v.AutomaticSize = Enum.AutomaticSize.XY
		end end
	end
	ConnectedTooltip.Visible = not hidden and true
	CurrentFrame = ConnectedTooltip
end

function Hide()
	hidden = true
	if CurrentFrame then
		CurrentFrame.Visible = false
	end
end

function Unhide()
	hidden = false
	if CurrentFrame then
		CurrentFrame.Visible = true
	end
end

-- // frame hooking

function Hook(Frame)
	Frame.InputBegan:Connect(function(iObj)
		if iObj.UserInputType == Enum.UserInputType.MouseMovement or iObj.UserInputType == Enum.UserInputType.Touch then
			Show(Frame)
		end
	end)
	Frame.InputEnded:Connect(function(iObj)
		if iObj.UserInputType == Enum.UserInputType.MouseMovement or iObj.UserInputType == Enum.UserInputType.Touch then
			Hide()
		end
	end)
end


for _,v in Services.CollectionService:GetTagged(GetTag) do
	for _,target in v:GetDescendants() do
		if target.Name == "TooltipConfig" and target:IsA("Configuration") then
			Hook(target.Parent)
		end
	end
	v.DescendantAdded:Connect(function(target)
		if target.Name == "TooltipConfig" and target:IsA("Configuration") then
			Hook(target.Parent)
		end
	end)
end

Services.CollectionService:GetInstanceAddedSignal(GetTag):Connect(Hook)

function MouseAlign()
	if ConnectedTooltip.Visible == true then
		ScreenSize = workspace.CurrentCamera.ViewportSize
		local AnchorPointX = 0
		local AnchorPointY = 0
		local AnchorOffsetX = Mouse.X + 5
		local AnchorOffsetY = Mouse.Y + 5
		if Mouse.X > ScreenSize.X / 2 then
			AnchorPointX = 1
			AnchorOffsetX = Mouse.X - 5
		else
			AnchorPointX = 0
			AnchorOffsetX = Mouse.X + 5
		end
		if Mouse.Y > ScreenSize.Y / 2 then
			AnchorPointY = 1
			AnchorOffsetY = Mouse.Y - 5
		else
			AnchorPointY = 0
			AnchorOffsetY = Mouse.Y + 5
		end
		ConnectedTooltip.AnchorPoint = Vector2.new(AnchorPointX,AnchorPointY)
		ConnectedTooltip.Position = UDim2.fromOffset(AnchorOffsetX, AnchorOffsetY)
	end
end

Services.RunService.RenderStepped:Connect(MouseAlign)
Services.ReplicatedStorage.Events.DisableTooltips.Event:Connect(Hide)
Services.ReplicatedStorage.Events.EnableTooltips.Event:Connect(Unhide)