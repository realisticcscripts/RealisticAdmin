-- Realistic Admin Panel v1.1 — Android Compatible
-- LocalScript — place inside StarterPlayerScripts

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local CoreGui          = game:GetService("CoreGui")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")
local StarterGui       = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

-- detect mobile
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ══════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════

local CONFIG = {
    Prefix     = ";",
    PanelTitle = "Realistic Admin Panel",
    Version    = "1.1",
    Admins     = {
        [LocalPlayer.UserId] = true,
    },
}

-- sizes scale up on mobile for fat-finger tapping
local S = {
    btnH      = isMobile and 48  or 32,
    tabH      = isMobile and 40  or 30,
    textSize  = isMobile and 15  or 12,
    titleSize = isMobile and 16  or 14,
    sliderH   = isMobile and 56  or 44,
    winW      = isMobile and 360 or 520,
    winH      = isMobile and 500 or 480,
    padding   = isMobile and 6   or 4,
}

-- ══════════════════════════════════════
--  UTILITY
-- ══════════════════════════════════════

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
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower():sub(1, #query) == query then return p end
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
    noclip     = false,
    fly        = false,
    infinite   = false,
    esp        = false,
    fullbright = false,
    invisible  = false,
    godmode    = false,
    speed      = 16,
    jumpPower  = 50,
    gravity    = 196.2,
    flySpeed   = 50,
    espBoxes   = {},
    connections = {},
    -- mobile fly touch state
    flyUp      = false,
    flyDown    = false,
}

-- ══════════════════════════════════════
--  FEATURES
-- ══════════════════════════════════════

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
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end
        notify("Noclip", "Disabled")
    end
end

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
            -- keyboard (PC/android with keyboard)
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
            -- mobile thumbstick direction
            if isMobile then
                local mv = LocalPlayer.Character and
                    LocalPlayer.Character:FindFirstChild("Humanoid") and
                    LocalPlayer.Character.Humanoid.MoveDirection or Vector3.zero
                if mv.Magnitude > 0 then
                    dir = dir + mv.Unit
                end
                if State.flyUp   then dir = dir + Vector3.new(0,1,0) end
                if State.flyDown then dir = dir - Vector3.new(0,1,0) end
            end
            bodyVel.Velocity  = dir.Magnitude > 0 and dir.Unit * State.flySpeed or Vector3.zero
            bodyGyro.CFrame   = Camera.CFrame
        end)
        notify("Fly", "Enabled — use joystick to move, UP/DN buttons to ascend")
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

local function setSpeed(value)
    State.speed = tonumber(value) or 16
    local hum = getHumanoid(LocalPlayer)
    if hum then hum.WalkSpeed = State.speed end
    notify("Speed", "Set to " .. State.speed)
end

local function setJump(value)
    State.jumpPower = tonumber(value) or 50
    local hum = getHumanoid(LocalPlayer)
    if hum then hum.JumpPower = State.jumpPower end
    notify("JumpPower", "Set to " .. State.jumpPower)
end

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

local function setFullbright(enabled)
    State.fullbright = enabled
    if enabled then
        Lighting.Brightness     = 2
        Lighting.ClockTime      = 14
        Lighting.FogEnd         = 1e6
        Lighting.GlobalShadows  = false
        Lighting.Ambient        = Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255,255,255)
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("PostEffect") then e.Enabled = false end
        end
        notify("Fullbright", "Enabled")
    else
        Lighting.Brightness     = 1
        Lighting.ClockTime      = 14
        Lighting.FogEnd         = 100000
        Lighting.GlobalShadows  = true
        Lighting.Ambient        = Color3.fromRGB(127,127,127)
        Lighting.OutdoorAmbient = Color3.fromRGB(127,127,127)
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("PostEffect") then e.Enabled = true end
        end
        notify("Fullbright", "Disabled")
    end
end

local function setFog(s, e)
    Lighting.FogStart = tonumber(s) or 0
    Lighting.FogEnd   = tonumber(e) or 1e6
    notify("Fog", ("Start %s / End %s"):format(Lighting.FogStart, Lighting.FogEnd))
end

local function setTime(val)
    Lighting.ClockTime = tonumber(val) or 14
    notify("Time", "Set to " .. Lighting.ClockTime)
end

