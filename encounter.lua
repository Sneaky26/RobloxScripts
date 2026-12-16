local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local scanRemote = RS:FindFirstChild("ScanNext")

local COOLDOWN = 2
local TEST_MODE = true -- set false once the server script is ready
local busy = false

local gui = Instance.new("ScreenGui")
gui.Name = "ScannerGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Size = UDim2.new(0, 140, 0, 44)
button.Position = UDim2.new(1, -160, 1, -120)
button.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 18
button.Text = "Scan (E)"
button.Parent = gui
Instance.new("UICorner", button)

local label = Instance.new("TextLabel")
label.Size = UDim2.new(0, 260, 0, 40)
label.Position = UDim2.new(0.5, -130, 0, 20)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.BackgroundTransparency = 0.3
label.TextColor3 = Color3.new(1, 1, 1)
label.Font = Enum.Font.Gotham
label.TextSize = 18
label.Text = ""
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label)

local function getResult()
	if TEST_MODE or not scanRemote then
		local fake = {"Dripple", "Embit", "Rare Thing"}
		return fake[math.random(#fake)]
	end
	return scanRemote:InvokeServer()
end

local function scan()
	if busy then return end
	busy = true

	local result = getResult()
	label.Text = result and ("Next encounter: " .. result) or "Nothing detected"
	label.Visible = true

	for i = COOLDOWN, 1, -1 do
		button.Text = "Wait " .. i
		task.wait(1)
	end
	button.Text = "Scan (E)"
	busy = false

	task.delay(4, function()
		if not busy then label.Visible = false end
	end)
end

button.Activated:Connect(scan)

UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.E then scan() end
end)
