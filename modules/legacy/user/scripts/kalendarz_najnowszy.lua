-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/Kalendarz najnowszy",
  name = "Kalendarz najnowszy",
  active = true,
  code = function()
-- WARLOCK_KALENDARZ v1.5.1
-- FIX: pasek (KAL_BAR) zawsze wraca po restarcie Mudleta i jest rysowany/stabilny
-- FIX: trwała kotwica pełni zapisywana do pliku (persist) i wczytywana po starcie
-- FIX: skala CZASU jest stała (domyślnie 5.5s / 1 min gry) i NIE auto-zmienia się nigdy
-- NEW: /kal date set YYYY DOY  (ustawienie daty gry ręcznie)
-- NEW: /kal time set HH:MM     (ustawienie czasu gry ręcznie)
-- NEW: /kal moon set YYYY DOY HH:MM  (ustawienie kotwicy pełni ręcznie)
-- /kal sync: wysyła data/czas/ob niebo i parsuje z bufora
-- UWAGA: regex trigger: tempRegexTrigger("^(.*)$", function() ... end) (bez tempTrigger(function)).
-- RGB: decho(). Kolory na konsolę: cecho("<green>.. <reset>")

WARLOCK_KAL = WARLOCK_KAL or {}
local kal = WARLOCK_KAL
kal.version = "1.5.1"

-- =========================================================
-- DEFAULTS + bezpieczne uzupełnianie brakujących pól
-- =========================================================
local DEFAULT_CONFIG = {
  enabled = true,

  -- SEKUNDY real na 1 minute gry (STAŁE; brak auto-kalibracji)
  realSecondsPerGameMinute = 5.5,

  barHeight = 42,
  barFontSize = 11,
  charWidthGuess = 8.0,

  virtualClockEnabled = true,

  syncWindowSeconds = 6.0,
  syncStepDelay = 0.25,

  -- Ksiezyc
  moonEnabled = true,
  moonDefaultPeriodDays = 26.0,

  debug = false,
}

local function applyDefaults(dst, src)
  dst = dst or {}
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then dst[k] = {} end
      applyDefaults(dst[k], v)
    else
      if dst[k] == nil then dst[k] = v end
    end
  end
  return dst
end

kal.config = applyDefaults(kal.config or {}, DEFAULT_CONFIG)

-- =========================================================
-- PERSIST: zapis/odczyt do pliku (żeby kotwica była po restarcie)
-- =========================================================
local function persistPath()
  local ok, home = pcall(getMudletHomeDir)
  if not ok or not home or home == "" then return nil end
  return home .. "/warlock_kalendarz_persist.lua"
end

local function persistLoad()
  local p = persistPath()
  if not p then return end
  local ok, t = pcall(loadTable, p)
  if not ok or type(t) ~= "table" then return end

  kal.data = kal.data or {}
  kal.data.persist = kal.data.persist or {}
  kal.data.persist = t

  -- wczytanie kotwicy i periodu, jeśli są
  kal.data.moon = kal.data.moon or {}
  kal.data.moon.anchor = kal.data.moon.anchor or { abs=nil, setAtReal=nil, source=nil }
  if t.moonAnchorAbs then
    kal.data.moon.anchor.abs = tonumber(t.moonAnchorAbs)
    kal.data.moon.anchor.setAtReal = tonumber(t.moonAnchorSetAtReal)
    kal.data.moon.anchor.source = t.moonAnchorSource or "persist"
  end
  if t.moonPeriodDays then
    kal.data.moon.periodDays = tonumber(t.moonPeriodDays)
  end

  -- wczytanie ręcznej skali (jeśli ktoś zmienił /kal scale)
  if t.realSecondsPerGameMinute then
    kal.config.realSecondsPerGameMinute = tonumber(t.realSecondsPerGameMinute) or kal.config.realSecondsPerGameMinute
  end
end

local function persistSave()
  local p = persistPath()
  if not p then return end
  kal.data = kal.data or {}
  kal.data.moon = kal.data.moon or {}
  kal.data.moon.anchor = kal.data.moon.anchor or { abs=nil, setAtReal=nil, source=nil }

  local t = {
    version = kal.version,
    savedAt = os.time(),

    realSecondsPerGameMinute = tonumber(kal.config.realSecondsPerGameMinute) or 5.5,

    moonPeriodDays = tonumber(kal.data.moon.periodDays) or tonumber(kal.config.moonDefaultPeriodDays) or 26.0,
    moonAnchorAbs = kal.data.moon.anchor.abs,
    moonAnchorSetAtReal = kal.data.moon.anchor.setAtReal,
    moonAnchorSource = kal.data.moon.anchor.source,
  }

  pcall(saveTable, t, p)
end

-- =========================================================
-- Dane runtime/state
-- =========================================================
kal.data = kal.data or {}

kal.data.state = kal.data.state or {
  year = nil,
  dayOfYear = nil,
  monthName = nil,
  dayOfMonth = nil,
  hour = nil,
  minute = nil,
  lastSyncReal = nil,
  timeIsRunning = false,

  season = nil,         -- Jesien/Wiosna/Lato/Zima
  moonPhase = nil,      -- "PELNIA", ...
  moonLastSeenAbs = nil,
}

kal.data.moon = kal.data.moon or {
  periodDays = nil,
  anchor = nil, -- trwala kotwica
}

