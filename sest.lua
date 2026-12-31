--=== Muscle Legends :: Painel Venice (v5) ===--
if _G.__VXMAS then pcall(function() _G.__VXMAS:Destroy() end) end
_G.__VXMAS = nil

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local VU = game:GetService("VirtualUser")
local LP = Players.LocalPlayer

local ICON = 112737554168952
local RED = Color3.fromRGB(198, 58, 50)
local GREEN = Color3.fromRGB(52, 120, 72)
local ROWC = Color3.fromRGB(30, 30, 37)
local TXT = Color3.fromRGB(226, 226, 234)

local R = RS:FindFirstChild("rEvents")
local sellPetEvent = R and R:FindFirstChild("sellPetEvent")
local sellPowerUpEvent = R and R:FindFirstChild("sellPowerUpEvent")
local rebirthRemote = R and R:FindFirstChild("rebirthRemote")
local loadoutRemote = R and R:FindFirstChild("loadoutRemote")

local Running = true
local Logs, logLabel, statusLbl, arLbl, sellLbl
local sel = { pet = {}, aura = {} }
local countLbls, listFrames, navBtns, pages = {}, {}, {}, {}
local V = { on = false, sold = {}, count = 0 }
local AR = { on = false, count = 0, busy = false }
local AFK = { on = true, hits = 0 }
local LO = { on = false, strSlot = 1, rebSlot = 2, cur = 0, lastEq = 0 }
local GPASS = { on = true }

local COUNT_KEYS = { "amount", "count", "quantity", "stack", "qtd", "owned", "total" }

-- medição de ciclo
local rbLog, lastRbSeen, cycStart = {}, nil, os.clock()
local lastCycleTxt, measDelta, measTime = "—", 0, 0

