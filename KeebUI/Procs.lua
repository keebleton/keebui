-- KeebUI: Unsealed Wrath alert (paladins).
--
-- Each seal builds its own "Echo of ..." buff, and Unsealed Wrath is ready at
-- 3 stacks. At 3 stacks a glowing art piece appears on each side of your
-- character, a different one per seal, so you can tell at a glance which
-- seal is charged.
--
-- How it shows without reading the buff: in combat the game will not tell an
-- addon how many stacks a buff has. Instead each art piece sits on a game
-- aura button that watches one Echo buff, and is attached as that button's
-- "application bar" with a range of exactly 3 stacks: the game itself shows it
-- at 3 and hides it otherwise. (The same method SpellActivationOverlay uses.)

local ADDON, ns = ...

local STACKS = 3
local LONG, SHORT = 256, 128 -- the art's size, as the game's own proc overlays
local GAP = 64               -- from the middle of the screen to the inner edge of each piece
local BRIGHT, DIM = 0.7, 0.45 -- how strongly it shows, breathing between the two

-- The game's own proc art, by file number. Side pieces, drawn for the left
-- and mirrored for the right. Where two seals share a picture, it is turned
-- grey first and tinted, so each still has its own colour.
local SEALS = {
    { id = 1311704, name = "Righteousness", art = 459313 },                          -- Daybreak
    { id = 1311703, name = "Command",       art = 450913, tint = { 1, 0.25, 0.2 } }, -- Art of War, red
    { id = 1311705, name = "Justice",       art = 450925 },                          -- Grand Crusader
    { id = 1328198, name = "Light",         art = 450933 },                          -- Surge of Light
    { id = 1328206, name = "Wisdom",        art = 459313, tint = { 0.35, 0.65, 1 } }, -- Daybreak, blue
    { id = 1311701, name = "Fury",          art = 450925, tint = { 1, 0.25, 0.2 } }, -- Grand Crusader, red
}

local function Init()
    if select(2, UnitClass("player")) ~= "PALADIN" then return end
    if not (CreateFrame and C_AddOns) then return end
    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then C_AddOns.LoadAddOn("Blizzard_AuraContainer") end

    local holder = CreateFrame("Frame", "KeebUISealAlert", UIParent)
    holder:SetPoint("CENTER")
    holder:SetSize(1, 1)
    holder:SetFrameStrata("BACKGROUND")
    local container = CreateFrame("AuraContainer", nil, holder, "CustomAuraContainerTemplate")
    container:SetPoint("CENTER")
    container:SetSize(1, 1)

    local x = GAP + SHORT / 2
    for _, seal in ipairs(SEALS) do
        for _, side in ipairs({ -1, 1 }) do
            container:AddAuraSlot("echo" .. seal.id .. (side < 0 and "L" or "R"), "HELPFUL", {
                candidateFilters = { includeSpellIDs = { [seal.id] = true } },
                initializeFrame = function(b)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", holder, "CENTER", side * x, 0)
                    b:SetSize(SHORT, LONG)
                    if b.EnableMouse then pcall(b.EnableMouse, b, false) end
                    -- the game wants an icon; it is never seen
                    local icon = b:CreateTexture(nil, "ARTWORK")
                    icon:SetAlpha(0)
                    b:SetIcon(icon)

                    local bar = CreateFrame("StatusBar", nil, b)
                    bar:SetAllPoints(b)
                    bar:Hide()
                    if bar.SetFillStyle and Enum.StatusBarFillStyle and Enum.StatusBarFillStyle.StandardNoRangeFill then
                        bar:SetFillStyle(Enum.StatusBarFillStyle.StandardNoRangeFill)
                    end
                    local art = bar:CreateTexture(nil, "OVERLAY")
                    art:SetAllPoints(bar)
                    art:SetTexture(seal.art)
                    art:SetBlendMode("ADD")
                    art:SetAlpha(BRIGHT)
                    if side > 0 then art:SetTexCoord(1, 0, 0, 1) end -- mirrored on the right
                    if seal.tint then
                        art:SetDesaturated(true)
                        art:SetVertexColor(seal.tint[1], seal.tint[2], seal.tint[3], 1)
                    end
                    -- a slow breathe, so it catches the eye without flashing
                    local pulse = art:CreateAnimationGroup()
                    pulse:SetLooping("BOUNCE")
                    local fade = pulse:CreateAnimation("Alpha")
                    fade:SetFromAlpha(BRIGHT)
                    fade:SetToAlpha(DIM)
                    fade:SetDuration(0.7)
                    fade:SetSmoothing("IN_OUT")
                    pulse:Play()

                    b:SetApplicationBar(bar, { minApplications = STACKS, maxApplications = STACKS })
                end,
            })
        end
    end
    container:SetUnit("player")
    container:UpdateAllAuras()
end

ns.modules[#ns.modules + 1] = { setting = "sealAlert", init = Init }
