--[[ MyAchievementTracker — achievement progress panel (quest-like list) ]]

local ADDON_NAME = "MyAchievementTracker"
local MAX_TRACKED = 25

local MAT = {}

local saved
local panel
local rowControls = {}
local hookRegistered = false

local function GetDefaults()
    return {
        trackedIds = {},
        offsetX = 40,
        offsetY = 200,
    }
end

--------------------------------------------------------------------------------
-- Progress math
--------------------------------------------------------------------------------

function MAT.GetCriterionProgress(achievementId)
    local completed, total = 0, 0
    local n = GetAchievementNumCriteria(achievementId)
    for i = 1, n do
        local _, numCompleted, numRequired = GetAchievementCriterion(achievementId, i)
        completed = completed + (numCompleted or 0)
        total = total + (numRequired or 0)
    end
    return completed, total
end

function MAT.GetAchievementTitle(achievementId)
    local name = GetAchievementInfo(achievementId)
    return name or ("#" .. tostring(achievementId))
end

function MAT.FormatProgressLine(achievementId)
    if IsAchievementComplete(achievementId) then
        return zo_strformat("<<1>> — klar", MAT.GetAchievementTitle(achievementId))
    end
    local done, need = MAT.GetCriterionProgress(achievementId)
    if need > 0 then
        return zo_strformat("<<1>> — <<2>>/<<3>>", MAT.GetAchievementTitle(achievementId), done, need)
    end
    return zo_strformat("<<1>> — pågår", MAT.GetAchievementTitle(achievementId))
end

--------------------------------------------------------------------------------
-- Tracked list (saved)
--------------------------------------------------------------------------------

local function SaveTracked()
    if not saved then return end
    saved.trackedIds = {}
    for i = 1, #MAT.trackedOrder do
        saved.trackedIds[i] = MAT.trackedOrder[i]
    end
end

MAT.trackedOrder = {}
MAT.trackedSet = {}

local function RebuildTrackedSet()
    MAT.trackedSet = {}
    for _, id in ipairs(MAT.trackedOrder) do
        MAT.trackedSet[id] = true
    end
end

function MAT.IsTracked(achievementId)
    return MAT.trackedSet[achievementId] == true
end

function MAT.Track(achievementId)
    if not achievementId or achievementId == 0 then return end
    if MAT.IsTracked(achievementId) then return end
    if #MAT.trackedOrder >= MAX_TRACKED then
        CHAT_ROUTER:AddSystemMessage("MyAchievementTracker: Max " .. MAX_TRACKED .. " spårade achievements.")
        return
    end
    table.insert(MAT.trackedOrder, achievementId)
    MAT.trackedSet[achievementId] = true
    SaveTracked()
    MAT.RefreshPanel()
end

function MAT.Untrack(achievementId)
    if not achievementId then return end
    for i = #MAT.trackedOrder, 1, -1 do
        if MAT.trackedOrder[i] == achievementId then
            table.remove(MAT.trackedOrder, i)
            break
        end
    end
    RebuildTrackedSet()
    SaveTracked()
    MAT.RefreshPanel()
end

function MAT.ClearAll()
    MAT.trackedOrder = {}
    MAT.trackedSet = {}
    SaveTracked()
    MAT.RefreshPanel()
end

--------------------------------------------------------------------------------
-- UI
--------------------------------------------------------------------------------

