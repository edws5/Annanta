local urls = {
    "https://cdn.jsdelivr.net/gh/edws5/Annanta@main/sest.lua",
    "https://raw.githubusercontent.com/edws5/Annanta/main/sest.lua",
    "https://raw.githack.com/edws5/Annanta/main/sest.lua",
    "https://gitcdn.link/repo/edws5/Annanta/main/sest.lua",
}

local function fetch(u)
    local bust = u .. (u:find("?") and "&" or "?") .. "t=" .. os.time()
    if type(request) == "function" then
        local ok, r = pcall(request, {
            Url = bust,
            Method = "GET",
            Headers = { ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" },
        })
        if ok and type(r) == "table" and type(r.Body) == "string" and #r.Body > 300 then
            return r.Body
        end
    end
    local ok2, r2 = pcall(function() return game:HttpGet(bust, true) end)
    if ok2 and type(r2) == "string" and #r2 > 300 then return r2 end
    return nil
end

local function runAll()
    for pass = 1, 3 do
        for _, u in ipairs(urls) do
            local src = fetch(u)
            if src then
                local f, err = loadstring(src)
                if f then
                    local ok = pcall(f)
                    if ok then return true end
                else
                    warn("[Venice] sintaxe: " .. tostring(err))
                end
            end
        end
        task.wait(pass * 1.5)
    end
    return false
end

if runAll() then return end

local h = (function() local a, b = pcall(gethui) if a and b then return b end return game:GetService("CoreGui") end)()
local gui = Instance.new("ScreenGui")
gui.Name = "VeniceLoader"
gui.Parent = h

local box = Instance.new("Frame")
box.Size = UDim2.fromOffset(300, 130)
box.Position = UDim2.new(0.5, 0, 0.5, 0)
box.AnchorPoint = Vector2.new(0.5, 0.5)
box.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
box.BorderSizePixel = 0
box.Parent = gui
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
local st = Instance.new("UIStroke", box)
st.Color = Color3.fromRGB(90, 40, 40)

local msg = Instance.new("TextLabel")
msg.Size = UDim2.new(1, -24, 0, 54)
msg.Position = UDim2.fromOffset(12, 10)
msg.BackgroundTransparency = 1
msg.Font = Enum.Font.Gotham
msg.TextSize = 12
msg.TextWrapped = true
msg.TextXAlignment = Enum.TextXAlignment.Left
msg.TextYAlignment = Enum.TextYAlignment.Top
msg.TextColor3 = Color3.fromRGB(230, 210, 210)
msg.Text = "Não consegui baixar o arquivo (rede/503).\nOs 4 espelhos falharam."
msg.Parent = box

local retry = Instance.new("TextButton")
retry.Size = UDim2.new(1, -24, 0, 34)
retry.Position = UDim2.fromOffset(12, 76)
retry.BackgroundColor3 = Color3.fromRGB(60, 110, 72)
retry.BorderSizePixel = 0
retry.Font = Enum.Font.GothamBold
retry.TextSize = 13
retry.TextColor3 = Color3.fromRGB(240, 245, 240)
retry.Text = "TENTAR DE NOVO"
retry.Parent = box
Instance.new("UICorner", retry).CornerRadius = UDim.new(0, 7)

retry.MouseButton1Click:Connect(function()
    retry.Text = "tentando..."
    retry.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    if runAll() then
        gui:Destroy()
    else
        retry.Text = "TENTAR DE NOVO"
        retry.BackgroundColor3 = Color3.fromRGB(60, 110, 72)
        msg.Text = "Ainda falhando. Espere 1 minuto e toque de novo."
    end
end)