local function setGravity(val)
    State.gravity = tonumber(val) or 196.2
    Workspace.Gravity = State.gravity
    notify("Gravity", "Set to " .. State.gravity)
end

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
    billboard.Size = UDim2.new(0,0,0,0)
    billboard.StudsOffset = Vector3.new(0,3,0)

    local frame = Instance.new("Frame", billboard)
    frame.Size = UDim2.new(0,60,0,90)
    frame.Position = UDim2.new(0.5,-30,0,-45)
    frame.BackgroundTransparency = 1
    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(255,50,50)
    stroke.Thickness = 1.5

    local label = Instance.new("TextLabel", billboard)
    label.Size = UDim2.new(0,80,0,20)
    label.Position = UDim2.new(0.5,-40,-0.5,0)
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
        for _, p in ipairs(Players:GetPlayers()) do buildESPBox(p) end
        State.connections["esp_added"] = Players.PlayerAdded:Connect(buildESPBox)
        notify("ESP", "Enabled")
    else
        if State.connections["esp_added"] then
            State.connections["esp_added"]:Disconnect()
        end
        notify("ESP", "Disabled")
    end
end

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

local function teleportTo(player)
    local root   = getRootPart(LocalPlayer)
    local target = getRootPart(player)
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

local function bringPlayer(player)
    local root   = getRootPart(LocalPlayer)
    local target = getRootPart(player)
    if root and target then
        target.CFrame = root.CFrame + Vector3.new(2,0,0)
        notify("Bring", "Brought " .. player.Name)
    end
end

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

local function freezePlayer(player, enable)
    local target = getRootPart(player)
    if target then target.Anchored = enable end
    notify(enable and "Freeze" or "Unfreeze", player.Name)
end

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

local function rejoin()
    local TeleportService = game:GetService("TeleportService")
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end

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

local function getPing()
    notify("Network", "Ping: " .. math.floor(LocalPlayer:GetNetworkPing() * 1000) .. "ms")
end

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