local function EnsurePanel()
    if panel then return end

    local tlw = WINDOW_MANAGER:CreateTopLevelWindow("MAT_Panel")
    tlw:SetDimensions(340, 420)
    tlw:SetMovable(true)
    tlw:SetClampedToScreen(true)
    tlw:SetMouseEnabled(true)
    tlw:SetHidden(false)

    local bg = WINDOW_MANAGER:CreateControlFromVirtual("MAT_PanelBG", tlw, "ZO_DefaultBackdrop")
    bg:SetAnchorFill()

    local title = WINDOW_MANAGER:CreateControl("MAT_Title", tlw, CT_LABEL)
    title:SetFont("ZoFontWinH2")
    title:SetColor(ZO_NORMAL_TEXT:UnpackRGBA())
    title:SetAnchor(TOPLEFT, tlw, TOPLEFT, 12, 8)
    title:SetText("Spårade achievements")

    local drag = WINDOW_MANAGER:CreateControl("MAT_DragHit", tlw, CT_BACKDROP)
    drag:SetAnchor(TOPLEFT, tlw, TOPLEFT, 0, 0)
    drag:SetAnchor(TOPRIGHT, tlw, TOPRIGHT, 0, 0)
    drag:SetHeight(36)
    drag:SetAlpha(0)
    drag:SetMouseEnabled(true)
    drag:SetHandler("OnMouseDown", function()
        tlw:StartMoving()
    end)
    drag:SetHandler("OnMouseUp", function()
        tlw:StopMovingOrResizing()
        if saved then
            saved.offsetX = tlw:GetLeft()
            saved.offsetY = tlw:GetTop()
        end
    end)

    local body = WINDOW_MANAGER:CreateControl("MAT_Body", tlw, CT_CONTROL)
    body:SetAnchor(TOPLEFT, tlw, TOPLEFT, 8, 40)
    body:SetAnchor(BOTTOMRIGHT, tlw, BOTTOMRIGHT, -8, -8)

    panel = {
        tlw = tlw,
        body = body,
    }

    for i = 1, MAX_TRACKED do
        local row = WINDOW_MANAGER:CreateControl("MAT_Row" .. i, body, CT_LABEL)
        row:SetFont("ZoFontGameSmall")
        row:SetColor(ZO_HIGHLIGHT_TEXT:UnpackRGBA())
        row:SetAnchor(TOPLEFT, body, TOPLEFT, 4, (i - 1) * 22)
        row:SetWidth(312)
        row:SetHidden(true)
        rowControls[i] = row
    end

    if saved then
        tlw:ClearAnchors()
        tlw:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, saved.offsetX, saved.offsetY)
    else
        tlw:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, 40, 200)
    end
end

