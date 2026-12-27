-- Quick GInvite: one-button guild invites.
-- Paste a name into the box (Ctrl+V) or target a player, then click Invite.
-- Slash: /qgi            toggle the window
--        /qgi First Last invite that name directly

local PREFIX = "|cffffd100[Quick GInvite]|r "

QuickGInviteDB = QuickGInviteDB or {}

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg) end

-- Same cleanup as the web tool: first line, drop an existing /ginvite, keep every word.
local function Clean(raw)
  local s = (raw or ""):match("^[^\r\n]*") or ""
  s = s:match("^%s*(.-)%s*$")
  local lower = s:lower()
  for _, p in ipairs({ "/ginvite ", "/guildinvite ", "/ginv " }) do
    if lower:sub(1, #p) == p then s = s:sub(#p + 1); break end
  end
  s = s:gsub("[%[%]<>\"']", "")
  s = s:gsub("%s+", " ")
  return (s:match("^%s*(.-)%s*$"))
end

local function TargetName()
  if UnitExists("target") and UnitIsPlayer("target") then
    return GetUnitName("target", true) -- includes -Realm when cross-realm
  end
end

local function Invite(raw)
  local name = Clean(raw)
  if name == "" then name = TargetName() or "" end
  if name == "" then
    Print("|cffff6060Paste a name or target a player first.|r"); return false
  end
  if not IsInGuild() then
    Print("|cffff6060You're not in a guild.|r"); return false
  end
  if CanGuildInvite and not CanGuildInvite() then
    Print("|cffff6060Your guild rank can't invite members.|r"); return false
  end
  if C_GuildInfo and C_GuildInfo.Invite then
    C_GuildInfo.Invite(name)
  else
    GuildInvite(name)
  end
  Print("Invited |cff40ff40" .. name .. "|r")
  return true
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local f = CreateFrame("Frame", "QuickGInviteFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(260, 132)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetBackdrop({
  bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
  tile = true, tileSize = 32, edgeSize = 24,
  insets = { left = 6, right = 6, top = 6, bottom = 6 },
})
f:SetBackdropColor(0.04, 0.10, 0.18, 0.95)   -- deep sky blue
f:SetBackdropBorderColor(1, 0.82, 0.25)      -- Azeroth gold
f:Hide()
tinsert(UISpecialFrames, "QuickGInviteFrame") -- Esc closes it

f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local point, _, relPoint, x, y = self:GetPoint()
  QuickGInviteDB.pos = { point, relPoint, x, y }
end)
f:SetScript("OnShow", function() QuickGInviteDB.shown = true end)
f:SetScript("OnHide", function() QuickGInviteDB.shown = false end)

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText("GUILD INVITE")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)

local box = CreateFrame("EditBox", "QuickGInviteBox", f, "InputBoxTemplate")
box:SetSize(200, 22)
box:SetPoint("TOP", 0, -44)
box:SetAutoFocus(false)
box:SetMaxLetters(64)
box:SetJustifyH("CENTER")

local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("CENTER")
hint:SetText("Paste name (Ctrl+V) or target")
local function UpdateHint() hint:SetShown(box:GetText() == "" and not box:HasFocus()) end
box:SetScript("OnTextChanged", UpdateHint)
box:SetScript("OnEditFocusGained", UpdateHint)
box:SetScript("OnEditFocusLost", UpdateHint)
box:SetScript("OnEscapePressed", box.ClearFocus)

local btn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
btn:SetSize(140, 28)
btn:SetPoint("BOTTOM", 0, 18)
btn:SetText("Invite")

local function DoInvite()
  if Invite(box:GetText()) then box:SetText("") end
  box:ClearFocus()
end
btn:SetScript("OnClick", DoInvite)
box:SetScript("OnEnterPressed", DoInvite)

---------------------------------------------------------------------------
-- Restore state + slash command
---------------------------------------------------------------------------
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
  local p = QuickGInviteDB.pos
  if p then f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
  if QuickGInviteDB.shown ~= false then f:Show() end
end)

SLASH_QUICKGINVITE1 = "/qgi"
SlashCmdList.QUICKGINVITE = function(msg)
  if msg and msg:match("%S") then
    Invite(msg)
  else
    f:SetShown(not f:IsShown())
  end
end
