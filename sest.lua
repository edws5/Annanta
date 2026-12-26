--[[ Fast Rep + Calculadora | Muscle Legends
     Executa no executor, senta numa máquina e liga.
     Tecla F = ligar/desligar
]]

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local Stats   = game:GetService("Stats")
local LP      = Players.LocalPlayer

local CONFIG = {
    Key   = Enum.KeyCode.F,
    Delay = 0.05,
    Burst = 2,
    Range = 80,
    Mode  = "auto",
    PingAdjust = true,
    PingHigh = 220,
    PingPanic = 450,
    PingOk = 140,
}

local running, reps, seat, remote = false, 0, nil, nil
local strengthObj, lastScan, samples = nil, 0, {}

-- // Remote -------------------------------------------------------------
local function getRemote()
    local r = LP:FindFirstChild("muscleEvent")
    if r and r:IsA("RemoteEvent") then return r end
    for _, v in ipairs(LP:GetChildren()) do
        if v:IsA("RemoteEvent") and v.Name:lower():find("muscle") then return v end
    end
end

-- // Máquinas -----------------------------------------------------------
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

-- // Força --------------------------------------------------------------
local function findStrength()
    for _, n in ipairs({ "leaderstats", "Stats", "stats", "TrainingStats", "PlayerStats" }) do
        local c = LP:FindFirstChild(n)
        if c then
            local v = c:FindFirstChild("Strength") or c:FindFirstChild("strength")
            if v and v:IsA("ValueBase") then return v end
        end
    end
    for _, v in ipairs(LP:GetDescendants()) do
        if v.Name:lower() == "strength" and v:IsA("ValueBase") then return v end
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
        strengthObj = findStrength()
        if strengthObj then return strengthObj.Value end
    end
    local a = LP:GetAttribute("Strength")
    return type(a) == "number" and a or nil
end

-- // Ping ---------------------------------------------------------------
local function getPing()
    local ok, v = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and v or nil
end

-- // Formatação ---------------------------------------------------------
local function fmtInt(n)
    local s = tostring(math.floor(n + 0.5))
    if s:find("e") then return s end
    return ((s:reverse():gsub("(%d%d%d)", "%1."):reverse()):gsub("%.$", ""))
end

local UNITS = {
    { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" },
    { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" },
}

local function fmt(n)
    for _, u in ipairs(UNITS) do
        if n >= u[1] then
            local v = n / u[1]
            local pat = v >= 100 and "%.1f" or "%.2f"
            return (("%s%s"):format((pat):format(v):gsub("%.", ","), u[2]))
        end
    end
    return fmtInt(n)
end

local function fmtRate(n)
    if n >= 1 then return fmt(n) end
    return (("%.2f"):format(n):gsub("%.", ","))
end

-- // UI -----------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "FastRepUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(210, 390)
panel.Position = UDim2.new(0, 24, 0, 70)
panel.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui

Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(60, 60, 70)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
title.BorderSizePixel = 0
title.Text = "  FAST REP"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(235, 235, 240)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 16)
status.Position = UDim2.fromOffset(10, 34)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(150, 150, 160)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Desligado"
status.Parent = panel

local function say(t, color)
    status.Text = t
    status.TextColor3 = color or Color3.fromRGB(150, 150, 160)
end

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(1, -20, 0, 34)
btn.Position = UDim2.fromOffset(10, 56)
btn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
btn.BorderSizePixel = 0
btn.Font = Enum.Font.GothamBold
btn.TextSize = 13
btn.TextColor3 = Color3.fromRGB(240, 240, 245)
btn.Text = "LIGAR  (F)"
btn.Parent = panel
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

local dRow = Instance.new("Frame")
dRow.Size = UDim2.new(1, -20, 0, 24)
dRow.Position = UDim2.fromOffset(10, 98)
dRow.BackgroundTransparency = 1
dRow.Parent = panel

local function chip(text, x, cb)
    local c = Instance.new("TextButton")
    c.Size = UDim2.fromOffset(43, 24)
    c.Position = UDim2.fromOffset(x, 0)
    c.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    c.BorderSizePixel = 0
    c.Font = Enum.Font.GothamBold
    c.TextSize = 11
    c.TextColor3 = Color3.fromRGB(200, 200, 210)
    c.Text = text
    c.Parent = dRow
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 5)
    c.MouseButton1Click:Connect(cb)
    return c
end

