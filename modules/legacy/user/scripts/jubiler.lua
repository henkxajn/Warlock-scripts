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
  path = "/2026-02-21#20-32-00/Jubiler",
  name = "Jubiler",
  active = true,
  code = function()
-- Jubiler (Warlock PL / Mudlet) - liczenie wartosci kamieni szlachetnych + kalkulator walut
-- Alias: /kamienie  -> wysyla "ocen kamienie" i sumuje wartosci z odpowiedzi
-- Dodatkowo:
--   /naplatyne xpl xzl xsr xmd
--   /nazloto   xpl xzl xsr xmd
--   /nasrebro  xpl xzl xsr xmd
--   /namiedz   xpl xzl xsr xmd
-- gdzie x to 0..100000, a sufiksy: pl, zl, sr, md

Jubiler = Jubiler or {}

Jubiler.cfg = Jubiler.cfg or {
  inactivitySeconds = 2.0,   -- po tylu sekundach ciszy uznajemy, ze ocena sie skonczyla
  bankMarginPercent = 5.0,   -- marza banku w Minas Tirith (5% mniej po zdenominowaniu)
  prefix = "[JUBILER] ",
  calcMax = 100000,
  calcDecimals = 4,          -- ile miejsc po przecinku dla /naplatyne, /nazloto, /nasrebro
}

Jubiler.state = Jubiler.state or {
  running = false,
  currentItem = nil,

  -- suma w miedzi (dokladna, do zdenominowania)
  totalCopper = 0,

  -- suma "jak w opisie" (bez przenoszenia/carry)
  rawM = 0,
  rawS = 0,
  rawZ = 0,
  rawP = 0,

  items = {},        -- { {name=..., copper=..., m=..., s=..., z=..., p=...}, ... }
  triggers = {},     -- ids tempRegexTrigger
  timerId = nil,     -- id tempTimer
  startedAt = 0,
}

local function jmsg(text)
  cecho(string.format("\n<gold>%s<reset>%s", Jubiler.cfg.prefix, text))
end

