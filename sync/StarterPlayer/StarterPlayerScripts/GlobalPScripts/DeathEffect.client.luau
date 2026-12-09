print("Loading Death Effect Module By XShockwaveX2335 (Modified by FusionX)")
--// TIP: Keep the RespawnTime between 7-10.

--// Information:

--// In order to make this script function, you have to put me inside of StarterPlayer > StarterPlayerScripts or ReplicatedFirst!


local DoesItMoveUp = true 				--// Your camera moves up when you die, like in Criminality, this is enabled as default.
local StaticCameraPosition = true 		--// When the camera position is too far from the character, it will move closer to the character,
--										enabling this will keep the camera position static.
local CameraMovingUpSpeedDecreaser = 10	--// If the value is decreased, the camera will move up faster on death, otherwise, it will move
--										slower

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Player = game.Players.LocalPlayer
local Camera = game.Workspace.CurrentCamera
local PlayerGui = Player:WaitForChild("PlayerGui")

Player.CharacterAdded:Connect(function(Character)
	RunService:UnbindFromRenderStep("DeathCameraMovement")
	Camera.CameraType = Enum.CameraType.Custom
	local Humanoid = Character:WaitForChild("Humanoid")
	Camera.CameraSubject = Humanoid
	if PlayerGui:FindFirstChild("Death") then
		PlayerGui.Death.Enabled = false
	end
	local CurrentTB = Lighting:FindFirstChild("TemporaryBlurDE")
	local CurrentTCC = Lighting:FindFirstChild("TemporaryCCDE")
	if CurrentTB then CurrentTB:Destroy() end
	if CurrentTCC then
		task.spawn(function()
			local TweenCCNormal = TweenService:Create(CurrentTCC, TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0), {TintColor = Color3.fromRGB(255,255,255), Brightness = 0, Saturation = 0})
			TweenCCNormal:Play()
			wait(1)
			CurrentTCC:Destroy()
		end)
	end
	Humanoid.Died:Connect(function()
		if Player.PlayerGui.Main.Enabled == true then -- In gameplay
			Player.PlayerGui.Death.Enabled = true
			local TemporaryBlur = Instance.new("BlurEffect")
			TemporaryBlur.Name = "TemporaryBlurDE"
			TemporaryBlur.Size = 10
			TemporaryBlur.Parent = Lighting
			if CurrentTCC then
				CurrentTCC:Destroy()
			end
			local TemporaryCC = Instance.new("ColorCorrectionEffect")
			TemporaryCC.Name = "TemporaryCCDE"
			TemporaryCC.TintColor = Color3.fromRGB(255, 204, 204)
			TemporaryCC.Saturation = -1
			TemporaryCC.Brightness = 0.1
			TemporaryCC.Parent = Lighting

			local TweenCC = TweenService:Create(TemporaryCC, TweenInfo.new(0.65, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.2), {TintColor = Color3.fromRGB(216, 245, 255)})
			local TweenBlur = TweenService:Create(TemporaryBlur, TweenInfo.new(0.75), {Size = 0})

			TweenCC:Play()
			TweenBlur:Play()

			local Head = Character:FindFirstChild("Head")
			local CurrentCameraPosition = Camera.CFrame.Position
			local LastHRPPosition = Vector3.new(0,0,0)
			if Character:FindFirstChild("Head") then
				LastHRPPosition = Character:FindFirstChild("Head").Position
			elseif Character.PrimaryPart then
				LastHRPPosition = Character.PrimaryPart.Position
			elseif Character:FindFirstChild("HumanoidRootPart") then
				LastHRPPosition = Character:FindFirstChild("HumanoidRootPart").Position
			end
			local CurrentCameraDistance = (LastHRPPosition - CurrentCameraPosition).Magnitude
			local TotalStep = 0

			Camera.CameraType = Enum.CameraType.Scriptable
			RunService:BindToRenderStep("DeathCameraMovement", 11, function(Step)
				TotalStep += Step
				if Head then
					LastHRPPosition = Head.Position
				elseif Character.PrimaryPart then
					LastHRPPosition = Character.PrimaryPart.Position
				elseif Character:FindFirstChild("HumanoidRootPart") then
					LastHRPPosition = Character:FindFirstChild("HumanoidRootPart").Position
				end
				local AppropriateCameraDistance
				if CurrentCameraDistance >= (Camera.CFrame.Position - LastHRPPosition).Magnitude then
					AppropriateCameraDistance = (Camera.CFrame.Position - LastHRPPosition).Magnitude
				else
					AppropriateCameraDistance = CurrentCameraDistance
				end
				local SomeCFrame = CFrame.lookAt(LastHRPPosition, Camera.CFrame.Position) * CFrame.new(0,0,-AppropriateCameraDistance)
				local CameraUpMovement = Vector3.new(0,TotalStep * (TotalStep / CameraMovingUpSpeedDecreaser),0)
				if not DoesItMoveUp then CameraUpMovement = Vector3.new(0,0,0) end
				if StaticCameraPosition then SomeCFrame = Camera.CFrame end
				local LookAtCFrame = CFrame.lookAt(SomeCFrame.Position + CameraUpMovement, LastHRPPosition)
				Camera.CFrame = Camera.CFrame:Lerp(LookAtCFrame, Step * 2)
			end)
			local TweenCCBlack = TweenService:Create(TemporaryCC, TweenInfo.new(6), {TintColor = Color3.fromRGB(0,0,0), Brightness = -2.5})
			local TweenBlurHide = TweenService:Create(TemporaryBlur, TweenInfo.new(4), {Size = 60})
			RunService:UnbindFromRenderStep("DeathCameraMovement")
			
			CurrentTB = Lighting:FindFirstChild("TemporaryBlurDE")
			CurrentTCC = Lighting:FindFirstChild("TemporaryCCDE")
			if CurrentTB then CurrentTB:Destroy() end
			if CurrentTCC then
				task.spawn(function()
					local TweenCCNormal = TweenService:Create(CurrentTCC, TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 0, false, 0), {TintColor = Color3.fromRGB(255,255,255), Brightness = 0, Saturation = 0})
					TweenCCNormal:Play()
					wait(0.25)
					CurrentTCC:Destroy()
				end)
			end
		else
			Player.PlayerGui.Death.Enabled = true
		end
	end)
end)
print("XShockwaveX2335's Death Effect Module is running with no issues!")