kal.data.moon.anchor = kal.data.moon.anchor or { abs=nil, setAtReal=nil, source=nil }
if not kal.data.moon.periodDays then
  kal.data.moon.periodDays = tonumber(kal.config.moonDefaultPeriodDays) or 26.0
end

kal.runtime = kal.runtime or {
  trigs = {},
  aliases = {},
  barCreated = false,
  barReady = false,
  resizeHandler = nil,
  virtualTimer = nil,

  syncMode = false,
  syncTimer = nil,
  syncBuffer = "",
  syncGotDate = false,
  syncGotTime = false,
}

-- wczytaj persist na starcie
persistLoad()

-- =========================================================
-- Utils
-- =========================================================
local function dbg(msg)
  if kal.config.debug then
    cecho(string.format("<gray>[KALDBG]<reset> %s\n", tostring(msg)))
  end
end

local function normalizePL(s)
  if not s then return "" end
  s = s:lower()
  s = s:gsub("ą", "a"):gsub("ć", "c"):gsub("ę", "e"):gsub("ł", "l")
       :gsub("ń", "n"):gsub("ó", "o"):gsub("ś", "s"):gsub("ż", "z"):gsub("ź", "z")
  s = s:gsub("%s+", " ")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function cleanPunctToSpaces(s)
  s = s or ""
  s = s:gsub("%d%d:%d%d:%d%d%.%d%d%d", " ")
  s = s:gsub("[,%.;:!?\"“”„”“'`<>%[%]%(%){%}]", " ")
  s = s:gsub("%s+", " ")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function kalYearDays() return 366 end

local function gameAbsMinutes(y, doy, hh, mm)
  y = tonumber(y); doy = tonumber(doy); hh = tonumber(hh); mm = tonumber(mm)
  if not (y and doy and hh and mm) then return nil end
  local yearMin = kalYearDays() * 24 * 60
  return (y * yearMin) + ((doy - 1) * 1440) + (hh * 60) + mm
end

local function gameAbsMinutesFromState()
  local st = kal.data.state
  if not (st.year and st.dayOfYear and st.hour ~= nil and st.minute ~= nil) then return nil end
  return gameAbsMinutes(st.year, st.dayOfYear, st.hour, st.minute)
end

local function realSecondsPerGameMinute()
  return tonumber(kal.config.realSecondsPerGameMinute) or 5.5
end

local function formatRemainingMinutes(mins)
  mins = math.floor((tonumber(mins) or 0) + 0.5)
  if mins <= 0 then return "0m" end
  local d = math.floor(mins / 1440)
  mins = mins - d * 1440
  local h = math.floor(mins / 60)
  local m = mins - h * 60
  if d > 0 then return string.format("%dd %dh %dm", d, h, m) end
  if h > 0 then return string.format("%dh %dm", h, m) end
  return string.format("%dm", m)
end

local function formatRealDelta(sec)
  sec = tonumber(sec) or 0
  if sec < 0 then sec = 0 end
  sec = math.floor(sec + 0.5)
  local d = math.floor(sec / 86400); sec = sec - d * 86400
  local h = math.floor(sec / 3600);  sec = sec - h * 3600
  local m = math.floor(sec / 60)
  if d > 0 then return string.format("%dd %dh %dm", d, h, m) end
  if h > 0 then return string.format("%dh %dm", h, m) end
  return string.format("%dm", m)
end

local function formatRealDateTime(ts)
  ts = tonumber(ts)
  if not ts then return "?" end
  return os.date("%d.%m.%Y %H:%M", ts)
end

-- =========================================================
-- Miesiące
-- =========================================================
kal.months = {
  { name = "Dagin-ran", len = 40 },
  { name = "Orakt-ran", len = 40 },
  { name = "Kosar-ran", len = 40 },
  { name = "Gabse-ran", len = 40 },
  { name = "S-gun-ran", len = 40 },
  { name = "Bgmaa-ran", len = 40 },
  { name = "Kepon-ran", len = 40 },
  { name = "Bakis-ran", len = 40 },
  { name = "Shnyk-ran", len = 40 },
  { name = "Kart-ran",  len = 6  },
}

local function dayOfYearToMonthDay(doy)
  local d = tonumber(doy)
  if not d then return nil end
  local acc = 0
  for _, m in ipairs(kal.months) do
    if d <= acc + m.len then return m.name, (d - acc) end
    acc = acc + m.len
  end
  return nil
end

local function monthIndexByName(monthName)
  local nm = normalizePL(monthName)
  for i, m in ipairs(kal.months) do
    if normalizePL(m.name) == nm then return i end
  end
  return nil
end

