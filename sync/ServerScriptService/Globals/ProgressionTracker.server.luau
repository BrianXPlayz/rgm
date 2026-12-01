local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local funnelSteps = {
	Onboarding = {
		"Joined",
		"Shift Start",
		"Shift Complete"
	}
}

local function logFunnel(plr, funnelName, stepIndex)
	local steps = funnelSteps[funnelName]
	if not steps then return end

	local stepName = steps[stepIndex]
	if not stepName then return end

	if funnelName == "Onboarding" then
		AnalyticsService:LogOnboardingFunnelStepEvent(plr, stepIndex, stepName)
	else
		AnalyticsService:LogFunnelStepEvent(
			plr,
			funnelName,
			game:GetService("HttpService"):GenerateGUID(false),
			stepIndex,
			stepName
		)
	end
end

local function handleFunnel(plr, funnelName, stepIndex)
	if typeof(plr) == "Instance" then
		logFunnel(plr, funnelName, stepIndex)
		return
	end

	-- broadcast fallback
	for _, player in ipairs(Players:GetPlayers()) do
		logFunnel(player, funnelName, stepIndex)
	end
end

local Events = ReplicatedStorage:WaitForChild("Events")

Events:WaitForChild("Funnel").OnServerEvent:Connect(handleFunnel)
Events:WaitForChild("FunnelServer").Event:Connect(handleFunnel)