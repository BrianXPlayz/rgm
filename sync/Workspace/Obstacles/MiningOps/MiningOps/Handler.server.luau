-- very basics
local model = script.Parent
local light = model.Torch.Bulb
local ts = game:GetService("TweenService")

function onChange()
	light.Sparks.Enabled = model.Enabled.Value
	model.WarnPart.Loop.Playing = model.Enabled.Value
	
	model.Debounce.Value = false -- Ready to change
end

model.Enabled.Changed:Connect(onChange)
model.PrimaryPart:GetAttributeChangedSignal("State"):Connect(onChange)

onChange()

function kaboom()
	if model.Failed.Value ~= true then
		return
	end
	
	-- Faileffects
	model.WarnPart.kaboom:Play()
	for _, part in ipairs(model.WarnPart:GetDescendants()) do
		if part:IsA("ParticleEmitter") then
			part:Emit(part:GetAttribute("EmitCount") or 1)
		end
	end
end

model.Failed:GetPropertyChangedSignal("Value"):Connect(kaboom)