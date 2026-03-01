--[[
    ╔═══════════════════════════════════════════════════════════╗
    ║         Switch Hub - Bounty Hunting Ultimate V4           ║
    ║                    By: tbobiito                           ║
    ╚═══════════════════════════════════════════════════════════╝
    V4 NÂNG CẤP:
    ✅ Bay THẲNG đến player — teleport 25 studs/frame, cực nhanh
    ✅ Chỉ spam skill & attack KHI ĐÃ ĐẾN GẦN (dist <= 10)
    ✅ Chữ "Switch Hub" cực to giữa màn hình + VIỀN TRẮNG DÀY
    ✅ Skip = đổi player NGAY, không delay
    ✅ Hết player → bay lên trời → đổi server
    ✅ Bám target 60s → tự chuyển player mới
]]

repeat task.wait() until game:IsLoaded()
repeat task.wait() until game.Players.LocalPlayer
repeat task.wait() until game.Players.LocalPlayer.Character

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportSvc = game:GetService("TeleportService")
local RS          = game:GetService("ReplicatedStorage")
local VIM         = game:GetService("VirtualInputManager")

local lp   = Players.LocalPlayer
local pGui = lp:WaitForChild("PlayerGui")

-- ══════════════════════════════════════════════
-- CONFIG
-- ══════════════════════════════════════════════
local CFG = {
    AttackDist    = 10,
    FlyDist       = 6,
    MaxHuntTime   = 60,
    SkillKeys     = {
        Melee = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V},
        Sword = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C},
    },
    SkipList      = {},
    JoinedServers = {},
    SafeHP        = 500,
    MaxHP         = 2000,
}

-- ══════════════════════════════════════════════
-- STATE
-- ══════════════════════════════════════════════
local ST = {
    On          = true,
    Target      = nil,
    HuntStart   = tick(),
    Moving      = false,
    InSafe      = false,
    Arrived     = false,
    WeaponPhase = "Melee",
    PhaseTimer  = tick(),
}

-- ══════════════════════════════════════════════
-- CHARACTER
-- ══════════════════════════════════════════════
local Char, Hum, HRP

local function RefreshChar()
    Char=lp.Character; if not Char then return end
    Hum=Char:FindFirstChildOfClass("Humanoid")
    HRP=Char:FindFirstChild("HumanoidRootPart")
end
RefreshChar()

lp.CharacterAdded:Connect(function(c)
    Char=c; Hum=c:WaitForChild("Humanoid"); HRP=c:WaitForChild("HumanoidRootPart")
    ST.Target=nil; ST.Moving=false; ST.Arrived=false
end)

-- ══════════════════════════════════════════════
-- UI
-- ══════════════════════════════════════════════
pcall(function()
    local o=game:GetService("CoreGui"):FindFirstChild("SwitchHubUI"); if o then o:Destroy() end
end)
pcall(function()
    local o=pGui:FindFirstChild("SwitchHubUI"); if o then o:Destroy() end
end)

local SG=Instance.new("ScreenGui")
SG.Name="SwitchHubUI"; SG.ResetOnSpawn=false
SG.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
SG.DisplayOrder=999; SG.IgnoreGuiInset=true
pcall(function() SG.Parent=game:GetService("CoreGui") end)
if not SG.Parent or SG.Parent==game then SG.Parent=pGui end

-- Background avatar toàn màn hình 50% trong suốt
local BgImg=Instance.new("ImageLabel",SG)
BgImg.Size=UDim2.fromScale(1,1); BgImg.Position=UDim2.fromScale(0,0)
BgImg.BackgroundTransparency=1; BgImg.Image="rbxassetid://16060333448"
BgImg.ImageTransparency=0.5; BgImg.ScaleType=Enum.ScaleType.Stretch; BgImg.ZIndex=1

