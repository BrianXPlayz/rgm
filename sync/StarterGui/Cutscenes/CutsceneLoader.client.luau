local cutscenesFolder = game:GetService("ReplicatedStorage"):WaitForChild("CutsceneManagement")
local events = game:GetService("ReplicatedStorage"):WaitForChild("Events")

local plr = game:GetService("Players").LocalPlayer
local cc = game.Workspace.CurrentCamera

cc.FieldOfView = 70

local current = nil
local dead = false

function loadCutscene(cutscene, ...)
	local cscript = cutscenesFolder.Cutscenes:FindFirstChild(cutscene)
	if cscript ~= nil then
		local init = os.clock()
		
		local flags = {
			Busy = (cscript:FindFirstChild("IgnoreBusy") and cscript.IgnoreBusy.Value == true),
			Combative = (cscript:GetAttribute("Combative") == true),
			Alive = (cscript:GetAttribute("CleanOnDeath") == true)
		}
		if current and current.Parent == script.Parent.Scripts then
			-- Priority check
			if current.Priority.Value >= cscript.Priority.Value then
				print("Cutscene "..cscript.Name.." queued")
				repeat -- Wait until available
					if flags["Alive"] and dead then
						return nil -- Self-explanatory
					end
					task.wait()
				until current == nil or current.Parent ~= script.Parent.Scripts
			end
		end
		
		local success = false
		while os.clock() - init <= cscript.MaxDesync.Value do
			if flags["Alive"] and dead then
				return nil -- Self-explanatory
			end
			if flags["Busy"] and plr.Character and plr.Character:FindFirstChild("CharacterState") then
				if plr.Character.CharacterState.Value ~= "Busy" then
					success = true
					break -- Done!
				end
			else
				success = true
				break
			end
			task.wait()
		end
		if not success then
			return nil
		end
		
		if current and current.Parent == script.Parent.Scripts then
			-- A priority cancel took place
			print("Cutscene "..current.Name.." cancelled")
			if current:FindFirstChild("Cleanup") then
				current.Cleanup:Fire()
			else
				--[[
				Lazy solution for now.
				The other cutscene should override it anyway
				We do need to have a folder client side for
				cutscene items like actors, props, etc that
				we can instantly clear if need be.
				Tweens get stopped by the script being destroyed
				but not those Instances...
				]]
				current:Destroy()
			end
		end
		
		local clone = cscript:Clone()
		clone.Parent = script.Parent.Scripts
		clone.Enabled = true
		current = clone
		if clone:FindFirstChild("SetParams") then -- Add arguments
			if clone:FindFirstChild("Initialized") then
				repeat
					task.wait()
				until clone.Initialized.Value == true
			end
			clone.SetParams:Fire(...)
		end
	end
end

cutscenesFolder:WaitForChild("StartCutscene").OnClientEvent:Connect(loadCutscene)
cutscenesFolder:WaitForChild("StartCutsceneClient").Event:Connect(loadCutscene)

function onDeath()
	-- Cleanup any cutscenes marked as cleaning up on death
	dead = true
	for _, obj in ipairs(script.Parent.Scripts:GetChildren()) do
		if obj:GetAttribute("CleanOnDeath") == true and obj:FindFirstChild("Cleanup") then
			obj.Cleanup:Fire()
		end
	end
end
script.Cleanup.Event:Connect(function()
	onDeath()
	dead = false
end)

local char = plr.Character
if char then
	char:WaitForChild("Humanoid").Died:Once(onDeath)
end
plr.CharacterAdded:Connect(function(c)
	dead = false
	char = c
	char:WaitForChild("Humanoid").Died:Once(onDeath)
end)

-- Captions
local currentCaption = nil -- For early cancelling
local capFrame = script.Parent.Captions
function caption(speaker, text, duration, opts)
	--[[
	opts: {
		Alert: bool (whether the ! shows up next to the speaker)
		SpeakerColor: Color3
		Sound: Instance or string (plays on start)
	}
	]]
	if type(duration) ~= "number" or duration < 0 then
		duration = 5
	end
	if type(opts) ~= "table" then
		opts = {}
	end
	
	currentCaption = coroutine.running() -- Unique per run
	
	-- Set the actual values of text
	capFrame.Visible = true
	capFrame.Speaker.Value.Text = speaker
	capFrame.Caption.Text = text
	
	local blinks
	if opts.Alert == true then
		blinks = task.spawn(function()
			while true do
				capFrame.Speaker.Alert1.Visible = true
				capFrame.Speaker.Alert2.Visible = true
				task.wait(1/3)
				capFrame.Speaker.Alert1.Visible = false
				capFrame.Speaker.Alert2.Visible = false
				task.wait(1/3)
			end
		end)
	else
		capFrame.Speaker.Alert1.Visible = false
		capFrame.Speaker.Alert2.Visible = false
	end
	
	capFrame.Speaker.Value.TextColor3 = (typeof(opts.SpeakerColor) == "Color3" and opts.SpeakerColor or capFrame.Speaker.Value.TextColor3)
	
	local soundToPlay
	if typeof(opts.Sound) == "Instance" or typeof(opts.Sound) == "string" then
		if typeof(opts.Sound) == "Instance" then
			soundToPlay = opts.Sound:Clone()
		elseif typeof(opts.Sound) == "string" then
			soundToPlay = Instance.new("Sound")
			soundToPlay.SoundId = opts.Sound
			soundToPlay:AddTag("SoundEffect")
		end
	else
		soundToPlay = Instance.new("Sound")
		soundToPlay.SoundId = "rbxassetid://78552703482239"
		soundToPlay:AddTag("SoundEffect")
	end
	soundToPlay.Parent = script.Parent
	soundToPlay.Playing = true
	
	local start = os.clock()
	repeat
		task.wait()
	until os.clock() - start >= duration or currentCaption ~= coroutine.running()
	
	if soundToPlay then
		soundToPlay:Destroy()
	end
	if blinks then
		task.cancel(blinks)
	end
	capFrame.Speaker.Alert1.Visible = false
	capFrame.Speaker.Alert2.Visible = false
	if currentCaption ~= coroutine.running() then
		return -- Next one will handle cleanup
	end
	
	capFrame.Visible = false
end

events.Caption.OnClientEvent:Connect(caption)
events.CaptionLocal.Event:Connect(caption)