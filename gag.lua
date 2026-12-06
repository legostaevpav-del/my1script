local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
if not LP then return end

local GENV = (getgenv and getgenv()) or _G
GENV.GAG = GENV.GAG or {binds={}, settings={fly_speed=90, esp_color=Color3.fromRGB(0,255,140), fly_max=99999, fly_min=20}}
local S = GENV.GAG.settings

local function inside(obj, root) if not root then return false end local ok, res = pcall(function() return obj:IsDescendantOf(root) end) return ok and res end

local Weather = { original = nil, disabled_particles = {} }
local P_CLASSES = { "ParticleEmitter", "Smoke", "Fire", "Sparkles", "Trail", "Beam" }
function Weather:save()
    if self.original then return end
    self.original = { Brightness=Lighting.Brightness, ClockTime=Lighting.ClockTime, FogEnd=Lighting.FogEnd, FogColor=Lighting.FogColor, Ambient=Lighting.Ambient, OutdoorAmbient=Lighting.OutdoorAmbient }
end
function Weather:clear()
    self:save()
    self.disabled_particles = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local is_p = false
        for _, cls in ipairs(P_CLASSES) do if obj:IsA(cls) then is_p = true break end end
        if is_p and not inside(obj, LP.Character) and not inside(obj, LP:FindFirstChild("Backpack")) then
            local we = true
            pcall(function() we = obj.Enabled end)
            pcall(function() obj.Enabled = false end)
            table.insert(self.disabled_particles, { obj = obj, was_enabled = we })
        end
    end
    Lighting.Brightness = 3
    Lighting.ClockTime = 12
    Lighting.FogEnd = 100000
    Lighting.FogColor = Color3.fromRGB(200,220,255)
    Lighting.Ambient = Color3.fromRGB(90,90,100)
    Lighting.OutdoorAmbient = Color3.fromRGB(160,180,200)
    local atm = Lighting:FindFirstChildOfClass("Atmosphere")
    if atm then atm.Density = 0 atm.Haze = 0 end
end
function Weather:restore()
    if not self.original then return end
    for k, v in pairs(self.original) do pcall(function() Lighting[k] = v end) end
    for _, e in ipairs(self.disabled_particles) do if e.obj and e.obj.Parent then pcall(function() e.obj.Enabled = e.was_enabled end) end end
    self.disabled_particles = {}
    self.original = nil
end

local Fly = { active = false, bv = nil, bg = nil, conn = nil }
function Fly:start()
    if self.active then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    hum.PlatformStand = true
    self.bv = Instance.new("BodyVelocity", hrp)
    self.bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    self.bg = Instance.new("BodyGyro", hrp)
    self.bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    self.bg.P = 1e4 self.bg.D = 500 self.bg.CFrame = hrp.CFrame
    self.active = true
    self.conn = RunService.RenderStepped:Connect(function()
        local cam = Workspace.CurrentCamera
        local move = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0,1,0) end
        if move.Magnitude > 0 then move = move.Unit * S.fly_speed end
        self.bv.Velocity = move
        self.bg.CFrame = CFrame.new(hrp.Position) * cam.CFrame.Rotation
    end)
end
function Fly:stop()
    if not self.active then return end
    self.conn:Disconnect()
    if self.bv then self.bv:Destroy() end
    if self.bg then self.bg:Destroy() end
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
    self.active = false
end
function Fly:toggle() if self.active then self:stop() else self:start() end end

local Noclip = { active = false }
function Noclip:toggle()
    self.active = not self.active
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = not self.active end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = self.active end
end

local ESP = { active = false, hs = {} }
function ESP:toggle()
    self.active = not self.active
    if not self.active then
        for c, h in pairs(self.hs) do h:Destroy() end
        self.hs = {}
        return
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local h = Instance.new("Highlight", p.Character)
            h.FillColor = S.esp_color h.OutlineColor = S.esp_color h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            self.hs[p.Character] = h
        end
    end
end

local function mk(t, p, props)
    local o = Instance.new(t)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = p
    return o
end

