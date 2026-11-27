return function(Vargs)
	local server, service = Vargs.Server, Vargs.Service
	
	server.Commands.CocaCola = {
		Prefix = server.Settings.PlayerPrefix;
		Commands = {"espuma", "cocacola", "coke", "foam"};
		Args = {};
		Description = "COCA COLA ESPUMA!";
		AdminLevel = 1200;
		Hidden = false;
		Fun = true;
		Function = function(plr:Player, args:{string}, data)
			local volume = 1
			local looped = false
			local espuma = 7209200833
			local audio = service.New("Sound", {
				Volume = volume;
				Looped = looped;
				Pitch = 1;
				Name = "ADONIS_AUDIO";
				SoundId = "rbxassetid://"..espuma;
			})
			for i, v in ipairs(service.GetPlayers(plr, plr.Name)) do
				server.Remote.Send(v, "Function", "ChatMessage", service.Filter("COCA COLA ESPUMA!", plr, v), Color3.new(math.random(0,255)/255, math.random(0,255)/255, math.random(0,255)/255))
				local char = v.Character
				local rootPart = char and char:FindFirstChild("HumanoidRootPart")
				if rootPart then
					local new = audio:Clone()

					if looped == false then
						new.Ended:Connect(function()
							new:Destroy() -- Destroy character audio after sound is finished if loop is off.
						end)
					end

					new.Parent = rootPart
					new:Play()
				end
			end
			wait(2.14)
			for _, v in ipairs(service.GetPlayers(plr, plr.Name)) do
				if v.Character and v.Character.PrimaryPart then
					service.New("Explosion", {
						Archivable = false;
						BlastPressure = 0;
						BlastRadius = 0;
						Visible = true;
						Position = v.Character.PrimaryPart.Position;
						Parent = workspace.Terrain;
					})
				end
			end
		end,
	}
end