-- ★★★ TITLE SIÊU TO GIỮA MÀN HÌNH + VIỀN TRẮNG DÀY ★★★
local TitleLbl=Instance.new("TextLabel",SG)
TitleLbl.Size=UDim2.new(1,0,0,180)
TitleLbl.Position=UDim2.new(0,0,0.5,-220)
TitleLbl.BackgroundTransparency=1
TitleLbl.Text="Switch Hub"
TitleLbl.TextColor3=Color3.fromRGB(80,200,255)
TitleLbl.TextScaled=true
TitleLbl.Font=Enum.Font.GothamBold
TitleLbl.TextStrokeTransparency=0        -- Viền đậm tối đa
TitleLbl.TextStrokeColor3=Color3.fromRGB(255,255,255)  -- VIỀN TRẮNG
TitleLbl.ZIndex=5

-- Sub title
local SubLbl=Instance.new("TextLabel",SG)
SubLbl.Size=UDim2.new(1,0,0,44); SubLbl.Position=UDim2.new(0,0,0.5,-38)
SubLbl.BackgroundTransparency=1; SubLbl.Text="Bounty Hunting V4  •  by tbobiito"
SubLbl.TextColor3=Color3.fromRGB(220,220,220); SubLbl.TextScaled=true
SubLbl.Font=Enum.Font.Gotham; SubLbl.TextStrokeTransparency=0.3
SubLbl.TextStrokeColor3=Color3.fromRGB(0,0,0); SubLbl.ZIndex=5

-- Target label
local TargetLbl=Instance.new("TextLabel",SG)
TargetLbl.Size=UDim2.new(1,0,0,40); TargetLbl.Position=UDim2.new(0,0,0.5,14)
TargetLbl.BackgroundTransparency=1; TargetLbl.Text="🎯  Searching..."
TargetLbl.TextColor3=Color3.fromRGB(255,255,255); TargetLbl.TextScaled=true
TargetLbl.Font=Enum.Font.Gotham; TargetLbl.TextStrokeTransparency=0.3
TargetLbl.TextStrokeColor3=Color3.fromRGB(0,0,0); TargetLbl.ZIndex=5

-- Status label
local StatusLbl=Instance.new("TextLabel",SG)
StatusLbl.Size=UDim2.new(1,0,0,36); StatusLbl.Position=UDim2.new(0,0,0.5,60)
StatusLbl.BackgroundTransparency=1; StatusLbl.Text="⚡  Starting..."
StatusLbl.TextColor3=Color3.fromRGB(100,255,100); StatusLbl.TextScaled=true
StatusLbl.Font=Enum.Font.Gotham; StatusLbl.TextStrokeTransparency=0.3
StatusLbl.TextStrokeColor3=Color3.fromRGB(0,0,0); StatusLbl.ZIndex=5

-- Timer label
local TimerLbl=Instance.new("TextLabel",SG)
TimerLbl.Size=UDim2.new(1,0,0,30); TimerLbl.Position=UDim2.new(0,0,0.5,100)
TimerLbl.BackgroundTransparency=1; TimerLbl.Text=""
TimerLbl.TextColor3=Color3.fromRGB(255,200,50); TimerLbl.TextScaled=true
TimerLbl.Font=Enum.Font.Gotham; TimerLbl.TextStrokeTransparency=0.3
TimerLbl.TextStrokeColor3=Color3.fromRGB(0,0,0); TimerLbl.ZIndex=5

-- Skip button
local SkipBtn=Instance.new("TextButton",SG)
SkipBtn.Size=UDim2.fromOffset(150,55); SkipBtn.Position=UDim2.new(1,-160,0,15)
SkipBtn.BackgroundColor3=Color3.fromRGB(255,255,255); SkipBtn.BorderSizePixel=0
SkipBtn.Text="⏭  Skip"; SkipBtn.TextColor3=Color3.fromRGB(0,0,0)
SkipBtn.TextSize=22; SkipBtn.Font=Enum.Font.GothamBold; SkipBtn.ZIndex=10
Instance.new("UICorner",SkipBtn).CornerRadius=UDim.new(0,14)

