local ts = game:GetService("TweenService")
local HTTPService = game:GetService("HttpService")
local tinfo = TweenInfo.new(math.min(script.Parent.Duration.Value/2, 0.05), Enum.EasingStyle.Linear)

local init = 0

script.Parent.Name = "Parry"
local char = script.Parent.Parent

repeat
	task.wait()
until script.Parent.Parent:FindFirstChild("Humanoid") ~= nil or os.clock() - init >= script.Parent.Duration.Value
if script.Parent.Parent:FindFirstChild("Humanoid") == nil then
	script.Parent:Destroy()
end

local fading = false

function fadeout(instant)
	if fading then return nil end
	fading = true
	script.Parent.ParryPerfect.CanQuery = false
	script.Parent.ParryPerfect.CanTouch = false
	script.Parent.ParrySour.CanQuery = false
	task.wait(0.5)
	script.Parent:Destroy()
end

script.Parent:WaitForChild("DestroyParry").Event:Connect(fadeout)

function refresh()
	if fading then return nil end
	script.Parent.Success.Value = false
	init = 0
end
script.Parent:WaitForChild("Refresh").Event:Connect(refresh)

repeat
	if char:FindFirstChild("Hitstop") and char.Hitstop.Value > 0 then
		task.wait()
	else
		init += task.wait()
	end
until init >= script.Parent.Duration.Value

fadeout()