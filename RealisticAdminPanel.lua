-- Realistic Admin Panel v3.0
-- LocalScript — StarterPlayerScripts
-- Redesigned GUI + All Original Chat Commands Preserved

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
local isMobile    = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ══════════════════════════════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════════════════════════════
local CONFIG = {
    Prefix     = ";",
    PanelTitle = "Realistic Admin",
    Version    = "3.0",
    Admins     = { [LocalPlayer.UserId] = true },
    Theme = {
        -- Deep navy/slate base
        BG        = Color3.fromRGB(8, 10, 18),
        Surface   = Color3.fromRGB(14, 17, 28),
        Surface2  = Color3.fromRGB(20, 24, 40),
        Surface3  = Color3.fromRGB(28, 33, 55),
        -- Electric violet accent
        Accent    = Color3.fromRGB(108, 92, 231),
        AccentBrt = Color3.fromRGB(140, 122, 255),
        AccentDim = Color3.fromRGB(70, 58, 160),
        -- Status colors
        Green     = Color3.fromRGB(46, 213, 115),
        GreenDim  = Color3.fromRGB(15, 60, 35),
        Red       = Color3.fromRGB(255, 71, 87),
        RedDim    = Color3.fromRGB(60, 15, 20),
        Yellow    = Color3.fromRGB(255, 193, 7),
        -- Text
        Text      = Color3.fromRGB(230, 232, 245),
        TextSub   = Color3.fromRGB(160, 165, 195),
        TextDim   = Color3.fromRGB(90, 95, 130),
        -- Borders
        Border    = Color3.fromRGB(38, 44, 72),
        BorderBrt = Color3.fromRGB(60, 68, 110),
    },
}
local T = CONFIG.Theme

-- ══════════════════════════════════════════════════════════════
--  STATE
-- ══════════════════════════════════════════════════════════════
local State = {
    noclip=false, fly=false, infinite=false,
    esp=false, fullbright=false, invisible=false, godmode=false,
    speed=16, jumpPower=50, gravity=196.2, flySpeed=50,
    espBoxes={}, connections={}, flyUp=false, flyDown=false,
}

-- ══════════════════════════════════════════════════════════════
--  UTILITY
-- ══════════════════════════════════════════════════════════════
local function notify(title, text, dur)
    StarterGui:SetCore("SendNotification",{Title=title,Text=text,Duration=dur or 3})
end
local function getRootPart(p)
    local c=p.Character
    return c and(c:FindFirstChild("HumanoidRootPart")or c:FindFirstChild("Torso"))