-- Toggle button
local ToggleBtn=Instance.new("TextButton",SG)
ToggleBtn.Size=UDim2.fromOffset(150,55); ToggleBtn.Position=UDim2.new(1,-160,0,80)
ToggleBtn.BackgroundColor3=Color3.fromRGB(40,200,90); ToggleBtn.BorderSizePixel=0
ToggleBtn.Text="✅  ON"; ToggleBtn.TextColor3=Color3.fromRGB(255,255,255)
ToggleBtn.TextSize=22; ToggleBtn.Font=Enum.Font.GothamBold; ToggleBtn.ZIndex=10
Instance.new("UICorner",ToggleBtn).CornerRadius=UDim.new(0,14)

-- ══════════════════════════════════════════════
-- ATTACK REMOTE — REDZ HUB METHOD
-- ══════════════════════════════════════════════
local u4,u5=nil,nil
local function FindBypassRemote()
    local folders={}
    for _,name in ipairs({"Util","Common","Remotes","Assets","FX"}) do
        local f=RS:FindFirstChild(name); if f then table.insert(folders,f) end
    end
    local v1=next; local v3=nil
    while true do
        local v6; v3,v6=v1(folders,v3); if v3==nil then break end
        local v7=next; local v8=v6:GetChildren(); local v9=nil
        while true do
            local v10; v9,v10=v7(v8,v9); if v9==nil then break end
            if v10 and v10:IsA("RemoteEvent") and v10:GetAttribute("Id") then
                u5=v10:GetAttribute("Id"); u4=v10
            end
        end
        pcall(function()
            v6.ChildAdded:Connect(function(c)
                if c:IsA("RemoteEvent") and c:GetAttribute("Id") then
                    u5=c:GetAttribute("Id"); u4=c
                end
            end)
        end)
    end
end
FindBypassRemote()

local function GetAttackTargets()
    if not HRP then return {} end
    local list={}
    local function scan(folder)
        if not folder then return end
        for _,char in pairs(folder:GetChildren()) do
            local root=char:FindFirstChild("HumanoidRootPart")
            local human=char:FindFirstChild("Humanoid")
            if root and human and human.Health>0 and char~=Char then
                if (root.Position-HRP.Position).Magnitude<=60 then
                    for _,part in pairs(char:GetChildren()) do
                        if part:IsA("BasePart") then table.insert(list,{char,part}) end
                    end
                end
            end
        end
    end
    scan(workspace:FindFirstChild("Characters"))
    scan(workspace:FindFirstChild("Enemies"))
    return list
end

local function FireAttack(targets)
    if #targets==0 then return end
    pcall(function()
        local Net=RS.Modules.Net
        local head=targets[1][1]:FindFirstChild("Head") or targets[1][2]
        require(Net):RemoteEvent("RegisterHit",true)
        Net["RE/RegisterAttack"]:FireServer()
        Net["RE/RegisterHit"]:FireServer(head,targets,{},
            tostring(lp.UserId):sub(2,4)..tostring(coroutine.running()):sub(11,15))
        if u4 and u5 then
            local seed=0; pcall(function() seed=Net.seed:InvokeServer() end)
            local enc=string.gsub("RE/RegisterHit",".",function(c)
                return string.char(bit32.bxor(string.byte(c),
                    math.floor(workspace:GetServerTimeNow()/10%10)+1))
            end)
            pcall(function()
                cloneref(u4):FireServer(enc,bit32.bxor(u5+909090,seed*2),head,targets)
            end)
        end
    end)
end

-- ══════════════════════════════════════════════
-- EQUIP
-- ══════════════════════════════════════════════
local function EquipByType(wType)
    if not Char or not Hum then return false end
    local cur=Char:FindFirstChildOfClass("Tool")
    if cur and cur:GetAttribute("WeaponType")==wType then return true end
    for _,item in pairs(lp.Backpack:GetChildren()) do
        if item:IsA("Tool") and item:GetAttribute("WeaponType")==wType then
            Hum:EquipTool(item); return true
        end
    end
    return false
