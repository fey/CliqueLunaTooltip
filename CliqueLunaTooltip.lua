--[[---------------------------------------------------------------------------
  Clique Luna Tooltip

  Отдельный аддон: при наведении на юнит-фрейм LunaUnitFrames показывает в
  собственной подсказке, какое заклинание Clique скастует по каждой кнопке
  мыши с текущим модификатором, и обновляет строки в реальном времени при
  зажатии Shift/Ctrl/Alt (в стиле Puppeteer).

  Ничего в самих Clique и Luna не редактируется — бинды читаются из глобала
  Clique.db.char, фреймы берутся из LunaUF.Units.
-----------------------------------------------------------------------------]]

-- Приватное пространство имён аддона (текущий hover-контекст)
local A = { unit = nil, owner = nil }

-- Ссылка на локаль-инстанс Clique (заполняется в Init)
local CL = nil

-- Последняя учтённая маска модификаторов (для live-обновления)
local lastMask = -1

--[[--------------------------- Локализация ---------------------------------]]

local locale = GetLocale()
local L
if locale == "ruRU" then
    L = {
        LEFT = "ЛКМ", RIGHT = "ПКМ", MIDDLE = "СКМ",
        BTN4 = "Кнопка 4", BTN5 = "Кнопка 5",
        NO_MOD = "Без модификатора", CUSTOM = "Скрипт",
    }
else
    L = {
        LEFT = "Left", RIGHT = "Right", MIDDLE = "Middle",
        BTN4 = "Button 4", BTN5 = "Button 5",
        NO_MOD = "No modifier", CUSTOM = "Script",
    }
end

-- Порядок и подписи кнопок (совпадает с button-строками Clique)
local BUTTONS = {
    { "LeftButton",   L.LEFT   },
    { "RightButton",  L.RIGHT  },
    { "MiddleButton", L.MIDDLE },
    { "Button4",      L.BTN4   },
    { "Button5",      L.BTN5   },
}

--[[----------------------- Модификаторы (Alt=1/Ctrl=2/Shift=4) --------------]]

-- true, если в маске m установлен разряд b (1, 2 или 4)
local function HasBit(m, b)
    return math.mod(math.floor(m / b), 2) >= 1
end

-- Текущая маска зажатых модификаторов в кодировке Clique
local function GetMods()
    local m = 0
    if IsAltKeyDown()     then m = m + 1 end
    if IsControlKeyDown() then m = m + 2 end
    if IsShiftKeyDown()   then m = m + 4 end
    return m
end

-- Человекочитаемая метка модификатора (порядок Alt+Ctrl+Shift как в Clique)
local function ModLabel(m)
    local parts = {}
    if HasBit(m, 1) then table.insert(parts, "Alt")   end
    if HasBit(m, 2) then table.insert(parts, "Ctrl")  end
    if HasBit(m, 4) then table.insert(parts, "Shift") end
    if table.getn(parts) == 0 then return L.NO_MOD end
    return table.concat(parts, "+")
end

--[[--------------------------- Тултип-фрейм ---------------------------------]]

-- Выделенный тултип (аналог собственного тултипа Puppeteer)
local tt = CreateFrame("GameTooltip", "CliqueLunaSpellsTooltip", UIParent, "GameTooltipTemplate")

-- OnUpdate-поллер модификаторов (аналог PTTooltipKeyListener)
local watcher = CreateFrame("Frame")
watcher:Hide()
watcher:SetScript("OnUpdate", function()
    if not A.unit then return end
    local m = GetMods()
    if m ~= lastMask then
        lastMask = m
        CliqueLunaTooltip_Build()
    end
end)

--[[--------------------------- Построение строк -----------------------------]]

-- Глобальная (чтобы звать из watcher выше) — собирает содержимое подсказки
function CliqueLunaTooltip_Build()
    local unit = A.unit
    if not (unit and UnitExists(unit)) then return end
    if not (CL and Clique and Clique.db and Clique.db.char) then
        tt:Hide()
        return
    end

    local setName = UnitCanAttack("player", unit) and CL["DEFAULT_HOSTILE"] or CL["DEFAULT_FRIENDLY"]
    local entries = Clique.db.char[setName]
    local mask = GetMods()

    tt:ClearLines()
    tt:AddLine(ModLabel(mask), 0.6, 0.8, 1.0)

    if entries then
        for _, b in ipairs(BUTTONS) do
            local btn, label = b[1], b[2]
            for _, entry in ipairs(entries) do
                if entry.button == btn and entry.modifiers == mask then
                    local text, r, g, bl
                    if entry.custom then
                        text, r, g, bl = L.CUSTOM, 1.0, 0.6, 0.2
                    elseif entry.rank then
                        text = string.format(CL["SPELL_FORMAT"], entry.name, entry.rank)
                        r, g, bl = 1.0, 1.0, 1.0
                    else
                        text = entry.name or "?"
                        r, g, bl = 1.0, 1.0, 1.0
                    end
                    tt:AddDoubleLine(label, text, 1.0, 0.82, 0.0, r, g, bl)
                    break
                end
            end
        end
    end

    tt:Show()
end

--[[--------------------------- Показ / скрытие ------------------------------]]

local function ShowTip(frame, unit)
    if not (unit and UnitExists(unit)) then return end
    A.owner = frame
    A.unit = unit
    tt:SetOwner(frame, "ANCHOR_RIGHT")
    lastMask = -1
    CliqueLunaTooltip_Build()
    watcher:Show()
end

local function HideTip()
    A.unit = nil
    A.owner = nil
    watcher:Hide()
    tt:Hide()
end

--[[--------------------------- Подключение к Luna ---------------------------]]

-- Идемпотентно цепляет наш показ поверх штатных OnEnter/OnLeave Luna
local function Attach(frame)
    if not frame or frame.__cliqueLunaTT then return end
    frame.__cliqueLunaTT = true

    local origEnter = frame:GetScript("OnEnter")
    local origLeave = frame:GetScript("OnLeave")

    frame:SetScript("OnEnter", function()
        if origEnter then origEnter() end
        ShowTip(this, this.unit)
    end)

    frame:SetScript("OnLeave", function()
        if origLeave then origLeave() end
        HideTip()
    end)
end

local function Init()
    if not (LunaUF and LunaUF.Units) then return end

    if AceLibrary then
        CL = AceLibrary("AceLocale-2.0"):new("Clique")
    end
    if not CL then return end

    -- Уже существующие кнопки
    if LunaUF.Units.frameList then
        for _, f in ipairs(LunaUF.Units.frameList) do
            Attach(f)
        end
    end

    -- Кнопки, создаваемые позже (динамические рейд-группы)
    if LunaUF.Units.CreateUnit and not LunaUF.Units.__cliqueLunaHooked then
        LunaUF.Units.__cliqueLunaHooked = true
        local orig = LunaUF.Units.CreateUnit
        function LunaUF.Units:CreateUnit(a1, a2, a3, a4)
            local frame = orig(self, a1, a2, a3, a4)
            Attach(frame)
            return frame
        end
    end
end

--[[--------------------------- Запуск ---------------------------------------]]

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    Init()
end)