local gui = Instance.new("ScreenGui")
gui.Name = "GAG_Menu" gui.ResetOnSpawn = false gui.DisplayOrder = 99999 gui.IgnoreGuiInset = true
gui.Parent = (pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui")) or LP:WaitForChild("PlayerGui")

local main = mk("Frame", gui, {Size=UDim2.fromOffset(480,520), Position=UDim2.new(0.5,-240,0.5,-260), BackgroundColor3=Color3.fromRGB(10,10,12)})
Instance.new("UICorner", main).CornerRadius = UDim.new(0,10)
local st = Instance.new("UIStroke", main) st.Color = Color3.fromRGB(255,0,0) st.Thickness = 2

local title = mk("Frame", main, {Size=UDim2.new(1,0,0,36), BackgroundColor3=Color3.fromRGB(18,18,22)})
Instance.new("UICorner", title).CornerRadius = UDim.new(0,10)
mk("TextLabel", title, {Size=UDim2.new(1,-80,1,0), BackgroundTransparency=1, Text="  GAG PANEL", TextColor3=Color3.fromRGB(245,197,66), Font=Enum.Font.GothamBold, TextSize=14, TextXAlignment=Enum.TextXAlignment.Left})
local close = mk("TextButton", title, {Size=UDim2.fromOffset(24,24), Position=UDim2.new(1,-30,0.5,-12), BackgroundColor3=Color3.fromRGB(28,28,34), Text="X", TextColor3=Color3.fromRGB(140,140,150), Font=Enum.Font.GothamBold, TextSize=12})
Instance.new("UICorner", close).CornerRadius = UDim.new(0,6)
close.MouseButton1Click:Connect(function() gui.Enabled = false end)

local side = mk("Frame", main, {Size=UDim2.new(0,130,1,-36), Position=UDim2.fromOffset(0,36), BackgroundColor3=Color3.fromRGB(18,18,22)})
local cont = mk("Frame", main, {Size=UDim2.new(1,-130,1,-36), Position=UDim2.fromOffset(130,36), BackgroundColor3=Color3.fromRGB(22,22,26)})

local tabs = { Main = mk("ScrollingFrame", cont, {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=4, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, Visible=true}), ESP = mk("ScrollingFrame", cont, {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=4, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, Visible=false}), Weather = mk("ScrollingFrame", cont, {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=4, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, Visible=false}) }
for _, t in pairs(tabs) do mk("UIListLayout", t, {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}) mk("UIPadding", t, {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10), PaddingTop=UDim.new(0,10), PaddingBottom=UDim.new(0,10)}) end

local btns = {}
local function sel(n) for i, t in pairs(tabs) do t.Visible = (i == n) end for i, b in pairs(btns) do b.BackgroundColor3 = (i == n) and Color3.fromRGB(28,28,34) or Color3.fromRGB(18,18,22) b.TextColor3 = (i == n) and Color3.fromRGB(245,197,66) or Color3.fromRGB(140,140,150) end end
for i, n in ipairs({"Main", "ESP", "Weather"}) do
    local b = mk("TextButton", side, {Size=UDim2.new(1,-16,0,36), Position=UDim2.fromOffset(8, 8+(i-1)*42), BackgroundColor3=Color3.fromRGB(18,18,22), Text=n, TextColor3=Color3.fromRGB(140,140,150), Font=Enum.Font.GothamBold, TextSize=13})
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)
    b.MouseButton1Click:Connect(function() sel(n) end) btns[n] = b
end

local bindingTarget = nil

local function row(p, t, f, cb)
    local r = mk("Frame", p, {Size=UDim2.new(1,0,0,44), BackgroundColor3=Color3.fromRGB(28,28,34)})
    Instance.new("UICorner", r).CornerRadius = UDim.new(0,8)
    local pd = Instance.new("UIPadding", r) pd.PaddingLeft = UDim.new(0,12) pd.PaddingRight = UDim.new(0,8)
    mk("TextLabel", r, {Size=UDim2.new(0,100,1,0), BackgroundTransparency=1, Text=t, TextColor3=Color3.fromRGB(230,230,235), Font=Enum.Font.GothamBold, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left})
    local b = mk("TextButton", r, {Size=UDim2.fromOffset(45,26), Position=UDim2.new(0,100,0.5,-13), BackgroundColor3=Color3.fromRGB(28,28,34), Text="OFF", TextColor3=Color3.fromRGB(140,140,150), Font=Enum.Font.GothamBold, TextSize=11})
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)
    b.MouseButton1Click:Connect(function() cb() local on = false if f == "fly" then on = Fly.active elseif f == "esp" then on = ESP.active elseif f == "noclip" then on = Noclip.active end b.Text = on and "ON" or "OFF" b.BackgroundColor3 = on and Color3.fromRGB(60,170,100) or Color3.fromRGB(28,28,34) end)
    local bd = mk("TextButton", r, {Size=UDim2.fromOffset(100,26), Position=UDim2.new(1,-108,0.5,-13), BackgroundColor3=Color3.fromRGB(22,22,26), Text="Bind: —", TextColor3=Color3.fromRGB(140,140,150), Font=Enum.Font.Gotham, TextSize=11})
    Instance.new("UICorner", bd).CornerRadius = UDim.new(0,6)
    if GENV.GAG.binds[f] then bd.Text = "Bind: " .. GENV.GAG.binds[f].Name end
    bd.MouseButton1Click:Connect(function() bindingTarget = f bd.Text = "Нажми..." end)
    return r
end

local function section(p, t)
    mk("TextLabel", p, {Size=UDim2.new(1,0,0,22), BackgroundTransparency=1, Text=t, TextColor3=Color3.fromRGB(245,197,66), Font=Enum.Font.GothamBold, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left})
end

section(tabs.Main, "MOVEMENT")
row(tabs.Main, "Fly", "fly", function() Fly:toggle() end)
row(tabs.Main, "Noclip", "noclip", function() Noclip:toggle() end)

