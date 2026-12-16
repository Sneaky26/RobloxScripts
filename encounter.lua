-- Loomian Legacy Remote Observer UI
-- Hardened + Regression Fixed Version
-- Observation Only

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ====================== CONFIG ======================
local MAX_LOGS = 300
local DEFAULT_FILTER = ""
local REFRESH_INTERVAL = 0.12          -- batch UI updates (important)
-- ====================================================

-- Prevent multiple instances
if PlayerGui:FindFirstChild("RemoteObserverUI") then
	PlayerGui.RemoteObserverUI:Destroy()
end

local logs = {}
local isPaused = false
local autoScroll = true
local currentFilter = DEFAULT_FILTER:lower()
local isMinimized = false
local needsRefresh = false
local originalSize = UDim2.new(0, 560, 0, 420)

-- ====================== UI ======================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RemoteObserverUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 9999
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = originalSize
Main.Position = UDim2.new(0.5, -280, 0.15, 0)
Main.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(60, 65, 75)
Stroke.Thickness = 1.5
Stroke.Parent = Main

-- Title Bar
local TitleBar = Instance.new("Frame")
TitleBar.Name = "TitleBar"
TitleBar.Size = UDim2.new(1, 0, 0, 38)
TitleBar.BackgroundColor3 = Color3.fromRGB(32, 35, 42)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main

Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 10)

local TitleBottom = Instance.new("Frame")
TitleBottom.Size = UDim2.new(1, 0, 0, 14)
TitleBottom.Position = UDim2.new(0, 0, 1, -14)
TitleBottom.BackgroundColor3 = Color3.fromRGB(32, 35, 42)
TitleBottom.BorderSizePixel = 0
TitleBottom.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -110, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Remote Observer  •  Observation Only"
Title.TextColor3 = Color3.fromRGB(230, 235, 245)
Title.Font = Enum.Font.GothamMedium
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

-- Buttons
local function createTitleButton(text, posX, bg, textColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 34, 0, 34)
	btn.Position = UDim2.new(1, posX, 0, 2)
	btn.BackgroundColor3 = bg
	btn.Text = text
	btn.TextColor3 = textColor
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.AutoButtonColor = false
	btn.ZIndex = 10
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	btn.Parent = TitleBar
	return btn
end

local MinBtn = createTitleButton("–", -78, Color3.fromRGB(45, 50, 60), Color3.fromRGB(210, 220, 230))
local CloseBtn = createTitleButton("×", -40, Color3.fromRGB(70, 35, 35), Color3.fromRGB(255, 190, 190))

local function addHover(btn, normal, hover)
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = hover}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = normal}):Play()
	end)
end

addHover(MinBtn, Color3.fromRGB(45, 50, 60), Color3.fromRGB(65, 75, 95))
addHover(CloseBtn, Color3.fromRGB(70, 35, 35), Color3.fromRGB(110, 45, 45))

-- Content
local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Size = UDim2.new(1, 0, 1, -38)
Content.Position = UDim2.new(0, 0, 0, 38)
Content.BackgroundTransparency = 1
Content.Parent = Main

-- Control Bar
local ControlBar = Instance.new("Frame")
ControlBar.Size = UDim2.new(1, -20, 0, 36)
ControlBar.Position = UDim2.new(0, 10, 0, 10)
ControlBar.BackgroundTransparency = 1
ControlBar.Parent = Content

local FilterBox = Instance.new("TextBox")
FilterBox.Size = UDim2.new(0.45, 0, 1, 0)
FilterBox.BackgroundColor3 = Color3.fromRGB(35, 38, 46)
FilterBox.PlaceholderText = "Filter (Encounter, Battle, Gleam, Roam...)"
FilterBox.Text = DEFAULT_FILTER
FilterBox.TextColor3 = Color3.fromRGB(230, 235, 245)
FilterBox.PlaceholderColor3 = Color3.fromRGB(130, 135, 145)
FilterBox.Font = Enum.Font.Gotham
FilterBox.TextSize = 13
FilterBox.ClearTextOnFocus = false
FilterBox.Parent = ControlBar
Instance.new("UICorner", FilterBox).CornerRadius = UDim.new(0, 7)

