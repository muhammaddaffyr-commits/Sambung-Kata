-- ══════════════════════════════════════════════
--   SAMBUNG KATA AUTO SCRIPT
--   Wordlist: KBBI 47k kata
-- ══════════════════════════════════════════════

local wordSet = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/muhammaddaffyr-commits/Sambung-Kata/main/wordlist.lua"
))()
print("[SK] Wordlist loaded!")

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

-- ── CONFIG ──
local CFG = {
    autoPlay   = false,
    minDelay   = 80,
    maxDelay   = 380,
    typo       = true,
    typoChance = 0.18,
    compeMode  = false,
    trapEndings = {"if","tl","lt","x","cy","tt","ao","rp","rb","rd","pp","by","ly","oy","ah","gy"},
    selectMode = false,
    maxWords   = 10,
    blacklistManual = {},
    usedWords  = {},
    currentLetter = "",
    C = {
        bg     = Color3.fromRGB(15,15,20),
        panel  = Color3.fromRGB(22,24,38),
        card   = Color3.fromRGB(28,31,50),
        border = Color3.fromRGB(70,80,160),
        acc    = Color3.fromRGB(100,140,255),
        acc2   = Color3.fromRGB(180,120,255),
        green  = Color3.fromRGB(70,210,140),
        red    = Color3.fromRGB(255,80,90),
        yellow = Color3.fromRGB(255,200,70),
        text   = Color3.fromRGB(220,225,255),
        muted  = Color3.fromRGB(110,120,160),
    }
}

-- ── HELPER UI ──
local function mk(cls,props,par)
    local i=Instance.new(cls)
    for k,v in pairs(props) do i[k]=v end
    if par then i.Parent=par end
    return i
end
local function corner(p,r) mk("UICorner",{CornerRadius=UDim.new(0,r or 12)},p) end
local function stroke(p,c,t) mk("UIStroke",{Color=c or CFG.C.border,Thickness=t or 1,Transparency=0.5},p) end
local function tw(obj,props,t) TweenService:Create(obj,TweenInfo.new(t or 0.2),props):Play() end

-- ── DETEKSI ELEMEN GAME ──
local function getCurrentLetter()
    for _,gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Name~="SK_AUTO" then
            for _,lbl in ipairs(gui:GetDescendants()) do
                if lbl:IsA("TextLabel") then
                    local letter = lbl.Text:match("[Hh]uruf[^:]*:%s*([A-Za-z]+)")
                    if letter and #letter<=3 then return letter:lower() end
                end
            end
        end
    end
    return nil
end

local function getKeyButtons()
    local btns={}
    for _,gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Name~="SK_AUTO" then
            for _,btn in ipairs(gui:GetDescendants()) do
                if btn:IsA("TextButton") and #btn.Text==1 and btn.Text:match("[A-Za-z]") then
                    btns[btn.Text:upper()]=btn
                end
            end
        end
    end
    return btns
end

local function getEnterButton()
    for _,gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Name~="SK_AUTO" then
            for _,btn in ipairs(gui:GetDescendants()) do
                if btn:IsA("TextButton") then
                    local t=btn.Text:lower()
                    if t=="enter" or t=="kirim" or t=="submit" then return btn end
                end
            end
        end
    end
    return nil
end

local function getBackspaceButton()
    for _,gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Name~="SK_AUTO" then
            for _,btn in ipairs(gui:GetDescendants()) do
                if btn:IsA("TextButton") and (
                    btn.Text:find("\u232b") or btn.Text:find("\u2715") or
                    btn.Name:lower():find("back") or btn.Name:lower():find("delete") or
                    btn.Name:lower():find("hapus")
                ) then return btn end
            end
        end
    end
    return nil
end

