--=== Muscle Legends :: Consumiveis (Venice v19) ===--
if _G.__VEGG then pcall(function() _G.__VEGG:Destroy() end) end
_G.__VEGG = nil

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local CONFIG = { ICON = 112737554168952, EGG_QTY = 10, EGG_WAIT = 1200, EXP_GUARD = 25, EXP_FLOOR = 900 }
local Running = true
local Event = RS:FindFirstChild("rEvents") and RS.rEvents:FindFirstChild("consumeBoostEvent")
local Logs, logLabel, refresh

local function fmt(s)
    s = math.max(0, math.floor(tonumber(s) or 0))
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function log(m)
    Logs[#Logs + 1] = os.date("%H:%M:%S") .. "  " .. tostring(m)
    while #Logs > 7 do table.remove(Logs, 1) end
    if logLabel then logLabel.Text = table.concat(Logs, "\n") end
    print("[VEGG] " .. tostring(m))
end

--================ ITENS ================
local SKIP = { "stomp", "ground slam", "treino", "training" }

local function rawList()
    local out = {}
    local f = LP:FindFirstChild("consumablesFolder")
    if not f then return out end
    for _, t in ipairs(f:GetChildren()) do
        local l = string.lower(t.Name)
        local skip = false
        for _, s in ipairs(SKIP) do if l:find(s, 1, true) then skip = true; break end end
        if not skip then out[#out + 1] = t end
    end
    return out
end

local function items()
    local all = rawList()
    local tools = {}
    for _, t in ipairs(all) do
        if t:IsA("Tool") then tools[#tools + 1] = t end
    end
    local use = (#tools > 0) and tools or all
    table.sort(use, function(a, b) return a.Name < b.Name end)
    return use
end

local function getCount(t)
    local ok, v = pcall(function()
        for _, c in ipairs(t:GetChildren()) do
            if c:IsA("ValueBase") then return c.Value end
        end
        for _, k in ipairs({ "Amount", "Count", "Quantity", "Qtd" }) do
            local a = t:GetAttribute(k)
            if type(a) == "number" then return a end
        end
        return nil
    end)
    if ok then return v end
    return nil
end

local function assetUrl(id)
    local n = tostring(id):match("(%d+)")
    if n then return "rbxthumb://type=Asset&id=" .. n .. "&w=150&h=150" end
    return ""
end

local function getIcon(t)
    local ok, tex = pcall(function() return t.TextureId end)
    if ok and type(tex) == "string" and tex ~= "" then
        local u = assetUrl(tex)
        if u ~= "" then return u end
    end
    local okd, list = pcall(function() return t:GetDescendants() end)
    if okd and list then
        for _, c in ipairs(list) do
            if c:IsA("Decal") or c:IsA("Texture") or c:IsA("ImageLabel") then
                local ok2, tx = pcall(function() return c.Texture end)
                if ok2 and type(tx) == "string" and tx ~= "" then
                    local u = assetUrl(tx)
                    if u ~= "" then return u end
                end
            end
        end
    end
    return ""
end

local function isExpName(n)
    local l = string.lower(n)
    return l:find("assustador") or l:find("spooky") or l:find("exp") or l:find("xp")
end

local function expItem()
    local fallback
    for _, t in ipairs(items()) do
        if isExpName(t.Name) then
            local l = string.lower(t.Name)
            if l:match("[%s_]i$") and not l:match("ii$") then return t end
            fallback = fallback or t
        end
    end
    return fallback
end

local function eggItem()
    for _, t in ipairs(items()) do
        local l = string.lower(t.Name)
        if l:find("ovo") or l:find("protein") or l:find("proteic") then return t end
    end
    return nil
end

--================ LEITURA DO BUFF ================
local function parseTime(txt)
    if not txt then return nil end
    local h = tonumber(txt:match("(%d+)%s*[hH]"))
    local m = tonumber(txt:match("(%d+)%s*[mM]"))
    local s = tonumber(txt:match("(%d+)%s*[sS]"))
    if not (h or m or s) then return nil end
    return (h or 0) * 3600 + (m or 0) * 60 + (s or 0)
end

local STRONG = { "exp", "xp", "assustador", "spooky" }
local expLabels = {}

local function expBuff()
    local active, secs = false, nil
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return false, nil end
    expLabels = {}
    local list = {}
    local function walk(o, d)
        if d > 6 then return end
        for _, c in ipairs(o:GetChildren()) do
            if c:IsA("TextLabel") then list[#list + 1] = c end
            walk(c, d + 1)
        end
    end
    walk(pg, 0)
    for _, l in ipairs(list) do
        if l.Visible then
            local raw = l.Text or ""
            local t = string.lower(raw)
            local hit = false
            for _, w in ipairs(STRONG) do if t:find(w, 1, true) then hit = true; break end end
            if not hit and t:find("pet", 1, true) and t:find("%%") then hit = true end
            if hit then
                expLabels[#expLabels + 1] = raw
                active = true
                local v = parseTime(raw)
                if not v then
                    local box = l.Parent
                    if box then
                        for _, sib in ipairs(box:GetChildren()) do
                            if sib:IsA("TextLabel") then
                                local sv = parseTime(sib.Text)
                                if sv then v = sv; break end
                            end
                        end
                    end
                end
                if v then secs = v end
                break
            end
        end
    end
    return active, secs
end

--================ DISPARO ================
local function fire(t, qty)
    if not Event then log("remote ausente"); return 0 end
    if not t then log("item nao achado"); return 0 end
    local used, left = 0, qty
    while left > 0 and Running do
        local chunk = math.min(5, left)
        pcall(function() Event:FireServer(t, chunk) end)
        used = used + chunk
        left = left - chunk
        if left > 0 then task.wait(0.25) end
    end
    task.wait(0.4)
    if refresh then refresh() end
    return used
end

--================ AUTOS ================
local EGG = { on = false, nextAt = 0 }
local EXP = { on = false, onAt = 0, lastFire = 0, wasActive = false, everActive = false, fixed = false }

task.spawn(function()
    while Running do
        task.wait(1)
        if EGG.on and os.clock() >= EGG.nextAt then
            local it = eggItem()
            local n = fire(it, CONFIG.EGG_QTY)
            log("ovo x" .. n)
            EGG.nextAt = os.clock() + CONFIG.EGG_WAIT
        end
    end
end)

task.spawn(function()
    while Running do
        task.wait(1)
        if EXP.on then
            local now = os.clock()
            local active, secs = expBuff()

            if active then
                EXP.wasActive = true
                EXP.everActive = true
                EXP.fixed = false
                if expInfo then expInfo.Text = "buff ativo " .. (secs and fmt(secs) or "--:--") end
            else
                if not EXP.everActive and (now - EXP.onAt) > CONFIG.EXP_FLOOR then
                    EXP.fixed = true
                    log("leitura falhou, modo 15 min")
                end
                local ready
                if EXP.fixed then
                    ready = (now - EXP.lastFire) >= CONFIG.EXP_FLOOR
                else
                    ready = (now - EXP.lastFire) >= CONFIG.EXP_GUARD and (EXP.wasActive or not EXP.everActive)
                end
                if ready then
                    local it = expItem()
                    if it then
                        fire(it, 1)
                        EXP.lastFire = now
                        EXP.wasActive = false
                        log("spooky 1x (" .. it.Name .. ")")
                    else
                        log("spooky sem estoque")
                        EXP.lastFire = now
                    end
                elseif expInfo then
                    expInfo.Text = EXP.fixed and ("modo fixo " .. fmt(CONFIG.EXP_FLOOR - (now - EXP.lastFire)))
                        or (EXP.wasActive and "buff caiu, disparando" or "aguardando buff")
                end
            end
        end
    end
end)

--================ GUI ================
local function boot()
    Logs = {}
    local okh, h = pcall(function() return gethui() end)
    local parentGui = (okh and h) or game:GetService("CoreGui")

    local gui = Instance.new("ScreenGui")
    gui.Name = "VeniceConsumiveis"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = parentGui

    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(340, 440)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = gui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 12); mc.Parent = main
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(50, 56, 64); ms.Parent = main

    local us = Instance.new("UIScale"); us.Parent = main
    local cam = workspace.CurrentCamera
    local function fit()
        local vp = (cam and cam.ViewportSize) or Vector2.new(400, 700)
        us.Scale = math.clamp(math.min((vp.X - 24) / 340, (vp.Y - 24) / 440), 0.55, 1.1)
    end
    fit()
    if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 46)
    head.BackgroundColor3 = Color3.fromRGB(32, 36, 42)
    head.BorderSizePixel = 0
    head.Active = true
    head.Parent = main
    local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(0, 12); hc.Parent = head

    local grip = Instance.new("TextLabel")
    grip.Size = UDim2.fromOffset(16, 46)
    grip.Position = UDim2.fromOffset(6, 0)
    grip.BackgroundTransparency = 1
    grip.Font = Enum.Font.GothamBold
    grip.TextSize = 16
    grip.TextColor3 = Color3.fromRGB(110, 120, 132)
    grip.Text = "⠿"
    grip.Parent = head

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 1, 0)
    title.Position = UDim2.fromOffset(24, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(235, 240, 245)
    title.Text = "Venice/ntS  ·  v19"
    title.Parent = head

    local hide = Instance.new("TextButton")
    hide.Size = UDim2.fromOffset(64, 26)
    hide.Position = UDim2.new(1, -74, 0, 10)
    hide.BackgroundColor3 = Color3.fromRGB(48, 54, 62)
    hide.BorderSizePixel = 0
    hide.Font = Enum.Font.GothamBold
    hide.TextSize = 12
    hide.TextColor3 = Color3.fromRGB(235, 240, 245)
    hide.Text = "MIN"
    hide.Parent = head
    local hdc = Instance.new("UICorner"); hdc.CornerRadius = UDim.new(0, 6); hdc.Parent = hide

    --=========== ARRASTO ===========
    local dragging, dragStart, startPos = false, nil, nil

    local function clampPos()
        local vp = (cam and cam.ViewportSize) or Vector2.new(400, 700)
        local p = main.Position
        main.Position = UDim2.new(0.5,
            math.clamp(p.X.Offset, -vp.X / 2 + 60, vp.X / 2 - 60), 0.5,
            math.clamp(p.Y.Offset, -vp.Y / 2 + 40, vp.Y / 2 - 40))
    end

    local function startDrag(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                clampPos()
            end
        end)
    end

    head.InputBegan:Connect(startDrag)
    main.InputBegan:Connect(function(input)
        local o = input.Position
        startDrag(input)
    end)

    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = input.Position - dragStart
        local s = us.Scale > 0 and us.Scale or 1
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X / s,
            startPos.Y.Scale, startPos.Y.Offset + d.Y / s)
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -20, 0, 200)
    scroll.Position = UDim2.fromOffset(10, 54)
    scroll.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new()
    scroll.Parent = main
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 8); sc.Parent = scroll
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 4); lay.Parent = scroll

    local function autoBtn(x, txt, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -15, 0, 34)
        b.Position = UDim2.fromOffset(x, 262)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.TextColor3 = Color3.fromRGB(240, 244, 248)
        b.Text = txt
        b.Parent = main
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b
        return b
    end

    local eggBtn = autoBtn(10, "AUTO OVO: OFF", Color3.fromRGB(46, 52, 60))
    local expBtn = autoBtn(180, "AUTO SPOOKY I: OFF", Color3.fromRGB(46, 52, 60))

    local eggInfo = Instance.new("TextLabel")
    eggInfo.Size = UDim2.new(0.5, -15, 0, 16)
    eggInfo.Position = UDim2.fromOffset(10, 300)
    eggInfo.BackgroundTransparency = 1
    eggInfo.Font = Enum.Font.Gotham
    eggInfo.TextSize = 11
    eggInfo.TextColor3 = Color3.fromRGB(140, 148, 158)
    eggInfo.Text = "10x a cada 20 min"
    eggInfo.Parent = main

    local expInfo = Instance.new("TextLabel")
    expInfo.Size = UDim2.new(0.5, -15, 0, 16)
    expInfo.Position = UDim2.fromOffset(180, 300)
    expInfo.BackgroundTransparency = 1
    expInfo.Font = Enum.Font.Gotham
    expInfo.TextSize = 11
    expInfo.TextColor3 = Color3.fromRGB(140, 148, 158)
    expInfo.Text = "dispara quando o buff acabar"
    expInfo.Parent = main

    eggBtn.MouseButton1Click:Connect(function()
        EGG.on = not EGG.on
        eggBtn.Text = "AUTO OVO: " .. (EGG.on and "ON" or "OFF")
        eggBtn.BackgroundColor3 = EGG.on and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(46, 52, 60)
        if EGG.on then EGG.nextAt = 0 else eggInfo.Text = "10x a cada 20 min" end
        log("auto ovo " .. (EGG.on and "ON" or "OFF"))
    end)

    expBtn.MouseButton1Click:Connect(function()
        EXP.on = not EXP.on
        expBtn.Text = "AUTO SPOOKY I: " .. (EXP.on and "ON" or "OFF")
        expBtn.BackgroundColor3 = EXP.on and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(46, 52, 60)
        EXP.onAt = os.clock()
        EXP.everActive, EXP.wasActive, EXP.fixed = false, false, false
        if not EXP.on then expInfo.Text = "dispara quando o buff acabar" end
        log("auto spooky " .. (EXP.on and "ON" or "OFF"))
    end)

    local diag = Instance.new("TextButton")
    diag.Size = UDim2.new(0.5, -15, 0, 28)
    diag.Position = UDim2.fromOffset(10, 320)
    diag.BackgroundColor3 = Color3.fromRGB(44, 60, 88)
    diag.BorderSizePixel = 0
    diag.Font = Enum.Font.GothamBold
    diag.TextSize = 12
    diag.TextColor3 = Color3.fromRGB(230, 236, 244)
    diag.Text = "DIAG"
    diag.Parent = main
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 8); dc.Parent = diag

    local reb = Instance.new("TextButton")
    reb.Size = UDim2.new(0.5, -15, 0, 28)
    reb.Position = UDim2.fromOffset(180, 320)
    reb.BackgroundColor3 = Color3.fromRGB(46, 52, 60)
    reb.BorderSizePixel = 0
    reb.Font = Enum.Font.GothamBold
    reb.TextSize = 12
    reb.TextColor3 = Color3.fromRGB(230, 236, 244)
    reb.Text = "LISTAR"
    reb.Parent = main
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = reb

    diag.MouseButton1Click:Connect(function()
        local a, s = expBuff()
        log("diag exp=" .. tostring(a) .. " t=" .. tostring(s))
        log("labels: " .. (#expLabels > 0 and table.concat(expLabels, " | ") or "nenhum"))
        local e = expItem()
        log("item exp: " .. tostring(e and e.Name))
        local g = eggItem()
        log("item ovo: " .. tostring(g and g.Name))
    end)

    reb.MouseButton1Click:Connect(function()
        log("itens: " .. #items())
        for _, t in ipairs(items()) do log("· " .. t.Name .. " x" .. tostring(getCount(t))) end
    end)

    logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -20, 0, 60)
    logLabel.Position = UDim2.fromOffset(10, 354)
    logLabel.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
    logLabel.BorderSizePixel = 0
    logLabel.Font = Enum.Font.Code
    logLabel.TextSize = 10
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.TextWrapped = true
    logLabel.TextColor3 = Color3.fromRGB(150, 190, 160)
    logLabel.Text = ""
    logLabel.Parent = main
    local lc = Instance.new("UICorner"); lc.CornerRadius = UDim.new(0, 8); lc.Parent = logLabel

    local tg = Instance.new("ImageButton")
    tg.Size = UDim2.fromOffset(56, 56)
    tg.Position = UDim2.new(1, -72, 1, -72)
    tg.BackgroundColor3 = Color3.fromRGB(40, 120, 70)
    tg.Image = "rbxthumb://type=Asset&id=" .. CONFIG.ICON .. "&w=150&h=150"
    tg.BorderSizePixel = 0
    tg.Visible = false
    tg.Parent = gui
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = tg

    local function setVisible(v) main.Visible = v; tg.Visible = not v end
    hide.MouseButton1Click:Connect(function() setVisible(false) end)
    tg.MouseButton1Click:Connect(function() setVisible(true) end)

    refresh = function()
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") then pcall(function() c:Destroy() end) end
        end
        local list = items()
        for i, t in ipairs(list) do
            pcall(function()
                local row = Instance.new("Frame")
                row.Size = UDim2.new(1, -8, 0, 40)
                row.Position = UDim2.fromOffset(4, (i - 1) * 44 + 4)
                row.BackgroundColor3 = Color3.fromRGB(28, 31, 36)
                row.BorderSizePixel = 0
                row.Parent = scroll
                local rcc = Instance.new("UICorner"); rcc.CornerRadius = UDim.new(0, 6); rcc.Parent = row

                local ic = Instance.new("ImageLabel")
                ic.Size = UDim2.fromOffset(32, 32)
                ic.Position = UDim2.fromOffset(4, 4)
                ic.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
                ic.Image = getIcon(t)
                ic.Parent = row
                local icc = Instance.new("UICorner"); icc.CornerRadius = UDim.new(0, 5); icc.Parent = ic

                local nm = Instance.new("TextLabel")
                nm.Size = UDim2.new(1, -170, 0, 18)
                nm.Position = UDim2.fromOffset(42, 3)
                nm.BackgroundTransparency = 1
                nm.Font = Enum.Font.Gotham
                nm.TextSize = 11
                nm.TextXAlignment = Enum.TextXAlignment.Left
                nm.TextTruncate = Enum.TextTruncate.AtEnd
                nm.TextColor3 = Color3.fromRGB(228, 234, 240)
                nm.Text = t.Name
                nm.Parent = row

                local ct = Instance.new("TextLabel")
                ct.Size = UDim2.new(1, -170, 0, 14)
                ct.Position = UDim2.fromOffset(42, 22)
                ct.BackgroundTransparency = 1
                ct.Font = Enum.Font.Code
                ct.TextSize = 10
                ct.TextXAlignment = Enum.TextXAlignment.Left
                ct.TextColor3 = Color3.fromRGB(130, 190, 150)
                ct.Text = "x" .. tostring(getCount(t) or "?")
                ct.Parent = row

                local bx = 0
                for _, q in ipairs({ 1, 5, 10 }) do
                    local b = Instance.new("TextButton")
                    b.Size = UDim2.fromOffset(32, 26)
                    b.Position = UDim2.new(1, -112 + bx * 36, 0, 7)
                    b.BackgroundColor3 = Color3.fromRGB(40, 110, 66)
                    b.BorderSizePixel = 0
                    b.Font = Enum.Font.GothamBold
                    b.TextSize = 11
                    b.TextColor3 = Color3.fromRGB(240, 245, 240)
                    b.Text = "x" .. q
                    b.Parent = row
                    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b
                    b.MouseButton1Click:Connect(function()
                        local n = fire(t, q)
                        log(t.Name .. " x" .. n)
                    end)
                    bx = bx + 1
                end
            end)
        end
        scroll.CanvasSize = UDim2.fromOffset(0, math.max(#list * 44 + 8, 200))
    end

    refresh()
    log(Event and "v19 pronta." or "consumeBoostEvent AUSENTE")
    local ex = expItem()
    log("spooky: " .. tostring(ex and ex.Name))

    _G.__VEGG = { Destroy = function()
        Running = false
        pcall(function() gui:Destroy() end)
        _G.__VEGG = nil
    end }
end

local ok, err = xpcall(boot, debug.traceback)
if not ok then
    local okh, h = pcall(function() return gethui() end)
    local sg = Instance.new("ScreenGui")
    sg.Name = "VeniceErro"
    sg.Parent = (okh and h) or game:GetService("CoreGui")
    local f = Instance.new("TextLabel")
    f.Size = UDim2.new(1, -40, 0, 180)
    f.Position = UDim2.new(0, 20, 0, 80)
    f.BackgroundColor3 = Color3.fromRGB(30, 20, 20)
    f.BorderSizePixel = 0
    f.Font = Enum.Font.Code
    f.TextSize = 11
    f.TextWrapped = true
    f.TextYAlignment = Enum.TextYAlignment.Top
    f.TextColor3 = Color3.fromRGB(255, 140, 140)
    f.Text = "ERRO:\n" .. tostring(err)
    f.Parent = sg
end