-- // Governador de ping -------------------------------------------------
local gov = { level = 1, lastDown = 0, okSince = nil }

local LADDER = {
    { 0.05, 2 }, { 0.03, 3 }, { 0.02, 4 },
    { 0.01, 6 }, { 0.00, 8 }, { 0.00, 12 },
}
local auto = { idx = 1, bestIdx = 1, bestRate = 0, lastChange = 0 }

local chips = {}
local autoChip

local function paint(manualIdx)
    for j, c in ipairs(chips) do
        c.BackgroundColor3 = (CONFIG.Mode == "manual" and j == manualIdx)
            and Color3.fromRGB(70, 110, 190)
            or Color3.fromRGB(38, 38, 44)
    end
    autoChip.BackgroundColor3 = (CONFIG.Mode == "auto")
        and Color3.fromRGB(60, 150, 110)
        or Color3.fromRGB(38, 38, 44)
end

local function applyStep(i)
    CONFIG.Delay, CONFIG.Burst = LADDER[i][1], LADDER[i][2]
end

autoChip = chip("Auto", 0, function()
    CONFIG.Mode = "auto"
    auto.idx, auto.bestIdx, auto.bestRate = 1, 1, 0
    auto.lastChange = os.clock() + 2.5
    applyStep(1)
    samples = {}
    paint(1)
    say("Auto: calibrando...", Color3.fromRGB(120, 220, 160))
end)

local manual = { { "Rápido", 0.05, 2 }, { "Médio", 0.10, 1 }, { "Seguro", 0.25, 1 } }
for i, p in ipairs(manual) do
    chips[i] = chip(p[1], i * 47, function()
        CONFIG.Mode = "manual"
        CONFIG.Delay, CONFIG.Burst = p[2], p[3]
        paint(i)
        say(("Delay %.2fs | Burst %d"):format(p[2], p[3]))
    end)
end
paint(1)
autoChip.BackgroundColor3 = Color3.fromRGB(60, 150, 110)

local mach = Instance.new("TextLabel")
mach.Size = UDim2.new(1, -20, 0, 16)
mach.Position = UDim2.fromOffset(10, 128)
mach.BackgroundTransparency = 1
mach.Font = Enum.Font.Gotham
mach.TextSize = 11
mach.TextColor3 = Color3.fromRGB(130, 130, 140)
mach.TextXAlignment = Enum.TextXAlignment.Left
mach.Text = "Máquina: buscando..."
mach.Parent = panel

local pingLbl = Instance.new("TextLabel")
pingLbl.Size = UDim2.new(1, -20, 0, 16)
pingLbl.Position = UDim2.fromOffset(10, 146)
pingLbl.BackgroundTransparency = 1
pingLbl.Font = Enum.Font.Gotham
pingLbl.TextSize = 11
pingLbl.TextColor3 = Color3.fromRGB(130, 130, 140)
pingLbl.TextXAlignment = Enum.TextXAlignment.Left
pingLbl.Text = "Ping: —"
pingLbl.Parent = panel

local refresh = Instance.new("TextButton")
refresh.Size = UDim2.new(1, -20, 0, 24)
refresh.Position = UDim2.fromOffset(10, 166)
refresh.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
refresh.BorderSizePixel = 0
refresh.Font = Enum.Font.Gotham
refresh.TextSize = 11
refresh.TextColor3 = Color3.fromRGB(210, 210, 220)
refresh.Text = "Atualizar máquina"
refresh.Parent = panel
Instance.new("UICorner", refresh).CornerRadius = UDim.new(0, 5)

local pingBtn = Instance.new("TextButton")
pingBtn.Size = UDim2.new(1, -20, 0, 22)
pingBtn.Position = UDim2.fromOffset(10, 194)
pingBtn.BackgroundColor3 = Color3.fromRGB(38, 90, 62)
pingBtn.BorderSizePixel = 0
pingBtn.Font = Enum.Font.Gotham
pingBtn.TextSize = 11
pingBtn.TextColor3 = Color3.fromRGB(225, 235, 228)
pingBtn.Text = "Ajuste por ping: LIGADO"
pingBtn.Parent = panel
Instance.new("UICorner", pingBtn).CornerRadius = UDim.new(0, 5)