end
local function EquipAny()
    if not Char or not Hum then return end
    local cur=Char:FindFirstChildOfClass("Tool")
    if cur then
        local wt=cur:GetAttribute("WeaponType")
        if wt=="Melee" or wt=="Sword" then return end
    end
    if not EquipByType("Melee") then EquipByType("Sword") end
end

-- ══════════════════════════════════════════════
-- ATTACK LOOP — CHỈ KHI ĐÃ ĐẾN GẦN
-- ══════════════════════════════════════════════
task.spawn(function()
    while task.wait(0.0001) do
        if not ST.On or not ST.Target or not ST.Arrived then continue end
        if not Char or not HRP then continue end
        local tool=Char:FindFirstChildOfClass("Tool")
        if not tool then EquipAny(); continue end
        local wt=tool:GetAttribute("WeaponType")
        if wt~="Melee" and wt~="Sword" then EquipAny(); continue end
        FireAttack(GetAttackTargets())
    end
end)

-- ══════════════════════════════════════════════
-- SKILL SPAM — CHỈ KHI ĐÃ ĐẾN GẦN
-- ══════════════════════════════════════════════
local function UseKey(key)
    pcall(function()
        VIM:SendKeyEvent(true,key,false,game)
        task.wait(0.04)
        VIM:SendKeyEvent(false,key,false,game)
    end)
end

task.spawn(function()
    while task.wait(0.05) do
        if not ST.On or not ST.Target or not ST.Arrived then continue end
        if not Char then continue end
        if tick()-ST.PhaseTimer>=3 then
            ST.PhaseTimer=tick()
            ST.WeaponPhase=(ST.WeaponPhase=="Melee") and "Sword" or "Melee"
            EquipByType(ST.WeaponPhase); task.wait(0.1)
        end
        local tool=Char:FindFirstChildOfClass("Tool"); if not tool then continue end
        local wt=tool:GetAttribute("WeaponType")
        if wt~="Melee" and wt~="Sword" then continue end
        for _,key in ipairs(CFG.SkillKeys[wt] or {}) do
            task.spawn(function() UseKey(key) end)
        end
    end
end)

-- ══════════════════════════════════════════════
-- NOCLIP + ANTI FALL
-- ══════════════════════════════════════════════
RunService.Stepped:Connect(function()
    if not HRP then return end
    if not ST.On or not ST.Target then
        local bv=HRP:FindFirstChild("_SH_BV"); if bv then bv:Destroy() end; return
    end
    local c=lp.Character; if not c then return end
    for _,v in pairs(c:GetDescendants()) do
        if v:IsA("BasePart") then v.CanCollide=false end
    end
    if not HRP:FindFirstChild("_SH_BV") then
        local bv=Instance.new("BodyVelocity")
        bv.Name="_SH_BV"; bv.MaxForce=Vector3.new(0,math.huge,0)
        bv.Velocity=Vector3.zero; bv.Parent=HRP
    end
end)

-- ══════════════════════════════════════════════
-- BAY THẲNG ĐẾN TARGET — 25 studs/frame, cực nhanh
-- Giữ Y cố định, chỉ bay ngang
-- ══════════════════════════════════════════════
local function StopMove() ST.Moving=false end

local function FlyToTarget()
    if ST.Moving then return end
    ST.Moving=true; ST.Arrived=false
    task.spawn(function()
        while ST.Moving and ST.Target and HRP do
            local broke=false
            pcall(function()
                local tc=ST.Target.Character
                if not tc then ST.Moving=false; broke=true; return end
                local tr=tc:FindFirstChild("HumanoidRootPart")
                if not tr then ST.Moving=false; broke=true; return end

                local myPos=HRP.Position
                local tPos=tr.Position
                local dist=(Vector3.new(tPos.X,myPos.Y,tPos.Z)-myPos).Magnitude

                if dist<=CFG.FlyDist then
                    -- ĐẾN NƠI RỒI
                    ST.Arrived=true; ST.Moving=false; broke=true
                    StatusLbl.Text="⚔  Attacking "..ST.Target.Name
                    return
                end

                -- Bay thẳng — bước 25 studs, giữ nguyên Y
                local flatDir=Vector3.new(tPos.X-myPos.X,0,tPos.Z-myPos.Z).Unit
                local step=math.min(dist-CFG.FlyDist+0.5, 25)
                local newPos=Vector3.new(
                    myPos.X+flatDir.X*step,
                    myPos.Y,   -- GIỮ Y
                    myPos.Z+flatDir.Z*step
                )
                HRP.CFrame=CFrame.new(newPos, Vector3.new(tPos.X,myPos.Y,tPos.Z))
            end)
            if broke then break end
            task.wait(0.01)
        end
        ST.Moving=false
    end)
