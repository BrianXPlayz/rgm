local GlobalSounds = script.Parent.GlobalSounds
local SFXEvent = game:GetService("ReplicatedStorage").Events.ClickSFXLocal
local CollectionService = game:GetService("CollectionService")
local PGuiGlobal = script.Parent.Parent

local SFX = {
	Open = GlobalSounds.Open,
	Close = GlobalSounds.Close,
	Click = GlobalSounds.Click,
	Confirm = GlobalSounds.Confirm,
	Hover = GlobalSounds.Hover,
	Cancel = GlobalSounds.Cancel,
	Warning = GlobalSounds.Warning,
	Vineboom = GlobalSounds.Vineboom,
}

function Play(SFXToPlay:string,VolumeMult:number,Speed:number)
	if SFX[SFXToPlay] then
		SFX[SFXToPlay]:Play()
		if VolumeMult then
			SFX[SFXToPlay].Volume = SFX[SFXToPlay].Volume * VolumeMult
		end
		if Speed then
			SFX[SFXToPlay].PlaybackSpeed = Speed
		end
	else
		warn("Attempted to play an invalid SFX: "..tostring(SFXToPlay))
	end
end

local function OnPressed(Button,ConnectedSFX)
	local TempFunction = function()
		Play(Button:GetAttribute("SFX"),1,1)
	end
	Button.Activated:Connect(TempFunction)

end

local function OnHover(Button)
	local TempFunction = function()
		Play("Hover",1,1)
	end
	Button.MouseEnter:Connect(TempFunction)
end

for _,v in CollectionService:GetTagged("ClickSFX") do
	OnHover(v)
	OnPressed(v,v:GetAttribute("SFX"))
end
CollectionService:GetInstanceAddedSignal("ClickSFX"):Connect(function(ch)
	OnHover(ch)
	OnPressed(ch, ch:GetAttribute("SFX"))
end)

SFXEvent.Event:Connect(Play)