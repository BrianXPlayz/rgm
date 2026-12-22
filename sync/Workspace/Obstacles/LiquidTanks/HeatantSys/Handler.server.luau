-- very basics
local model = script.Parent
local ts = game:GetService("TweenService")
local rs = game:GetService("RunService")
local util = require(game:GetService("ReplicatedStorage").Modules.Utility)

local lOrigin = model.Liquid.Position
local lSize = model.Liquid.Size
local connection = nil

local restoreTweens = {
	ts:Create(model.Liquid, TweenInfo.new(0.2), {
		Size = lSize, Position = lOrigin
	}),
	ts:Create(model.Panel.LeverStructure.Lever.Handle, TweenInfo.new(0.2), {
		CFrame = model.TweenTargets.Activated.CFrame
	})
}
local breakTweens = {
	ts:Create(model.Panel.LeverStructure.Lever.Handle, TweenInfo.new(0.2), {
		CFrame = model.TweenTargets.Deactivated.CFrame
	})
}
local level = 100

function update(override)
	local percent
	local activeTime = model.PrimaryPart:GetAttribute("ActiveTime")
	local damageTime = model.PrimaryPart:GetAttribute("DamageTime")
	if activeTime == nil or damageTime == nil or override == true then
		percent = 0 -- No percent to track
	else
		percent = (game.Workspace:GetServerTimeNow() - activeTime) / (damageTime - activeTime)
	end
	percent = math.clamp(1 - percent, 0, 1)
	
	model.Liquid.Size = lSize * vector.create(1, percent, 1)
	model.Liquid.Position = lOrigin - vector.create(0, lSize.Y * (1 - percent) * 0.5, 0)
	
	model.Screen.SurfaceGui.Content.Level.Text = util.format_int(percent * 100, 2).."%"
	model.Panel.Screen.SurfaceGui.Content.Level.Bar.Size = UDim2.fromScale(1, percent)
	
	model.Screen.SurfaceGui.Content.Level.TextColor3 = (model.PrimaryPart:GetAttribute("State") == "Damaging") and Color3.new(1, 0, 0)
		or Color3.new(1, 1, 1)
end

function onChange()
	local state = model.PrimaryPart:GetAttribute("State")
	model.Panel.Base.Smoke.Enabled = model.Enabled.Value
	model.WarnPart.Active.Playing = model.Enabled.Value
	model.WarnPart.Damaging.Playing = (state == "Damaging")
	
	if model.Enabled.Value == true then
		if connection == nil then
			-- Positive edge
			connection = rs.Heartbeat:Connect(update)
			for _, v in ipairs(breakTweens) do
				v:Play()
			end
		end
		
		model.Panel.Screen.SurfaceGui.Content.Intake.Text = "0.00%/s"
		model.Panel.Screen.SurfaceGui.Content.Output.Text = "A LOT/s"
	else
		level = 100
		if connection ~= nil then
			connection:Disconnect()
			connection = nil
			for _, v in ipairs(restoreTweens) do
				v:Play()
			end
			update(true) -- Resets to nothing
		end
		
		model.Panel.Screen.SurfaceGui.Content.Intake.Text = "0.05%/s"
		model.Panel.Screen.SurfaceGui.Content.Output.Text = "0.05%/s"
	end
	
	model.Debounce.Value = false -- Ready to change
end

model.Enabled.Changed:Connect(onChange)
model.PrimaryPart:GetAttributeChangedSignal("State"):Connect(onChange)

onChange()