reg({"noclip","nc"},           function(a) setNoclip(not State.noclip) end, "Toggle noclip")
reg({"fly","f"},               function(a) setFly(not State.fly) end, "Toggle fly")
reg({"flyspeed","fs"},         function(a) State.flySpeed = tonumber(a[1]) or 50; notify("Fly Speed","Set to "..State.flySpeed) end, "Set fly speed [n]")
reg({"speed","ws"},            function(a) setSpeed(a[1] or 16) end, "Set walkspeed [n]")
reg({"jump","jp"},             function(a) setJump(a[1] or 50) end, "Set jump power [n]")
reg({"ij","infinitejump"},     function(a) setInfiniteJump(not State.infinite) end, "Toggle infinite jump")
reg({"god","godmode"},         function(a) setGodmode(not State.godmode) end, "Toggle godmode")
reg({"invis","invisible"},     function(a) setInvisible(not State.invisible) end, "Toggle invisibility")
reg({"esp"},                   function(a) setESP(not State.esp) end, "Toggle ESP")
reg({"fullbright","fb"},       function(a) setFullbright(not State.fullbright) end, "Toggle fullbright")
reg({"time"},                  function(a) setTime(a[1] or 14) end, "Set time [0-24]")
reg({"fog"},                   function(a) setFog(a[1] or 0, a[2] or 1e6) end, "Set fog [start] [end]")
reg({"gravity","grav"},        function(a) setGravity(a[1] or 196.2) end, "Set gravity [n]")
reg({"chatspy","cs"},          function(a) setChatSpy(not State.connections["chatspy"]) end, "Toggle chat spy")
reg({"rejoin","rj"},           function(a) rejoin() end, "Rejoin server")
reg({"serverhop","sh"},        function(a) serverHop() end, "Hop to another server")
reg({"ping"},                  function(a) getPing() end, "Show ping")
reg({"emote","anim"},          function(a) if a[1] then playEmote(a[1]) end end, "Play emote [id]")
reg({"tp","teleport"},         function(a)
    if #a >= 3 then teleportTo_XYZ(a[1],a[2],a[3])
    elseif a[1] then for _, p in ipairs(getPlayers(a[1])) do teleportTo(p) end end
end, "Teleport [player/x y z]")
reg({"bring"},                 function(a) if a[1] then for _, p in ipairs(getPlayers(a[1])) do bringPlayer(p) end end end, "Bring [player]")
reg({"fling"},                 function(a) if a[1] then for _, p in ipairs(getPlayers(a[1])) do flingPlayer(p) end end end, "Fling [player]")
reg({"freeze"},                function(a) if a[1] then for _, p in ipairs(getPlayers(a[1])) do freezePlayer(p, true) end end end, "Freeze [player]")
reg({"unfreeze","thaw"},       function(a) if a[1] then for _, p in ipairs(getPlayers(a[1])) do freezePlayer(p, false) end end end, "Unfreeze [player]")
reg({"kill"},                  function(a) if a[1] then for _, p in ipairs(getPlayers(a[1])) do local h = getHumanoid(p); if h then h.Health = 0 end end end end, "Kill [player]")
reg({"heal"},                  function(a)
    local targets = a[1] and getPlayers(a[1]) or {LocalPlayer}
    for _, p in ipairs(targets) do local h = getHumanoid(p); if h then h.Health = h.MaxHealth end end
    notify("Heal","Done")
end, "Heal [player/me]")
reg({"respawn","re"},          function(a) local c = LocalPlayer.Character; if c then local h = c:FindFirstChildOfClass("Humanoid"); if h then h.Health = 0 end end end, "Respawn yourself")
reg({"size","scale"},          function(a)
    local n = tonumber(a[1]) or 1
    local char = LocalPlayer.Character
    if char then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("SpecialMesh") then p.Scale = Vector3.new(n,n,n) end
        end
        notify("Size","Set to "..n)
    end
end, "Scale character [n]")
reg({"rmhats","clearhats"},    function(a)
    local char = LocalPlayer.Character
    if char then for _, v in ipairs(char:GetChildren()) do if v:IsA("Accessory") or v:IsA("Hat") then v:Destroy() end end end
    notify("Hats","Removed")
end, "Remove hats")
reg({"naked","resetchar"},     function(a)
    local char = LocalPlayer.Character
    if char then for _, v in ipairs(char:GetChildren()) do if v:IsA("Shirt") or v:IsA("Pants") or v:IsA("Accessory") or v:IsA("Hat") then v:Destroy() end end end
    notify("Char","Clothes removed")
end, "Remove clothes")
reg({"players","plist"},       function(a)
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do table.insert(names, ("%s (%d)"):format(p.Name, p.UserId)) end
    notify("Players", table.concat(names,", "), 10)
end, "List players")
reg({"cmds","commands","help"},function(a)
    print("═══ Realistic Admin Panel Commands ═══")
    for name, data in pairs(COMMANDS) do print(("  %s%s — %s"):format(CONFIG.Prefix, name, data.desc)) end
    notify("Commands","Printed to output", 5)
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
        if not ok then notify("Error", tostring(err), 5) end
    end
end)

-- ══════════════════════════════════════
--  GUI
-- ══════════════════════════════════════

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RealisticAdminPanel"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = CoreGui

-- ── OPEN BUTTON (always-visible, mobile-first) ──────────────────

local OpenBtn = Instance.new("TextButton", ScreenGui)
OpenBtn.Size = UDim2.new(0, isMobile and 56 or 44, 0, isMobile and 56 or 44)
OpenBtn.Position = UDim2.new(0, 8, 0.5, -(isMobile and 28 or 22))
OpenBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
OpenBtn.Text = "⚙"
OpenBtn.TextColor3 = Color3.fromRGB(220,220,255)
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = isMobile and 24 or 20
OpenBtn.BorderSizePixel = 0
OpenBtn.ZIndex = 10
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(0, isMobile and 14 or 10)
local openStroke = Instance.new("UIStroke", OpenBtn)
openStroke.Color = Color3.fromRGB(80,80,140)
openStroke.Thickness = 1.5

-- draggable open button
do
    local dragging, dragStart, startPos = false, nil, nil
    OpenBtn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging  = true
            dragStart = inp.Position
            startPos  = OpenBtn.Position
        end
    end)
    OpenBtn.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = inp.Position - dragStart
            OpenBtn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
    OpenBtn.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

