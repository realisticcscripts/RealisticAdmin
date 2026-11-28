-- Realistic Admin Panel v1.0
-- LocalScript — place inside StarterPlayerScripts
-- Compatible with Roblox client execution

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local Chat = game:GetService("Chat")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = Workspace.CurrentCamera

-- ══════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════

local CONFIG = {
    Prefix     = ";",        -- command prefix
    AdminKey   = Enum.KeyCode.RightShift,  -- toggle GUI
    PanelTitle = "Realistic Admin Panel",
    Version    = "1.0",
    -- Admins: add usernames or user IDs here
    Admins     = {
        [LocalPlayer.UserId] = true,  -- always admin yourself
        -- ["Username"] = true,
        -- [12345678]   = true,
    },
}

-- ══════════════════════════════════════
--  UTILITY
-- ══════════════════════════════════════

local function isAdmin(player)
    return CONFIG.Admins[player.UserId] or CONFIG.Admins[player.Name]
end

local function notify(title, text, duration)
    duration = duration or 3
    StarterGui:SetCore("SendNotification", {
        Title    = title,
        Text     = text,
        Duration = duration,
    })
end

local function getPlayer(query)
    query = query:lower()
    if query == "me"  then return LocalPlayer end
    if query == "all" then return Players:GetPlayers() end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower():sub(1, #query) == query then
            return p
        end
    end
end

local function getPlayers(query)
    query = query:lower()
    if query == "all" or query == "others" then
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if query == "all" or p ~= LocalPlayer then
                table.insert(list, p)
            end
        end
        return list
    end
    local p = getPlayer(query)
    return p and {p} or {}
end

local function getRootPart(player)
    local char = player.Character
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

local function getHumanoid(player)
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

-- ══════════════════════════════════════
--  STATE
-- ══════════════════════════════════════

local State = {
    noclip    = false,
    fly       = false,
    infinite  = false,  -- infinite jump
    freecam   = false,
    esp       = false,
    fullbright = false,
    invisible = false,
    godmode   = false,
    speed     = 16,
    jumpPower = 50,
    gravity   = 196.2,
    flySpeed  = 50,
    espBoxes  = {},
    connections = {},
}

-- ══════════════════════════════════════
--  FEATURES — LOCOMOTION
-- ══════════════════════════════════════

-- NOCLIP
local function setNoclip(enabled)
    State.noclip = enabled
    if enabled then
        State.connections["noclip"] = RunService.Stepped:Connect(function()
            if LocalPlayer.Character then
                for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end)
        notify("Noclip", "Enabled")
    else
        if State.connections["noclip"] then
            State.connections["noclip"]:Disconnect()
            State.connections["noclip"] = nil
        end
        if LocalPlayer.Character then
            for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
        notify("Noclip", "Disabled")
    end
end

-- FLY
local function setFly(enabled)
    State.fly = enabled
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    if enabled then
        hum.PlatformStand = true
        local bodyVel = Instance.new("BodyVelocity")
        bodyVel.Name = "RAP_FlyVel"
        bodyVel.MaxForce = Vector3.new(1e5,1e5,1e5)
        bodyVel.Velocity  = Vector3.zero
        bodyVel.Parent = root

        local bodyGyro = Instance.new("BodyGyro")
        bodyGyro.Name = "RAP_FlyGyro"
        bodyGyro.MaxTorque = Vector3.new(1e5,1e5,1e5)
        bodyGyro.D = 100
        bodyGyro.Parent = root

        State.connections["fly"] = RunService.RenderStepped:Connect(function()
            if not State.fly then return end
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
            bodyVel.Velocity  = dir.Magnitude > 0 and dir.Unit * State.flySpeed or Vector3.zero
            bodyGyro.CFrame   = Camera.CFrame
        end)
        notify("Fly", "Enabled")
    else
        if State.connections["fly"] then
            State.connections["fly"]:Disconnect()
            State.connections["fly"] = nil
        end
        if root then
            local bv = root:FindFirstChild("RAP_FlyVel")
            local bg = root:FindFirstChild("RAP_FlyGyro")
            if bv then bv:Destroy() end
            if bg then bg:Destroy() end
        end
        hum.PlatformStand = false
        notify("Fly", "Disabled")
    end
end

-- SPEED
local function setSpeed(value)
    State.speed = tonumber(value) or 16
    local hum = getHumanoid(LocalPlayer)
    if hum then hum.WalkSpeed = State.speed end
    notify("Speed", "Set to " .. State.speed)
end

-- JUMP POWER
local function setJump(value)
    State.jumpPower = tonumber(value) or 50
    local hum = getHumanoid(LocalPlayer)
    if hum then hum.JumpPower = State.jumpPower end
    notify("JumpPower", "Set to " .. State.jumpPower)
end

-- INFINITE JUMP
local function setInfiniteJump(enabled)
    State.infinite = enabled
    if enabled then
        State.connections["ijump"] = UserInputService.JumpRequest:Connect(function()
            local hum = getHumanoid(LocalPlayer)
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
        notify("Infinite Jump", "Enabled")
    else
        if State.connections["ijump"] then
            State.connections["ijump"]:Disconnect()
            State.connections["ijump"] = nil
        end
        notify("Infinite Jump", "Disabled")
    end
end

-- ══════════════════════════════════════
--  FEATURES — VISUAL
-- ══════════════════════════════════════

-- FULLBRIGHT
local function setFullbright(enabled)
    State.fullbright = enabled
    if enabled then
        Lighting.Brightness         = 2
        Lighting.ClockTime          = 14
        Lighting.FogEnd             = 1e6
        Lighting.GlobalShadows      = false
        Lighting.Ambient            = Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient     = Color3.fromRGB(255,255,255)
        for _, effect in ipairs(Lighting:GetChildren()) do
            if effect:IsA("PostEffect") then effect.Enabled = false end
        end
        notify("Fullbright", "Enabled")
    else
        Lighting.Brightness         = 1
        Lighting.ClockTime          = 14
        Lighting.FogEnd             = 100000
        Lighting.GlobalShadows      = true
        Lighting.Ambient            = Color3.fromRGB(127,127,127)
        Lighting.OutdoorAmbient     = Color3.fromRGB(127,127,127)
        for _, effect in ipairs(Lighting:GetChildren()) do
            if effect:IsA("PostEffect") then effect.Enabled = true end
        end
        notify("Fullbright", "Disabled")
    end
end

-- FOG
local function setFog(start_, end_)
    Lighting.FogStart = tonumber(start_) or 0
    Lighting.FogEnd   = tonumber(end_)   or 1e6
    notify("Fog", ("Start %s / End %s"):format(Lighting.FogStart, Lighting.FogEnd))
end

-- TIME
local function setTime(val)
    Lighting.ClockTime = tonumber(val) or 14
    notify("Time", "Set to " .. Lighting.ClockTime)
end

-- GRAVITY
local function setGravity(val)
    State.gravity = tonumber(val) or 196.2
    Workspace.Gravity = State.gravity
    notify("Gravity", "Set to " .. State.gravity)
end

-- ESP
local function clearESP()
    for _, v in pairs(State.espBoxes) do
        if v and v.Parent then v:Destroy() end
    end
    State.espBoxes = {}
end

local function buildESPBox(player)
    if player == LocalPlayer then return end
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "RAP_ESP"
    billboard.AlwaysOnTop = true
    billboard.Size = UDim2.new(0, 0, 0, 0)
    billboard.StudsOffset = Vector3.new(0, 3, 0)

    local frame = Instance.new("Frame", billboard)
    frame.Size = UDim2.new(0, 60, 0, 90)
    frame.Position = UDim2.new(0.5, -30, 0, -45)
    frame.BackgroundTransparency = 1
    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(255, 50, 50)
    stroke.Thickness = 1.5

    local label = Instance.new("TextLabel", billboard)
    label.Size = UDim2.new(0, 80, 0, 20)
    label.Position = UDim2.new(0.5, -40, -0.5, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255,255,255)
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 11
    label.Text = player.Name

    local function attachESP()
        local root = getRootPart(player)
        if root then
            billboard.Adornee = root
            billboard.Parent = CoreGui
            State.espBoxes[player] = billboard
        end
    end
    attachESP()
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        attachESP()
    end)
end

local function setESP(enabled)
    State.esp = enabled
    clearESP()
    if enabled then
        for _, p in ipairs(Players:GetPlayers()) do
            buildESPBox(p)
        end
        State.connections["esp_added"] = Players.PlayerAdded:Connect(buildESPBox)
        notify("ESP", "Enabled")
    else
        if State.connections["esp_added"] then
            State.connections["esp_added"]:Disconnect()
        end
        notify("ESP", "Disabled")
    end
end

-- ══════════════════════════════════════
--  FEATURES — CHARACTER
-- ══════════════════════════════════════

-- GOD MODE (client-side — health regen loop)
local function setGodmode(enabled)
    State.godmode = enabled
    if enabled then
        State.connections["god"] = RunService.Heartbeat:Connect(function()
            local hum = getHumanoid(LocalPlayer)
            if hum then hum.Health = hum.MaxHealth end
        end)
        notify("Godmode", "Enabled")
    else
        if State.connections["god"] then
            State.connections["god"]:Disconnect()
            State.connections["god"] = nil
        end
        notify("Godmode", "Disabled")
    end
end

-- INVISIBLE (transparency)
local function setInvisible(enabled)
    State.invisible = enabled
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            part.LocalTransparencyModifier = enabled and 1 or 0
        end
        if part:IsA("Decal") or part:IsA("SpecialMesh") then
            part.Transparency = enabled and 1 or 0
        end
    end
    notify("Invisible", enabled and "Enabled" or "Disabled")
end

-- TELEPORT
local function teleportTo(player)
    local root    = getRootPart(LocalPlayer)
    local target  = getRootPart(player)
    if root and target then
        root.CFrame = target.CFrame + Vector3.new(0,3,0)
        notify("Teleport", "Teleported to " .. player.Name)
    end
end

local function teleportTo_XYZ(x, y, z)
    local root = getRootPart(LocalPlayer)
    if root then
        root.CFrame = CFrame.new(tonumber(x), tonumber(y), tonumber(z))
        notify("Teleport", ("Moved to %s, %s, %s"):format(x, y, z))
    end
end

-- BRING (bring another player to self)
local function bringPlayer(player)
    local root = getRootPart(LocalPlayer)
    local target = getRootPart(player)
    if root and target then
        target.CFrame = root.CFrame + Vector3.new(2,0,0)
        notify("Bring", "Brought " .. player.Name)
    end
end

-- FLING
local function flingPlayer(player)
    local target = getRootPart(player)
    if target then
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = Vector3.new(math.random(-500,500), 1000, math.random(-500,500))
        bv.MaxForce = Vector3.new(1e6,1e6,1e6)
        bv.Parent = target
        game:GetService("Debris"):AddItem(bv, 0.1)
        notify("Fling", "Flung " .. player.Name)
    end
end

-- FREEZE
local function freezePlayer(player, enable)
    local target = getRootPart(player)
    if target then target.Anchored = enable end
    notify(enable and "Freeze" or "Unfreeze", player.Name)
end

-- CHAT SPY (shows all chats in output)
local function setChatSpy(enabled)
    if enabled then
        State.connections["chatspy"] = Players.PlayerAdded:Connect(function(p)
            p.Chatted:Connect(function(msg)
                print(("[ChatSpy] %s: %s"):format(p.Name, msg))
                notify("Chat: " .. p.Name, msg, 5)
            end)
        end)
        for _, p in ipairs(Players:GetPlayers()) do
            p.Chatted:Connect(function(msg)
                print(("[ChatSpy] %s: %s"):format(p.Name, msg))
                notify("Chat: " .. p.Name, msg, 5)
            end)
        end
        notify("Chat Spy", "Enabled")
    else
        if State.connections["chatspy"] then
            State.connections["chatspy"]:Disconnect()
            State.connections["chatspy"] = nil
        end
        notify("Chat Spy", "Disabled")
    end
end

-- REJOIN
local function rejoin()
    local id = game.PlaceId
    local serverId = game.JobId
    local TeleportService = game:GetService("TeleportService")
    TeleportService:TeleportToPlaceInstance(id, serverId, LocalPlayer)
end

-- SERVER HOP
local function serverHop()
    local TeleportService = game:GetService("TeleportService")
    local ok, servers = pcall(function()
        return HttpService:JSONDecode(
            game:HttpGetAsync(
                ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
            )
        )
    end)
    if ok and servers and servers.data then
        for _, s in ipairs(servers.data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LocalPlayer)
                return
            end
        end
    end
    notify("Server Hop", "No other servers found")
end

-- PING DISPLAY
local function getPing()
    notify("Network", "Ping: " .. math.floor(LocalPlayer:GetNetworkPing() * 1000) .. "ms")
end

-- ANIMATE (play emote)
local function playEmote(id)
    local hum = getHumanoid(LocalPlayer)
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if animator then
        local anim = Instance.new("Animation")
        anim.AnimationId = "rbxassetid://" .. id
        local track = animator:LoadAnimation(anim)
        track:Play()
        notify("Emote", "Playing " .. id)
    end
end

-- ══════════════════════════════════════
--  COMMAND PARSER
-- ══════════════════════════════════════

local COMMANDS = {}

local function reg(aliases, fn, desc)
    for _, alias in ipairs(aliases) do
        COMMANDS[alias:lower()] = { fn = fn, desc = desc }
    end
end

-- Registration
reg({"noclip","nc"}, function(args)
    setNoclip(not State.noclip)
end, "Toggle noclip")

reg({"fly","f"}, function(args)
    setFly(not State.fly)
end, "Toggle fly")

reg({"flyspeed","fs"}, function(args)
    State.flySpeed = tonumber(args[1]) or 50
    notify("Fly Speed", "Set to " .. State.flySpeed)
end, "Set fly speed [n]")

reg({"speed","ws"}, function(args)
    setSpeed(args[1] or 16)
end, "Set walkspeed [n]")

reg({"jump","jp"}, function(args)
    setJump(args[1] or 50)
end, "Set jump power [n]")

reg({"ij","infinitejump"}, function(args)
    setInfiniteJump(not State.infinite)
end, "Toggle infinite jump")

reg({"god","godmode"}, function(args)
    setGodmode(not State.godmode)
end, "Toggle godmode")

reg({"invis","invisible"}, function(args)
    setInvisible(not State.invisible)
end, "Toggle invisibility")

reg({"tp","teleport"}, function(args)
    if #args >= 3 then
        teleportTo_XYZ(args[1], args[2], args[3])
    elseif args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            teleportTo(p)
        end
    end
end, "Teleport [player/x y z]")

reg({"bring"}, function(args)
    if args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            bringPlayer(p)
        end
    end
end, "Bring [player]")

reg({"fling"}, function(args)
    if args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            flingPlayer(p)
        end
    end
end, "Fling [player]")

reg({"freeze"}, function(args)
    if args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            freezePlayer(p, true)
        end
    end
end, "Freeze [player]")

reg({"unfreeze","thaw"}, function(args)
    if args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            freezePlayer(p, false)
        end
    end
end, "Unfreeze [player]")

reg({"esp"}, function(args)
    setESP(not State.esp)
end, "Toggle ESP")

reg({"fullbright","fb"}, function(args)
    setFullbright(not State.fullbright)
end, "Toggle fullbright")

reg({"time"}, function(args)
    setTime(args[1] or 14)
end, "Set time [0-24]")

reg({"fog"}, function(args)
    setFog(args[1] or 0, args[2] or 1e6)
end, "Set fog [start] [end]")

reg({"gravity","grav"}, function(args)
    setGravity(args[1] or 196.2)
end, "Set gravity [n]")

reg({"chatspy","cs"}, function(args)
    setChatSpy(not State.connections["chatspy"])
end, "Toggle chat spy")

reg({"rejoin","rj"}, function(args)
    rejoin()
end, "Rejoin server")

reg({"serverhop","sh"}, function(args)
    serverHop()
end, "Hop to another server")

reg({"ping"}, function(args)
    getPing()
end, "Show ping")

reg({"emote","anim"}, function(args)
    if args[1] then playEmote(args[1]) end
end, "Play emote by asset ID [id]")

reg({"kill"}, function(args)
    if args[1] then
        for _, p in ipairs(getPlayers(args[1])) do
            local hum = getHumanoid(p)
            if hum then hum.Health = 0 end
        end
    end
end, "Kill [player] (client-side)")

reg({"heal"}, function(args)
    local targets = args[1] and getPlayers(args[1]) or {LocalPlayer}
    for _, p in ipairs(targets) do
        local hum = getHumanoid(p)
        if hum then hum.Health = hum.MaxHealth end
    end
    notify("Heal", "Done")
end, "Heal [player/me]")

reg({"respawn","re"}, function(args)
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = 0 end
    end
end, "Respawn yourself")

reg({"size","scale"}, function(args)
    local n = tonumber(args[1]) or 1
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("SpecialMesh") then
                part.Scale = Vector3.new(n,n,n)
            end
        end
        notify("Size", "Set to " .. n)
    end
end, "Scale character [n]")

reg({"hat","accessory"}, function(args)
    if args[1] then
        local id = tonumber(args[1])
        if id then
            local ins = game:GetObjects("rbxassetid://"..id)
            if ins[1] then
                ins[1].Parent = LocalPlayer.Character
                notify("Hat", "Applied " .. id)
            end
        end
    end
end, "Add accessory by ID [id]")

reg({"rmhats","clearhats"}, function(args)
    local char = LocalPlayer.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Accessory") or v:IsA("Hat") then v:Destroy() end
        end
        notify("Hats", "Removed")
    end
end, "Remove all hats")

reg({"naked","resetchar"}, function(args)
    -- remove shirts, pants, accessories
    local char = LocalPlayer.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Shirt") or v:IsA("Pants") or v:IsA("Accessory") or v:IsA("Hat") then
                v:Destroy()
            end
        end
        notify("Char", "Clothes removed")
    end
end, "Remove clothes and accessories")

reg({"players","plist"}, function(args)
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        table.insert(names, ("%s (%d)"):format(p.Name, p.UserId))
    end
    notify("Players", table.concat(names, ", "), 10)
end, "List all players")

reg({"cmds","commands","help"}, function(args)
    -- print to output since notification too small
    print("═══ Realistic Admin Panel Commands ═══")
    for name, data in pairs(COMMANDS) do
        print(("  %s%s — %s"):format(CONFIG.Prefix, name, data.desc))
    end
    notify("Commands", "Printed to output (F9)", 5)
end, "List commands")

-- ══════════════════════════════════════
--  CHAT LISTENER
-- ══════════════════════════════════════

LocalPlayer.Chatted:Connect(function(msg)
    if msg:sub(1, #CONFIG.Prefix) ~= CONFIG.Prefix then return end
    local body = msg:sub(#CONFIG.Prefix + 1)
    local parts = {}
    for word in body:gmatch("%S+") do table.insert(parts, word) end
    local cmd = table.remove(parts, 1):lower()
    if COMMANDS[cmd] then
        local ok, err = pcall(COMMANDS[cmd].fn, parts)
        if not ok then
            notify("Error", tostring(err), 5)
            warn("[RAP] Command error:", err)
        end
    end
end)

-- ══════════════════════════════════════
--  GUI
-- ══════════════════════════════════════

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RealisticAdminPanel"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = CoreGui

-- Main window
local Main = Instance.new("Frame", ScreenGui)
Main.Name = "Main"
Main.Size = UDim2.new(0, 520, 0, 480)
Main.Position = UDim2.new(0.5, -260, 0.5, -240)
Main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
Main.BorderSizePixel = 0
Main.Visible = false
Main.Active = true
Main.Draggable = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0,8)

local UIStroke = Instance.new("UIStroke", Main)
UIStroke.Color = Color3.fromRGB(60, 60, 80)
UIStroke.Thickness = 1

-- Title bar
local TitleBar = Instance.new("Frame", Main)
TitleBar.Size = UDim2.new(1,0,0,36)
TitleBar.BackgroundColor3 = Color3.fromRGB(22, 22, 32)
TitleBar.BorderSizePixel = 0
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0,8)

local TitleLabel = Instance.new("TextLabel", TitleBar)
TitleLabel.Size = UDim2.new(1,-80,1,0)
TitleLabel.Position = UDim2.new(0,12,0,0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = CONFIG.PanelTitle .. " v" .. CONFIG.Version
TitleLabel.TextColor3 = Color3.fromRGB(220,220,255)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 14
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left

local CloseBtn = Instance.new("TextButton", TitleBar)
CloseBtn.Size = UDim2.new(0,24,0,24)
CloseBtn.Position = UDim2.new(1,-30,0.5,-12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200,60,60)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.new(1,1,1)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 16
CloseBtn.BorderSizePixel = 0
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0,4)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

-- Tab bar
local TabBar = Instance.new("Frame", Main)
TabBar.Size = UDim2.new(1,0,0,30)
TabBar.Position = UDim2.new(0,0,0,38)
TabBar.BackgroundColor3 = Color3.fromRGB(18,18,24)
TabBar.BorderSizePixel = 0
local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0,2)