pingBtn.MouseButton1Click:Connect(function()
    CONFIG.PingAdjust = not CONFIG.PingAdjust
    if not CONFIG.PingAdjust then
        gov.level = 1
        pingBtn.Text = "Ajuste por ping: DESLIGADO"
        pingBtn.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
    else
        pingBtn.Text = "Ajuste por ping: LIGADO"
        pingBtn.BackgroundColor3 = Color3.fromRGB(38, 90, 62)
    end
end)

local sep = Instance.new("Frame")
sep.Size = UDim2.new(1, -20, 0, 1)
sep.Position = UDim2.fromOffset(10, 220)
sep.BackgroundColor3 = Color3.fromRGB(55, 55, 64)
sep.BorderSizePixel = 0
sep.Parent = panel

local function label(text, y, size, color, bold)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -20, 0, size)
    l.Position = UDim2.fromOffset(10, y)
    l.BackgroundTransparency = 1
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    l.TextSize = 10
    l.TextColor3 = color
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = panel
    return l
end

label("CALCULADORA", 226, 14, Color3.fromRGB(120, 160, 230), true)
local nowLbl  = label("Força: n/d", 242, 16, Color3.fromRGB(235, 235, 240), true)
local rateLbl = label("Ganho: —", 260, 16, Color3.fromRGB(120, 220, 140), true)

local function projRow(text, y)
    label(text, y, 16, Color3.fromRGB(150, 150, 160))
    local v = Instance.new("TextLabel")
    v.Size = UDim2.new(0, 110, 0, 16)
    v.Position = UDim2.new(1, -120, 0, y)
    v.BackgroundTransparency = 1
    v.Font = Enum.Font.Gotham
    v.TextSize = 10
    v.TextColor3 = Color3.fromRGB(200, 200, 210)
    v.TextXAlignment = Enum.TextXAlignment.Right
    v.Text = "—"
    v.Parent = panel
    return v
end

local pMin  = projRow("Em 1 minuto", 284)
local pHour = projRow("Em 1 hora", 302)
local pDay  = projRow("Em 1 dia", 320)
local pWeek = projRow("Em 7 dias", 338)

label("Projeção linear — ignora rebirth e\nretorno decrescente.", 358, 24, Color3.fromRGB(110, 110, 120))

do
    local dragging, start, origin
    title.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, start, origin = true, i.Position, panel.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            panel.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- // Taxa ---------------------------------------------------------------
