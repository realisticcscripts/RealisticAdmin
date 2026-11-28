-- Realistic Admin Panel v2.0
-- LocalScript — StarterPlayerScripts
-- Full GUI + Chat Commands + Android Compatible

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
    Version    = "2.0",
    Admins     = { [LocalPlayer.UserId] = true },
    Theme = {
        BG        = Color3.fromRGB(10, 10, 15),
        Surface   = Color3.fromRGB(18, 18, 26),
        Surface2  = Color3.fromRGB(26, 26, 38),
        Accent    = Color3.fromRGB(90, 90, 220),
        AccentHov = Color3.fromRGB(110, 110, 255),
        Green     = Color3.fromRGB(50, 200, 100),
        Red       = Color3.fromRGB(220, 60, 60),
        Text      = Color3.fromRGB(220, 220, 240),
        TextDim   = Color3.fromRGB(130, 130, 160),
        Border    = Color3.fromRGB(50, 50, 80),
        TabActive = Color3.fromRGB(90, 90, 220),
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
--  COMMANDS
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
    print("═══ RAP v2.0 Commands ═══")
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
--  GUI BUILDER HELPERS
-- ══════════════════════════════════════════════════════════════
local function corner(parent,r) local c=Instance.new("UICorner",parent);c.CornerRadius=UDim.new(0,r or 8);return c end
local function stroke(parent,col,th) local s=Instance.new("UIStroke",parent);s.Color=col;s.Thickness=th or 1;return s end
local function tween(obj,props,t) TweenService:Create(obj,TweenInfo.new(t or 0.15),props):Play() end

local function makeLabel(parent,text,size,color,xa,ya)
    local l=Instance.new("TextLabel",parent)
    l.BackgroundTransparency=1;l.Text=text;l.TextSize=size or 14
    l.TextColor3=color or T.Text;l.Font=Enum.Font.GothamSemibold
    l.TextXAlignment=xa or Enum.TextXAlignment.Left
    l.TextYAlignment=ya or Enum.TextYAlignment.Center
    return l
end

-- ══════════════════════════════════════════════════════════════
--  SCREEN GUI ROOT
-- ══════════════════════════════════════════════════════════════
local SG=Instance.new("ScreenGui")
SG.Name="RAP_GUI";SG.ResetOnSpawn=false;SG.DisplayOrder=999;SG.IgnoreGuiInset=true;SG.Parent=CoreGui

-- ══════════════════════════════════════════════════════════════
--  FLOATING TOGGLE BUTTON
-- ══════════════════════════════════════════════════════════════
local FBtn=Instance.new("TextButton",SG)
FBtn.Size=UDim2.new(0,52,0,52);FBtn.Position=UDim2.new(0,10,0.45,0)
FBtn.BackgroundColor3=T.Surface2;FBtn.Text="";FBtn.AutoButtonColor=false;FBtn.ZIndex=20;FBtn.BorderSizePixel=0
corner(FBtn,14);stroke(FBtn,T.Accent,1.5)

local FIcon=makeLabel(FBtn,"⚙",24,T.Accent,Enum.TextXAlignment.Center)
FIcon.Size=UDim2.new(1,0,1,0);FIcon.Font=Enum.Font.GothamBold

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
local W = isMobile and 370 or 540
local H = isMobile and 520 or 560
local Main=Instance.new("Frame",SG)
Main.Name="Main";Main.Size=UDim2.new(0,W,0,H)
Main.Position=UDim2.new(0.5,-W/2,0.5,-H/2)
Main.BackgroundColor3=T.BG;Main.BorderSizePixel=0;Main.Visible=false;Main.ZIndex=5
corner(Main,12);stroke(Main,T.Border,1.2)

-- shadow layer
local Shadow=Instance.new("Frame",Main)
Shadow.Size=UDim2.new(1,20,1,20);Shadow.Position=UDim2.new(0,-10,0,10)
Shadow.BackgroundColor3=Color3.fromRGB(0,0,0);Shadow.BackgroundTransparency=0.6;Shadow.BorderSizePixel=0;Shadow.ZIndex=4
corner(Shadow,16)

-- ── SIDEBAR ──────────────────────────────────────────────────
local SideW = isMobile and 90 or 110
local Sidebar=Instance.new("Frame",Main)
Sidebar.Size=UDim2.new(0,SideW,1,0);Sidebar.BackgroundColor3=T.Surface;Sidebar.BorderSizePixel=0;Sidebar.ZIndex=6
corner(Sidebar,12)
-- right edge square
local SideEdge=Instance.new("Frame",Sidebar)
SideEdge.Size=UDim2.new(0,12,1,0);SideEdge.Position=UDim2.new(1,-12,0,0)
SideEdge.BackgroundColor3=T.Surface;SideEdge.BorderSizePixel=0;SideEdge.ZIndex=6

-- sidebar top logo block
local LogoBlock=Instance.new("Frame",Sidebar)
LogoBlock.Size=UDim2.new(1,0,0,70);LogoBlock.BackgroundColor3=T.Accent;LogoBlock.BorderSizePixel=0;LogoBlock.ZIndex=6
corner(LogoBlock,12)
local LogoEdge=Instance.new("Frame",LogoBlock)
LogoEdge.Size=UDim2.new(1,0,0,12);LogoEdge.Position=UDim2.new(0,0,1,-12)
LogoEdge.BackgroundColor3=T.Accent;LogoEdge.BorderSizePixel=0;LogoEdge.ZIndex=6
local LogoIcon=makeLabel(LogoBlock,"⚡",isMobile and 26 or 30,Color3.new(1,1,1),Enum.TextXAlignment.Center)
LogoIcon.Size=UDim2.new(1,0,0,36);LogoIcon.Position=UDim2.new(0,0,0,6);LogoIcon.ZIndex=7
local LogoTxt=makeLabel(LogoBlock,"RAP",isMobile and 10 or 11,Color3.new(1,1,1),Enum.TextXAlignment.Center)
LogoTxt.Size=UDim2.new(1,0,0,16);LogoTxt.Position=UDim2.new(0,0,0,42);LogoTxt.ZIndex=7;LogoTxt.Font=Enum.Font.GothamBold

-- tab list in sidebar
local TabList=Instance.new("Frame",Sidebar)
TabList.Size=UDim2.new(1,0,1,-80);TabList.Position=UDim2.new(0,0,0,76);TabList.BackgroundTransparency=1;TabList.ZIndex=6
local TabListLayout=Instance.new("UIListLayout",TabList)
TabListLayout.Padding=UDim.new(0,4);TabListLayout.SortOrder=Enum.SortOrder.LayoutOrder
local TabPad=Instance.new("UIPadding",TabList);TabPad.PaddingLeft=UDim.new(0,8);TabPad.PaddingRight=UDim.new(0,8)

-- ── CONTENT PANEL ────────────────────────────────────────────
local ContentPanel=Instance.new("Frame",Main)
ContentPanel.Size=UDim2.new(1,-SideW,1,-50);ContentPanel.Position=UDim2.new(0,SideW,0,0)
ContentPanel.BackgroundTransparency=1;ContentPanel.ZIndex=6

-- content header
local Header=Instance.new("Frame",ContentPanel)
Header.Size=UDim2.new(1,0,0,50);Header.BackgroundTransparency=1;Header.ZIndex=6
local HeaderTitle=makeLabel(Header,"Dashboard",isMobile and 16 or 18,T.Text)
HeaderTitle.Size=UDim2.new(1,-60,1,0);HeaderTitle.Position=UDim2.new(0,16,0,0);HeaderTitle.ZIndex=7;HeaderTitle.Font=Enum.Font.GothamBold

local CloseBtn=Instance.new("TextButton",Header)
CloseBtn.Size=UDim2.new(0,isMobile and 36 or 30,0,isMobile and 36 or 30)
CloseBtn.Position=UDim2.new(1,-(isMobile and 44 or 36),0.5,-(isMobile and 18 or 15))
CloseBtn.BackgroundColor3=T.Red;CloseBtn.Text="×";CloseBtn.TextColor3=Color3.new(1,1,1)
CloseBtn.Font=Enum.Font.GothamBold;CloseBtn.TextSize=isMobile and 20 or 18;CloseBtn.BorderSizePixel=0;CloseBtn.ZIndex=8
corner(CloseBtn,8)
local function closePanel() Main.Visible=false end
CloseBtn.MouseButton1Click:Connect(closePanel);CloseBtn.TouchTap:Connect(closePanel)

-- separator
local Sep=Instance.new("Frame",ContentPanel)
Sep.Size=UDim2.new(1,-20,0,1);Sep.Position=UDim2.new(0,10,0,50)
Sep.BackgroundColor3=T.Border;Sep.BorderSizePixel=0;Sep.ZIndex=6

-- scrolling content area
local Scroll=Instance.new("ScrollingFrame",ContentPanel)
Scroll.Size=UDim2.new(1,-16,1,-60);Scroll.Position=UDim2.new(0,8,0,54)
Scroll.BackgroundTransparency=1;Scroll.ScrollBarThickness=isMobile and 5 or 4
Scroll.ScrollBarImageColor3=T.Accent;Scroll.CanvasSize=UDim2.new(0,0,0,0)
Scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;Scroll.ScrollingDirection=Enum.ScrollingDirection.Y
Scroll.BorderSizePixel=0;Scroll.ZIndex=6
local ScrollLayout=Instance.new("UIListLayout",Scroll)
ScrollLayout.Padding=UDim.new(0,8);ScrollLayout.SortOrder=Enum.SortOrder.LayoutOrder
local ScrollPad=Instance.new("UIPadding",Scroll)
ScrollPad.PaddingTop=UDim.new(0,6);ScrollPad.PaddingBottom=UDim.new(0,10)
ScrollPad.PaddingLeft=UDim.new(0,4);ScrollPad.PaddingRight=UDim.new(0,4)

-- bottom command bar
local CmdFrame=Instance.new("Frame",Main)
CmdFrame.Size=UDim2.new(1,-SideW-16,0,isMobile and 40 or 34)
CmdFrame.Position=UDim2.new(0,SideW+8,1,-(isMobile and 46 or 40))
CmdFrame.BackgroundColor3=T.Surface2;CmdFrame.BorderSizePixel=0;CmdFrame.ZIndex=7
corner(CmdFrame,8);stroke(CmdFrame,T.Border,1)

local CmdBox=Instance.new("TextBox",CmdFrame)
CmdBox.Size=UDim2.new(1,-12,1,0);CmdBox.Position=UDim2.new(0,6,0,0)
CmdBox.BackgroundTransparency=1;CmdBox.TextColor3=T.Text
CmdBox.PlaceholderText=CONFIG.Prefix.."command [args]"
CmdBox.PlaceholderColor3=T.TextDim;CmdBox.Text=""
CmdBox.Font=Enum.Font.Code;CmdBox.TextSize=isMobile and 13 or 12
CmdBox.ClearTextOnFocus=false;CmdBox.BorderSizePixel=0;CmdBox.ZIndex=8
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
--  TAB + CONTENT SYSTEM
-- ══════════════════════════════════════════════════════════════
local tabs={}
local activeTab=nil

local ICONS={
    Move="🏃",Visual="👁",Char="🧍",Players="👥",Misc="⚙"
}

local function createTab(name)
    local icon=ICONS[name] or "•"
    local BtnH=isMobile and 46 or 40

    local btn=Instance.new("TextButton",TabList)
    btn.Size=UDim2.new(1,0,0,BtnH);btn.BackgroundColor3=T.Surface2
    btn.Text="";btn.AutoButtonColor=false;btn.BorderSizePixel=0;btn.ZIndex=7
    corner(btn,8)

    local bIcon=makeLabel(btn,icon,isMobile and 16 or 15,T.TextDim,Enum.TextXAlignment.Left)
    bIcon.Size=UDim2.new(0,24,1,0);bIcon.Position=UDim2.new(0,8,0,0);bIcon.ZIndex=8;bIcon.Font=Enum.Font.GothamBold

    local bText=makeLabel(btn,name,isMobile and 12 or 11,T.TextDim,Enum.TextXAlignment.Left)
    bText.Size=UDim2.new(1,-36,1,0);bText.Position=UDim2.new(0,30,0,0);bText.ZIndex=8

    -- active indicator bar
    local bar=Instance.new("Frame",btn)
    bar.Size=UDim2.new(0,3,0.6,0);bar.Position=UDim2.new(1,-3,0.2,0)
    bar.BackgroundColor3=T.Accent;bar.BorderSizePixel=0;bar.Visible=false;bar.ZIndex=8
    corner(bar,2)

    local page=Instance.new("Frame",Scroll)
    page.Size=UDim2.new(1,0,0,0);page.AutomaticSize=Enum.AutomaticSize.Y
    page.BackgroundTransparency=1;page.Visible=false;page.ZIndex=6
    local pageLayout=Instance.new("UIListLayout",page)
    pageLayout.Padding=UDim.new(0,8);pageLayout.SortOrder=Enum.SortOrder.LayoutOrder

    local tab={btn=btn,bIcon=bIcon,bText=bText,bar=bar,page=page,name=name}
    table.insert(tabs,tab)

    local function activate()
        if activeTab then
            tween(activeTab.btn,{BackgroundColor3=T.Surface2})
            activeTab.bIcon.TextColor3=T.TextDim
            activeTab.bText.TextColor3=T.TextDim
            activeTab.bar.Visible=false
            activeTab.page.Visible=false
        end
        activeTab=tab
        tween(btn,{BackgroundColor3=T.Surface})
        bIcon.TextColor3=T.Accent;bText.TextColor3=T.Text
        bar.Visible=true;page.Visible=true
        HeaderTitle.Text=name
    end
    btn.MouseButton1Click:Connect(activate)
    btn.TouchTap:Connect(activate)
    btn.MouseEnter:Connect(function() if activeTab~=tab then tween(btn,{BackgroundColor3=T.Surface}) end end)
    btn.MouseLeave:Connect(function() if activeTab~=tab then tween(btn,{BackgroundColor3=T.Surface2}) end end)

    return page,activate
end

-- ── ELEMENT BUILDERS ─────────────────────────────────────────
local BH = isMobile and 46 or 38
local TS = isMobile and 14 or 13

local function sectionHeader(page, text)
    local row=Instance.new("Frame",page);row.Size=UDim2.new(1,0,0,22);row.BackgroundTransparency=1;row.ZIndex=6
    local lbl=makeLabel(row,text:upper(),isMobile and 10 or 9,T.TextDim)
    lbl.Size=UDim2.new(1,0,1,0);lbl.Font=Enum.Font.GothamBold;lbl.ZIndex=7
    local line=Instance.new("Frame",row);line.Size=UDim2.new(1,0,0,1);line.Position=UDim2.new(0,0,1,-1)
    line.BackgroundColor3=T.Border;line.BorderSizePixel=0;line.ZIndex=7
end

local function makeButton(page, label, fn, color)
    color=color or T.Surface2
    local row=Instance.new("Frame",page);row.Size=UDim2.new(1,0,0,BH);row.BackgroundTransparency=1;row.ZIndex=6
    local btn=Instance.new("TextButton",row);btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundColor3=color;btn.Text=label;btn.TextColor3=T.Text
    btn.Font=Enum.Font.GothamSemibold;btn.TextSize=TS;btn.BorderSizePixel=0;btn.AutoButtonColor=false;btn.ZIndex=7
    corner(btn,8);stroke(btn,T.Border,0.8)
    local function act() tween(btn,{BackgroundColor3=T.Accent});task.delay(0.15,function() tween(btn,{BackgroundColor3=color}) end);fn() end
    btn.MouseButton1Click:Connect(act);btn.TouchTap:Connect(act)
    btn.MouseEnter:Connect(function() tween(btn,{BackgroundColor3=T.Surface}) end)
    btn.MouseLeave:Connect(function() tween(btn,{BackgroundColor3=color}) end)
    return btn
end

local function makeToggle(page, label, fn, icon)
    icon=icon or "⬛"
    local row=Instance.new("Frame",page);row.Size=UDim2.new(1,0,0,BH);row.BackgroundTransparency=1;row.ZIndex=6
    local btn=Instance.new("TextButton",row);btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundColor3=T.Surface2;btn.Text="";btn.AutoButtonColor=false;btn.BorderSizePixel=0;btn.ZIndex=7
    corner(btn,8);stroke(btn,T.Border,0.8)

    local iconL=makeLabel(btn,icon,TS+1,T.TextDim,Enum.TextXAlignment.Left)
    iconL.Size=UDim2.new(0,28,1,0);iconL.Position=UDim2.new(0,10,0,0);iconL.ZIndex=8

    local labelL=makeLabel(btn,label,TS,T.Text,Enum.TextXAlignment.Left)
    labelL.Size=UDim2.new(1,-90,1,0);labelL.Position=UDim2.new(0,38,0,0);labelL.ZIndex=8

    -- pill toggle
    local pill=Instance.new("Frame",btn);pill.Size=UDim2.new(0,42,0,22);pill.Position=UDim2.new(1,-52,0.5,-11)
    pill.BackgroundColor3=T.Border;pill.BorderSizePixel=0;pill.ZIndex=8;corner(pill,11)
    local knob=Instance.new("Frame",pill);knob.Size=UDim2.new(0,18,0,18);knob.Position=UDim2.new(0,2,0.5,-9)
    knob.BackgroundColor3=T.TextDim;knob.BorderSizePixel=0;knob.ZIndex=9;corner(knob,9)

    local on=false
    local function toggle()
        on=not on
        if on then
            tween(pill,{BackgroundColor3=T.Green});tween(knob,{Position=UDim2.new(1,-20,0.5,-9),BackgroundColor3=Color3.new(1,1,1)})
            tween(btn,{BackgroundColor3=Color3.fromRGB(20,36,22)});labelL.TextColor3=T.Green
        else
            tween(pill,{BackgroundColor3=T.Border});tween(knob,{Position=UDim2.new(0,2,0.5,-9),BackgroundColor3=T.TextDim})
            tween(btn,{BackgroundColor3=T.Surface2});labelL.TextColor3=T.Text
        end
        fn(on)
    end
    btn.MouseButton1Click:Connect(toggle);btn.TouchTap:Connect(toggle)
    return btn, function(state) if state~=on then toggle() end end
end

local function makeSlider(page, label, min_, max_, default_, fn)
    local SH=isMobile and 60 or 52
    local row=Instance.new("Frame",page);row.Size=UDim2.new(1,0,0,SH);row.BackgroundTransparency=1;row.ZIndex=6
    local card=Instance.new("Frame",row);card.Size=UDim2.new(1,0,1,0)
    card.BackgroundColor3=T.Surface2;card.BorderSizePixel=0;card.ZIndex=7;corner(card,8);stroke(card,T.Border,0.8)

    local lbl=makeLabel(card,label,isMobile and 12 or 11,T.TextDim,Enum.TextXAlignment.Left)
    lbl.Size=UDim2.new(0.6,0,0,20);lbl.Position=UDim2.new(0,12,0,6);lbl.ZIndex=8

    local val=makeLabel(card,tostring(default_),isMobile and 12 or 11,T.Accent,Enum.TextXAlignment.Right)
    val.Size=UDim2.new(0.4,-12,0,20);val.Position=UDim2.new(0.6,0,0,6);val.ZIndex=8;val.Font=Enum.Font.GothamBold

    local TH=isMobile and 12 or 8
    local track=Instance.new("Frame",card);track.Size=UDim2.new(1,-24,0,TH)
    track.Position=UDim2.new(0,12,0,SH-TH-10);track.BackgroundColor3=T.Border;track.BorderSizePixel=0;track.ZIndex=8;corner(track,TH//2)
    local fill=Instance.new("Frame",track);fill.Size=UDim2.new((default_-min_)/(max_-min_),0,1,0)
    fill.BackgroundColor3=T.Accent;fill.BorderSizePixel=0;fill.ZIndex=9;corner(fill,TH//2)
    -- thumb
    local thumb=Instance.new("Frame",track)
    thumb.Size=UDim2.new(0,TH*2,0,TH*2);thumb.AnchorPoint=Vector2.new(0.5,0.5)
    thumb.Position=UDim2.new((default_-min_)/(max_-min_),0,0.5,0)
    thumb.BackgroundColor3=Color3.new(1,1,1);thumb.BorderSizePixel=0;thumb.ZIndex=10;corner(thumb,TH)

    local dragging=false
    local function apply(pos)
        local rel=math.clamp((pos.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
        fill.Size=UDim2.new(rel,0,1,0);thumb.Position=UDim2.new(rel,0,0.5,0)
        local v=math.floor(min_+rel*(max_-min_))
        val.Text=tostring(v);fn(v)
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

-- player selector row (dropdown)
local function makePlayerAction(page, label, icon, fn)
    local mainRow=Instance.new("Frame",page);mainRow.Size=UDim2.new(1,0,0,BH);mainRow.BackgroundTransparency=1;mainRow.ZIndex=6
    local mainBtn=Instance.new("TextButton",mainRow);mainBtn.Size=UDim2.new(1,0,1,0)
    mainBtn.BackgroundColor3=T.Surface2;mainBtn.Text="";mainBtn.AutoButtonColor=false;mainBtn.BorderSizePixel=0;mainBtn.ZIndex=7
    corner(mainBtn,8);stroke(mainBtn,T.Border,0.8)
    local iL=makeLabel(mainBtn,icon or"👤",TS+1,T.TextDim,Enum.TextXAlignment.Left)
    iL.Size=UDim2.new(0,28,1,0);iL.Position=UDim2.new(0,10,0,0);iL.ZIndex=8
    local lL=makeLabel(mainBtn,label,TS,T.Text,Enum.TextXAlignment.Left)
    lL.Size=UDim2.new(1,-70,1,0);lL.Position=UDim2.new(0,38,0,0);lL.ZIndex=8
    local arr=makeLabel(mainBtn,"▼",TS,T.TextDim,Enum.TextXAlignment.Right)
    arr.Size=UDim2.new(0,30,1,0);arr.Position=UDim2.new(1,-36,0,0);arr.ZIndex=8

    -- dropdown container (height=0, expands)
    local drop=Instance.new("Frame",page);drop.Size=UDim2.new(1,0,0,0)
    drop.BackgroundColor3=T.Surface;drop.BorderSizePixel=0;drop.ClipsDescendants=true;drop.ZIndex=6
    corner(drop,8);stroke(drop,T.Border,0.8)
    local dropLayout=Instance.new("UIListLayout",drop);dropLayout.Padding=UDim.new(0,2)
    local dropPad=Instance.new("UIPadding",drop);dropPad.PaddingTop=UDim.new(0,4);dropPad.PaddingBottom=UDim.new(0,4)
    dropPad.PaddingLeft=UDim.new(0,6);dropPad.PaddingRight=UDim.new(0,6)

    local open=false
    local function refresh()
        for _,c in ipairs(drop:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        if not open then tween(drop,{Size=UDim2.new(1,0,0,0)});arr.Text="▼";return end
        arr.Text="▲"
        for _,p in ipairs(Players:GetPlayers()) do
            local pr=Instance.new("Frame",drop);pr.Size=UDim2.new(1,0,0,isMobile and 40 or 32);pr.BackgroundTransparency=1;pr.ZIndex=7
            local pb=Instance.new("TextButton",pr);pb.Size=UDim2.new(1,0,1,0)
            pb.BackgroundColor3=T.Surface2;pb.Text="  "..p.Name;pb.TextColor3=T.Text
            pb.Font=Enum.Font.Gotham;pb.TextSize=TS-1;pb.TextXAlignment=Enum.TextXAlignment.Left
            pb.AutoButtonColor=false;pb.BorderSizePixel=0;pb.ZIndex=8;corner(pb,6)
            local function act() fn(p);open=false;refresh() end
            pb.MouseButton1Click:Connect(act);pb.TouchTap:Connect(act)
            pb.MouseEnter:Connect(function() tween(pb,{BackgroundColor3=T.Surface}) end)
            pb.MouseLeave:Connect(function() tween(pb,{BackgroundColor3=T.Surface2}) end)
        end
        task.wait();local h=dropLayout.AbsoluteContentSize.Y+10;tween(drop,{Size=UDim2.new(1,0,0,h)})
    end
    local function tog() open=not open;refresh() end
    mainBtn.MouseButton1Click:Connect(tog);mainBtn.TouchTap:Connect(tog)
end

-- ══════════════════════════════════════════════════════════════
--  BUILD TABS
-- ══════════════════════════════════════════════════════════════
local movePage,  activateMove  = createTab("Move")
local visPage,   activateVis   = createTab("Visual")
local charPage,  activateChar  = createTab("Char")
local playPage,  activatePlay  = createTab("Players")
local miscPage,  activateMisc  = createTab("Misc")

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

-- ── VISUAL ───────────────────────────────────────────────────
sectionHeader(visPage,"Toggles")
makeToggle(visPage,"ESP","🔴",           function(s) setESP(s) end)
makeToggle(visPage,"Fullbright","☀️",    function(s) setFullbright(s) end)
sectionHeader(visPage,"World")
makeSlider(visPage,"Time of Day",0,24,14,function(v) setTime(v) end)
makeButton(visPage,"Clear Fog",          function() setFog(0,1e6) end)
makeButton(visPage,"Dense Fog",          function() setFog(0,50) end)
makeButton(visPage,"Reset Lighting",     function()
    Lighting.Brightness=1;Lighting.ClockTime=14;Lighting.FogEnd=100000
    Lighting.GlobalShadows=true;Lighting.Ambient=Color3.fromRGB(127,127,127)
    notify("Lighting","Reset")
end)
makeToggle(visPage,"Chat Spy","💬",     function(s) setChatSpy(s) end)

-- ── CHAR ─────────────────────────────────────────────────────
sectionHeader(charPage,"Toggles")
makeToggle(charPage,"Godmode","💚",     function(s) setGodmode(s) end)
makeToggle(charPage,"Invisible","🫥",   function(s) setInvisible(s) end)
sectionHeader(charPage,"Actions")
makeButton(charPage,"Heal Self",         function() COMMANDS.heal.fn({"me"}) end, T.Surface2)
makeButton(charPage,"Remove Hats",       function() COMMANDS.rmhats.fn({}) end)
makeButton(charPage,"Remove Clothes",    function() COMMANDS.naked.fn({}) end)
makeButton(charPage,"Respawn",           function() COMMANDS.respawn.fn({}) end)
sectionHeader(charPage,"Scale")
makeSlider(charPage,"Character Size",0.1,5,1,function(v)
    local c=LocalPlayer.Character;if c then
        for _,p in ipairs(c:GetDescendants()) do if p:IsA("SpecialMesh") then p.Scale=Vector3.new(v,v,v) end end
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
makeButton(playPage,"List Players",function() COMMANDS.players.fn({}) end)
makeButton(playPage,"Get Ping",    function() getPing() end)

-- ── MISC ─────────────────────────────────────────────────────
sectionHeader(miscPage,"Server")
makeButton(miscPage,"Rejoin",       function() rejoin() end, T.Surface2)
makeButton(miscPage,"Server Hop",   function() serverHop() end, T.Surface2)
sectionHeader(miscPage,"Info")
makeButton(miscPage,"Get Ping",     function() getPing() end)
makeButton(miscPage,"Print Commands",function() COMMANDS.cmds.fn({}) end)
sectionHeader(miscPage,"Danger")
makeButton(miscPage,"Kill Myself",  function() local h=getHumanoid(LocalPlayer);if h then h.Health=0 end end, Color3.fromRGB(40,15,15))

-- activate first tab
activateMove()

-- ══════════════════════════════════════════════════════════════
--  MOBILE FLY BUTTONS
-- ══════════════════════════════════════════════════════════════
if isMobile then
    local function flyBtn(txt, posY, upDown)
        local b=Instance.new("TextButton",SG)
        b.Size=UDim2.new(0,56,0,56);b.Position=UDim2.new(1,-68,1,posY)
        b.BackgroundColor3=T.Surface2;b.Text=txt;b.TextColor3=T.Accent
        b.Font=Enum.Font.GothamBold;b.TextSize=22;b.BorderSizePixel=0;b.ZIndex=20;b.Visible=false
        corner(b,12);stroke(b,T.Accent,1.5)
        b.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then upDown(true) end end)
        b.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then upDown(false) end end)
        RunService.Heartbeat:Connect(function() b.Visible=State.fly end)
        return b
    end
    flyBtn("▲",-130,function(v) State.flyUp=v end)
    flyBtn("▼",-68, function(v) State.flyDown=v end)
end

-- ══════════════════════════════════════════════════════════════
--  OPEN/CLOSE WIRING
-- ══════════════════════════════════════════════════════════════
local function togglePanel()
    if Main.Visible then
        tween(Main,{Size=UDim2.new(0,W,0,0)})
        task.delay(0.15,function() Main.Visible=false;Main.Size=UDim2.new(0,W,0,H) end)
    else
        Main.Size=UDim2.new(0,W,0,0);Main.Visible=true
        tween(Main,{Size=UDim2.new(0,W,0,H)})
    end
    tween(FIcon,{TextColor3=Main.Visible and T.Green or T.Accent})
end
FBtn.MouseButton1Click:Connect(togglePanel);FBtn.TouchTap:Connect(togglePanel)
UserInputService.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.RightShift then togglePanel() end
end)

-- ══════════════════════════════════════════════════════════════
--  DRAG MAIN WINDOW (mobile manual)
-- ══════════════════════════════════════════════════════════════
do
    local drag,ds,sp=false,nil,nil
    local dragTarget=isMobile and Main or Header
    dragTarget.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or(not isMobile and i.UserInputType==Enum.UserInputType.MouseButton1) then
            drag=true;ds=i.Position;sp=Main.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and(i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then
            local d=i.Position-ds;Main.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
end

-- ══════════════════════════════════════════════════════════════
--  HEARTBEAT MAINTENANCE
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
    isMobile and"Tap ⚙ to open"or"Right Shift or ⚙ to open | ;"..CONFIG.Prefix.."cmds for commands",6)
print(("[RAP v%s] ready | mobile=%s | prefix=%s"):format(CONFIG.Version,tostring(isMobile),CONFIG.Prefix))