local function log(m)
    Logs[#Logs + 1] = os.date("%H:%M:%S") .. "  " .. tostring(m)
    while #Logs > 8 do table.remove(Logs, 1) end
    if logLabel then logLabel.Text = table.concat(Logs, "\n") end
    print("[VN] " .. tostring(m))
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

--================ FORMATAÇÃO ================
local function fmtInt(n)
    local s = tostring(math.floor(n + 0.5))
    if s:find("e") then return s end
    return ((s:reverse():gsub("(%d%d%d)", "%1."):reverse()):gsub("%.$", ""))
end

local UNITS = { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

local function fmt(n)
    for _, u in ipairs(UNITS) do
        if n >= u[1] then
            local v = n / u[1]
            return (("%.2f"):format(v):gsub("%.", ",")) .. u[2]
        end
    end
    return fmtInt(n)
end

local function fmtDec(n)
    if n >= 1e6 then return fmt(n) end
    if n >= 100 then return fmtInt(n) end
    if n >= 10 then return ("%.0f"):format(n) end
    return (("%.1f"):format(n):gsub("%.", ","))
end

local function fmtTime(s)
    if not s or s ~= s or s == math.huge then return "—" end
    if s < 1 then return "<1s" end
    if s < 60 then return ("%ds"):format(math.floor(s)) end
    if s < 3600 then return ("%dm %02ds"):format(math.floor(s / 60), math.floor(s % 60)) end
    return ("%dh %02dm"):format(math.floor(s / 3600), math.floor((s % 3600) / 60))
end

--================ FARM ================
local CONFIG = { Delay = 0.05, Burst = 2, Range = 80, Mode = "auto", PingAdjust = true }
local running, reps, seat, remote = false, 0, nil, nil
local strengthObj, lastScan, samples = nil, 0, {}
local stableRate, stableAt, lastReqSeen = 0, 0, 0
local rebirthObj, rebirthReq, reqAuto, reqScan = nil, nil, false, 0
local lastReb, cycleSamples, lastFireT, lastRbCount = 0, {}, 0, nil
local gov = { level = 1, lastDown = 0, okSince = nil }
local LADDER = { { 0.05, 2 }, { 0.03, 3 }, { 0.02, 4 }, { 0.01, 6 }, { 0.00, 8 }, { 0.00, 12 } }
local auto = { idx = 1, bestIdx = 1, bestRate = 0, lastChange = 0 }
local farmUI = {}

local function getRemote()
    local r = LP:FindFirstChild("muscleEvent")
    if r and r:IsA("RemoteEvent") then return r end
    for _, v in ipairs(LP:GetChildren()) do
        if v:IsA("RemoteEvent") and v.Name:lower():find("muscle") then return v end
    end
end

local function getFolder()
    local f = workspace:FindFirstChild("machinesFolder")
    if f then return f end
    for _, v in ipairs(workspace:GetDescendants()) do
        if v.Name == "machinesFolder" and v:IsA("Folder") then return v end
    end
end

local function nearestSeat()
    local folder, char = getFolder(), LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not folder or not hrp then return nil end
    local best, bestD = nil, CONFIG.Range
    for _, m in ipairs(folder:GetChildren()) do
        local s = m:FindFirstChild("interactSeat")
        if s and s:IsA("BasePart") then
            local d = (s.Position - hrp.Position).Magnitude
            if d < bestD then best, bestD = s, d end
        end
    end
    return best
end

local function findValue(names, folders)
    for _, n in ipairs(folders) do
        local c = LP:FindFirstChild(n)
        if c then
            for _, k in ipairs(names) do
                local v = c:FindFirstChild(k)
                if v and v:IsA("ValueBase") then return v end
            end
        end
    end
end

local function getStrength()
    if strengthObj and strengthObj.Parent then
        local ok, v = pcall(function() return strengthObj.Value end)
        return ok and v or nil
    end
    local now = os.clock()
    if now - lastScan > 2 then
        lastScan = now
        strengthObj = findValue({ "Strength", "strength" }, { "leaderstats", "Stats", "stats" })
        if strengthObj then return strengthObj.Value end
    end
    local a = LP:GetAttribute("Strength")
    return type(a) == "number" and a or nil
end

local function getRebirths()
    if not rebirthObj or not rebirthObj.Parent then
        rebirthObj = findValue({ "Rebirths", "Rebirth" }, { "leaderstats", "Stats", "stats" })
    end
    if rebirthObj then
        local ok, v = pcall(function() return rebirthObj.Value end)
        return ok and v or nil
    end
    return nil
end

local function findReq()
    local function scan(root)
        local ok, d = pcall(function() return root:GetDescendants() end)
        if not ok then return nil end
        for _, v in ipairs(d) do
            if v:IsA("ValueBase") then
                local n = v.Name:lower()
                if n:find("rebirth") and (n:find("req") or n:find("cost") or n:find("need")) then
                    local okv, val = pcall(function() return v.Value end)
                    if okv and type(val) == "number" then return val end
                end
            end
        end
        return nil
    end
    return scan(LP) or scan(RS)
end

local function getPing()
    local ok, v = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and v or nil
end

local function eff()
    local lv = math.clamp(gov.level, 0.15, 1)
    return CONFIG.Delay / lv, math.max(1, math.floor(CONFIG.Burst * lv))
end

local function rateOver()
    local now = os.clock()
    while #samples > 1 and now - samples[1][1] > 5 do table.remove(samples, 1) end
    if #samples < 2 then return 0 end
    local a = samples[1]
    local b = samples[#samples]
    local dt = b[1] - a[1]
    if dt < 0.4 then return 0 end
    return math.max(0, (b[2] - a[2]) / dt)
end

local function avgCycle()
    if #cycleSamples == 0 then return nil end
    local sum = 0
    for _, v in ipairs(cycleSamples) do sum = sum + v end
    return sum / #cycleSamples
end

local function projectRebirths(t, rate, g, req)
    if not req or rate <= 0 or t <= 0 then return nil end
    if g < 1 then g = 1 end
    local base = req / rate
    if base <= 0 then return nil end
    if g == 1 then return t / base end
    local x = 1 + (t * (g - 1)) / base
    if x <= 1 then return 0 end
    local n = math.log(x) / math.log(g)
    if n ~= n or n < 0 then return 0 end
    return n
end

-- projeção pelo ciclo medido (não depende de requisito)
local function projByCycle(t, g)
    if measDelta <= 0 or measTime <= 0 or t <= 0 then return nil end
    if g <= 1 then return measDelta * t / measTime end
    local x = 1 + t * (g - 1) / measTime
    if x <= 1 then return 0 end
    local n = math.log(x) / math.log(g)
    if n ~= n or n < 0 then return 0 end
    return measDelta * n
end

local function put(l, v)
    l.Text = v and (fmtDec(v) .. "  ") or "—  "
end

--================ LOADOUT ================
local function equippedSig()
    local ep = LP:FindFirstChild("equippedPets")
    if not ep then return "" end
    local t = {}
    for _, v in ipairs(ep:GetChildren()) do
        if v:IsA("ObjectValue") then
            local ok, val = pcall(function() return v.Value end)
            t[#t + 1] = ok and (val and val.Name or "-") or "-"
        end
    end
    return table.concat(t, ",")
end

local function equipAndWait(n, timeout)
    if not loadoutRemote then return false end
    n = math.clamp(math.floor(n), 1, 9)
    local before = equippedSig()
    LO.cur = n
    LO.lastEq = os.clock()
    local ok = pcall(function() loadoutRemote:InvokeServer("Equip", { Slot = n }) end)
    if not ok then
        log("falha equip slot " .. n)
        return false
    end
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 1.2) and Running do
        task.wait(0.08)
        if equippedSig() ~= before then return true end
    end
    return false
end

local function farmLoop()
    while running and Running do
        if not seat or not seat.Parent then
            seat = nearestSeat()
            if farmUI.mach then
                farmUI.mach.Text = "  Máquina: " .. (seat and seat.Parent.Name or "nenhuma por perto")
            end
        end
        if seat then
            if not remote or not remote.Parent then remote = getRemote() end
            if remote then
                for _ = 1, select(2, eff()) do
                    pcall(remote.FireServer, remote, "rep", seat)
                    reps = reps + 1
                end
            end
            if CONFIG.Mode == "manual" and farmUI.status then
                farmUI.status.Text = ("  Ativo | %d reps"):format(reps)
                farmUI.status.TextColor3 = Color3.fromRGB(120, 220, 140)
            end
        elseif farmUI.status then
            farmUI.status.Text = "  Sem máquina no alcance"
            farmUI.status.TextColor3 = Color3.fromRGB(230, 190, 110)
        end
        task.wait(select(1, eff()))
    end
end

local function toggleFarm()
    running = not running
    if running then
        remote = getRemote()
        if not remote then
            running = false
            if farmUI.status then
                farmUI.status.Text = "  muscleEvent não encontrado"
                farmUI.status.TextColor3 = Color3.fromRGB(230, 120, 120)
            end
            return
        end
        samples = {}
        gov.level, gov.lastDown, gov.okSince = 1, 0, nil
        if CONFIG.Mode == "auto" then
            auto.idx, auto.bestIdx, auto.bestRate = 1, 1, 0
            auto.lastChange = os.clock() + 2.5
            CONFIG.Delay, CONFIG.Burst = LADDER[1][1], LADDER[1][2]
        end
        seat = nearestSeat()
        if farmUI.mach then
            farmUI.mach.Text = "  Máquina: " .. (seat and seat.Parent.Name or "nenhuma por perto")
        end
        if farmUI.btn then
            farmUI.btn.Text = "DESLIGAR  (F)"
            farmUI.btn.BackgroundColor3 = GREEN
        end
        if LO.on then task.spawn(function() equipAndWait(LO.strSlot, 1.0) end) end
        task.spawn(farmLoop)
    else
        if farmUI.btn then
            farmUI.btn.Text = "LIGAR  (F)"
            farmUI.btn.BackgroundColor3 = RED
        end
        if farmUI.status then
            farmUI.status.Text = ("  Parado | %d reps"):format(reps)
            farmUI.status.TextColor3 = Color3.fromRGB(200, 200, 210)
        end
    end
end

local function fireRebirth()
    if rebirthRemote then
        pcall(function() rebirthRemote:InvokeServer("rebirthRequest") end)
    else
        local r = getRemote()
        if r then pcall(r.FireServer, r, "rebirth") end
    end
end

local function manualRebirth()
    task.spawn(function()
        if LO.on then
            equipAndWait(LO.strSlot, 0.8)
            task.wait(1.0)
            equipAndWait(LO.rebSlot, 1.2)
        end
        fireRebirth()
        lastFireT = os.clock()
        samples = {}
        log("rebirth manual")
    end)
end

--================ ANTI AFK ================
LP.Idled:Connect(function()
    if not AFK.on then return end
    AFK.hits = AFK.hits + 1
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)
    log("anti-afk " .. AFK.hits)
    task.delay(0.5, function()
        if not AFK.on or not running then return end
        if not seat or not seat.Parent then return end
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and not hum.Sit then
            pcall(function() hum.Sit = true end)
        end
    end)
end)

--================ CICLO AUTO REBIRTH ================
task.spawn(function()
    while Running do
        task.wait(0.12)
        if AR.on and not AR.busy then
            local rb = getRebirths()
            if rb and lastRbCount == nil then lastRbCount = rb end

            local req = rebirthReq or (lastReqSeen > 0 and lastReqSeen or nil)
            local s = getStrength()

            local gatilho = req and (req * 0.85) or nil
            if s and gatilho and s >= gatilho then
                AR.busy = true
                task.spawn(function()
                    local before = rb or 0
                    lastReqSeen = math.max(lastReqSeen, s)

                    if LO.on then
                        equipAndWait(LO.strSlot, 0.6)
                        task.wait(1.0)
                        equipAndWait(LO.rebSlot, 1.2)
                    end

                    if not GPASS.on then
                        fireRebirth()
                    end

                    local t0 = os.clock()
                    local limite = GPASS.on and 20 or 4
                    local done = false
                    while os.clock() - t0 < limite and Running do
                        task.wait(0.1)
                        local now = getRebirths()
                        if now and now > before then
                            done = true
                            local tnow = os.clock()
                            if lastReb > 0 then
                                table.insert(cycleSamples, tnow - lastReb)
                                while #cycleSamples > 12 do table.remove(cycleSamples, 1) end
                            end
                            lastReb = tnow
                            lastRbCount = now
                            AR.count = AR.count + 1
                            if arLbl then arLbl.Text = "Rebirths automáticos: " .. AR.count end
                            if farmUI.need then
                                farmUI.need.Text = "  rebirth " .. AR.count
                                farmUI.need.TextColor3 = Color3.fromRGB(150, 220, 170)
                            end
                            log("rebirth " .. AR.count)
                            break
                        end
                    end

                    if not done then log("rebirth nao confirmou") end
                    lastFireT = os.clock()
                    samples = {}
                    if LO.on then equipAndWait(LO.strSlot, 0.9) end
                    task.wait(0.4)
                    AR.busy = false
                end)
            end
        end
    end
end)

--================ CAPTURA DO REQUISITO ================
task.spawn(function()
    local last = getRebirths()
    local prevS = getStrength()
    while Running do
        task.wait(0.1)
        local now = getRebirths()
        if now and last and now > last then
            if prevS and prevS > 0 then
                lastReqSeen = math.max(lastReqSeen, prevS)
            end
        end
        last = now or last
        prevS = getStrength()
    end
end)

--================ MEDIDOR DE CICLO ================
task.spawn(function()
    while Running do
        task.wait(0.15)
        local now = getRebirths()
        if now then
            if lastRbSeen == nil then
                lastRbSeen = now
                cycStart = os.clock()
            elseif now > lastRbSeen then
                local d = now - lastRbSeen
                local t = os.clock() - cycStart
                if t > 0.3 and d > 0 then
                    table.insert(rbLog, { d = d, t = t })
                    while #rbLog > 10 do table.remove(rbLog, 1) end
                    lastCycleTxt = "+" .. d .. " em " .. fmtTime(t)
                    local sd, st = 0, 0
                    for _, e in ipairs(rbLog) do sd = sd + e.d; st = st + e.t end
                    measDelta, measTime = sd / #rbLog, st / #rbLog
                    log("ciclo +" .. d .. " em " .. fmtTime(t))
                end
                lastRbSeen = now
                cycStart = os.clock()
            end
        end
    end
end)

task.spawn(function()
    while Running do
        task.wait(2)
        if V.on then
            for _, kind in ipairs({ "pet", "aura" }) do
                for _, o in ipairs(rawList(kind)) do
                    if sel[kind][o.Name] and not isEquipped(o) then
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
    main.Size = UDim2.fromOffset(920, 560)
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
        us.Scale = math.clamp(math.min((vp.X - 20) / 920, (vp.Y - 20) / 560), 0.3, 1)
    end
    fit()
    if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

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
    Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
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
    sub.Size = UDim2.new(0, 320, 0, 16)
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
    Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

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

    local side = Instance.new("Frame")
    side.Size = UDim2.new(0, 196, 1, -56)
    side.Position = UDim2.fromOffset(0, 56)
    side.BackgroundColor3 = Color3.fromRGB(17, 17, 20)
    side.BorderSizePixel = 0
    side.Parent = main

    local navLabel = Instance.new("TextLabel")
    navLabel.Size = UDim2.new(1, -24, 0, 18)
    navLabel.Position = UDim2.fromOffset(16, 10)
    navLabel.BackgroundTransparency = 1
    navLabel.Font = Enum.Font.GothamBold
    navLabel.TextSize = 11
    navLabel.TextXAlignment = Enum.TextXAlignment.Left
    navLabel.TextColor3 = Color3.fromRGB(130, 130, 140)
    navLabel.Text = "NAVEGAÇÃO"
    navLabel.Parent = side

    local pt = Instance.new("TextLabel")
    pt.Size = UDim2.fromOffset(24, 16)
    pt.Position = UDim2.new(1, -40, 0, 11)
    pt.BackgroundColor3 = Color3.fromRGB(44, 44, 52)
    pt.BorderSizePixel = 0
    pt.Font = Enum.Font.GothamBold
    pt.TextSize = 10
    pt.TextColor3 = Color3.fromRGB(200, 200, 210)
    pt.Text = "PT"
    pt.Parent = side
    Instance.new("UICorner", pt).CornerRadius = UDim.new(0, 4)

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -208, 1, -70)
    content.Position = UDim2.fromOffset(202, 64)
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
        local frac = x ~= nil and x > 0 and x < 1
        if frac then
            b.Size = UDim2.new(w or 1, -8, 0, h or 34)
            b.Position = UDim2.new(x, 0, 0, y)
        else
            b.Size = UDim2.new(w or 1, 0, 0, h or 34)
            b.Position = UDim2.fromOffset(x or 0, y)
        end
        b.BackgroundColor3 = col or ROWC
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = size or 13
        b.TextColor3 = TXT
        b.Text = text
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Parent = parent
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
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
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        navBtns[id] = b
        b.MouseButton1Click:Connect(function() switch(id) end)
        return b
    end

    navItem("inicio", 34, "INÍCIO")
    navItem("farm", 70, "FARM FORÇA")
    navItem("rebirth", 106, "REBIRTH")
    navItem("calc", 142, "CÁLCULO")
    navItem("pets", 178, "PETS")
    navItem("auras", 214, "AURAS")

    --=========== INÍCIO ===========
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
    statusLbl.Text = "  Status: aguardando."
    statusLbl.Parent = pInicio
    Instance.new("UICorner", statusLbl).CornerRadius = UDim.new(0, 6)

    section(pInicio, 70, "Sessão:")
    sellLbl = row(pInicio, 94, 32, "Vendidos na sessão: 0")
    arLbl = row(pInicio, 132, 32, "Rebirths automáticos: 0")

    local afkBtn = row(pInicio, 174, 32, "  ANTI AFK: ON", GREEN, 13)
    afkBtn.MouseButton1Click:Connect(function()
        AFK.on = not AFK.on
        afkBtn.Text = "  ANTI AFK: " .. (AFK.on and "ON" or "OFF")
        afkBtn.BackgroundColor3 = AFK.on and GREEN or RED
        log("anti-afk " .. (AFK.on and "ON" or "OFF"))
    end)

    section(pInicio, 216, "Log:")
    logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, 0, 0, 188)
    logLabel.Position = UDim2.fromOffset(0, 240)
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
    Instance.new("UICorner", logLabel).CornerRadius = UDim.new(0, 6)

    --=========== FARM ===========
    local pFarm = newPage("farm")
    section(pFarm, 0, "Controle:")
    farmUI.status = Instance.new("TextLabel")
    farmUI.status.Size = UDim2.new(1, 0, 0, 34)
    farmUI.status.Position = UDim2.fromOffset(0, 24)
    farmUI.status.BackgroundColor3 = ROWC
    farmUI.status.BorderSizePixel = 0
    farmUI.status.Font = Enum.Font.GothamBold
    farmUI.status.TextSize = 14
    farmUI.status.TextXAlignment = Enum.TextXAlignment.Left
    farmUI.status.TextColor3 = Color3.fromRGB(200, 200, 210)
    farmUI.status.Text = "  Desligado"
    farmUI.status.Parent = pFarm
    Instance.new("UICorner", farmUI.status).CornerRadius = UDim.new(0, 6)

    farmUI.btn = row(pFarm, 66, 40, "  LIGAR  (F)", RED, 14)
    farmUI.btn.MouseButton1Click:Connect(toggleFarm)

    section(pFarm, 118, "Velocidade:")
    local chips = {}
    local function paintChips(manualIdx)
        for j, c in ipairs(chips) do
            c.BackgroundColor3 = (CONFIG.Mode == "manual" and j == manualIdx)
                and Color3.fromRGB(70, 110, 190) or Color3.fromRGB(38, 38, 44)
        end
        if farmUI.autoChip then
            farmUI.autoChip.BackgroundColor3 = CONFIG.Mode == "auto"
                and Color3.fromRGB(60, 150, 110) or Color3.fromRGB(38, 38, 44)
        end
    end

    farmUI.autoChip = row(pFarm, 142, 30, "Auto", Color3.fromRGB(38, 38, 44), 12, 0, 0.24)
    farmUI.autoChip.TextXAlignment = Enum.TextXAlignment.Center
    farmUI.autoChip.MouseButton1Click:Connect(function()
        CONFIG.Mode = "auto"
        auto.idx, auto.bestIdx, auto.bestRate = 1, 1, 0
        auto.lastChange = os.clock() + 2.5
        CONFIG.Delay, CONFIG.Burst = LADDER[1][1], LADDER[1][2]
        samples = {}
        paintChips(0)
        log("modo auto")
    end)

    local manual = { { "Rápido", 0.05, 2 }, { "Médio", 0.10, 1 }, { "Seguro", 0.25, 1 } }
    for i, p in ipairs(manual) do
        local b = row(pFarm, 142, 30, p[1], Color3.fromRGB(38, 38, 44), 12, 200 + (i - 1) * 160, 0.24)
        b.TextXAlignment = Enum.TextXAlignment.Center
        b.MouseButton1Click:Connect(function()
            CONFIG.Mode = "manual"
            CONFIG.Delay, CONFIG.Burst = p[2], p[3]
            paintChips(i)
            log(("delay %.2fs burst %d"):format(p[2], p[3]))
        end)
        chips[i] = b
    end
    paintChips(0)

    section(pFarm, 180, "Máquina e rede:")
    farmUI.mach = row(pFarm, 204, 30, "  Máquina: buscando...", ROWC, 12)
    local updBtn = row(pFarm, 240, 30, "  Atualizar máquina", Color3.fromRGB(38, 38, 44), 12, 0, 0.5)
    updBtn.MouseButton1Click:Connect(function()
        seat = nearestSeat()
        farmUI.mach.Text = "  Máquina: " .. (seat and seat.Parent.Name or "nenhuma por perto")
    end)

    local pingBtn = row(pFarm, 240, 30, "  Ping: ON", Color3.fromRGB(38, 90, 62), 12, 0.5, 0.5)
    pingBtn.MouseButton1Click:Connect(function()
        CONFIG.PingAdjust = not CONFIG.PingAdjust
        gov.level = 1
        pingBtn.Text = "  Ping: " .. (CONFIG.PingAdjust and "ON" or "OFF")
        pingBtn.BackgroundColor3 = CONFIG.PingAdjust and Color3.fromRGB(38, 90, 62) or Color3.fromRGB(38, 38, 44)
    end)

    local pingLbl = row(pFarm, 278, 26, "  Ping: —", ROWC, 12)
    local repsLbl = row(pFarm, 310, 26, "  Reps enviadas: 0", ROWC, 12)

    --=========== REBIRTH ===========
    local pReb = newPage("rebirth")
    local rebLbl = row(pReb, 0, 28, "  Rebirths: n/d", ROWC, 14)

    local reqBox = Instance.new("TextBox")
    reqBox.Size = UDim2.new(0.5, -4, 0, 26)
    reqBox.Position = UDim2.fromOffset(0, 34)
    reqBox.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    reqBox.BorderSizePixel = 0
    reqBox.Font = Enum.Font.Gotham
    reqBox.TextSize = 12
    reqBox.TextColor3 = TXT
    reqBox.PlaceholderText = "requisito (opcional)"
    reqBox.PlaceholderColor3 = Color3.fromRGB(105, 105, 115)
    reqBox.ClearTextOnFocus = false
    reqBox.Text = ""
    reqBox.Parent = pReb
    Instance.new("UICorner", reqBox).CornerRadius = UDim.new(0, 6)
    reqBox.FocusLost:Connect(function()
        rebirthReq = tonumber((reqBox.Text:gsub("[%.%s]", "")))
        if rebirthReq then reqAuto = false end
    end)

    local growthBox = Instance.new("TextBox")
    growthBox.Size = UDim2.new(0.5, -4, 0, 26)
    growthBox.Position = UDim2.new(0.5, 4, 0, 34)
    growthBox.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    growthBox.BorderSizePixel = 0
    growthBox.Font = Enum.Font.Gotham
    growthBox.TextSize = 12
    growthBox.TextColor3 = TXT
    growthBox.Text = "1.5"
    growthBox.ClearTextOnFocus = false
    growthBox.Parent = pReb
    Instance.new("UICorner", growthBox).CornerRadius = UDim.new(0, 6)

    farmUI.need = row(pReb, 68, 26, "  Faltam: —", ROWC, 13)
    farmUI.eta = row(pReb, 98, 26, "  Tempo: —", ROWC, 13)
    local rebBtn = row(pReb, 128, 30, "  REBIRTHAR (manual)", Color3.fromRGB(120, 90, 40), 13)
    rebBtn.MouseButton1Click:Connect(manualRebirth)

    local masterBtn = row(pReb, 164, 34, "  REBIRTH AUTOMÁTICO: OFF", RED, 14)
    local gBtn = row(pReb, 204, 28, "  GAMEPASS: ON", GREEN, 12, 0, 0.5)
    local loBtn = row(pReb, 204, 28, "  LOADOUT: ON", GREEN, 12, 0.5, 0.5)

    local function paintG()
        gBtn.Text = "  GAMEPASS: " .. (GPASS.on and "ON" or "OFF")
        gBtn.BackgroundColor3 = GPASS.on and GREEN or RED
    end
    local function paintL()
        loBtn.Text = "  LOADOUT: " .. (LO.on and "ON" or "OFF")
        loBtn.BackgroundColor3 = LO.on and GREEN or RED
    end
    local function paintMaster()
        local on = AR.on and GPASS.on and LO.on
        masterBtn.Text = "  REBIRTH AUTOMÁTICO: " .. (on and "ON" or "OFF")
        masterBtn.BackgroundColor3 = on and GREEN or RED
    end

    masterBtn.MouseButton1Click:Connect(function()
        local turnOn = not (AR.on and GPASS.on and LO.on)
        AR.on, GPASS.on, LO.on = turnOn, turnOn, turnOn
        lastReb, lastRbCount, lastFireT = 0, nil, 0
        AR.busy = false
        LO.cur = 0
        paintG(); paintL(); paintMaster()
        if turnOn then
            task.spawn(function() equipAndWait(LO.strSlot, 1.0) end)
            if not running then toggleFarm() end
            log("rebirth automático ON")
        else
            log("rebirth automático OFF")
        end
    end)

    gBtn.MouseButton1Click:Connect(function()
        GPASS.on = not GPASS.on
        paintG(); paintMaster()
        log("gamepass " .. (GPASS.on and "ON" or "OFF"))
    end)

    loBtn.MouseButton1Click:Connect(function()
        LO.on = not LO.on
        LO.cur = 0
        paintL(); paintMaster()
        if LO.on then task.spawn(function() equipAndWait(LO.strSlot, 1.0) end) end
        log("loadout " .. (LO.on and "ON" or "OFF"))
    end)

    paintG(); paintL(); paintMaster()

    section(pReb, 240, "Loadout de pets:")
    local strBox = Instance.new("TextBox")
    strBox.Size = UDim2.new(0.5, -4, 0, 24)
    strBox.Position = UDim2.fromOffset(0, 264)
    strBox.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    strBox.BorderSizePixel = 0
    strBox.Font = Enum.Font.Gotham
    strBox.TextSize = 12
    strBox.TextColor3 = TXT
    strBox.Text = "1"
    strBox.PlaceholderText = "slot de força"
    strBox.ClearTextOnFocus = false
    strBox.Parent = pReb
    Instance.new("UICorner", strBox).CornerRadius = UDim.new(0, 6)
    strBox.FocusLost:Connect(function()
        LO.strSlot = math.clamp(tonumber(strBox.Text) or 1, 1, 9)
        strBox.Text = tostring(LO.strSlot)
        LO.cur = 0
    end)

    local rebBox = Instance.new("TextBox")
    rebBox.Size = UDim2.new(0.5, -4, 0, 24)
    rebBox.Position = UDim2.new(0.5, 4, 0, 264)
    rebBox.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    rebBox.BorderSizePixel = 0
    rebBox.Font = Enum.Font.Gotham
    rebBox.TextSize = 12
    rebBox.TextColor3 = TXT
    rebBox.Text = "2"
    rebBox.PlaceholderText = "slot de rebirth"
    rebBox.ClearTextOnFocus = false
    rebBox.Parent = pReb
    Instance.new("UICorner", rebBox).CornerRadius = UDim.new(0, 6)
    rebBox.FocusLost:Connect(function()
        LO.rebSlot = math.clamp(tonumber(rebBox.Text) or 2, 1, 9)
        rebBox.Text = tostring(LO.rebSlot)
    end)

    local rateHdr = section(pReb, 294, "Rebirths possíveis por período:")

    local function rebRate(text, y)
        row(pReb, y, 24, "  " .. text, ROWC, 12)
        local v = row(pReb, y, 24, "—", ROWC, 12, 0.5, 0.5)
        v.TextXAlignment = Enum.TextXAlignment.Right
        return v
    end

    local rbMin = rebRate("Em 1 minuto", 318)
    local rbHour = rebRate("Em 1 hora", 344)
    local rbDay = rebRate("Em 1 dia", 370)
    local rbWeek = rebRate("Em 7 dias", 396)
    local rbMonth = rebRate("Em 30 dias", 422)

    --=========== CÁLCULO ===========
    local pCalc = newPage("calc")
    local nowLbl = row(pCalc, 0, 30, "  Força: n/d", ROWC, 15)
    local rateLbl = row(pCalc, 36, 30, "  Ganho: —", ROWC, 15)

    section(pCalc, 74, "Medição por rebirth:")
    local lastLbl = row(pCalc, 98, 26, "  Último ciclo: —", ROWC, 12)
    local avgLbl = row(pCalc, 128, 26, "  Média: —", ROWC, 12)
    local perMinLbl = row(pCalc, 158, 26, "  Rebirths por minuto: —", ROWC, 12)
    local nLbl = row(pCalc, 188, 26, "  Amostras: 0", ROWC, 12)
    local resetBtn = row(pCalc, 218, 26, "  ZERAR MEDIÇÃO", Color3.fromRGB(38, 38, 44), 12)
    resetBtn.MouseButton1Click:Connect(function()
        rbLog = {}
        measDelta, measTime, lastCycleTxt = 0, 0, "—"
        cycStart = os.clock()
        lastRbSeen = getRebirths()
        log("medição zerada")
    end)

    section(pCalc, 254, "Força projetada (ganho atual):")
    local function projRow(text, y)
        row(pCalc, y, 26, "  " .. text, ROWC, 12)
        local v = row(pCalc, y, 26, "—", ROWC, 12, 0.5, 0.5)
        v.TextXAlignment = Enum.TextXAlignment.Right
        return v
    end
    local pMin = projRow("Em 1 minuto", 278)
    local pHour = projRow("Em 1 hora", 308)
    local pDay = projRow("Em 1 dia", 338)
    local pWeek = projRow("Em 7 dias", 368)
    local pMonth = projRow("Em 30 dias", 398)

    local note = Instance.new("TextLabel")
    note.Size = UDim2.new(1, 0, 0, 46)
    note.Position = UDim2.fromOffset(0, 428)
    note.BackgroundTransparency = 1
    note.Font = Enum.Font.Gotham
    note.TextSize = 11
    note.TextWrapped = true
    note.TextXAlignment = Enum.TextXAlignment.Left
    note.TextColor3 = Color3.fromRGB(120, 120, 130)
    note.Text = "  O medidor lê quantos rebirths o jogo entrega e o tempo de cada ciclo. Duas amostras já alimentam as projeções."
    note.Parent = pCalc

    --=========== PETS / AURAS ===========
    local autoBtns = {}

    local function buildSellPage(kind)
        local p = newPage(kind == "pet" and "pets" or "auras")
        section(p, 0, kind == "pet" and "Venda automática de pets:" or "Venda automática de auras:")
        local cl = row(p, 24, 30, "  Selecionar para vender: 0", ROWC, 13)
        countLbls[kind] = cl

        local tAll = row(p, 60, 30, "TUDO", Color3.fromRGB(42, 42, 50), 12, 0, 0.5)
        local tNone = row(p, 60, 30, "NADA", Color3.fromRGB(42, 42, 50), 12, 0.5, 0.5)
        tAll.TextXAlignment = Enum.TextXAlignment.Center
        tNone.TextXAlignment = Enum.TextXAlignment.Center

        local lf = Instance.new("ScrollingFrame")
        lf.Size = UDim2.new(1, 0, 0, 310)
        lf.Position = UDim2.fromOffset(0, 96)
        lf.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
        lf.BorderSizePixel = 0
        lf.ScrollBarThickness = 6
        lf.CanvasSize = UDim2.new()
        lf.Parent = p
        Instance.new("UICorner", lf).CornerRadius = UDim.new(0, 8)
        local lfl = Instance.new("UIListLayout"); lfl.Padding = UDim.new(0, 5); lfl.Parent = lf
        listFrames[kind] = lf

        local ab = row(p, 414, 34, "  AUTO VENDER: OFF", RED, 13)
        autoBtns[kind] = ab
        ab.MouseButton1Click:Connect(function()
            V.on = not V.on
            for _, b in pairs(autoBtns) do
                b.Text = "  AUTO VENDER: " .. (V.on and "ON" or "OFF")
                b.BackgroundColor3 = V.on and GREEN or RED
            end
            log("venda " .. (V.on and "ON" or "OFF"))
        end)

        tAll.MouseButton1Click:Connect(function()
            for _, e in ipairs(collect(kind)) do sel[kind][e.name] = true end
            buildRows(kind)
        end)
        tNone.MouseButton1Click:Connect(function()
            sel[kind] = {}
            buildRows(kind)
        end)
        return p
    end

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
                Instance.new("UICorner", r).CornerRadius = UDim.new(0, 6)

                local ic = Instance.new("ImageLabel")
                ic.Size = UDim2.fromOffset(30, 30)
                ic.Position = UDim2.fromOffset(8, 6)
                ic.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
                ic.Image = entry.img or ""
                ic.Parent = r
                Instance.new("UICorner", ic).CornerRadius = UDim.new(0, 5)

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
                        countLbls[kind].Text = "  Selecionar para vender: " .. n
                    end
                end)
            end)
        end
        lf.CanvasSize = UDim2.fromOffset(0, math.max(#list * 47 + 10, 310))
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
    Instance.new("UICorner", tg).CornerRadius = UDim.new(1, 0)
    local tgs = Instance.new("UIStroke"); tgs.Color = Color3.fromRGB(200, 70, 62); tgs.Parent = tg

    local function setVisible(v) main.Visible = v; tg.Visible = not v end
    minBtn.MouseButton1Click:Connect(function() setVisible(false) end)
    tg.MouseButton1Click:Connect(function() setVisible(true) end)

    --=========== SAMPLER ===========
    task.spawn(function()
        while Running do
            task.wait(0.25)
            pcall(function()
                local s = getStrength()
                local r = getRebirths()
                rebLbl.Text = "  Rebirths: " .. (r and fmtInt(r) or "n/d")
                repsLbl.Text = "  Reps enviadas: " .. fmtInt(reps)

                if not reqAuto and os.clock() - reqScan > 2 then
                    reqScan = os.clock()
                    local found = findReq()
                    if found then
                        rebirthReq, reqAuto = found, true
                        reqBox.Text = fmtInt(found)
                    end
                end

                local cyc = avgCycle()
                local rate = rateOver()
                if rate > 0 then
                    stableRate, stableAt = rate, os.clock()
                end
                local calcRate = rate
                if calcRate <= 0 and (os.clock() - stableAt) < 20 then calcRate = stableRate end

                local calcReq = rebirthReq or (lastReqSeen > 0 and lastReqSeen or nil)
                local g = tonumber(growthBox.Text) or 1.5
                if g < 1 then g = 1 end

                rateHdr.Text = "Rebirths possíveis por período:" ..
                    (measTime > 0 and ("   ciclo " .. fmtTime(measTime)) or "")

                lastLbl.Text = "  Último ciclo: " .. lastCycleTxt
                avgLbl.Text = (measDelta > 0 and measTime > 0)
                    and ("  Média: +" .. ("%.1f"):format(measDelta) .. " a cada " .. fmtTime(measTime))
                    or "  Média: aguardando 1º rebirth"
                perMinLbl.Text = (measDelta > 0 and measTime > 0)
                    and ("  Rebirths por minuto: " .. fmtDec(measDelta * 60 / measTime))
                    or "  Rebirths por minuto: —"
                nLbl.Text = "  Amostras: " .. #rbLog

                if measDelta > 0 and measTime > 0 then
                    put(rbMin, projByCycle(60, g))
                    put(rbHour, projByCycle(3600, g))
                    put(rbDay, projByCycle(86400, g))
                    put(rbWeek, projByCycle(604800, g))
                    put(rbMonth, projByCycle(2592000, g))
                elseif calcReq and calcRate > 0 then
                    put(rbMin, projectRebirths(60, calcRate, g, calcReq))
                    put(rbHour, projectRebirths(3600, calcRate, g, calcReq))
                    put(rbDay, projectRebirths(86400, calcRate, g, calcReq))
                    put(rbWeek, projectRebirths(604800, calcRate, g, calcReq))
                    put(rbMonth, projectRebirths(2592000, calcRate, g, calcReq))
                else
                    rbMin.Text, rbHour.Text, rbDay.Text, rbWeek.Text, rbMonth.Text =
                        "—  ", "—  ", "—  ", "—  ", "—  "
                end

                if not s then
                    nowLbl.Text = "  Força: n/d"
                    farmUI.need.Text = "  Faltam: —"
                    farmUI.eta.Text = "  Tempo: —"
                    return
                end

                nowLbl.Text = "  Força: " .. fmt(s)
                table.insert(samples, { os.clock(), s })

                if rate > 0 then
                    rateLbl.Text = "  Ganho: " .. fmt(rate) .. "/s"
                    pMin.Text = "+" .. fmt(rate * 60)
                    pHour.Text = "+" .. fmt(rate * 3600)
                    pDay.Text = "+" .. fmt(rate * 86400)
                    pWeek.Text = "+" .. fmt(rate * 604800)
                    pMonth.Text = "+" .. fmt(rate * 2592000)
                else
                    rateLbl.Text = "  Ganho: —"
                    pMin.Text, pHour.Text, pDay.Text, pWeek.Text, pMonth.Text =
                        "—", "—", "—", "—", "—"
                end

                if calcReq then
                    local need = calcReq - s
                    if need <= 0 then
                        farmUI.need.Text = "  Faltam: 0"
                        farmUI.eta.Text = "  Pronto para rebirthar"
                    else
                        farmUI.need.Text = "  Faltam: " .. fmt(need)
                        farmUI.eta.Text = "  Tempo: " .. (calcRate > 0 and fmtTime(need / calcRate) or "—")
                    end
                end
            end)
        end
    end)

    --=========== PING ===========
    task.spawn(function()
        while Running do
            task.wait(0.5)
            if running then
                local p = getPing()
                if not p then
                    pingLbl.Text = "  Ping: n/d"
                    if CONFIG.PingAdjust then gov.level = 1 end
                else
                    local now = os.clock()
                    if CONFIG.PingAdjust then
                        if p >= 450 then
                            gov.level, gov.lastDown, gov.okSince = 0.15, now, nil
                        elseif p >= 220 then
                            gov.okSince = nil
                            if now - gov.lastDown > 2 and gov.level > 0.15 then
                                gov.level = math.max(0.15, gov.level - 0.2)
                                gov.lastDown = now
                            end
                        elseif p <= 140 then
                            gov.okSince = gov.okSince or now
                            if now - gov.okSince > 4 and gov.level < 1 then
                                gov.level = math.min(1, gov.level + 0.2)
                                gov.okSince = now
                            end
                        else
                            gov.okSince = nil
                        end
                    else
                        gov.level = 1
                    end
                    pingLbl.Text = ("  Ping: %dms%s"):format(math.floor(p),
                        (CONFIG.PingAdjust and gov.level < 1) and (" · " .. math.floor(gov.level * 100) .. "%") or "")
                end
            end
        end
    end)

    --=========== AUTO ESCALADA ===========
    task.spawn(function()
        while Running do
            task.wait(0.5)
            if running and CONFIG.Mode == "auto" then
                local rate = rateOver()
                local now = os.clock()
                if now - auto.lastChange >= 2.5 then
                    if rate > auto.bestRate * 1.03 then
                        auto.bestRate, auto.bestIdx = rate, auto.idx
                        if auto.idx < #LADDER then
                            auto.idx = auto.idx + 1
                            CONFIG.Delay, CONFIG.Burst = LADDER[auto.idx][1], LADDER[auto.idx][2]
                        end
                        auto.lastChange = now
                    elseif rate < auto.bestRate * 0.85 and auto.idx > 1 then
                        auto.idx = auto.bestIdx
                        CONFIG.Delay, CONFIG.Burst = LADDER[auto.idx][1], LADDER[auto.idx][2]
                        auto.lastChange = now
                    elseif auto.idx < #LADDER then
                        auto.idx = auto.idx + 1
                        CONFIG.Delay, CONFIG.Burst = LADDER[auto.idx][1], LADDER[auto.idx][2]
                        auto.lastChange = now
                    else
                        auto.lastChange = now
                    end
                end
            end
        end
    end)

    UIS.InputBegan:Connect(function(i, gp)
        if gp then return end
        if i.KeyCode == Enum.KeyCode.F then toggleFarm() end
    end)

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
    log("painel pronto.")

    _G.__VXMAS = { Destroy = function()
        Running = false
        running = false
        AR.on = false
        LO.on = false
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
