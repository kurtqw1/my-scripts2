-- Generic auto-attack nearest mob (debug-friendly)
-- Stop it any time by running:  _G.AutoKill = false

_G.AutoKill = true

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local CONFIG = {
    interval = 0.15,
    maxDistance = 200,       -- only target mobs within this many studs
    standOffset = Vector3.new(0, 0, 4), -- where to stand relative to the mob
    teleport = true,         -- move next to the mob (set false to attack from where you stand)
    debug = true,

    -- If the game attacks through a RemoteEvent, set it here after finding it with a remote spy.
    -- Example: attackRemote = game:GetService("ReplicatedStorage"):FindFirstChild("Attack")
    attackRemote = nil,
    attackArgs = function(mobModel) return mobModel end, -- adjust to match what the spy shows
}

local function log(...)
    if CONFIG.debug then print("[AutoKill]", ...) end
end

local function isPlayerCharacter(model)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character == model then return true end
    end
    return false
end

local function getRoot()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function findNearestMob(root)
    local best, bestDist = nil, CONFIG.maxDistance
    for _, hum in ipairs(workspace:GetDescendants()) do
        if hum:IsA("Humanoid") and hum.Health > 0 then
            local model = hum.Parent
            if model and not isPlayerCharacter(model) then
                local mobRoot = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if mobRoot then
                    local d = (mobRoot.Position - root.Position).Magnitude
                    if d < bestDist then
                        best, bestDist = model, d
                    end
                end
            end
        end
    end
    return best
end

local function attack(mob)
    -- Method 1: game-specific remote
    if CONFIG.attackRemote then
        pcall(function()
            CONFIG.attackRemote:FireServer(CONFIG.attackArgs(mob))
        end)
    end

    -- Method 2: activate the equipped tool (works for standard tool-based combat)
    local char = player.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    end
end

task.spawn(function()
    local lastTarget
    while _G.AutoKill do
        local root = getRoot()
        if root then
            local mob = findNearestMob(root)
            if mob then
                if mob ~= lastTarget then
                    log("targeting", mob.Name)
                    lastTarget = mob
                end
                local mobRoot = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
                if CONFIG.teleport and mobRoot then
                    root.CFrame = mobRoot.CFrame * CFrame.new(CONFIG.standOffset)
                end
                attack(mob)
            end
        end
        task.wait(CONFIG.interval)
    end
    log("stopped")
end)
