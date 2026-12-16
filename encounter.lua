-- Remote traffic observer (observation only)
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local function safeString(v)
    local t = typeof(v)
    if t == "string" or t == "number" or t == "boolean" then
        return tostring(v)
    elseif t == "Instance" then
        return v:GetFullName()
    elseif t == "table" then
        local ok, encoded = pcall(HttpService.JSONEncode, HttpService, v)
        return ok and encoded or "[table]"
    end
    return "[" .. t .. "]"
end

local function log(remoteName, direction, ...)
    local args = {...}
    local parts = {}
    for i, v in ipairs(args) do
        table.insert(parts, string.format("[%d]=%s", i, safeString(v)))
    end
    print(string.format("[%s] %s → %s", direction, remoteName, table.concat(parts, " | ")))
end

-- Hook existing remotes
local function hookRemote(remote)
    if remote:IsA("RemoteEvent") then
        remote.OnClientEvent:Connect(function(...)
            log(remote:GetFullName(), "SERVER→CLIENT", ...)
        end)
    elseif remote:IsA("RemoteFunction") then
        -- OnClientInvoke is less common but still worth watching
        local old = remote.OnClientInvoke
        remote.OnClientInvoke = function(...)
            log(remote:GetFullName(), "SERVER→CLIENT (RF)", ...)
            if old then return old(...) end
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
            task.wait() -- let it fully replicate
            hookRemote(obj)
        end
    end)
end

scan(ReplicatedStorage)
scan(game:GetService("Workspace")) -- some games put remotes elsewhere
-- Add other common locations if needed (e.g. PlayerGui, etc.)

print("[Observer] Remote hooks installed. Trigger encounters and watch output.")
