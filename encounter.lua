-- Loomian Legacy Remote Observer UI (Observation Only)
-- Pure inspection tool. Does not modify game state.
-- Updated: Added Minimize

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ====================== CONFIG ======================
local MAX_LOGS = 400
local DEFAULT_FILTER = ""
-- ====================================================

-- State
local logs = {}
local isPaused = false
local autoScroll = true
local currentFilter = DEFAULT_FILTER:lower()
local isMinimized = false
local originalSize = UDim2.new(0, 520, 0, 380)

-- ====================== UI ======================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RemoteObserverUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = originalSize
Main.Position = UDim2.new(0.5, -260, 0.2, 0)
Main.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 8)
Corner.Parent = Main

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(55, 60, 70)
Stroke.Thickness = 1
Stroke.Parent = Main

-- Title Bar
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 32)
TitleBar.BackgroundColor3 = Color3.fromRGB(30, 33, 38)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 8)
TitleCorner.Parent = TitleBar

local TitleFix = Instance.new("Frame")
TitleFix.Size = UDim2.new(1, 0, 0, 10)
TitleFix.Position = UDim2.new(0, 0, 1, -10)
TitleFix.BackgroundColor3 = Color3.fromRGB(30, 33, 38)
TitleFix.BorderSizePixel = 0
TitleFix.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -90, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Remote Observer  •  Observation Only"
Title.TextColor3 = Color3.fromRGB(220, 225, 235)
Title.Font = Enum.Font.GothamMedium
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

-- Minimize Button
local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -62, 0, 2)
MinBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 55)
MinBtn.Text = "–"
MinBtn.TextColor3 = Color3.fromRGB(200, 210, 220)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 18
MinBtn.Parent = TitleBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = MinBtn

-- Close Button
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -30, 0, 2)
CloseBtn.BackgroundColor3 = Color3.fromRGB(50, 30, 30)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 180, 180)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 18
CloseBtn.Parent = TitleBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

-- Content Container (everything that hides when minimized)
local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Size = UDim2.new(1, 0, 1, -32)
Content.Position = UDim2.new(0, 0, 0, 32)
Content.BackgroundTransparency = 1
Content.Parent = Main

-- Control Bar
local ControlBar = Instance.new("Frame")
ControlBar.Size = UDim2.new(1, -16, 0, 34)
ControlBar.Position = UDim2.new(0, 8, 0, 8)
ControlBar.BackgroundTransparency = 1
ControlBar.Parent = Content

local FilterBox = Instance.new("TextBox")
FilterBox.Size = UDim2.new(0.48, 0, 1, 0)
FilterBox.BackgroundColor3 = Color3.fromRGB(35, 38, 45)
FilterBox.PlaceholderText = "Filter (Encounter, Battle, Gleam...)"
FilterBox.Text = DEFAULT_FILTER
FilterBox.TextColor3 = Color3.fromRGB(220, 225, 235)
FilterBox.PlaceholderColor3 = Color3.fromRGB(120, 125, 135)
FilterBox.Font = Enum.Font.Gotham
FilterBox.TextSize = 13
FilterBox.ClearTextOnFocus = false
FilterBox.Parent = ControlBar

local FilterCorner = Instance.new("UICorner")
FilterCorner.CornerRadius = UDim.new(0, 6)
FilterCorner.Parent = FilterBox

local function makeButton(text, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 72, 1, 0)
	btn.BackgroundColor3 = color
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(240, 245, 255)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 12
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	return btn
end

local PauseBtn = makeButton("Pause", Color3.fromRGB(60, 70, 90))
PauseBtn.Position = UDim2.new(0.50, 6, 0, 0)
PauseBtn.Parent = ControlBar

local ClearBtn = makeButton("Clear", Color3.fromRGB(70, 50, 50))
ClearBtn.Position = UDim2.new(0.50, 84, 0, 0)
ClearBtn.Parent = ControlBar

local AutoScrollBtn = makeButton("Auto: ON", Color3.fromRGB(45, 75, 55))
AutoScrollBtn.Position = UDim2.new(0.50, 162, 0, 0)
AutoScrollBtn.Size = UDim2.new(0, 78, 1, 0)
AutoScrollBtn.Parent = ControlBar

-- Log Area
local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, -16, 1, -70)
LogFrame.Position = UDim2.new(0, 8, 0, 50)
LogFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
LogFrame.BorderSizePixel = 0
LogFrame.ScrollBarThickness = 6
LogFrame.ScrollBarImageColor3 = Color3.fromRGB(80, 85, 95)
LogFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
LogFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogFrame.Parent = Content

local LogCorner = Instance.new("UICorner")
LogCorner.CornerRadius = UDim.new(0, 6)
LogCorner.Parent = LogFrame

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 2)
ListLayout.Parent = LogFrame

local ListPadding = Instance.new("UIPadding")
ListPadding.PaddingTop = UDim.new(0, 4)
ListPadding.PaddingBottom = UDim.new(0, 4)
ListPadding.PaddingLeft = UDim.new(0, 6)
ListPadding.PaddingRight = UDim.new(0, 6)
ListPadding.Parent = LogFrame

-- Status
local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -16, 0, 18)
Status.Position = UDim2.new(0, 8, 1, -22)
Status.BackgroundTransparency = 1
Status.Text = "Ready • Hooks active"
Status.TextColor3 = Color3.fromRGB(140, 150, 165)
Status.Font = Enum.Font.Gotham
Status.TextSize = 11
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.Parent = Content