-- ── MAIN WINDOW ──────────────────────────────────────────────────

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "Main"
Main.Size = UDim2.new(0, S.winW, 0, S.winH)
Main.Position = UDim2.new(0.5, -S.winW/2, 0.5, -S.winH/2)
Main.BackgroundColor3 = Color3.fromRGB(14,14,18)
Main.BorderSizePixel = 0
Main.Visible = false
Main.Active = true
Main.Draggable = not isMobile  -- manual drag on mobile below
Instance.new("UICorner", Main).CornerRadius = UDim.new(0,10)
local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color = Color3.fromRGB(60,60,90)
mainStroke.Thickness = 1

-- manual drag for mobile (Draggable=false on touch)
if isMobile then
    local dragging, dragStart, startPos = false, nil, nil
    Main.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = inp.Position
            startPos  = Main.Position
        end
    end)
    Main.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.Touch then
            local delta = inp.Position - dragStart
            Main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
    Main.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

-- Title bar
local TitleBar = Instance.new("Frame", Main)
TitleBar.Size = UDim2.new(1,0,0,42)
TitleBar.BackgroundColor3 = Color3.fromRGB(22,22,32)
TitleBar.BorderSizePixel = 0
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0,10)

local TitleLabel = Instance.new("TextLabel", TitleBar)
TitleLabel.Size = UDim2.new(1,-50,1,0)
TitleLabel.Position = UDim2.new(0,12,0,0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = CONFIG.PanelTitle .. " v" .. CONFIG.Version
TitleLabel.TextColor3 = Color3.fromRGB(220,220,255)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = S.titleSize
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left

local CloseBtn = Instance.new("TextButton", TitleBar)
CloseBtn.Size = UDim2.new(0, isMobile and 36 or 26, 0, isMobile and 36 or 26)
CloseBtn.Position = UDim2.new(1, -(isMobile and 44 or 32), 0.5, -(isMobile and 18 or 13))
CloseBtn.BackgroundColor3 = Color3.fromRGB(200,60,60)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.new(1,1,1)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = isMobile and 20 or 16
CloseBtn.BorderSizePixel = 0
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0,6)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)
CloseBtn.TouchTap:Connect(function() Main.Visible = false end)

-- Tab bar
local TabBar = Instance.new("Frame", Main)
TabBar.Size = UDim2.new(1,0,0,S.tabH)
TabBar.Position = UDim2.new(0,0,0,44)
TabBar.BackgroundColor3 = Color3.fromRGB(18,18,24)
TabBar.BorderSizePixel = 0
local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0,2)

local ContentArea = Instance.new("Frame", Main)
ContentArea.Size = UDim2.new(1,-12,1,-(44 + S.tabH + (isMobile and 52 or 40)))
ContentArea.Position = UDim2.new(0,6,0,44 + S.tabH + 2)
ContentArea.BackgroundTransparency = 1