local ContentArea = Instance.new("Frame", Main)
ContentArea.Size = UDim2.new(1,-12,1,-82)
ContentArea.Position = UDim2.new(0,6,0,72)
ContentArea.BackgroundTransparency = 1

-- Command bar at bottom
local CmdBar = Instance.new("TextBox", Main)
CmdBar.Size = UDim2.new(1,-12,0,28)
CmdBar.Position = UDim2.new(0,6,1,-34)
CmdBar.BackgroundColor3 = Color3.fromRGB(22,22,32)
CmdBar.TextColor3 = Color3.fromRGB(220,220,255)
CmdBar.PlaceholderText = CONFIG.Prefix .. "command [args] — press Enter"
CmdBar.PlaceholderColor3 = Color3.fromRGB(100,100,120)
CmdBar.Text = ""
CmdBar.Font = Enum.Font.Code
CmdBar.TextSize = 13
CmdBar.ClearTextOnFocus = false
CmdBar.BorderSizePixel = 0
Instance.new("UICorner", CmdBar).CornerRadius = UDim.new(0,6)
CmdBar.FocusLost:Connect(function(enterPressed)
    if not enterPressed then return end
    local input = CmdBar.Text
    CmdBar.Text = ""
    if input == "" then return end
    if input:sub(1, #CONFIG.Prefix) == CONFIG.Prefix then
        input = input:sub(#CONFIG.Prefix + 1)
    end
    local parts = {}
    for word in input:gmatch("%S+") do table.insert(parts, word) end
    local cmd = table.remove(parts, 1):lower()
    if COMMANDS[cmd] then
        local ok, err = pcall(COMMANDS[cmd].fn, parts)
        if not ok then notify("Error", tostring(err), 5) end
    else
        notify("RAP", "Unknown command: " .. cmd)
    end
end)

-- ── TAB SYSTEM ────────────────────────

local tabs = {}
local activeTab = nil

local function createTab(name)
    local btn = Instance.new("TextButton", TabBar)
    btn.Size = UDim2.new(0, 80, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(14,14,18)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(160,160,180)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.BorderSizePixel = 0

    local page = Instance.new("ScrollingFrame", ContentArea)
    page.Size = UDim2.new(1,0,1,0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Color3.fromRGB(80,80,120)
    page.CanvasSize = UDim2.new(0,0,0,0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    local layout = Instance.new("UIListLayout", page)
    layout.Padding = UDim.new(0,4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local tab = { btn = btn, page = page }
    table.insert(tabs, tab)

    btn.MouseButton1Click:Connect(function()
        if activeTab then
            activeTab.btn.BackgroundColor3 = Color3.fromRGB(14,14,18)
            activeTab.btn.TextColor3 = Color3.fromRGB(160,160,180)
            activeTab.page.Visible = false
        end
        activeTab = tab
        btn.BackgroundColor3 = Color3.fromRGB(50,50,80)
        btn.TextColor3 = Color3.fromRGB(220,220,255)
        page.Visible = true
    end)

    return page
end

-- ── BUTTON HELPERS ────────────────────

local function addButton(page, label, fn)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1,-8,0,32)
    row.BackgroundTransparency = 1
    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(1,0,1,0)
    btn.BackgroundColor3 = Color3.fromRGB(30,30,45)
    btn.Text = label
    btn.TextColor3 = Color3.fromRGB(210,210,240)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,5)
    btn.MouseButton1Click:Connect(fn)
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(50,50,80)}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(30,30,45)}):Play()
    end)
    return btn
