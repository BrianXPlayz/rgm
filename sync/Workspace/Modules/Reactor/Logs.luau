local rlogs = {}

local screen = game.Workspace:WaitForChild("ReactorLogs"):WaitForChild("SurfaceGui")
local list = screen:WaitForChild("Logs"):WaitForChild("List")
local kernelPanicFrame = screen:WaitForChild("KernelPanic")

-- optional color map (string support)
local colors = {
	red = Color3.fromRGB(255, 80, 80),
	green = Color3.fromRGB(80, 255, 120),
	blue = Color3.fromRGB(80, 160, 255),
	yellow = Color3.fromRGB(255, 230, 80),
	white = Color3.fromRGB(255, 255, 255),
	gray = Color3.fromRGB(180, 180, 180),
}

function rlogs.MakeEntry(text, color, opts)
	opts = opts or {}
	
	local rawTime = DateTime.fromUnixTimestamp(os.time() - 25200) -- PST is UTC-8
	
	local timeBold = opts.TimeBold or opts.TimeBoth
	local timeItalic = opts.TimeItalic or opts.TimeBoth
	local textBold = opts.TextBold or opts.TextBoth
	local textItalic = opts.TextItalic or opts.TextBoth
	
	local timeoutput = "["..rawTime:FormatUniversalTime("HH:mm:ss", "en-us").."]"
	
	if timeBold then
		timeoutput = "<b>"..timeoutput.."</b>"
	end
	if timeItalic then
		timeoutput = "<i>"..timeoutput.."</i>"
	end
	local bodyText = text
	if textBold then
		bodyText = "<b>"..bodyText.."</b>"
	end
	if textItalic then
		bodyText = "<i>"..bodyText.."</i>"
	end
	
	local newEntry = Instance.new("TextLabel")
	
	newEntry.Parent = list
	newEntry.Size = UDim2.new(1, 0, 0, 20)
	newEntry.AutomaticSize = Enum.AutomaticSize.Y
	newEntry.TextStrokeTransparency = 0
	newEntry.AnchorPoint = Vector2.new(0,0)
	newEntry.Visible = true
	newEntry.AutoLocalize = true
	newEntry.Font = Enum.Font.RobotoCondensed
	newEntry.RichText = true
	newEntry.Text = timeoutput.." "..bodyText
	
	local resolvedColor = colors.white
	if typeof(color) == "Color3" then
		resolvedColor = color
	elseif typeof(color) == "string" then
		resolvedColor = colors[color:lower()] or colors.white
	end
	newEntry.TextColor3 = resolvedColor
	
	newEntry.BackgroundTransparency = 1
	newEntry.TextSize = 50
	newEntry.TextXAlignment = Enum.TextXAlignment.Left
	newEntry.TextYAlignment = Enum.TextYAlignment.Center
	newEntry.Name = "Entry"
end

function rlogs.Clear()
	for _, obj in ipairs(list:GetChildren()) do
		if obj:IsA("TextLabel") then
			obj:Destroy()
		end
	end
end

function rlogs.KernelPanic(err: string)
	if not kernelPanicFrame then return end

	kernelPanicFrame.Visible = true

	local errorLabel = kernelPanicFrame:FindFirstChild("Error")
	if errorLabel and errorLabel:IsA("TextLabel") then
		errorLabel.Text = err
	end
end

function rlogs.Reboot()
	if not kernelPanicFrame then return end

	for i, v in ipairs(screen:GetChildren()) do
		if v:IsA("Frame") then
			v.Visible = (v.Name == "Logs")
		end
	end
end

return rlogs