local function makeBtn(text, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 76, 1, 0)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.fromRGB(245, 250, 255)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 12
	b.AutoButtonColor = false
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	return b
end

local PauseBtn = makeBtn("Pause", Color3.fromRGB(55, 65, 85))
PauseBtn.Position = UDim2.new(0.47, 8, 0, 0)
PauseBtn.Parent = ControlBar

local ClearBtn = makeBtn("Clear", Color3.fromRGB(75, 45, 45))
ClearBtn.Position = UDim2.new(0.47, 92, 0, 0)
ClearBtn.Parent = ControlBar

local AutoScrollBtn = makeBtn("Auto: ON", Color3.fromRGB(40, 75, 55))
AutoScrollBtn.Position = UDim2.new(0.47, 176, 0, 0)
AutoScrollBtn.Size = UDim2.new(0, 86, 1, 0)
AutoScrollBtn.Parent = ControlBar

addHover(PauseBtn, Color3.fromRGB(55, 65, 85), Color3.fromRGB(70, 85, 110))
addHover(ClearBtn, Color3.fromRGB(75, 45, 45), Color3.fromRGB(105, 55, 55))
addHover(AutoScrollBtn, Color3.fromRGB(40, 75, 55), Color3.fromRGB(55, 100, 75))

-- Log Area
local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, -20, 1, -82)
LogFrame.Position = UDim2.new(0, 10, 0, 54)
LogFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
LogFrame.BorderSizePixel = 0
LogFrame.ScrollBarThickness = 5
LogFrame.ScrollBarImageColor3 = Color3.fromRGB(90, 95, 110)
LogFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
LogFrame.Parent = Content
Instance.new("UICorner", LogFrame).CornerRadius = UDim.new(0, 8)

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 3)
ListLayout.Parent = LogFrame

local ListPadding = Instance.new("UIPadding")
ListPadding.PaddingTop = UDim.new(0, 6)
ListPadding.PaddingBottom = UDim.new(0, 6)
ListPadding.PaddingLeft = UDim.new(0, 8)
ListPadding.PaddingRight = UDim.new(0, 8)
ListPadding.Parent = LogFrame

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -20, 0, 18)
Status.Position = UDim2.new(0, 10, 1, -24)
Status.BackgroundTransparency = 1
Status.Text = "Ready • Hooks active"
Status.TextColor3 = Color3.fromRGB(145, 155, 170)
Status.Font = Enum.Font.Gotham
Status.TextSize = 11
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.Parent = Content

-- ====================== CORE LOGIC ======================

local function safeString(v, depth)
	depth = depth or 0
	if depth > 4 then return "[deep]" end

	local t = typeof(v)
	if t == "string" or t == "number" or t == "boolean" then
		return tostring(v)
	elseif t == "Instance" then
		return v:GetFullName()
	elseif t == "table" then
		local ok, encoded = pcall(function()
			return HttpService:JSONEncode(v)
		end)
		if ok then return encoded end
		-- fallback for non-JSON-safe tables
		local parts = {}
		local count = 0
		for k, val in pairs(v) do
			count += 1
			if count > 8 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, tostring(k) .. "=" .. safeString(val, depth + 1))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	elseif t == "Vector3" or t == "CFrame" or t == "Color3" or t == "UDim2" then
		return tostring(v)
	end
	return "[" .. t .. "]"
end

local function createLogEntry(direction, remoteName, argsText)
	local entry = Instance.new("TextLabel")
	entry.Size = UDim2.new(1, -8, 0, 0)
	entry.AutomaticSize = Enum.AutomaticSize.Y
	entry.BackgroundTransparency = 1
	entry.TextXAlignment = Enum.TextXAlignment.Left
	entry.TextYAlignment = Enum.TextYAlignment.Top
	entry.Font = Enum.Font.Code
	entry.TextSize = 12
	entry.TextWrapped = true
	entry.RichText = true
	entry.TextTruncate = Enum.TextTruncate.None

	local color = direction == "S→C" and "80,220,140" or "100,170,255"
	entry.Text = string.format(
		'<font color="rgb(%s)">[%s]</font> <font color="rgb(185,190,200)">%s</font>\n%s',
		color, direction, remoteName, argsText
	)
	entry.Parent = LogFrame
