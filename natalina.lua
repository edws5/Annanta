--=== Muscle Legends :: Painel Annanta (v505) ===--
if _G.__VXMAS then pcall(function() _G.__VXMAS:Destroy() end) end
_G.__VXMAS = nil

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local ICON = 112737554168952
local RED = Color3.fromRGB(198, 58, 50)
local GREEN = Color3.fromRGB(52, 120, 72)
local ROWC = Color3.fromRGB(30, 30, 37)
local TXT = Color3.fromRGB(226, 226, 234)

local R = RS:FindFirstChild("rEvents")
local Event = R and R:FindFirstChild("christmasPassRemote")
local sellPetEvent = R and R:FindFirstChild("sellPetEvent")
local sellPowerUpEvent = R and R:FindFirstChild("sellPowerUpEvent")

local Running = true
local Logs, logLabel, statusLbl, prestLbl, sellLbl
local sel = { pet = {}, aura = {} }
local countLbls, listFrames, navBtns, pages = {}, {}, {}, {}
local V = { on = false, sold = {}, count = 0 }
local A = { on = false, same = 0, done = 0 }

local COUNT_KEYS = { "amount", "count", "quantity", "stack", "qtd", "owned", "total" }

local function log(m)
    Logs[#Logs + 1] = os.date("%H:%M:%S") .. "  " .. tostring(m)
    while #Logs > 8 do table.remove(Logs, 1) end
    if logLabel then logLabel.Text = table.concat(Logs, "\n") end
    print("[VN] " .. tostring(m))
end

local function invoke(cmd)
    if not Event then log("remote ausente"); return false end
    local ok = pcall(function() Event:InvokeServer(cmd, nil, nil) end)
    if not ok then log("falha em " .. cmd) end
    return ok
end

--================ DADOS ================
local function countOf(o)
    local ok, v = pcall(function()
        for _, k in ipairs(COUNT_KEYS) do
            for ak, av in pairs(o:GetAttributes()) do
                if string.lower(ak) == k and type(av) == "number" then return av end
            end
        end
        for _, c in ipairs(o:GetChildren()) do
            if c:IsA("ValueBase") then
                local ln = string.lower(c.Name)
                for _, k in ipairs(COUNT_KEYS) do
                    if ln:find(k, 1, true) then return tonumber(c.Value) end
                end
            end
        end
        return nil
    end)
    if ok and v and v > 0 then return v end
    return 1
end

local function iconOf(o)
    for _, k in ipairs({ "TextureId", "Icon", "Image", "Texture" }) do
        local ok, v = pcall(function() return o:GetAttribute(k) end)
        if ok and type(v) == "string" and v ~= "" then
            local n = v:match("(%d+)")
            if n then return "rbxthumb://type=Asset&id=" .. n .. "&w=150&h=150" end
        end
    end
    return ""
end

local function isEquipped(o)
    local ep = LP:FindFirstChild("equippedPets")
    if ep then
        for _, v in ipairs(ep:GetChildren()) do
            if v:IsA("ObjectValue") then
                local ok, val = pcall(function() return v.Value end)
                if ok and val == o then return true end
            end
        end
    end
    for _, n in ipairs({ "equippedPowerUp", "equippedPowerUp2" }) do
        local v = LP:FindFirstChild(n)
        if v and v:IsA("ObjectValue") then
            local ok, val = pcall(function() return v.Value end)
            if ok and val == o then return true end
        end
    end
    return false
end

local function rootOf(kind)
    return LP:FindFirstChild(kind == "pet" and "petsFolder" or "powerUpsFolder")
end

local function rawList(kind)
    local root = rootOf(kind)
    local out = {}
    if not root then return out end
    for _, c in ipairs(root:GetChildren()) do
        if not c:IsA("Folder") then
            if c.Name ~= "" and c.Name ~= "0" then out[#out + 1] = c end
        elseif #c:GetChildren() > 0 then
            for _, g in ipairs(c:GetChildren()) do
                if g.Name ~= "" and g.Name ~= "0" then out[#out + 1] = g end
            end
        end
    end
    return out
end

local function collect(kind)
    local map, order = {}, {}
    for _, o in ipairs(rawList(kind)) do
        local n = o.Name
        if not map[n] then
            map[n] = { name = n, count = 0, img = iconOf(o) }
            order[#order + 1] = n
        end
        map[n].count = map[n].count + countOf(o)
    end
    local out = {}
    for _, n in ipairs(order) do out[#out + 1] = map[n] end
    table.sort(out, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    return out
end

--================ ASSINATURA ================
local function sig()
    local parts, list = {}, {}
    local ok, attrs = pcall(function() return LP:GetAttributes() end)
    if ok and type(attrs) == "table" then
        for k, v in pairs(attrs) do
            if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
                list[#list + 1] = k .. "=" .. tostring(v)
            end
        end
    end
    table.sort(list)
    parts[#parts + 1] = table.concat(list, ",")
    for _, name in ipairs({ "christmasPass", "ChristmasPass", "passData", "ChristmasPassData" }) do
        local f = LP:FindFirstChild(name) or RS:FindFirstChild(name)
        if f then
            local okc, kids = pcall(function() return f:GetChildren() end)
            if okc then
                local vals = {}
                for _, c in ipairs(kids) do
                    local okv, v = pcall(function() return c.Value end)
                    vals[#vals + 1] = c.Name .. ":" .. tostring(okv and v or "?")
                end
                table.sort(vals)
                parts[#parts + 1] = table.concat(vals, ";")
            end
        end
    end
    return table.concat(parts, "|")
end

--================ LOOP PASSE ================
task.spawn(function()
    while Running do
        task.wait(2)
        if A.on then
            local before = sig()
            invoke("ClaimAll")
            task.wait(1.2)
            if sig() ~= before then
                A.same = 0
                statusLbl.Text = "Status: coletando recompensas..."
                statusLbl.TextColor3 = Color3.fromRGB(120, 200, 140)
            else
                A.same = A.same + 1
                statusLbl.Text = "Status: sem novidade " .. A.same .. "/3"
                statusLbl.TextColor3 = Color3.fromRGB(210, 180, 100)
                if A.same >= 3 then
                    statusLbl.Text = "Status: prestigiando..."
                    statusLbl.TextColor3 = Color3.fromRGB(200, 140, 220)
                    invoke("Prestige")
                    A.done = A.done + 1
                    A.same = 0
                    if prestLbl then prestLbl.Text = "Prestígios na sessão: " .. A.done end
                    log("prestígio " .. A.done)
                    task.wait(6)
                end
            end
        end
    end
end)

--================ LOOP VENDA ================
task.spawn(function()
    while Running do
        task.wait(2)
        if V.on then
            for _, kind in ipairs({ "pet", "aura" }) do
                for _, o in ipairs(rawList(kind)) do
                    if sel[kind][o.Name] then
                        if not isEquipped(o) then
                            local ok, id = pcall(function() return o:GetDebugId() end)
                            id = ok and tostring(id) or o.Name
                            local last = V.sold[id]
                            if not last or (os.clock() - last) > 8 then
                                if kind == "pet" then
                                    pcall(function() sellPetEvent:FireServer("sellPet", o) end)
                                else
                                    pcall(function() sellPowerUpEvent:FireServer("sellPowerUp", o) end)
                                end
                                V.sold[id] = os.clock()
                                V.count = V.count + 1
                                if sellLbl then sellLbl.Text = "Vendidos na sessão: " .. V.count end
                                log((kind == "pet" and "pet " or "aura ") .. o.Name)
                                task.wait(0.3)
                            end
                        end
                    end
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
    gui.Name = "VenicePanel"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = parentGui

    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(900, 540)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.BackgroundColor3 = Color3.fromRGB(21, 21, 25)
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = gui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 12); mc.Parent = main
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(52, 52, 62); ms.Parent = main

    local us = Instance.new("UIScale"); us.Parent = main
    local cam = workspace.CurrentCamera
    local function fit()
        local vp = (cam and cam.ViewportSize) or Vector2.new(900, 420)
        us.Scale = math.clamp(math.min((vp.X - 20) / 900, (vp.Y - 20) / 540), 0.3, 1)
    end
    fit()
    if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

    --=========== CABEÇALHO ===========
    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 54)
    head.BackgroundColor3 = Color3.fromRGB(17, 17, 20)
    head.BorderSizePixel = 0
    head.Active = true
    head.Parent = main
    local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(0, 12); hc.Parent = head

    local logo = Instance.new("Frame")
    logo.Size = UDim2.fromOffset(30, 30)
    logo.Position = UDim2.fromOffset(16, 12)
    logo.BackgroundColor3 = RED
    logo.BorderSizePixel = 0
    logo.Parent = head
    local lg = Instance.new("UICorner"); lg.CornerRadius = UDim.new(1, 0); lg.Parent = logo
    local lgt = Instance.new("TextLabel")
    lgt.Size = UDim2.fromScale(1, 1)
    lgt.BackgroundTransparency = 1
    lgt.Font = Enum.Font.GothamBold
    lgt.TextSize = 14
    lgt.TextColor3 = Color3.fromRGB(255, 245, 245)
    lgt.Text = "V"
    lgt.Parent = logo

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0, 260, 0, 20)
    title.Position = UDim2.fromOffset(56, 10)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(240, 240, 245)
    title.Text = "VENICE"
    title.Parent = head

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(0, 300, 0, 16)
    sub.Position = UDim2.fromOffset(56, 29)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 11
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.TextColor3 = Color3.fromRGB(150, 150, 160)
    sub.Text = "GRÁTIS  /  PAINEL DE CONTROLE"
    sub.Parent = head

    local online = Instance.new("TextLabel")
    online.Size = UDim2.fromOffset(90, 20)
    online.Position = UDim2.new(1, -170, 0, 17)
    online.BackgroundTransparency = 1
    online.Font = Enum.Font.GothamBold
    online.TextSize = 12
    online.TextXAlignment = Enum.TextXAlignment.Right
    online.TextColor3 = Color3.fromRGB(230, 90, 80)
    online.Text = "● ONLINE"
    online.Parent = head

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.fromOffset(30, 26)
    minBtn.Position = UDim2.new(1, -46, 0, 14)
    minBtn.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
    minBtn.BorderSizePixel = 0
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.TextColor3 = Color3.fromRGB(220, 220, 226)
    minBtn.Text = "—"
    minBtn.Parent = head
    local mbc = Instance.new("UICorner"); mbc.CornerRadius = UDim.new(0, 6); mbc.Parent = minBtn

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.Position = UDim2.fromOffset(0, 54)
    divider.BackgroundColor3 = Color3.fromRGB(44, 44, 52)
    divider.BorderSizePixel = 0
    divider.Parent = main

    local dragging, dragStart, startPos = false, nil, nil
    local function startDrag(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                local vp = (cam and cam.ViewportSize) or Vector2.new(900, 420)
                local p = main.Position
                main.Position = UDim2.new(0.5,
                    math.clamp(p.X.Offset, -vp.X / 2 + 80, vp.X / 2 - 80), 0.5,
                    math.clamp(p.Y.Offset, -vp.Y / 2 + 40, vp.Y / 2 - 40))
            end
        end)
    end
    head.InputBegan:Connect(startDrag)
    main.InputBegan:Connect(startDrag)

    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = input.Position - dragStart
        local s = us.Scale > 0 and us.Scale or 1
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X / s,
            startPos.Y.Scale, startPos.Y.Offset + d.Y / s)
    end)

    --=========== MENU LATERAL ===========
    local side = Instance.new("Frame")
    side.Size = UDim2.new(0, 190, 1, -56)
    side.Position = UDim2.fromOffset(0, 56)
    side.BackgroundColor3 = Color3.fromRGB(17, 17, 20)
    side.BorderSizePixel = 0
    side.Parent = main

    local navLabel = Instance.new("TextLabel")
    navLabel.Size = UDim2.new(1, -24, 0, 18)
    navLabel.Position = UDim2.fromOffset(16, 12)
    navLabel.BackgroundTransparency = 1
    navLabel.Font = Enum.Font.GothamBold
    navLabel.TextSize = 11
    navLabel.TextXAlignment = Enum.TextXAlignment.Left
    navLabel.TextColor3 = Color3.fromRGB(130, 130, 140)
    navLabel.Text = "NAVEGAÇÃO"
    navLabel.Parent = side

    local pt = Instance.new("TextLabel")
    pt.Size = UDim2.fromOffset(24, 16)
    pt.Position = UDim2.new(1, -40, 0, 13)
    pt.BackgroundColor3 = Color3.fromRGB(44, 44, 52)
    pt.BorderSizePixel = 0
    pt.Font = Enum.Font.GothamBold
    pt.TextSize = 10
    pt.TextColor3 = Color3.fromRGB(200, 200, 210)
    pt.Text = "PT"
    pt.Parent = side
    local ptc = Instance.new("UICorner"); ptc.CornerRadius = UDim.new(0, 4); ptc.Parent = pt

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -202, 1, -70)
    content.Position = UDim2.fromOffset(196, 64)
    content.BackgroundTransparency = 1
    content.Parent = main

    local function newPage(id)
        local p = Instance.new("Frame")
        p.Size = UDim2.fromScale(1, 1)
        p.BackgroundTransparency = 1
        p.Visible = false
        p.Parent = content
        pages[id] = p
        return p
    end

    local function section(parent, y, text)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 20)
        l.Position = UDim2.fromOffset(0, y)
        l.BackgroundTransparency = 1
        l.Font = Enum.Font.GothamBold
        l.TextSize = 13
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextColor3 = Color3.fromRGB(232, 88, 78)
        l.Text = text
        l.Parent = parent
        return l
    end

    local function row(parent, y, h, text, col, size, x, w)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(w or 1, x and -8 or 0, 0, h or 34)
        b.Position = UDim2.fromOffset(x or 0, y)
        b.BackgroundColor3 = col or ROWC
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = size or 13
        b.TextColor3 = TXT
        b.Text = text
        b.Parent = parent
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = b
        return b
    end

    local function switch(id)
        for k, p in pairs(pages) do p.Visible = (k == id) end
        for k, b in pairs(navBtns) do
            b.BackgroundColor3 = k == id and Color3.fromRGB(30, 30, 37) or Color3.fromRGB(17, 17, 20)
            b.TextColor3 = k == id and Color3.fromRGB(245, 245, 250) or Color3.fromRGB(190, 190, 200)
        end
    end

    local function navItem(id, y, label)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -16, 0, 32)
        b.Position = UDim2.fromOffset(8, y)
        b.BackgroundColor3 = Color3.fromRGB(17, 17, 20)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextColor3 = Color3.fromRGB(190, 190, 200)
        b.Text = "   " .. label
        b.Parent = side
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = b
        navBtns[id] = b
        b.MouseButton1Click:Connect(function() switch(id) end)
        return b
    end

    navItem("inicio", 38, "INÍCIO")
    navItem("pets", 74, "PETS")
    navItem("auras", 110, "AURAS")
    navItem("natal", 146, "PASSE DE NATAL")

    --=========== PÁGINA INÍCIO ===========
    local pInicio = newPage("inicio")
    section(pInicio, 0, "Status:")
    statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(1, 0, 0, 34)
    statusLbl.Position = UDim2.fromOffset(0, 24)
    statusLbl.BackgroundColor3 = ROWC
    statusLbl.BorderSizePixel = 0
    statusLbl.Font = Enum.Font.Gotham
    statusLbl.TextSize = 13
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.TextColor3 = Color3.fromRGB(200, 200, 210)
    statusLbl.Text = "  Status: aguardando seleção de pets e/ou auras."
    statusLbl.Parent = pInicio
    local stc = Instance.new("UICorner"); stc.CornerRadius = UDim.new(0, 6); stc.Parent = statusLbl

    section(pInicio, 70, "Sessão:")
    sellLbl = row(pInicio, 94, 32, "Vendidos na sessão: 0", ROWC, 13)
    prestLbl = row(pInicio, 132, 32, "Prestígios na sessão: 0", ROWC, 13)

    section(pInicio, 174, "Log:")
    logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, 0, 0, 210)
    logLabel.Position = UDim2.fromOffset(0, 198)
    logLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    logLabel.BorderSizePixel = 0
    logLabel.Font = Enum.Font.Code
    logLabel.TextSize = 11
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.TextWrapped = true
    logLabel.TextColor3 = Color3.fromRGB(150, 195, 162)
    logLabel.Text = ""
    logLabel.Parent = pInicio
    local lgc = Instance.new("UICorner"); lgc.CornerRadius = UDim.new(0, 6); lgc.Parent = logLabel

    --=========== PÁGINAS PETS / AURAS ===========
    local autoBtns = {}

    local function buildSellPage(kind)
        local p = newPage(kind == "pet" and "pets" or "auras")
        section(p, 0, kind == "pet" and "Venda automática de pets:" or "Venda automática de auras:")
        local cl = row(p, 24, 30, "Selecionar " .. (kind == "pet" and "pets" or "auras") .. " para vender: 0", ROWC, 13)
        countLbls[kind] = cl

        local tAll = row(p, 60, 30, "TUDO", Color3.fromRGB(42, 42, 50), 12, 0, 0.5)
        local tNone = row(p, 60, 30, "NADA", Color3.fromRGB(42, 42, 50), 12, 268, 0.5)

        local lf = Instance.new("ScrollingFrame")
        lf.Size = UDim2.new(1, 0, 0, 296)
        lf.Position = UDim2.fromOffset(0, 96)
        lf.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
        lf.BorderSizePixel = 0
        lf.ScrollBarThickness = 6
        lf.CanvasSize = UDim2.new()
        lf.Parent = p
        local lfc = Instance.new("UICorner"); lfc.CornerRadius = UDim.new(0, 8); lfc.Parent = lf
        local lfl = Instance.new("UIListLayout"); lfl.Padding = UDim.new(0, 5); lfl.Parent = lf
        listFrames[kind] = lf

        local ab = row(p, 400, 34, "AUTO VENDER: OFF", RED, 13)
        autoBtns[kind] = ab
        ab.MouseButton1Click:Connect(function()
            V.on = not V.on
            for _, b in pairs(autoBtns) do
                b.Text = "AUTO VENDER: " .. (V.on and "ON" or "OFF")
                b.BackgroundColor3 = V.on and GREEN or RED
            end
            statusLbl.Text = V.on and "  Status: vendendo itens marcados." or "  Status: venda parada."
            log("venda " .. (V.on and "ON" or "OFF"))
        end)

        tAll.MouseButton1Click:Connect(function()
            for _, e in ipairs(collect(kind)) do sel[kind][e.name] = true end
            countLbls[kind].Text = "Selecionar itens para vender: " .. #collect(kind)
            buildRows(kind)
            log("tudo marcado")
        end)

        tNone.MouseButton1Click:Connect(function()
            sel[kind] = {}
            countLbls[kind].Text = "Selecionar itens para vender: 0"
            buildRows(kind)
            log("nada marcado")
        end)
        return p
    end

    --=========== PÁGINA PASSE ===========
    local pNatal = newPage("natal")
    section(pNatal, 0, "Passe de Natal:")
    local claimBtn = row(pNatal, 24, 34, "Coletar recompensas (ClaimAll)", ROWC, 13)
    local prestBtn = row(pNatal, 64, 34, "Prestígio", ROWC, 13)
    local autoClaim = row(pNatal, 104, 34, "AUTO COLETAR + PRESTÍGIO: OFF", RED, 13)

    claimBtn.MouseButton1Click:Connect(function() invoke("ClaimAll"); log("claim manual") end)
    prestBtn.MouseButton1Click:Connect(function()
        invoke("Prestige")
        A.done = A.done + 1
        prestLbl.Text = "Prestígios na sessão: " .. A.done
        log("prestígio manual")
    end)
    autoClaim.MouseButton1Click:Connect(function()
        A.on = not A.on
        autoClaim.Text = "AUTO COLETAR + PRESTÍGIO: " .. (A.on and "ON" or "OFF")
        autoClaim.BackgroundColor3 = A.on and GREEN or RED
        A.same = 0
        log("auto passe " .. (A.on and "ON" or "OFF"))
    end)

    section(pNatal, 152, "Como funciona:")
    local help = Instance.new("TextLabel")
    help.Size = UDim2.new(1, 0, 0, 90)
    help.Position = UDim2.fromOffset(0, 176)
    help.BackgroundColor3 = ROWC
    help.BorderSizePixel = 0
    help.Font = Enum.Font.Gotham
    help.TextSize = 12
    help.TextXAlignment = Enum.TextXAlignment.Left
    help.TextYAlignment = Enum.TextYAlignment.Top
    help.TextWrapped = true
    help.TextColor3 = Color3.fromRGB(190, 190, 200)
    help.Text = "  Coleta tudo repetidamente. Quando três tentativas seguidas não mudarem nada, entende que a lista acabou, dispara o Prestígio e recomeça depois de 6 segundos."
    help.Parent = pNatal
    local hc2 = Instance.new("UICorner"); hc2.CornerRadius = UDim.new(0, 6); hc2.Parent = help

    --=========== LISTAS ===========
    function buildRows(kind)
        local lf = listFrames[kind]
        if not lf then return end
        for _, c in ipairs(lf:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then pcall(function() c:Destroy() end) end
        end
        local list = collect(kind)
        if #list == 0 then
            local empty = Instance.new("TextLabel")
            empty.Size = UDim2.new(1, -10, 0, 30)
            empty.Position = UDim2.fromOffset(8, 8)
            empty.BackgroundTransparency = 1
            empty.Font = Enum.Font.Gotham
            empty.TextSize = 12
            empty.TextColor3 = Color3.fromRGB(125, 130, 140)
            empty.Text = kind == "pet" and "nenhum pet encontrado" or "nenhuma aura encontrada"
            empty.Parent = lf
        end
        for i, entry in ipairs(list) do
            pcall(function()
                local r = Instance.new("TextButton")
                r.Size = UDim2.new(1, -10, 0, 42)
                r.Position = UDim2.fromOffset(5, (i - 1) * 47 + 5)
                r.BackgroundColor3 = ROWC
                r.BorderSizePixel = 0
                r.Text = ""
                r.AutoButtonColor = false
                r.Parent = lf
                local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = r

                local ic = Instance.new("ImageLabel")
                ic.Size = UDim2.fromOffset(30, 30)
                ic.Position = UDim2.fromOffset(8, 6)
                ic.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
                ic.Image = entry.img or ""
                ic.Parent = r
                local icc = Instance.new("UICorner"); icc.CornerRadius = UDim.new(0, 5); icc.Parent = ic

                local nm = Instance.new("TextLabel")
                nm.Size = UDim2.new(1, -130, 1, 0)
                nm.Position = UDim2.fromOffset(46, 0)
                nm.BackgroundTransparency = 1
                nm.Font = Enum.Font.GothamBold
                nm.TextSize = 13
                nm.TextXAlignment = Enum.TextXAlignment.Left
                nm.TextTruncate = Enum.TextTruncate.AtEnd
                nm.TextColor3 = Color3.fromRGB(224, 224, 232)
                nm.Text = entry.name
                nm.Parent = r

                local ct = Instance.new("TextLabel")
                ct.Size = UDim2.fromOffset(64, 1)
                ct.Position = UDim2.new(1, -72, 0, 0)
                ct.BackgroundTransparency = 1
                ct.Font = Enum.Font.GothamBold
                ct.TextSize = 14
                ct.TextXAlignment = Enum.TextXAlignment.Right
                ct.TextColor3 = Color3.fromRGB(140, 200, 155)
                ct.Text = "x" .. entry.count
                ct.Parent = r

                local function paint()
                    local on = sel[kind][entry.name]
                    r.BackgroundColor3 = on and Color3.fromRGB(38, 88, 54) or ROWC
                    nm.TextColor3 = on and Color3.fromRGB(240, 255, 244) or Color3.fromRGB(224, 224, 232)
                end
                paint()

                r.MouseButton1Click:Connect(function()
                    sel[kind][entry.name] = (not sel[kind][entry.name]) or nil
                    paint()
                    local n = 0
                    for _ in pairs(sel[kind]) do n = n + 1 end
                    if countLbls[kind] then
                        countLbls[kind].Text = "Selecionar " .. (kind == "pet" and "pets" or "auras")
                            .. " para vender: " .. n
                    end
                end)
            end)
        end
        lf.CanvasSize = UDim2.fromOffset(0, math.max(#list * 47 + 10, 296))
    end

    buildSellPage("pet")
    buildSellPage("aura")

    local tg = Instance.new("ImageButton")
    tg.Size = UDim2.fromOffset(56, 56)
    tg.Position = UDim2.new(1, -72, 1, -72)
    tg.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    tg.Image = "rbxthumb://type=Asset&id=" .. ICON .. "&w=150&h=150"
    tg.BorderSizePixel = 0
    tg.Visible = false
    tg.Parent = gui
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(1, 0); tgc.Parent = tg
    local tgs = Instance.new("UIStroke"); tgs.Color = Color3.fromRGB(200, 70, 62); tgs.Parent = tg

    local function setVisible(v) main.Visible = v; tg.Visible = not v end
    minBtn.MouseButton1Click:Connect(function() setVisible(false) end)
    tg.MouseButton1Click:Connect(function() setVisible(true) end)

    task.spawn(function()
        while Running do
            task.wait(5)
            if main.Visible then
                pcall(buildRows, "pet")
                pcall(buildRows, "aura")
            end
        end
    end)

    switch("inicio")
    buildRows("pet")
    buildRows("aura")
    log(Event and "painel pronto." or "christmasPassRemote ausente")

    _G.__VXMAS = { Destroy = function()
        Running = false
        pcall(function() gui:Destroy() end)
        _G.__VXMAS = nil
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
