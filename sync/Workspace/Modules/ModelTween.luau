return function(Model : Model,Position : CFrame,Time : number,EasingStyle : Enum.EasingStyle,EasingDirection : Enum.EasingDirection) : {nil}
	spawn(function()
		if (typeof(Position) ~= "CFrame") then
			error("Please insert the CFrame Value")
		end
		if (typeof(Time) ~= "number") then
			error("Please insert the number time")
		end
		if (typeof(Model) == "Instance") and Model:IsA("Model") then
			local val = Instance.new("CFrameValue")
			val.Value = Model:GetPivot()
			local heartbeat = game:GetService("RunService").Stepped:Connect(function()
				Model:PivotTo(val.Value)
			end)
			local t = game:GetService("TweenService"):Create(val,TweenInfo.new(Time,EasingStyle,EasingDirection),{Value = Position})
			t:Play()
			t.Completed:Wait()
			t:Destroy()
			heartbeat:Disconnect()
		else
			error("Please insert the model")
		end
	end)
end