function MAT.RefreshPanel()
    EnsurePanel()
    for i = 1, MAX_TRACKED do
        rowControls[i]:SetHidden(true)
    end
    for i, achievementId in ipairs(MAT.trackedOrder) do
        if i <= MAX_TRACKED then
            local line = MAT.FormatProgressLine(achievementId)
            rowControls[i]:SetText(line)
            rowControls[i]:SetHidden(false)
        end
    end
    local h = math.max(80, 16 + #MAT.trackedOrder * 22)
    if #MAT.trackedOrder == 0 then
        rowControls[1]:SetText("(Inga spårade — högerklicka i journalen eller /mat track <id>)")
        rowControls[1]:SetHidden(false)
        h = 100
    end
    panel.tlw:SetHeight(math.min(420, h + 50))
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local function OnAchievementUpdated(_, achievementId)
    if not achievementId or not MAT.trackedSet[achievementId] then return end
    MAT.RefreshPanel()
end

local function OnAchievementsUpdated()
    MAT.RefreshPanel()
end

--------------------------------------------------------------------------------
-- Journal: högerklick på achievement-rad
--------------------------------------------------------------------------------

local function RegisterAchievementHook()
    if hookRegistered then return end
    if not Achievement or not Achievement.OnClicked then
        return
    end

    ZO_PreHook(Achievement, "OnClicked", function(self, button)
        if button ~= MOUSE_BUTTON_INDEX_RIGHT then
            return
        end
        local achievementId = self:GetId()
        if not achievementId or achievementId == 0 then
            return
        end

        ClearMenu()
        if IsChatSystemAvailableForCurrentPlatform() then
            AddMenuItem(GetString(SI_ITEM_ACTION_LINK_TO_CHAT), function()
                ZO_LinkHandler_InsertLink(ZO_LinkHandler_CreateChatLink(GetAchievementLink, achievementId))
            end)
        end

        if MAT.IsTracked(achievementId) then
            AddMenuItem("Sluta spåra (My Achievement Tracker)", function()
                MAT.Untrack(achievementId)
            end)
        else
            AddMenuItem("Spåra (My Achievement Tracker)", function()
                MAT.Track(achievementId)
            end)
        end

        ShowMenu(self.control)
        return true
    end)

    hookRegistered = true
end

--------------------------------------------------------------------------------
-- Slash
--------------------------------------------------------------------------------

local function HandleSlash(text)
    local cmd, rest = text:match("^(%S*)%s*(.*)$")
    cmd = (cmd or ""):lower()
    rest = rest or ""

    if cmd == "" or cmd == "help" then
        CHAT_ROUTER:AddSystemMessage(
            "/mat track <id>  — spåra | /mat untrack <id>  — ta bort | /mat list  — lista | /mat clear  — rensa alla"
        )
        return
    end

    if cmd == "track" then
        local id = tonumber(rest:match("^%s*(%d+)"))
        if not id then
            CHAT_ROUTER:AddSystemMessage("/mat track <numeriskt achievement-id>")
            return
        end
        MAT.Track(id)
        CHAT_ROUTER:AddSystemMessage("Spårar: " .. MAT.FormatProgressLine(id))
        return
    end

    if cmd == "untrack" then
        local id = tonumber(rest:match("^%s*(%d+)"))
        if not id then
            CHAT_ROUTER:AddSystemMessage("/mat untrack <id>")
            return
        end
        MAT.Untrack(id)
        CHAT_ROUTER:AddSystemMessage("Tog bort spårning för #" .. id)
        return
    end

    if cmd == "list" then
        if #MAT.trackedOrder == 0 then
            CHAT_ROUTER:AddSystemMessage("Inga spårade achievements.")
            return
        end
        for _, id in ipairs(MAT.trackedOrder) do
            CHAT_ROUTER:AddSystemMessage(MAT.FormatProgressLine(id))
        end
        return
    end

    if cmd == "clear" then
        MAT.ClearAll()
        CHAT_ROUTER:AddSystemMessage("Alla spårade achievements rensade.")
        return
    end

    CHAT_ROUTER:AddSystemMessage("Okänt kommando. Skriv /mat help")
end

--------------------------------------------------------------------------------
-- Init
--------------------------------------------------------------------------------

local function OnPlayerActivated()
    RegisterAchievementHook()
    if not hookRegistered then
        zo_callLater(function()
            RegisterAchievementHook()
        end, 500)
    end
end

local function OnAddOnLoaded(_, name)
    if name ~= ADDON_NAME then
        return
    end

    saved = ZO_SavedVars:NewAccountWide("MATSavedVariables", 1, nil, GetDefaults())
    MAT.trackedOrder = {}
    if saved.trackedIds then
        for _, id in ipairs(saved.trackedIds) do
            if type(id) == "number" and id > 0 then
                table.insert(MAT.trackedOrder, id)
            end
        end
    end
    RebuildTrackedSet()

    SLASH_COMMANDS["/mat"] = HandleSlash
    SLASH_COMMANDS["/myachievementtracker"] = HandleSlash

    EVENT_MANAGER:RegisterForEvent(ADDON_NAME .. "_AchUpd", EVENT_ACHIEVEMENT_UPDATED, OnAchievementUpdated)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME .. "_AchUpdAll", EVENT_ACHIEVEMENTS_UPDATED, OnAchievementsUpdated)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME .. "_Act", EVENT_PLAYER_ACTIVATED, OnPlayerActivated)

    EnsurePanel()
    if saved.offsetX and saved.offsetY then
        panel.tlw:ClearAnchors()
        panel.tlw:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, saved.offsetX, saved.offsetY)
    end
    MAT.RefreshPanel()

    RegisterAchievementHook()
    zo_callLater(RegisterAchievementHook, 500)
    zo_callLater(RegisterAchievementHook, 2500)
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME .. "_Loaded", EVENT_ADD_ON_LOADED, OnAddOnLoaded)