-- =========================================================
-- Mapy słowne
-- =========================================================
kal._ord40 = kal._ord40 or (function()
  local t = {}
  local function add(k, v) t[normalizePL(k)] = v end
  add("pierwszym", 1); add("drugim", 2); add("trzecim", 3); add("czwartym", 4); add("piatym", 5)
  add("szostym", 6); add("siodmym", 7); add("osmym", 8); add("dziewiatym", 9); add("dziesiatym", 10)
  add("jedenastym", 11); add("dwunastym", 12); add("trzynastym", 13); add("czternastym", 14); add("pietnastym", 15)
  add("szesnastym", 16); add("siedemnastym", 17); add("osiemnastym", 18); add("dziewietnastym", 19)
  add("dwudziestym", 20)
  add("dwudziestym pierwszym", 21); add("dwudziestym drugim", 22); add("dwudziestym trzecim", 23); add("dwudziestym czwartym", 24)
  add("dwudziestym piatym", 25); add("dwudziestym szostym", 26); add("dwudziestym siodmym", 27); add("dwudziestym osmym", 28); add("dwudziestym dziewiatym", 29)
  add("trzydziestym", 30)
  add("trzydziestym pierwszym", 31); add("trzydziestym drugim", 32); add("trzydziestym trzecim", 33); add("trzydziestym czwartym", 34)
  add("trzydziestym piatym", 35); add("trzydziestym szostym", 36); add("trzydziestym siodmym", 37); add("trzydziestym osmym", 38); add("trzydziestym dziewiatym", 39)
  add("czterdziestym", 40)
  return t
end)()

kal._hourMap = kal._hourMap or (function()
  local t = {}
  local function add(k, v) t[normalizePL(k)] = v end
  add("pierwsza", 1); add("druga", 2); add("trzecia", 3); add("czwarta", 4); add("piata", 5)
  add("szosta", 6); add("siodma", 7); add("osma", 8); add("dziewiata", 9); add("dziesiata", 10)
  add("jedenasta", 11); add("dwunasta", 12); add("trzynasta", 13); add("czternasta", 14); add("pietnasta", 15)
  add("szesnasta", 16); add("siedemnasta", 17); add("osiemnasta", 18); add("dziewietnasta", 19)
  add("dwudziesta", 20); add("dwudziesta pierwsza", 21); add("dwudziesta druga", 22); add("dwudziesta trzecia", 23); add("dwudziesta czwarta", 24)

  add("pierwszej", 1); add("drugiej", 2); add("trzeciej", 3); add("czwartej", 4); add("piatej", 5)
  add("szostej", 6); add("siodmej", 7); add("osmej", 8); add("dziewiatej", 9); add("dziesiatej", 10)
  add("jedenastej", 11); add("dwunastej", 12); add("trzynastej", 13); add("czternastej", 14); add("pietnastej", 15)
  add("szesnastej", 16); add("siedemnastej", 17); add("osiemnastej", 18); add("dziewietnastej", 19)
  add("dwudziestej", 20); add("dwudziestej pierwszej", 21); add("dwudziestej drugiej", 22); add("dwudziestej trzeciej", 23); add("dwudziestej czwartej", 24)
  return t
end)()

-- =========================================================
-- Season + Moon parse
-- =========================================================
local function tryUpdateSeasonFromLine(lineText)
  if not lineText or lineText == "" then return false end
  local st = kal.data.state
  local n = normalizePL(cleanPunctToSpaces(lineText))
  local prev = st.season

  if n:find("jesienn") then st.season = "Jesien"
  elseif n:find("wiosenn") then st.season = "Wiosna"
  elseif n:find("letni") or n:find("letnie") or n:find("letnim") or n:find("letnia") or n:find("letnio") then st.season = "Lato"
  elseif n:find("zimow") or n:find("zimn") then st.season = "Zima"
  end

  return prev ~= st.season
end

local function moonSetPhase(phase)
  local st = kal.data.state
  local prev = st.moonPhase
  st.moonPhase = phase
  local abs = gameAbsMinutesFromState()
  if abs then st.moonLastSeenAbs = abs end
  return prev ~= phase
end

-- kotwica pełni: nadpisuje tylko nowa kotwica
local function moonSetAnchorAbs(absMin, source)
  absMin = tonumber(absMin)
  if not absMin then return end
  kal.data.moon.anchor = kal.data.moon.anchor or { abs=nil, setAtReal=nil, source=nil }
  kal.data.moon.anchor.abs = absMin
  kal.data.moon.anchor.setAtReal = os.time()
  kal.data.moon.anchor.source = source or "unknown"
  persistSave()
  dbg("moon anchor set abs=" .. tostring(absMin))
end

-- „kotwicz pełnię tylko raz na cykl”:
-- 1) jeśli nie było kotwicy -> ustaw
-- 2) jeśli od kotwicy minęło >= 10 dni gry -> ustaw (nowy cykl)
-- 3) jeśli poprzednia faza była PRZED_PELNIA/I_KWADRA/III_KWADRA/NOW/SIEP_* -> ustaw
local function shouldAnchorNow(prevPhase, newAbs)
  local a = kal.data.moon.anchor and kal.data.moon.anchor.abs or nil
  if not a then return true end
  if not newAbs then return false end
  local diffDays = (newAbs - a) / 1440.0
  if diffDays >= 10.0 then return true end

  if prevPhase == "PRZED_PELNIA" or prevPhase == "I_KWADRA" or prevPhase == "III_KWADRA" or
     prevPhase == "NOW" or prevPhase == "SIEP_STARY" then
    return true
  end
  return false
end