local sp = mk("Frame", tabs.Main, {Size=UDim2.new(1,0,0,74), BackgroundColor3=Color3.fromRGB(28,28,34)})
Instance.new("UICorner", sp).CornerRadius = UDim.new(0,8)
local spd = Instance.new("UIPadding", sp) spd.PaddingLeft = UDim.new(0,12) spd.PaddingRight = UDim.new(0,12) spd.PaddingTop = UDim.new(0,6)
mk("TextLabel", sp, {Size=UDim2.new(1,0,0,18), BackgroundTransparency=1, Text="Fly Speed", TextColor3=Color3.fromRGB(140,140,150), Font=Enum.Font.GothamBold, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left})

local tb = mk("TextBox", sp, {Size=UDim2.fromOffset(80,22), Position=UDim2.new(1,-80,0,0), BackgroundColor3=Color3.fromRGB(22,22,26), Text=tostring(S.fly_speed), TextColor3=Color3.fromRGB(245,197,66), Font=Enum.Font.GothamBold, TextSize=12, ClearTextOnFocus=false})
local sliderBg = mk("Frame", sp, {Size=UDim2.new(1,-10,0,6), Position=UDim2.fromOffset(0,38), BackgroundColor3=Color3.fromRGB(22,22,26)})
Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(0,3)
local knob = mk("Frame", sliderBg, {Size=UDim2.fromOffset(14,14), BackgroundColor3=Color3.fromRGB(245,197,66)})
Instance.new("UICorner", knob).CornerRadius = UDim.new(1,0)

local function set_knob()
    local rel = math.clamp((S.fly_speed - S.fly_min) / (S.fly_max - S.fly_min), 0, 1)
    knob.Position = UDim2.new(rel, -7, 0.5, -7)
end
set_knob()

local function apply()
    local v = tonumber(tb.Text)
    if v then v = math.clamp(math.floor(v), S.fly_min, S.fly_max) S.fly_speed = v tb.Text = tostring(v) set_knob() end
end
tb.FocusLost:Connect(apply)

local drag = false
sliderBg.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = true end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end end)
UIS.InputChanged:Connect(function(i)
    if drag and i.UserInputType == Enum.UserInputType.MouseMovement then
        local rel = math.clamp((i.Position.X - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
        local v = math.floor(S.fly_min + rel * (S.fly_max - S.fly_min))
        S.fly_speed = v tb.Text = tostring(v) knob.Position = UDim2.new(rel, -7, 0.5, -7)
    end
end)

section(tabs.ESP, "VISUALS")
row(tabs.ESP, "ESP", "esp", function() ESP:toggle() end)

section(tabs.Weather, "WEATHER")
local wc = mk("TextButton", tabs.Weather, {Size=UDim2.new(1,0,0,40), BackgroundColor3=Color3.fromRGB(60,170,100), Text="Clear Weather", TextColor3=Color3.fromRGB(255,255,255), Font=Enum.Font.GothamBold, TextSize=13})
Instance.new("UICorner", wc).CornerRadius = UDim.new(0,6)
wc.MouseButton1Click:Connect(function() Weather:clear() end)
local wr = mk("TextButton", tabs.Weather, {Size=UDim2.new(1,0,0,40), BackgroundColor3=Color3.fromRGB(180,70,70), Text="Restore Weather", TextColor3=Color3.fromRGB(255,255,255), Font=Enum.Font.GothamBold, TextSize=13})
Instance.new("UICorner", wr).CornerRadius = UDim.new(0,6)
wr.MouseButton1Click:Connect(function() Weather:restore() end)

local drag = false local ds, sps
title.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = true ds = i.Position sps = main.Position end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end end)
UIS.InputChanged:Connect(function(i) if drag and i.UserInputType == Enum.UserInputType.MouseMovement then local d = i.Position - ds main.Position = UDim2.new(sps.X.Scale, sps.X.Offset + d.X, sps.Y.Scale, sps.Y.Offset + d.Y) end end)

UIS.InputBegan:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.RightShift and not bindingTarget then
        gui.Enabled = not gui.Enabled return
    end
    
    if bindingTarget then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            GENV.GAG.binds[bindingTarget] = input.KeyCode
            for _, tab in ipairs(tabs) do
                for _, row in ipairs(tab:GetChildren()) do
                    if row:IsA("Frame") then
                        local b = row:FindFirstChildWhichIsA("TextButton")
                        if b and b.Text:sub(1,5) == "Bind:" and b.Parent:FindFirstChildWhichIsA("TextLabel") and b.Parent:FindFirstChildWhichIsA("TextLabel").Text == (bindingTarget == "fly" and "Fly" or bindingTarget == "noclip" and "Noclip" or "ESP") then
                            b.Text = "Bind: " .. input.KeyCode.Name
                        end
                    end
                end
            end
            bindingTarget = nil
        end
        return
    end
    
    if gp then return end
    for f, k in pairs(GENV.GAG.binds) do
        if input.KeyCode == k then
            if f == "fly" then Fly:toggle() end
            if f == "esp" then ESP:toggle() end
            if f == "noclip" then Noclip:toggle() end
        end
    end
end)

print("[GAG] Loaded successfully!")
