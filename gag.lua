-- language: Lua, file: gag_final_v9.lua, target: Roblox client (Get A Grip)
-- GAG Final v9: боковые вкладки, тёмная тема, чистая структура под loadstring.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[GAG] no LocalPlayer")
    return
end

local ok_cg, CoreGui = pcall(function() return game:GetService("CoreGui") end)
local parentGui = (ok_cg and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")

local GENV = (getgenv and getgenv()) or _G
GENV.GAG = GENV.GAG or {}
GENV.GAG.binds = GENV.GAG.binds or {}
GENV.GAG.settings = GENV.GAG.settings or {}
local S = GENV.GAG.settings
S.fly_speed = S.fly_speed or 90
S.esp_color = S.esp_color or Color3.fromRGB(0, 255, 140)
S.fly_max = 99999
S.fly_min = 20

-- ============ WEATHER ============
local Weather = { original = nil, disabled_particles = {} }
local PARTICLE_CLASSES = { "ParticleEmitter", "Smoke", "Fire", "Sparkles", "Trail", "Beam" }

local function is_inside(obj, root)
    if not root then return false end
    local ok, res = pcall(function() return obj:IsDescendantOf(root) end)
    return ok and res
end

local function is_inside_any_player(obj)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and is_inside(obj, plr.Character) then
            return true
        end
    end
    return false
end

local function is_inside_vehicle(obj)
    local p = obj.Parent
    while p and p ~= Workspace do
        if p:IsA("Model") and (p:FindFirstChildWhichIsA("VehicleSeat", true) or p:FindFirstChildWhichIsA("Seat", true)) then
            return true
        end
        p = p.Parent
    end
    return false
end

local function is_inside_tool(obj)
    local p = obj.Parent
    while p and p ~= Workspace do
        if p:IsA("Tool") then
            return true
        end
        p = p.Parent
    end
    return false
end

function Weather:save()
    if self.original then return end
    self.original = {
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        FogEnd = Lighting.FogEnd,
        FogColor = Lighting.FogColor,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
    }
end

function Weather:kill_particles()
    self.disabled_particles = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local is_p = false
        for _, cls in ipairs(PARTICLE_CLASSES) do
            if obj:IsA(cls) then
                is_p = true
                break
            end
        end
        if is_p and not is_inside_any_player(obj) and not is_inside_vehicle(obj) and not is_inside_tool(obj) then
            local we = true
            pcall(function()
                we = obj.Enabled
            end)
            pcall(function()
                obj.Enabled = false
            end)
            table.insert(self.disabled_particles, { obj = obj, was_enabled = we })
        end
    end
end

function Weather:set_summer()
    pcall(function() Lighting.Brightness = 3 end)
    pcall(function() Lighting.ClockTime = 12 end)
    pcall(function() Lighting.FogEnd = 100000 end)
    pcall(function() Lighting.FogColor = Color3.fromRGB(200, 220, 255) end)
    pcall(function() Lighting.Ambient = Color3.fromRGB(90, 90, 100) end)
    pcall(function() Lighting.OutdoorAmbient = Color3.fromRGB(160, 180, 200) end)
    
    local atm = Lighting:FindFirstChildOfClass("Atmosphere")
    if atm then
        pcall(function() atm.Density = 0 end)
        pcall(function() atm.Haze = 0 end)
    end
end

function Weather:clear()
    self:save()
    self:kill_particles()
    self:set_summer()
end

function Weather:restore()
    if not self.original then return end
    for k, v in pairs(self.original) do
        pcall(function()
            Lighting[k] = v
        end)
    end
    for _, e in ipairs(self.disabled_particles) do
        if e.obj and e.obj.Parent then
            pcall(function()
                e.obj.Enabled = e.was_enabled
            end)
        end
    end
    self.disabled_particles = {}
    self.original = nil
end

-- ============ FLY ============
local Fly = { active = false, bv = nil, bg = nil, conn = nil }

function Fly:start()
    if self.active then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    
    hum.PlatformStand = true
    
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    
    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    bg.P = 1e4
    bg.D = 500
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp
    
    self.bv = bv
    self.bg = bg
    self.active = true
    
    self.conn = RunService.RenderStepped:Connect(function()
        local cam = Workspace.CurrentCamera
        if not cam then return end
        
        local move = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end
        
        local speed = S.fly_speed
        if move.Magnitude > 0 then move = move.Unit * speed end
        if speed > 10000 and move.Magnitude > 1500 then move = move.Unit * 1500 end
        
        bv.Velocity = move
        bg.CFrame = CFrame.new(hrp.Position) * cam.CFrame.Rotation
    end)
end

function Fly:stop()
    if not self.active then return end
    if self.conn then
        self.conn:Disconnect()
    end
    if self.bv then
        self.bv:Destroy()
    end
    if self.bg then
        self.bg:Destroy()
    end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
    self.active = false
    self.bv = nil
    self.bg = nil
    self.conn = nil
end

function Fly:toggle()
    if self.active then
        self:stop()
    else
        self:start()
    end
end

function Fly:reset_position()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
    local cf
    if spawn then
        cf = CFrame.new(spawn.Position + Vector3.new(0, 5, 0))
    else
        cf = CFrame.new(0, 50, 0)
    end
    hrp.CFrame = cf
    if Workspace.CurrentCamera then
        Workspace.CurrentCamera.CFrame = cf
    end
end

-- ============ NOCLIP ============
local Noclip = { active = false, char_conn = nil, heart_conn = nil }

local function apply_noclip(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            pcall(function() part.CanCollide = false end)
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.PlatformStand = true end)
    end
end

local function clear_noclip(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            pcall(function() part.CanCollide = true end)
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.PlatformStand = false end)
    end
end

function Noclip:start()
    if self.active then return end
    self.active = true
    apply_noclip(LocalPlayer.Character)
    self.char_conn = LocalPlayer.CharacterAdded:Connect(function(c)
        task.wait(0.5)
        if self.active then
            apply_noclip(c)
        end
    end)
    self.heart_conn = task.spawn(function()
        while self.active do
            task.wait(0.5)
            if self.active and LocalPlayer.Character then
                apply_noclip(LocalPlayer.Character)
            end
        end
    end)
end

function Noclip:stop()
    if not self.active then return end
    self.active = false
    if self.char_conn then
        self.char_conn:Disconnect()
        self.char_conn = nil
    end
    if self.heart_conn then
        task.cancel(self.heart_conn)
        self.heart_conn = nil
    end
    clear_noclip(LocalPlayer.Character)
end

function Noclip:toggle()
    if self.active then
        self:stop()
    else
        self:start()
    end
end

-- ============ ESP ============
local ESP = { highlights = {}, conn = nil, enabled = false }

local function makeHighlight(char)
    if not char then return nil end
    local h = Instance.new("Highlight")
    h.Name = "GAG_ESP"
    h.FillColor = S.esp_color
    h.OutlineColor = S.esp_color
    h.FillTransparency = 0.6
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Adornee = char
    h.Parent = char
    return h
end

function ESP:refresh()
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                seen[plr.Character] = true
                if not self.highlights[plr.Character] then
                    self.highlights[plr.Character] = makeHighlight(plr.Character)
                end
            end
        end
    end
    for char, h in pairs(self.highlights) do
        if not seen[char] or not char.Parent then
            pcall(function() h:Destroy() end)
            self.highlights[char] = nil
        end
    end
end

function ESP:start()
    if self.enabled then return end
    self.enabled = true
    self:refresh()
    self.conn = RunService.Heartbeat:Connect(function()
        self:refresh()
    end)
end

function ESP:stop()
    if not self.enabled then return end
    self.enabled = false
    if self.conn then
        self.conn:Disconnect()
    end
    for _, h in pairs(self.highlights) do
        pcall(function() h:Destroy() end)
    end
    self.highlights = {}
    self.conn = nil
end

function ESP:toggle()
    if self.enabled then
        self:stop()
    else
        self:start()
    end
end

function ESP:recolor()
    for _, h in pairs(self.highlights) do
        pcall(function()
            h.FillColor = S.esp_color
            h.OutlineColor = S.esp_color
        end)
    end
end

-- ============ GUI ============
if GENV.GAG.gui and GENV.GAG.gui.Parent then
    GENV.GAG.gui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "GAG_Menu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 99999
gui.IgnoreGuiInset = true
gui.Enabled = true
gui.Parent = parentGui
GENV.GAG.gui = gui

local THEME = {
    bg = Color3.fromRGB(10, 10, 12),
    sidebar = Color3.fromRGB(18, 18, 22),
    panel = Color3.fromRGB(22, 22, 26),
    card = Color3.fromRGB(28, 28, 34),
    accent = Color3.fromRGB(245, 197, 66),
    text = Color3.fromRGB(230, 230, 235),
    text_dim = Color3.fromRGB(140, 140, 150),
    green = Color3.fromRGB(60, 170, 100),
    red = Color3.fromRGB(180, 70, 70),
    stroke = Color3.fromRGB(45, 45, 55),
}

local function newFrame(parent, props)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0
    for k, v in pairs(props) do
        f[k] = v
    end
    f.Parent = parent
    return f
end

local function newText(parent, text, size, color, bold)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextSize = size or 14
    t.TextColor3 = color or THEME.text
    t.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = parent
    return t
end

local function corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = parent
    return c
end

local function stroke(parent, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or THEME.stroke
    s.Thickness = th or 1
    s.Parent = parent
    return s
end

local main = newFrame(gui, {
    Name = "MainFrame",
    Size = UDim2.fromOffset(480, 520),
    Position = UDim2.fromOffset(40, 40),
    BackgroundColor3 = THEME.bg,
})
corner(main, 10)
stroke(main, THEME.stroke, 1)

local titleBar = newFrame(main, {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = THEME.sidebar,
})
corner(titleBar, 10)

local titleCover = newFrame(titleBar, {
    Size = UDim2.new(1, 0, 0, 10),
    Position = UDim2.new(0, 0, 1, -10),
    BackgroundColor3 = THEME.sidebar,
})

local titleText = newText(titleBar, "  GAG PANEL", 14, THEME.accent, true)
titleText.Size = UDim2.new(1, -80, 1, 0)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(24, 24)
closeBtn.Position = UDim2.new(1, -30, 0.5, -12)
closeBtn.BackgroundColor3 = THEME.card
closeBtn.Text = "X"
closeBtn.TextColor3 = THEME.text_dim
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.Parent = titleBar
corner(closeBtn, 6)
closeBtn.MouseButton1Click:Connect(function()
    gui.Enabled = false
end)

local sidebar = newFrame(main, {
    Name = "Sidebar",
    Size = UDim2.new(0, 130, 1, -36),
    Position = UDim2.fromOffset(0, 36),
    BackgroundColor3 = THEME.sidebar,
})
stroke(sidebar, THEME.stroke, 1)

local content = newFrame(main, {
    Name = "Content",
    Size = UDim2.new(1, -130, 1, -36),
    Position = UDim2.fromOffset(130, 36),
    BackgroundColor3 = THEME.panel,
})
stroke(content, THEME.stroke, 1)

local function createTab(name)
    local sf = Instance.new("ScrollingFrame")
    sf.Name = name
    sf.Size = UDim2.fromScale(1, 1)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 4
    sf.ScrollBarImageColor3 = THEME.accent
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible = false
    sf.Parent = content

    local layout = Instance.new("UIListLayout", sf)
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local pad = Instance.new("UIPadding", sf)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)

    return sf
end

local tabs = {
    Main = createTab("Main"),
    ESP = createTab("ESP"),
    Weather = createTab("Weather"),
}

local tabButtons = {}

local function selectTab(name)
    for n, t in pairs(tabs) do
        t.Visible = (n == name)
    end
    for n, b in pairs(tabButtons) do
        if n == name then
            b.BackgroundColor3 = THEME.card
            b.TextColor3 = THEME.accent
        else
            b.BackgroundColor3 = THEME.sidebar
            b.TextColor3 = THEME.text_dim
        end
    end
end

local tabOrder = { "Main", "ESP", "Weather" }
for i, name in ipairs(tabOrder) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 36)
    btn.Position = UDim2.fromOffset(8, 8 + (i - 1) * 42)
    btn.BackgroundColor3 = THEME.sidebar
    btn.Text = name
    btn.TextColor3 = THEME.text_dim
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = sidebar
    corner(btn, 6)
    btn.MouseButton1Click:Connect(function()
        selectTab(name)
    end)
    tabButtons[name] = btn
