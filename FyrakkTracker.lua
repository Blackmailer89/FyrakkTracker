local MAP_ID, ENCOUNTER_ID = 2549, 2677  -- Amirdrassil, Fyrakk
local DIFFS = { {16, "Mythisch"} }
local frame, rows, key = nil, {}, nil

local function Char()
    FyrakkTrackerDB = FyrakkTrackerDB or {}
    local c = FyrakkTrackerDB[key] or { kills = {} }
    FyrakkTrackerDB[key] = c
    c.class = select(2, UnitClass("player"))
    c.level = UnitLevel("player")
    return c
end

-- Kill merken, gültig bis zum nächsten wöchentlichen Reset
local function Mark(diff)
    Char().kills[diff] = GetServerTime() + C_DateAndTime.GetSecondsUntilWeeklyReset()
end

local function Scan()
    Char()
    for _, d in ipairs(DIFFS) do
        if C_RaidLocks.IsEncounterComplete(MAP_ID, ENCOUNTER_ID, d[1]) then
            Mark(d[1])
        end
    end
end

local LABEL, COL, ROW = 90, 110, 24
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:16|t"     -- grüner Haken
local CROSS = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:16|t"  -- rotes X

local function Text(parent, x, y, width, value)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetSize(width, ROW)
    fs:SetWordWrap(false)
    fs:SetText(value or "")
    return fs
end

local function Box(parent, r, g, b, a)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetColorTexture(r, g, b, a)
    return t
end

-- eine Spalte pro Charakter
local function Column(i)
    if rows[i] then return rows[i] end
    local x = LABEL + (i - 1) * COL
    local col = { name = Text(frame, x, -32, COL), realm = Text(frame, x, -52, COL) }
    col.realm:SetFontObject("GameFontDisableSmall")
    for j in ipairs(DIFFS) do
        local box = Box(frame, 1, 1, 1, 1)
        box:SetPoint("TOPLEFT", x + 3, -80 - (j - 1) * ROW)
        box:SetSize(COL - 6, ROW - 4)
        box:SetDrawLayer("BORDER")
        col[j] = { box = box, text = Text(frame, x, -78 - (j - 1) * ROW, COL) }
    end
    rows[i] = col
    return col
end

local function Show(col, shown)
    col.name:SetShown(shown)
    col.realm:SetShown(shown)
    for j in ipairs(DIFFS) do
        col[j].box:SetShown(shown)
        col[j].text:SetShown(shown)
    end
end

local menu, checks = nil, {}
local Refresh