end

local function addToggle(page, label, fn)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1,-8,0,32)
    row.BackgroundTransparency = 1
    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(1,0,1,0)
    btn.BackgroundColor3 = Color3.fromRGB(30,30,45)
    btn.Text = label .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(180,180,200)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,5)
    local state = false
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = label .. (state and ": ON" or ": OFF")
        btn.BackgroundColor3 = state and Color3.fromRGB(40,80,50) or Color3.fromRGB(30,30,45)
        btn.TextColor3 = state and Color3.fromRGB(100,230,120) or Color3.fromRGB(180,180,200)
        fn(state)
    end)
    return btn
end

local function addSlider(page, label, min_, max_, default_, fn)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1,-8,0,44)
    row.BackgroundTransparency = 1

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1,0,0,16)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. ": " .. default_
    lbl.TextColor3 = Color3.fromRGB(180,180,210)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local track = Instance.new("Frame", row)
    track.Size = UDim2.new(1,0,0,8)
    track.Position = UDim2.new(0,0,0,20)
    track.BackgroundColor3 = Color3.fromRGB(40,40,60)
    track.BorderSizePixel = 0
    Instance.new("UICorner", track).CornerRadius = UDim.new(0,4)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new((default_-min_)/(max_-min_),0,1,0)
    fill.BackgroundColor3 = Color3.fromRGB(100,100,220)
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0,4)

    local dragging = false
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    track.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    RunService.RenderStepped:Connect(function()
        if dragging then
            local rel = math.clamp((Mouse.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(rel,0,1,0)
            local val = math.floor(min_ + rel * (max_-min_))
            lbl.Text = label .. ": " .. val
            fn(val)
        end
    end)
end

-- ── POPULATE TABS ─────────────────────

local movePage  = createTab("Move")
local visPage   = createTab("Visual")
local charPage  = createTab("Char")
local playPage  = createTab("Players")
local miscPage  = createTab("Misc")

-- activate first tab
tabs[1].btn.MouseButton1Click:Fire()

-- MOVE TAB
addToggle(movePage, "Fly",           function(s) setFly(s) end)
addToggle(movePage, "Noclip",        function(s) setNoclip(s) end)
addToggle(movePage, "Infinite Jump", function(s) setInfiniteJump(s) end)
addSlider(movePage, "Walk Speed",    0, 300, 16,   function(v) setSpeed(v) end)
addSlider(movePage, "Jump Power",    0, 500, 50,   function(v) setJump(v) end)
addSlider(movePage, "Fly Speed",     0, 300, 50,   function(v) State.flySpeed = v end)
addSlider(movePage, "Gravity",       0, 500, 196,  function(v) setGravity(v) end)
addButton(movePage, "Respawn",       function() COMMANDS["respawn"].fn({}) end)

-- VISUAL TAB
addToggle(visPage, "ESP",            function(s) setESP(s) end)
addToggle(visPage, "Fullbright",     function(s) setFullbright(s) end)
addSlider(visPage, "Time of Day",    0, 24, 14,    function(v) setTime(v) end)
addButton(visPage, "Remove Fog",     function() setFog(0, 1e6) end)
addButton(visPage, "Dense Fog",      function() setFog(0, 50) end)

-- CHAR TAB
addToggle(charPage, "Godmode",       function(s) setGodmode(s) end)
addToggle(charPage, "Invisible",     function(s) setInvisible(s) end)
addButton(charPage, "Remove Hats",   function() COMMANDS["rmhats"].fn({}) end)
addButton(charPage, "Remove Clothes",function() COMMANDS["naked"].fn({}) end)
addButton(charPage, "Heal Self",     function() COMMANDS["heal"].fn({"me"}) end)

-- PLAYERS TAB
addButton(playPage, "List Players",  function() COMMANDS["players"].fn({}) end)
addToggle(playPage, "Chat Spy",      function(s) setChatSpy(s) end)
addButton(playPage, "Get Ping",      function() getPing() end)

-- MISC TAB
addButton(miscPage, "Rejoin",        function() rejoin() end)
addButton(miscPage, "Server Hop",    function() serverHop() end)
addButton(miscPage, "Print Commands",function() COMMANDS["cmds"].fn({}) end)

-- ══════════════════════════════════════
--  TOGGLE KEY
-- ══════════════════════════════════════

UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == CONFIG.AdminKey then
        Main.Visible = not Main.Visible
    end
end)

-- ══════════════════════════════════════
--  HEARTBEAT MAINTENANCE
-- ══════════════════════════════════════

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    -- re-apply persistent states on respawn
    if State.noclip    then setNoclip(true) end
    if State.fly       then setFly(true) end
    if State.godmode   then setGodmode(true) end
    if State.infinite  then setInfiniteJump(true) end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = State.speed
        hum.JumpPower = State.jumpPower
    end
end)

-- ══════════════════════════════════════
--  STARTUP
-- ══════════════════════════════════════

notify(
    CONFIG.PanelTitle,
    ("Loaded. Press %s to open GUI or type %scmds in chat."):format(
        tostring(CONFIG.AdminKey),
        CONFIG.Prefix
    ),
    6
)
print(("[RAP] Realistic Admin Panel v%s ready. Prefix: %s | GUI: %s"):format(
    CONFIG.Version,
    CONFIG.Prefix,
    tostring(CONFIG.AdminKey)
))