local function startsWith(s, prefix)
  return type(s) == "string" and s:sub(1, #prefix) == prefix
end

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- przelicznik walut:
-- 250 miedz = 1 srebro
-- 100 sreber = 1 zloto
-- 50 zlotych = 1 platyna
local COPPER_PER_SILVER = 250
local SILVER_PER_GOLD = 100
local GOLD_PER_PLAT = 50

local COPPER_PER_GOLD = COPPER_PER_SILVER * SILVER_PER_GOLD            -- 25000
local COPPER_PER_PLAT = COPPER_PER_GOLD * GOLD_PER_PLAT                -- 1250000

local function moneyToCopper(m, s, z, p)
  m = tonumber(m) or 0
  s = tonumber(s) or 0
  z = tonumber(z) or 0
  p = tonumber(p) or 0
  return m + s * COPPER_PER_SILVER + z * COPPER_PER_GOLD + p * COPPER_PER_PLAT
end

local function copperToBreakdown(c)
  c = tonumber(c) or 0
  if c < 0 then c = 0 end

  local p = math.floor(c / COPPER_PER_PLAT)
  c = c - p * COPPER_PER_PLAT

  local z = math.floor(c / COPPER_PER_GOLD)
  c = c - z * COPPER_PER_GOLD

  local s = math.floor(c / COPPER_PER_SILVER)
  c = c - s * COPPER_PER_SILVER

  local m = c
  return m, s, z, p
end

local function formatBreakdown(m, s, z, p)
  local parts = {}
  if (p or 0) > 0 then table.insert(parts, tostring(p) .. " plat") end
  if (z or 0) > 0 then table.insert(parts, tostring(z) .. " zl") end
  if (s or 0) > 0 then table.insert(parts, tostring(s) .. " sr") end
  if (m or 0) > 0 then table.insert(parts, tostring(m) .. " md") end
  if #parts == 0 then return "0 md" end
  return table.concat(parts, " ")
end

local function formatRaw(m, s, z, p)
  local parts = {}
  if (p or 0) > 0 then table.insert(parts, tostring(p) .. " plat") end
  if (z or 0) > 0 then table.insert(parts, tostring(z) .. " zl") end
  if (s or 0) > 0 then table.insert(parts, tostring(s) .. " sr") end
  if (m or 0) > 0 then table.insert(parts, tostring(m) .. " md") end
  if #parts == 0 then return "0 (brak wycen)" end
  return table.concat(parts, " ")
end

-- -------------------------
-- KALKULATOR WALUT
-- -------------------------

local function splitWords(s)
  local t = {}
  s = trim(s or "")
  if s == "" then return t end
  for w in s:gmatch("%S+") do table.insert(t, w) end
  return t
end

local function parseMoneyArgs(argStr)
  local maxv = tonumber(Jubiler.cfg.calcMax) or 100000

  local p, z, s, m = 0, 0, 0, 0
  local toks = splitWords(argStr)

  for _, tok in ipairs(toks) do
    tok = tok:lower()

    local num, suf = tok:match("^(%d+)(pl)$")
    if not num then num, suf = tok:match("^(%d+)(zl)$") end
    if not num then num, suf = tok:match("^(%d+)(sr)$") end
    if not num then num, suf = tok:match("^(%d+)(md)$") end

    if not num or not suf then
      return nil, "Zly format: '" .. tok .. "'. Uzyj np: 2pl 10zl 40sr 20md"
    end

    local v = tonumber(num) or 0
    if v < 0 or v > maxv then
      return nil, "Wartosc poza zakresem (0.." .. maxv .. "): '" .. tok .. "'"
    end

    if suf == "pl" then p = p + v
    elseif suf == "zl" then z = z + v
    elseif suf == "sr" then s = s + v
    elseif suf == "md" then m = m + v
    end
  end

  if p > maxv or z > maxv or s > maxv or m > maxv then
    return nil, "Suma w jednej z walut przekroczyla limit " .. maxv .. "."
  end

  return p, z, s, m
end

local function formatSingleUnit(unit, amount)
  local d = tonumber(Jubiler.cfg.calcDecimals) or 4
  if unit == "md" then
    return tostring(math.floor(amount)) .. " md"
  end
  return string.format("%." .. d .. "f %s", amount, unit)
end

function Jubiler.convertCommand(targetUnit, argStr)
  local p, z, s, m, err
  p, z, s, m = parseMoneyArgs(argStr)
  if not p then
    jmsg("<red>" .. (z or "Blad danych.") .. "<reset>") -- tu 'z' jest err, bo p=nil
    return
  end

  local totalCopper = moneyToCopper(m, s, z, p)

  if targetUnit == "md" then
    cecho(string.format("\n<gold>%s<reset>Kalkulator -> <cyan>%s<reset>", Jubiler.cfg.prefix, formatSingleUnit("md", totalCopper)))
    return
  end

  local denom
  if targetUnit == "sr" then
    denom = COPPER_PER_SILVER
  elseif targetUnit == "zl" then
    denom = COPPER_PER_GOLD
  elseif targetUnit == "pl" then
    denom = COPPER_PER_PLAT
  else
    jmsg("<red>Nieznana waluta docelowa: " .. tostring(targetUnit) .. "<reset>")
    return
  end

  local amount = totalCopper / denom
  cecho(string.format("\n<gold>%s<reset>Kalkulator -> <cyan>%s<reset>", Jubiler.cfg.prefix, formatSingleUnit(targetUnit, amount)))
end

-- -------------------------
-- PARSOWANIE WYCEN KAMIENI
-- -------------------------

local function parseValueFromLine(line)
  if type(line) ~= "string" then return nil end
  if not line:find("Wydaje ci sie") then return nil end
  if not line:find("wart") then return nil end

  local valuePart = line:match("warta%s+(.+)$") or line:match("warte%s+(.+)$")
  if not valuePart then return nil end

  valuePart = valuePart:gsub("%.$", "")
  valuePart = trim(valuePart)
  valuePart = valuePart:gsub("%s+monet%w*", "")
  valuePart = trim(valuePart)

  local m, s, z, p = 0, 0, 0, 0

  for num, word in valuePart:gmatch("(%d+)%s+([%a%-]+)") do
    num = tonumber(num) or 0
    word = (word or ""):lower()

    if startsWith(word, "miedz") then
      m = m + num
    elseif startsWith(word, "srebr") then
      s = s + num
    elseif startsWith(word, "zlot") then
      z = z + num
    elseif startsWith(word, "platyn") then
      p = p + num
    end
  end

  local copper = moneyToCopper(m, s, z, p)
  if copper <= 0 then return nil end

  return { copper = copper, m = m, s = s, z = z, p = p, raw = valuePart }
end

function Jubiler._killTimer()
  if Jubiler.state.timerId then
    killTimer(Jubiler.state.timerId)
    Jubiler.state.timerId = nil
  end
end

function Jubiler._bumpInactivityTimer()
  Jubiler._killTimer()
  Jubiler.state.timerId = tempTimer(Jubiler.cfg.inactivitySeconds, function()
    if Jubiler.state.running then
      Jubiler.stop(true)
    end
  end)
end

function Jubiler._killTriggers()
  if Jubiler.state.triggers then
    for _, id in ipairs(Jubiler.state.triggers) do
      if id then killTrigger(id) end
    end
  end
  Jubiler.state.triggers = {}
end

function Jubiler.reset()
  Jubiler.state.running = false
  Jubiler.state.currentItem = nil

  Jubiler.state.totalCopper = 0
  Jubiler.state.rawM = 0
  Jubiler.state.rawS = 0
  Jubiler.state.rawZ = 0
  Jubiler.state.rawP = 0

  Jubiler.state.items = {}
  Jubiler.state.startedAt = getEpoch()

  Jubiler._killTimer()
  Jubiler._killTriggers()
end

function Jubiler.start()
  if Jubiler.state.running then
    Jubiler.stop(false)
  end

  Jubiler.reset()
  Jubiler.state.running = true
  Jubiler.state.startedAt = getEpoch()

  jmsg("<green>Uruchamiam wycene: wysylam 'ocen kamienie'...<reset>")

  table.insert(Jubiler.state.triggers,
    tempRegexTrigger("^Starannie oceniasz (.+)\\.$", function()
      if not Jubiler.state.running then return end
      Jubiler.state.currentItem = trim(matches[2] or "")
      Jubiler._bumpInactivityTimer()
    end)
  )

  table.insert(Jubiler.state.triggers,
    tempRegexTrigger("^Wydaje ci sie, ze .+\\.$", function()
      if not Jubiler.state.running then return end

      local line = matches[1] or ""
      local parsed = parseValueFromLine(line)
      if parsed then
        local itemName = Jubiler.state.currentItem
        if not itemName or itemName == "" then
          itemName = "(nieznany kamien)"
        end

        Jubiler.state.totalCopper = Jubiler.state.totalCopper + parsed.copper

        Jubiler.state.rawM = Jubiler.state.rawM + (parsed.m or 0)
        Jubiler.state.rawS = Jubiler.state.rawS + (parsed.s or 0)
        Jubiler.state.rawZ = Jubiler.state.rawZ + (parsed.z or 0)
        Jubiler.state.rawP = Jubiler.state.rawP + (parsed.p or 0)

        table.insert(Jubiler.state.items, {
          name = itemName,
          copper = parsed.copper,
          m = parsed.m, s = parsed.s, z = parsed.z, p = parsed.p,
          raw = parsed.raw,
        })

        cecho(string.format(
          "\n<gold>%s<reset><white>%s<reset> = <cyan>%s<reset>",
          Jubiler.cfg.prefix,
          itemName,
          formatBreakdown(parsed.m, parsed.s, parsed.z, parsed.p)
        ))
      end

      Jubiler._bumpInactivityTimer()
    end)
  )

  table.insert(Jubiler.state.triggers,
    tempRegexTrigger("^Wyglada na to, ze .+\\s*(\\[PERM\\])?$", function()
      if not Jubiler.state.running then return end
      Jubiler._bumpInactivityTimer()
    end)
  )

  Jubiler._bumpInactivityTimer()
  send("ocen kamienie")
end

function Jubiler.stop(printSummary)
  if not Jubiler.state.running then
    if printSummary then
      jmsg("<yellow>Jubiler nie dziala.<reset>")
    end
    return
  end

  Jubiler.state.running = false
  Jubiler._killTimer()
  Jubiler._killTriggers()

  if not printSummary then
    jmsg("<yellow>Przerwano.<reset>")
    return
  end

  local totalCopper = Jubiler.state.totalCopper or 0

  -- 1) suma "jak w opisach" (bez przenoszenia)
  local rawStr = formatRaw(Jubiler.state.rawM, Jubiler.state.rawS, Jubiler.state.rawZ, Jubiler.state.rawP)

  -- 2) suma po zdenominowaniu (carry wg kursow)
  local dm, ds, dz, dp = copperToBreakdown(totalCopper)
  local denomStr = formatBreakdown(dm, ds, dz, dp)
  local platDecimal = totalCopper / COPPER_PER_PLAT

  -- 3) Bank (-5%) [po zdenominowaniu] - wersja jak wczesniej w pliku
  local margin = tonumber(Jubiler.cfg.bankMarginPercent) or 5.0
  local denomCopper = moneyToCopper(dm, ds, dz, dp)
  local bankCopper = math.floor(denomCopper * (1.0 - (margin / 100.0)))
  if bankCopper < 0 then bankCopper = 0 end

  local bm, bs, bz, bp = copperToBreakdown(bankCopper)
  local bankStr = formatBreakdown(bm, bs, bz, bp)
  local bankPlatDecimal = bankCopper / COPPER_PER_PLAT

  cecho(string.format(
    "\n<gold>%s<reset><green>Podsumowanie:<reset> %d pozycji",
    Jubiler.cfg.prefix,
    #Jubiler.state.items
  ))

  cecho(string.format(
    "\n<gold>%s<reset>1) Suma (jak w opisach, bez zdenominowania): <cyan>%s<reset>",
    Jubiler.cfg.prefix,
    rawStr
  ))

  cecho(string.format(
    "\n<gold>%s<reset>2) Suma po zdenominowaniu: <cyan>%s<reset>  |  w platynie: <cyan>%.4f<reset>",
    Jubiler.cfg.prefix,
    denomStr,
    platDecimal
  ))

  cecho(string.format(
    "\n<gold>%s<reset>3) Bank Minas Tirith (-%.1f%%) [po zdenominowaniu]: <cyan>%s<reset>  |  w platynie: <cyan>%.4f<reset>",
    Jubiler.cfg.prefix,
    margin,
    bankStr,
    bankPlatDecimal
  ))

  if #Jubiler.state.items == 0 then
    jmsg("<yellow>Nie wykrylem zadnej linii z wycena (\"Wydaje ci sie, ze ... warta/warte ...\").<reset>")
  end
