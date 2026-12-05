local module = {}

local CollectionService = game:GetService("CollectionService")
local alarmList = {}

for i,v in pairs(alarmList) do
	if v:IsA("Model") then
		table.insert(alarmList, v)
	end
end
game.Workspace.Systems.Alarms.ChildAdded:Connect(function(v)
	if v:IsA("Model") then
		table.insert(alarmList, v)
	end
end)
for i,v in pairs(CollectionService:GetTagged("Alarm")) do
	table.insert(alarmList, v)
end
game:GetService("CollectionService"):GetInstanceAddedSignal("Alarm"):Connect(function(v)
	table.insert(alarmList, v)
end)

function module.AlarmStart(color:Color3, sound, speed, volume)
	if type(sound) ~= "string" then
		sound = ""
	end
	for i,v in pairs(alarmList) do
		if v:IsA("Model") then
			for i,v in pairs(v.Light:GetChildren()) do
				if v:IsA("SpotLight") then
					v.Enabled = true
					v.Color = color
				end
			end
			v.Light.Material = Enum.Material.Neon
			v.Light.Color = color
			--v.Light2.Color = color
			v.Base.Alarm.SoundId = sound
			if speed then
				v.Base.Alarm.PlaybackSpeed = speed
			else
				v.Base.Alarm.PlaybackSpeed = 1
			end
			if volume then
				v.Base.Alarm.Volume = volume
			else
				v.Base.Alarm.Volume = 0.5
			end
			v.LightBase.HingeConstraint.AngularVelocity = 2.5
			v.Base.Alarm:Play()
		end
	end
end

function module.StopAlarms()
	for i,v in pairs(alarmList) do
		if v:IsA("Model") then
			for i,v in pairs(v.Light:GetChildren()) do
				if v:IsA("SpotLight") then
					v.Enabled = false
				end
			end
			v.Light.Color = Color3.new(1, 0, 0)
			v.Light.Material = Enum.Material.SmoothPlastic
			v.LightBase.HingeConstraint.AngularVelocity = 0
			v.Base.Alarm:Stop()
		end
	end
end


return module
