-- ╔══════════════════════════════════════════╗
-- ║         SAMBUNG KATA — KBBI Edition      ║
-- ║         Jalanin lewat Executor           ║
-- ╚══════════════════════════════════════════╝

-- Load wordlist dari GitHub
local wordSet = loadstring(game:HttpGet("https://raw.githubusercontent.com/muhammaddaffyr-commits/Sambung-Kata/main/wordlist.lua"))()
print("[SambungKata] wordlist loaded: " .. tostring(type(wordSet)))

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ══════════════════════════════
--         KONFIGURASI
-- ══════════════════════════════
local CONFIG = {
    answerTime     = 12,
    maxLives       = 2,
    maxMistakes    = 5,
    typingSpeedMin = 0.04,
    typingSpeedMax = 0.13,
    typoChance     = 0.15,
    colors = {
        bg          = Color3.fromRGB(8, 8, 18),
        glass       = Color3.fromRGB(20, 22, 40),
        glassBorder = Color3.fromRGB(80, 90, 180),
        accent      = Color3.fromRGB(120, 160, 255),
        accentWarm  = Color3.fromRGB(200, 140, 255),
        success     = Color3.fromRGB(80, 220, 160),
        danger      = Color3.fromRGB(255, 90, 100),
        warning     = Color3.fromRGB(255, 200, 80),
        textPrimary = Color3.fromRGB(230, 235, 255),
        textMuted   = Color3.fromRGB(120, 130, 170),
    }
}

-- ══════════════════════════════
--         GAME STATE
-- ══════════════════════════════
local GS = {
    running=false, currentWord="", requiredStart="",
    usedWords={}, playerLives=CONFIG.maxLives, playerMistakes=0,
    botLives=CONFIG.maxLives, botMistakes=0,
    isPlayerTurn=true, timerConn=nil, round=0,
}