-- Command bar (touch-friendly height)
local CmdBar = Instance.new("TextBox", Main)
CmdBar.Size = UDim2.new(1,-12,0,isMobile and 42 or 30)
CmdBar.Position = UDim2.new(0,6,1,-(isMobile and 48 or 36))
CmdBar.BackgroundColor3 = Color3.fromRGB(22,22,32)
CmdBar.TextColor3 = Color3.fromRGB(220,220,255)
CmdBar.PlaceholderText = CONFIG.Prefix .. "command [args]"
CmdBar.PlaceholderColor3 = Color3.fromRGB(100,100,120)
CmdBar.Text = ""
CmdBar.Font = Enum.Font.Code
CmdBar.TextSize = isMobile and 14 or 13
CmdBar.ClearTextOnFocus = false
CmdBar.BorderSizePixel = 0
Instance.new("UICorner", CmdBar).CornerRadius = UDim.new(0,8)
CmdBar.FocusLost:Connect(function(enterPressed)
    if not enterPressed then return end
    local input = CmdBar.Text
    CmdBar.Text = ""
    if input == "" then return end
    if input:sub(1,#CONFIG.Prefix) == CONFIG.Prefix then input = input:sub(#CONFIG.Prefix+1) end
    local parts = {}
    for word in input:gmatch("%S+") do table.insert(parts, word) end
    local cmd = table.remove(parts,1):lower()
    if COMMANDS[cmd] then
        local ok, err = pcall(COMMANDS[cmd].fn, parts)
        if not ok then notify("Error", tostring(err), 5) end
    else
        notify("RAP","Unknown: "..cmd)
    end
end)

-- ── TAB SYSTEM ───────────────────────────────────────────────────

local tabs = {}
local activeTab = nil

local function createTab(name)
    local tabW = isMobile and 72 or 80

    local btn = Instance.new("TextButton", TabBar)
    btn.Size = UDim2.new(0, tabW, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(14,14,18)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(160,160,180)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = isMobile and 13 or 12
    btn.BorderSizePixel = 0

    local page = Instance.new("ScrollingFrame", ContentArea)
    page.Size = UDim2.new(1,0,1,0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = isMobile and 4 or 3
    page.ScrollBarImageColor3 = Color3.fromRGB(80,80,120)
    page.CanvasSize = UDim2.new(0,0,0,0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.Visible = false
    local layout = Instance.new("UIListLayout", page)
    layout.Padding = UDim.new(0, S.padding)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding", page)
    pad.PaddingTop = UDim.new(0,4)
    pad.PaddingBottom = UDim.new(0,4)

    local tab = { btn = btn, page = page }
    table.insert(tabs, tab)

    local function activate()
        if activeTab then
            activeTab.btn.BackgroundColor3 = Color3.fromRGB(14,14,18)
            activeTab.btn.TextColor3 = Color3.fromRGB(160,160,180)
            activeTab.page.Visible = false
        end
        activeTab = tab
        btn.BackgroundColor3 = Color3.fromRGB(50,50,80)
        btn.TextColor3 = Color3.fromRGB(220,220,255)
        page.Visible = true
    end
    btn.MouseButton1Click:Connect(activate)
    btn.TouchTap:Connect(activate)

    return page
end

-- ── ELEMENT HELPERS ──────────────────────────────────────────────

local function addButton(page, label, fn)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1,-8,0,S.btnH)
    row.BackgroundTransparency = 1
    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(1,0,1,0)
    btn.BackgroundColor3 = Color3.fromRGB(30,30,45)
    btn.Text = label
    btn.TextColor3 = Color3.fromRGB(210,210,240)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = S.textSize
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)
    btn.MouseButton1Click:Connect(fn)
    btn.TouchTap:Connect(fn)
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
    row.Size = UDim2.new(1,-8,0,S.btnH)
    row.BackgroundTransparency = 1
    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(1,0,1,0)
    btn.BackgroundColor3 = Color3.fromRGB(30,30,45)
    btn.Text = label .. ": OFF"
    btn.TextColor3 = Color3.fromRGB(180,180,200)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = S.textSize
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)
    local state = false
    local function toggle()
        state = not state
        btn.Text = label .. (state and ": ON" or ": OFF")
        btn.BackgroundColor3 = state and Color3.fromRGB(40,80,50) or Color3.fromRGB(30,30,45)
        btn.TextColor3 = state and Color3.fromRGB(100,230,120) or Color3.fromRGB(180,180,200)
        fn(state)
    end
    btn.MouseButton1Click:Connect(toggle)
    btn.TouchTap:Connect(toggle)
    return btn
end

local function addSlider(page, label, min_, max_, default_, fn)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1,-8,0,S.sliderH)
    row.BackgroundTransparency = 1

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1,0,0,18)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. ": " .. default_
    lbl.TextColor3 = Color3.fromRGB(180,180,210)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = isMobile and 13 or 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local trackH = isMobile and 14 or 8
    local track = Instance.new("Frame", row)
    track.Size = UDim2.new(1,0,0,trackH)
    track.Position = UDim2.new(0,0,0,22)
    track.BackgroundColor3 = Color3.fromRGB(40,40,60)
    track.BorderSizePixel = 0
    Instance.new("UICorner", track).CornerRadius = UDim.new(0, trackH//2)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new((default_-min_)/(max_-min_),0,1,0)
    fill.BackgroundColor3 = Color3.fromRGB(100,100,220)
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, trackH//2)

    local function applyInput(inputPos)
        local rel = math.clamp((inputPos.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(rel,0,1,0)
        local val = math.floor(min_ + rel * (max_-min_))
        lbl.Text = label .. ": " .. val
        fn(val)
    end

    local dragging = false
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            applyInput(inp.Position)
        end
    end)
    track.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            applyInput(inp.Position)
        end
    end)
    track.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    -- also catch moved events at the ScreenGui level while dragging
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
            applyInput(inp.Position)
        end
    end)
end