end

local function refreshVisible()
	for _, child in ipairs(LogFrame:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local shown = 0
	local startIdx = math.max(1, #logs - MAX_LOGS + 1)

	for i = startIdx, #logs do
		local log = logs[i]
		if currentFilter == "" or string.find(log.search, currentFilter, 1, true) then
			createLogEntry(log.dir, log.name, log.args)
			shown += 1
		end
	end

	if autoScroll then
		task.defer(function()
			LogFrame.CanvasPosition = Vector2.new(0, math.max(0, LogFrame.AbsoluteCanvasSize.Y))
		end)
	end

	Status.Text = string.format("Logs: %d  •  Shown: %d  •  %s", #logs, shown, isPaused and "PAUSED" or "Live")
end

-- Batched refresh (critical for performance)
task.spawn(function()
	while ScreenGui.Parent do
		if needsRefresh then
			needsRefresh = false
			refreshVisible()
		end
		task.wait(REFRESH_INTERVAL)
	end
end)

local function addLog(direction, remoteName, ...)
	if isPaused then return end

	local args = {...}
	local parts = {}
	for i, v in ipairs(args) do
		table.insert(parts, string.format("[%d] %s", i, safeString(v)))
	end
	local argsText = #parts > 0 and table.concat(parts, "  |  ") or "(no args)"

	-- Truncate extremely long args to prevent UI lag
	if #argsText > 1200 then
		argsText = argsText:sub(1, 1200) .. " ...[truncated]"
	end

	local entry = {
		dir = direction,
		name = remoteName,
		args = argsText,
		search = (remoteName .. " " .. argsText):lower()
	}

	table.insert(logs, entry)

	if #logs > MAX_LOGS + 80 then
		for _ = 1, 80 do
			table.remove(logs, 1)
		end
	end

	needsRefresh = true
end

-- ====================== HOOKS (Safer) ======================
local function hookRemote(remote)
	if remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function(...)
			addLog("S→C", remote:GetFullName(), ...)
		end)
	end
	-- Intentionally NOT hooking RemoteFunction.OnClientInvoke
	-- to avoid breaking game logic
end

local function scan(container)
	for _, obj in ipairs(container:GetDescendants()) do
		if obj:IsA("RemoteEvent") then
			hookRemote(obj)
		end
	end
	container.DescendantAdded:Connect(function(obj)
		if obj:IsA("RemoteEvent") then
			task.defer(hookRemote, obj)
		end
	end)
end

scan(ReplicatedStorage)

-- ====================== BUTTONS ======================
local function toggleMinimize()
	isMinimized = not isMinimized
	if isMinimized then
		Content.Visible = false
		Main.Size = UDim2.new(0, 560, 0, 38)
		MinBtn.Text = "□"
		Title.Text = "Remote Observer (Minimized)  •  Click title to restore"
	else
		Content.Visible = true
		Main.Size = originalSize
		MinBtn.Text = "–"
		Title.Text = "Remote Observer  •  Observation Only"
	end
end

MinBtn.MouseButton1Click:Connect(toggleMinimize)

-- More reliable restore method
Title.InputBegan:Connect(function(input)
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
	PauseBtn.BackgroundColor3 = isPaused and Color3.fromRGB(50, 90, 55) or Color3.fromRGB(55, 65, 85)
end)

ClearBtn.MouseButton1Click:Connect(function()
	logs = {}
	needsRefresh = true
end)

AutoScrollBtn.MouseButton1Click:Connect(function()
	autoScroll = not autoScroll
	AutoScrollBtn.Text = autoScroll and "Auto: ON" or "Auto: OFF"
	AutoScrollBtn.BackgroundColor3 = autoScroll and Color3.fromRGB(40, 75, 55) or Color3.fromRGB(55, 60, 70)
end)

FilterBox:GetPropertyChangedSignal("Text"):Connect(function()
	currentFilter = FilterBox.Text:lower()
	needsRefresh = true
end)

print("[RemoteObserver] Hardened version loaded.")