local function AllNames()
    local names = {}
    for name in pairs(FyrakkTrackerDB) do names[#names + 1] = name end
    table.sort(names)
    return names
end

-- Auswahlliste mit Häkchen
local function RefreshMenu()
    if not menu or not menu:IsShown() then return end
    local names = AllNames()
    for i, full in ipairs(names) do
        local cb = checks[i]
        if not cb then
            cb = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
            cb:SetSize(24, 24)
            cb:SetPoint("TOPLEFT", 6, -6 - (i - 1) * ROW)
            cb.label = Text(menu, 34, -6 - (i - 1) * ROW, 220)
            cb.label:SetJustifyH("LEFT")
            cb:SetScript("OnClick", function(self)
                FyrakkTrackerDB[self.full].hidden = not self:GetChecked() or nil
                Refresh()
            end)
            checks[i] = cb
        end
        local color = RAID_CLASS_COLORS[FyrakkTrackerDB[full].class]
        cb.full = full
        cb:SetChecked(not FyrakkTrackerDB[full].hidden)
        cb.label:SetText(color and color:WrapTextInColorCode(full) or full)
        cb:Show()
        cb.label:Show()
    end
    for i = #names + 1, #checks do
        checks[i]:Hide()
        checks[i].label:Hide()
    end
    menu:SetHeight(12 + #names * ROW)
end

local function ToggleMenu()
    if not menu then
        menu = CreateFrame("Frame", nil, frame)
        menu:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -28)
        menu:SetWidth(260)
        menu:SetFrameLevel(frame:GetFrameLevel() + 10)
        menu:EnableMouse(true)
        Box(menu, 0.03, 0.03, 0.05, 1):SetAllPoints()
        menu:Hide()
    end
    menu:SetShown(not menu:IsShown())
    RefreshMenu()
end

function Refresh()
    if not frame or not frame:IsShown() then return end
    local names = {}
    for _, name in ipairs(AllNames()) do
        if not FyrakkTrackerDB[name].hidden then names[#names + 1] = name end
    end

    for i, full in ipairs(names) do
        local col, c = Column(i), FyrakkTrackerDB[full]
        local name, realm = full:match("^(.-) %- (.+)$")
        local color = RAID_CLASS_COLORS[c.class]
        col.name:SetText(color and color:WrapTextInColorCode(name) or name)
        col.realm:SetText(realm)
        for j, d in ipairs(DIFFS) do
            local dead = (c.kills[d[1]] or 0) > GetServerTime()
            col[j].text:SetText(dead and CHECK or CROSS)
            if dead then
                col[j].box:SetColorTexture(0.1, 0.55, 0.2, 0.25)
            else
                col[j].box:SetColorTexture(1, 1, 1, 0.05)
            end
        end
        Show(col, true)
    end
    for i = #names + 1, #rows do Show(rows[i], false) end
    frame:SetWidth(LABEL + math.max(#names, 2) * COL + 6)
    RefreshMenu()
end

local function Toggle()
    if not frame then
        frame = CreateFrame("Frame", "FyrakkTrackerFrame", UIParent)
        frame:SetSize(LABEL + 2 * COL, 84 + #DIFFS * ROW)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("HIGH")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        Box(frame, 0.07, 0.08, 0.1, 0.96):SetAllPoints()
        local bar = Box(frame, 0, 0, 0, 0.5)
        bar:SetPoint("TOPLEFT")
        bar:SetPoint("TOPRIGHT")
        bar:SetHeight(28)
        bar:SetDrawLayer("BORDER")
        Text(frame, 8, -2, 100, "Fyrakk Tracker"):SetJustifyH("LEFT")
        local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        close:SetSize(24, 24)
        local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        button:SetSize(90, 20)
        button:SetPoint("TOPRIGHT", -30, -4)
        button:SetText("Charaktere")
        button:SetScript("OnClick", ToggleMenu)
        for j, d in ipairs(DIFFS) do
            Text(frame, 8, -78 - (j - 1) * ROW, LABEL, d[2]):SetJustifyH("LEFT")
        end
        frame:Hide()
        tinsert(UISpecialFrames, "FyrakkTrackerFrame")  -- ESC schließt
    end
    frame:SetShown(not frame:IsShown())
    if frame:IsShown() then
        RequestRaidInfo()
        Scan()
        Refresh()
    end
end

local ICON = "Interface\\AddOns\\FyrakkTracker\\icon.tga"

local function CreateMinimapButton()
    FyrakkTrackerSettings = FyrakkTrackerSettings or { angle = 200 }
    local b = CreateFrame("Button", "FyrakkTrackerMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 6, -5)
    local mask = b:CreateMaskTexture()  -- rund zuschneiden
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    local function Place()
        local a, r = math.rad(FyrakkTrackerSettings.angle), Minimap:GetWidth() / 2 + 5
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
    end

    -- mit linker Maustaste um die Minimap ziehen
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local x, y = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            FyrakkTrackerSettings.angle = math.deg(math.atan2(y / scale - my, x / scale - mx))
            Place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", Toggle)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Fyrakk Tracker (Mythisch)")
        Scan()
        for _, full in ipairs(AllNames()) do
            local c = FyrakkTrackerDB[full]
            if not c.hidden then
                local color = RAID_CLASS_COLORS[c.class]
                local dead = (c.kills[16] or 0) > GetServerTime()
                GameTooltip:AddDoubleLine(color and color:WrapTextInColorCode(full) or full,
                    dead and CHECK or CROSS)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Klick: öffnen/schließen", 1, 1, 1)
        GameTooltip:AddLine("Ziehen: verschieben", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Place()
end

SLASH_FYRAKKTRACKER1 = "/fk"
SLASH_FYRAKKTRACKER2 = "/fyrakk"
SlashCmdList.FYRAKKTRACKER = function(msg)
    local name = msg:match("^del%s+(.+)$")
    if name then
        if FyrakkTrackerDB[name] then
            FyrakkTrackerDB[name] = nil
            print("Fyrakk Tracker: " .. name .. " entfernt.")
            Refresh()
        else
            print("Fyrakk Tracker: " .. name .. " nicht gefunden (Format: Name - Realm).")
        end
    else
        Toggle()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("UPDATE_INSTANCE_INFO")
events:RegisterEvent("ENCOUNTER_END")
events:SetScript("OnEvent", function(_, event, id, _, difficulty, _, success)
    if event == "PLAYER_LOGIN" then
        key = UnitName("player") .. " - " .. GetRealmName()
        Char()
        CreateMinimapButton()
        RequestRaidInfo()
        return
    end
    if not key then return end
    if event == "ENCOUNTER_END" then
        if id ~= ENCOUNTER_ID or success ~= 1 then return end
        Mark(difficulty)
    else
        Scan()
    end
    Refresh()
end)