end

-- -------------------------
-- ALIASY
-- -------------------------

-- /kamienie
if Jubiler._aliasId_kamienie then
  killAlias(Jubiler._aliasId_kamienie)
  Jubiler._aliasId_kamienie = nil
end
Jubiler._aliasId_kamienie = tempAlias("^/kamienie$", function()
  Jubiler.start()
end)

-- /naplatyne, /nazloto, /nasrebro, /namiedz
if Jubiler._aliasId_naplatyne then killAlias(Jubiler._aliasId_naplatyne) Jubiler._aliasId_naplatyne = nil end
if Jubiler._aliasId_nazloto then killAlias(Jubiler._aliasId_nazloto) Jubiler._aliasId_nazloto = nil end
if Jubiler._aliasId_nasrebro then killAlias(Jubiler._aliasId_nasrebro) Jubiler._aliasId_nasrebro = nil end
if Jubiler._aliasId_namiedz then killAlias(Jubiler._aliasId_namiedz) Jubiler._aliasId_namiedz = nil end

Jubiler._aliasId_naplatyne = tempAlias("^/naplatyne(?:\\s+(.*))?$", function()
  local args = matches[2] or ""
  Jubiler.convertCommand("pl", args)
end)

Jubiler._aliasId_nazloto = tempAlias("^/nazloto(?:\\s+(.*))?$", function()
  local args = matches[2] or ""
  Jubiler.convertCommand("zl", args)
end)

Jubiler._aliasId_nasrebro = tempAlias("^/nasrebro(?:\\s+(.*))?$", function()
  local args = matches[2] or ""
  Jubiler.convertCommand("sr", args)
end)

Jubiler._aliasId_namiedz = tempAlias("^/namiedz(?:\\s+(.*))?$", function()
  local args = matches[2] or ""
  Jubiler.convertCommand("md", args)
end)

jmsg("<green>Zaladowano. Uzyj: /kamienie oraz /naplatyne /nazloto /nasrebro /namiedz<reset>")
  end,
}


end