local function tryUpdateMoonFromLine(lineText)
  if not (kal.config.moonEnabled and lineText and lineText ~= "") then return false end
  local n = normalizePL(cleanPunctToSpaces(lineText))
  local changed = false
  local st = kal.data.state
  local prevPhase = st.moonPhase

  if n:find("ksiezyc") and n:find("zblizaj") and n:find("do pelni") then
    changed = moonSetPhase("PRZED_PELNIA") or changed
    return changed
  end

  if n:find("tarcza ksiezyca w pelni") or n:find("ksiezyc w pelni") then
    changed = moonSetPhase("PELNIA") or changed
    local abs = gameAbsMinutesFromState()
    if abs and shouldAnchorNow(prevPhase, abs) then
      moonSetAnchorAbs(abs, "line_full")
    end
    return changed
  end

  if n:find("niedawno bedacy w pelni") then
    changed = moonSetPhase("PO_PELNI") or changed
    return changed
  end

  if n:find("ksiezyc w pierwszej kwadrze") then
    changed = moonSetPhase("I_KWADRA") or changed
    return changed
  end

  if n:find("ksiezyc w ostatniej kwadrze") or n:find("ksiezyc w trzeciej kwadrze") then
    changed = moonSetPhase("III_KWADRA") or changed
    return changed
  end

  if (n:find("cienki sierp") and n:find("starego ksiezyca")) or n:find("zblizajacego sie juz do nowiu") then
    changed = moonSetPhase("SIEP_STARY") or changed
    return changed
  end

  if n:find("w nowiu") or n:find("jest now") then
    changed = moonSetPhase("NOW") or changed
    return changed
  end

  if n:find("ksiezyc") and (n:find("jest niewidoczny") or n:find("jest niewidoczna")) then
    changed = moonSetPhase("NIEWIDOCZNY") or changed
    return changed
  end

  return false
end

local function moonPhaseLabel()
  local p = kal.data.state.moonPhase
  if not p then return "?" end
  if p == "PELNIA" then return "Pelnia" end
  if p == "PRZED_PELNIA" then return "Przed pelnia" end
  if p == "PO_PELNI" then return "Po pelni" end
  if p == "I_KWADRA" then return "I kwadra" end
  if p == "III_KWADRA" then return "III kwadra" end
  if p == "SIEP_STARY" then return "Sierp stary" end
  if p == "NOW" then return "Now" end
  if p == "NIEWIDOCZNY" then return "Niewidoczny" end
  return p
end

local function moonNextFullMinutes()
  local anchorAbs = kal.data.moon.anchor and kal.data.moon.anchor.abs or nil
  if not anchorAbs then return nil end
  local nowAbs = gameAbsMinutesFromState()
  if not nowAbs then return nil end

  local periodMin = (tonumber(kal.data.moon.periodDays) or tonumber(kal.config.moonDefaultPeriodDays) or 26.0) * 1440.0
  if periodMin <= 0 then return nil end

  local nextAbs = anchorAbs + periodMin
  local rem = nextAbs - nowAbs
  if rem < 0 then
    local k = math.floor((-rem) / periodMin) + 1
    nextAbs = nextAbs + k * periodMin
    rem = nextAbs - nowAbs
  end
  if rem < 0 then rem = 0 end
  return rem
end

-- =========================================================
-- UI pasek (STABILNY)
-- =========================================================
local function rgb(r,g,b) return string.format("<%d,%d,%d>", r, g, b) end
local function stripRgbTags(s) return (s or ""):gsub("<%d+,%d+,%d+>", "") end

local function calcCols()
  if type(getMainConsoleSize) == "function" then
    local ok, cols = pcall(getMainConsoleSize)
    if ok and tonumber(cols) and cols > 30 then
      local c = math.floor(cols)
      if c < 60 then c = 60 end
      if c > 260 then c = 260 end
      return c
    end
  end
  local w = select(1, getMainWindowSize())
  if not w then return 120 end
  local guess = tonumber(kal.config.charWidthGuess) or 8.0
  local cols = math.floor(w / guess)
  if cols < 60 then cols = 60 end
  if cols > 260 then cols = 260 end
  return cols
end

local function truncateWithRgbTags(s, maxLen)
  s = s or ""
  maxLen = tonumber(maxLen) or 0
  if maxLen <= 0 then return "" end
  local out, i, vis = {}, 1, 0
  while i <= #s do
    local ch = s:sub(i,i)
    if ch == "<" then
      local tag = s:sub(i):match("^(<%d+,%d+,%d+>)")
      if tag then
        table.insert(out, tag)
        i = i + #tag
      else
        if vis < maxLen then table.insert(out, ch); vis = vis + 1 end
        i = i + 1
      end
    else
      if vis < maxLen then table.insert(out, ch); vis = vis + 1 else break end
      i = i + 1
    end
  end
  return table.concat(out)
end

local function padRightWithSpaces(s, width)
  local visible = #stripRgbTags(s)
  if visible >= width then return s end
  return s .. string.rep(" ", width - visible)
end

local function ensureBar(forceRecreate)
  local name = "KAL_BAR"
  if forceRecreate then
    pcall(function() deleteMiniConsole(name) end)
    kal.runtime.barCreated = false
    kal.runtime.barReady = false
  end

  local w, h = getMainWindowSize()
  if not w or not h then return false end

  local bh = tonumber(kal.config.barHeight) or 42
  if bh < 10 then bh = 10 end

  if not kal.runtime.barCreated then
    createMiniConsole(name, 0, h - bh, w, bh)
    setMiniConsoleFontSize(name, tonumber(kal.config.barFontSize) or 11)
    pcall(setWindowWrap, name, 9999)
    kal.runtime.barCreated = true
  else
    moveWindow(name, 0, h - bh)
    resizeWindow(name, w, bh)
    pcall(setWindowWrap, name, 9999)
  end

  kal.runtime.barReady = true
  return true