-- ── LOGIKA KATA ──
local function findBestWord(start)
    start=start:lower()
    local normal,trap={},{}
    local trapSet={}
    if CFG.compeMode then for _,e in ipairs(CFG.trapEndings) do trapSet[e]=true end end

    for w in pairs(wordSet) do
        if w:sub(1,#start)==start and not CFG.usedWords[w] and not CFG.blacklistManual[w] then
            if CFG.compeMode then
                local isT=false
                for _,e in ipairs(CFG.trapEndings) do
                    if #w>#e and w:sub(#w-#e+1)==e then isT=true break end
                end
                if isT then table.insert(trap,w) end
            end
            table.insert(normal,w)
        end
    end

    if CFG.compeMode and #trap>0 then return trap[math.random(1,#trap)] end
    if #normal>0 then return normal[math.random(1,#normal)] end
    return nil
end

local function getCandidates(start, maxN)
    start=start:lower() maxN=maxN or CFG.maxWords
    local results={}
    for w in pairs(wordSet) do
        if w:sub(1,#start)==start and not CFG.usedWords[w] and not CFG.blacklistManual[w] then
            local isTrap=false
            if CFG.compeMode then
                for _,e in ipairs(CFG.trapEndings) do
                    if #w>#e and w:sub(#w-#e+1)==e then isTrap=true break end
                end
            end
            table.insert(results,{word=w,trap=isTrap})
            if #results>=maxN*4 then break end
        end
    end
    table.sort(results,function(a,b)
        if a.trap~=b.trap then return a.trap end
        return a.word<b.word
    end)
    local out={}
    for i=1,math.min(maxN,#results) do table.insert(out,results[i]) end
    return out
end

-- ── KETIK KE GAME ──
local abc="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
local function clickBtn(btn)
    if not btn then return end
    btn.MouseButton1Down:Fire()
    task.wait(0.015)
    btn.MouseButton1Up:Fire()
    btn.MouseButton1Click:Fire()
end

local function typeWord(word)
    local keys=getKeyButtons()
    if not next(keys) then warn("[SK] keyboard tidak ditemukan") return false end
    word=word:upper()

    for i=1,#word do
        local ch=word:sub(i,i)
        -- Typo
        if CFG.typo and math.random()<CFG.typoChance then
            local wc=abc:sub(math.random(1,26),math.random(1,26))
            if wc==ch then wc="Z" end
            clickBtn(keys[wc])
            task.wait(math.random()*0.06+0.03)
            clickBtn(getBackspaceButton())
            task.wait(math.random()*0.04+0.02)
        end
        clickBtn(keys[ch])
        task.wait(math.random()*(CFG.maxDelay-CFG.minDelay)/1000+CFG.minDelay/1000)
    end

    task.wait(0.15)
    clickBtn(getEnterButton())
    return true
end

-- ── UI ──
local ui={}

local function buildUI()
    if pg:FindFirstChild("SK_AUTO") then pg.SK_AUTO:Destroy() end
    local sg=mk("ScreenGui",{Name="SK_AUTO",ResetOnSpawn=false,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=999},pg)

    -- Panel utama
    local panel=mk("Frame",{
        Size=UDim2.new(0,290,0,400), Position=UDim2.new(1,10,0,10),
        BackgroundColor3=CFG.C.panel, BackgroundTransparency=0.1, ZIndex=10,
    },sg)
    corner(panel,16) stroke(panel,CFG.C.border,1)
    mk("Frame",{Size=UDim2.new(1,0,0,1),BackgroundColor3=Color3.fromRGB(130,150,255),BackgroundTransparency=0.6,ZIndex=11},panel)
    ui.panel=panel

    -- Header
    mk("TextLabel",{Size=UDim2.new(1,-46,0,42),Position=UDim2.new(0,14,0,0),BackgroundTransparency=1,Text="⚡ sambung kata",TextColor3=CFG.C.text,TextSize=15,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},panel)

    -- Collapse btn
    local colBtn=mk("TextButton",{Size=UDim2.new(0,28,0,28),Position=UDim2.new(1,-36,0,7),BackgroundColor3=Color3.fromRGB(40,42,60),BackgroundTransparency=0.3,Text="−",TextColor3=CFG.C.muted,TextSize=16,Font=Enum.Font.GothamBold,ZIndex=12},panel)
    corner(colBtn,8)
    mk("Frame",{Size=UDim2.new(1,-28,0,1),Position=UDim2.new(0,14,0,44),BackgroundColor3=CFG.C.border,BackgroundTransparency=0.6,ZIndex=11},panel)

    -- Status card
    local sCard=mk("Frame",{Size=UDim2.new(1,-28,0,64),Position=UDim2.new(0,14,0,52),BackgroundColor3=CFG.C.card,BackgroundTransparency=0.2,ZIndex=11},panel)
    corner(sCard,10) stroke(sCard,CFG.C.border,1)
    mk("TextLabel",{Size=UDim2.new(1,0,0,18),Position=UDim2.new(0,10,0,4),BackgroundTransparency=1,Text="huruf saat ini",TextColor3=CFG.C.muted,TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12},sCard)
    ui.letterLbl=mk("TextLabel",{Size=UDim2.new(0,50,0,34),Position=UDim2.new(0,8,0,22),BackgroundTransparency=1,Text="—",TextColor3=CFG.C.acc,TextSize=26,Font=Enum.Font.GothamBold,ZIndex=12},sCard)
    ui.statusLbl=mk("TextLabel",{Size=UDim2.new(1,-66,1,0),Position=UDim2.new(0,62,0,0),BackgroundTransparency=1,Text="wordlist siap",TextColor3=CFG.C.muted,TextSize=11,Font=Enum.Font.Gotham,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12},sCard)

    -- Helper buat toggle row
    local function makeRow(label,desc,y,getF,setF)
        local row=mk("Frame",{Size=UDim2.new(1,-28,0,50),Position=UDim2.new(0,14,0,y),BackgroundColor3=CFG.C.card,BackgroundTransparency=0.3,ZIndex=11},panel)
        corner(row,10)
        mk("TextLabel",{Size=UDim2.new(0.68,0,0,22),Position=UDim2.new(0,10,0,5),BackgroundTransparency=1,Text=label,TextColor3=CFG.C.text,TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12},row)
        mk("TextLabel",{Size=UDim2.new(0.68,0,0,18),Position=UDim2.new(0,10,0,27),BackgroundTransparency=1,Text=desc,TextColor3=CFG.C.muted,TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12},row)
        local tog=mk("TextButton",{Size=UDim2.new(0,44,0,24),Position=UDim2.new(1,-52,0.5,-12),BackgroundColor3=getF() and CFG.C.acc or Color3.fromRGB(45,47,65),Text="",ZIndex=12},row)
        corner(tog,12)
        local dot=mk("Frame",{Size=UDim2.new(0,18,0,18),Position=getF() and UDim2.new(1,-20,0.5,-9) or UDim2.new(0,3,0.5,-9),BackgroundColor3=Color3.fromRGB(255,255,255),ZIndex=13},tog)
        corner(dot,9)
        tog.MouseButton1Click:Connect(function()
            local v=not getF() setF(v)
            tw(tog,{BackgroundColor3=v and CFG.C.acc or Color3.fromRGB(45,47,65)})
            tw(dot,{Position=v and UDim2.new(1,-20,0.5,-9) or UDim2.new(0,3,0.5,-9)})
        end)
        return tog,row
    end

    makeRow("Aktifkan Auto","auto jawab saat giliran",124,function() return CFG.autoPlay end,function(v) CFG.autoPlay=v ui.statusLbl.Text=v and "auto aktif" or "auto nonaktif" end)
    makeRow("Compe Mode","cari kata ending jebakan",180,function() return CFG.compeMode end,function(v) CFG.compeMode=v end)
    makeRow("Human Typo","simulasi salah ketik",236,function() return CFG.typo end,function(v) CFG.typo=v end)
    local _,selRow=makeRow("Select Word","pilih kata manual",292,function() return CFG.selectMode end,function(v)
        CFG.selectMode=v
        ui.wordFrame.Visible=v
        tw(panel,{Size=UDim2.new(0,290,0,v and 560 or 358)},0.2)
    end)

    -- Word list frame
    ui.wordFrame=mk("Frame",{Size=UDim2.new(1,-28,0,180),Position=UDim2.new(0,14,0,352),BackgroundTransparency=1,Visible=false,ZIndex=11},panel)
    mk("TextLabel",{Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,Text="pilih kata:",TextColor3=CFG.C.muted,TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=12},ui.wordFrame)
    ui.wordScroll=mk("ScrollingFrame",{Size=UDim2.new(1,0,1,-20),Position=UDim2.new(0,0,0,18),BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=CFG.C.border,ZIndex=12},ui.wordFrame)
    mk("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,3)},ui.wordScroll)

    -- Collapse logic
    local collapsed=false
    colBtn.MouseButton1Click:Connect(function()
        collapsed=not collapsed
        colBtn.Text=collapsed and "+" or "−"
        tw(panel,{Size=UDim2.new(0,290,0,collapsed and 46 or (CFG.selectMode and 560 or 358))},0.3)
    end)

    -- Drag
    local drag,ds,sp=false,nil,nil
    local hdr=mk("TextButton",{Size=UDim2.new(1,0,0,44),BackgroundTransparency=1,Text="",ZIndex=15},panel)
    hdr.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
            drag=true ds=i.Position sp=panel.Position
        end
    end)
    hdr.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMove) then
            local d=i.Position-ds
            panel.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
        end
    end)

    -- Entrance anim
    tw(panel,{Position=UDim2.new(1,-300,0,10)},0.4)
    ui.sg=sg
end

-- ── UPDATE WORD LIST ──
local function updateWordList(letter)
    for _,c in ipairs(ui.wordScroll:GetChildren()) do
        if not c:IsA("UIListLayout") then c:Destroy() end
    end
    if not letter or letter=="" then return end
    local cands=getCandidates(letter,CFG.maxWords)
    ui.wordScroll.CanvasSize=UDim2.new(0,0,0,#cands*36)
    for _,entry in ipairs(cands) do
        local w,isTrap=entry.word,entry.trap
        local btn=mk("TextButton",{
            Size=UDim2.new(1,0,0,32), BackgroundColor3=isTrap and Color3.fromRGB(55,25,30) or CFG.C.card,
            BackgroundTransparency=0.15,Text="",ZIndex=13,LayoutOrder=1,
        },ui.wordScroll)
        corner(btn,8)
        mk("TextLabel",{Size=UDim2.new(0.72,0,1,0),Position=UDim2.new(0,8,0,0),BackgroundTransparency=1,Text=w,TextColor3=isTrap and CFG.C.red or CFG.C.text,TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=14},btn)
        mk("TextLabel",{Size=UDim2.new(0.26,0,1,0),Position=UDim2.new(0.72,0,0,0),BackgroundTransparency=1,Text=isTrap and "🪤" or ("..."..w:sub(#w-1):upper()),TextColor3=isTrap and CFG.C.red or CFG.C.muted,TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=14},btn)
        btn.MouseButton1Click:Connect(function()
            CFG.usedWords[w]=true
            tw(btn,{BackgroundColor3=CFG.C.green})
            task.spawn(function() typeWord(w) end)
            task.delay(0.5,function() tw(btn,{BackgroundColor3=isTrap and Color3.fromRGB(55,25,30) or CFG.C.card}) end)
        end)
        btn.MouseEnter:Connect(function() tw(btn,{BackgroundColor3=Color3.fromRGB(38,42,75)}) end)
        btn.MouseLeave:Connect(function() tw(btn,{BackgroundColor3=isTrap and Color3.fromRGB(55,25,30) or CFG.C.card}) end)
    end
end

-- ── MAIN LOOP ──
local lastLetter=""
local autoRunning=false

RunService.Heartbeat:Connect(function()
    local letter=getCurrentLetter()
    if letter and letter~=lastLetter then
        lastLetter=letter CFG.currentLetter=letter
        ui.letterLbl.Text=letter:upper()
        tw(ui.letterLbl,{TextColor3=CFG.C.acc2})
        task.delay(0.3,function() tw(ui.letterLbl,{TextColor3=CFG.C.acc}) end)

        if CFG.selectMode then updateWordList(letter) end

        if CFG.autoPlay and not autoRunning then
            autoRunning=true
            task.delay(0.3+math.random()*0.4,function()
                if not CFG.autoPlay or CFG.currentLetter~=letter then autoRunning=false return end
                local word=findBestWord(letter)
                if word then
                    ui.statusLbl.Text="🤖 mengetik: "..word
                    ui.statusLbl.TextColor3=CFG.C.acc
                    CFG.usedWords[word]=true
                    task.spawn(function()
                        typeWord(word)
                        ui.statusLbl.Text="✅ terkirim: "..word
                        ui.statusLbl.TextColor3=CFG.C.green
                        task.wait(1.5) autoRunning=false
                    end)
                else
                    ui.statusLbl.Text="❌ tidak ada kata untuk '"..letter:upper().."'"
                    ui.statusLbl.TextColor3=CFG.C.red
                    autoRunning=false
                end
            end)
        elseif not CFG.autoPlay then
            ui.statusLbl.Text="giliran kamu! huruf: "..letter:upper()
            ui.statusLbl.TextColor3=CFG.C.acc
        end
    end
end)

buildUI()
print("[SK] ready ✓")