end

-- ══════════════════════════════════════════════
-- HITBOX
-- ══════════════════════════════════════════════
local curHB=nil
local function MakeHitbox(target)
    if curHB then pcall(function() curHB:Destroy() end); curHB=nil end
    if not target or not target.Character then return end
    local root=target.Character:FindFirstChild("HumanoidRootPart"); if not root then return end
    local hb=Instance.new("Part")
    hb.Name="SH_HB"; hb.Size=Vector3.new(15,15,15); hb.Transparency=0.75
    hb.Color=Color3.fromRGB(255,50,50); hb.Material=Enum.Material.Neon
    hb.CanCollide=false; hb.Anchored=true; hb.Parent=workspace; curHB=hb
    task.spawn(function()
        while hb.Parent and ST.Target==target do
            pcall(function() if root.Parent then hb.CFrame=root.CFrame end end)
            task.wait()
        end
        pcall(function() hb:Destroy() end)
    end)
end

-- ══════════════════════════════════════════════
-- ESP
-- ══════════════════════════════════════════════
local function AddESP(p)
    if p==lp then return end
    local function apply(char)
        pcall(function()
            for _,v in pairs(char:GetChildren()) do
                if v.Name=="SH_ESP" or v.Name=="SH_BB" then v:Destroy() end
            end
            local hl=Instance.new("Highlight",char)
            hl.Name="SH_ESP"; hl.FillColor=Color3.fromRGB(255,0,0)
            hl.OutlineColor=Color3.fromRGB(255,255,255); hl.FillTransparency=0.5
            local root=char:WaitForChild("HumanoidRootPart",3); if not root then return end
            local bb=Instance.new("BillboardGui",root)
            bb.Name="SH_BB"; bb.Size=UDim2.new(0,180,0,50)
            bb.StudsOffset=Vector3.new(0,3,0); bb.AlwaysOnTop=true
            local nl=Instance.new("TextLabel",bb)
            nl.Size=UDim2.new(1,0,1,0); nl.BackgroundTransparency=1
            nl.Text=p.Name; nl.TextColor3=Color3.new(1,1,1)
            nl.TextSize=18; nl.Font=Enum.Font.GothamBold; nl.TextStrokeTransparency=0.2
        end)
    end
    if p.Character then task.spawn(function() apply(p.Character) end) end
    p.CharacterAdded:Connect(function(c) task.spawn(function() apply(c) end) end)
end
for _,p in pairs(Players:GetPlayers()) do task.spawn(function() AddESP(p) end) end
Players.PlayerAdded:Connect(function(p) task.spawn(function() AddESP(p) end) end)

-- ══════════════════════════════════════════════
-- TARGET FINDER
-- ══════════════════════════════════════════════
local function ShouldSkip(p)
    if p==lp then return true end
    if not p.Character then return true end
    local h=p.Character:FindFirstChild("Humanoid")
    if not h or h.Health<=0 then return true end
    if table.find(CFG.SkipList,p.Name) then return true end
    if p.Team and lp.Team and p.Team==lp.Team then return true end
    return false
end

