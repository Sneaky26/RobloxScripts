
-- CLIENT-SIDE ENCOUNTER LOGGER
-- Logs information received by your client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local history = {}
local connections = {}

local function inspect(value, depth)
    depth = depth or 0

    local indent = string.rep("  ", depth)

    if typeof(value) == "table" then
        for key, child in pairs(value) do
            print(indent .. tostring(key) .. ":")
            inspect(child, depth + 1)
        end
    elseif typeof(value) == "Instance" then
        print(indent .. value:GetFullName())
    else
        print(indent .. tostring(value))
    end
end

local function logEvent(remote, ...)
    local args = {...}

    local entry = {
        time = os.date("%H:%M:%S"),
        remote = remote:GetFullName(),
        arguments = args
    }

    table.insert(history, entry)

    print("\n========== SERVER EVENT ==========")
    print("Time:", entry.time)
    print("Remote:", entry.remote)

    for index, value in ipairs(args) do
        print("Argument:", index)
        inspect(value)
    end

    print("==================================")
end

local function monitor(object)
    if not object:IsA("RemoteEvent") then
        return
    end

    if connections[object] then
        return
    end

    connections[object] = object.OnClientEvent:Connect(function(...)
        logEvent(object, ...)
    end)

    print("[MONITOR] Listening:", object:GetFullName())
end

-- Monitor currently accessible RemoteEvents
for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
    monitor(object)
end

-- Monitor newly added RemoteEvents
ReplicatedStorage.DescendantAdded:Connect(monitor)

print("Encounter logger initialized for:", player.Name)
print("History is stored locally in the history table.")