end

local function drawBar()
  if not kal.config.enabled then return end
  if not ensureBar(false) then return end

  local win = "KAL_BAR"
  clearWindow(win)

  local cols = calcCols()
  local inner = cols - 2
  if inner < 30 then inner = 30 end

  local st = kal.data.state

  local left = rgb(180,140,70)
  local gold = rgb(220,200,120)
  local text = rgb(200,180,140)
  local dim  = rgb(150,150,150)
  local blue = rgb(160,180,200)
  local green= rgb(180,220,180)
  local red  = rgb(220,160,160)

  local parts = {}

  local seasonLabel = st.season and ("Pora: " .. st.season) or "Pora: ?"
  table.insert(parts, gold .. seasonLabel .. text)

  if kal.runtime.syncMode then table.insert(parts, red .. "SYNC..." .. text) end

  if st.year and st.dayOfYear then
    local mn, md = st.monthName, st.dayOfMonth
    if (not mn or not md) then
      local m, d = dayOfYearToMonthDay(st.dayOfYear)
      if m and d then mn, md = m, d end
    end
    if mn and md then
      table.insert(parts, text .. "Rok " .. tostring(st.year) .. text)
      table.insert(parts, text .. mn .. " " .. string.format("%02d", tonumber(md) or 0) .. text)
      table.insert(parts, blue .. "(" .. tostring(st.dayOfYear) .. "/" .. tostring(kalYearDays()) .. ")" .. text)
    else
      table.insert(parts, text .. "Rok " .. tostring(st.year) .. text)
      table.insert(parts, dim .. "Miesiac: ?" .. text)
      table.insert(parts, blue .. "(" .. tostring(st.dayOfYear) .. "/" .. tostring(kalYearDays()) .. ")" .. text)
    end
  else
    table.insert(parts, dim .. "Brak daty: /kal sync" .. text)
  end

  if st.hour ~= nil and st.minute ~= nil then
    table.insert(parts, green .. string.format("Czas: %02d:%02d", st.hour, st.minute) .. text)
  else
    table.insert(parts, dim .. "Czas: ?" .. text)
  end

  if kal.config.moonEnabled then
    local mp = moonPhaseLabel()
    local rem = moonNextFullMinutes()
    if rem then
      table.insert(parts, blue .. "Ksiezyc: " .. mp .. text)
      table.insert(parts, blue .. "Pelnia za: " .. formatRemainingMinutes(rem) .. text)
    else
      table.insert(parts, blue .. "Ksiezyc: " .. mp .. text)
    end
  end

  if kal.config.virtualClockEnabled and st.timeIsRunning then
    table.insert(parts, dim .. "VIRT" .. text)
  else
    table.insert(parts, dim .. "STOP" .. text)
  end

  local sc = tonumber(kal.config.realSecondsPerGameMinute) or 5.5
  table.insert(parts, dim .. string.format("Skala: %.2fs", sc) .. text)

  local sep = dim .. "  |  " .. text
  local content = table.concat(parts, sep)

  decho(win, left .. "╔" .. string.rep("═", inner) .. "╗\n")
  local line = truncateWithRgbTags(content, inner)
  line = padRightWithSpaces(line, inner)
  decho(win, left .. "║" .. text .. line .. left .. "║\n")
  decho(win, left .. "╚" .. string.rep("═", inner) .. "╝\n")
end

-- =========================================================
-- Parser: data/czas (ODPORNY na łamanie linii)
-- =========================================================
local function parseDateFromBuffer(buf)
  local bn = normalizePL(cleanPunctToSpaces(buf))
  -- wspieramy: "dzisiejszy dzien jest ... dniem miesiaca X ... bedacy jednoczesnie ... dniem Y roku"
  local ordPhrase, monthName, ordDoyPhrase, doyNum, yearNum =
    bn:match("dzisiejszy dzien jest (.-) dniem miesiaca ([%w%-]+).-%s+bedacy%s+jednoczesnie%s+((.-)%s+dniem%s+(%d+))%s+(%d+)%s+roku")
  -- powyższy bywa zbyt sztywny, więc drugi, prostszy:
  if not (ordPhrase and monthName and doyNum and yearNum) then
    ordPhrase, monthName, doyNum, yearNum =
      bn:match("dzisiejszy dzien jest (.-) dniem miesiaca ([%w%-]+).-(%d+)%s+dniem%s+(%d+)%s+roku")
  end
  if not ordPhrase or not monthName or not doyNum or not yearNum then return nil end

  ordPhrase = normalizePL(cleanPunctToSpaces(ordPhrase))
  local dom = kal._ord40[ordPhrase]
  local doy = tonumber(doyNum)
  local year = tonumber(yearNum)
  if not (dom and doy and year) then return nil end

  local mi = monthIndexByName(monthName)
  local canonicalMonth = monthName
  if mi then canonicalMonth = kal.months[mi].name end

  return { year=year, doy=doy, monthName=canonicalMonth, dom=dom }
end