-- player picker helper (mobile: tap a player row instead of typing)
local function addPlayerAction(page, label, fn)
    local header = Instance.new("Frame", page)
    header.Size = UDim2.new(1,-8,0,S.btnH)
    header.BackgroundTransparency = 1
    local hl = Instance.new("TextLabel", header)
    hl.Size = UDim2.new(1,0,1,0)
    hl.BackgroundColor3 = Color3.fromRGB(20,20,35)
    hl.BackgroundTransparency = 0
    hl.Text = "▼ " .. label
    hl.TextColor3 = Color3.fromRGB(160,160,200)
    hl.Font = Enum.Font.GothamSemibold
    hl.TextSize = S.textSize
    hl.BorderSizePixel = 0
    Instance.new("UICorner", hl).CornerRadius = UDim.new(0,6)

    local subFrame = Instance.new("Frame", page)
    subFrame.Size = UDim2.new(1,-8,0,0)
    subFrame.BackgroundTransparency = 1
    subFrame.ClipsDescendants = true
    local subLayout = Instance.new("UIListLayout", subFrame)
    subLayout.Padding = UDim.new(0,2)

    local expanded = false
    local function refresh()
        for _, c in ipairs(subFrame:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if not expanded then subFrame.Size = UDim2.new(1,-8,0,0); return end
        for _, p in ipairs(Players:GetPlayers()) do
            local row2 = Instance.new("Frame", subFrame)
            row2.Size = UDim2.new(1,0,0,S.btnH - 6)
            row2.BackgroundTransparency = 1
            local pb = Instance.new("TextButton", row2)
            pb.Size = UDim2.new(1,0,1,0)
            pb.BackgroundColor3 = Color3.fromRGB(25,25,40)
            pb.Text = "  " .. p.Name
            pb.TextColor3 = Color3.fromRGB(200,200,230)
            pb.Font = Enum.Font.Gotham
            pb.TextSize = S.textSize - 1
            pb.TextXAlignment = Enum.TextXAlignment.Left
            pb.BorderSizePixel = 0
            Instance.new("UICorner", pb).CornerRadius = UDim.new(0,5)
            local function act()
                fn(p)
                expanded = false
                refresh()
            end
            pb.MouseButton1Click:Connect(act)
            pb.TouchTap:Connect(act)
        end
        task.wait()
        subFrame.Size = UDim2.new(1,-8,0, subLayout.AbsoluteContentSize.Y)
    end

    local function toggle()
        expanded = not expanded
        hl.Text = (expanded and "▲ " or "▼ ") .. label
        refresh()
    end
    hl.MouseButton1Click:Connect(toggle)
end

-- ── POPULATE TABS ────────────────────────────────────────────────

local movePage  = createTab("Move")
local visPage   = createTab("Visual")
local charPage  = createTab("Char")
local playPage  = createTab("Players")
local miscPage  = createTab("Misc")

tabs[1].btn.MouseButton1Click:Fire()

-- MOVE
addToggle(movePage, "Fly",           function(s) setFly(s) end)
addToggle(movePage, "Noclip",        function(s) setNoclip(s) end)
addToggle(movePage, "Infinite Jump", function(s) setInfiniteJump(s) end)
addSlider(movePage, "Walk Speed",    0, 300, 16,  function(v) setSpeed(v) end)
addSlider(movePage, "Jump Power",    0, 500, 50,  function(v) setJump(v) end)
addSlider(movePage, "Fly Speed",     0, 300, 50,  function(v) State.flySpeed = v end)
addSlider(movePage, "Gravity",       0, 500, 196, function(v) setGravity(v) end)
addButton(movePage, "Respawn",       function() COMMANDS["respawn"].fn({}) end)

-- VISUAL
addToggle(visPage, "ESP",            function(s) setESP(s) end)
addToggle(visPage, "Fullbright",     function(s) setFullbright(s) end)
addSlider(visPage, "Time of Day",    0, 24, 14,   function(v) setTime(v) end)
addButton(visPage, "Remove Fog",     function() setFog(0, 1e6) end)
addButton(visPage, "Dense Fog",      function() setFog(0, 50) end)

-- CHAR
addToggle(charPage, "Godmode",       function(s) setGodmode(s) end)
addToggle(charPage, "Invisible",     function(s) setInvisible(s) end)
addButton(charPage, "Remove Hats",   function() COMMANDS["rmhats"].fn({}) end)
addButton(charPage, "Remove Clothes",function() COMMANDS["naked"].fn({}) end)
addButton(charPage, "Heal Self",     function() COMMANDS["heal"].fn({"me"}) end)

-- PLAYERS (tap to pick)
addPlayerAction(playPage, "Teleport To", function(p) teleportTo(p) end)
addPlayerAction(playPage, "Bring",       function(p) bringPlayer(p) end)
addPlayerAction(playPage, "Fling",       function(p) flingPlayer(p) end)
addPlayerAction(playPage, "Freeze",      function(p) freezePlayer(p, true) end)
addPlayerAction(playPage, "Unfreeze",    function(p) freezePlayer(p, false) end)
addPlayerAction(playPage, "Kill",        function(p) local h = getHumanoid(p); if h then h.Health = 0 end end)
addButton(playPage, "List Players",  function() COMMANDS["players"].fn({}) end)
addToggle(playPage, "Chat Spy",      function(s) setChatSpy(s) end)
addButton(playPage, "Get Ping",      function() getPing() end)

-- MISC
addButton(miscPage, "Rejoin",         function() rejoin() end)
addButton(miscPage, "Server Hop",     function() serverHop() end)
addButton(miscPage, "Print Commands", function() COMMANDS["cmds"].fn({}) end)

-- ── FLY UP/DOWN BUTTONS (mobile only) ───────────────────────────

if isMobile then
    local flyUpBtn = Instance.new("TextButton", ScreenGui)
    flyUpBtn.Size = UDim2.new(0,56,0,56)
    flyUpBtn.Position = UDim2.new(1,-70,1,-160)
    flyUpBtn.BackgroundColor3 = Color3.fromRGB(40,40,70)
    flyUpBtn.Text = "▲"
    flyUpBtn.TextColor3 = Color3.fromRGB(220,220,255)
    flyUpBtn.Font = Enum.Font.GothamBold
    flyUpBtn.TextSize = 22
    flyUpBtn.BorderSizePixel = 0
    flyUpBtn.ZIndex = 10
    flyUpBtn.Visible = false
    Instance.new("UICorner", flyUpBtn).CornerRadius = UDim.new(0,10)

    local flyDnBtn = Instance.new("TextButton", ScreenGui)
    flyDnBtn.Size = UDim2.new(0,56,0,56)
    flyDnBtn.Position = UDim2.new(1,-70,1,-96)
    flyDnBtn.BackgroundColor3 = Color3.fromRGB(40,40,70)
    flyDnBtn.Text = "▼"
    flyDnBtn.TextColor3 = Color3.fromRGB(220,220,255)
    flyDnBtn.Font = Enum.Font.GothamBold
    flyDnBtn.TextSize = 22
    flyDnBtn.BorderSizePixel = 0
    flyDnBtn.ZIndex = 10
    flyDnBtn.Visible = false
    Instance.new("UICorner", flyDnBtn).CornerRadius = UDim.new(0,10)

    flyUpBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then State.flyUp = true end
    end)
    flyUpBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then State.flyUp = false end
    end)
    flyDnBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then State.flyDown = true end
    end)
    flyDnBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then State.flyDown = false end
    end)

    -- show/hide fly buttons with fly state
    RunService.Heartbeat:Connect(function()
        flyUpBtn.Visible = State.fly
        flyDnBtn.Visible = State.fly
    end)
end

-- ── OPEN BUTTON TOGGLE ───────────────────────────────────────────

OpenBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
OpenBtn.TouchTap:Connect(function() Main.Visible = not Main.Visible end)

-- keyboard toggle still works on PC
UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        Main.Visible = not Main.Visible
    end
end)

-- ══════════════════════════════════════
--  HEARTBEAT MAINTENANCE
-- ══════════════════════════════════════

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    if State.noclip   then setNoclip(true) end
    if State.fly      then setFly(true) end
    if State.godmode  then setGodmode(true) end
    if State.infinite then setInfiniteJump(true) end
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
    isMobile and "Tap ⚙ button to open panel" or "Right Shift or ⚙ button to open",
    6
)
print(("[RAP v%s] loaded — mobile: %s"):format(CONFIG.Version, tostring(isMobile)))