-- ====================== LOGIC ======================

local function safeString(v)
	local t = typeof(v)
	if t == "string" or t == "number" or t == "boolean" then
		return tostring(v)
	elseif t == "Instance" then
		return v:GetFullName()
	elseif t == "table" then
		local ok, encoded = pcall(function()
			return HttpService:JSONEncode(v)
		end)
		return ok and encoded or "[table]"
	elseif t == "Vector3" or t == "CFrame" or t == "Color3" then
		return tostring(v)
	end
	return "[" .. t .. "]"
end

local function createLogEntry(direction, remoteName, argsText)
	local entry = Instance.new("TextLabel")
	entry.Size = UDim2.new(1, -4, 0, 0)
	entry.AutomaticSize = Enum.AutomaticSize.Y
	entry.BackgroundTransparency = 1
	entry.TextXAlignment = Enum.TextXAlignment.Left
	entry.TextYAlignment = Enum.TextYAlignment.Top
	entry.Font = Enum.Font.Code
	entry.TextSize = 12
	entry.TextWrapped = true
	entry.RichText = true

	local color = direction == "S→C" and "80,220,140" or "100,170,255"
	entry.Text = string.format(
		'<font color="rgb(%s)">[%s]</font> <font color="rgb(180,185,195)">%s</font>\n%s',
		color, direction, remoteName, argsText
	)

	entry.Parent = LogFrame
	return entry
end

local function refreshVisible()
	for _, child in ipairs(LogFrame:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local shown = 0
	for i = math.max(1, #logs - MAX_LOGS + 1), #logs do
		local log = logs[i]
		if currentFilter == "" or log.search:find(currentFilter, 1, true) then
			createLogEntry(log.dir, log.name, log.args)
			shown += 1
		end
	end

	if autoScroll then
		task.defer(function()
			LogFrame.CanvasPosition = Vector2.new(0, LogFrame.AbsoluteCanvasSize.Y)
		end)
	end

	Status.Text = string.format("Logs: %d  •  Shown: %d  •  %s", #logs, shown, isPaused and "PAUSED" or "Live")
end

local function addLog(direction, remoteName, ...)
	if isPaused then return end

	local args = {...}
	local parts = {}
	for i, v in ipairs(args) do
		table.insert(parts, string.format("[%d] %s", i, safeString(v)))
	end
	local argsText = #parts > 0 and table.concat(parts, "  |  ") or "(no args)"

	local entry = {
		dir = direction,
		name = remoteName,
		args = argsText,
		search = (remoteName .. " " .. argsText):lower()
	}

	table.insert(logs, entry)

	if #logs > MAX_LOGS + 50 then
		for _ = 1, 50 do
			table.remove(logs, 1)
		end
	end

	if currentFilter == "" or entry.search:find(currentFilter, 1, true) then
		refreshVisible()
	else
		Status.Text = string.format("Logs: %d  •  %s", #logs, isPaused and "PAUSED" or "Live")
	end
end

-- ====================== HOOKS ======================

local function hookRemote(remote)
	if remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function(...)
			addLog("S→C", remote:GetFullName(), ...)
		end)
	elseif remote:IsA("RemoteFunction") then
		local old = remote.OnClientInvoke
		remote.OnClientInvoke = function(...)
			addLog("S→C", remote:GetFullName() .. " (RF)", ...)
			if old then
				return old(...)
			end
		end
	end
end

local function scan(container)
	for _, obj in ipairs(container:GetDescendants()) do
		if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
			hookRemote(obj)
		end
	end
	container.DescendantAdded:Connect(function(obj)
		if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
			task.wait(0.05)
			hookRemote(obj)
		end
	end)
end

scan(ReplicatedStorage)

-- ====================== BUTTONS + MINIMIZE ======================

local function toggleMinimize()
	isMinimized = not isMinimized

	if isMinimized then
		Content.Visible = false
		Main.Size = UDim2.new(0, 520, 0, 32)
		MinBtn.Text = "□"          -- restore icon
		Title.Text = "Remote Observer (Minimized)"
	else
		Content.Visible = true
		Main.Size = originalSize
		MinBtn.Text = "–"
		Title.Text = "Remote Observer  •  Observation Only"
	end
end

MinBtn.MouseButton1Click:Connect(toggleMinimize)

-- Also allow clicking the title bar to restore when minimized
TitleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and isMinimized then
		toggleMinimize()
	end
end)

CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
end)

PauseBtn.MouseButton1Click:Connect(function()
	isPaused = not isPaused
	PauseBtn.Text = isPaused and "Resume" or "Pause"
	PauseBtn.BackgroundColor3 = isPaused and Color3.fromRGB(70, 90, 50) or Color3.fromRGB(60, 70, 90)
	Status.Text = isPaused and "PAUSED" or "Live"
end)

ClearBtn.MouseButton1Click:Connect(function()
	logs = {}
	refreshVisible()
end)

AutoScrollBtn.MouseButton1Click:Connect(function()
	autoScroll = not autoScroll
	AutoScrollBtn.Text = autoScroll and "Auto: ON" or "Auto: OFF"
	AutoScrollBtn.BackgroundColor3 = autoScroll and Color3.fromRGB(45, 75, 55) or Color3.fromRGB(60, 60, 70)
end)

FilterBox:GetPropertyChangedSignal("Text"):Connect(function()
	currentFilter = FilterBox.Text:lower()
	refreshVisible()
end)

-- Initial
refreshVisible()
print("[RemoteObserver] UI loaded with Minimize support.")