local function rateOver(win)
    local now = os.clock()
    while #samples > 1 and now - samples[1][1] > 5 do
        table.remove(samples, 1)
    end
    if #samples < 2 then return 0 end
    local f, l = samples[1], samples[#samples]
    local dt = l[1] - f[1]
    if dt < math.min(0.4, win) then return 0 end
    return math.max(0, (l[2] - f[2]) / dt)
end

local function sample()
    local s = getStrength()
    if not s then
        nowLbl.Text = "Força: n/d"
        return
    end
    nowLbl.Text = "Força: " .. fmt(s)
    table.insert(samples, { os.clock(), s })

    local rate = rateOver(5)
    if rate > 0 then
        rateLbl.Text = "Ganho: " .. fmtRate(rate) .. "/s"
        pMin.Text  = "+" .. fmt(rate * 60)
        pHour.Text = "+" .. fmt(rate * 3600)
        pDay.Text  = "+" .. fmt(rate * 86400)
        pWeek.Text = "+" .. fmt(rate * 604800)
    else
        rateLbl.Text = "Ganho: —"
        pMin.Text, pHour.Text, pDay.Text, pWeek.Text = "—", "—", "—", "—"
    end
end

task.spawn(function()
    while true do
        task.wait(0.2)
        pcall(sample)
    end
end)

-- // Governador ---------------------------------------------------------
local function eff()
    local lv = math.clamp(gov.level, 0.15, 1)
    return CONFIG.Delay / lv, math.max(1, math.floor(CONFIG.Burst * lv))
end

task.spawn(function()
    while true do
        task.wait(0.5)
        if running then
            local p = getPing()
            if not p then
                pingLbl.Text = "Ping: n/d"
                pingLbl.TextColor3 = Color3.fromRGB(130, 130, 140)
                if CONFIG.PingAdjust then gov.level = 1 end
            else
                if CONFIG.PingAdjust then
                    local now = os.clock()
                    if p >= CONFIG.PingPanic then
                        gov.level = 0.15
                        gov.lastDown = now
                        gov.okSince = nil
                    elseif p >= CONFIG.PingHigh then
                        gov.okSince = nil
                        if now - gov.lastDown > 2 and gov.level > 0.15 then
                            gov.level = math.max(0.15, gov.level - 0.2)
                            gov.lastDown = now
                        end
                    elseif p <= CONFIG.PingOk then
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

                local tag
                if not CONFIG.PingAdjust then
                    tag = " · fixo"
                elseif gov.level < 1 then
                    tag = " · reduzido a " .. math.floor(gov.level * 100) .. "%"
                else
                    tag = " · cheio"
                end
                pingLbl.Text = ("Ping: %dms%s"):format(math.floor(p), tag)
                pingLbl.TextColor3 = (CONFIG.PingAdjust and gov.level < 1)
                    and Color3.fromRGB(230, 190, 110)
                    or Color3.fromRGB(120, 220, 140)
            end
        end
    end
end)

-- // Escalada do Auto ---------------------------------------------------
task.spawn(function()
    while true do
        task.wait(0.5)
        if running and CONFIG.Mode == "auto" then
            local rate = rateOver(2.5)
            local now = os.clock()
            if now - auto.lastChange >= 2.5 then
                if getStrength() == nil then
                    say("Auto: sem leitura de força", Color3.fromRGB(230, 190, 110))
                elseif rate > auto.bestRate * 1.03 then
                    auto.bestRate, auto.bestIdx = rate, auto.idx
                    if auto.idx < #LADDER then
                        auto.idx += 1
                        applyStep(auto.idx)
                        auto.lastChange = now
                        say(("Auto: subindo (%d/frame)"):format(CONFIG.Burst), Color3.fromRGB(120, 220, 160))
                    else
                        auto.lastChange = now
                        say("Auto: no teto", Color3.fromRGB(120, 220, 160))
                    end
                elseif rate < auto.bestRate * 0.85 then
                    auto.idx = auto.bestIdx
                    applyStep(auto.idx)
                    auto.lastChange = now
                    say(("Auto: saturou, voltando a %d/frame"):format(CONFIG.Burst), Color3.fromRGB(230, 190, 110))
                elseif auto.idx < #LADDER then
                    auto.idx += 1
                    applyStep(auto.idx)
                    auto.lastChange = now
                else
                    auto.lastChange = now
                end
            end
        end
    end
end)

-- // Loop ---------------------------------------------------------------
local function fire()
    if not remote or not remote.Parent then
        remote = getRemote()
        if not remote then return end
    end
    for _ = 1, select(2, eff()) do
        pcall(remote.FireServer, remote, "rep", seat)
        reps += 1
    end
end

local function loop()
    while running do
        if not seat or not seat.Parent then
            seat = nearestSeat()
            mach.Text = seat and "Máquina: " .. seat.Parent.Name or "Máquina: nenhuma por perto"
        end
        if seat then
            fire()
            if CONFIG.Mode == "manual" then
                say(("Ativo | %d reps"):format(reps), Color3.fromRGB(120, 220, 140))
            end
        else
            say("Sem máquina no alcance", Color3.fromRGB(230, 190, 110))
        end
        task.wait(select(1, eff()))
    end
end

local function toggle()
    running = not running
    if running then
        remote = getRemote()
        if not remote then
            running = false
            say("muscleEvent não encontrado", Color3.fromRGB(230, 120, 120))
            return
        end
        samples = {}
        gov.level, gov.lastDown, gov.okSince = 1, 0, nil
        if CONFIG.Mode == "auto" then
            auto.idx, auto.bestIdx, auto.bestRate = 1, 1, 0
            auto.lastChange = os.clock() + 2.5
            applyStep(1)
            say("Auto: calibrando...", Color3.fromRGB(120, 220, 160))
        end
        seat = nearestSeat()
        mach.Text = seat and "Máquina: " .. seat.Parent.Name or "Máquina: nenhuma por perto"
        btn.Text = "DESLIGAR  (F)"
        btn.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
        task.spawn(loop)
    else
        btn.Text = "LIGAR  (F)"
        btn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
        pingLbl.Text = "Ping: —"
        say(("Parado | %d reps"):format(reps))
    end
end

btn.MouseButton1Click:Connect(toggle)
refresh.MouseButton1Click:Connect(function()
    seat = nearestSeat()
    mach.Text = seat and "Máquina: " .. seat.Parent.Name or "Máquina: nenhuma por perto"
end)
UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == CONFIG.Key then toggle() end
end)