local function FindTarget()
    if not HRP then return nil end
    local best,bestScore=nil,-math.huge
    for _,p in pairs(Players:GetPlayers()) do
        if not ShouldSkip(p) then
            local root=p.Character:FindFirstChild("HumanoidRootPart")
            local human=p.Character:FindFirstChild("Humanoid")
            if root and human then
                local dist=(root.Position-HRP.Position).Magnitude
                local hpRatio=human.Health/math.max(human.MaxHealth,1)
                local score=(1-math.min(dist,5000)/5000)*0.5+(1-hpRatio)*0.5
                if score>bestScore then bestScore=score; best=p end
            end
        end
    end
    return best
end

-- ══════════════════════════════════════════════
-- SAFE ZONE
-- ══════════════════════════════════════════════
local function CheckHP()
    if not Hum then return false end
    return Hum.Health<CFG.SafeHP
end
local function GoSafe()
    if ST.InSafe then return end
    ST.InSafe=true; StopMove(); ST.Target=nil; ST.Arrived=false
    if HRP then HRP.CFrame=HRP.CFrame*CFrame.new(0,500,0) end
    task.spawn(function()
        while ST.InSafe do
            if Hum and Hum.Health>=CFG.MaxHP then ST.InSafe=false end
            task.wait(1)
        end
    end)
end

