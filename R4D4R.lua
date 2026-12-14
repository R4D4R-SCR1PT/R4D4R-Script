-- R4D4R | Executor version | ONE menu with tabs
-- K = open/close the menu (change it in Settings tab)
-- Lock-on: hold Right Mouse Button
-- Drag any tab to reorder it. Customize tab = scene themes. Players tab = combined list with priority + hotkeys.
print("loaded from github")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")                                                                    
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

-- Clean up any previous run (old separate scripts or this one)
if getgenv then
    local g = getgenv()
    if g.COMBINED_Cleanup then pcall(g.COMBINED_Cleanup) end
    if g.ESP_Cleanup then pcall(g.ESP_Cleanup) end
    if g.ADDON_Cleanup then pcall(g.ADDON_Cleanup) end
end

local unloadAll -- assigned at the bottom

local function getParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    if pcall(function() return CoreGui.Name end) then return CoreGui end
    return LP:WaitForChild("PlayerGui")
end

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) new("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o) end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

---------------------------------------------------------------------
-- THE ONE WINDOW (tabs along the top). Both modules add their tabs here.
---------------------------------------------------------------------
local function createWindow()
    local T = {
        Bg = Color3.fromRGB(20, 20, 26), Panel = Color3.fromRGB(32, 32, 40),
        Side = Color3.fromRGB(26, 26, 33), Track = Color3.fromRGB(55, 55, 66), Accent = Color3.fromRGB(255, 60, 60),
        Text = Color3.fromRGB(235, 235, 240), Dim = Color3.fromRGB(150, 150, 165),
    }
    local conns = {}
    local function wbind(sig, fn) local c = sig:Connect(fn); table.insert(conns, c); return c end

    local gui = new("ScreenGui", {
        Name = "R4D4R", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    gui.Parent = getParent()

    local main = new("Frame", {
        Name = "Main", Size = UDim2.new(0, 520, 0, 460), Position = UDim2.new(0.5, -260, 0.5, -230),
        BackgroundColor3 = T.Bg, BorderSizePixel = 0, Active = true,
    }, gui)
    corner(main, 10)
    new("UIStroke", {Color = T.Accent, Thickness = 1.5}, main)

    local top = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Side, BorderSizePixel = 0, Active = true,
    }, main)
    corner(top, 10)
    new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
        Text = "R4D4R", TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, top)
    local keyHint = new("TextLabel", {
        Size = UDim2.new(0, 160, 1, 0), Position = UDim2.new(1, -170, 0, 0), BackgroundTransparency = 1,
        Text = "[K] hide/show", TextColor3 = T.Dim, Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, top)

    do
        local dragging, dragStart, startPos
        wbind(top.InputBegan, function(i)
            if isPress(i) then dragging = true; dragStart = i.Position; startPos = main.Position end
        end)
        wbind(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = i.Position - dragStart
                main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        wbind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
    end

    local tabBar = new("ScrollingFrame", {
        Size = UDim2.new(1, -12, 0, 28), Position = UDim2.new(0, 6, 0, 38), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
    }, main)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
    }, tabBar)
    local pageArea = new("Frame", {
        Size = UDim2.new(1, -12, 1, -76), Position = UDim2.new(0, 6, 0, 70), BackgroundTransparency = 1,
    }, main)

    local pages, tabBtns, defaultOrder = {}, {}, {}
    local menuS = {Favs = "", TabOrder = ""}
    local GuiService = game:GetService("GuiService")
    local dragTab, suppressClick = nil, false

    local function selectTab(name)
        for n, pg in pairs(pages) do pg.Visible = (n == name) end
        for n, b in pairs(tabBtns) do
            b.BackgroundColor3 = (n == name) and T.Accent or T.Panel
            b.TextColor3 = (n == name) and Color3.new(1, 1, 1) or T.Dim
        end
    end

    local function sortedTabNames()
        local names = {}
        for n in pairs(tabBtns) do table.insert(names, n) end
        table.sort(names, function(a, b)
            local la, lb = tabBtns[a].LayoutOrder, tabBtns[b].LayoutOrder
            if la ~= lb then return la < lb end
            return a < b
        end)
        return names
    end

    local function saveTabOrder()
        menuS.TabOrder = table.concat(sortedTabNames(), ",")
    end

    local function applyTabOrder(str)
        local seen, i = {}, 0
        for name in string.gmatch(str or "", "[^,]+") do
            if tabBtns[name] and not seen[name] then
                seen[name] = true
                i += 1
                tabBtns[name].LayoutOrder = i
            end
        end
        for name, b in pairs(tabBtns) do
            if not seen[name] then b.LayoutOrder = 1000 + defaultOrder[name] end
        end
    end

    local function resetTabOrder()
        for name, b in pairs(tabBtns) do b.LayoutOrder = defaultOrder[name] end
        saveTabOrder()
    end

    local function dragReorder(name, i)
        local vertical = tabBar:FindFirstChildOfClass("UIListLayout").FillDirection == Enum.FillDirection.Vertical
        local coord = vertical and (i.Position.Y + GuiService:GetGuiInset().Y) or i.Position.X
        local others = {}
        for _, n in ipairs(sortedTabNames()) do
            if n ~= name then table.insert(others, n) end
        end
        local idx = 0
        for _, n in ipairs(others) do
            local bt = tabBtns[n]
            local c = vertical and (bt.AbsolutePosition.Y + bt.AbsoluteSize.Y / 2)
                or (bt.AbsolutePosition.X + bt.AbsoluteSize.X / 2)
            if c < coord then idx += 1 end
        end
        table.insert(others, idx + 1, name)
        local changed = false
        for k, n in ipairs(others) do
            if tabBtns[n].LayoutOrder ~= k then tabBtns[n].LayoutOrder = k; changed = true end
        end
        if changed then saveTabOrder() end
    end

    wbind(UIS.InputChanged, function(i)
        if not dragTab or not isMove(i) then return end
        if not dragTab.moved and (i.Position - dragTab.start).Magnitude > 8 then
            dragTab.moved = true
            suppressClick = true
        end
        if dragTab.moved then dragReorder(dragTab.name, i) end
    end)
    wbind(UIS.InputEnded, function(i)
        if dragTab and isPress(i) then dragTab = nil end
    end)

    -- If a tab with this name already exists it is reused (so both modules can add to "Players" / "Misc")
    local function addTab(name, order)
        if pages[name] then return pages[name] end
        local b = new("TextButton", {
            Size = UDim2.new(0, 0, 1, -2), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = T.Panel,
            Text = name, TextColor3 = T.Dim, Font = Enum.Font.GothamBold, TextSize = 12,
            LayoutOrder = order or 50, AutoButtonColor = false, BorderSizePixel = 0,
        }, tabBar)
        corner(b)
        new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, b)
        local pg = new("ScrollingFrame", {
            Name = name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        }, pageArea)
        new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, pg)
        new("UIPadding", {PaddingRight = UDim.new(0, 6)}, pg)
        pages[name] = pg
        tabBtns[name] = b
        defaultOrder[name] = order or 50
        wbind(b.InputBegan, function(i)
            if isPress(i) then
                suppressClick = false
                dragTab = {name = name, start = i.Position, moved = false}
            end
        end)
        wbind(b.MouseButton1Click, function()
            if suppressClick then return end
            selectTab(name)
        end)
        return pg
    end

    local function cleanup()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        pcall(function() gui:Destroy() end)
    end

    local api = {main = main, keyHint = keyHint, addTab = addTab, selectTab = selectTab, pages = pages, cleanup = cleanup,
        notify = function(_msg) end}
    api.resetTabOrder = resetTabOrder

    -- Shared hotkey system ------------------------------------------------
    local Binds, actions, bindUI, sections = {}, {}, {}, {}
    local rebinding = nil

    local function refreshBind(id)
        for _, fn in ipairs(bindUI[id] or {}) do pcall(fn) end
    end
    local function addBindUI(id, fn)
        bindUI[id] = bindUI[id] or {}
        table.insert(bindUI[id], fn)
        fn()
    end

    function api.registerAction(id, fn) actions[id] = fn end
    function api.setDefaultBind(id, key) if Binds[id] == nil then Binds[id] = key end end

    function api.makeKeyButton(parent, id)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(84, 22), Position = UDim2.new(1, -94, 0.5, -11),
            BackgroundColor3 = T.Track, TextColor3 = T.Text, Font = Enum.Font.GothamBold,
            TextSize = 12, Text = "None", BorderSizePixel = 0,
        }, parent)
        corner(b, 5)
        addBindUI(id, function() b.Text = Binds[id] or "None" end)
        wbind(b.MouseButton1Click, function()
            rebinding = {id = id}
            b.Text = "press a key..."
        end)
        return b
    end

    -- Small "key" chip on a toggle row; click it to open a hotkey drop-down under the row
    function api.attachBind(r, wrap, id)
        local sub = new("Frame", {
            Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.Side, BorderSizePixel = 0,
            Visible = false, LayoutOrder = 2,
        }, wrap)
        corner(sub)
        new("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = "Hotkey (Backspace = none)", TextColor3 = T.Dim, Font = Enum.Font.Gotham, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, sub)
        api.makeKeyButton(sub, id)
        local chip = new("TextButton", {
            Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -96, 0.5, -10),
            BackgroundColor3 = T.Track, TextColor3 = T.Dim, Font = Enum.Font.GothamBold,
            TextSize = 10, Text = "key", AutoButtonColor = false, BorderSizePixel = 0,
        }, r)
        corner(chip, 5)
        addBindUI(id, function()
            chip.Text = Binds[id] or "key"
            chip.TextColor3 = Binds[id] and T.Accent or T.Dim
        end)
        wbind(chip.MouseButton1Click, function() sub.Visible = not sub.Visible end)
    end

    wbind(UIS.InputBegan, function(i, gp)
        if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if rebinding then
            local rb = rebinding
            rebinding = nil
            if i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.Delete then
                Binds[rb.id] = nil
            elseif i.KeyCode ~= Enum.KeyCode.Escape then
                Binds[rb.id] = i.KeyCode.Name
            end
            refreshBind(rb.id)
            return
        end
        -- Only skip while typing in a text box. (gp is true for keys the game already uses,
        -- like WASD, number keys or its own binds, which would silently block hotkeys.)
        if UIS:GetFocusedTextBox() then return end
        for id, k in pairs(Binds) do
            if k == i.KeyCode.Name and actions[id] then task.spawn(actions[id]) end
        end
    end)

    function api.registerSection(name, S, setters) sections[name] = {S = S, setters = setters} end

    -- Favorites tab -------------------------------------------------------
    local favIds, favInfo, Favs, favPaints = {}, {}, {}, {}
    local favRows = {}
    local favPage = addTab("Favorites", 0)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, TextWrapped = true,
        Text = "Press the * button on any toggle to pin it here for quick access.",
        TextColor3 = T.Dim, Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, favPage)
    local favHolder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    }, favPage)
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, favHolder)

    local function refreshFavs()
        for _, c in ipairs(favHolder:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        favRows = {}
        for _, id in ipairs(favIds) do
            if Favs[id] then
                local info = favInfo[id]
                local r = new("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, BorderSizePixel = 0}, favHolder)
                corner(r)
                new("TextLabel", {
                    Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
                    Text = info.text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, r)
                local sw = new("TextButton", {
                    Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -50, 0.5, -10),
                    Text = "", AutoButtonColor = false, BorderSizePixel = 0,
                }, r)
                corner(sw, 10)
                local knob = new("Frame", {Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, sw)
                corner(knob, 8)
                local function paint()
                    local v = info.get() and true or false
                    sw.BackgroundColor3 = v and T.Accent or T.Track
                    knob.Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
                end
                wbind(sw.MouseButton1Click, function() info.set(not info.get()); paint() end)
                favRows[id] = paint
                paint()
            end
        end
    end

    task.spawn(function()
        while gui.Parent do
            for _, paint in pairs(favRows) do pcall(paint) end
            task.wait(0.3)
        end
    end)

    function api.registerToggleInfo(id, text, getf, setf)
        if not favInfo[id] then table.insert(favIds, id) end
        favInfo[id] = {text = text, get = getf, set = setf}
    end

    -- Turn a registered toggle on/off by id (used by the Panic button)
    function api.setToggleById(id, v)
        local info = favInfo[id]
        if info then pcall(info.set, v) end
    end

    function api.favsChanged()
        local list = {}
        for _, id in ipairs(favIds) do
            if Favs[id] then table.insert(list, id) end
        end
        menuS.Favs = table.concat(list, ",")
    end

    function api.attachFav(r, id)
        local star = new("TextButton", {
            Size = UDim2.fromOffset(22, 20), Position = UDim2.new(1, -122, 0.5, -10),
            BackgroundColor3 = T.Track, TextColor3 = T.Dim, Font = Enum.Font.GothamBold,
            TextSize = 16, Text = "*", AutoButtonColor = false, BorderSizePixel = 0,
        }, r)
        corner(star, 5)
        star:SetAttribute("KeepText", true)
        local function paint()
            star.TextColor3 = Favs[id] and Color3.fromRGB(255, 200, 40) or T.Dim
        end
        favPaints[id] = paint
        paint()
        wbind(star.MouseButton1Click, function()
            Favs[id] = (not Favs[id]) or nil
            paint()
            api.favsChanged()
            refreshFavs()
        end)
    end

    local function parseFavs(str)
        for k in pairs(Favs) do Favs[k] = nil end
        for id in string.gmatch(str or "", "[^,]+") do Favs[id] = true end
        for _, fn in pairs(favPaints) do pcall(fn) end
        refreshFavs()
    end
    sections["Menu"] = {S = menuS, setters = {
        Favs = function(v) menuS.Favs = v; parseFavs(v) end,
        TabOrder = function(v) menuS.TabOrder = v; applyTabOrder(v) end,
    }}

    -- Theme + layout (used by the Customize tab) ---------------------------
    local guis = {gui}
    local themeListeners = {}
    function api.addGui(g) table.insert(guis, g) end
    function api.onTheme(fn) table.insert(themeListeners, fn) end

    local PRESETS = {
        Dark     = {Bg = Color3.fromRGB(20, 20, 26), Panel = Color3.fromRGB(32, 32, 40), Side = Color3.fromRGB(26, 26, 33), Track = Color3.fromRGB(55, 55, 66)},
        Midnight = {Bg = Color3.fromRGB(10, 14, 28), Panel = Color3.fromRGB(20, 26, 48), Side = Color3.fromRGB(14, 19, 38), Track = Color3.fromRGB(38, 48, 82)},
        Forest   = {Bg = Color3.fromRGB(14, 24, 18), Panel = Color3.fromRGB(24, 40, 30), Side = Color3.fromRGB(18, 31, 23), Track = Color3.fromRGB(44, 70, 52)},
        Wine     = {Bg = Color3.fromRGB(28, 14, 18), Panel = Color3.fromRGB(46, 24, 30), Side = Color3.fromRGB(36, 18, 23), Track = Color3.fromRGB(78, 42, 52)},
        Slate    = {Bg = Color3.fromRGB(30, 32, 38), Panel = Color3.fromRGB(44, 47, 56), Side = Color3.fromRGB(36, 39, 46), Track = Color3.fromRGB(70, 74, 86)},
        Beach    = {Bg = Color3.fromRGB(14, 40, 52), Panel = Color3.fromRGB(20, 70, 84), Side = Color3.fromRGB(16, 56, 70), Track = Color3.fromRGB(40, 100, 116)},
        Mountain = {Bg = Color3.fromRGB(18, 24, 38), Panel = Color3.fromRGB(34, 44, 66), Side = Color3.fromRGB(24, 32, 50), Track = Color3.fromRGB(60, 72, 100)},
        Sunrise  = {Bg = Color3.fromRGB(40, 18, 30), Panel = Color3.fromRGB(78, 36, 48), Side = Color3.fromRGB(58, 26, 38), Track = Color3.fromRGB(120, 66, 70)},
        Night    = {Bg = Color3.fromRGB(8, 10, 24), Panel = Color3.fromRGB(22, 24, 52), Side = Color3.fromRGB(14, 16, 38), Track = Color3.fromRGB(46, 50, 96)},
    }
    api.presetNames = {"Dark", "Midnight", "Forest", "Wine", "Slate", "Beach", "Mountain", "Sunrise", "Night"}
    local curTheme = {Bg = T.Bg, Panel = T.Panel, Side = T.Side, Track = T.Track, Accent = T.Accent}

    function api.applyTheme(accent, presetName)
        local pr = PRESETS[presetName] or PRESETS.Dark
        local newT = {Bg = pr.Bg, Panel = pr.Panel, Side = pr.Side, Track = pr.Track, Accent = accent}
        local changes = {}
        for k, oldc in pairs(curTheme) do
            if oldc ~= newT[k] then table.insert(changes, {oldc, newT[k]}) end
        end
        if #changes == 0 then return end
        local function mapc(c)
            for _, pair in ipairs(changes) do
                if c == pair[1] then return pair[2] end
            end
            return nil
        end
        for _, g in ipairs(guis) do
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("GuiObject") then
                    if not d:GetAttribute("NoTheme") then
                        local m = mapc(d.BackgroundColor3)
                        if m then d.BackgroundColor3 = m end
                    end
                    if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and not d:GetAttribute("KeepText") then
                        local mt = mapc(d.TextColor3)
                        if mt then d.TextColor3 = mt end
                    end
                elseif d:IsA("UIStroke") then
                    local ms = mapc(d.Color)
                    if ms then d.Color = ms end
                end
            end
        end
        curTheme = newT
        for k, v in pairs(newT) do T[k] = v end
        for _, fn in ipairs(themeListeners) do pcall(fn, newT) end
    end

    -- Scene themes (drawn with frames, so no image IDs are needed) ---------
    local GLASS = 0.3
    local scene = new("Frame", {
        Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = true, ZIndex = 0, Visible = false,
    }, main)
    corner(scene, 10)
    local sceneDim, dimAlpha = nil, 0.4
    local WHITE = Color3.new(1, 1, 1)
    local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

    local function sf(parent, props)
        props.BorderSizePixel = 0
        return new("Frame", props, parent)
    end
    local function grad(o, stops, rot)
        local k = {}
        for _, s in ipairs(stops) do table.insert(k, ColorSequenceKeypoint.new(s[1], s[2])) end
        new("UIGradient", {Color = ColorSequence.new(k), Rotation = rot or 90}, o)
    end
    local function band(p, y, h, stops)
        local f = sf(p, {Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h), BackgroundColor3 = WHITE})
        grad(f, stops, 90)
        return f
    end
    local function blob(p, x, y, w, h, color, tr, rot)
        local f = sf(p, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
            Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
            BackgroundTransparency = tr or 0, Rotation = rot or 0,
        })
        corner(f, 9999)
        return f
    end
    local function peak(p, x, y, w, color)
        local m = sf(p, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
            Size = UDim2.fromScale(w, 1), Rotation = 45, BackgroundColor3 = color,
        })
        new("UIAspectRatio", {AspectRatio = 1, DominantAxis = Enum.DominantAxis.Width}, m)
    end
    local function cloud(p, x, y, s)
        blob(p, x, y, 70 * s, 22 * s, WHITE, 0.15)
        blob(p, x - 0.05, y + 0.012, 44 * s, 16 * s, WHITE, 0.2)
        blob(p, x + 0.05, y + 0.014, 50 * s, 16 * s, WHITE, 0.2)
    end

    local SCENES = {
        Beach = {accent = {0, 190, 200}, preset = "Beach", build = function(p)
            band(p, 0, 1, {{0, rgb(110, 190, 255)}, {0.55, rgb(190, 230, 255)}, {1, rgb(255, 240, 210)}})
            blob(p, 0.8, 0.17, 120, 120, rgb(255, 240, 170), 0.7)
            blob(p, 0.8, 0.17, 66, 66, rgb(255, 236, 140), 0)
            cloud(p, 0.25, 0.14, 1.2)
            cloud(p, 0.55, 0.26, 0.9)
            band(p, 0.55, 0.25, {{0, rgb(40, 180, 210)}, {1, rgb(10, 110, 160)}})
            for k = 1, 4 do blob(p, 0.1 + k * 0.2, 0.58 + k * 0.03, 120, 4, WHITE, 0.55) end
            band(p, 0.78, 0.22, {{0, rgb(246, 224, 172)}, {1, rgb(222, 186, 126)}})
            sf(p, {
                AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.12, 0.9),
                Size = UDim2.fromOffset(7, 120), Rotation = -6, BackgroundColor3 = rgb(120, 80, 50),
            })
            for _, l in ipairs({{-30, 4, 22}, {30, 4, -22}, {-20, -10, -30}, {20, -10, 30}}) do
                local leaf = sf(p, {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.12, l[1] - 12, 0.9, -118 + l[2]),
                    Size = UDim2.fromOffset(60, 12), Rotation = l[3], BackgroundColor3 = rgb(40, 150, 80),
                })
                corner(leaf, 9999)
            end
        end},
        Mountain = {accent = {110, 150, 255}, preset = "Mountain", build = function(p)
            band(p, 0, 1, {{0, rgb(64, 92, 168)}, {0.6, rgb(168, 188, 232)}, {1, rgb(250, 222, 204)}})
            blob(p, 0.2, 0.2, 100, 100, rgb(255, 246, 220), 0.8)
            blob(p, 0.2, 0.2, 44, 44, rgb(255, 246, 220), 0)
            cloud(p, 0.6, 0.16, 1)
            peak(p, 0.25, 0.95, 0.5, rgb(122, 140, 186))
            peak(p, 0.75, 0.98, 0.6, rgb(104, 122, 170))
            peak(p, 0.5, 1.02, 0.5, rgb(70, 86, 132))
            peak(p, 0.02, 1.02, 0.4, rgb(82, 98, 142))
            band(p, 0.9, 0.1, {{0, rgb(28, 60, 50)}, {1, rgb(16, 36, 32)}})
        end},
        Sunrise = {accent = {255, 140, 70}, preset = "Sunrise", build = function(p)
            band(p, 0, 1, {{0, rgb(40, 24, 84)}, {0.45, rgb(214, 84, 120)}, {0.72, rgb(255, 160, 90)}, {1, rgb(255, 214, 120)}})
            for _, g in ipairs({{300, 0.9}, {210, 0.82}, {140, 0.65}}) do
                blob(p, 0.5, 0.74, g[1], g[1], rgb(255, 220, 150), g[2])
            end
            blob(p, 0.5, 0.74, 90, 90, rgb(255, 238, 176), 0)
            blob(p, 0.18, 1.0, 760, 230, rgb(86, 34, 70), 0)
            blob(p, 0.85, 1.02, 820, 250, rgb(58, 22, 54), 0)
            blob(p, 0.5, 1.12, 1200, 260, rgb(32, 12, 38), 0)
        end},
        Night = {accent = {150, 110, 255}, preset = "Night", build = function(p)
            band(p, 0, 1, {{0, rgb(6, 8, 24)}, {0.6, rgb(30, 24, 70)}, {1, rgb(60, 40, 110)}})
            local rng = Random.new(7)
            for _ = 1, 30 do
                local s = rng:NextInteger(1, 3)
                blob(p, rng:NextNumber(), rng:NextNumber() * 0.7, s, s, WHITE, rng:NextNumber() * 0.5)
            end
            blob(p, 0.8, 0.2, 100, 100, rgb(220, 220, 255), 0.85)
            blob(p, 0.8, 0.2, 52, 52, rgb(238, 238, 252), 0)
            for _, a in ipairs({{0.28, 0.14, rgb(70, 255, 170)}, {0.4, 0.12, rgb(150, 90, 255)}}) do
                local f = sf(p, {
                    Position = UDim2.fromScale(0, a[1]), Size = UDim2.fromScale(1, a[2]),
                    BackgroundColor3 = a[3], BackgroundTransparency = 0.5,
                })
                corner(f, 9999)
                new("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 1),
                    }),
                }, f)
            end
            peak(p, 0.25, 1.0, 0.5, rgb(10, 12, 30))
            peak(p, 0.8, 1.02, 0.55, rgb(12, 14, 36))
        end},
    }
    api.sceneNames = {"None", "Beach", "Mountain", "Sunrise", "Night"}
    api.sceneInfo = SCENES

    -- "Glass" panels: while a scene is on, rows/bars turn slightly see-through
    local function glassTarget(d)
        return d:IsA("GuiObject") and d.BackgroundTransparency == 0
            and (d.BackgroundColor3 == T.Panel or d.BackgroundColor3 == T.Side)
    end
    local function applyGlass()
        local on = scene.Visible
        for _, d in ipairs(main:GetDescendants()) do
            if d:IsA("GuiObject") and not d:IsDescendantOf(scene) then
                if on then
                    if d:GetAttribute("Glass") then
                        d.BackgroundTransparency = GLASS
                    elseif glassTarget(d) then
                        d:SetAttribute("Glass", true)
                        d.BackgroundTransparency = GLASS
                    end
                elseif d:GetAttribute("Glass") then
                    d.BackgroundTransparency = 0
                    d:SetAttribute("Glass", nil)
                end
            end
        end
    end
    wbind(main.DescendantAdded, function(d)
        if scene.Visible and not d:IsDescendantOf(scene) and glassTarget(d) then
            d:SetAttribute("Glass", true)
            d.BackgroundTransparency = GLASS
        end
    end)

    function api.setScene(name)
        for _, c in ipairs(scene:GetChildren()) do
            if not c:IsA("UICorner") then c:Destroy() end
        end
        sceneDim = nil
        local th = SCENES[name]
        if th then
            th.build(scene)
            sceneDim = sf(scene, {
                Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = dimAlpha, ZIndex = 50,
            })
            scene.Visible = true
        else
            scene.Visible = false
        end
        applyGlass()
    end
    function api.setDim(a)
        dimAlpha = a
        if sceneDim then sceneDim.BackgroundTransparency = a end
    end

    local layoutMode = "Top"
    function api.setTabsLayout(mode)
        if mode ~= "Left" then mode = "Top" end
        layoutMode = mode
        local list = tabBar:FindFirstChildOfClass("UIListLayout")
        if mode == "Left" then
            tabBar.Size = UDim2.new(0, 112, 1, -44)
            tabBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
            tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
            tabBar.ScrollBarThickness = 2
            if list then list.FillDirection = Enum.FillDirection.Vertical end
            pageArea.Position = UDim2.new(0, 124, 0, 40)
            pageArea.Size = UDim2.new(1, -130, 1, -46)
            for _, b in pairs(tabBtns) do
                b.AutomaticSize = Enum.AutomaticSize.None
                b.Size = UDim2.new(1, -4, 0, 28)
            end
        else
            tabBar.Size = UDim2.new(1, -12, 0, 28)
            tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
            tabBar.ScrollingDirection = Enum.ScrollingDirection.X
            tabBar.ScrollBarThickness = 0
            if list then list.FillDirection = Enum.FillDirection.Horizontal end
            pageArea.Position = UDim2.new(0, 6, 0, 70)
            pageArea.Size = UDim2.new(1, -12, 1, -76)
            for _, b in pairs(tabBtns) do
                b.AutomaticSize = Enum.AutomaticSize.X
                b.Size = UDim2.new(0, 0, 1, -2)
            end
        end
    end
    function api.refreshLayout() api.setTabsLayout(layoutMode) end

    function api.setSize(w, h) main.Size = UDim2.new(0, w, 0, h) end
    function api.setAlpha(a) main.BackgroundTransparency = a end
    function api.setTilt(d) main.Rotation = d end
    function api.dock(side)
        local w, h = main.Size.X.Offset, main.Size.Y.Offset
        if side == "Left" then
            main.Position = UDim2.new(0, 20, 0.5, -h / 2)
        elseif side == "Right" then
            main.Position = UDim2.new(1, -w - 20, 0.5, -h / 2)
        else
            main.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2)
        end
    end

    -- Config slots (5 named saves, whole menu) ------------------------------
    local SLOTS = 5
    local function slotFile(i) return "CombinedMenu_Slot" .. i .. ".json" end

    -- Slot locks (stored in their own file so loading a config never changes them)
    local LOCK_FILE = "CombinedMenu_Locks.json"
    local locked = {}
    do
        if isfile and readfile then
            local okE, exists = pcall(isfile, LOCK_FILE)
            if okE and exists then
                local ok, data = pcall(function() return HttpService:JSONDecode(readfile(LOCK_FILE)) end)
                if ok and type(data) == "table" then
                    for i = 1, SLOTS do
                        if data[tostring(i)] then locked[i] = true end
                    end
                end
            end
        end
    end
    local function saveLocks()
        if not writefile then return end
        local t = {}
        for i = 1, SLOTS do
            if locked[i] then t[tostring(i)] = true end
        end
        pcall(function() writefile(LOCK_FILE, HttpService:JSONEncode(t)) end)
    end
    function api.isLocked(i) return locked[i] == true end
    function api.setLocked(i, v) locked[i] = v or nil; saveLocks() end

    local function readSlot(i)
        if not (isfile and readfile) then return nil end
        local okE, exists = pcall(isfile, slotFile(i))
        if not (okE and exists) then return nil end
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(slotFile(i))) end)
        if ok and type(data) == "table" then return data end
        return nil
    end
    function api.slotName(i)
        local d = readSlot(i)
        return d and d.name or nil
    end
    function api.saveSlot(i, name)
        local say = api.notify or function() end
        if locked[i] then say("Slot " .. i .. " is locked - unlock it first"); return end
        if not writefile then say("Executor has no writefile"); return end
        local data = {name = name, sections = {}, binds = {}}
        for n, sec in pairs(sections) do data.sections[n] = sec.S end
        for id, k in pairs(Binds) do data.binds[id] = k end
        local ok = pcall(function() writefile(slotFile(i), HttpService:JSONEncode(data)) end)
        say(ok and ("Saved slot " .. i .. ": " .. name) or "Save failed")
    end
    function api.loadSlot(i, silent)
        local say = silent and function() end or (api.notify or function() end)
        local data = readSlot(i)
        if not data then say("Slot " .. i .. " is empty"); return end
        if type(data.sections) == "table" then
            for name, saved in pairs(data.sections) do
                local sec = sections[name]
                if sec and type(saved) == "table" then
                    for k, v in pairs(saved) do
                        if sec.S[k] ~= nil and type(sec.S[k]) == type(v) then
                            if sec.setters[k] then pcall(sec.setters[k], v) else sec.S[k] = v end
                        end
                    end
                end
            end
        end
        if type(data.binds) == "table" then
            for k in pairs(Binds) do Binds[k] = nil end
            for id, k in pairs(data.binds) do
                if type(k) == "string" then Binds[id] = k end
            end
            for id in pairs(bindUI) do refreshBind(id) end
        end
        if writefile then pcall(writefile, "CombinedMenu_Last.txt", tostring(i)) end
        say("Loaded: " .. tostring(data.name or ("Slot " .. i)))
    end
    function api.loadLast()
        if not (isfile and readfile) then return end
        local ok, exists = pcall(isfile, "CombinedMenu_Last.txt")
        if not (ok and exists) then return end
        local n = tonumber(readfile("CombinedMenu_Last.txt"))
        if n and n >= 1 and n <= SLOTS then api.loadSlot(n, true) end
    end

    local cfgPage = addTab("Configs", 25)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, TextWrapped = true,
        Text = "Type a name, then press Save on a slot. Lock stops a slot from being overwritten until you unlock it. Load restores every tab, your hotkeys, favorites, tab order and player priority.",
        TextColor3 = T.Dim, Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, cfgPage)
    local nameBox = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, TextColor3 = T.Text,
        PlaceholderText = "Config name...", PlaceholderColor3 = T.Dim, Text = "", ClearTextOnFocus = false,
        Font = Enum.Font.Gotham, TextSize = 13, BorderSizePixel = 0,
    }, cfgPage)
    corner(nameBox)

    local slotLabels, lockBtns, saveBtns = {}, {}, {}
    local function paintSlot(i)
        local isL = api.isLocked(i)
        slotLabels[i].Text = i .. ".  " .. (isL and "[LOCKED]  " or "") .. (api.slotName(i) or "Empty")
        lockBtns[i].Text = isL and "Unlock" or "Lock"
        lockBtns[i].BackgroundColor3 = isL and Color3.fromRGB(230, 160, 30) or T.Track
        lockBtns[i].TextColor3 = isL and Color3.new(0, 0, 0) or T.Text
        saveBtns[i].BackgroundColor3 = isL and T.Track or T.Accent
        saveBtns[i].TextColor3 = isL and T.Dim or Color3.new(1, 1, 1)
    end
    local function refreshSlots()
        for i = 1, SLOTS do paintSlot(i) end
    end
    for i = 1, SLOTS do
        local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Panel, BorderSizePixel = 0}, cfgPage)
        corner(r)
        slotLabels[i] = new("TextLabel", {
            Size = UDim2.new(1, -208, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = "", TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, r)
        local lk = new("TextButton", {
            Size = UDim2.fromOffset(58, 22), Position = UDim2.new(1, -192, 0.5, -11),
            BackgroundColor3 = T.Track, Text = "Lock", TextColor3 = T.Text,
            Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
        }, r)
        corner(lk, 5)
        lk:SetAttribute("KeepText", true)
        lockBtns[i] = lk
        local sv = new("TextButton", {
            Size = UDim2.fromOffset(58, 22), Position = UDim2.new(1, -128, 0.5, -11),
            BackgroundColor3 = T.Accent, Text = "Save", TextColor3 = Color3.new(1, 1, 1),
            Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
        }, r)
        corner(sv, 5)
        sv:SetAttribute("KeepText", true)
        saveBtns[i] = sv
        local ld = new("TextButton", {
            Size = UDim2.fromOffset(58, 22), Position = UDim2.new(1, -64, 0.5, -11),
            BackgroundColor3 = T.Track, Text = "Load", TextColor3 = T.Text,
            Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
        }, r)
        corner(ld, 5)
        wbind(lk.MouseButton1Click, function()
            api.setLocked(i, not api.isLocked(i))
            paintSlot(i)
            if api.notify then api.notify("Slot " .. i .. (api.isLocked(i) and " locked" or " unlocked")) end
        end)
        wbind(sv.MouseButton1Click, function()
            if api.isLocked(i) then
                if api.notify then api.notify("Slot " .. i .. " is locked - press Unlock first") end
                return
            end
            local nm = nameBox.Text
            if nm == "" then nm = api.slotName(i) or ("Slot " .. i) end
            api.saveSlot(i, nm)
            refreshSlots()
        end)
        wbind(ld.MouseButton1Click, function() api.loadSlot(i); refreshSlots() end)
    end
    local lockAll = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, Text = "Lock / Unlock All Slots",
        TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
    }, cfgPage)
    corner(lockAll)
    wbind(lockAll.MouseButton1Click, function()
        local anyUnlocked = false
        for i = 1, SLOTS do
            if not api.isLocked(i) then anyUnlocked = true end
        end
        for i = 1, SLOTS do api.setLocked(i, anyUnlocked) end
        refreshSlots()
    end)
    refreshSlots()

    return api
