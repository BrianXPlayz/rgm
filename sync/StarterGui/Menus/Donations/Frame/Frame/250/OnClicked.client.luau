local ProductModule = require(script.Parent.Parent.Parent.Parent.ServerHandler.Products)
local plr = game.Players.LocalPlayer

script.Parent.MouseButton1Click:Connect(function()
	local productID = 3610413820
	script.Parent.Parent.Parent.Parent.ServerHandler.UpdatePlayerDonoStats:FireServer(productID)
end)