-- ══════════════════════════════════════════════
-- SERVER HOP — bay lên trời trước
-- ══════════════════════════════════════════════
local isHopping=false
local function HopServer()
    if isHopping then return end; isHopping=true
    StatusLbl.Text="🌐  No targets — Hopping..."
    TargetLbl.Text="🎯  Switching server..."
    -- Bay lên trời
    if HRP then HRP.CFrame=HRP.CFrame*CFrame.new(0,9999,0) end
    task.wait(1.5)
    pcall(function()
        local data=HttpService:JSONDecode(
            game:HttpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"))
        local list={}
        for _,s in pairs(data.data or {}) do
            if s.id~=game.JobId and not table.find(CFG.JoinedServers,s.id) then
                table.insert(list,s)
            end
        end
        if #list>0 then
            local s=list[math.random(1,#list)]
            table.insert(CFG.JoinedServers,s.id)
            TeleportSvc:TeleportToPlaceInstance(game.PlaceId,s.id,lp)
        else
            -- Reset joined servers nếu đã đi hết
            CFG.JoinedServers={}
            isHopping=false
        end
    end)
end

-- ══════════════════════════════════════════════
-- SET TARGET
-- ══════════════════════════════════════════════
local function SetTarget(p)
    StopMove()
    ST.Target=p; ST.Arrived=false
    ST.HuntStart=tick(); ST.PhaseTimer=tick()
    if p then
        TargetLbl.Text="🎯  "..p.Name
        StatusLbl.Text="🚀  Flying to "..p.Name.."..."
        MakeHitbox(p); EquipAny()
        FlyToTarget()  -- Bay ngay lập tức
    else
        TargetLbl.Text="🎯  Searching..."
        StatusLbl.Text="🔍  No target"; TimerLbl.Text=""
    end
end

-- ══════════════════════════════════════════════
-- AUTO JOIN PIRATES
-- ══════════════════════════════════════════════
task.spawn(function()
    task.wait(2)
    pcall(function() RS.Remotes.CommF_:InvokeServer("JoinTeam","Pirates") end)
    pcall(function() RS.Remotes.CommF_:InvokeServer("ChooseTeam","Pirates") end)
    pcall(function()
        for _,sg in pairs(pGui:GetChildren()) do
            for _,v in pairs(sg:GetDescendants()) do
                if v:IsA("TextButton") then
                    local t=v.Text:lower()
                    if t:find("pirate") or t:find("hải tặc") then v.MouseButton1Click:Fire() end
                end
            end
        end
    end)
end)

-- ══════════════════════════════════════════════
-- MAIN LOOP
-- ══════════════════════════════════════════════
task.spawn(function()
    task.wait(0.5)
    if ST.On then SetTarget(FindTarget()) end
end)

local noTargetTime=0

task.spawn(function()
    while task.wait(0.05) do
        if not ST.On then continue end
        pcall(function()
            if not HRP then RefreshChar(); return end
            if CheckHP() then GoSafe(); return end
            if ST.InSafe then return end

            -- Không có target
            if not ST.Target or not ST.Target.Character then
                StopMove(); ST.Arrived=false
                local t=FindTarget()
                if t then
                    noTargetTime=0; SetTarget(t)
                else
                    noTargetTime+=0.05
                    TargetLbl.Text="🎯  Searching... ("..math.floor(noTargetTime).."s)"
                    TimerLbl.Text=""
                    if noTargetTime>=10 then
                        noTargetTime=0; HopServer()
                    end
                end
                return
            end

            noTargetTime=0

            local tc=ST.Target.Character
            local tRoot=tc and tc:FindFirstChild("HumanoidRootPart")
            local tHum=tc and tc:FindFirstChild("Humanoid")

            -- Target chết
            if not tRoot or not tHum or tHum.Health<=0 then
                SetTarget(FindTarget()); return
            end

            -- Timer 60s → skip
            local elapsed=tick()-ST.HuntStart
            local remaining=math.max(0,CFG.MaxHuntTime-elapsed)
            TimerLbl.Text="⏱  "..math.floor(remaining).."s left on "..ST.Target.Name

            if elapsed>=CFG.MaxHuntTime then
                -- Hết 60s → chuyển player khác NGAY
                table.insert(CFG.SkipList,ST.Target.Name)
                task.delay(300,function()
                    local idx=table.find(CFG.SkipList,ST.Target and ST.Target.Name or "")
                    if idx then table.remove(CFG.SkipList,idx) end
                end)
                local next=FindTarget()
                if next then SetTarget(next)
                else HopServer() end
                return
            end

            -- Update UI
            local dist=(tRoot.Position-HRP.Position).Magnitude
            TargetLbl.Text="🎯  "..ST.Target.Name.." | "..math.floor(dist).."m | HP:"..math.floor(tHum.Health)

            -- Bay đến / Đánh
            if dist>CFG.AttackDist+2 then
                ST.Arrived=false
                StatusLbl.Text="🚀  Flying → "..ST.Target.Name
                FlyToTarget()
            elseif dist<=CFG.AttackDist then
                ST.Arrived=true
                StatusLbl.Text="⚔  "..ST.Target.Name.." | "..ST.WeaponPhase.." | "..math.floor(elapsed).."s"
            end
        end)
    end
end)

-- ══════════════════════════════════════════════
-- SKIP — NGAY LẬP TỨC
-- ══════════════════════════════════════════════
SkipBtn.MouseButton1Click:Connect(function()
    pcall(function()
        if ST.Target then
            local name=ST.Target.Name
            table.insert(CFG.SkipList,name)
            task.delay(180,function()  -- Reset skip sau 3 phút
                local idx=table.find(CFG.SkipList,name)
                if idx then table.remove(CFG.SkipList,idx) end
            end)
        end
        StopMove(); ST.Arrived=false; ST.Target=nil
        local t=FindTarget()
        if t then
            SetTarget(t)  -- Đổi ngay
        else
            TargetLbl.Text="🎯  No targets!"
            HopServer()   -- Hết player → hop server
        end
    end)
end)

-- ══════════════════════════════════════════════
-- TOGGLE
-- ══════════════════════════════════════════════
ToggleBtn.MouseButton1Click:Connect(function()
    ST.On=not ST.On
    if ST.On then
        ToggleBtn.BackgroundColor3=Color3.fromRGB(40,200,90)
        ToggleBtn.Text="✅  ON"
        SetTarget(FindTarget())
    else
        StopMove(); ST.Target=nil; ST.Arrived=false
        ToggleBtn.BackgroundColor3=Color3.fromRGB(200,50,50)
        ToggleBtn.Text="❌  OFF"
        StatusLbl.Text="⏸  Paused"; TimerLbl.Text=""
    end
end)

pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification",{
        Title="Switch Hub V4",Text="✅ Loaded! Hunting...",Duration=4
    })
end)
print("✅ Switch Hub V4 — Ready!")
