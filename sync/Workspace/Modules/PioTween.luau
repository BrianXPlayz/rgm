--[[
	Copyright 2024 @PioTheDeveloper
	
	Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files 
	(the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy and/or modify 
	copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
	
	The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
	
	THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES 
	OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE 
	LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR 
	IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
]]

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')
local RunService = game:GetService('RunService')
local Players = game:GetService('Players')

local PioTween = {}

local Settings, Data = {
	['RemoteName'] = "PioTweenHookEvent",
}, {}

--------------------------------------------------------------------------------------------------------------------------------------------

local warn = function(...) if not script:GetAttribute('IgnoreWarnings') then warn(`[PIOTWEEN]: {...}`) end end

for _,v in ReplicatedStorage:GetDescendants() do
	if v.Name == Settings.RemoteName and v:IsA("RemoteEvent") then
		Data['Remote'] = v
		break
	end
end

local Tween = function(InstanceToTween,Info,GoalTable,Callback)
	local TweenObject = TweenService:Create(InstanceToTween,Info,GoalTable)
	
	TweenObject.Completed:Once(function()
		TweenObject:Destroy()
		if Callback then task.spawn(Callback) end
	end)
	
	TweenObject:Play()
end

local TweenModel = function(Model,Info,TGP,Callback)
	local UpdaterValue = Instance.new("CFrameValue")
	local TweenObj = TweenService:Create(UpdaterValue,Info,{Value=TGP})
	
	UpdaterValue.Name = Model.Name.."-PioTween-Animation-Server"
	UpdaterValue.Value = Model:GetPivot()
	UpdaterValue.Parent = Model
	
	UpdaterValue:GetPropertyChangedSignal("Value"):Connect(function()
		Model:PivotTo(UpdaterValue.Value)
	end)
	UpdaterValue.Destroying:Once(function()
		TweenObj:Cancel()
	end)
	TweenObj.Completed:Once(function()
		Model:PivotTo(UpdaterValue.Value)
		TweenObj:Destroy()
		UpdaterValue:Destroy()
		if Callback then task.spawn(Callback) end
	end)
	
	TweenObj:Play()
end

--------------------------------------------------------------------------------------------------------------------------------------------

function PioTween:TweenInstance(InstanceToTween: Instance, Info: TweenInfo, GoalTable: {}): ()
	if not InstanceToTween then warn('Instance argument not provided! Got', InstanceToTween) return end
	if not Info then warn('Info argument not provided! Got', Info) Info = TweenInfo.new() end
	if not GoalTable then warn('GoalTable argument not provided! Got', GoalTable) return end
	
	if typeof(InstanceToTween) ~= "Instance" then warn('Instance argument is not an Instance! Given type is', typeof(InstanceToTween)) return end
	if typeof(Info) ~= "TweenInfo" then warn('Info argument is not a TweenInfo! Given type is', typeof(Info)) Info = TweenInfo.new() end
	if typeof(GoalTable) ~= "table" then warn('GoalTable argument is not a Table! Given type is', typeof(GoalTable)) return end
	
	local IsClientPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Client")
	local IsServerPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Server")

	if IsClientPlaying then IsClientPlaying:Destroy() end
	if IsServerPlaying then IsServerPlaying:Destroy() end
	
	task.spawn(function()
		local Identificator = Instance.new("BoolValue")
		Identificator.Name = InstanceToTween.Name.."-PioTween-Animation-Client"
		
		local ParseData = {
			['Time'] = Info.Time or 1,
			['EasingStyle'] = Info.EasingStyle or Enum.EasingStyle.Sine,
			['EasingDirection'] = Info.EasingDirection or Enum.EasingDirection.InOut,
			['RepeatCount'] = Info.RepeatCount or 0,
			['Reverses'] = Info.Reverses or false,
			['DelayTime'] = Info.DelayTime or 0,
		}
		
		Identificator.Parent = InstanceToTween
		Data.Remote:FireAllClients("TweenInstance", InstanceToTween, ParseData, GoalTable)
		
		task.wait(ParseData.Time)
		task.wait(ParseData.DelayTime)
		
		if not Identificator or not Identificator.Parent or Info.Reverses then
			return
		end
		
		for g,p in GoalTable do
			local ok,msg = pcall(function()
				InstanceToTween[g]=p
			end)
			if not ok then
				warn("Attempted to tween an Instance with no "..g.." value: "..InstanceToTween:GetFullName())
			end
		end
	end)
end

function PioTween:TweenModel(InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame): ()
	if not InstanceToTween then warn('Instance argument not provided! Got', InstanceToTween) return end
	if not Info then warn('Info argument not provided! Got', Info) Info = TweenInfo.new() end
	if not ToCFrame then warn('ToCFrame argument not provided! Got', ToCFrame) return end
	
	if typeof(InstanceToTween) ~= "Instance" then warn('Instance argument is not an Instance! Given type is', typeof(InstanceToTween)) return end
	if typeof(Info) ~= "TweenInfo" then warn('Info argument is not a TweenInfo! Given type is', typeof(Info)) Info = TweenInfo.new() end
	if typeof(ToCFrame) ~= "CFrame" then warn('GoalTable argument is not a CFrame! Given type is', typeof(ToCFrame)) return end
	
	local IsClientPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Client")
	local IsServerPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Server")
	
	if IsClientPlaying then IsClientPlaying:Destroy() end
	if IsServerPlaying then IsServerPlaying:Destroy() end
	
	task.spawn(function()
		local TweenValue = Instance.new("CFrameValue")
		TweenValue.Name = InstanceToTween.Name.."-PioTween-Animation-Client"
		
		local ParseData = {
			['Time'] = Info.Time or 1,
			['EasingStyle'] = Info.EasingStyle or Enum.EasingStyle.Sine,
			['EasingDirection'] = Info.EasingDirection or Enum.EasingDirection.InOut,
			['RepeatCount'] = Info.RepeatCount or 0,
			['Reverses'] = Info.Reverses or false,
			['DelayTime'] = Info.DelayTime or 0,
		}
		
		TweenValue.Parent = InstanceToTween
		Data.Remote:FireAllClients("TweenModel", InstanceToTween, ParseData, ToCFrame)
		
		task.wait(ParseData.Time)
		task.wait(ParseData.DelayTime)
		
		if not TweenValue or not TweenValue.Parent or Info.Reverses then
			return
		end
		
		if not InstanceToTween.PrimaryPart then
			warn('Model', InstanceToTween:GetFullName(), 'has no PrimaryPart! Using set pivot.') -- amazing wow
		end
		InstanceToTween:PivotTo(ToCFrame)
	end)
end

function PioTween:TweenModelWeld(InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame, Callback: () -> ()): ()
	if not InstanceToTween then warn('Instance argument not provided! Got', InstanceToTween) return end
	if not Info then warn('Info argument not provided! Got', Info) Info = TweenInfo.new() end
	if not ToCFrame then warn('ToCFrame argument not provided! Got', ToCFrame) return end
	
	if typeof(InstanceToTween) ~= "Instance" then warn('Instance argument is not an Instance! Given type is', typeof(InstanceToTween)) return end
	if typeof(Info) ~= "TweenInfo" then warn('Info argument is not a TweenInfo! Given type is', typeof(Info)) Info = TweenInfo.new() end
	if typeof(ToCFrame) ~= "CFrame" then warn('GoalTable argument is not a CFrame! Given type is', typeof(ToCFrame)) return end
	
	local IsClientPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Client")
	local IsServerPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Server")
	
	if IsClientPlaying then IsClientPlaying:Destroy() end
	if IsServerPlaying then IsServerPlaying:Destroy() end
	
	if not InstanceToTween.PrimaryPart then
		return warn('Model', InstanceToTween:GetFullName(), 'has no PrimaryPart! Tween creation cancelled.')
	end
	
	task.spawn(function()
		local TweenValue = Instance.new("Configuration") -- this value is not even used, but if you call another tween on the same model then this will at least still cleanup
		TweenValue.Name = InstanceToTween.Name.."-PioTween-Animation-Server"
		TweenValue.Parent = InstanceToTween
		
		local Welds, Parts: {BasePart} = Instance.new('Folder'), {}
		Welds.Name = 'WeldFolder'
		Welds.Parent = TweenValue
		
		local ForceField = Instance.new('ForceField')
		ForceField.Visible = false
		ForceField.Parent = InstanceToTween
		
		for _, Part: BasePart? in InstanceToTween:GetDescendants() do
			if not Part:IsA('BasePart') or Part == InstanceToTween.PrimaryPart then continue end
			local Weld = Instance.new('WeldConstraint')
			Weld.Parent = Welds
			Weld.Part0 = InstanceToTween.PrimaryPart
			Weld.Part1 = Part
			Weld.Enabled = true
			Parts[Part] = Part
		end
		for _, Part: BasePart in Parts do
			Part.Anchored = false
		end
		
		TweenValue.Destroying:Once(function()
			for _, Part: BasePart in Parts do
				Part.Anchored = true
			end
			Welds:Destroy()
			ForceField:Destroy()
		end)
		
		Tween(InstanceToTween.PrimaryPart, Info, {['CFrame'] = ToCFrame}, function()
			TweenValue:Destroy()
			if Callback then task.spawn(Callback) end
		end)
	end)
end

function PioTween:ServerTween(InstanceToTween : Instance, Info: TweenInfo, GoalTable : {}, Callback: () -> ()): ()
	if not InstanceToTween then warn('Instance argument not provided! Got', InstanceToTween) return end
	if not Info then warn('Info argument not provided! Got', Info) Info = TweenInfo.new() end
	if not GoalTable then warn('GoalTable argument not provided! Got', GoalTable) return end
	
	if typeof(InstanceToTween) ~= "Instance" then warn('Instance argument is not an Instance! Given type is', typeof(InstanceToTween)) return end
	if typeof(Info) ~= "TweenInfo" then warn('Info argument is not a TweenInfo! Given type is', typeof(Info)) Info = TweenInfo.new() end
	if typeof(GoalTable) ~= "table" then warn('GoalTable argument is not a Table! Given type is', typeof(GoalTable)) return end
	
	local IsClientPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Client")
	local IsServerPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Server")
	
	if IsClientPlaying then IsClientPlaying:Destroy() end
	if IsServerPlaying then IsServerPlaying:Destroy() end
	
	task.spawn(Tween, InstanceToTween, Info, GoalTable, Callback)
end
function PioTween:ServerTweenInstance(...)
	-- minor spelling mistake, putting this here for convenience
	return PioTween:ServerTween(...)
end

function PioTween:ServerTweenModel(InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame, Callback: () -> ()): ()
	if not InstanceToTween then warn('Instance argument not provided! Got', InstanceToTween) return end
	if not Info then warn('Info argument not provided! Got', Info) Info = TweenInfo.new() end
	if not ToCFrame then warn('ToCFrame argument not provided! Got', ToCFrame) return end
	
	if typeof(InstanceToTween) ~= "Instance" then warn('Instance argument is not an Instance! Given type is', typeof(InstanceToTween)) return end
	if typeof(Info) ~= "TweenInfo" then warn('Info argument is not a TweenInfo! Given type is', typeof(Info)) Info = TweenInfo.new() end
	if typeof(ToCFrame) ~= "CFrame" then warn('GoalTable argument is not a CFrame! Given type is', typeof(ToCFrame)) return end
	
	local IsClientPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Client")
	local IsServerPlaying = InstanceToTween:FindFirstChild(InstanceToTween.Name.."-PioTween-Animation-Server")
	
	if IsClientPlaying then IsClientPlaying:Destroy() end
	if IsServerPlaying then IsServerPlaying:Destroy() end
	
	task.spawn(TweenModel, InstanceToTween, Info, ToCFrame, Callback)
end

--// old methods that can be used if your game used the v1 module before
function PioTween:TweenInstanceOldArgs(InstanceToTween: Instance, Time: number, Style: Enum.EasingStyle, Direction: Enum.EasingDirection, Goals: {})
	return PioTween:TweenInstance(InstanceToTween, TweenInfo.new(Time, Style, Direction), Goals)
end
function PioTween:TweenModelOldArgs(InstanceToTween, ToCFrame: CFrame, Time: number, Goals: {Style: Enum.EasingStyle, Direction: Enum.EasingDirection})
	return PioTween:TweenModel(InstanceToTween, TweenInfo.new(Time, Goals.Style or Enum.EasingStyle.Sine, Goals.Direction or Enum.EasingDirection.InOut), ToCFrame)
end

function PioTween:GetRawService(): TweenService
	return TweenService
end

--------------------------------------------------------------------------------------------------------------------------------------------

export type PioTween = {
	TweenInstance: (self: PioTween, InstanceToTween: Instance, Info: TweenInfo, GoalTable: {[string]: any}) -> (),
	TweenModel: (self: PioTween, InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame) -> (),
	
	ServerTweenInstance: (self: PioTween, InstanceToTween: Instance, Info: TweenInfo, GoalTable: {[string]: any}, Callback: () -> ()) -> (),
	ServerTweenModel: (self: PioTween, InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame, Callback: () -> ()) -> (),
	
	TweenModelWeld: (self: PioTween, InstanceToTween: Model, Info: TweenInfo, ToCFrame: CFrame, Callback: () -> ()) -> (),
	
	TweenInstanceOldArgs: (self: PioTween, InstanceToTween: Instance, Time: number, Style: Enum.EasingStyle, Direction: Enum.EasingDirection, Goals: {}) -> (),
	TweenModelOldArgs: (self: PioTween, InstanceToTween, ToCFrame: CFrame, Time: number, Goals: {Style: Enum.EasingStyle, Direction: Enum.EasingDirection}) -> (),
	
	GetRawService: () -> TweenService
}

if RunService:IsServer() then -- this module is meant to be required on the server, so if any script is trying to run this module on the client, it will error
	return PioTween :: PioTween
end

return error('PioTween can only be required on the server!')