end

local function section(parent, titleText)
    local s = newText(parent, titleText, 11, THEME.accent, true)
    s.Size = UDim2.new(1, 0, 0, 22)
    s.LayoutOrder = #parent:GetChildren()
    return s
end

local function toggleRow(parent, feature, label, onToggle)
    local row = newFrame(parent, {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 8)

    newText(row, label, 14, THEME.text, true).Size = UDim2.new(0, 140, 1, 0)

    local toggle = Instance.new("TextButton")
    toggle.Size = UDim2.fromOffset(52, 26)
    toggle.Position = UDim2.new(0, 150, 0.5, -13)
    toggle.BackgroundColor3 = THEME.card
    toggle.Text = "OFF"
    toggle.TextColor3 = THEME.text_dim
    toggle.Font = Enum.Font.GothamBold
    toggle.TextSize = 12
    toggle.Parent = row
    corner(toggle, 6)
    stroke(toggle, THEME.stroke, 1)

    toggle.MouseButton1Click:Connect(function()
        onToggle()
        local cur = false
        if feature == "fly" then
            cur = Fly.active
        elseif feature == "esp" then
            cur = ESP.enabled
        elseif feature == "noclip" then
            cur = Noclip.active
        end
        if cur then
            toggle.Text = "ON"
            toggle.BackgroundColor3 = THEME.green
            toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            toggle.Text = "OFF"
            toggle.BackgroundColor3 = THEME.card
            toggle.TextColor3 = THEME.text_dim
        end
    end)

    local bind = Instance.new("TextButton")
    bind.Size = UDim2.fromOffset(100, 26)
    bind.Position = UDim2.new(1, -108, 0.5, -13)
    bind.BackgroundColor3 = THEME.card
    local bindName = "—"
    if GENV.GAG.binds[feature] then
        bindName = GENV.GAG.binds[feature].Name
    end
    bind.Text = "Bind: " .. bindName
    bind.TextColor3 = THEME.text_dim
    bind.Font = Enum.Font.Gotham
    bind.TextSize = 12
    bind.Parent = row
    corner(bind, 6)
    stroke(bind, THEME.stroke, 1)

    bind.MouseButton1Click:Connect(function()
        bind.Text = "waiting..."
        local conn
        conn = UserInputService.InputBegan:Connect(function(i2)
            if i2.UserInputType == Enum.UserInputType.Keyboard then
                GENV.GAG.binds[feature] = i2.KeyCode
                bind.Text = "Bind: " .. i2.KeyCode.Name
                conn:Disconnect()
            end
        end)
    end)

    row.LayoutOrder = #parent:GetChildren()
    return row
end

-- MAIN TAB
section(tabs.Main, "MOVEMENT")
toggleRow(tabs.Main, "fly", "Fly", function()
    Fly:toggle()
end)
toggleRow(tabs.Main, "noclip", "Noclip", function()
    Noclip:toggle()
end)

do
    local row = newFrame(tabs.Main, {
        Size = UDim2.new(1, 0, 0, 74),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.PaddingTop = UDim.new(0, 6)

    newText(row, "Fly speed", 13, THEME.text_dim, true).Size = UDim2.new(1, 0, 0, 18)

    local textBox = Instance.new("TextBox")
    textBox.Size = UDim2.fromOffset(80, 22)
    textBox.Position = UDim2.new(1, -80, 0, 0)
    textBox.BackgroundColor3 = THEME.panel
    textBox.BorderSizePixel = 0
    textBox.Text = tostring(S.fly_speed)
    textBox.TextColor3 = THEME.accent
    textBox.Font = Enum.Font.GothamBold
    textBox.TextSize = 12
    textBox.ClearTextOnFocus = false
    textBox.Parent = row
    corner(textBox, 4)
    stroke(textBox, THEME.stroke, 1)

    local slider = newFrame(row, {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.fromOffset(0, 38),
        BackgroundColor3 = THEME.panel,
    })
    corner(slider, 3)

    local knob = newFrame(slider, {
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = THEME.accent,
    })
    corner(knob, 7)

    local function set_knob()
        local rel = math.clamp((S.fly_speed - S.fly_min) / (S.fly_max - S.fly_min), 0, 1)
        knob.Position = UDim2.new(rel, -7, 0.5, -7)
    end

    local function apply()
        local v = tonumber(textBox.Text)
        if not v or v ~= v then
            v = S.fly_speed
        end
        v = math.floor(v)
        if v < S.fly_min then
            v = S.fly_min
        end
        if v > S.fly_max then
            v = S.fly_max
        end
        S.fly_speed = v
        textBox.Text = tostring(v)
        set_knob()
    end

    set_knob()

    textBox.FocusLost:Connect(function()
        apply()
    end)

    local dragging = false
    slider.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp((i.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
            local v = math.floor(S.fly_min + rel * (S.fly_max - S.fly_min))
            S.fly_speed = v
            textBox.Text = tostring(v)
            knob.Position = UDim2.new(rel, -7, 0.5, -7)
        end
    end)

    row.LayoutOrder = #tabs.Main:GetChildren()
end

do
    local row = newFrame(tabs.Main, {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)

    newText(row, "Reset position", 14, THEME.text, true).Size = UDim2.new(1, -100, 1, 0)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(90, 26)
    btn.Position = UDim2.new(1, -90, 0.5, -13)
    btn.BackgroundColor3 = THEME.red
    btn.Text = "Reset"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = row
    corner(btn, 6)
    
    btn.MouseButton1Click:Connect(function()
        Fly:reset_position()
    end)

    row.LayoutOrder = #tabs.Main:GetChildren()
end

-- ESP TAB
section(tabs.ESP, "VISUALS")
toggleRow(tabs.ESP, "esp", "ESP (wallhack)", function()
    ESP:toggle()
end)

do
    local row = newFrame(tabs.ESP, {
        Size = UDim2.new(1, 0, 0, 60),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingTop = UDim.new(0, 6)

    newText(row, "ESP color", 13, THEME.text_dim, true).Size = UDim2.new(1, 0, 0, 18)

    local colors = {
        Color3.fromRGB(0, 255, 140),
        Color3.fromRGB(255, 60, 60),
        Color3.fromRGB(60, 140, 255),
        Color3.fromRGB(255, 200, 0),
        Color3.fromRGB(200, 80, 255),
        Color3.fromRGB(255, 255, 255),
    }
    for i, c in ipairs(colors) do
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(26, 26)
        sw.Position = UDim2.fromOffset((i - 1) * 32, 26)
        sw.BackgroundColor3 = c
        sw.Text = ""
        sw.Parent = row
        corner(sw, 4)
        stroke(sw, THEME.stroke, 1)
        sw.MouseButton1Click:Connect(function()
            S.esp_color = c
            ESP:recolor()
        end)
    end

    row.LayoutOrder = #tabs.ESP:GetChildren()
end

-- WEATHER TAB
section(tabs.Weather, "WEATHER")

do
    local row = newFrame(tabs.Weather, {
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)

    newText(row, "Clear weather", 14, THEME.text, true).Size = UDim2.new(1, -120, 0, 20)
    newText(row, "Убирает частицы, ставит лето", 11, THEME.text_dim, false).Size = UDim2.new(1, -120, 0, 16).Position = UDim2.fromOffset(0, 22)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(100, 30)
    btn.Position = UDim2.new(1, -100, 0.5, -15)
    btn.BackgroundColor3 = THEME.green
    btn.Text = "Clear"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = row
    corner(btn, 6)
    btn.MouseButton1Click:Connect(function()
        Weather:clear()
    end)

    row.LayoutOrder = #tabs.Weather:GetChildren()
end

do
    local row = newFrame(tabs.Weather, {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = THEME.card,
    })
    corner(row, 8)
    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)

    newText(row, "Restore weather", 14, THEME.text, true).Size = UDim2.new(1, -100, 1, 0)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(90, 26)
    btn.Position = UDim2.new(1, -90, 0.5, -13)
    btn.BackgroundColor3 = THEME.red
    btn.Text = "Restore"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = row
    corner(btn, 6)
    
    btn.MouseButton1Click:Connect(function()
        Weather:restore()
    end)

    row.LayoutOrder = #tabs.Weather:GetChildren()
end

selectTab("Main")

local bindingTarget = nil

UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.RightShift and not bindingTarget then
        gui.Enabled = not gui.Enabled
        return
    end
    if (input.KeyCode == Enum.KeyCode.RightControl or input.KeyCode == Enum.KeyCode.Insert) and not bindingTarget then
        gui.Enabled = not gui.Enabled
        return
    end
    if bindingTarget then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            GENV.GAG.binds[bindingTarget] = input.KeyCode
            bindingTarget = nil
        end
        return
    end
    if gp then return end
    for feature, key in pairs(GENV.GAG.binds) do
        if input.KeyCode == key then
            if feature == "fly" then
                Fly:toggle()
            end
            if feature == "esp" then
                ESP:toggle()
            end
            if feature == "noclip" then
                Noclip:toggle()
            end
        end
    end
