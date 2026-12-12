--=== Muscle Legends :: Spooky Sync (Venice v5) ===--
if _G.__VNEETOLA then pcall(function() _G.__VNEETOLA:Destroy() end) end
_G.__VNEETOLA = nil

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local NAME = "Spooky XP Elixir I"
local Event = RS:FindFirstChild("rEvents") and RS.rEvents:FindFirstChild("consumeBoostEvent")
local Running = true
local Logs, logLabel, statusLbl, countLbl, main, pill, autoBtn

local Tracker, TrackerName, LastVal, LastAt, Falhas = nil, nil, nil, 0, 0

local function log(m)
    Logs[#Logs + 1] = os.date("%H:%M:%S") .. "  " .. tostring(m)
    while #Logs > 8 do table.remove(Logs, 1) end
    if logLabel then logLabel.Text = table.concat(Logs, "\n") end
    print("[NEETOLA] " .. tostring(m))
end

local function fmt(s)
    s = math.max(0, math.floor(tonumber(s) or 0))
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function folder() return LP:FindFirstChild("consumablesFolder") end

local function item()
    local f = folder()
    if not f then return nil end
    local t = f:FindFirstChild(NAME)
    if t then return t end
    for _, c in ipairs(f:GetChildren()) do
        local l = string.lower(c.Name)
        local isExp = l:find("spooky") or l:find("assustador")
        if isExp and l:match("[%s_]i$") and not l:match("ii$") then return c end
    end
    return nil
end

local function parse(txt)
    if not txt then return nil end
    local a, b = tostring(txt):match("^%s*(%d+):(%d%d)%s*$")
    if a then return tonumber(a) * 60 + tonumber(b) end
    return nil
end

local function roots()
    local out = {}
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then out[#out + 1] = pg end
    local okc, cg = pcall(function() return game:GetService("CoreGui") end)
    if okc and cg then out[#out + 1] = cg end
    return out
end

local function walkAll(class, onHit)
    for _, r in ipairs(roots()) do
        local function walk(o, d)
            if d > 9 then return end
            local ok, kids = pcall(function() return o:GetChildren() end)
            if not ok then return end
            for _, c in ipairs(kids) do
                local is = false
                pcall(function() is = c:IsA(class) end)
                if is then
                    local okv, vis = pcall(function() return c.Visible end)
                    if okv and vis then onHit(c) end
                end
                walk(c, d + 1)
            end
        end
        walk(r, 0)
    end
end

local function resolve(path)
    local cur
    for _, seg in ipairs(string.split(path, ".")) do
        local ok, nxt = pcall(function()
            return cur and cur:FindFirstChild(seg) or game:FindFirstChild(seg)
        end)
        if not ok or not nxt then return nil end
        cur = nxt
    end
    return cur
end

local function timers()
    local out = {}
    walkAll("TextLabel", function(l)
        local ok, raw = pcall(function() return l.Text end)
        if ok then
            local v = parse(raw)
            if v and v <= 900 then
                local okp, p = pcall(function() return l:GetFullName() end)
                if okp then out[#out + 1] = { val = v, path = p, nome = l.Name } end
            end
        end
    end)
    return out
end

local function texId(t)
    if not t then return nil end
    local ok, v = pcall(function() return t.TextureId end)
    if ok and type(v) == "string" then return v:match("(%d+)") end
    return nil
end

local function nearSpooky(path)
    local node = resolve(path)
    if not node then return false end
    local id = texId(item())
    for _ = 1, 5 do
        node = node.Parent
        if not node then break end
        local okp, p = pcall(function() return node:GetFullName() end)
        if okp and (p:lower():find("spook") or p:lower():find("assust")) then return true end
        if id then
            local ok, ds = pcall(function() return node:GetDescendants() end)
            if ok then
                for _, d in ipairs(ds) do
                    if d:IsA("ImageLabel") then
                        local oki, im = pcall(function() return d.Image end)
                        if oki and type(im) == "string" and im:find(id, 1, true) then return true end
                    end
                end
            end
        end
    end
    return false
end

local function spookyIcon()
    local id = texId(item())
    local hit
    if id then
        walkAll("ImageLabel", function(im)
            if hit then return end
            local ok, img = pcall(function() return im.Image end)
            if ok and type(img) == "string" and img:find(id, 1, true) then
                local okp, p = pcall(function() return im:GetFullName() end)
                if okp and not p:lower():find("itemsnewmenu") then hit = im end
            end
        end)
    end
    return hit
end

local function countOf()
    local it = item()
    if not it then return nil end
    local n
    walkAll("TextLabel", function(l)
        if n then return end
        local okp, p = pcall(function() return l:GetFullName() end)
        if okp and (p:lower():find("spooky") or p:lower():find("assust")) then
            local okt, tx = pcall(function() return l.Text end)
            if okt then
                local v = tonumber(tostring(tx):match("x?%s*(%d+)"))
                if v then n = v end
            end
        end
    end)
    return n
end

local function fire(n)
    local it = item()
    if not it then log("sem elixir I"); return false end
    if not Event then log("remote ausente"); return false end
    local ok = pcall(function() Event:FireServer(it, n or 1) end)
    task.wait(0.6)
    return ok
end

local function adotar(t)
    Tracker, TrackerName = t.path, t.nome
    LastVal, LastAt, Falhas = t.val, os.clock(), 0
    log("timer adotado: " .. fmt(t.val))
end

local function rebind()
    if not LastVal then return false end
    for _, t in ipairs(timers()) do
        if t.nome == TrackerName and math.abs(t.val - LastVal) <= 4 then
            adotar(t)
            return true
        end
    end
    return false
end

local function decreasing()
    local first = {}
    for _, t in ipairs(timers()) do first[t.path] = t.val end
    task.wait(2)
    local out = {}
    for _, t in ipairs(timers()) do
        local prev = first[t.path]
        if prev and t.val < prev and (prev - t.val) <= 4 then out[#out + 1] = t end
    end
    return out
end

local function locate()
    Tracker, TrackerName, LastVal, Falhas = nil, nil, nil, 0
    if not fire(1) then return false end
    for _ = 1, 5 do
        local dec = decreasing()
        for _, t in ipairs(dec) do
            if nearSpooky(t.path) then adotar(t); return true end
        end
        if #dec == 1 then adotar(dec[1]); return true end
        local todos = timers()
        if #todos == 1 then adotar(todos[1]); return true end
    end
    log("nao localizei o timer")
    return false
end

local S = { on = false, lastFire = 0, semBuff = 0 }

task.spawn(function()
    while Running do
        task.wait(1)
        if S.on then
            local now = os.clock()
            local t, estimando = nil, false

            if Tracker then
                local obj = resolve(Tracker)
                local v = obj and parse(obj.Text)
                if v then
                    LastVal, LastAt, Falhas = v, now, 0
                    t = v
                else
                    Falhas += 1
                    if rebind() then
                        t = LastVal
                    elseif Falhas <= 8 and LastVal then
                        t = math.max(0, LastVal - (now - LastAt))
                        estimando = true
                    else
                        log("timer perdido")
                        Tracker = nil
                    end
                end
            end

            if not t and not Tracker then
                local icon = spookyIcon()
                local lista = timers()
                if icon or #lista > 0 then
                    S.semBuff = 0
                    if #lista > 0 then
                        statusLbl.Text = "?" .. fmt(lista[1].val)
                        statusLbl.TextColor3 = Color3.fromRGB(200, 190, 120)
                    else
                        statusLbl.Text = "buff ativo"
                        statusLbl.TextColor3 = Color3.fromRGB(200, 190, 120)
                    end
                    if (now - S.lastFire) > 18 then
                        S.lastFire = now
                        log("relocalizando")
                        task.spawn(locate)
                    end
                else
                    S.semBuff += 1
                    statusLbl.Text = "sem buff (" .. S.semBuff .. ")"
                    statusLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
                    if S.semBuff >= 3 and (now - S.lastFire) > 25 then
                        S.lastFire = now
                        S.semBuff = 0
                        log("consumido (buff ausente)")
                        task.spawn(locate)
                    end
                end
            end

            if t then
                S.semBuff = 0
                local cor
                if estimando then
                    statusLbl.Text = "~" .. fmt(t)
                    cor = Color3.fromRGB(230, 140, 90)
                else
                    statusLbl.Text = fmt(t)
                    cor = t <= 20 and Color3.fromRGB(255, 170, 90) or Color3.fromRGB(120, 220, 150)
                end
                statusLbl.TextColor3 = cor

                if pill.Visible then
                    pill.Text = fmt(t)
                    pill.BackgroundColor3 = cor
                end

                if t <= 1 and (now - S.lastFire) > 15 then
                    S.lastFire = now
                    log("consumido no fim")
                    Tracker, LastVal = nil, nil
                    task.spawn(locate)
                end
            end
        end
    end
end)

task.spawn(function()
    while Running do
        task.wait(1)
        local c = countOf()
        countLbl.Text = "elixir I: x" .. (c and tostring(c) or "?")
    end
end)

local function boot()
    Logs = {}
    local okh, h = pcall(function() return gethui() end)
    local gui = Instance.new("ScreenGui")
    gui.Name = "VeniceSpooky"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = (okh and h) or game:GetService("CoreGui")

    pill = Instance.new("TextButton")
    pill.Size = UDim2.fromOffset(64, 28)
    pill.Position = UDim2.new(0, 12, 0, 100)
    pill.BackgroundColor3 = Color3.fromRGB(58, 130, 86)
    pill.BorderSizePixel = 0
    pill.Font = Enum.Font.Code
    pill.TextSize = 13
    pill.TextColor3 = Color3.fromRGB(240, 255, 245)
    pill.Text = "NEETOLA"
    pill.Visible = false
    pill.Parent = gui
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(1, 0); pc.Parent = pill

    main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(280, 250)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.BackgroundColor3 = Color3.fromRGB(22, 20, 26)
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = gui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 12); mc.Parent = main
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(58, 48, 70); ms.Parent = main

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 40)
    head.BackgroundColor3 = Color3.fromRGB(32, 27, 38)
    head.BorderSizePixel = 0
    head.Active = true
    head.Parent = main
    local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(0, 12); hc.Parent = head

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 1, 0)
    title.Position = UDim2.fromOffset(12, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(230, 226, 240)
    title.Text = "⠿  Venice/neetola · Spooky v5"
    title.Parent = head

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(30, 30)
    close.Position = UDim2.new(1, -34, 0, 5)
    close.BackgroundColor3 = Color3.fromRGB(74, 40, 46)
    close.BorderSizePixel = 0
    close.Font = Enum.Font.GothamBold
    close.TextSize = 14
    close.TextColor3 = Color3.fromRGB(255, 220, 220)
    close.Text = "✕"
    close.Parent = head
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = close

    local dragging, dragStart, startPos, alvoDrag, arrastou = false, nil, nil, nil, false
    local function startDrag(input, frame)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, alvoDrag, arrastou = true, frame, false
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
    head.InputBegan:Connect(function(i) startDrag(i, main) end)
    main.InputBegan:Connect(function(i) startDrag(i, main) end)
    pill.InputBegan:Connect(function(i) startDrag(i, pill) end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = input.Position - dragStart
        if math.abs(d.X) + math.abs(d.Y) > 6 then arrastou = true end
        local f = alvoDrag or main
        f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)

    statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(1, -20, 0, 38)
    statusLbl.Position = UDim2.fromOffset(10, 46)
    statusLbl.BackgroundColor3 = Color3.fromRGB(16, 15, 19)
    statusLbl.BorderSizePixel = 0
    statusLbl.Font = Enum.Font.Code
    statusLbl.TextSize = 24
    statusLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
    statusLbl.Text = "--:--"
    statusLbl.Parent = main
    local scc = Instance.new("UICorner"); scc.CornerRadius = UDim.new(0, 8); scc.Parent = statusLbl

    countLbl = Instance.new("TextLabel")
    countLbl.Size = UDim2.new(1, -20, 0, 14)
    countLbl.Position = UDim2.fromOffset(10, 88)
    countLbl.BackgroundTransparency = 1
    countLbl.Font = Enum.Font.Gotham
    countLbl.TextSize = 11
    countLbl.TextXAlignment = Enum.TextXAlignment.Left
    countLbl.TextColor3 = Color3.fromRGB(140, 135, 150)
    countLbl.Text = "elixir I: x?"
    countLbl.Parent = main

    local function btn(x, w, txt, col)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(w, -12, 0, 34)
        b.Position = UDim2.fromOffset(x, 106)
        b.BackgroundColor3 = col
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextColor3 = Color3.fromRGB(240, 236, 245)
        b.Text = txt
        b.Parent = main
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b
        return b
    end

    autoBtn = btn(10, 0.36, "AUTO: OFF", Color3.fromRGB(46, 42, 54))
    local manual = btn(104, 0.30, "USAR 1", Color3.fromRGB(72, 48, 110))
    local scanBtn = btn(196, 0.30, "VARRER", Color3.fromRGB(44, 60, 88))

    autoBtn.MouseButton1Click:Connect(function()
        S.on = not S.on
        autoBtn.Text = "AUTO: " .. (S.on and "ON" or "OFF")
        autoBtn.BackgroundColor3 = S.on and Color3.fromRGB(58, 130, 86) or Color3.fromRGB(46, 42, 54)
        S.lastFire, S.semBuff = 0, 0
        log("auto " .. (S.on and "ON" or "OFF"))
        if S.on and not Tracker then task.spawn(locate) end
    end)

    manual.MouseButton1Click:Connect(function()
        S.lastFire = os.clock()
        log("manual 1")
        task.spawn(locate)
    end)

    scanBtn.MouseButton1Click:Connect(function()
        log("tracker: " .. tostring(Tracker))
        for _, t in ipairs(timers()) do
            log("t " .. t.val .. " " .. (nearSpooky(t.path) and "SPOOKY " or "") .. t.path)
        end
        local dec = decreasing()
        log("caindo: " .. #dec)
    end)

    -- recolher sem parar
    close.MouseButton1Click:Connect(function()
        main.Visible = false
        pill.Visible = true
        log("recolhido")
    end)

    local downAt = 0
    pill.MouseButton1Down:Connect(function() downAt = os.clock() end)
    pill.MouseButton1Click:Connect(function()
        if arrastou then arrastou = false; return end
        if os.clock() - downAt >= 0.8 then
            _G.__VNEETOLA.Destroy()
            return
        end
        main.Visible = true
        pill.Visible = false
        log("reaberto")
    end)

    logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -20, 0, 96)
    logLabel.Position = UDim2.fromOffset(10, 146)
    logLabel.BackgroundColor3 = Color3.fromRGB(16, 15, 19)
    logLabel.BorderSizePixel = 0
    logLabel.Font = Enum.Font.Code
    logLabel.TextSize = 10
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.TextWrapped = true
    logLabel.TextColor3 = Color3.fromRGB(160, 140, 200)
    logLabel.Text = ""
    logLabel.Parent = main
    local lc = Instance.new("UICorner"); lc.CornerRadius = UDim.new(0, 8); lc.Parent = logLabel

    log(Event and "v5 pronta." or "remote ausente")
    log("item: " .. tostring(item() and item().Name))

    _G.__VNEETOLA = { Destroy = function()
        Running = false
        pcall(function() gui:Destroy() end)
        _G.__VNEETOLA = nil
    end }
end

local ok, err = xpcall(boot, debug.traceback)
if not ok then
    local okh, h = pcall(function() return gethui() end)
    local sg = Instance.new("ScreenGui")
    sg.Name = "VeniceErro"
    sg.Parent = (okh and h) or game:GetService("CoreGui")
    local f = Instance.new("TextLabel")
    f.Size = UDim2.new(1, -40, 0, 160)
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
