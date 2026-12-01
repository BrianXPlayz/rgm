local ts = game:GetService("TweenService")
local HTTPService = game:GetService("HttpService")
local tinfo = TweenInfo.new(math.min(script.Parent.Duration.Value/2, 0.05), Enum.EasingStyle.Linear)
local fade = ts:Create(script.Parent.ParryPerfect, tinfo, {Transparency = 0})
local fade2 = ts:Create(script.Parent.ParrySour, tinfo, {Transparency = 0})
local out = ts:Create(script.Parent.ParryPerfect, tinfo, {Transparency = 1})
local out2 = ts:Create(script.Parent.ParrySour, tinfo, {Transparency = 1})

local init = os.clock()

script.Parent.Name = "Parry"

repeat
	task.wait()
until script.Parent.Parent:FindFirstChild("Humanoid") ~= nil or os.clock() - init >= script.Parent.Duration.Value
if script.Parent.Parent:FindFirstChild("Humanoid") == nil then
	script.Parent:Destroy()
end
fade:Play()
fade2:Play()

local fading = false
local fadeoutToken = nil

function fadeout(instant)
	if fading then return nil end
	fading = true
	local myToken = HTTPService:GenerateGUID(false)
	fadeoutToken = myToken
	
	if instant ~= true then
		out:Play()
		out2:Play()
		out2.Completed:Wait()
	else
		script.Parent.ParryPerfect.Transparency = 1
		script.Parent.ParrySour.Transparency = 1
	end
	if fadeoutToken ~= myToken then return end -- Refreshed, abort destruction
	script.Parent.ParryPerfect.CanQuery = false
	script.Parent.ParryPerfect.CanTouch = false
	script.Parent.ParrySour.CanQuery = false
	task.wait(0.5)
	if fadeoutToken ~= myToken then return end -- Refreshed during wait, abort destruction
	script.Parent:Destroy()
end

script.Parent:WaitForChild("DestroyParry").Event:Connect(fadeout)

function refresh()
	script.Parent.Success.Value = false
	init = os.clock()
	fading = false
	fadeoutToken = {} -- Invalidate any pending fadeout
	fade:Play() -- Re-play fade-in to make parry visible again
	fade2:Play()
end
script.Parent:WaitForChild("Refresh").Event:Connect(refresh)

repeat
	task.wait()
until os.clock() - init >= script.Parent.Duration.Value

fadeout()