end

---------------------------------------------------------------------
-- MODULE 1: ESP (tabs: ESP, Visuals, Players, Misc, Settings)
---------------------------------------------------------------------
local function runESP(Win)
    local S = {
        Master = true, Outline = true, Fill = false, FillTransp = 0.6,
        Names = true, Health = true, HealthBar = true, Distance = true,
        Tracers = false, MaxDistance = 2000, EnemyColor = "Red", Rainbow = false,
        TeamCheck = false, HideTeam = false, TeamColor = "Green",
        FriendHighlight = false, FriendColor = "Cyan",
        Fullbright = false, NoFog = false, FOVEnabled = false, FOV = 70,
        AntiAFK = true, MenuKey = "K", PlayerOrder = "",
    }

    local COLOR_LIST = {"Red","Orange","Yellow","Green","Cyan","Blue","Purple","Pink","White"}
    local COLORS = {
        Red = Color3.fromRGB(255, 50, 50), Orange = Color3.fromRGB(255, 150, 40),
        Yellow = Color3.fromRGB(255, 230, 50), Green = Color3.fromRGB(50, 220, 90),
        Cyan = Color3.fromRGB(50, 220, 255), Blue = Color3.fromRGB(70, 110, 255),
        Purple = Color3.fromRGB(170, 80, 255), Pink = Color3.fromRGB(255, 100, 200),
        White = Color3.fromRGB(255, 255, 255),
    }

    local T = {
        Bg = Color3.fromRGB(20, 20, 26), Panel = Color3.fromRGB(32, 32, 40),
        Side = Color3.fromRGB(26, 26, 33), Track = Color3.fromRGB(55, 55, 66),
        Accent = Color3.fromRGB(255, 60, 60), Text = Color3.fromRGB(235, 235, 240),
        Dim = Color3.fromRGB(150, 150, 165),
    }

    local running = true
    local connections = {}
    local function bind(sig, fn) local c = sig:Connect(fn); table.insert(connections, c); return c end

    local PARENT = getParent()
    local container = new("Folder", {Name = "ESP_Objects"}, PARENT)
    local gui = new("ScreenGui", {Name = "ESPMenuV2", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    gui.Parent = PARENT

    local function notify(msg)
        local t = new("TextLabel", {
            Size = UDim2.new(0, 250, 0, 30), Position = UDim2.new(1, -260, 1, -45),
            BackgroundColor3 = T.Panel, TextColor3 = T.Text, Font = Enum.Font.Gotham,
            TextSize = 13, Text = msg,
        }, gui)
        corner(t)
        new("UIStroke", {Color = T.Accent, Thickness = 1}, t)
        task.delay(2.2, function() if t then t:Destroy() end end)
    end

    -- ESP core
    local hasDrawing = (Drawing ~= nil and Drawing.new ~= nil)
    local entries = {}
    local hidden = {}
    local friends = {}
    local spectating = nil

    local function isTeammate(p)
        return LP.Team ~= nil and p.Team == LP.Team
    end

    local function getColor(p, team)
        if S.Rainbow then return Color3.fromHSV(tick() % 5 / 5, 1, 1) end
        if team then return COLORS[S.TeamColor] end
        if S.FriendHighlight and friends[p.UserId] then return COLORS[S.FriendColor] end
        return COLORS[S.EnemyColor]
    end

    local function destroyEntry(p)
        local e = entries[p]
        if not e then return end
        pcall(function() e.hl:Destroy() end)
        pcall(function() e.bb:Destroy() end)
        if e.tracer then pcall(function() e.tracer:Remove() end) end
        entries[p] = nil
    end

    local function countHighlights()
        local n = 0
        for _, e in pairs(entries) do
            if e.hl:IsA("Highlight") then n += 1 end
        end
        return n
    end

    local function createEntry(p, char)
        local e = {char = char}

        if countHighlights() < 30 then
            e.hl = new("Highlight", {
                Adornee = char, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                FillTransparency = 1, OutlineTransparency = 0,
            }, container)
        else
            e.hl = new("SelectionBox", {
                Adornee = char, LineThickness = 0.03, SurfaceTransparency = 1,
            }, container)
        end

        e.bb = new("BillboardGui", {
            Adornee = char.HumanoidRootPart, AlwaysOnTop = true,
            Size = UDim2.fromOffset(170, 44), StudsOffset = Vector3.new(0, 3.6, 0),
            ResetOnSpawn = false, MaxDistance = math.huge,
        }, container)
        e.nameL = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 14, TextStrokeTransparency = 0,
            TextColor3 = Color3.new(1, 1, 1), Text = p.DisplayName,
        }, e.bb)
        e.infoL = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 16),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
            TextStrokeTransparency = 0, TextColor3 = Color3.new(1, 1, 1), Text = "",
        }, e.bb)
        e.bar = new("Frame", {
            Size = UDim2.fromOffset(70, 5), Position = UDim2.new(0.5, -35, 0, 34),
            BackgroundColor3 = Color3.fromRGB(20, 20, 20), BorderSizePixel = 0,
        }, e.bb)
        e.fill = new("Frame", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(50, 220, 90),
            BorderSizePixel = 0,
        }, e.bar)

        if friends[p.UserId] == nil then
            friends[p.UserId] = false
            task.spawn(function()
                local ok, res = pcall(function() return LP:IsFriendsWith(p.UserId) end)
                if ok then friends[p.UserId] = res end
            end)
        end

        entries[p] = e
        return e
    end

    local function updateEntry(p, e, myRoot, cam)
        local char = e.char
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp then return end

        local dist = myRoot and (myRoot.Position - hrp.Position).Magnitude or 0
        local team = S.TeamCheck and isTeammate(p)
        local show = (not hidden[p.UserId]) and dist <= S.MaxDistance and not (team and S.HideTeam)
        local col = getColor(p, team)

        if e.hl:IsA("Highlight") then
            e.hl.Enabled = show and (S.Outline or S.Fill)
            e.hl.OutlineColor = col
            e.hl.OutlineTransparency = S.Outline and 0 or 1
            e.hl.FillColor = col
            e.hl.FillTransparency = S.Fill and S.FillTransp or 1
        else
            e.hl.Visible = show and S.Outline
            e.hl.Color3 = col
        end

        e.bb.Enabled = show and (S.Names or S.Health or S.Distance or S.HealthBar)
        e.nameL.Visible = S.Names
        e.nameL.TextColor3 = col
        local parts = {}
        if S.Health and hum then table.insert(parts, math.floor(hum.Health) .. " HP") end
        if S.Distance then table.insert(parts, math.floor(dist) .. " studs") end
        e.infoL.Text = table.concat(parts, "  |  ")
        e.bar.Visible = S.HealthBar and hum ~= nil
        if hum then
            local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            e.fill.Size = UDim2.new(frac, 0, 1, 0)
            e.fill.BackgroundColor3 = Color3.fromHSV(frac * 0.33, 1, 1)
        end

        if S.Tracers and hasDrawing then
            if not e.tracer then
                e.tracer = Drawing.new("Line")
                e.tracer.Thickness = 1.5
            end
            local pos, onScreen = cam:WorldToViewportPoint(hrp.Position)
            local vp = cam.ViewportSize
            e.tracer.Visible = show and onScreen
            if onScreen then
                e.tracer.From = Vector2.new(vp.X / 2, vp.Y)
                e.tracer.To = Vector2.new(pos.X, pos.Y)
                e.tracer.Color = col
            end
        elseif e.tracer then
            e.tracer.Visible = false
        end
    end

    local function espStep()
        if not S.Master then
            for p in pairs(entries) do destroyEntry(p) end
            return
        end
        local cam = workspace.CurrentCamera
        local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local char = p.Character
                local e = entries[p]
                if char and char.Parent and char:FindFirstChild("HumanoidRootPart") then
                    if e and (e.char ~= char or not e.bb.Parent or not e.hl.Parent) then
                        destroyEntry(p)
                        e = nil
                    end
                    if not e then e = createEntry(p, char) end
                    pcall(updateEntry, p, e, myRoot, cam)
                elseif e then
                    destroyEntry(p)
                end
            end
        end
    end

    -- Visuals
    local fbSaved, fogSaved, fovSaved

    local function visualsStep()
        if S.Fullbright then
            if not fbSaved then
                fbSaved = {
                    Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                    GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
                    OutdoorAmbient = Lighting.OutdoorAmbient,
                }
            end
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(178, 178, 178)
            Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        elseif fbSaved then
            for k, v in pairs(fbSaved) do Lighting[k] = v end
            fbSaved = nil
        end

        if S.NoFog then
            if not fogSaved then fogSaved = {FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd} end
            Lighting.FogStart = 1e6
            Lighting.FogEnd = 1e6
        elseif fogSaved then
            for k, v in pairs(fogSaved) do Lighting[k] = v end
            fogSaved = nil
        end

        local cam = workspace.CurrentCamera
        if cam then
            if S.FOVEnabled then
                if not fovSaved then fovSaved = cam.FieldOfView end
                cam.FieldOfView = S.FOV
            elseif fovSaved then
                cam.FieldOfView = fovSaved
                fovSaved = nil
            end
        end
    end

    -- Spectate
    local function stopSpectate()
        spectating = nil
        local cam = workspace.CurrentCamera
        local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if cam and h then cam.CameraSubject = h end
    end

    local function startSpectate(p)
        local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if h then
            spectating = p
            workspace.CurrentCamera.CameraSubject = h
        else
            notify("That player has no character right now")
        end
    end

    local function spectateStep()
        if not spectating then return end
        if not spectating.Parent then
            stopSpectate()
            return
        end
        local h = spectating.Character and spectating.Character:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        if h and cam and cam.CameraSubject ~= h then cam.CameraSubject = h end
    end

    -- UI (builds into the shared window)
    local setters = {}
    Win.registerSection("ESP", S, setters)
    Win.notify = notify
    Win.addGui(gui)
    Win.onTheme(function(nt) for k, v in pairs(nt) do T[k] = v end end)
    local main, keyHint = Win.main, Win.keyHint

    local function row(page, h)
        local r = new("Frame", {Size = UDim2.new(1, 0, 0, h or 32), BackgroundColor3 = T.Panel, BorderSizePixel = 0}, page)
        corner(r)
        return r
    end

    local function addHeader(page, text)
        new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = string.upper(text),
            TextColor3 = T.Accent, Font = Enum.Font.GothamBold, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, page)
    end

    local function addToggle(page, text, key, cb)
        local wrap = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        }, page)
        new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, wrap)
        local r = new("Frame", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, BorderSizePixel = 0, LayoutOrder = 1,
        }, wrap)
        corner(r)
        new("TextLabel", {
            Size = UDim2.new(1, -132, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local sw = new("TextButton", {
            Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -50, 0.5, -10),
            Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        }, r)
        corner(sw, 10)
        local knob = new("Frame", {Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, sw)
        corner(knob, 8)
        local function set(v, silent)
            S[key] = v
            sw.BackgroundColor3 = v and T.Accent or T.Track
            knob.Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
            if cb and not silent then cb(v) end
        end
        bind(sw.MouseButton1Click, function() set(not S[key]) end)
        set(S[key], true)
        setters[key] = function(v) set(v, true) end
        Win.registerAction("esp_" .. key, function() set(not S[key]) end)
        Win.registerToggleInfo("esp_" .. key, page.Name .. ": " .. text, function() return S[key] end, function(v) set(v) end)
        Win.attachFav(r, "esp_" .. key)
        Win.attachBind(r, wrap, "esp_" .. key)
    end

    local function addSlider(page, text, key, min, max, dec, cb)
        local r = row(page, 46)
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0, 4), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local track = new("Frame", {
            Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, 32),
            BackgroundColor3 = T.Track, BorderSizePixel = 0,
        }, r)
        corner(track, 3)
        local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, track)
        corner(fill, 3)
        local hit = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, -8), BackgroundTransparency = 1, Text = "",
        }, track)

        local function set(v, silent)
            v = math.clamp(v, min, max)
            local m = 10 ^ dec
            v = math.floor(v * m + 0.5) / m
            S[key] = v
            fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            lbl.Text = text .. ": " .. tostring(v)
            if cb and not silent then cb(v) end
        end
        local dragging = false
        local function fromX(x)
            local a = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
            set(min + (max - min) * math.clamp(a, 0, 1))
        end
        bind(hit.InputBegan, function(i) if isPress(i) then dragging = true; fromX(i.Position.X) end end)
        bind(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
        bind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
        set(S[key], true)
        setters[key] = function(v) set(v, true) end
    end

    local function addColor(page, text, key)
        local r = row(page)
        new("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(84, 22), Position = UDim2.new(1, -94, 0.5, -11),
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(0, 0, 0),
            AutoButtonColor = false, BorderSizePixel = 0,
        }, r)
        corner(b, 5)
        local function set(name)
            S[key] = name
            b.Text = name
            b.BackgroundColor3 = COLORS[name]
        end
        bind(b.MouseButton1Click, function()
            local idx = table.find(COLOR_LIST, S[key]) or 1
            set(COLOR_LIST[idx % #COLOR_LIST + 1])
        end)
        set(S[key])
        setters[key] = set
    end

    local function addButton(page, text, cb)
        local b = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, Text = text,
            TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
        }, page)
        corner(b)
        bind(b.MouseButton1Click, cb)
        return b
    end

    local pgESP = Win.addTab("ESP", 6)
    local pgVis = Win.addTab("Visuals", 7)
    local pgPlayers = Win.addTab("Players", 8)
    local pgMisc = Win.addTab("Misc", 20)
    local pgSet = Win.addTab("Settings", 30)

    addHeader(pgESP, "General")
    addToggle(pgESP, "ESP Enabled", "Master")
    addToggle(pgESP, "Outline", "Outline")
    addToggle(pgESP, "Fill", "Fill")
    addSlider(pgESP, "Fill Transparency", "FillTransp", 0, 1, 2)
    addToggle(pgESP, "Names", "Names")
    addToggle(pgESP, "Health Text", "Health")
    addToggle(pgESP, "Health Bar", "HealthBar")
    addToggle(pgESP, "Distance", "Distance")
    addToggle(pgESP, "Tracers" .. (hasDrawing and "" or " (unsupported)"), "Tracers")
    addSlider(pgESP, "Max Distance", "MaxDistance", 100, 5000, 0)
    addHeader(pgESP, "Colors")
    addColor(pgESP, "Player Color", "EnemyColor")
    addToggle(pgESP, "Rainbow", "Rainbow")

    addHeader(pgVis, "World")
    addToggle(pgVis, "Fullbright", "Fullbright")
    addToggle(pgVis, "No Fog", "NoFog")
    addHeader(pgVis, "Camera")
    addToggle(pgVis, "Custom FOV", "FOVEnabled")
    addSlider(pgVis, "FOV", "FOV", 30, 120, 0)

    addHeader(pgPlayers, "Teams & Friends")
    addToggle(pgPlayers, "Team Check", "TeamCheck")
    addToggle(pgPlayers, "Hide Teammates", "HideTeam")
    addColor(pgPlayers, "Teammate Color", "TeamColor")
    addToggle(pgPlayers, "Highlight Friends", "FriendHighlight")
    addColor(pgPlayers, "Friend Color", "FriendColor")

    -- Combined player list: priority order + hotkey + TP + View + ESP show/hide ----
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "PLAYER LIST  (TOP = HIGHEST PRIORITY)",
        TextColor3 = T.Accent, Font = Enum.Font.GothamBold, TextSize = 11, LayoutOrder = 98,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, pgPlayers)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, TextWrapped = true, LayoutOrder = 99,
        Text = "^ / v = move player up/down the priority list. Key box = hotkey that teleports you to that player (click it, press a key, Backspace clears). TP = go now. View = spectate. Shown = ESP on/off.",
        TextColor3 = T.Dim, Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, pgPlayers)
    local listHolder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 100,
    }, pgPlayers)
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, listHolder)

    local playerRows, rowsByUid = {}, {}
    local prio = {} -- list of userIds, index 1 = highest priority
    local refreshPlayerList

    local function savePrio()
        local t = {}
        for _, uid in ipairs(prio) do table.insert(t, tostring(uid)) end
        S.PlayerOrder = table.concat(t, ",")
    end

    local function applyPrioOrder()
        local rank = 0
        for _, uid in ipairs(prio) do
            local rw = rowsByUid[uid]
            if rw then
                rank += 1
                rw.frame.LayoutOrder = rank
                rw.nameL.Text = rank .. ".  " .. rw.display
            end
        end
    end

    local function movePlayer(uid, dir)
        local i = table.find(prio, uid)
        if not i then return end
        local j = i + dir
        while prio[j] and not rowsByUid[prio[j]] do j += dir end
        if not prio[j] then return end
        prio[i], prio[j] = prio[j], prio[i]
        savePrio()
        applyPrioOrder()
    end

    setters.PlayerOrder = function(v)
        S.PlayerOrder = v
        prio = {}
        for id in string.gmatch(v or "", "[^,]+") do
            local n = tonumber(id)
            if n and not table.find(prio, n) then table.insert(prio, n) end
        end
        for uid in pairs(rowsByUid) do
            if not table.find(prio, uid) then table.insert(prio, uid) end
        end
        applyPrioOrder()
    end

    local function tpToPlayer(p)
        local mine = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        local theirs = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if mine and theirs then
            mine.AssemblyLinearVelocity = Vector3.zero
            mine.CFrame = theirs.CFrame * CFrame.new(0, 0, 3)
            notify("Teleported to " .. p.DisplayName)
        else
            notify("Can't teleport - no character found")
        end
    end

    local function paintRow(p)
        local rw = playerRows[p]
        if not rw then return end
        rw.view.BackgroundColor3 = (spectating == p) and T.Accent or T.Track
        rw.view.Text = (spectating == p) and "Stop" or "View"
        rw.vis.BackgroundColor3 = hidden[p.UserId] and T.Track or Color3.fromRGB(40, 160, 70)
        rw.vis.Text = hidden[p.UserId] and "Hidden" or "Shown"
    end

    local function addPlayerRow(p)
        local uid = p.UserId
        local id = "tp_" .. uid
        local r = new("Frame", {
            Name = p.Name, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.Panel, BorderSizePixel = 0,
        }, listHolder)
        corner(r)
        local nameL = new("TextLabel", {
            Size = UDim2.new(1, -272, 1, 0), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1,
            Text = p.DisplayName, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, r)
        local function btn(w, x, txt)
            local b = new("TextButton", {
                Size = UDim2.fromOffset(w, 22), Position = UDim2.new(1, x, 0.5, -11),
                BackgroundColor3 = T.Track, Text = txt, TextColor3 = T.Text,
                Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
            }, r)
            corner(b, 5)
            return b
        end
        local up = btn(20, -262, "^")
        local down = btn(20, -240, "v")
        local key = Win.makeKeyButton(r, id)
        key.Size = UDim2.fromOffset(70, 22)
        key.Position = UDim2.new(1, -216, 0.5, -11)
        key.TextSize = 11
        local tp = btn(34, -142, "TP")
        tp.BackgroundColor3 = T.Accent
        tp.TextColor3 = Color3.new(1, 1, 1)
        local view = btn(42, -104, "View")
        local vis = btn(52, -58, "Shown")

        Win.registerAction(id, function() tpToPlayer(Players:GetPlayerByUserId(uid)) end)
        bind(up.MouseButton1Click, function() movePlayer(uid, -1) end)
        bind(down.MouseButton1Click, function() movePlayer(uid, 1) end)
        bind(tp.MouseButton1Click, function() tpToPlayer(p) end)
        bind(view.MouseButton1Click, function()
            if spectating == p then stopSpectate() else startSpectate(p) end
            refreshPlayerList()
        end)
        bind(vis.MouseButton1Click, function()
            hidden[uid] = not hidden[uid] or nil
            paintRow(p)
        end)

        local rw = {frame = r, nameL = nameL, view = view, vis = vis, display = p.DisplayName}
        playerRows[p] = rw
        rowsByUid[uid] = rw
        if not table.find(prio, uid) then
            table.insert(prio, uid)
            savePrio()
        end
        paintRow(p)
    end

    refreshPlayerList = function()
        if not running then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not playerRows[p] then addPlayerRow(p) end
        end
        for p, rw in pairs(playerRows) do
            if not p.Parent then
                pcall(function() rw.frame:Destroy() end)
                playerRows[p] = nil
                rowsByUid[p.UserId] = nil
            end
        end
        applyPrioOrder()
        for p in pairs(playerRows) do paintRow(p) end
    end

    addHeader(pgMisc, "Utility")
    addToggle(pgMisc, "Anti-AFK", "AntiAFK")
    addButton(pgMisc, "Rejoin Server", function()
        notify("Rejoining...")
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end)
    addButton(pgMisc, "Stop Spectating", function() stopSpectate(); refreshPlayerList() end)

    addHeader(pgSet, "Menu")
    do
        local r = row(pgSet)
        new("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = "Menu Key", TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local kb = new("TextButton", {
            Size = UDim2.fromOffset(84, 22), Position = UDim2.new(1, -94, 0.5, -11),
            BackgroundColor3 = T.Track, TextColor3 = T.Text, Font = Enum.Font.GothamBold,
            TextSize = 12, BorderSizePixel = 0,
        }, r)
        corner(kb, 5)
        local rebinding = false
        local function showKey()
            kb.Text = S.MenuKey
            keyHint.Text = "[" .. S.MenuKey .. "] hide/show"
        end
        showKey()
        setters.MenuKey = function(v) S.MenuKey = v; showKey() end
        bind(kb.MouseButton1Click, function() rebinding = true; kb.Text = "press a key..." end)
        bind(UIS.InputBegan, function(i, gp)
            if rebinding then
                if i.UserInputType == Enum.UserInputType.Keyboard then
                    rebinding = false
                    if i.KeyCode ~= Enum.KeyCode.Escape then S.MenuKey = i.KeyCode.Name end
                    showKey()
                end
                return
            end
            if gp then return end
            if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == S.MenuKey then
                main.Visible = not main.Visible
            end
        end)
    end

    addHeader(pgSet, "Config")
    addButton(pgSet, "Open Configs Tab (5 save slots)", function() Win.selectTab("Configs") end)

    local function cleanup()
        running = false
        for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
        for p in pairs(entries) do destroyEntry(p) end
        if fbSaved then for k, v in pairs(fbSaved) do Lighting[k] = v end end
        if fogSaved then for k, v in pairs(fogSaved) do Lighting[k] = v end end
        local cam = workspace.CurrentCamera
        if fovSaved and cam then cam.FieldOfView = fovSaved end
        if spectating then stopSpectate() end
        pcall(function() container:Destroy() end)
        pcall(function() gui:Destroy() end)
    end

    addHeader(pgSet, "Danger Zone")
    addButton(pgSet, "Unload Everything", function() unloadAll() end)

    bind(Players.PlayerAdded, function() task.wait(0.5); refreshPlayerList() end)
    bind(Players.PlayerRemoving, function(p)
        destroyEntry(p)
        hidden[p.UserId] = nil
        if spectating == p then stopSpectate() end
        task.defer(refreshPlayerList)
    end)

    bind(RunService.RenderStepped, function()
        if not running then return end
        pcall(espStep)
        pcall(visualsStep)
        pcall(spectateStep)
    end)

    bind(LP.Idled, function()
        if S.AntiAFK then
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end
    end)

    refreshPlayerList()
    notify("R4D4R loaded - press " .. S.MenuKey .. " to open/close")

    return cleanup