-- ══════════════════════════════
--         HELPERS
-- ══════════════════════════════
local function findValidSuffix(word)
    local maxLen = math.min(#word-1, 5)
    for len=maxLen,1,-1 do
        local suffix = word:sub(#word-len+1):lower()
        for w in pairs(wordSet) do
            if w:sub(1,#suffix)==suffix and not GS.usedWords[w] then
                return suffix
            end
        end
    end
    return word:sub(#word):lower()
end

local function findBotWord(start)
    local c={}
    for w in pairs(wordSet) do
        if w:sub(1,#start)==start:lower() and not GS.usedWords[w] then
            table.insert(c,w)
        end
    end
    if #c==0 then return nil end
    return c[math.random(1,#c)]
end

local function blacklist(w) GS.usedWords[w:lower()]=true end

local function resetGame()
    GS.usedWords={} GS.playerLives=CONFIG.maxLives GS.playerMistakes=0
    GS.botLives=CONFIG.maxLives GS.botMistakes=0 GS.round=0
    GS.running=false GS.currentWord="" GS.requiredStart=""
end

-- ══════════════════════════════
--         UI
-- ══════════════════════════════
local ui={}

local function mk(cls,props,par)
    local i=Instance.new(cls)
    for k,v in pairs(props) do i[k]=v end
    if par then i.Parent=par end
    return i
end
local function corner(p,r) mk("UICorner",{CornerRadius=UDim.new(0,r or 16)},p) end
local function stroke(p,c,t) mk("UIStroke",{Color=c or CONFIG.colors.glassBorder,Thickness=t or 1,Transparency=0.4},p) end
local function grad(p,c0,c1,r) mk("UIGradient",{Color=ColorSequence.new(c0,c1),Rotation=r or 135},p) end

local function buildUI()
    if PlayerGui:FindFirstChild("SK") then PlayerGui.SK:Destroy() end

    local sg=mk("ScreenGui",{Name="SK",ResetOnSpawn=false,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},PlayerGui)

    local bg=mk("Frame",{Size=UDim2.new(1,0,1,0),BackgroundColor3=CONFIG.colors.bg,BackgroundTransparency=0.1,ZIndex=1},sg)
    grad(bg,Color3.fromRGB(5,5,20),Color3.fromRGB(15,10,35),160)
    local g1=mk("Frame",{Size=UDim2.new(0,500,0,500),Position=UDim2.new(0,-100,0,-100),BackgroundColor3=Color3.fromRGB(70,50,200),BackgroundTransparency=0.82,ZIndex=1},bg) corner(g1,250)
    local g2=mk("Frame",{Size=UDim2.new(0,400,0,400),Position=UDim2.new(1,-320,1,-320),BackgroundColor3=Color3.fromRGB(180,70,200),BackgroundTransparency=0.82,ZIndex=1},bg) corner(g2,200)

    local card=mk("Frame",{Size=UDim2.new(0,420,0,570),Position=UDim2.new(0.5,-210,0.6,-285),BackgroundColor3=CONFIG.colors.glass,BackgroundTransparency=0.22,ZIndex=5},sg)
    corner(card,24) stroke(card,CONFIG.colors.glassBorder,1)
    mk("Frame",{Size=UDim2.new(1,0,0,1),BackgroundColor3=Color3.fromRGB(200,210,255),BackgroundTransparency=0.65,ZIndex=6},card)

    mk("TextLabel",{Size=UDim2.new(1,-130,0,60),Position=UDim2.new(0,20,0,0),BackgroundTransparency=1,Text="sambung kata",TextColor3=CONFIG.colors.textPrimary,TextSize=21,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7},card)
    ui.round=mk("TextLabel",{Size=UDim2.new(0,110,0,60),Position=UDim2.new(1,-120,0,0),BackgroundTransparency=1,Text="ronde —",TextColor3=CONFIG.colors.textMuted,TextSize=13,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=7},card)
    mk("Frame",{Size=UDim2.new(1,-40,0,1),Position=UDim2.new(0,20,0,62),BackgroundColor3=CONFIG.colors.glassBorder,BackgroundTransparency=0.55,ZIndex=6},card)

    local lf=mk("Frame",{Size=UDim2.new(1,-40,0,44),Position=UDim2.new(0,20,0,74),BackgroundTransparency=1,ZIndex=6},card)
    ui.pLives=mk("TextLabel",{Size=UDim2.new(0.5,0,1,0),BackgroundTransparency=1,Text="kamu  ❤️❤️",TextColor3=CONFIG.colors.textPrimary,TextSize=14,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7},lf)
    ui.bLives=mk("TextLabel",{Size=UDim2.new(0.5,0,1,0),Position=UDim2.new(0.5,0,0,0),BackgroundTransparency=1,Text="bot  ❤️❤️",TextColor3=CONFIG.colors.textPrimary,TextSize=14,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=7},lf)

    local wc=mk("Frame",{Size=UDim2.new(1,-40,0,115),Position=UDim2.new(0,20,0,130),BackgroundColor3=Color3.fromRGB(25,28,58),BackgroundTransparency=0.25,ZIndex=6},card)
    corner(wc,16) stroke(wc,CONFIG.colors.glassBorder,1)
    ui.word=mk("TextLabel",{Size=UDim2.new(1,-20,0,72),Position=UDim2.new(0,10,0,8),BackgroundTransparency=1,Text="—",TextColor3=CONFIG.colors.textPrimary,TextSize=40,Font=Enum.Font.GothamBold,TextScaled=true,ZIndex=7},wc)
    ui.suffix=mk("TextLabel",{Size=UDim2.new(1,-20,0,28),Position=UDim2.new(0,10,0,82),BackgroundTransparency=1,Text="",TextColor3=CONFIG.colors.accentWarm,TextSize=13,Font=Enum.Font.Gotham,ZIndex=7},wc)

    local tb=mk("Frame",{Size=UDim2.new(1,-40,0,6),Position=UDim2.new(0,20,0,258),BackgroundColor3=Color3.fromRGB(25,25,50),BackgroundTransparency=0.2,ZIndex=6},card) corner(tb,4)
    ui.timerFill=mk("Frame",{Size=UDim2.new(1,0,1,0),BackgroundColor3=CONFIG.colors.accent,ZIndex=7},tb) corner(ui.timerFill,4)
    grad(ui.timerFill,CONFIG.colors.accent,CONFIG.colors.accentWarm,0)

    local ic=mk("Frame",{Size=UDim2.new(1,-40,0,56),Position=UDim2.new(0,20,0,276),BackgroundColor3=Color3.fromRGB(12,14,38),BackgroundTransparency=0.08,ZIndex=6},card) corner(ic,14) stroke(ic,CONFIG.colors.accent,1.5)
    ui.input=mk("TextBox",{Size=UDim2.new(1,-20,1,0),Position=UDim2.new(0,10,0,0),BackgroundTransparency=1,Text="",PlaceholderText="ketik jawaban...",PlaceholderColor3=CONFIG.colors.textMuted,TextColor3=CONFIG.colors.textPrimary,TextSize=22,Font=Enum.Font.GothamBold,ClearTextOnFocus=false,ZIndex=7},ic)

    ui.status=mk("TextLabel",{Size=UDim2.new(1,-40,0,34),Position=UDim2.new(0,20,0,344),BackgroundTransparency=1,Text="",TextColor3=CONFIG.colors.textMuted,TextSize=13,Font=Enum.Font.Gotham,TextWrapped=true,ZIndex=7},card)

    local mf=mk("Frame",{Size=UDim2.new(1,-40,0,26),Position=UDim2.new(0,20,0,386),BackgroundTransparency=1,ZIndex=6},card)
    mk("TextLabel",{Size=UDim2.new(0,90,1,0),BackgroundTransparency=1,Text="kesempatan",TextColor3=CONFIG.colors.textMuted,TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=7},mf)
    ui.dots={}
    for i=1,CONFIG.maxMistakes do
        local d=mk("Frame",{Name="d"..i,Size=UDim2.new(0,14,0,14),Position=UDim2.new(0,86+(i-1)*22,0.5,-7),BackgroundColor3=CONFIG.colors.accent,ZIndex=7},mf) corner(d,7)
        ui.dots[i]=d
    end

    mk("Frame",{Size=UDim2.new(1,-40,0,1),Position=UDim2.new(0,20,0,422),BackgroundColor3=CONFIG.colors.glassBorder,BackgroundTransparency=0.55,ZIndex=6},card)

    ui.startBtn=mk("TextButton",{Size=UDim2.new(1,-40,0,50),Position=UDim2.new(0,20,0,436),BackgroundColor3=CONFIG.colors.accent,Text="mulai game",TextColor3=Color3.fromRGB(5,5,20),TextSize=15,Font=Enum.Font.GothamBold,ZIndex=7},card)
    corner(ui.startBtn,14) grad(ui.startBtn,CONFIG.colors.accent,CONFIG.colors.accentWarm,45)

    ui.settingsBtn=mk("TextButton",{Size=UDim2.new(0,46,0,46),Position=UDim2.new(1,-56,0,8),BackgroundColor3=Color3.fromRGB(30,32,60),BackgroundTransparency=0.3,Text="⚙",TextColor3=CONFIG.colors.textMuted,TextSize=19,Font=Enum.Font.Gotham,ZIndex=8},card)
    corner(ui.settingsBtn,12) stroke(ui.settingsBtn,CONFIG.colors.glassBorder,1)

    local sp=mk("Frame",{Size=UDim2.new(0,340,0,310),Position=UDim2.new(0.5,-170,0.5,-155),BackgroundColor3=Color3.fromRGB(10,12,28),BackgroundTransparency=0.08,Visible=false,ZIndex=20},sg)
    corner(sp,20) stroke(sp,CONFIG.colors.glassBorder,1.5)
    ui.settingsPanel=sp
    mk("TextLabel",{Size=UDim2.new(1,-20,0,46),Position=UDim2.new(0,10,0,0),BackgroundTransparency=1,Text="pengaturan",TextColor3=CONFIG.colors.textPrimary,TextSize=17,Font=Enum.Font.GothamBold,ZIndex=21},sp)

    local function srow(label,val,y)
        mk("TextLabel",{Size=UDim2.new(0.58,0,0,36),Position=UDim2.new(0,16,0,y),BackgroundTransparency=1,Text=label,TextColor3=CONFIG.colors.textMuted,TextSize=13,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=21},sp)
        local v=mk("TextLabel",{Size=UDim2.new(0.36,0,0,30),Position=UDim2.new(0.6,0,0,y+3),BackgroundColor3=Color3.fromRGB(28,32,68),BackgroundTransparency=0.25,Text=val,TextColor3=CONFIG.colors.accent,TextSize=13,Font=Enum.Font.GothamBold,ZIndex=21},sp)
        corner(v,8) return v
    end
    srow("waktu jawab", CONFIG.answerTime.." detik", 52)
    srow("max nyawa", CONFIG.maxLives.." nyawa", 96)
    srow("kesempatan salah", CONFIG.maxMistakes.."x", 140)
    srow("kecepatan bot", CONFIG.typingSpeedMin.."-"..CONFIG.typingSpeedMax.."s", 184)
    srow("peluang typo bot", math.floor(CONFIG.typoChance*100).."%", 228)

    local cb=mk("TextButton",{Size=UDim2.new(1,-32,0,38),Position=UDim2.new(0,16,0,262),BackgroundColor3=Color3.fromRGB(40,45,90),BackgroundTransparency=0.2,Text="tutup",TextColor3=CONFIG.colors.textPrimary,TextSize=14,Font=Enum.Font.GothamBold,ZIndex=21},sp)
    corner(cb,12)
    cb.MouseButton1Click:Connect(function() sp.Visible=false end)

    TweenService:Create(card,TweenInfo.new(0.5,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(0.5,-210,0.5,-285),BackgroundTransparency=0.22}):Play()
    ui.card=card ui.sg=sg
end

-- ══════════════════════════════
--         UI UPDATES
-- ══════════════════════════════
local function updateLives()
    local ph=string.rep("❤️",GS.playerLives)..string.rep("🖤",CONFIG.maxLives-GS.playerLives)
    local bh=string.rep("❤️",GS.botLives)..string.rep("🖤",CONFIG.maxLives-GS.botLives)
    ui.pLives.Text="kamu  "..ph
    ui.bLives.Text="bot  "..bh
end

local function updateDots()
    for i=1,CONFIG.maxMistakes do
        local alive=i<=(CONFIG.maxMistakes-GS.playerMistakes)
        TweenService:Create(ui.dots[i],TweenInfo.new(0.2),{
            BackgroundColor3=alive and CONFIG.colors.accent or CONFIG.colors.danger,
            BackgroundTransparency=alive and 0 or 0.5,
        }):Play()
    end
end

local function setStatus(msg,col)
    ui.status.Text=msg
    ui.status.TextColor3=col or CONFIG.colors.textMuted
end

local function flash(col)
    TweenService:Create(ui.word,TweenInfo.new(0.15),{TextColor3=col}):Play()
    task.delay(0.4,function()
        TweenService:Create(ui.word,TweenInfo.new(0.3),{TextColor3=CONFIG.colors.textPrimary}):Play()
    end)
end

-- ══════════════════════════════
--         TIMER
-- ══════════════════════════════
local function stopTimer()
    if GS.timerConn then GS.timerConn:Disconnect() GS.timerConn=nil end
end

local function startTimer(onTimeout)
    stopTimer()
    local elapsed=0
    GS.timerConn=RunService.Heartbeat:Connect(function(dt)
        elapsed=elapsed+dt
        local ratio=math.max(0,1-(elapsed/CONFIG.answerTime))
        TweenService:Create(ui.timerFill,TweenInfo.new(0.1),{Size=UDim2.new(ratio,0,1,0)}):Play()
        local col=ratio<0.3 and CONFIG.colors.danger or (ratio<0.6 and CONFIG.colors.warning or CONFIG.colors.accent)
        TweenService:Create(ui.timerFill,TweenInfo.new(0.1),{BackgroundColor3=col}):Play()
        if elapsed>=CONFIG.answerTime then stopTimer() onTimeout() end
    end)
end

-- ══════════════════════════════
--         BOT TYPING
-- ══════════════════════════════
local abc="abcdefghijklmnopqrstuvwxyz"
local function botType(word,cb)
    ui.input.Text="" ui.input.TextEditable=false
    local typed=""
    for i=1,#word do
        local ch=word:sub(i,i)
        if math.random()<CONFIG.typoChance then
            local wc=abc:sub(math.random(1,25),math.random(1,25))
            if wc==ch then wc="x" end
            typed=typed..wc ui.input.Text=typed
            task.wait(math.random()*0.07+0.04)
            typed=typed:sub(1,-2) ui.input.Text=typed
            task.wait(math.random()*0.04+0.02)
        end
        typed=typed..ch ui.input.Text=typed
        task.wait(math.random()*(CONFIG.typingSpeedMax-CONFIG.typingSpeedMin)+CONFIG.typingSpeedMin)
    end
    task.wait(0.25) ui.input.TextEditable=true
    if cb then cb(typed) end
end

-- ══════════════════════════════
--         GAME LOGIC
-- ══════════════════════════════
local function endGame(winner)
    stopTimer() GS.running=false
    ui.input.TextEditable=false ui.input.Text=""
    if winner=="player" then
        setStatus("🏆 kamu menang! bot kehabisan nyawa.",CONFIG.colors.success) flash(CONFIG.colors.success)
    elseif winner=="bot" then
        setStatus("💀 kamu kalah. bot menang.",CONFIG.colors.danger) flash(CONFIG.colors.danger)
    else
        setStatus("🤝 seri! kata habis.",CONFIG.colors.warning)
    end
    ui.word.Text="—" ui.suffix.Text=""
    ui.startBtn.Text="main lagi" ui.startBtn.Visible=true
    task.delay(2,function() GS.usedWords={} end)
end

local function mistake()
    GS.playerMistakes=GS.playerMistakes+1
    updateDots()
    if GS.playerMistakes>=CONFIG.maxMistakes then
        GS.playerMistakes=0
        GS.playerLives=GS.playerLives-1
        updateLives() updateDots()
        setStatus("❌ nyawa berkurang! sisa "..GS.playerLives,CONFIG.colors.danger)
        if GS.playerLives<=0 then endGame("bot") return true end
    end
    return false
end

local botTurn
botTurn=function()
    GS.isPlayerTurn=false ui.input.TextEditable=false
    setStatus("🤖 bot lagi mikir...",CONFIG.colors.textMuted)
    task.delay(math.random()*1.2+0.4,function()
        if not GS.running then return end
        local bw=findBotWord(GS.requiredStart)
        if not bw then
            GS.botMistakes=GS.botMistakes+1
            if GS.botMistakes>=CONFIG.maxMistakes then
                GS.botMistakes=0 GS.botLives=GS.botLives-1 updateLives()
                if GS.botLives<=0 then endGame("player") return end
            end
            setStatus("🤖 bot ga bisa jawab! giliran kamu.",CONFIG.colors.warning)
            GS.isPlayerTurn=true ui.input.TextEditable=true
            startTimer(function()
                if not GS.running then return end
                local dead=mistake()
                if not dead and GS.running then botTurn() end
            end)
            return
        end
        botType(bw,function()
            if not GS.running then return end
            blacklist(bw) GS.currentWord=bw
            GS.requiredStart=findValidSuffix(bw)
            GS.round=GS.round+1
            ui.word.Text=bw:upper()
            ui.suffix.Text="→ harus berawalan  \""..GS.requiredStart:upper().."\""
            ui.round.Text="ronde "..GS.round
            flash(CONFIG.colors.accentWarm)
            setStatus("giliran kamu!",CONFIG.colors.accent)
            GS.isPlayerTurn=true ui.input.TextEditable=true
            ui.input.Text="" ui.input:CaptureFocus()
            startTimer(function()
                if not GS.running then return end
                local dead=mistake()
                if not dead and GS.running then botTurn() end
            end)
        end)
    end)
end

local function submit()
    if not GS.running or not GS.isPlayerTurn then return end
    local raw=ui.input.Text:lower():gsub("%s+","")
    local req=GS.requiredStart:lower()
    if raw:sub(1,#req)~=req then
        setStatus("❌ harus berawalan \""..req:upper().."\"",CONFIG.colors.danger)
        flash(CONFIG.colors.danger) mistake() return
    end
    if not wordSet[raw] then
        setStatus("❌ \""..raw.."\" tidak ada di KBBI",CONFIG.colors.danger)
        flash(CONFIG.colors.danger) mistake() return
    end
    if GS.usedWords[raw] then
        setStatus("❌ \""..raw.."\" sudah pernah dipakai!",CONFIG.colors.warning)
        flash(CONFIG.colors.warning) mistake() return
    end
    stopTimer()
    blacklist(raw) GS.currentWord=raw
    GS.requiredStart=findValidSuffix(raw)
    GS.round=GS.round+1
    ui.word.Text=raw:upper()
    ui.suffix.Text="→ bot harus jawab berawalan  \""..GS.requiredStart:upper().."\""
    ui.round.Text="ronde "..GS.round
    flash(CONFIG.colors.success)
    setStatus("✅ benar! giliran bot...",CONFIG.colors.success)
    ui.input.Text="" ui.input.TextEditable=false
    task.delay(0.5,function() if GS.running then botTurn() end end)
end

local function startGame()
    resetGame() GS.running=true
    ui.startBtn.Visible=false ui.input.TextEditable=true
    local pool={}
    for w in pairs(wordSet) do if #w>=4 then table.insert(pool,w) end end
    local fw=pool[math.random(1,#pool)]
    blacklist(fw) GS.currentWord=fw
    GS.requiredStart=findValidSuffix(fw)
    GS.round=1
    ui.word.Text=fw:upper()
    ui.suffix.Text="→ harus berawalan  \""..GS.requiredStart:upper().."\""
    ui.round.Text="ronde 1"
    updateLives() updateDots()
    setStatus("giliran kamu!",CONFIG.colors.accent)
    GS.isPlayerTurn=true ui.input:CaptureFocus()
    startTimer(function()
        if not GS.running then return end
        local dead=mistake()
        if not dead and GS.running then botTurn() end
    end)
end

-- ══════════════════════════════
--         EVENTS
-- ══════════════════════════════
buildUI()
ui.startBtn.MouseButton1Click:Connect(startGame)
ui.settingsBtn.MouseButton1Click:Connect(function()
    ui.settingsPanel.Visible=not ui.settingsPanel.Visible
end)
ui.input.FocusLost:Connect(function(enter) if enter then submit() end end)
ui.startBtn.MouseEnter:Connect(function()
    TweenService:Create(ui.startBtn,TweenInfo.new(0.2),{BackgroundTransparency=0.15}):Play()
end)
ui.startBtn.MouseLeave:Connect(function()
    TweenService:Create(ui.startBtn,TweenInfo.new(0.2),{BackgroundTransparency=0}):Play()
end)

updateLives() updateDots()
setStatus("tekan mulai game untuk main",CONFIG.colors.textMuted)
print("[SambungKata] ready ✓")
