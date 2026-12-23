--=== Muscle Legends :: Christmas Pass (Venice v5) ===--
if _G.__VXMAS then pcall(function() _G.__VXMAS:Destroy() end) end
_G.__VXMAS = nil

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local LP = Players.LocalPlayer

local ICON = 112737554168952
local R = RS:FindFirstChild("rEvents")
local Event = R and R:FindFirstChild("christmasPassRemote")
local sellPetEvent = R and R:FindFirstChild("sellPetEvent")
local sellPowerUpEvent = R and R:FindFirstChild("sellPowerUpEvent")

local Running = true
local Logs, logLabel, statusLbl, prestLbl, sellLbl

local function log(m)
    Logs[#Logs + 1] = os.date("%H:%M:%S") .. "  " .. tostring(m)
    while #Logs > 8 do table.remove(Logs, 1) end
    if logLabel then logLabel.Text = table.concat(Logs, "\n") end
    print("[XMAS] " .. tostring(m))
end

local function invoke(cmd)
    if not Event then log("remote ausente"); return false end
    local ok = pcall(function() Event:InvokeServer(cmd, nil, nil) end)
    if not ok then log("falha em " .. cmd) end
    return ok
end

--================ VENDA ================
local PETS = { ["shadow ram"] = true, ["wind-up stag"] = true, ["astral starlion"] = true }
local AURAS = { ["peppermint parade"] = true, ["celestial ascension"] = true, ["cursed chains"] = true }

local function scanAll()
    local out = {}
    local okn, nilList = pcall(function() return getnilinstances() end)
    if okn and type(nilList) == "table" then
        for _, o in ipairs(nilList) do out[#out + 1] = o end
    end
    local extra = { workspace, LP:FindFirstChild("PlayerGui"), LP }
    for _, r in ipairs(extra) do
        if r then
            local okd, d = pcall(function() return r:GetDescendants() end)
            if okd and d then
                for _, o in ipairs(d) do out[#out + 1] = o end
            end
        end
    end
    return out
end

local function isGui(o)
    local ok, v = pcall(function() return o:IsA("GuiObject") end)
    return ok and v
end

local function dbg(o)
    local ok, v = pcall(function() return o:GetDebugId() end)
    return ok and tostring(v) or tostring(o)
end

local function equipped(o)
    local ok, v = pcall(function() return o:GetAttribute("Equipped") end)
    return ok and v == true
end

--================ ASSINATURA ================
local function sig()
    local parts = {}
    local ok, attrs = pcall(function() return LP:GetAttributes() end)
    if ok and type(attrs) == "table" then
        local list = {}
        for k, v in pairs(attrs) do
            if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
                list[#list + 1] = k .. "=" .. tostring(v)
            end
        end
        table.sort(list)
        parts[#parts + 1] = table.concat(list, ",")
    end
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

local function prestigeValue()
    local ok, attrs = pcall(function() return LP:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return nil end
    for k, v in pairs(attrs) do
        if type(v) == "number" and string.lower(k):find("prestig") then return v end
    end
    return nil
end

local function tap4()
    local cam = workspace.CurrentCamera
    local vp = (cam and cam.ViewportSize) or Vector2.new(400, 700)
    local x, y = vp.X * 0.5, vp.Y * 0.5
    for _ = 1, 4 do
        pcall(function()
            VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
            task.wait(0.06)
            VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
        end)
        task.wait(0.12)
    end
end

--================ LOOP PASSE ================
local A = { on = false, same = 0, done = 0 }

task.spawn(function()
    while Running do
        task.wait(2)
        if A.on then
            local before = sig()
            invoke("ClaimAll")
            task.wait(1.2)
            local after = sig()
            if after ~= before then
                A.same = 0
                statusLbl.Text = "coletando"
                statusLbl.TextColor3 = Color3.fromRGB(120, 200, 140)
            else
                A.same = A.same + 1
                statusLbl.Text = "nada novo " .. A.same .. "/3"
                statusLbl.TextColor3 = Color3.fromRGB(200, 180, 110)
                if A.same >= 3 then
                    statusLbl.Text = "prestigiando"
                    statusLbl.TextColor3 = Color3.fromRGB(200, 140, 220)
                    invoke("Prestige")
                    A.done = A.done + 1
                    A.same = 0
                    prestLbl.Text = "prestígios: " .. A.done
                    log("prestígio " .. A.done)
                    task.wait(6)
                    statusLbl.Text = "retomando"
                end
            end
        end
    end
end)

--================ LOOP VENDA ================
local V = { pets = false, auras = false, sold = {}, count = 0 }

task.spawn(function()
    while Running do
        task.wait(2)
        if V.pets or V.auras then
            for _, o in ipairs(scanAll()) do
                local okn, name = pcall(function() return o.Name end)
                if okn and name and not isGui(o) then
                    local n = string.lower(name)
                    local pet, aura = PETS[n], AURAS[n]
                    if (pet and V.pets) or (aura and V.auras) then
                        if not (aura and equipped(o)) then
                            local id = dbg(o)
                            local last = V.sold[id]
                            if not last or (os.clock() - last) > 8 then
                                if pet then
                                    pcall(function() sellPetEvent:FireServer("sellPet", o) end)
                                else
                                    pcall(function() sellPowerUpEvent:FireServer("sellPowerUp", o) end)
                                end
                                V.sold[id] = os.clock()
                                V.count = V.count + 1
                                sellLbl.Text = "vendidos: " .. V.count
                                log((pet and "pet " or "aura ") .. name)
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
    gui.Name = "VeniceXmas"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = parentGui

    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(280, 336)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.BackgroundColor3 = Color3.fromRGB(20, 24, 22)
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = gui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 12); mc.Parent = main
    local ms = Instance.new("UIStroke"); ms.Color = Color3.fromRGB(46, 66, 52); ms.Parent = main

    local us = Instance.new("UIScale"); us.Parent = main
    local cam = workspace.CurrentCamera
    local function fit()
        local vp = (cam and cam.ViewportSize) or Vector2.new(400, 700)
        us.Scale = math.clamp(math.min((vp.X - 24) / 280, (vp.Y - 24) / 336), 0.55, 1.1)
    end
    fit()
    if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 40)
    head.BackgroundColor3 = Color3.fromRGB(28, 36, 30)
    head.BorderSizePixel = 0
    head.Active = true
    head.Parent = main
    local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(0, 12); hc.Parent = head

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -76, 1, 0)
    title.Position = UDim2.fromOffset(12, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(225, 240, 228)
    title.Text = "⠿  Venice/ntS · Passe v4"
    title.Parent = head

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.fromOffset(54, 24)
    minBtn.Position = UDim2.new(1, -62, 0, 8)
    minBtn.BackgroundColor3 = Color3.fromRGB(46, 54, 48)
    minBtn.BorderSizePixel = 0
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 11
    minBtn.TextColor3 = Color3.fromRGB(230, 238, 232)
    minBtn.Text = "MIN"
    minBtn.Parent = head
    local mbc = Instance.new("UICorner"); mbc.CornerRadius = UDim.new(0, 6); mbc.Parent = minBtn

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
                local vp = (cam and cam.ViewportSize) or Vector2.new(400, 700)
                local p = main.Position
                main.Position = UDim2.new(0.5,
                    math.clamp(p.X.Offset, -vp.X / 2 + 60, vp.X / 2 - 60), 0.5,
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

    statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(1, -20, 0, 34)
    statusLbl.Position = UDim2.fromOffset(10, 46)
    statusLbl.BackgroundColor3 = Color3.fromRGB(15, 18, 16)
    statusLbl.BorderSizePixel = 0
    statusLbl.Font = Enum.Font.GothamBold
    statusLbl.TextSize = 14
    statusLbl.TextColor3 = Color3.fromRGB(150, 160, 152)
    statusLbl.Text = "parado"
    statusLbl.Parent = main
    local scc = Instance.new("UICorner"); scc.CornerRadius = UDim.new(0, 8); scc.Parent = statusLbl

    prestLbl = Instance.new("TextLabel")
    prestLbl.Size = UDim2.new(0.5, -15, 0, 14)
    prestLbl.Position = UDim2.fromOffset(10, 84)
    prestLbl.BackgroundTransparency = 1
    prestLbl.Font = Enum.Font.Gotham
    prestLbl.TextSize = 11
    prestLbl.TextXAlignment = Enum.TextXAlignment.Left
    prestLbl.TextColor3 = Color3.fromRGB(140, 155, 145)
    prestLbl.Text = "prestígios: 0"
    prestLbl.Parent = main

    sellLbl = Instance.new("TextLabel")
    sellLbl.Size = UDim2.new(0.5, -15, 0, 14)
    sellLbl.Position = UDim2.fromOffset(148, 84)
    sellLbl.BackgroundTransparency = 1
    sellLbl.Font = Enum.Font.Gotham
    sellLbl.TextSize = 11
    sellLbl.TextXAlignment = Enum.TextXAlignment.Left
    sellLbl.TextColor3 = Color3.fromRGB(140, 155, 145)
    sellLbl.Text = "vendidos: 0"
    sellLbl.Parent = main

    local function btn(x, w, y, txt, col)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(w, -12, 0, 32)
        b.Position = UDim2.fromOffset(x, y)
        b.BackgroundColor3 = col
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextColor3 = Color3.fromRGB(235, 242, 237)
        b.Text = txt
        b.Parent = main
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b
        return b
    end

    local auto = btn(10, 0.5, 102, "AUTO: OFF", Color3.fromRGB(44, 50, 46))
    local claim = btn(148, 0.5, 102, "COLETAR 1x", Color3.fromRGB(52, 96, 62))
    local prest = btn(10, 0.5, 140, "PRESTÍGIO", Color3.fromRGB(78, 56, 108))
    local taps = btn(148, 0.5, 140, "TAP x4", Color3.fromRGB(48, 62, 84))
    local vpBtn = btn(10, 0.5, 178, "VENDER PETS: OFF", Color3.fromRGB(44, 50, 46))
    local vaBtn = btn(148, 0.5, 178, "VENDER AURAS: OFF", Color3.fromRGB(44, 50, 46))
    local allBtn = btn(10, 0.5, 216, "TUDO: OFF", Color3.fromRGB(44, 50, 46))
    local scan = btn(148, 0.5, 216, "VARRER", Color3.fromRGB(44, 60, 88))

    local function paint(b, on)
        b.BackgroundColor3 = on and Color3.fromRGB(56, 128, 76) or Color3.fromRGB(44, 50, 46)
    end

    auto.MouseButton1Click:Connect(function()
        A.on = not A.on
        auto.Text = "AUTO: " .. (A.on and "ON" or "OFF")
        paint(auto, A.on)
        A.same = 0
        statusLbl.Text = A.on and "iniciando" or "parado"
        log("auto " .. (A.on and "ON" or "OFF"))
    end)

    claim.MouseButton1Click:Connect(function()
        invoke("ClaimAll")
        log("claim manual")
    end)

    prest.MouseButton1Click:Connect(function()
        invoke("Prestige")
        A.done = A.done + 1
        prestLbl.Text = "prestígios: " .. A.done
        log("prestígio manual")
    end)

    taps.MouseButton1Click:Connect(function()
        tap4()
        log("tap x4")
    end)

    vpBtn.MouseButton1Click:Connect(function()
        V.pets = not V.pets
        vpBtn.Text = "VENDER PETS: " .. (V.pets and "ON" or "OFF")
        paint(vpBtn, V.pets)
        log("venda pets " .. (V.pets and "ON" or "OFF"))
    end)

    vaBtn.MouseButton1Click:Connect(function()
        V.auras = not V.auras
        vaBtn.Text = "VENDER AURAS: " .. (V.auras and "ON" or "OFF")
        paint(vaBtn, V.auras)
        log("venda auras " .. (V.auras and "ON" or "OFF"))
    end)

    allBtn.MouseButton1Click:Connect(function()
        local on = not (V.pets and V.auras)
        V.pets, V.auras = on, on
        vpBtn.Text = "VENDER PETS: " .. (on and "ON" or "OFF")
        vaBtn.Text = "VENDER AURAS: " .. (on and "ON" or "OFF")
        paint(vpBtn, on); paint(vaBtn, on)
        allBtn.Text = "TUDO: " .. (on and "ON" or "OFF")
        paint(allBtn, on)
        log("tudo " .. (on and "ON" or "OFF"))
    end)

    scan.MouseButton1Click:Connect(function()
        log("remotes: " .. tostring(Event ~= nil) .. "/" .. tostring(sellPetEvent ~= nil) .. "/" .. tostring(sellPowerUpEvent ~= nil))
        log("prestígio: " .. tostring(prestigeValue()))
        local found = 0
        for _, o in ipairs(scanAll()) do
            local okn, name = pcall(function() return o.Name end)
            if okn and name and not isGui(o) then
                local n = string.lower(name)
                local cat = PETS[n] and "P" or (AURAS[n] and "A" or nil)
                if cat then
                    found = found + 1
                    if found <= 8 then
                        log(cat .. " " .. name .. " <" .. dbg(o) .. ">" .. (equipped(o) and " equipado" or ""))
                    end
                end
            end
        end
        log("alvos: " .. found)
    end)

    logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -20, 0, 74)
    logLabel.Position = UDim2.fromOffset(10, 254)
    logLabel.BackgroundColor3 = Color3.fromRGB(15, 18, 16)
    logLabel.BorderSizePixel = 0
    logLabel.Font = Enum.Font.Code
    logLabel.TextSize = 10
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.TextWrapped = true
    logLabel.TextColor3 = Color3.fromRGB(150, 200, 165)
    logLabel.Text = ""
    logLabel.Parent = main
    local lc = Instance.new("UICorner"); lc.CornerRadius = UDim.new(0, 8); lc.Parent = logLabel

    --=========== BOTAO FLUTUANTE ===========
    local tg = Instance.new("ImageButton")
    tg.Size = UDim2.fromOffset(54, 54)
    tg.Position = UDim2.new(1, -70, 1, -70)
    tg.BackgroundColor3 = Color3.fromRGB(52, 110, 68)
    tg.Image = "rbxthumb://type=Asset&id=" .. ICON .. "&w=150&h=150"
    tg.BorderSizePixel = 0
    tg.Visible = false
    tg.Parent = gui
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(1, 0); tgc.Parent = tg
    local tgs = Instance.new("UIStroke"); tgs.Color = Color3.fromRGB(90, 160, 110); tgs.Parent = tg

    local function setVisible(v)
        main.Visible = v
        tg.Visible = not v
    end

    minBtn.MouseButton1Click:Connect(function() setVisible(false) end)
    tg.MouseButton1Click:Connect(function() setVisible(true) end)

    log(Event and "v4 pronta." or "christmasPassRemote ausente")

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
