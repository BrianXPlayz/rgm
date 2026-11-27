--!strict
const ServerScriptService = game:GetService('ServerScriptService')
const Modules = ServerScriptService:FindFirstChild('Modules')

const PioTween = require(Modules.PioTween)

export type Button = Model & {
	ClickDetector: ClickDetector,
	
	Button: MeshPart,
	Speaker: MeshPart
}

export type MegaDoor = Model & {
	Buttons: Folder & {Button},
	
	Left: Model,
	Right: Model,
	
	Sounds: BasePart & {
		OpenClose: Sound
	}
}

const OffsetCFrames = {
	CFrame.new(0, 0, -13),
	CFrame.new(0, 0, 13)
}

const TInfo = TweenInfo.new(6.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

const function Main(Door: MegaDoor)
	const LeftDoor, RightDoor = Door.Left, Door.Right
	const Sound = Door.Sounds.OpenClose
	
	local Open = false
	local Cooldown = false
	
	const function Cycle()
		PioTween:TweenModel(LeftDoor, TInfo, LeftDoor:GetPivot() * (Open and OffsetCFrames[1] or OffsetCFrames[2]))
		PioTween:TweenModel(RightDoor, TInfo, RightDoor:GetPivot() * (Open and OffsetCFrames[2] or OffsetCFrames[1]))
		Sound:Play()
		
		task.wait(10)
		Open = not Open
	end
	
	const function ButtonPress(Button: Button)
		const Sound = Button.Button:FindFirstChildOfClass('Sound')
		if Sound then
			Sound:Play()
		end
		
		if not Cooldown then
			Cooldown = true
			task.defer(function()
				Cycle()
				Cooldown = false
			end)
		end
		
		Button.Button.Material = Enum.Material.Neon
		task.wait(0.2)
		Button.Button.Material = Enum.Material.SmoothPlastic
	end
	
	for _, Button in Door.Buttons:GetChildren() :: {Button} do
		Button.ClickDetector.MouseClick:Connect(function()
			return ButtonPress(Button)
		end)
	end
end

return Main