local function parseTimeFromBuffer(buf)
  local bn = normalizePL(cleanPunctToSpaces(buf))

  if bn:find("jest poludnie") then return { hour=12, minute=0, quality=3 } end
  if bn:find("jest polnoc") then return { hour=0, minute=0, quality=3 } end

  local a, b = bn:match("pomiedzy godzina ([%w%s]+) a ([%w%s]+)")
  if a and b then
    a = normalizePL(cleanPunctToSpaces(a))
    b = normalizePL(cleanPunctToSpaces(b))
    local ha = kal._hourMap[a]
    local hb = kal._hourMap[b]
    if ha and hb then
      local sum = ha + hb
      local midH = math.floor(sum / 2)
      local midM = (sum % 2 == 1) and 30 or 0
      return { hour=midH%24, minute=midM, quality=1 }
    end
  end

  local hword = bn:match("okolo ([%w%s]+)")
  if hword then
    hword = normalizePL(cleanPunctToSpaces(hword))
    local w1, w2, w3 = hword:match("^(%w+)%s*(%w*)%s*(%w*)")
    local cand = w1
    if w2 and w2 ~= "" then cand = cand .. " " .. w2 end
    if w3 and w3 ~= "" then cand = cand .. " " .. w3 end
    cand = normalizePL(cleanPunctToSpaces(cand))
    local h = kal._hourMap[cand]
    if h then return { hour=h%24, minute=0, quality=2 } end
  end

  local one = bn:match("jest teraz godzina ([%w%s]+)")
  if not one then one = bn:match("moze byc teraz godzina ([%w%s]+)") end
  if one then
    one = normalizePL(cleanPunctToSpaces(one))
    local h = kal._hourMap[one]
    if h then return { hour=h%24, minute=0, quality=3 } end
  end

  return nil
end

-- =========================================================
-- Virtual clock
-- =========================================================
local function advanceOneGameMinute()
  local st = kal.data.state
  if st.hour == nil or st.minute == nil then return end

  st.minute = st.minute + 1
  if st.minute >= 60 then
    st.minute = 0
    st.hour = st.hour + 1
    if st.hour >= 24 then
      st.hour = 0
      if st.dayOfYear then
        st.dayOfYear = st.dayOfYear + 1
        if st.dayOfYear > kalYearDays() then
          st.dayOfYear = 1
          if st.year then st.year = st.year + 1 end
        end
        local m, d = dayOfYearToMonthDay(st.dayOfYear)
        if m and d then
          st.monthName = m
          st.dayOfMonth = d
        end
      end
    end
  end
end

local function virtualStop()
  if kal.runtime.virtualTimer then
    killTimer(kal.runtime.virtualTimer)
    kal.runtime.virtualTimer = nil
  end
  kal.data.state.timeIsRunning = false
end

local function virtualTick()
  if not (kal.config.enabled and kal.config.virtualClockEnabled) then
    virtualStop()
    return
  end

  kal.runtime.virtualTimer = tempTimer(realSecondsPerGameMinute(), virtualTick)

  local st = kal.data.state
  if not st.timeIsRunning then return end

  advanceOneGameMinute()
  drawBar()
end

local function virtualStart()
  if not (kal.config.enabled and kal.config.virtualClockEnabled) then
    virtualStop()
    return
  end
  if kal.runtime.virtualTimer then return end
  kal.runtime.virtualTimer = tempTimer(realSecondsPerGameMinute(), virtualTick)
end

local function ensureVirtualRunningIfPossible()
  local st = kal.data.state
  if st.hour ~= nil and st.minute ~= nil then
    st.timeIsRunning = true
    virtualStart()
  end
end

-- =========================================================
-- Sync
-- =========================================================
local function syncStop()
  kal.runtime.syncMode = false
  if kal.runtime.syncTimer then
    killTimer(kal.runtime.syncTimer)
    kal.runtime.syncTimer = nil
  end
  kal.runtime.syncBuffer = ""
  kal.runtime.syncGotDate = false
  kal.runtime.syncGotTime = false
  drawBar()
end

local function applyParsedDate(di)
  local st = kal.data.state
  st.year = di.year
  st.dayOfYear = di.doy
  st.monthName = di.monthName
  st.dayOfMonth = di.dom
  st.lastSyncReal = os.time()
end

local function applyParsedTime(ti)
  local st = kal.data.state
  st.hour = ti.hour
  st.minute = ti.minute or 0
  st.lastSyncReal = os.time()
  ensureVirtualRunningIfPossible()
end

local function syncStart()
  if not kal.config.enabled then
    cecho("<red>[KAL]<reset> OFF.\n")
    return
  end

  kal.runtime.syncMode = true
  kal.runtime.syncBuffer = ""
  kal.runtime.syncGotDate = false
  kal.runtime.syncGotTime = false

  if kal.runtime.syncTimer then
    killTimer(kal.runtime.syncTimer)
    kal.runtime.syncTimer = nil
  end
  kal.runtime.syncTimer = tempTimer(kal.config.syncWindowSeconds, function() syncStop() end)

  local step = 0
  local function stepSend(cmd)
    tempTimer(step, function() send(cmd) end)
    step = step + (kal.config.syncStepDelay or 0.25)
  end

  stepSend("data")
  stepSend("czas")
  stepSend("ob niebo")

  cecho("<green>[KAL]<reset> Sync: wyslano (data/czas/ob niebo).\n")
  drawBar()
end