end
local function getHumanoid(p)
    local c=p.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getPlayer(q)
    q=q:lower()
    if q=="me" then return LocalPlayer end
    for _,p in ipairs(Players:GetPlayers()) do
        if p.Name:lower():sub(1,#q)==q then return p end
    end
end
local function getPlayers(q)
    q=q:lower()
    if q=="all" or q=="others" then
        local t={}
        for _,p in ipairs(Players:GetPlayers()) do
            if q=="all" or p~=LocalPlayer then table.insert(t,p) end
        end
        return t
    end
    local p=getPlayer(q)
    return p and{p}or{}
end

-- ══════════════════════════════════════════════════════════════
--  FEATURES
-- ══════════════════════════════════════════════════════════════
local function setNoclip(e)
    State.noclip=e
    if e then
        State.connections.noclip=RunService.Stepped:Connect(function()
            if LocalPlayer.Character then
                for _,p in ipairs(LocalPlayer.Character:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide=false end
                end
            end
        end)
    else
        if State.connections.noclip then State.connections.noclip:Disconnect();State.connections.noclip=nil end
        if LocalPlayer.Character then
            for _,p in ipairs(LocalPlayer.Character:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide=true end
            end
        end
    end
    notify("Noclip", e and"Enabled"or"Disabled")
end

local function setFly(e)
    State.fly=e
    local char=LocalPlayer.Character
    if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart")
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    if e then
        hum.PlatformStand=true
        local bv=Instance.new("BodyVelocity");bv.Name="RAP_FV";bv.MaxForce=Vector3.new(1e5,1e5,1e5);bv.Velocity=Vector3.zero;bv.Parent=root
        local bg=Instance.new("BodyGyro");bg.Name="RAP_BG";bg.MaxTorque=Vector3.new(1e5,1e5,1e5);bg.D=100;bg.Parent=root
        State.connections.fly=RunService.RenderStepped:Connect(function()
            if not State.fly then return end
            local d=Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then d=d+Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then d=d-Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then d=d-Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then d=d+Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then d=d+Vector3.new(0,1,0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then d=d-Vector3.new(0,1,0) end
            if isMobile then
                local mv=hum.MoveDirection
                if mv.Magnitude>0 then d=d+mv.Unit end
                if State.flyUp then d=d+Vector3.new(0,1,0) end
                if State.flyDown then d=d-Vector3.new(0,1,0) end
            end
            bv.Velocity=d.Magnitude>0 and d.Unit*State.flySpeed or Vector3.zero
            bg.CFrame=Camera.CFrame
        end)
    else
        if State.connections.fly then State.connections.fly:Disconnect();State.connections.fly=nil end
        local bv=root:FindFirstChild("RAP_FV");local bg2=root:FindFirstChild("RAP_BG")
        if bv then bv:Destroy() end;if bg2 then bg2:Destroy() end
        hum.PlatformStand=false
    end
    notify("Fly", e and"Enabled"or"Disabled")
end

local function setSpeed(v) State.speed=tonumber(v)or 16;local h=getHumanoid(LocalPlayer);if h then h.WalkSpeed=State.speed end;notify("Speed","Set to "..State.speed) end
local function setJump(v) State.jumpPower=tonumber(v)or 50;local h=getHumanoid(LocalPlayer);if h then h.JumpPower=State.jumpPower end;notify("JumpPower","Set to "..State.jumpPower) end
local function setInfiniteJump(e)
    State.infinite=e
    if e then
        State.connections.ijump=UserInputService.JumpRequest:Connect(function()
            local h=getHumanoid(LocalPlayer);if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    else
        if State.connections.ijump then State.connections.ijump:Disconnect();State.connections.ijump=nil end
    end
    notify("Infinite Jump",e and"Enabled"or"Disabled")
end
local function setGravity(v) State.gravity=tonumber(v)or 196.2;Workspace.Gravity=State.gravity;notify("Gravity","Set to "..State.gravity) end
local function setFullbright(e)
    State.fullbright=e
    if e then
        Lighting.Brightness=2;Lighting.ClockTime=14;Lighting.FogEnd=1e6
        Lighting.GlobalShadows=false;Lighting.Ambient=Color3.fromRGB(255,255,255);Lighting.OutdoorAmbient=Color3.fromRGB(255,255,255)
        for _,x in ipairs(Lighting:GetChildren()) do if x:IsA("PostEffect") then x.Enabled=false end end
    else
        Lighting.Brightness=1;Lighting.ClockTime=14;Lighting.FogEnd=100000
        Lighting.GlobalShadows=true;Lighting.Ambient=Color3.fromRGB(127,127,127);Lighting.OutdoorAmbient=Color3.fromRGB(127,127,127)
        for _,x in ipairs(Lighting:GetChildren()) do if x:IsA("PostEffect") then x.Enabled=true end end
    end
    notify("Fullbright",e and"Enabled"or"Disabled")
end
local function setFog(s,en) Lighting.FogStart=tonumber(s)or 0;Lighting.FogEnd=tonumber(en)or 1e6;notify("Fog","Updated") end
local function setTime(v) Lighting.ClockTime=tonumber(v)or 14;notify("Time","Set to "..Lighting.ClockTime) end
local function clearESP() for _,v in pairs(State.espBoxes) do if v and v.Parent then v:Destroy() end end;State.espBoxes={} end
local function buildESPBox(player)
    if player==LocalPlayer then return end
    local bb=Instance.new("BillboardGui");bb.Name="RAP_ESP";bb.AlwaysOnTop=true;bb.Size=UDim2.new(0,0,0,0);bb.StudsOffset=Vector3.new(0,3,0)
    local fr=Instance.new("Frame",bb);fr.Size=UDim2.new(0,60,0,90);fr.Position=UDim2.new(0.5,-30,0,-45);fr.BackgroundTransparency=1
    local st=Instance.new("UIStroke",fr);st.Color=T.Accent;st.Thickness=1.5
    local lb=Instance.new("TextLabel",bb);lb.Size=UDim2.new(0,100,0,20);lb.Position=UDim2.new(0.5,-50,-0.6,0)
    lb.BackgroundTransparency=1;lb.TextColor3=T.Text;lb.TextStrokeTransparency=0;lb.Font=Enum.Font.GothamBold;lb.TextSize=12;lb.Text=player.Name
    local function att() local r=getRootPart(player);if r then bb.Adornee=r;bb.Parent=CoreGui;State.espBoxes[player]=bb end end
    att();player.CharacterAdded:Connect(function() task.wait(0.5);att() end)
end
local function setESP(e)
    State.esp=e;clearESP()
    if e then
        for _,p in ipairs(Players:GetPlayers()) do buildESPBox(p) end
        State.connections.esp=Players.PlayerAdded:Connect(buildESPBox)
    else
        if State.connections.esp then State.connections.esp:Disconnect();State.connections.esp=nil end
    end
    notify("ESP",e and"Enabled"or"Disabled")
end
local function setGodmode(e)
    State.godmode=e
    if e then
        State.connections.god=RunService.Heartbeat:Connect(function() local h=getHumanoid(LocalPlayer);if h then h.Health=h.MaxHealth end end)
    else
        if State.connections.god then State.connections.god:Disconnect();State.connections.god=nil end
    end
    notify("Godmode",e and"Enabled"or"Disabled")
end
local function setInvisible(e)
    State.invisible=e
    local c=LocalPlayer.Character;if not c then return end
    for _,p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.Name~="HumanoidRootPart" then p.LocalTransparencyModifier=e and 1 or 0 end
        if p:IsA("Decal") then p.Transparency=e and 1 or 0 end
    end
    notify("Invisible",e and"Enabled"or"Disabled")
end
local function teleportTo(player) local r=getRootPart(LocalPlayer);local t=getRootPart(player);if r and t then r.CFrame=t.CFrame+Vector3.new(0,3,0);notify("Teleport","→ "..player.Name) end end
local function teleportXYZ(x,y,z) local r=getRootPart(LocalPlayer);if r then r.CFrame=CFrame.new(tonumber(x),tonumber(y),tonumber(z));notify("Teleport","Done") end end
local function bringPlayer(player) local r=getRootPart(LocalPlayer);local t=getRootPart(player);if r and t then t.CFrame=r.CFrame+Vector3.new(2,0,0);notify("Bring",player.Name) end end
local function flingPlayer(player)
    local t=getRootPart(player);if not t then return end
    local bv=Instance.new("BodyVelocity");bv.Velocity=Vector3.new(math.random(-500,500),1000,math.random(-500,500));bv.MaxForce=Vector3.new(1e6,1e6,1e6);bv.Parent=t
    game:GetService("Debris"):AddItem(bv,0.1);notify("Fling",player.Name)
end
local function freezePlayer(player,e) local t=getRootPart(player);if t then t.Anchored=e end;notify(e and"Freeze"or"Unfreeze",player.Name) end
local function setChatSpy(e)
    if e then
        State.connections.chatspy=Players.PlayerAdded:Connect(function(p) p.Chatted:Connect(function(m) notify("💬 "..p.Name,m,5) end) end)
        for _,p in ipairs(Players:GetPlayers()) do p.Chatted:Connect(function(m) notify("💬 "..p.Name,m,5) end) end
    else
        if State.connections.chatspy then State.connections.chatspy:Disconnect();State.connections.chatspy=nil end
    end
    notify("Chat Spy",e and"Enabled"or"Disabled")
end
local function rejoin() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,game.JobId,LocalPlayer) end
local function serverHop()
    local TS=game:GetService("TeleportService")
    local ok,sv=pcall(function() return HttpService:JSONDecode(game:HttpGetAsync(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId))) end)
    if ok and sv and sv.data then
        for _,s in ipairs(sv.data) do
            if s.id~=game.JobId and s.playing<s.maxPlayers then TS:TeleportToPlaceInstance(game.PlaceId,s.id,LocalPlayer);return end
        end
    end
    notify("Server Hop","No servers found")
end
local function getPing() notify("Ping",math.floor(LocalPlayer:GetNetworkPing()*1000).."ms") end

-- ══════════════════════════════════════════════════════════════
--  COMMANDS (all original chat commands preserved)
-- ══════════════════════════════════════════════════════════════
local COMMANDS={}
local function reg(al,fn,desc) for _,a in ipairs(al) do COMMANDS[a:lower()]={fn=fn,desc=desc} end end

reg({"noclip","nc"},       function(a) setNoclip(not State.noclip) end,         "Toggle noclip")
reg({"fly","f"},           function(a) setFly(not State.fly) end,               "Toggle fly")
reg({"flyspeed","fs"},     function(a) State.flySpeed=tonumber(a[1])or 50;notify("FlySpeed","Set to "..State.flySpeed) end, "Fly speed [n]")
reg({"speed","ws"},        function(a) setSpeed(a[1]) end,                      "Walkspeed [n]")
reg({"jump","jp"},         function(a) setJump(a[1]) end,                       "Jump power [n]")
reg({"ij","infinitejump"}, function(a) setInfiniteJump(not State.infinite) end, "Toggle infinite jump")
reg({"god","godmode"},     function(a) setGodmode(not State.godmode) end,       "Toggle godmode")
reg({"invis","invisible"}, function(a) setInvisible(not State.invisible) end,   "Toggle invisible")
reg({"esp"},               function(a) setESP(not State.esp) end,               "Toggle ESP")
reg({"fullbright","fb"},   function(a) setFullbright(not State.fullbright) end, "Toggle fullbright")
reg({"time"},              function(a) setTime(a[1]) end,                       "Time [0-24]")
reg({"fog"},               function(a) setFog(a[1],a[2]) end,                   "Fog [start] [end]")
reg({"gravity","grav"},    function(a) setGravity(a[1]) end,                    "Gravity [n]")
reg({"chatspy","cs"},      function(a) setChatSpy(not State.connections.chatspy) end, "Toggle chat spy")
reg({"rejoin","rj"},       function(a) rejoin() end,                            "Rejoin")
reg({"serverhop","sh"},    function(a) serverHop() end,                         "Server hop")
reg({"ping"},              function(a) getPing() end,                           "Show ping")
reg({"tp","teleport"},     function(a)
    if #a>=3 then teleportXYZ(a[1],a[2],a[3]) else for _,p in ipairs(getPlayers(a[1]or"")) do teleportTo(p) end end
end, "Teleport [player/x y z]")
reg({"bring"},             function(a) for _,p in ipairs(getPlayers(a[1]or"")) do bringPlayer(p) end end, "Bring [player]")
reg({"fling"},             function(a) for _,p in ipairs(getPlayers(a[1]or"")) do flingPlayer(p) end end, "Fling [player]")
reg({"freeze"},            function(a) for _,p in ipairs(getPlayers(a[1]or"")) do freezePlayer(p,true) end end,  "Freeze [player]")
reg({"unfreeze","thaw"},   function(a) for _,p in ipairs(getPlayers(a[1]or"")) do freezePlayer(p,false) end end, "Unfreeze [player]")
reg({"kill"},              function(a) for _,p in ipairs(getPlayers(a[1]or"")) do local h=getHumanoid(p);if h then h.Health=0 end end end, "Kill [player]")
reg({"heal"},              function(a)
    local tg=a[1] and getPlayers(a[1]) or{LocalPlayer}
    for _,p in ipairs(tg) do local h=getHumanoid(p);if h then h.Health=h.MaxHealth end end;notify("Heal","Done")
end, "Heal [player]")
reg({"respawn","re"},      function(a) local c=LocalPlayer.Character;if c then local h=c:FindFirstChildOfClass("Humanoid");if h then h.Health=0 end end end, "Respawn")
reg({"rmhats"},            function(a)
    local c=LocalPlayer.Character;if c then for _,v in ipairs(c:GetChildren()) do if v:IsA("Accessory")or v:IsA("Hat") then v:Destroy() end end end;notify("Hats","Removed")
end, "Remove hats")
reg({"naked"},             function(a)
    local c=LocalPlayer.Character;if c then for _,v in ipairs(c:GetChildren()) do if v:IsA("Shirt")or v:IsA("Pants")or v:IsA("Accessory")or v:IsA("Hat") then v:Destroy() end end end;notify("Clothes","Removed")
end, "Remove clothes")
reg({"players","plist"},   function(a)
    local n={};for _,p in ipairs(Players:GetPlayers()) do table.insert(n,p.Name) end
    notify("Players ("..#n..")",table.concat(n,", "),8)
end, "List players")
reg({"cmds","help"},       function(a)
    print("═══ RAP v3.0 Commands ═══")
    for name,d in pairs(COMMANDS) do print(("  %s%s — %s"):format(CONFIG.Prefix,name,d.desc)) end
    notify("Commands","Printed to output (F9)",4)
end, "List commands")

-- chat listener
LocalPlayer.Chatted:Connect(function(msg)
    if msg:sub(1,#CONFIG.Prefix)~=CONFIG.Prefix then return end
    local body=msg:sub(#CONFIG.Prefix+1)
    local parts={};for w in body:gmatch("%S+") do table.insert(parts,w) end
    local cmd=table.remove(parts,1):lower()
    if COMMANDS[cmd] then pcall(COMMANDS[cmd].fn,parts) end
end)

-- ══════════════════════════════════════════════════════════════
--  GUI HELPERS
-- ══════════════════════════════════════════════════════════════
local function corner(parent,r)
    local c=Instance.new("UICorner",parent)
    c.CornerRadius=UDim.new(0,r or 8)
    return c
end
local function stroke(parent,col,th)
    local s=Instance.new("UIStroke",parent)
    s.Color=col or T.Border
    s.Thickness=th or 1
    s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    return s
end
local function tween(obj,props,t)
    TweenService:Create(obj,TweenInfo.new(t or 0.18,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props):Play()
end
local function gradient(parent,col0,col1,rot)
    local g=Instance.new("UIGradient",parent)
    g.Color=ColorSequence.new(col0,col1)
    g.Rotation=rot or 0
    return g
end
local function label(parent,txt,size,color,xalign)
    local l=Instance.new("TextLabel",parent)
    l.BackgroundTransparency=1
    l.Text=txt
    l.TextSize=size or 13
    l.TextColor3=color or T.Text
    l.Font=Enum.Font.GothamSemibold
    l.TextXAlignment=xalign or Enum.TextXAlignment.Left
    l.TextYAlignment=Enum.TextYAlignment.Center
    l.TextTruncate=Enum.TextTruncate.AtEnd
    return l
end

-- ══════════════════════════════════════════════════════════════
--  ROOT SCREENGUI
-- ══════════════════════════════════════════════════════════════
local SG=Instance.new("ScreenGui")
SG.Name="RAP_GUI_v3"
SG.ResetOnSpawn=false
SG.DisplayOrder=999
SG.IgnoreGuiInset=true
SG.Parent=CoreGui

-- ══════════════════════════════════════════════════════════════
--  FLOATING TOGGLE BUTTON (draggable)
-- ══════════════════════════════════════════════════════════════
local FBtn=Instance.new("TextButton",SG)
FBtn.Size=UDim2.new(0,48,0,48)
FBtn.Position=UDim2.new(0,12,0.42,0)
FBtn.BackgroundColor3=T.Surface
FBtn.Text=""
FBtn.AutoButtonColor=false
FBtn.ZIndex=30
FBtn.BorderSizePixel=0
corner(FBtn,13)
stroke(FBtn,T.Accent,1.5)

-- glow effect
local FGlow=Instance.new("Frame",FBtn)
FGlow.Size=UDim2.new(1,16,1,16)
FGlow.Position=UDim2.new(0,-8,0,-8)
FGlow.BackgroundColor3=T.Accent
FGlow.BackgroundTransparency=0.85
FGlow.BorderSizePixel=0
FGlow.ZIndex=29
corner(FGlow,20)

local FIcon=label(FBtn,"⚡",22,T.AccentBrt,Enum.TextXAlignment.Center)
FIcon.Size=UDim2.new(1,0,1,0)
FIcon.Font=Enum.Font.GothamBold
FIcon.ZIndex=31

-- drag float btn
do
    local drag,ds,sp=false,nil,nil
    FBtn.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
            drag=true;ds=i.Position;sp=FBtn.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and(i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then
            local d=i.Position-ds
            FBtn.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
end

-- ══════════════════════════════════════════════════════════════
--  MAIN WINDOW
-- ══════════════════════════════════════════════════════════════
local W = isMobile and 380 or 560
local H = isMobile and 540 or 580
local SideW = isMobile and 92 or 116

local Main=Instance.new("Frame",SG)
Main.Name="RAP_Main"
Main.Size=UDim2.new(0,W,0,H)
Main.Position=UDim2.new(0.5,-W/2,0.5,-H/2)
Main.BackgroundColor3=T.BG
Main.BorderSizePixel=0
Main.Visible=false
Main.ZIndex=10
corner(Main,14)

-- outer glow/shadow
local OuterGlow=Instance.new("Frame",SG)
OuterGlow.Size=UDim2.new(0,W+40,0,H+40)
OuterGlow.Position=UDim2.new(0.5,-(W+40)/2,0.5,-(H+40)/2)
OuterGlow.BackgroundColor3=T.Accent
OuterGlow.BackgroundTransparency=0.88
OuterGlow.BorderSizePixel=0
OuterGlow.Visible=false
OuterGlow.ZIndex=9
corner(OuterGlow,20)

stroke(Main,T.BorderBrt,1)

-- ── SIDEBAR ──────────────────────────────────────────────────
local Sidebar=Instance.new("Frame",Main)
Sidebar.Size=UDim2.new(0,SideW,1,0)
Sidebar.BackgroundColor3=T.Surface
Sidebar.BorderSizePixel=0
Sidebar.ZIndex=11
corner(Sidebar,14)

-- fill right edge of sidebar to merge with content
local SideRight=Instance.new("Frame",Sidebar)
SideRight.Size=UDim2.new(0,14,1,0)
SideRight.Position=UDim2.new(1,-14,0,0)
SideRight.BackgroundColor3=T.Surface
SideRight.BorderSizePixel=0
SideRight.ZIndex=11

-- sidebar top brand
local Brand=Instance.new("Frame",Sidebar)
Brand.Size=UDim2.new(1,0,0,80)
Brand.BackgroundColor3=T.Accent
Brand.BorderSizePixel=0
Brand.ZIndex=12
corner(Brand,14)
-- fill bottom corners of brand
local BrandBtm=Instance.new("Frame",Brand)
BrandBtm.Size=UDim2.new(1,0,0,14)
BrandBtm.Position=UDim2.new(0,0,1,-14)
BrandBtm.BackgroundColor3=T.Accent
BrandBtm.BorderSizePixel=0
BrandBtm.ZIndex=12
-- gradient on brand
gradient(Brand,Color3.fromRGB(130,110,255),Color3.fromRGB(80,60,200),135)

local BrandIcon=label(Brand,"⚡",isMobile and 24 or 28,Color3.new(1,1,1),Enum.TextXAlignment.Center)
BrandIcon.Size=UDim2.new(1,0,0,38)
BrandIcon.Position=UDim2.new(0,0,0,8)
BrandIcon.ZIndex=13
BrandIcon.Font=Enum.Font.GothamBold

local BrandText=label(Brand,"RAP",isMobile and 10 or 11,Color3.fromRGB(220,210,255),Enum.TextXAlignment.Center)
BrandText.Size=UDim2.new(1,0,0,18)
BrandText.Position=UDim2.new(0,0,0,50)
BrandText.ZIndex=13
BrandText.Font=Enum.Font.GothamBold
BrandText.LetterSpacing=4

local VersionText=label(Brand,"v3",isMobile and 8 or 9,Color3.fromRGB(180,165,255),Enum.TextXAlignment.Center)
VersionText.Size=UDim2.new(1,0,0,14)
VersionText.Position=UDim2.new(0,0,0,64)
VersionText.ZIndex=13

-- tab list container
local TabList=Instance.new("Frame",Sidebar)
TabList.Size=UDim2.new(1,0,1,-90)
TabList.Position=UDim2.new(0,0,0,86)
TabList.BackgroundTransparency=1
TabList.ZIndex=11
local TabLayout=Instance.new("UIListLayout",TabList)
TabLayout.Padding=UDim.new(0,3)
TabLayout.SortOrder=Enum.SortOrder.LayoutOrder
local TabPad=Instance.new("UIPadding",TabList)
TabPad.PaddingLeft=UDim.new(0,8)
TabPad.PaddingRight=UDim.new(0,8)
TabPad.PaddingTop=UDim.new(0,4)

-- ── CONTENT AREA ─────────────────────────────────────────────
local Content=Instance.new("Frame",Main)
Content.Size=UDim2.new(1,-SideW,1,-44)
Content.Position=UDim2.new(0,SideW,0,0)
Content.BackgroundTransparency=1
Content.ZIndex=11

-- content header bar
local CHeader=Instance.new("Frame",Content)
CHeader.Size=UDim2.new(1,0,0,52)
CHeader.BackgroundTransparency=1
CHeader.ZIndex=11

local CTitle=label(CHeader,"Dashboard",isMobile and 15 or 17,T.Text)
CTitle.Size=UDim2.new(1,-50,1,0)
CTitle.Position=UDim2.new(0,18,0,0)
CTitle.ZIndex=12
CTitle.Font=Enum.Font.GothamBold

-- close button
local CloseBtn=Instance.new("TextButton",CHeader)
CloseBtn.Size=UDim2.new(0,isMobile and 34 or 28,0,isMobile and 34 or 28)
CloseBtn.Position=UDim2.new(1,-(isMobile and 42 or 36),0.5,-(isMobile and 17 or 14))
CloseBtn.BackgroundColor3=T.RedDim
CloseBtn.Text="×"
CloseBtn.TextColor3=T.Red
CloseBtn.Font=Enum.Font.GothamBold
CloseBtn.TextSize=isMobile and 18 or 16
CloseBtn.BorderSizePixel=0
CloseBtn.AutoButtonColor=false
CloseBtn.ZIndex=13
corner(CloseBtn,8)
stroke(CloseBtn,T.Red,1)

local function closePanel()
    tween(Main,{Size=UDim2.new(0,W,0,0),Position=UDim2.new(0.5,-W/2,0.5,0)})
    tween(OuterGlow,{BackgroundTransparency=1})
    task.delay(0.2,function() Main.Visible=false;OuterGlow.Visible=false;Main.Size=UDim2.new(0,W,0,H);Main.Position=UDim2.new(0.5,-W/2,0.5,-H/2) end)
end
CloseBtn.MouseButton1Click:Connect(closePanel)
CloseBtn.TouchTap:Connect(closePanel)
CloseBtn.MouseEnter:Connect(function() tween(CloseBtn,{BackgroundColor3=T.Red,TextColor3=Color3.new(1,1,1)}) end)
CloseBtn.MouseLeave:Connect(function() tween(CloseBtn,{BackgroundColor3=T.RedDim,TextColor3=T.Red}) end)

-- divider
local Divider=Instance.new("Frame",Content)
Divider.Size=UDim2.new(1,-20,0,1)
Divider.Position=UDim2.new(0,10,0,52)
Divider.BackgroundColor3=T.Border
Divider.BorderSizePixel=0
Divider.ZIndex=11

-- scroll area
local Scroll=Instance.new("ScrollingFrame",Content)
Scroll.Size=UDim2.new(1,-12,1,-62)
Scroll.Position=UDim2.new(0,6,0,56)
Scroll.BackgroundTransparency=1
Scroll.ScrollBarThickness=isMobile and 4 or 3
Scroll.ScrollBarImageColor3=T.AccentDim
Scroll.CanvasSize=UDim2.new(0,0,0,0)
Scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
Scroll.ScrollingDirection=Enum.ScrollingDirection.Y
Scroll.BorderSizePixel=0
Scroll.ZIndex=11
local ScrollLayout=Instance.new("UIListLayout",Scroll)
ScrollLayout.Padding=UDim.new(0,6)
ScrollLayout.SortOrder=Enum.SortOrder.LayoutOrder
local ScrollPad=Instance.new("UIPadding",Scroll)
ScrollPad.PaddingTop=UDim.new(0,4)
ScrollPad.PaddingBottom=UDim.new(0,8)
ScrollPad.PaddingLeft=UDim.new(0,2)
ScrollPad.PaddingRight=UDim.new(0,6)

-- ── BOTTOM CMD BAR ───────────────────────────────────────────
local CmdBar=Instance.new("Frame",Main)
CmdBar.Size=UDim2.new(1,-SideW-16,0,isMobile and 38 or 32)
CmdBar.Position=UDim2.new(0,SideW+8,1,-(isMobile and 42 or 38))
CmdBar.BackgroundColor3=T.Surface2
CmdBar.BorderSizePixel=0
CmdBar.ZIndex=12
corner(CmdBar,8)
stroke(CmdBar,T.Border,1)

local CmdPrefix=label(CmdBar,CONFIG.Prefix,isMobile and 13 or 11,T.Accent)
CmdPrefix.Size=UDim2.new(0,20,1,0)
CmdPrefix.Position=UDim2.new(0,8,0,0)
CmdPrefix.ZIndex=13
CmdPrefix.Font=Enum.Font.Code

local CmdBox=Instance.new("TextBox",CmdBar)
CmdBox.Size=UDim2.new(1,-30,1,0)
CmdBox.Position=UDim2.new(0,24,0,0)
CmdBox.BackgroundTransparency=1
CmdBox.TextColor3=T.Text
CmdBox.PlaceholderText="command [args]"
CmdBox.PlaceholderColor3=T.TextDim
CmdBox.Text=""
CmdBox.Font=Enum.Font.Code
CmdBox.TextSize=isMobile and 12 or 11
CmdBox.ClearTextOnFocus=false
CmdBox.BorderSizePixel=0
CmdBox.ZIndex=13
CmdBox.TextXAlignment=Enum.TextXAlignment.Left
CmdBox.FocusLost:Connect(function(enter)
    if not enter then return end
    local input=CmdBox.Text;CmdBox.Text=""
    if input=="" then return end
    if input:sub(1,#CONFIG.Prefix)==CONFIG.Prefix then input=input:sub(#CONFIG.Prefix+1) end
    local parts={};for w in input:gmatch("%S+") do table.insert(parts,w) end
    local cmd=table.remove(parts,1):lower()
    if COMMANDS[cmd] then pcall(COMMANDS[cmd].fn,parts)
    else notify("RAP","Unknown: "..cmd) end
end)

-- ══════════════════════════════════════════════════════════════
--  TAB SYSTEM
-- ══════════════════════════════════════════════════════════════
local tabs={}
local activeTab=nil

local TAB_DATA={
    {name="Move",   icon="🏃"},
    {name="Visual", icon="👁"},
    {name="Char",   icon="🧍"},
    {name="Players",icon="👥"},
    {name="Misc",   icon="⚙"},
}

local function createTab(name,icon)
    local BH=isMobile and 44 or 38

    local btn=Instance.new("TextButton",TabList)
    btn.Size=UDim2.new(1,0,0,BH)
    btn.BackgroundColor3=T.BG
    btn.Text=""
    btn.AutoButtonColor=false
    btn.BorderSizePixel=0
    btn.ZIndex=12
    corner(btn,8)

    -- accent left indicator
    local indicator=Instance.new("Frame",btn)
    indicator.Size=UDim2.new(0,3,0.6,0)
    indicator.Position=UDim2.new(0,0,0.2,0)
    indicator.BackgroundColor3=T.Accent
    indicator.BorderSizePixel=0
    indicator.Visible=false
    indicator.ZIndex=13
    corner(indicator,2)

    local bIcon=label(btn,icon,isMobile and 14 or 13,T.TextDim,Enum.TextXAlignment.Left)
    bIcon.Size=UDim2.new(0,22,1,0)
    bIcon.Position=UDim2.new(0,10,0,0)
    bIcon.ZIndex=13

    local bText=label(btn,name,isMobile and 11 or 10,T.TextDim,Enum.TextXAlignment.Left)
    bText.Size=UDim2.new(1,-34,1,0)
    bText.Position=UDim2.new(0,30,0,0)
    bText.ZIndex=13

    local page=Instance.new("Frame",Scroll)
    page.Size=UDim2.new(1,0,0,0)
    page.AutomaticSize=Enum.AutomaticSize.Y
    page.BackgroundTransparency=1
    page.Visible=false
    page.ZIndex=11
    local pgLayout=Instance.new("UIListLayout",page)
    pgLayout.Padding=UDim.new(0,6)
    pgLayout.SortOrder=Enum.SortOrder.LayoutOrder

    local tab={btn=btn,bIcon=bIcon,bText=bText,indicator=indicator,page=page,name=name}
    table.insert(tabs,tab)

    local function activate()
        if activeTab then
            tween(activeTab.btn,{BackgroundColor3=T.BG})
            activeTab.bIcon.TextColor3=T.TextDim
            activeTab.bText.TextColor3=T.TextDim
            activeTab.indicator.Visible=false
            activeTab.page.Visible=false
        end
        activeTab=tab
        tween(btn,{BackgroundColor3=T.Surface2})
        bIcon.TextColor3=T.AccentBrt
        bText.TextColor3=T.Text
        indicator.Visible=true
        page.Visible=true
        CTitle.Text=name
        Scroll.CanvasPosition=Vector2.new(0,0)
    end
    btn.MouseButton1Click:Connect(activate)
    btn.TouchTap:Connect(activate)
    btn.MouseEnter:Connect(function() if activeTab~=tab then tween(btn,{BackgroundColor3=T.Surface}) end end)
    btn.MouseLeave:Connect(function() if activeTab~=tab then tween(btn,{BackgroundColor3=T.BG}) end end)

    return page,activate
end

-- ══════════════════════════════════════════════════════════════
--  ELEMENT BUILDERS
-- ══════════════════════════════════════════════════════════════
local BH = isMobile and 44 or 36
local TS = isMobile and 13 or 12

local function sectionHeader(page,text)
    local row=Instance.new("Frame",page)
    row.Size=UDim2.new(1,0,0,26)
    row.BackgroundTransparency=1
    row.ZIndex=11
    local lbl=label(row,text:upper(),isMobile and 9 or 8,T.TextDim)
    lbl.Size=UDim2.new(1,-8,1,0)
    lbl.Position=UDim2.new(0,4,0,0)
    lbl.Font=Enum.Font.GothamBold
    lbl.LetterSpacing=3
    lbl.ZIndex=12
    local line=Instance.new("Frame",row)
    line.Size=UDim2.new(1,-4,0,1)
    line.Position=UDim2.new(0,4,1,-1)
    line.BackgroundColor3=T.Border
    line.BorderSizePixel=0
    line.ZIndex=12
end

local function makeButton(page,lbl,fn,color)
    color=color or T.Surface2
    local row=Instance.new("Frame",page)
    row.Size=UDim2.new(1,0,0,BH)
    row.BackgroundTransparency=1
    row.ZIndex=11

    local btn=Instance.new("TextButton",row)
    btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundColor3=color
    btn.Text=lbl
    btn.TextColor3=T.Text
    btn.Font=Enum.Font.GothamSemibold
    btn.TextSize=TS
    btn.BorderSizePixel=0
    btn.AutoButtonColor=false
    btn.ZIndex=12
    corner(btn,8)
    stroke(btn,T.Border,0.8)

    local function act()
        tween(btn,{BackgroundColor3=T.AccentDim})
        task.delay(0.18,function() tween(btn,{BackgroundColor3=color}) end)
        fn()
    end
    btn.MouseButton1Click:Connect(act)
    btn.TouchTap:Connect(act)
    btn.MouseEnter:Connect(function() tween(btn,{BackgroundColor3=T.Surface3}) end)
    btn.MouseLeave:Connect(function() tween(btn,{BackgroundColor3=color}) end)
    return btn
end

local function makeToggle(page,lbl,icon,fn)
    local row=Instance.new("Frame",page)
    row.Size=UDim2.new(1,0,0,BH)
    row.BackgroundTransparency=1
    row.ZIndex=11

    local btn=Instance.new("TextButton",row)
    btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundColor3=T.Surface2
    btn.Text=""
    btn.AutoButtonColor=false
    btn.BorderSizePixel=0
    btn.ZIndex=12
    corner(btn,8)
    stroke(btn,T.Border,0.8)

    local iconL=label(btn,icon or"•",TS+1,T.TextDim,Enum.TextXAlignment.Left)
    iconL.Size=UDim2.new(0,26,1,0)
    iconL.Position=UDim2.new(0,10,0,0)
    iconL.ZIndex=13

    local labelL=label(btn,lbl,TS,T.Text,Enum.TextXAlignment.Left)
    labelL.Size=UDim2.new(1,-90,1,0)
    labelL.Position=UDim2.new(0,36,0,0)
    labelL.ZIndex=13

    -- pill
    local pill=Instance.new("Frame",btn)
    pill.Size=UDim2.new(0,38,0,20)
    pill.Position=UDim2.new(1,-48,0.5,-10)
    pill.BackgroundColor3=T.Surface3
    pill.BorderSizePixel=0
    pill.ZIndex=13
    corner(pill,10)
    stroke(pill,T.Border,0.8)

    local knob=Instance.new("Frame",pill)
    knob.Size=UDim2.new(0,16,0,16)
    knob.Position=UDim2.new(0,2,0.5,-8)
    knob.BackgroundColor3=T.TextDim
    knob.BorderSizePixel=0
    knob.ZIndex=14
    corner(knob,8)

    local on=false
    local function toggle()
        on=not on
        if on then
            tween(pill,{BackgroundColor3=T.AccentDim})
            tween(knob,{Position=UDim2.new(1,-18,0.5,-8),BackgroundColor3=T.AccentBrt})
            tween(btn,{BackgroundColor3=Color3.fromRGB(18,16,40)})
            labelL.TextColor3=T.AccentBrt
            iconL.TextColor3=T.AccentBrt
        else
            tween(pill,{BackgroundColor3=T.Surface3})
            tween(knob,{Position=UDim2.new(0,2,0.5,-8),BackgroundColor3=T.TextDim})
            tween(btn,{BackgroundColor3=T.Surface2})
            labelL.TextColor3=T.Text
            iconL.TextColor3=T.TextDim
        end
        fn(on)
    end
    btn.MouseButton1Click:Connect(toggle)
    btn.TouchTap:Connect(toggle)

    return btn,function(state) if state~=on then toggle() end end
end

local function makeSlider(page,lbl,min_,max_,default_,fn)
    local SH=isMobile and 58 or 50
    local row=Instance.new("Frame",page)
    row.Size=UDim2.new(1,0,0,SH)
    row.BackgroundTransparency=1
    row.ZIndex=11

    local card=Instance.new("Frame",row)
    card.Size=UDim2.new(1,0,1,0)
    card.BackgroundColor3=T.Surface2
    card.BorderSizePixel=0
    card.ZIndex=12
    corner(card,8)
    stroke(card,T.Border,0.8)

    local lLabel=label(card,lbl,isMobile and 11 or 10,T.TextSub)
    lLabel.Size=UDim2.new(0.6,0,0,20)
    lLabel.Position=UDim2.new(0,12,0,5)
    lLabel.ZIndex=13

    local vLabel=label(card,tostring(default_),isMobile and 11 or 10,T.AccentBrt,Enum.TextXAlignment.Right)
    vLabel.Size=UDim2.new(0.4,-12,0,20)
    vLabel.Position=UDim2.new(0.6,0,0,5)
    vLabel.ZIndex=13
    vLabel.Font=Enum.Font.GothamBold

    local TH=isMobile and 10 or 6
    local track=Instance.new("Frame",card)
    track.Size=UDim2.new(1,-24,0,TH)
    track.Position=UDim2.new(0,12,0,SH-TH-10)
    track.BackgroundColor3=T.Surface3
    track.BorderSizePixel=0
    track.ZIndex=13
    corner(track,TH)

    local fill=Instance.new("Frame",track)
    fill.Size=UDim2.new((default_-min_)/(max_-min_),0,1,0)
    fill.BackgroundColor3=T.Accent
    fill.BorderSizePixel=0
    fill.ZIndex=14
    corner(fill,TH)
    gradient(fill,Color3.fromRGB(140,122,255),Color3.fromRGB(90,70,200),0)

    local thumb=Instance.new("Frame",track)
    thumb.Size=UDim2.new(0,TH*2+2,0,TH*2+2)
    thumb.AnchorPoint=Vector2.new(0.5,0.5)
    thumb.Position=UDim2.new((default_-min_)/(max_-min_),0,0.5,0)
    thumb.BackgroundColor3=Color3.new(1,1,1)
    thumb.BorderSizePixel=0
    thumb.ZIndex=15
    corner(thumb,TH+2)

    local dragging=false
    local function apply(pos)
        local rel=math.clamp((pos.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
        fill.Size=UDim2.new(rel,0,1,0)
        thumb.Position=UDim2.new(rel,0,0.5,0)
        local v=math.floor(min_+rel*(max_-min_))
        vLabel.Text=tostring(v)
        fn(v)
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            dragging=true;apply(i.Position)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then apply(i.Position) end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
    end)
end

-- player dropdown action
local function makePlayerAction(page,lbl,icon,fn)
    local mainRow=Instance.new("Frame",page)
    mainRow.Size=UDim2.new(1,0,0,BH)
    mainRow.BackgroundTransparency=1
    mainRow.ZIndex=11

    local mainBtn=Instance.new("TextButton",mainRow)
    mainBtn.Size=UDim2.new(1,0,1,0)
    mainBtn.BackgroundColor3=T.Surface2
    mainBtn.Text=""
    mainBtn.AutoButtonColor=false
    mainBtn.BorderSizePixel=0
    mainBtn.ZIndex=12
    corner(mainBtn,8)
    stroke(mainBtn,T.Border,0.8)

    local iL=label(mainBtn,icon or"👤",TS+1,T.TextDim,Enum.TextXAlignment.Left)
    iL.Size=UDim2.new(0,26,1,0)
    iL.Position=UDim2.new(0,10,0,0)
    iL.ZIndex=13

    local lL=label(mainBtn,lbl,TS,T.Text,Enum.TextXAlignment.Left)
    lL.Size=UDim2.new(1,-68,1,0)
    lL.Position=UDim2.new(0,36,0,0)
    lL.ZIndex=13

    local arr=label(mainBtn,"▾",TS+2,T.TextDim,Enum.TextXAlignment.Right)
    arr.Size=UDim2.new(0,28,1,0)
    arr.Position=UDim2.new(1,-32,0,0)
    arr.ZIndex=13

    local drop=Instance.new("Frame",page)
    drop.Size=UDim2.new(1,0,0,0)
    drop.BackgroundColor3=T.Surface
    drop.BorderSizePixel=0
    drop.ClipsDescendants=true
    drop.ZIndex=11
    corner(drop,8)
    stroke(drop,T.BorderBrt,1)

    local dropLayout=Instance.new("UIListLayout",drop)
    dropLayout.Padding=UDim.new(0,2)
    local dropPad=Instance.new("UIPadding",drop)
    dropPad.PaddingTop=UDim.new(0,4)
    dropPad.PaddingBottom=UDim.new(0,4)
    dropPad.PaddingLeft=UDim.new(0,6)
    dropPad.PaddingRight=UDim.new(0,6)

    local open=false
    local function refresh()
        for _,c in ipairs(drop:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        if not open then tween(drop,{Size=UDim2.new(1,0,0,0)});arr.Text="▾";return end
        arr.Text="▴"
        for _,p in ipairs(Players:GetPlayers()) do
            local pr=Instance.new("Frame",drop)
            pr.Size=UDim2.new(1,0,0,isMobile and 38 or 30)
            pr.BackgroundTransparency=1
            pr.ZIndex=12
            local pb=Instance.new("TextButton",pr)
            pb.Size=UDim2.new(1,0,1,0)
            pb.BackgroundColor3=T.Surface2
            pb.Text="  "..p.Name
            pb.TextColor3=T.Text
            pb.Font=Enum.Font.Gotham
            pb.TextSize=TS-1
            pb.TextXAlignment=Enum.TextXAlignment.Left
            pb.AutoButtonColor=false
            pb.BorderSizePixel=0
            pb.ZIndex=13
            corner(pb,6)
            local function act() fn(p);open=false;refresh() end
            pb.MouseButton1Click:Connect(act)
            pb.TouchTap:Connect(act)
            pb.MouseEnter:Connect(function() tween(pb,{BackgroundColor3=T.Surface3}) end)
            pb.MouseLeave:Connect(function() tween(pb,{BackgroundColor3=T.Surface2}) end)
        end
        task.wait()
        local h=dropLayout.AbsoluteContentSize.Y+10
        tween(drop,{Size=UDim2.new(1,0,0,h)})
    end
    local function tog() open=not open;refresh() end
    mainBtn.MouseButton1Click:Connect(tog)
    mainBtn.TouchTap:Connect(tog)
    mainBtn.MouseEnter:Connect(function() tween(mainBtn,{BackgroundColor3=T.Surface3}) end)
    mainBtn.MouseLeave:Connect(function() tween(mainBtn,{BackgroundColor3=T.Surface2}) end)
end

-- ══════════════════════════════════════════════════════════════
--  BUILD TABS
-- ══════════════════════════════════════════════════════════════
local movePage,  activateMove  = createTab("Move",   "🏃")
local visPage,   activateVis   = createTab("Visual", "👁")
local charPage,  activateChar  = createTab("Char",   "🧍")
local playPage,  activatePlay  = createTab("Players","👥")
local miscPage,  activateMisc  = createTab("Misc",   "⚙")

-- ── MOVE ─────────────────────────────────────────────────────
sectionHeader(movePage,"Toggles")
makeToggle(movePage,"Fly","🪂",         function(s) setFly(s) end)
makeToggle(movePage,"Noclip","👻",      function(s) setNoclip(s) end)
makeToggle(movePage,"Infinite Jump","🌀",function(s) setInfiniteJump(s) end)
sectionHeader(movePage,"Values")
makeSlider(movePage,"Walk Speed",0,300,16,  function(v) setSpeed(v) end)
makeSlider(movePage,"Jump Power",0,500,50,  function(v) setJump(v) end)
makeSlider(movePage,"Fly Speed", 0,300,50,  function(v) State.flySpeed=v end)
makeSlider(movePage,"Gravity",   0,500,196, function(v) setGravity(v) end)
sectionHeader(movePage,"Actions")
makeButton(movePage,"Respawn", function() COMMANDS.respawn.fn({}) end)
makeButton(movePage,"Get Ping", function() getPing() end)

-- ── VISUAL ───────────────────────────────────────────────────
sectionHeader(visPage,"Toggles")
makeToggle(visPage,"ESP","🔴",          function(s) setESP(s) end)
makeToggle(visPage,"Fullbright","☀️",   function(s) setFullbright(s) end)
makeToggle(visPage,"Chat Spy","💬",     function(s) setChatSpy(s) end)
sectionHeader(visPage,"World")
makeSlider(visPage,"Time of Day",0,24,14,function(v) setTime(v) end)
makeButton(visPage,"Clear Fog",         function() setFog(0,1e6) end)
makeButton(visPage,"Dense Fog",         function() setFog(0,50) end)
makeButton(visPage,"Reset Lighting",    function()
    Lighting.Brightness=1;Lighting.ClockTime=14;Lighting.FogEnd=100000
    Lighting.GlobalShadows=true;Lighting.Ambient=Color3.fromRGB(127,127,127)
    notify("Lighting","Reset")
end)

-- ── CHAR ─────────────────────────────────────────────────────
sectionHeader(charPage,"Toggles")
makeToggle(charPage,"Godmode","💚",   function(s) setGodmode(s) end)
makeToggle(charPage,"Invisible","🫥", function(s) setInvisible(s) end)
sectionHeader(charPage,"Actions")
makeButton(charPage,"Heal Self",        function() COMMANDS.heal.fn({"me"}) end)
makeButton(charPage,"Remove Hats",      function() COMMANDS.rmhats.fn({}) end)
makeButton(charPage,"Remove Clothes",   function() COMMANDS.naked.fn({}) end)
makeButton(charPage,"Respawn",          function() COMMANDS.respawn.fn({}) end)
sectionHeader(charPage,"Scale")
makeSlider(charPage,"Character Size",0,5,1,function(v)
    local c=LocalPlayer.Character
    if c then
        for _,p in ipairs(c:GetDescendants()) do
            if p:IsA("SpecialMesh") then p.Scale=Vector3.new(v,v,v) end
        end
        notify("Size","Set to "..v)
    end
end)

-- ── PLAYERS ──────────────────────────────────────────────────
sectionHeader(playPage,"Select & Act")
makePlayerAction(playPage,"Teleport To","🚀",   function(p) teleportTo(p) end)
makePlayerAction(playPage,"Bring Here","📌",    function(p) bringPlayer(p) end)
makePlayerAction(playPage,"Fling","💥",          function(p) flingPlayer(p) end)
makePlayerAction(playPage,"Freeze","🧊",         function(p) freezePlayer(p,true) end)
makePlayerAction(playPage,"Unfreeze","🔥",       function(p) freezePlayer(p,false) end)
makePlayerAction(playPage,"Kill","☠️",           function(p) local h=getHumanoid(p);if h then h.Health=0 end end)
makePlayerAction(playPage,"Heal","💊",           function(p) local h=getHumanoid(p);if h then h.Health=h.MaxHealth end end)
sectionHeader(playPage,"Info")
makeButton(playPage,"List Players", function() COMMANDS.players.fn({}) end)
makeButton(playPage,"Get Ping",     function() getPing() end)

-- ── MISC ─────────────────────────────────────────────────────
sectionHeader(miscPage,"Server")
makeButton(miscPage,"Rejoin",       function() rejoin() end)
makeButton(miscPage,"Server Hop",   function() serverHop() end)
sectionHeader(miscPage,"Info")
makeButton(miscPage,"Get Ping",     function() getPing() end)
makeButton(miscPage,"Print Commands",function() COMMANDS.cmds.fn({}) end)
sectionHeader(miscPage,"Danger")
makeButton(miscPage,"Kill Myself",
    function() local h=getHumanoid(LocalPlayer);if h then h.Health=0 end end,
    T.RedDim)

-- activate first tab
activateMove()

-- ══════════════════════════════════════════════════════════════
--  MOBILE FLY BUTTONS
-- ══════════════════════════════════════════════════════════════
if isMobile then
    local function flyBtn(txt,posY,upDown)
        local b=Instance.new("TextButton",SG)
        b.Size=UDim2.new(0,52,0,52)
        b.Position=UDim2.new(1,-64,1,posY)
        b.BackgroundColor3=T.Surface2
        b.Text=txt
        b.TextColor3=T.AccentBrt
        b.Font=Enum.Font.GothamBold
        b.TextSize=20
        b.BorderSizePixel=0
        b.ZIndex=25
        b.Visible=false
        corner(b,13)
        stroke(b,T.Accent,1.5)
        b.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then upDown(true) end end)
        b.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then upDown(false) end end)
        RunService.Heartbeat:Connect(function() b.Visible=State.fly end)
        return b
    end
    flyBtn("▲",-124,function(v) State.flyUp=v end)
    flyBtn("▼",-64, function(v) State.flyDown=v end)
end

-- ══════════════════════════════════════════════════════════════
--  OPEN / CLOSE
-- ══════════════════════════════════════════════════════════════
local function openPanel()
    Main.Size=UDim2.new(0,W,0,0)
    Main.Position=UDim2.new(0.5,-W/2,0.5,0)
    Main.Visible=true
    OuterGlow.Visible=true
    OuterGlow.BackgroundTransparency=1
    tween(Main,{Size=UDim2.new(0,W,0,H),Position=UDim2.new(0.5,-W/2,0.5,-H/2)})
    tween(OuterGlow,{BackgroundTransparency=0.88})
    tween(FIcon,{TextColor3=T.Green})
end

local function togglePanel()
    if Main.Visible then closePanel() else openPanel() end
end
FBtn.MouseButton1Click:Connect(togglePanel)
FBtn.TouchTap:Connect(togglePanel)
FBtn.MouseEnter:Connect(function() tween(FGlow,{BackgroundTransparency=0.75}) end)
FBtn.MouseLeave:Connect(function() tween(FGlow,{BackgroundTransparency=0.88}) end)

UserInputService.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.RightShift then togglePanel() end
end)

-- ══════════════════════════════════════════════════════════════
--  DRAG MAIN WINDOW
-- ══════════════════════════════════════════════════════════════
do
    local drag,ds,sp=false,nil,nil
    local dragTarget=isMobile and Main or CHeader
    dragTarget.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or(not isMobile and i.UserInputType==Enum.UserInputType.MouseButton1) then
            drag=true;ds=i.Position;sp=Main.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and(i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then
            local d=i.Position-ds
            Main.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
            OuterGlow.Position=UDim2.new(Main.Position.X.Scale,Main.Position.X.Offset-20,Main.Position.Y.Scale,Main.Position.Y.Offset-20)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
end

-- ══════════════════════════════════════════════════════════════
--  CHARACTER RESPAWN MAINTENANCE
-- ══════════════════════════════════════════════════════════════
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    if State.noclip   then setNoclip(true) end
    if State.fly      then setFly(true) end
    if State.godmode  then setGodmode(true) end
    if State.infinite then setInfiniteJump(true) end
    local h=char:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed=State.speed;h.JumpPower=State.jumpPower end
end)

-- ══════════════════════════════════════════════════════════════
--  STARTUP
-- ══════════════════════════════════════════════════════════════
notify(CONFIG.PanelTitle.." v"..CONFIG.Version,
    isMobile and"Tap ⚡ to open"or"Right Shift or ⚡ to open | "..CONFIG.Prefix.."cmds for all commands",6)
print(("[RAP v%s] loaded | mobile=%s | prefix=%s | cmds: ;fly ;noclip ;speed ;god ;esp ;tp ;bring ;fling ;kill ;heal ..."):format(CONFIG.Version,tostring(isMobile),CONFIG.Prefix))