end

---------------------------------------------------------------------
-- MODULE 2: COMBAT & MOVEMENT (tabs: Aim, Guns, Movement, Health, HUD, Players, Misc)
---------------------------------------------------------------------
local function runAddon(Win)
    local S = {
        LockOn = true, AlwaysOn = false, ShowFOV = true, FOVRadius = 150,
        Smooth = 0.25, AimPart = "Head", TeamCheck = true, WallCheck = true,
        MaxDistance = 1500,
        Predict = false, PredictAmt = 0.12,
        God = false, MaxHealthOn = false, MaxHealthValue = 500, HealthValue = 100,
        AutoHeal = false, HealRate = 10, NoFall = false, Escape = false,
        InfAmmo = false, NoReload = false, RapidFire = false,
        NoRecoil = false, RecoilStrength = 1, RecoilPull = 0, RecoilSide = 0, NoSpread = false,
        StatsHUD = false,
        ForceAuto = false, ForceDelay = 0.06, FireMethod = "Tool",
        Shotgun = false, ShotCount = 5, ShotGap = 0.02,
        Wallbang = false, Radar = false, RadarRange = 300, Crosshair = false, CrosshairSize = 12,
        FPSBoost = false, DeathReturn = false,
        Detect = true, MarkSuspects = true, DetectSpeed = 80, DetectFly = true, DetectTP = true,
        Xray = false, XrayAlpha = 0.7, XrayKeepFloor = true,
        AntiVoid = false, AntiFling = false, AntiRagdoll = false, ClickDelete = false,
        FwdDist = 25, SafeSpot = "", SafeMarker = false, Spot1 = "", Spot2 = "", Spot3 = "",
        ThemeR = 255, ThemeG = 60, ThemeB = 60, BgPreset = "Dark",
        MenuAlpha = 0, MenuW = 520, MenuH = 460, TabsPos = "Top", Tilt = 0,
        Scene = "None", SceneDim = 0.4,
        Hitbox = false, HitboxSize = 8, AutoFire = false, FireDelay = 0.08, Bhop = false,
        Trigger = false, TriggerRadius = 40, TriggerFull = false, TriggerDelay = 0.12, TriggerAimOnly = false,
        GravityOn = false, GravityValue = 100, UnlockZoom = false, ClickTP = false,
        Speed = false, SpeedValue = 40,
        Jump = false, JumpValue = 70,
        InfJump = false, Noclip = false,
        Fly = false, FlySpeed = 60,
    }

    local T = {
        Bg = Color3.fromRGB(20, 20, 26), Panel = Color3.fromRGB(32, 32, 40),
        Side = Color3.fromRGB(26, 26, 33), Track = Color3.fromRGB(55, 55, 66),
        Accent = Color3.fromRGB(255, 60, 60), Text = Color3.fromRGB(235, 235, 240),
    }

    local running = true
    local connections = {}
    local function bind(sig, fn) local c = sig:Connect(fn); table.insert(connections, c); return c end

    local setters = {}
    Win.registerSection("Combat", S, setters)

    local gui = new("ScreenGui", {
        Name = "AddonMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    gui.Parent = getParent()
    Win.addGui(gui)
    Win.onTheme(function(nt) for k, v in pairs(nt) do T[k] = v end end)

    -- FOV circle
    local fovCircle = new("Frame", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(S.FOVRadius * 2, S.FOVRadius * 2), Visible = false,
    }, gui)
    corner(fovCircle, 9999)
    new("UIStroke", {Color = T.Accent, Thickness = 1.5}, fovCircle)

    -- Lock-on
    local currentTarget = nil

    -- True only if the player is on a DIFFERENT team than you.
    -- In games with no teams, everyone counts as an enemy.
    local function isTeammate(p)
        if LP.Team and p.Team then
            return p.Team == LP.Team
        end
        if not LP.Neutral and not p.Neutral and LP.TeamColor == p.TeamColor then
            return true
        end
        return false
    end

    local function visible(part, char)
        local cam = workspace.CurrentCamera
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {LP.Character, char}
        local origin = cam.CFrame.Position
        local hit = workspace:Raycast(origin, part.Position - origin, params)
        return hit == nil
    end

    local function getPart(char)
        return char:FindFirstChild(S.AimPart)
            or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("HumanoidRootPart")
    end

    local function validTarget(p)
        if not p or not p.Parent then return nil end
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return nil end
        local part = getPart(char)
        if not part then return nil end
        if S.TeamCheck and isTeammate(p) then return nil end
        local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if myRoot and (myRoot.Position - part.Position).Magnitude > S.MaxDistance then return nil end
        if S.WallCheck and not visible(part, char) then return nil end
        return part
    end

    local function findTarget()
        local cam = workspace.CurrentCamera
        local mouse = UIS:GetMouseLocation()
        local best, bestDist = nil, S.FOVRadius
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local part = validTarget(p)
                if part then
                    local pos, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen then
                        local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                        if d < bestDist then best, bestDist = p, d end
                    end
                end
            end
        end
        return best
    end

    local aimCF = nil

    local function aimStep()
        local mouse = UIS:GetMouseLocation()
        fovCircle.Visible = S.LockOn and S.ShowFOV
        fovCircle.Position = UDim2.fromOffset(mouse.X, mouse.Y)
        fovCircle.Size = UDim2.fromOffset(S.FOVRadius * 2, S.FOVRadius * 2)

        local holding = S.AlwaysOn or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        if not (S.LockOn and holding) then
            currentTarget = nil
            aimCF = nil
            return
        end

        if not (currentTarget and validTarget(currentTarget)) then
            currentTarget = findTarget()
        end
        if not currentTarget then
            aimCF = nil
            return
        end

        local part = validTarget(currentTarget)
        local cam = workspace.CurrentCamera
        if not (part and cam) then return end

        -- Keep our own rotation so smoothing builds up across frames
        -- (the default camera script rewrites cam.CFrame every frame)
        local pos = cam.CFrame.Position
        if not aimCF then aimCF = cam.CFrame end
        aimCF = CFrame.new(pos) * (aimCF - aimCF.Position)
        local aimPos = part.Position
        if S.Predict then aimPos = aimPos + part.AssemblyLinearVelocity * S.PredictAmt end
        local goal = CFrame.lookAt(pos, aimPos)
        aimCF = aimCF:Lerp(goal, math.clamp(S.Smooth, 0.01, 1))
        cam.CFrame = aimCF
    end

    -- Movement
    local origSpeed, origJump, origUseJumpPower
    local flyBV, flyBG

    local function getHum()
        return LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    end
    local function getRoot()
        return LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    end

    local function stopFly()
        if flyBV then flyBV:Destroy(); flyBV = nil end
        if flyBG then flyBG:Destroy(); flyBG = nil end
        local h = getHum()
        if h then h.PlatformStand = false end
    end

    local function flyStep()
        local root, hum, cam = getRoot(), getHum(), workspace.CurrentCamera
        if not (S.Fly and root and hum and cam) then
            if flyBV then stopFly() end
            return
        end
        if not flyBV or flyBV.Parent ~= root then
            stopFly()
            flyBV = new("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero}, root)
            flyBG = new("BodyGyro", {MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 9e4}, root)
        end
        hum.PlatformStand = true
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * S.FlySpeed or Vector3.zero
        flyBG.CFrame = cam.CFrame
    end

    local function moveStep()
        local hum = getHum()
        if hum then
            if S.Speed then
                if not origSpeed then origSpeed = hum.WalkSpeed end
                hum.WalkSpeed = S.SpeedValue
            elseif origSpeed then
                hum.WalkSpeed = origSpeed
                origSpeed = nil
            end

            if S.Jump then
                if not origJump then origJump = hum.JumpPower; origUseJumpPower = hum.UseJumpPower end
                hum.UseJumpPower = true
                hum.JumpPower = S.JumpValue
            elseif origJump then
                hum.UseJumpPower = origUseJumpPower
                hum.JumpPower = origJump
                origJump = nil
            end
        end
        flyStep()
    end

    bind(RunService.Stepped, function()
        if not running then return end
        if (S.Noclip or S.Fly) and LP.Character then
            for _, part in ipairs(LP.Character:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end
    end)

    bind(UIS.JumpRequest, function()
        if S.InfJump then
            local h = getHum()
            if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end)

    bind(LP.CharacterAdded, function()
        origSpeed, origJump = nil, nil
        flyBV, flyBG = nil, nil
    end)

    -- Health / character extras
    local origMax, origGravity, origZoomMax, origZoomMin
    local lastAliveCF
    local lastGroundCF, ragdollOff = nil, false
    local lastT = tick()
    local healthConn

    local safeSpot = nil
    local lastEscape = 0

    local function escapeNow()
        local root = getRoot()
        if not root then return end
        if safeSpot then
            root.CFrame = safeSpot
        else
            root.CFrame = root.CFrame + Vector3.new(0, 120, 0)
        end
        root.AssemblyLinearVelocity = Vector3.zero
    end

    local function hookHealth(char)
        if healthConn then healthConn:Disconnect(); healthConn = nil end
        local hum = char and char:WaitForChild("Humanoid", 5)
        if not hum then return end
        local lastH = hum.Health
        healthConn = hum.HealthChanged:Connect(function(h)
            local dropped = h < lastH - 0.5
            lastH = h
            if not running then return end
            if S.Escape and dropped and tick() - lastEscape > 1 then
                lastEscape = tick()
                escapeNow()
            end
            if S.God and h < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
        end)
    end

    bind(LP.CharacterAdded, function(char)
        origMax = nil
        task.spawn(hookHealth, char)
    end)
    if LP.Character then task.spawn(hookHealth, LP.Character) end

    local function extraStep()
        local now = tick()
        local dt = math.min(now - lastT, 0.5)
        lastT = now
        local hum, root = getHum(), getRoot()
        if root and hum and hum.Health > 0 then lastAliveCF = root.CFrame end

        if hum then
            if S.MaxHealthOn then
                if not origMax then origMax = hum.MaxHealth end
                if hum.MaxHealth ~= S.MaxHealthValue then hum.MaxHealth = S.MaxHealthValue end
            elseif origMax then
                hum.MaxHealth = origMax
                origMax = nil
            end

            if S.God then
                hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
            end

            if S.AutoHeal and hum.Health > 0 and hum.Health < hum.MaxHealth then
                hum.Health = math.min(hum.MaxHealth, hum.Health + S.HealRate * dt)
            end
        end

        if root and hum and hum.Health > 0 then
            if hum.FloorMaterial ~= Enum.Material.Air then lastGroundCF = root.CFrame end
            if S.AntiVoid and lastGroundCF and root.Position.Y < workspace.FallenPartsDestroyHeight + 100 then
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = lastGroundCF + Vector3.new(0, 4, 0)
            end
            if S.AntiFling and not S.Fly then
                if root.AssemblyLinearVelocity.Magnitude > 350 or root.AssemblyAngularVelocity.Magnitude > 150 then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
        if hum then
            if S.AntiRagdoll then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end)
                ragdollOff = true
            elseif ragdollOff then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                end)
                ragdollOff = false
            end
        end

        if S.Bhop and hum and UIS:IsKeyDown(Enum.KeyCode.Space)
            and hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        if S.NoFall and root then
            local v = root.AssemblyLinearVelocity
            if v.Y < -90 then
                root.AssemblyLinearVelocity = Vector3.new(v.X, -50, v.Z)
            end
        end

        if S.GravityOn then
            if not origGravity then origGravity = workspace.Gravity end
            workspace.Gravity = S.GravityValue
        elseif origGravity then
            workspace.Gravity = origGravity
            origGravity = nil
        end

        if S.UnlockZoom then
            if not origZoomMax then origZoomMax, origZoomMin = LP.CameraMaxZoomDistance, LP.CameraMinZoomDistance end
            LP.CameraMaxZoomDistance = 2000
            LP.CameraMinZoomDistance = 0.5
        elseif origZoomMax then
            LP.CameraMaxZoomDistance = origZoomMax
            LP.CameraMinZoomDistance = origZoomMin
            origZoomMax, origZoomMin = nil, nil
        end
    end

    -- Gun mods (generic: scans the tool you are holding)
    local AMMO = {"ammo", "clip", "mag", "bullets"}
    local RELOAD = {"reloadtime", "reload_time", "reloaddelay", "reload_delay"}
    local RELOADBOOL = {"reloading"}
    local DELAY = {"cooldown", "firedelay", "fire_delay", "shootdelay", "shoot_delay"}
    local RECOIL = {"recoil", "kick", "camshake", "camerashake"}
    local SPREAD = {"spread", "bloom", "inaccuracy"}
    local maxSeen = setmetatable({}, {__mode = "k"})
    local gunRestore = {}

    local function has(name, list)
        name = string.lower(name)
        for _, k in ipairs(list) do
            if string.find(name, k, 1, true) then return true end
        end
        return false
    end

    local function remember(fn)
        if #gunRestore < 300 then table.insert(gunRestore, fn) end
    end

    local function handleSlot(holder, key, value, set)
        if type(value) == "boolean" then
            if S.NoReload and value and has(key, RELOADBOOL) then
                remember(function() set(true) end)
                set(false)
            end
            return
        end
        if type(value) ~= "number" then return end
        if has(key, RECOIL) then
            if S.NoRecoil and value ~= 0 then
                remember(function() set(value) end)
                set(0)
            end
        elseif has(key, SPREAD) then
            if S.NoSpread and value ~= 0 then
                remember(function() set(value) end)
                set(0)
            end
        elseif has(key, RELOAD) then
            if S.NoReload and value ~= 0 then
                remember(function() set(value) end)
                set(0)
            end
        elseif has(key, DELAY) then
            if S.RapidFire and value ~= 0 then
                remember(function() set(value) end)
                set(0)
            end
        elseif has(key, AMMO) and S.InfAmmo then
            local t = maxSeen[holder]
            if not t then t = {}; maxSeen[holder] = t end
            if not t[key] or value > t[key] then
                t[key] = value
            elseif value < t[key] then
                set(t[key])
            end
        end
    end

    local function patchTable(t, depth)
        if depth > 3 then return end
        for k, v in pairs(t) do
            if type(k) == "string" then
                if type(v) == "table" then
                    patchTable(v, depth + 1)
                else
                    handleSlot(t, k, v, function(nv) pcall(function() t[k] = nv end) end)
                end
            end
        end
    end

    local function processInstance(d)
        if d:IsA("IntValue") or d:IsA("NumberValue") or d:IsA("BoolValue") then
            handleSlot(d, d.Name, d.Value, function(v) d.Value = v end)
        elseif d:IsA("ModuleScript") then
            pcall(function()
                local m = require(d)
                if type(m) == "table" then patchTable(m, 0) end
            end)
        end
        for k, v in pairs(d:GetAttributes()) do
            handleSlot(d, "@" .. k, v, function(nv) d:SetAttribute(k, nv) end)
        end
    end

    local function gunStep()
        if not (S.InfAmmo or S.NoReload or S.RapidFire or S.NoRecoil or S.NoSpread) then return end
        local char = LP.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if not tool then return end
        processInstance(tool)
        for _, d in ipairs(tool:GetDescendants()) do
            processInstance(d)
        end
    end

    local function restoreGun()
        for _, fn in ipairs(gunRestore) do pcall(fn) end
        gunRestore = {}
    end

    -- No recoil (camera + mouse): cancels upward kick and can pull the aim
    -- down / sideways while you hold left click with a tool equipped.
    --   RecoilStrength = how much of the upward camera kick to cancel (0..1)
    --   RecoilPull     = steady downward pull (pixels per frame @60fps)
    --   RecoilSide     = steady sideways pull (negative = left, positive = right)
    local lastPitch, pullAccY, pullAccX, injectedY = nil, 0, 0, 0
    local function recoilStep(dt)
        local cam = workspace.CurrentCamera
        if not cam then return end
        local char = LP.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        local firing = tool ~= nil and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        local pitch = math.asin(math.clamp(cam.CFrame.LookVector.Y, -1, 1))
        if not (S.NoRecoil and firing) then
            lastPitch, pullAccY, pullAccX, injectedY = pitch, 0, 0, 0
            return
        end

        -- 1) undo sudden upward kicks that did NOT come from your own mouse
        if lastPitch and not currentTarget then
            local md = UIS:GetMouseDelta()
            local delta = pitch - lastPitch
            if delta > 0.0004 and math.abs(md.Y - injectedY) < 2 then
                local undo = delta * math.clamp(S.RecoilStrength, 0, 1)
                cam.CFrame = cam.CFrame * CFrame.Angles(-undo, 0, 0)
                pitch = pitch - undo
            end
        end

        -- 2) steady pull down / sideways (uses mousemoverel if your executor has it)
        injectedY = 0
        if (S.RecoilPull > 0 or S.RecoilSide ~= 0) and not currentTarget then
            pullAccY += S.RecoilPull * dt * 60
            pullAccX += S.RecoilSide * dt * 60
            local wholeY = math.floor(pullAccY)
            local wholeX = pullAccX >= 0 and math.floor(pullAccX) or math.ceil(pullAccX)
            if wholeY >= 1 or wholeX ~= 0 then
                pullAccY -= wholeY
                pullAccX -= wholeX
                if mousemoverel then
                    pcall(mousemoverel, wholeX, wholeY)
                    injectedY = wholeY
                else
                    local a = math.rad(wholeY * 0.12)
                    local yaw = math.rad(wholeX * 0.12)
                    local c = cam.CFrame
                    cam.CFrame = CFrame.new(c.Position) * CFrame.Angles(0, -yaw, 0) * (c - c.Position) * CFrame.Angles(-a, 0, 0)
                    pitch -= a
                end
            end
        end
        lastPitch = pitch
    end

    -- Hitbox expander (enemies only, client side)
    local hitboxOrig = {}

    local function restoreHitboxes()
        for part, o in pairs(hitboxOrig) do
            pcall(function()
                part.Size = o.Size
                part.Transparency = o.Transparency
                part.CanCollide = o.CanCollide
            end)
        end
        hitboxOrig = {}
    end

    local function hitboxStep()
        if not S.Hitbox then
            if next(hitboxOrig) then restoreHitboxes() end
            return
        end
        for part in pairs(hitboxOrig) do
            if not part.Parent then hitboxOrig[part] = nil end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if root then
                    if S.TeamCheck and isTeammate(p) then
                        local o = hitboxOrig[root]
                        if o then
                            root.Size = o.Size
                            root.Transparency = o.Transparency
                            root.CanCollide = o.CanCollide
                            hitboxOrig[root] = nil
                        end
                    else
                        if not hitboxOrig[root] then
                            hitboxOrig[root] = {Size = root.Size, Transparency = root.Transparency, CanCollide = root.CanCollide}
                        end
                        root.Size = Vector3.new(S.HitboxSize, S.HitboxSize, S.HitboxSize)
                        root.Transparency = 0.75
                        root.CanCollide = false
                    end
                end
            end
        end
    end

    -- Anti-hack detector (flags players moving in ways normal play can't) ----
    local track = {}
    local flagged = {}       -- player -> {reason, untilT}
    local manualMark = {}    -- userId -> true
    local hackDirty = true
    local markFolder = new("Folder", {Name = "SuspectMarks"}, getParent())
    local marks = {}
    local refreshHackList
    local stopView

    local function setFlag(p, reason)
        local f = flagged[p]
        if not f or f.reason ~= reason then hackDirty = true end
        flagged[p] = {reason = reason, untilT = tick() + 60}
    end

    local function clearMark(p)
        if marks[p] then pcall(function() marks[p]:Destroy() end); marks[p] = nil end
    end

    local function detectStep()
        local now = tick()
        if S.Detect then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then
                    local char = p.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if hum and root and hum.Health > 0 then
                        local st = track[p]
                        if not st or st.char ~= char then
                            track[p] = {char = char, pos = root.Position, t = now, speed = 0, fly = 0, tps = {}}
                        else
                            local dt = now - st.t
                            if dt > 0.05 then
                                local delta = root.Position - st.pos
                                local seated = hum.SeatPart ~= nil
                                if delta.Magnitude > 150 and dt < 1 then
                                    if S.DetectTP then
                                        table.insert(st.tps, now)
                                        while #st.tps > 0 and now - st.tps[1] > 20 do table.remove(st.tps, 1) end
                                        if #st.tps >= 3 then setFlag(p, "Teleporting") end
                                    end
                                else
                                    local horiz = Vector3.new(delta.X, 0, delta.Z).Magnitude / dt
                                    local vy = delta.Y / dt
                                    if horiz > S.DetectSpeed and not seated then
                                        st.speed += dt
                                    else
                                        st.speed = math.max(0, st.speed - dt * 2)
                                    end
                                    if st.speed >= 1.5 then
                                        setFlag(p, "Speed " .. math.floor(horiz) .. " studs/s")
                                    end
                                    local okS, state = pcall(function() return hum:GetState() end)
                                    local airborne = hum.FloorMaterial == Enum.Material.Air
                                        and not (okS and (state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Swimming))
                                    if S.DetectFly and airborne and not seated and math.abs(vy) < 3 then
                                        st.fly += dt
                                    else
                                        st.fly = math.max(0, st.fly - dt * 2)
                                    end
                                    if st.fly >= 4 then setFlag(p, "Flying / hovering") end
                                end
                                st.pos = root.Position
                                st.t = now
                            end
                        end
                    end
                end
            end
        end

        -- manual marks + expiry of automatic flags
        for _, p in ipairs(Players:GetPlayers()) do
            if manualMark[p.UserId] then
                if not flagged[p] or flagged[p].reason ~= "Marked by you" then hackDirty = true end
                flagged[p] = {reason = "Marked by you", untilT = math.huge}
            elseif flagged[p] and (flagged[p].reason == "Marked by you" or flagged[p].untilT < now) then
                flagged[p] = nil
                hackDirty = true
            end
        end
        for p in pairs(flagged) do
            if not p.Parent then flagged[p] = nil; track[p] = nil; hackDirty = true end
        end

        -- name tags above flagged players
        for p, f in pairs(flagged) do
            local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if S.MarkSuspects and root then
                local m = marks[p]
                if not m or not m.Parent or m.Adornee ~= root then
                    clearMark(p)
                    m = new("BillboardGui", {
                        Adornee = root, AlwaysOnTop = true, Size = UDim2.fromOffset(190, 22),
                        StudsOffset = Vector3.new(0, 5, 0), ResetOnSpawn = false, MaxDistance = math.huge,
                    }, markFolder)
                    local lbl = new("TextLabel", {
                        Name = "L", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(200, 40, 40),
                        BackgroundTransparency = 0.25, TextColor3 = Color3.new(1, 1, 1),
                        Font = Enum.Font.GothamBold, TextSize = 12,
                    }, m)
                    corner(lbl, 5)
                    marks[p] = m
                end
                m.L.Text = "SUSPECT: " .. f.reason
            else
                clearMark(p)
            end
        end
        for p in pairs(marks) do
            if not flagged[p] then clearMark(p) end
        end

        if hackDirty and refreshHackList then
            hackDirty = false
            refreshHackList()
        end
    end

    -- X-Ray (Minecraft style: walls turn see-through) ------------------------
    local xrayOrig = setmetatable({}, {__mode = "k"})
    local xrayConn
    local xrayBusy = false
    local xrayLast = 0

    local function xrayProtected(d)
        local cam = workspace.CurrentCamera
        if cam and d:IsDescendantOf(cam) then return true end
        if d:FindFirstAncestorOfClass("Tool") or d:FindFirstAncestorOfClass("Accessory") then return true end
        local m = d:FindFirstAncestorOfClass("Model")
        while m do
            if m:FindFirstChildOfClass("Humanoid") then return true end
            m = m:FindFirstAncestorOfClass("Model")
        end
        return false
    end

    local function belowFloor(d)
        local root = getRoot()
        return S.XrayKeepFloor and root ~= nil and (d.Position.Y + d.Size.Y / 2) < (root.Position.Y - 3.5)
    end

    local function xrayApplyPart(d)
        if not d:IsA("BasePart") or d:IsA("Terrain") then return end
        if xrayOrig[d] ~= nil then return end
        if d.Transparency >= 0.99 then return end
        if xrayProtected(d) then return end
        if belowFloor(d) then return end
        xrayOrig[d] = d.Transparency
        d.Transparency = math.max(d.Transparency, S.XrayAlpha)
    end

    local function xrayScan()
        if xrayBusy then return end
        xrayBusy = true
        task.spawn(function()
            for part, t in pairs(xrayOrig) do
                if S.XrayKeepFloor and part.Parent and belowFloor(part) then
                    pcall(function() part.Transparency = t end)
                    xrayOrig[part] = nil
                end
            end
            local n = 0
            for _, d in ipairs(workspace:GetDescendants()) do
                if not (running and S.Xray) then break end
                pcall(xrayApplyPart, d)
                n += 1
                if n % 400 == 0 then task.wait() end
            end
            xrayBusy = false
        end)
    end

    local function xrayRestore()
        for part, t in pairs(xrayOrig) do
            pcall(function() part.Transparency = t end)
            xrayOrig[part] = nil
        end
    end

    local function xrayReapply()
        for part, t in pairs(xrayOrig) do
            pcall(function() part.Transparency = math.max(t, S.XrayAlpha) end)
        end
    end

    local function xraySet(on)
        if on then
            xrayScan()
            if not xrayConn then
                xrayConn = workspace.DescendantAdded:Connect(function(d)
                    if S.Xray then pcall(xrayApplyPart, d) end
                end)
            end
        else
            if xrayConn then xrayConn:Disconnect(); xrayConn = nil end
            xrayRestore()
        end
    end

    local function xrayRefresh()
        xrayRestore()
        if S.Xray then xrayScan() end
    end

    local function xrayStep()
        if S.Xray and tick() - xrayLast > 5 then
            xrayLast = tick()
            xrayScan()
        end
    end

    task.spawn(function()
        while running do
            pcall(gunStep)
            pcall(hitboxStep)
            pcall(detectStep)
            pcall(xrayStep)
            task.wait(0.2)
        end
    end)

    -- Small on-screen message
    local function notify(msg)
        local t = new("TextLabel", {
            Size = UDim2.new(0, 360, 0, 30), Position = UDim2.new(0.5, -180, 1, -80),
            BackgroundColor3 = T.Panel, TextColor3 = T.Text, Font = Enum.Font.Gotham,
            TextSize = 13, Text = msg,
        }, gui)
        corner(t)
        new("UIStroke", {Color = T.Accent, Thickness = 1}, t)
        task.delay(3, function() if t then t:Destroy() end end)
    end

    -- Bullets through walls (needs hookmetamethod; only for games where the client does the shot raycast)
    local wbInstalled = false
    local function installWallbang()
        if wbInstalled then return true end
        if not (hookmetamethod and getnamecallmethod) then return false end
        local old
        local function hook(self, ...)
            local method = getnamecallmethod()
            if running and S.Wallbang and method == "Raycast" and self == workspace
                and not (checkcaller and checkcaller()) then
                local char = LP.Character
                if char and char:FindFirstChildOfClass("Tool")
                    and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                    local origin, direction = ...
                    local enemies = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LP and p.Character and not (S.TeamCheck and isTeammate(p)) then
                            table.insert(enemies, p.Character)
                        end
                    end
                    if #enemies > 0 and typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
                        local np = RaycastParams.new()
                        np.FilterType = Enum.RaycastFilterType.Include
                        np.FilterDescendantsInstances = enemies
                        local res = old(self, origin, direction, np)
                        if res then return res end
                    end
                end
            end
            return old(self, ...)
        end
        local ok = pcall(function()
            old = hookmetamethod(game, "__namecall", newcclosure and newcclosure(hook) or hook)
        end)
        wbInstalled = ok and old ~= nil
        return wbInstalled
    end

    -- Radar
    local radar = new("Frame", {
        Size = UDim2.fromOffset(160, 160), Position = UDim2.new(1, -180, 0, 20),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
        BorderSizePixel = 0, Visible = false,
    }, gui)
    corner(radar, 9999)
    new("UIStroke", {Color = T.Accent, Thickness = 1.5}, radar)
    new("Frame", {
        Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, radar)
    local radarDots = {}

    -- Crosshair
    local cross = new("Frame", {
        Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Visible = false,
    }, gui)
    local crossH = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, cross)
    local crossV = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, cross)

    -- FPS / ping label
    local statsL = new("TextLabel", {
        Size = UDim2.fromOffset(260, 20), Position = UDim2.new(0, 10, 0, 44), BackgroundTransparency = 1,
        Text = "", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, Font = Enum.Font.GothamBold,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Visible = false,
    }, gui)
    local fpsAvg, lastFrame = 60, tick()

    local function hudStep()
        statsL.Visible = S.StatsHUD
        if S.StatsHUD then
            local now = tick()
            fpsAvg = fpsAvg + ((1 / math.max(now - lastFrame, 0.001)) - fpsAvg) * 0.1
            lastFrame = now
            local ping = 0
            pcall(function() ping = LP:GetNetworkPing() * 1000 end)
            statsL.Text = string.format("FPS %d  |  Ping %d ms  |  Players %d",
                math.floor(fpsAvg), math.floor(ping), #Players:GetPlayers())
        end

        cross.Visible = S.Crosshair
        if S.Crosshair then
            crossH.Size = UDim2.fromOffset(S.CrosshairSize, 2)
            crossV.Size = UDim2.fromOffset(2, S.CrosshairSize)
        end

        radar.Visible = S.Radar
        if not S.Radar then return end
        local root, cam = getRoot(), workspace.CurrentCamera
        if not (root and cam) then return end
        local i = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    i += 1
                    local dot = radarDots[i]
                    if not dot then
                        dot = new("Frame", {
                            Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
                        }, radar)
                        corner(dot, 3)
                        radarDots[i] = dot
                    end
                    local rel = cam.CFrame:VectorToObjectSpace(r.Position - root.Position)
                    local v = Vector2.new(rel.X, rel.Z) / S.RadarRange * 80
                    if v.Magnitude > 76 then v = v.Unit * 76 end
                    dot.Position = UDim2.new(0.5, v.X, 0.5, v.Y)
                    dot.BackgroundColor3 = isTeammate(p) and Color3.fromRGB(50, 220, 90) or Color3.fromRGB(255, 50, 50)
                    dot.Visible = true
                end
            end
        end
        for j = i + 1, #radarDots do radarDots[j].Visible = false end
    end

    -- FPS boost
    local fpsSaved
    local disabledFx = {}
    local function setFPSBoost(on)
        if on then
            if fpsSaved then return end
            fpsSaved = {shadows = Lighting.GlobalShadows}
            Lighting.GlobalShadows = false
            pcall(function()
                fpsSaved.quality = settings().Rendering.QualityLevel
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            end)
            for _, d in ipairs(workspace:GetDescendants()) do
                if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Trail")) and d.Enabled then
                    d.Enabled = false
                    table.insert(disabledFx, d)
                end
            end
        elseif fpsSaved then
            Lighting.GlobalShadows = fpsSaved.shadows
            if fpsSaved.quality then
                pcall(function() settings().Rendering.QualityLevel = fpsSaved.quality end)
            end
            for _, d in ipairs(disabledFx) do pcall(function() d.Enabled = true end) end
            disabledFx = {}
            fpsSaved = nil
        end
    end

    -- Random teleport ---------------------------------------------------
    local function tpToRandom()
        local mine = getRoot()
        if not mine then return end
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            local r = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if r then table.insert(list, r) end
        end
        if #list > 0 then mine.CFrame = list[math.random(#list)].CFrame * CFrame.new(0, 0, 3) end
    end

    -- Return to where you died after respawning
    bind(LP.CharacterAdded, function(char)
        local target = lastAliveCF
        if not (S.DeathReturn and target) then return end
        local hrp = char:WaitForChild("HumanoidRootPart", 5)
        task.wait(0.3)
        if hrp and S.DeathReturn and running then hrp.CFrame = target end
    end)

    local function restoreExtras()
        pcall(setFPSBoost, false)
        pcall(restoreGun)
        pcall(restoreHitboxes)
        if stopView then pcall(stopView) end
        pcall(xraySet, false)
        pcall(function() markFolder:Destroy() end)
        if healthConn then healthConn:Disconnect(); healthConn = nil end
        local hum = getHum()
        if hum then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
            pcall(function()
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            end)
            if origMax then hum.MaxHealth = origMax end
        end
        if origGravity then workspace.Gravity = origGravity end
        if origZoomMax then
            LP.CameraMaxZoomDistance = origZoomMax
            LP.CameraMinZoomDistance = origZoomMin
        end
    end

    -- Trigger bot (auto shoot when an enemy is inside the circle)
    local lastShot = 0

    local function doClick()
        if mouse1click then
            pcall(mouse1click)
        else
            local m = UIS:GetMouseLocation()
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(m.X, m.Y, 0, true, game, 0)
                vim:SendMouseButtonEvent(m.X, m.Y, 0, false, game, 0)
            end)
        end
    end

    -- Shared firing helpers (Full Auto + Shotgun mode) ----------------------
    local function overMenu()
        local m = Win.main
        if not m.Visible then return false end
        local mp = UIS:GetMouseLocation()
        local ap, as = m.AbsolutePosition, m.AbsoluteSize
        return mp.X >= ap.X and mp.X <= ap.X + as.X and mp.Y >= ap.Y and mp.Y <= ap.Y + as.Y
    end

    -- Fires the equipped tool once. Method: Tool = tool:Activate(), Click = fake mouse click, Both = both.
    local function fireOnce()
        local char = LP.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if not tool then return end
        local m = S.FireMethod
        if m == "Tool" or m == "Both" then
            pcall(function() tool:Activate() end)
            pcall(function() tool:Deactivate() end)
        end
        if m == "Click" or m == "Both" then doClick() end
    end

    local function triggerStep()
        if not S.Trigger then return end
        if S.TriggerAimOnly and not (S.AlwaysOn or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
            return
        end
        if tick() - lastShot < S.TriggerDelay then return end
        local cam = workspace.CurrentCamera
        local mouse = UIS:GetMouseLocation()
        local radius = S.TriggerFull and S.FOVRadius or S.TriggerRadius
        local found = false
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not found then
                local part = validTarget(p)
                if part then
                    local parts = {part}
                    local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then table.insert(parts, hrp) end
                    for _, pt in ipairs(parts) do
                        local pos, onScreen = cam:WorldToViewportPoint(pt.Position)
                        if onScreen and (Vector2.new(pos.X, pos.Y) - mouse).Magnitude <= radius then
                            found = true
                        end
                    end
                end
            end
        end
        if found then
            lastShot = tick()
            task.spawn(doClick)
        end
    end

    -- Auto fire: hold left mouse to keep clicking
    local lastAuto = 0
    local function autoFireStep()
        if not S.AutoFire then return end
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
        if overMenu() then return end
        if tick() - lastAuto < S.FireDelay then return end
        lastAuto = tick()
        task.spawn(doClick)
    end

    -- Force Full Auto: any gun keeps firing while you hold left click
    local lastForce = 0
    local function forceAutoStep()
        if not S.ForceAuto then return end
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
        if UIS:GetFocusedTextBox() or overMenu() then return end
        if tick() - lastForce < S.ForceDelay then return end
        lastForce = tick()
        task.spawn(fireOnce)
    end

    -- Shotgun mode: every click fires a rapid burst of extra shots
    local bursting = false
    bind(UIS.InputBegan, function(i, gp)
        if not S.Shotgun or bursting or gp then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if overMenu() then return end
        local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
        if not tool then return end
        bursting = true
        task.spawn(function()
            for _ = 2, S.ShotCount do
                if not (running and S.Shotgun) then break end
                task.wait(S.ShotGap)
                fireOnce()
            end
            bursting = false
        end)
    end)

    -- Ctrl + Left Click teleport
    local mouseObj = LP:GetMouse()
    bind(UIS.InputBegan, function(i, gp)
        if S.ClickTP and i.UserInputType == Enum.UserInputType.MouseButton1
            and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
            local root = getRoot()
            if root and mouseObj.Hit then
                root.CFrame = CFrame.new(mouseObj.Hit.Position + Vector3.new(0, 3, 0))
            end
        end
    end)

    -- Alt + Click: hide a part locally (undo with the button in Misc)
    local deleted = {}
    bind(UIS.InputBegan, function(i, gp)
        if gp or not S.ClickDelete then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 and UIS:IsKeyDown(Enum.KeyCode.LeftAlt) then
            local t = mouseObj.Target
            if t and t:IsA("BasePart") and not t:IsA("Terrain") and not t:FindFirstAncestorOfClass("Tool") then
                local m = t:FindFirstAncestorOfClass("Model")
                if not (m and m:FindFirstChildOfClass("Humanoid")) then
                    table.insert(deleted, {part = t, parent = t.Parent})
                    t.Parent = nil
                end
            end
        end
    end)
    local function undoDelete()
        local d = table.remove(deleted)
        if d and d.part then pcall(function() d.part.Parent = d.parent end) end
    end

    -- Panic + server hop ------------------------------------------------
    local PANIC_OFF = {
        "LockOn", "AlwaysOn", "Trigger", "AutoFire", "Hitbox", "Fly", "Speed", "Jump", "Noclip",
        "InfJump", "Bhop", "God", "Escape", "InfAmmo", "NoReload", "RapidFire", "NoRecoil", "NoSpread", "ForceAuto", "Shotgun",
        "Xray", "ClickTP", "ClickDelete", "Radar", "Crosshair", "StatsHUD", "GravityOn", "MaxHealthOn", "AutoHeal",
    }
    local function panic()
        Win.setToggleById("esp_Master", false)
        for _, k in ipairs(PANIC_OFF) do Win.setToggleById("c_" .. k, false) end
        S.Wallbang = false
        pcall(restoreGun)
        if stopView then pcall(stopView) end
        Win.main.Visible = false
    end

    local function serverHop()
        notify("Looking for another server...")
        local ok, res = pcall(function()
            local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if ok and type(res) == "table" and res.data then
            for _, sv in ipairs(res.data) do
                if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then
                    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LP) end)
                    return
                end
            end
        end
        notify("No other server found")
    end

    -- UI (builds into the shared window) -------------------------------
    local page -- the tab currently being built; row/header/toggle/slider/... add to it

    local function row(h)
        local r = new("Frame", {Size = UDim2.new(1, 0, 0, h or 32), BackgroundColor3 = T.Panel, BorderSizePixel = 0}, page)
        corner(r)
        return r
    end

    local function header(text)
        new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = string.upper(text),
            TextColor3 = T.Accent, Font = Enum.Font.GothamBold, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, page)
    end

    local function toggle(text, key, cb)
        local wrap = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        }, page)
        new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, wrap)
        local r = new("Frame", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, BorderSizePixel = 0, LayoutOrder = 1,
        }, wrap)
        corner(r)
        new("TextLabel", {
            Size = UDim2.new(1, -132, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local sw = new("TextButton", {
            Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -50, 0.5, -10),
            Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        }, r)
        corner(sw, 10)
        local knob = new("Frame", {Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, sw)
        corner(knob, 8)
        local function set(v)
            S[key] = v
            sw.BackgroundColor3 = v and T.Accent or T.Track
            knob.Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
            if cb then cb(v) end
        end
        bind(sw.MouseButton1Click, function() set(not S[key]) end)
        set(S[key])
        setters[key] = function(v) set(v) end
        Win.registerAction("c_" .. key, function() set(not S[key]) end)
        Win.registerToggleInfo("c_" .. key, page.Name .. ": " .. text, function() return S[key] end, function(v) set(v) end)
        Win.attachFav(r, "c_" .. key)
        Win.attachBind(r, wrap, "c_" .. key)
    end

    local function slider(text, key, min, max, dec, cb)
        local r = row(46)
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0, 4), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local track = new("Frame", {
            Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, 32),
            BackgroundColor3 = T.Track, BorderSizePixel = 0,
        }, r)
        corner(track, 3)
        local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, track)
        corner(fill, 3)
        local hit = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, -8), BackgroundTransparency = 1, Text = "",
        }, track)
        local function set(v)
            v = math.clamp(v, min, max)
            local m = 10 ^ dec
            v = math.floor(v * m + 0.5) / m
            S[key] = v
            fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            lbl.Text = text .. ": " .. tostring(v)
            if cb then cb(v) end
        end
        local dragging = false
        local function fromX(x)
            set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1))
        end
        bind(hit.InputBegan, function(i) if isPress(i) then dragging = true; fromX(i.Position.X) end end)
        bind(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
        bind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
        set(S[key])
        setters[key] = set
    end

    -- onClick runs only when the person clicks (not when a config loads)
    local function cycle(text, key, options, cb, onClick)
        local r = row()
        new("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(84, 22), Position = UDim2.new(1, -94, 0.5, -11),
            BackgroundColor3 = T.Track, TextColor3 = T.Text, Font = Enum.Font.GothamBold,
            TextSize = 12, Text = S[key], BorderSizePixel = 0,
        }, r)
        corner(b, 5)
        bind(b.MouseButton1Click, function()
            local idx = table.find(options, S[key]) or 0
            S[key] = options[idx % #options + 1]
            b.Text = S[key]
            if cb then cb(S[key]) end
            if onClick then onClick(S[key]) end
        end)
        setters[key] = function(v) S[key] = v; b.Text = tostring(v); if cb then cb(v) end end
    end

    local function button(text, cb)
        local b = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Panel, Text = text,
            TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
        }, page)
        corner(b)
        bind(b.MouseButton1Click, cb)
        return b
    end

    -- A row with a label and a hotkey button for something that isn't a toggle
    local function actionRow(text, id, fn)
        local r = row()
        new("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        Win.registerAction(id, fn)
        Win.makeKeyButton(r, id)
    end

    -- Safe spot + teleport helpers ------------------------------------------
    local safeMarker
    local function cfToStr(cf)
        local pos = cf.Position
        return string.format("%.2f,%.2f,%.2f", pos.X, pos.Y, pos.Z)
    end
    local function strToCF(str)
        local x, y, z = string.match(str or "", "^(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)$")
        if x and y and z then return CFrame.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0) end
        return nil
    end
    local function updateSafeMarker()
        if safeMarker then safeMarker:Destroy(); safeMarker = nil end
        if S.SafeMarker and safeSpot then
            safeMarker = new("Part", {
                Name = "SafeSpotMarker", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
                Size = Vector3.new(4, 0.4, 4), Material = Enum.Material.Neon, Color = T.Accent,
                Transparency = 0.35, CFrame = safeSpot - Vector3.new(0, 2.8, 0),
            }, workspace)
        end
    end
    setters.SafeSpot = function(v)
        S.SafeSpot = v
        safeSpot = strToCF(v)
        updateSafeMarker()
    end
    local function setSafe()
        local r = getRoot()
        if not r then return end
        safeSpot = r.CFrame
        S.SafeSpot = cfToStr(r.CFrame)
        updateSafeMarker()
        notify("Safe spot saved")
    end
    local function goSafe()
        local r = getRoot()
        if not r then return end
        if safeSpot then
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = safeSpot
        else
            notify("Save a safe spot first")
        end
    end
    local function tpForward()
        local root, cam = getRoot(), workspace.CurrentCamera
        if not (root and cam) then return end
        local look = cam.CFrame.LookVector
        look = Vector3.new(look.X, 0, look.Z)
        if look.Magnitude < 0.01 then look = root.CFrame.LookVector end
        root.CFrame = root.CFrame + look.Unit * S.FwdDist
    end

    ---------------------------------------------------------------------
    -- AIM tab
    ---------------------------------------------------------------------
    page = Win.addTab("Aim", 1)
    header("Lock-On (hold Right Mouse)")
    toggle("Lock-On Enabled (Safe)", "LockOn")
    toggle("Always On (no key needed)", "AlwaysOn")
    toggle("Show FOV Circle", "ShowFOV")
    slider("FOV Radius", "FOVRadius", 40, 500, 0)
    slider("Smoothness (1 = snap)", "Smooth", 0.05, 1, 2)
    cycle("Target Part", "AimPart", {"Head", "UpperTorso", "HumanoidRootPart"})
    toggle("Team Check", "TeamCheck")
    toggle("Wall Check", "WallCheck")
    slider("Max Distance", "MaxDistance", 100, 3000, 0)
    header("Prediction")
    toggle("Predict Moving Targets", "Predict")
    slider("Prediction Amount", "PredictAmt", 0.02, 0.4, 2)

    ---------------------------------------------------------------------
    -- GUNS tab
    ---------------------------------------------------------------------
    page = Win.addTab("Guns", 2)
    header("Trigger Bot")
    toggle("Trigger Bot (auto shoot)", "Trigger")
    toggle("Trigger: Use Full FOV Circle", "TriggerFull")
    slider("Trigger Radius", "TriggerRadius", 5, 300, 0)
    slider("Shoot Delay (sec)", "TriggerDelay", 0.03, 0.6, 2)
    toggle("Trigger Only While Aiming", "TriggerAimOnly")
    header("Auto Fire")
    toggle("Auto Fire (hold left click)", "AutoFire")
    slider("Auto Fire Delay (sec)", "FireDelay", 0.03, 0.5, 2)
    header("Gun Mods (equip a gun first)")
    toggle("Infinite Ammo", "InfAmmo")
    toggle("No Reload", "NoReload")
    toggle("Rapid Fire (no fire delay)", "RapidFire")
    button("Restore Gun Values", function() restoreGun() end)
    header("Full Auto & Shotgun Mode (equip a gun)")
    toggle("Force Full Auto (hold left click)", "ForceAuto")
    slider("Full Auto Delay (sec, lower = faster)", "ForceDelay", 0.02, 0.4, 2)
    toggle("Shotgun Mode (burst on every click)", "Shotgun")
    slider("Shots Per Click", "ShotCount", 2, 15, 0)
    slider("Gap Between Shots (sec)", "ShotGap", 0, 0.1, 2)
    cycle("Fire Method (Tool / Click / Both)", "FireMethod", {"Tool", "Click", "Both"})
    header("No Recoil (hold left click with a gun)")
    toggle("No Recoil", "NoRecoil", function(v) if not v then restoreGun() end end)
    slider("Cancel Upward Kick (1 = full)", "RecoilStrength", 0, 1, 2)
    slider("Pull Down Amount", "RecoilPull", 0, 30, 1)
    slider("Pull Sideways (- left / + right)", "RecoilSide", -15, 15, 1)
    actionRow("No Recoil Hotkey", "c_NoRecoil", function()
        Win.setToggleById("c_NoRecoil", not S.NoRecoil)
    end)
    toggle("No Spread", "NoSpread", function(v) if not v then restoreGun() end end)
    header("Hit Registration")
    toggle("Expand Enemy Hitboxes", "Hitbox")
    slider("Hitbox Size", "HitboxSize", 2, 30, 0)

    ---------------------------------------------------------------------
    -- MOVEMENT tab
    ---------------------------------------------------------------------
    page = Win.addTab("Movement", 3)
    header("Speed & Jump")
    toggle("Speed", "Speed")
    slider("Walk Speed - Safe (Up to 25)", "SpeedValue", 16, 150, 0)
    toggle("Jump Power", "Jump")
    slider("Jump Value", "JumpValue", 50, 250, 0)
    toggle("Infinite Jump", "InfJump")
    toggle("Bunny Hop (hold Space)", "Bhop")
    header("Flight & Collision")
    toggle("Noclip (Safe)", "Noclip")
    toggle("Fly (WASD, Space/Ctrl)", "Fly", function(v) if not v then stopFly() end end)
    slider("Fly Speed", "FlySpeed", 10, 200, 0)
    header("Teleport")
    toggle("Ctrl + Click Teleport", "ClickTP")

    ---------------------------------------------------------------------
    -- HEALTH tab
    ---------------------------------------------------------------------
    page = Win.addTab("Health", 4)
    header("Protection")
    toggle("God Mode (keeps health full)", "God", function(v)
        if not v then
            local h = getHum()
            if h then pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end) end
        end
    end)
    toggle("No Fall Damage (soft)", "NoFall")
    toggle("Escape When Hit", "Escape")
    button("Set Safe Spot Here", function() setSafe() end)
    button("Go To Safe Spot", function() goSafe() end)
    header("Health Values")
    toggle("Custom Max Health", "MaxHealthOn")
    slider("Max Health", "MaxHealthValue", 100, 10000, 0)
    slider("Health Amount", "HealthValue", 1, 10000, 0)
    button("Apply Health Amount", function()
        local h = getHum()
        if not h then return end
        if S.HealthValue > h.MaxHealth then h.MaxHealth = S.HealthValue end
        h.Health = S.HealthValue
    end)
    button("Heal To Full", function()
        local h = getHum()
        if h then h.Health = h.MaxHealth end
    end)
    toggle("Auto Heal / Health Regen (Safe)", "AutoHeal")
    slider("Heal Per Second", "HealRate", 1, 200, 0)
    header("Hotkeys")
    actionRow("Go To Safe Spot", "act_escape", function() escapeNow() end)
    actionRow("Heal To Full", "act_heal", function()
        local h = getHum()
        if h then h.Health = h.MaxHealth end
    end)

    ---------------------------------------------------------------------
    -- PLAYERS tab (shared with the combined player list built by the ESP module)
    ---------------------------------------------------------------------
    page = Win.addTab("Players", 8)
    header("Random Teleport")
    button("Teleport To Random Player Now", function() tpToRandom() end)
    Win.setDefaultBind("act_randomtp", "T")
    actionRow("Random TP Hotkey", "act_randomtp", function() tpToRandom() end)

    ---------------------------------------------------------------------
    -- TELEPORT tab
    ---------------------------------------------------------------------
    page = Win.addTab("Teleport", 5)
    header("Forward Teleport")
    slider("Distance (studs)", "FwdDist", 1, 500, 0)
    button("Teleport Forward Now", function() tpForward() end)
    actionRow("Forward Teleport Hotkey", "act_fwd", function() tpForward() end)
    header("Safe Spot")
    button("Save Safe Spot Here", function() setSafe() end)
    button("Teleport To Safe Spot", function() goSafe() end)
    actionRow("Save Safe Spot Hotkey", "act_setsafe", function() setSafe() end)
    actionRow("Go To Safe Spot Hotkey", "act_gosafe", function() goSafe() end)
    toggle("Show Safe Spot Marker", "SafeMarker", function() updateSafeMarker() end)
    header("Saved Spots")
    for i = 1, 3 do
        local key = "Spot" .. i
        local r = row()
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, -140, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1,
            Text = "", TextColor3 = T.Text, Font = Enum.Font.Gotham, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, r)
        local function paint()
            lbl.Text = "Spot " .. i .. (S[key] ~= "" and "  (saved)" or "  (empty)")
        end
        local function goSpot()
            local cf = strToCF(S[key])
            local rt = getRoot()
            if cf and rt then
                rt.AssemblyLinearVelocity = Vector3.zero
                rt.CFrame = cf
            else
                notify("Spot " .. i .. " is empty")
            end
        end
        local sb = new("TextButton", {
            Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -128, 0.5, -11),
            BackgroundColor3 = T.Track, Text = "Set", TextColor3 = T.Text,
            Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
        }, r)
        corner(sb, 5)
        local gb = new("TextButton", {
            Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -66, 0.5, -11),
            BackgroundColor3 = T.Accent, Text = "Go", TextColor3 = Color3.new(1, 1, 1),
            Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
        }, r)
        corner(gb, 5)
        gb:SetAttribute("KeepText", true)
        bind(sb.MouseButton1Click, function()
            local rt = getRoot()
            if rt then S[key] = cfToStr(rt.CFrame); paint() end
        end)
        bind(gb.MouseButton1Click, goSpot)
        setters[key] = function(v) S[key] = v; paint() end
        paint()
        actionRow("Go To Spot " .. i .. " Hotkey", "act_gospot" .. i, goSpot)
    end

    ---------------------------------------------------------------------
    -- ANTI-HACK tab
    ---------------------------------------------------------------------
    page = Win.addTab("Anti-Hack", 10)
    header("Detector (flags players moving in ways normal play can't)")
    toggle("Detector On", "Detect")
    toggle("Mark Suspects Above Their Head", "MarkSuspects")
    slider("Speed Limit (studs/sec)", "DetectSpeed", 30, 300, 0)
    toggle("Detect Flying / Hovering", "DetectFly")
    toggle("Detect Teleporting", "DetectTP")
    header("Evidence & Tools")

    stopView = function()
        local h = getHum()
        local cam = workspace.CurrentCamera
        if cam and h then cam.CameraSubject = h end
    end
    local function viewPlayer(p)
        local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if h and workspace.CurrentCamera then
            workspace.CurrentCamera.CameraSubject = h
        else
            notify("That player has no character right now")
        end
    end

    button("Copy Report To Clipboard", function()
        local lines = {"Suspected cheaters - place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId)}
        for p, f in pairs(flagged) do
            table.insert(lines, p.DisplayName .. " (@" .. p.Name .. ", id " .. p.UserId .. ") - " .. f.reason)
        end
        if #lines == 1 then notify("Nobody is flagged right now"); return end
        if setclipboard then
            setclipboard(table.concat(lines, "\n"))
            notify("Report copied - paste it into a report to the game's staff")
        else
            notify("Executor has no setclipboard")
        end
    end)
    button("Stop Viewing Player", function() stopView() end)
    button("Clear All Marks", function()
        manualMark = {}
        flagged = {}
        track = {}
        hackDirty = true
        pcall(detectStep)
    end)

    header("Players")
    local hackHolder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    }, page)
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.Name}, hackHolder)

    refreshHackList = function()
        if not running then return end
        for _, c in ipairs(hackHolder:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local f = flagged[p]
                local r = new("Frame", {
                    Name = p.Name, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.Panel, BorderSizePixel = 0,
                }, hackHolder)
                corner(r)
                new("TextLabel", {
                    Size = UDim2.new(1, -170, 0, 18), Position = UDim2.new(0, 8, 0, 3), BackgroundTransparency = 1,
                    Text = p.DisplayName, TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, r)
                new("TextLabel", {
                    Size = UDim2.new(1, -170, 0, 16), Position = UDim2.new(0, 8, 0, 21), BackgroundTransparency = 1,
                    Text = f and f.reason or "clean", Font = Enum.Font.Gotham, TextSize = 11,
                    TextColor3 = f and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(110, 200, 130),
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, r)
                local mark = new("TextButton", {
                    Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -158, 0.5, -11),
                    BackgroundColor3 = manualMark[p.UserId] and T.Accent or T.Track,
                    Text = manualMark[p.UserId] and "Unmark" or "Mark", TextColor3 = T.Text,
                    Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
                }, r)
                corner(mark, 5)
                local view = new("TextButton", {
                    Size = UDim2.fromOffset(44, 22), Position = UDim2.new(1, -98, 0.5, -11),
                    BackgroundColor3 = T.Track, Text = "View", TextColor3 = T.Text,
                    Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
                }, r)
                corner(view, 5)
                local go = new("TextButton", {
                    Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, -48, 0.5, -11),
                    BackgroundColor3 = T.Accent, Text = "TP", TextColor3 = Color3.new(1, 1, 1),
                    Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
                }, r)
                corner(go, 5)
                mark.MouseButton1Click:Connect(function()
                    manualMark[p.UserId] = (not manualMark[p.UserId]) or nil
                    hackDirty = true
                    pcall(detectStep)
                end)
                view.MouseButton1Click:Connect(function() viewPlayer(p) end)
                go.MouseButton1Click:Connect(function()
                    local mine = getRoot()
                    local theirs = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if mine and theirs then mine.CFrame = theirs.CFrame * CFrame.new(0, 0, 3) end
                end)
            end
        end
    end
    bind(Players.PlayerAdded, function() task.wait(0.5); hackDirty = true end)
    bind(Players.PlayerRemoving, function() hackDirty = true end)
    refreshHackList()

    ---------------------------------------------------------------------
    -- X-RAY tab
    ---------------------------------------------------------------------
    page = Win.addTab("X-Ray", 11)
    header("X-Ray Vision (walls turn see-through, like Minecraft)")
    toggle("X-Ray On", "Xray", function(v) xraySet(v) end)
    slider("Wall Transparency", "XrayAlpha", 0.05, 0.95, 2, function() xrayReapply() end)
    toggle("Keep Floor Solid (parts below your feet)", "XrayKeepFloor", function() xrayRefresh() end)
    button("Re-scan Map", function() xrayRefresh() end)
    header("Tip")
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, TextWrapped = true,
        Text = "Players, tools and your own gun stay solid. Use the key chip on X-Ray On to bind a hotkey, and the * to pin it in Favorites.",
        TextColor3 = Color3.fromRGB(150, 150, 165), Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, page)

    ---------------------------------------------------------------------
    -- CUSTOMIZE tab
    ---------------------------------------------------------------------
    page = Win.addTab("Customize", 12)
    local function applyUserTheme()
        Win.applyTheme(Color3.fromRGB(S.ThemeR, S.ThemeG, S.ThemeB), S.BgPreset)
    end
    local function applySize() Win.setSize(S.MenuW, S.MenuH) end

    header("Scene Themes")
    local function applySceneColors(v)
        local th = Win.sceneInfo[v]
        if th then
            setters.ThemeR(th.accent[1]); setters.ThemeG(th.accent[2]); setters.ThemeB(th.accent[3])
            setters.BgPreset(th.preset)
        else
            setters.ThemeR(255); setters.ThemeG(60); setters.ThemeB(60); setters.BgPreset("Dark")
        end
    end
    cycle("Scene (click to cycle)", "Scene", Win.sceneNames, function(v) Win.setScene(v) end, applySceneColors)
    slider("Scene Dim (text readability)", "SceneDim", 0, 0.85, 2, function(v) Win.setDim(v) end)
    header("Tab Order")
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, TextWrapped = true,
        Text = "Hold any tab and slide it to reorder. Your order is saved in configs.",
        TextColor3 = Color3.fromRGB(150, 150, 165), Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, page)
    button("Reset Tab Order", function() Win.resetTabOrder() end)

    header("Colors")
    slider("Accent Red", "ThemeR", 0, 255, 0, applyUserTheme)
    slider("Accent Green", "ThemeG", 0, 255, 0, applyUserTheme)
    slider("Accent Blue", "ThemeB", 0, 255, 0, applyUserTheme)
    cycle("Background Style", "BgPreset", Win.presetNames, applyUserTheme)
    header("Quick Accent Colors")
    do
        local swatches = {
            {"Red", 255, 60, 60}, {"Blue", 70, 130, 255}, {"Green", 50, 220, 100},
            {"Purple", 170, 80, 255}, {"Cyan", 50, 220, 255}, {"Gold", 255, 200, 40},
        }
        local sr = row()
        for idx, a in ipairs(swatches) do
            local b = new("TextButton", {
                Size = UDim2.new(1 / 6, -4, 0, 22), Position = UDim2.new((idx - 1) / 6, 2, 0.5, -11),
                BackgroundColor3 = Color3.fromRGB(a[2], a[3], a[4]), Text = a[1],
                TextColor3 = Color3.new(0, 0, 0), Font = Enum.Font.GothamBold, TextSize = 10, BorderSizePixel = 0,
            }, sr)
            corner(b, 5)
            b:SetAttribute("NoTheme", true)
            b:SetAttribute("KeepText", true)
            bind(b.MouseButton1Click, function()
                setters.ThemeR(a[2]); setters.ThemeG(a[3]); setters.ThemeB(a[4])
            end)
        end
    end
    header("Layout")
    cycle("Tabs Position", "TabsPos", {"Top", "Left"}, function(v) Win.setTabsLayout(v) end)
    slider("Menu Width", "MenuW", 380, 900, 0, applySize)
    slider("Menu Height", "MenuH", 300, 700, 0, applySize)
    slider("Menu Transparency", "MenuAlpha", 0, 0.7, 2, function(v) Win.setAlpha(v) end)
    slider("Menu Tilt (degrees)", "Tilt", -20, 20, 0, function(v) Win.setTilt(v) end)
    header("Dock The Menu")
    button("Dock Left", function() Win.dock("Left") end)
    button("Dock Center", function() Win.dock("Center") end)
    button("Dock Right", function() Win.dock("Right") end)
    button("Reset Customization", function()
        setters.Scene("None"); setters.SceneDim(0.4); Win.resetTabOrder()
        setters.ThemeR(255); setters.ThemeG(60); setters.ThemeB(60)
        setters.BgPreset("Dark"); setters.TabsPos("Top")
        setters.MenuW(520); setters.MenuH(460); setters.MenuAlpha(0); setters.Tilt(0)
        Win.dock("Center")
    end)

    ---------------------------------------------------------------------
    -- HUD tab
    ---------------------------------------------------------------------
    page = Win.addTab("HUD", 9)
    header("Radar")
    toggle("Radar (red = enemy, green = team)", "Radar")
    slider("Radar Range (studs)", "RadarRange", 50, 1000, 0)
    header("Crosshair")
    toggle("Custom Crosshair", "Crosshair")
    slider("Crosshair Size", "CrosshairSize", 4, 40, 0)
    header("Info")
    toggle("FPS / Ping Display", "StatsHUD")

    ---------------------------------------------------------------------
    -- MISC tab (shared with the ESP utility section)
    ---------------------------------------------------------------------
    page = Win.addTab("Misc", 20)
    header("World & Camera")
    toggle("Custom Gravity", "GravityOn")
    slider("Gravity", "GravityValue", 0, 400, 0)
    toggle("Unlock Camera Zoom", "UnlockZoom")
    header("Performance & Respawn")
    toggle("FPS Boost", "FPSBoost", function(v) setFPSBoost(v) end)
    toggle("Return To Death Spot On Respawn", "DeathReturn")
    button("Reset Character", function()
        local h = getHum()
        if h then h.Health = 0 end
    end)
    header("Extras")
    toggle("Anti-Void (back to ground if you fall out)", "AntiVoid")
    toggle("Anti-Fling (cancels crazy spin/launch)", "AntiFling")
    toggle("Anti-Ragdoll (no tripping over)", "AntiRagdoll")
    toggle("Alt + Click Hides A Part (only you)", "ClickDelete")
    button("Undo Last Hidden Part", function() undoDelete() end)
    header("Server & Safety")
    button("Server Hop (join a different server)", function() serverHop() end)
    button("Copy Job ID", function()
        if setclipboard then
            setclipboard(tostring(game.JobId))
            notify("Job ID copied")
        else
            notify("Executor has no setclipboard")
        end
    end)
    button("PANIC: Turn Everything Off + Hide Menu", function() panic() end)
    Win.setDefaultBind("act_panic", "End")
    actionRow("Panic Hotkey (default End)", "act_panic", function() panic() end)

    RunService:BindToRenderStep("ADDON_Aim", Enum.RenderPriority.Camera.Value + 1, function()
        if not running then return end
        pcall(aimStep)
        pcall(triggerStep)
        pcall(autoFireStep)
        pcall(forceAutoStep)
    end)

    -- Runs last each frame so it sees (and can cancel) the game's own recoil kick
    RunService:BindToRenderStep("ADDON_Recoil", Enum.RenderPriority.Last.Value, function(dt)
        if not running then return end
        pcall(recoilStep, dt)
    end)

    bind(RunService.RenderStepped, function()
        if not running then return end
        pcall(moveStep)
        pcall(extraStep)
        pcall(hudStep)
    end)

    local function cleanup()
        running = false
        pcall(function() RunService:UnbindFromRenderStep("ADDON_Aim") end)
        pcall(function() RunService:UnbindFromRenderStep("ADDON_Recoil") end)
        pcall(restoreExtras)
        for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
        stopFly()
        for _, d in ipairs(deleted) do pcall(function() d.part.Parent = d.parent end) end
        pcall(function() if safeMarker then safeMarker:Destroy() end end)
        local hum = getHum()
        if hum then
            if origSpeed then hum.WalkSpeed = origSpeed end
            if origJump then hum.UseJumpPower = origUseJumpPower; hum.JumpPower = origJump end
        end
        pcall(function() gui:Destroy() end)
    end

    return cleanup
end

---------------------------------------------------------------------
-- Start: one window, then both modules add their tabs to it
---------------------------------------------------------------------
local Win = createWindow()
local espCleanup, addonCleanup

local ok1, r1 = pcall(runESP, Win)
if ok1 then espCleanup = r1 else warn("[R4D4R] ESP module failed: " .. tostring(r1)) end

local ok2, r2 = pcall(runAddon, Win)
if ok2 then addonCleanup = r2 else warn("[R4D4R] Combat module failed: " .. tostring(r2)) end

pcall(Win.loadLast)
pcall(Win.refreshLayout)
Win.selectTab(Win.pages["Aim"] and "Aim" or "ESP")

unloadAll = function()
    if espCleanup then pcall(espCleanup); espCleanup = nil end
    if addonCleanup then pcall(addonCleanup); addonCleanup = nil end
    pcall(Win.cleanup)
end