local function onAnyLine(lineText)
  if not kal.config.enabled then return end

  local seasonChanged = tryUpdateSeasonFromLine(lineText)
  local moonChanged = tryUpdateMoonFromLine(lineText)
  if seasonChanged or moonChanged then drawBar() end

  if not kal.runtime.syncMode then return end

  local ln = lineText or ""
  if ln == "" then return end

  kal.runtime.syncBuffer = kal.runtime.syncBuffer .. " " .. ln
  if #kal.runtime.syncBuffer > 12000 then
    kal.runtime.syncBuffer = kal.runtime.syncBuffer:sub(#kal.runtime.syncBuffer - 12000)
  end

  local buf = kal.runtime.syncBuffer
  local changed = false

  local di = parseDateFromBuffer(buf)
  if di then
    applyParsedDate(di)
    kal.runtime.syncGotDate = true
    changed = true
    dbg("date parsed")
  end

  local ti = parseTimeFromBuffer(buf)
  if ti then
    applyParsedTime(ti)
    kal.runtime.syncGotTime = true
    changed = true
    dbg(string.format("time parsed -> %02d:%02d", ti.hour, ti.minute or 0))
  end

  if changed then drawBar() end
  if kal.runtime.syncGotDate and kal.runtime.syncGotTime then syncStop() end
end

-- =========================================================
-- Setup / purge
-- =========================================================
local function purgeOldUI()
  pcall(function() deleteMiniConsole("kalbar") end)
  pcall(function() deleteMiniConsole("kalbar2") end)
  pcall(function() deleteMiniConsole("KAL_BAR") end)
  kal.runtime.barCreated = false
  kal.runtime.barReady = false
end

local function killAll()
  for _, id in ipairs(kal.runtime.trigs or {}) do pcall(killTrigger, id) end
  for _, id in ipairs(kal.runtime.aliases or {}) do pcall(killAlias, id) end
  kal.runtime.trigs = {}
  kal.runtime.aliases = {}

  if kal.runtime.resizeHandler then
    pcall(killAnonymousEventHandler, kal.runtime.resizeHandler)
    kal.runtime.resizeHandler = nil
  end

  if kal.runtime.syncTimer then pcall(killTimer, kal.runtime.syncTimer) kal.runtime.syncTimer=nil end
  if kal.runtime.virtualTimer then pcall(killTimer, kal.runtime.virtualTimer) kal.runtime.virtualTimer=nil end
end

local function setup()
  killAll()
  purgeOldUI()

  -- trigger: każda linia
  table.insert(kal.runtime.trigs,
    tempRegexTrigger("^(.*)$", function()
      local txt = matches[2] or matches[1] or ""
      onAnyLine(txt)
    end)
  )

  -- alias /kal ...
  table.insert(kal.runtime.aliases,
    tempAlias("^/kal(?:\\s+(.*))?$", function()
      local arg = (matches[2] or ""):gsub("^%s+", ""):gsub("%s+$", "")
      local st = kal.data.state
      local moon = kal.data.moon

      if arg == "" or arg == "help" then
        cecho("\n<gold>WARLOCK_KALENDARZ v" .. kal.version .. "<reset>\n")
        cecho("<gray>Komendy:<reset>\n")
        cecho("  <white>/kal sync<reset>\n")
        cecho("  <white>/kal status<reset>\n")
        cecho("  <white>/kal scale 5.5<reset>\n")
        cecho("  <white>/kal stop<reset> / <white>/kal go<reset>\n")
        cecho("  <white>/kal date set YYYY DOY<reset>\n")
        cecho("  <white>/kal time set HH:MM<reset>\n")
        cecho("  <white>/kal moon next<reset>\n")
        cecho("  <white>/kal moon reset<reset>\n")
        cecho("  <white>/kal moon set YYYY DOY HH:MM<reset>\n")
        cecho("  <white>/kal debug on|off<reset>\n\n")
        return
      end

      if arg == "sync" then syncStart(); return end

      if arg == "status" then
        local t = (st.hour ~= nil and st.minute ~= nil) and string.format("%02d:%02d", st.hour, st.minute) or "?"
        local d = (st.year and st.dayOfYear) and (tostring(st.year) .. " DOY " .. tostring(st.dayOfYear)) or "?"
        local sc = tonumber(kal.config.realSecondsPerGameMinute) or 0
        local mp = moonPhaseLabel()
        local a = moon.anchor and moon.anchor.abs or nil
        cecho(string.format("<cyan>[KAL]<reset> data=%s | czas=%s | ksiezyc=%s | virt=%s | skala=%.2fs | anchor=%s\n",
          d, t, mp,
          (kal.config.virtualClockEnabled and st.timeIsRunning) and "RUN" or "STOP",
          sc,
          a and tostring(a) or "-"))
        return
      end

      if arg == "stop" then
        virtualStop()
        drawBar()
        cecho("<yellow>[KAL]<reset> VIRT STOP\n")
        return
      end

      if arg == "go" then
        ensureVirtualRunningIfPossible()
        virtualStart()
        drawBar()
        cecho("<green>[KAL]<reset> VIRT GO\n")
        return
      end

      local sc = arg:match("^scale%s+([%d%.]+)$")
      if sc then
        sc = tonumber(sc)
        if not sc or sc < 1 or sc > 30 then
          cecho("<red>[KAL]<reset> Przyklad: /kal scale 5.5\n")
          return
        end
        kal.config.realSecondsPerGameMinute = sc
        persistSave()
        if kal.runtime.virtualTimer then killTimer(kal.runtime.virtualTimer) kal.runtime.virtualTimer=nil end
        virtualStart()
        drawBar()
        cecho(string.format("<green>[KAL]<reset> Skala ustawiona: %.2fs / 1 min gry\n", sc))
        return
      end

      local dsetY, dsetDOY = arg:match("^date%s+set%s+(%d+)%s+(%d+)$")
      if dsetY and dsetDOY then
        dsetY = tonumber(dsetY); dsetDOY = tonumber(dsetDOY)
        if not dsetY or not dsetDOY or dsetDOY < 1 or dsetDOY > kalYearDays() then
          cecho("<red>[KAL]<reset> /kal date set YYYY DOY\n")
          return
        end
        st.year = dsetY
        st.dayOfYear = dsetDOY
        local m, d = dayOfYearToMonthDay(dsetDOY)
        st.monthName = m
        st.dayOfMonth = d
        st.lastSyncReal = os.time()
        drawBar()
        cecho(string.format("<green>[KAL]<reset> Ustawiono date gry: Y=%d DOY=%d\n", dsetY, dsetDOY))
        return
      end

      local tset = arg:match("^time%s+set%s+(%d%d):(%d%d)$")
      if tset then
        local hh, mm = arg:match("^time%s+set%s+(%d%d):(%d%d)$")
        hh = tonumber(hh); mm = tonumber(mm)
        if hh == nil or mm == nil or hh < 0 or hh > 23 or mm < 0 or mm > 59 then
          cecho("<red>[KAL]<reset> /kal time set HH:MM\n")
          return
        end
        st.hour = hh
        st.minute = mm
        st.lastSyncReal = os.time()
        ensureVirtualRunningIfPossible()
        drawBar()
        cecho(string.format("<green>[KAL]<reset> Ustawiono czas gry: %02d:%02d\n", hh, mm))
        return
      end

      local mcmd = arg:match("^moon%s*(.*)$")
      if mcmd ~= nil then
        mcmd = (mcmd or ""):gsub("^%s+", ""):gsub("%s+$", "")

        if mcmd == "reset" then
          moon.anchor.abs = nil
          moon.anchor.setAtReal = nil
          moon.anchor.source = nil
          persistSave()
          drawBar()
          cecho("<yellow>[KAL]<reset> moon: RESET (kotwica pelni wyczyszczona)\n")
          return
        end

        local sy, sdoy, shm, smm = mcmd:match("^set%s+(%d+)%s+(%d+)%s+(%d%d):(%d%d)$")
        if sy and sdoy and shm and smm then
          sy = tonumber(sy); sdoy = tonumber(sdoy); shm = tonumber(shm); smm = tonumber(smm)
          if not sy or not sdoy or not shm or not smm or sdoy < 1 or sdoy > kalYearDays() or shm < 0 or shm > 23 or smm < 0 or smm > 59 then
            cecho("<red>[KAL]<reset> /kal moon set YYYY DOY HH:MM\n")
            return
          end
          local abs = gameAbsMinutes(sy, sdoy, shm, smm)
          moonSetAnchorAbs(abs, "manual")
          -- nie zmieniamy na siłę fazy; tylko kotwica
          drawBar()
          cecho(string.format("<green>[KAL]<reset> Ustawiono kotwice pelni: Y=%d DOY=%d %02d:%02d (abs=%s)\n",
            sy, sdoy, shm, smm, tostring(abs)))
          return
        end

        if mcmd == "next" then
          local remMin = moonNextFullMinutes()
          if not remMin then
            cecho("<yellow>[KAL]<reset> Brak kotwicy pelni albo brak czasu gry. Zrob /kal sync albo ustaw: /kal moon set YYYY DOY HH:MM\n")
            return
          end
          local remRealSec = remMin * realSecondsPerGameMinute()
          local etaTs = os.time() + remRealSec
          cecho(string.format("<green>[KAL]<reset> Pelnia za: %s | realnie za: %s -> %s\n",
            formatRemainingMinutes(remMin),
            formatRealDelta(remRealSec),
            formatRealDateTime(etaTs)))
          return
        end

        cecho("<red>[KAL]<reset> moon: komendy: next | reset | set YYYY DOY HH:MM\n")
        return
      end

      local dbgcmd = arg:match("^debug%s+(%w+)$")
      if dbgcmd then
        dbgcmd = dbgcmd:lower()
        if dbgcmd == "on" then kal.config.debug = true; cecho("<green>[KAL]<reset> DEBUG ON\n"); return end
        if dbgcmd == "off" then kal.config.debug = false; cecho("<yellow>[KAL]<reset> DEBUG OFF\n"); return end
      end

      cecho("<red>[KAL]<reset> Nieznana komenda. /kal help\n")
    end)
  )

  kal.runtime.resizeHandler = registerAnonymousEventHandler("sysWindowResizeEvent", function()
    kal.runtime.barReady = false
    ensureBar(false)
    drawBar()
  end)
end

-- =========================================================
-- START
-- =========================================================
setup()

-- WAŻNE: po Twoim ręcznym deleteMiniConsole("KAL_BAR") i tak wymuszamy utworzenie od nowa
ensureBar(true)
drawBar()

if kal.config.virtualClockEnabled then
  virtualStart()
end
  end,
}


end
