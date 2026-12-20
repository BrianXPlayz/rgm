-- very basics
local model = script.Parent
local ts = game:GetService("TweenService")

local start = ts:Create(model.Roller.Beam, TweenInfo.new(0.5), {TextureSpeed = -2})
local stop = ts:Create(model.Roller.Beam, TweenInfo.new(0.5), {TextureSpeed = 0})

function onChange()
	model.Roller.Idle.Playing = not model.Enabled.Value
	model.Roller.Stopped.Playing = model.Enabled.Value
	model.Screen.SurfaceGui.Stopped.Visible = model.Enabled.Value
	
	local state = model.PrimaryPart:GetAttribute("State")
	model.Roller.Damaging.Playing = (state == "Damaging")
	model.Arch.Light.Color = (state == "Damaging" and Color3.new(1, 0, 0))
		or (state == "Activated" and Color3.new(1, 0.705882, 0.411765))
		or (state == "Warning" and Color3.new(1, 1, 0.411765))
		or Color3.new(0.411765, 1, 0.411765)
	
	if model.Enabled.Value == true then
		start:Pause()
		stop:Play()
	else
		stop:Pause()
		start:Play()
	end
	
	model.Debounce.Value = false -- Ready to change
end

model.Enabled.Changed:Connect(onChange)
model.PrimaryPart:GetAttributeChangedSignal("State"):Connect(onChange)

onChange()