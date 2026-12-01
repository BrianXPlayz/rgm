--[[
GUI COLLECTION HANDLER
Used for tooltips and insets and stuff
]]

local plr = game:GetService("Players").LocalPlayer
local cService = game:GetService("CollectionService")
local events = game:GetService("ReplicatedStorage"):WaitForChild("Events")
local gService = game:GetService("GuiService")
local hFlag = false
local mult = 1

function bind(tag, func)
	-- Calls the target function for every current and future item
	-- That will have the target tag.
	for i, obj in ipairs(cService:GetTagged(tag)) do
		func(obj)
	end
	cService:GetInstanceAddedSignal(tag):Connect(function(obj)
		func(obj)
	end)
end

local insetObjects = {}

function onInset(obj)
	-- Resizes inset GUIs to have their proper sizes.
	local a = gService:GetGuiInset()
	obj.Size = UDim2.new(
		obj.Size.X.Scale,
		obj.Size.X.Offset,
		0,
		a.Y
	)
end

local function applyAllInsets()
	for obj in pairs(insetObjects) do
		if obj.Parent then
			onInset(obj)
		else
			insetObjects[obj] = nil
		end
	end
end

for _, obj in ipairs(cService:GetTagged("GUIInset")) do
	insetObjects[obj] = true
	onInset(obj)
end
cService:GetInstanceAddedSignal("GUIInset"):Connect(function(obj)
	insetObjects[obj] = true
	onInset(obj)
end)
cService:GetInstanceRemovedSignal("GUIInset"):Connect(function(obj)
	insetObjects[obj] = nil
end)

-- Re-apply when the inset actually changes (topbar shows/hides, load settles) so an
-- object tagged while the inset was momentarily 0 gets corrected instead of stuck at 0.
gService:GetPropertyChangedSignal("TopbarInset"):Connect(applyAllInsets)

-- Initiate tooltips
script.Tooltips.Parent = plr.PlayerGui

function ScaleApply()
	local DeltaX = game:GetService("Workspace").CurrentCamera.ViewportSize.X / 1920
	local DeltaY = game:GetService("Workspace").CurrentCamera.ViewportSize.Y / 1080
	local Delta = DeltaY
	if hFlag then -- Horizontal flag
		Delta = DeltaX
	end
	for _,v in cService:GetTagged("GuiScaleProperty") do
		if v:IsA("UIScale") then
			v.Scale = Delta * 0.525 * mult
		end
	end
end

ScaleApply()
game:GetService("Workspace").CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ScaleApply)
cService:GetInstanceAddedSignal("GuiScaleProperty"):Connect(ScaleApply)

function onUpdate(key, tablekey, value)
	if key ~= "Settings" and key ~= nil and key ~= "CurrentFile" then
		return nil
	end
	if key == nil then -- First update
		mult = tablekey.Settings.Advanced.GUIScale or 1
		hFlag = tablekey.Settings.Advanced.HorizontalScale or false
		ScaleApply()
	end
	if type(tablekey) == "table" and tablekey[1] == "Advanced" and #tablekey == 2 then
		if tablekey[2] == "GUIScale" then
			mult = value
		elseif tablekey[2] == "HorizontalScale" then
			hFlag = value
		end
		ScaleApply()
	end
end

events:WaitForChild("Datastore"):WaitForChild("OnUpdateClient").OnClientEvent:Connect(onUpdate)
