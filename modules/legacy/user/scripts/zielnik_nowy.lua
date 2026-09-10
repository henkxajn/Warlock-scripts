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
  path = "/2026-02-21#20-32-00/Zielnik nowy",
  name = "Zielnik nowy",
  active = true,
  code = function()
-- =========================
--  ZIELNIK (Warlock) v2.7a (AUTO-OCENA)
--  - /zielnik on|off|status  (twarde włącz/wyłącz: zabija/instaluje triggery)
--  - Trigger "Znajdujesz <cos>." (nie "Znajdujesz sie")  [DZIALA tez z prefixami/timestampami]
--  - Po znalezieniu: automatycznie send("ocen ziolo")
--  - OCENA przechwytywana TYLKO jeśli była poprzedzona "Znajdujesz ..." w oknie czasowym
--    (chroni przed łapaniem ocen nie-ziół)
--  - Przechwytywanie OCENY: dynamiczne tempRegexTrigger tylko na czas oceny
-- =========================

Herb = Herb or {}

-- --- konfiguracja on/off ---
Herb.enabled = (Herb.enabled == nil) and true or Herb.enabled

-- okno czasowe: ile ms po "Znajdujesz ..." uznajemy, że następna ocena dotyczy tego zioła
Herb.assessWindowMs = Herb.assessWindowMs or 12000

-- AUTO: po znalezieniu wyslij komende oceny
Herb.autoAssess = Herb.autoAssess or {
  enabled = true,
  command = "ocen ziolo",
  delay = 0.12, -- mały delay żeby serwer nie zjadł
  busyUntilMs = 0,
}

Herb.db = Herb.db or {}
Herb.saveFile = Herb.saveFile or (getMudletHomeDir() .. "/zielnik_db.json")
Herb.lastList = Herb.lastList or {}

Herb.capture = Herb.capture or { active=false, foundName=nil, lines={}, trigIDs={}, watchdog=nil }
Herb._triggers = Herb._triggers or {}
Herb._didSanitize = Herb._didSanitize or false

-- tu trzymamy "ostatnio znalezione zioło" do powiązania z oceną
Herb.pending = Herb.pending or { foundName=nil, ts=0 }

-- ---------- utils ----------
local function trim(s)
  s = s or ""
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripAngleTags(s)
  s = s or ""
  return (s:gsub("<[^>]+>", ""))
end

local function nowMs()
  if type(getEpoch) == "function" then
    local ok, v = pcall(getEpoch)
    if ok and tonumber(v) then return tonumber(v) end
  end
  return os.time() * 1000
end

local function simpleHash(s)
  local h = 5381
  for i = 1, #s do
    h = (h * 33 + s:byte(i)) % 2147483647
  end
  return tostring(h)
end

local function fileExists(path)
  local f = io.open(path, "r")
  if f then f:close(); return true end
  return false
end

local function makeKey(foundName, trueName)
  foundName = trim(stripAngleTags(foundName))
  trueName  = trim(stripAngleTags(trueName))
  if foundName == "" then foundName = "NIEZNANE" end
  if trueName == "" then trueName = "???" end
  return foundName .. " - " .. trueName
end

local function splitKey(key)
  key = trim(stripAngleTags(key or ""))
  local a, b = key:match("^(.-)%s%-%s(.-)$")
  if not a then return nil, nil end
  return trim(a), trim(b)
end

-- tylko część opisowa (bez wagi/ceny/czasu)
local function cutToDescription(fullText)
  fullText = fullText or ""
  local out = {}
  for ln in (fullText .. "\n"):gmatch("(.-)\n") do
    if ln:match("^Oceniasz,%s*ze") then break end
    table.insert(out, ln)
  end
  return table.concat(out, "\n")
end

-- dopasowanie do szerokości (plain)
local function fitPlain(s, width)
  s = trim(stripAngleTags(s or ""))
  if #s > width then
    if width <= 3 then return s:sub(1, width) end
    return s:sub(1, width-3) .. "..."
  end
  return s .. string.rep(" ", width - #s)
end

-- ---------- TAGI (auto) ----------
local function extractTags(text)
  local t = (text or ""):lower()
  local tags = {}
  local function add(x) tags[x] = true end

  if t:find("lecz") or t:find("uzdraw") or t:find("rana") or t:find("zasklepia") then add("LECZENIE") end
  if t:find("truj") or t:find("zatruc") or t:find("toks") then add("TRUCIZNA") end
  if t:find("alchem") or t:find("skladnik") or t:find("mikstur") or t:find("warze") then add("ALCHEMIA") end
  if t:find("podnosi") or t:find("zwieksza") or t:find("zmniejsza") or t:find("regeneruje") then add("CECHY") end
  if t:find("regenerac") and t:find("zmeczen") then add("ZMECZENIE") end

  local out = {}
  for k,_ in pairs(tags) do table.insert(out, k) end
  table.sort(out)
  return out
end

-- ---------- NAME PARSING ----------
local function parseTrueName(fullText)
  local text = cutToDescription(fullText)

  local function cleanCandidate(s)
    if not s then return nil end
    s = s:gsub("%s+$", "")
    s = s:match("^%s*(.-)%s*[,%.]") or s
    s = trim(s)
    if s == "" then return nil end
    return s
  end

  do
    local line = text:match("Jest to ([^\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand:gsub("^%l", string.upper) end
    end
  end

  do
    local line = text:match("rozpoznajesz,%s*ze to%s+([^\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand end
    end
  end

  do
    local cand2 = text:match("%s%-%s([^%.%\n]+)%.")
    if cand2 then
      cand2 = trim(cand2)
      if #cand2 >= 3 then return cand2:gsub("^%l", string.upper) end
    end
  end

  return nil
end

-- ---------- persistence ----------
local yajl = yajl or require("yajl")

function Herb.save()
  local ok, err = pcall(function()
    local f = io.open(Herb.saveFile, "w")
    if not f then return end
    f:write(yajl.to_string(Herb.db))
    f:close()
  end)
  if not ok then cecho("\n<red>[ZIELNIK] Save error: " .. tostring(err) .. "\n") end
end

function Herb._sanitizeDbOnce()
  if Herb._didSanitize then return end
  Herb._didSanitize = true

  local changed = false
  local renames = {}

  for key, e in pairs(Herb.db or {}) do
    local cleanKey = trim(stripAngleTags(key))
    if cleanKey ~= key then renames[key] = cleanKey end

    if e then
      local oldF, oldT, oldE = e.foundName, e.trueName, e.effects
      e.foundName = trim(stripAngleTags(e.foundName or ""))
      e.trueName  = trim(stripAngleTags(e.trueName or ""))
      e.effects   = trim(stripAngleTags(e.effects or ""))
      if e.foundName ~= (oldF or "") or e.trueName ~= (oldT or "") or e.effects ~= (oldE or "") then
        changed = true
      end
    end
  end

  for oldK, newK in pairs(renames) do
    if Herb.db[oldK] and not Herb.db[newK] then
      Herb.db[newK] = Herb.db[oldK]
      Herb.db[oldK] = nil
      Herb.db[newK].key = newK
      changed = true
    end
  end

  if changed then Herb.save() end
end

function Herb.load()
  if not fileExists(Herb.saveFile) then return end
  local ok, err = pcall(function()
    local f = io.open(Herb.saveFile, "r")
    if not f then return end
    local content = f:read("*a") or ""
    f:close()
    if content ~= "" then
      local data = yajl.to_value(content)
      if type(data) == "table" then Herb.db = data end
    end
  end)
  if not ok then cecho("\n<red>[ZIELNIK] Load error: " .. tostring(err) .. "\n") end
  Herb._sanitizeDbOnce()
end

-- ---------- resolver ----------
local function listKeys()
  local keys = {}
  for k,_ in pairs(Herb.db) do table.insert(keys, k) end
  table.sort(keys)
  return keys
end

local function resolveKey(idOrKey)
  local s = trim(stripAngleTags(idOrKey or ""))
  if s == "" then return nil, "pusty argument" end

  local n = tonumber(s)
  if n and Herb.lastList and Herb.lastList[n] then
    return Herb.lastList[n]
  end

  if Herb.db[s] then return s end

  local low = s:lower()
  local hit, count = nil, 0
  for k,_ in pairs(Herb.db) do
    if k:lower():find(low, 1, true) then
      hit = k; count = count + 1
      if count > 1 then break end
    end
  end
  if count == 1 then return hit end
  return nil, "nie znaleziono wpisu (podaj ID z /zielnik albo pelny klucz)"
end

-- ---------- helper: lookup true name by foundName ----------
function Herb.lookupTrueName(foundName)
  foundName = trim(stripAngleTags(foundName))
  if foundName == "" then return nil end
  local prefix = foundName:lower() .. " - "
  for k,e in pairs(Herb.db) do
    if k:lower():sub(1, #prefix) == prefix then
      local tn = e and e.trueName or select(2, splitKey(k))
      tn = trim(stripAngleTags(tn or ""))
      if tn ~= "" then return tn end
    end
  end
  return nil
end

local function msgNewOrUpdated(key, alreadyKnownName)
  if alreadyKnownName then
    cecho("\n<DarkGreen>[ZIELNIK] Zaktualizowano: " .. stripAngleTags(key) .. "\n")
  else
    cecho("\n<green>[ZIELNIK] Dodano/zmieniono: " .. stripAngleTags(key) .. "\n")
  end
end

-- ---------- main upsert ----------
function Herb.upsert(foundName, fullText)
  if not Herb.enabled then return end
  foundName = trim(stripAngleTags(foundName))
  fullText  = trim(fullText)
  if foundName == "" or fullText == "" then return end

  local parsedName = trim(stripAngleTags(parseTrueName(fullText) or ""))
  local autoTags = extractTags(fullText)

  local existingKey = nil
  do
    local prefix = foundName:lower() .. " - "
    for k,_ in pairs(Herb.db) do
      if k:lower():sub(1, #prefix) == prefix then
        existingKey = k
        break
      end
    end
  end

  local key = existingKey or makeKey(foundName, (parsedName ~= "" and parsedName or "???"))
  local e = Herb.db[key]
  local hadKnownNameBefore = false

  if not e then
    e = {
      key = key,
      foundName = foundName,
      trueName = (parsedName ~= "" and parsedName or "???"),
      effects = "BRAK",
      note = "",
      firstSeen = os.time(),
      lastSeen = os.time(),
      seenCount = 0,
      versions = {},
      current = nil,
    }
    Herb.db[key] = e
  else
    if e.trueName and e.trueName ~= "???" then hadKnownNameBefore = true end
  end

  e.seenCount = (e.seenCount or 0) + 1
  e.lastSeen = os.time()
  e.foundName = foundName

  if (not e.trueName or e.trueName == "???") and parsedName ~= "" then
    e.trueName = parsedName
    local newKey = makeKey(foundName, parsedName)
    if newKey ~= key then
      Herb.db[newKey] = e
      Herb.db[key] = nil
      e.key = newKey
      key = newKey
    end
  end

  if (not e.effects or e.effects == "BRAK") and autoTags and #autoTags > 0 then
    e.effects = table.concat(autoTags, ", ")
  end

  local stableText = cutToDescription(fullText)
  local h = simpleHash(stableText)

  e.versions = e.versions or {}
  if (not e.current) or (e.current.hash ~= h) then
    table.insert(e.versions, { ts=os.time(), hash=h, text=fullText, tags=autoTags })
    e.current = e.versions[#e.versions]
    Herb.save()
    msgNewOrUpdated(key, hadKnownNameBefore)
  end
end

-- ---------- capture (dynamic triggers) ----------
local function killCaptureTemps()
  for _,id in ipairs(Herb.capture.trigIDs or {}) do pcall(killTrigger, id) end
  Herb.capture.trigIDs = {}
  if Herb.capture.watchdog then
    pcall(killTimer, Herb.capture.watchdog)
    Herb.capture.watchdog = nil
  end
end

local function resetWatchdog()
  local seconds = 8
  if Herb.capture.watchdog then
    pcall(killTimer, Herb.capture.watchdog)
    Herb.capture.watchdog = nil
  end
  Herb.capture.watchdog = tempTimer(seconds, function()
    if Herb.capture.active then Herb.captureFinish() end
  end)
end

function Herb.captureAbort()
  Herb.capture.active = false
  Herb.capture.foundName = nil
  Herb.capture.lines = {}
  killCaptureTemps()
end

function Herb.captureStart(foundName)
  if not Herb.enabled then return end
  if Herb.capture.active then Herb.captureAbort() end

  Herb.capture.active = true
  Herb.capture.foundName = trim(stripAngleTags(foundName or ""))
  Herb.capture.lines = {}
  killCaptureTemps()
  resetWatchdog()

  local tAny = tempRegexTrigger("^(.*)$", function()
    if not Herb.capture.active then return end
    local ln = matches[1] or line or ""
    if ln:match("^Wiesz jak rozpoznac,") or ln:match("^Nie wiesz jak rozpoznac,") then return end
    table.insert(Herb.capture.lines, ln)
    resetWatchdog()
  end)
  table.insert(Herb.capture.trigIDs, tAny)

  local tStop1 = tempRegexTrigger("^Wiesz jak rozpoznac,.*$", function()
    if not Herb.capture.active then return end
    table.insert(Herb.capture.lines, matches[0] or line or "")
    Herb.captureFinish()
  end)
  table.insert(Herb.capture.trigIDs, tStop1)

  local tStop2 = tempRegexTrigger("^Nie wiesz jak rozpoznac,.*$", function()
    if not Herb.capture.active then return end
    table.insert(Herb.capture.lines, matches[0] or line or "")
    Herb.captureFinish()
  end)
  table.insert(Herb.capture.trigIDs, tStop2)
end

function Herb.captureAdd(ln)
  if Herb.capture.active then
    table.insert(Herb.capture.lines, ln)
    resetWatchdog()
  end
end

function Herb.captureFinish()
  if not Herb.capture.active then return end
  Herb.capture.active = false

  local found = Herb.capture.foundName
  local text  = table.concat(Herb.capture.lines, "\n")

  Herb.capture.foundName = nil
  Herb.capture.lines = {}
  killCaptureTemps()

  Herb.upsert(found, text)
end

-- ---------- wrap + box ----------
local function wrapTextLine(line, maxWidth)
  line = line or ""
  maxWidth = math.max(10, maxWidth or 70)
  if trim(line) == "" then return {""} end
  local out, cur = {}, ""
  for w in line:gmatch("%S+") do
    if cur == "" then cur = w
    elseif #cur + 1 + #w <= maxWidth then cur = cur .. " " .. w
    else table.insert(out, cur); cur = w end
  end
  if cur ~= "" then table.insert(out, cur) end
  return out
end

local function wrapLines(lines, maxWidth)
  local out = {}
  for _,ln in ipairs(lines or {}) do
    local w = wrapTextLine(ln, maxWidth)
    for _,x in ipairs(w) do table.insert(out, x) end
  end
  return out
end

local function box(title, lines)
  local width = 92
  local inner = width - 4
  lines = wrapLines(lines or {}, inner)

  local function pad(s)
    s = s or ""
    if #s > inner then s = s:sub(1, inner) end
    return s .. string.rep(" ", inner - #s)
  end

  cecho("\n<cyan>+" .. string.rep("-", width-2) .. "+\n")
  cecho("<cyan>| " .. pad(title) .. " |\n")
  cecho("<cyan>+" .. string.rep("-", width-2) .. "+\n")
  for _,ln in ipairs(lines) do
    cecho("<cyan>| " .. pad(ln) .. " |\n")
  end
  cecho("<cyan>+" .. string.rep("-", width-2) .. "+\n")
end

-- ---------- UI ----------
function Herb.showList(keys)
  keys = keys or listKeys()
  Herb.lastList = keys

  local header = {
    "Stan: " .. (Herb.enabled and "ON" or "OFF"),
    "Liczba wpisow: " .. tostring(#keys),
    "AUTO ocena: " .. (Herb.autoAssess.enabled and ("ON (" .. tostring(Herb.autoAssess.command) .. ")") or "OFF"),
    "Uzycie (ID lub klucz):",
    "/zielnik on | off | status",
    "/zielnik pokaz <id|klucz>",
    "/zielnik usun <id|klucz>",
    "/zielnik zmien <id|klucz> -> <nowy_rozpoznany>",
    "/zielnik klucz <id|klucz> -> <nowy_klucz>",
    "/zielnik notka <id|klucz> = <tekst>",
    "/zielnik notkausun <id|klucz>",
    "/zielnik efekt <id|klucz> = <tekst>",
    "/zielnik efektusun <id|klucz>",
    "/zielnik szukaj <fraza>",
  }
  box("ZIELNIK", header)

  local inner = 90
  local w_id, w_found, w_true, w_eff = 4, 44, 24, 14

  local CYAN  = "<0,220,220>"
  local ID    = "<200,200,200>"
  local FOUND = "<190,255,120>"
  local TRUE  = "<90,210,90>"
  local EFF   = "<40,160,40>"
  local SEEN  = "<120,200,120>"

  decho(CYAN .. "\n+------------------------------------------------------------------------------------------+\n")
  local maxShow = math.min(#keys, 70)
  for i=1, maxShow do
    local k = keys[i]
    local e = Herb.db[k]

    local foundName = stripAngleTags(select(1, splitKey(k)) or k)
    local trueName  = stripAngleTags((e and e.trueName) or select(2, splitKey(k)) or "???")
    local eff       = stripAngleTags((e and e.effects) or "BRAK")
    if eff == "" then eff = "BRAK" end
    local seen      = (e and e.seenCount) and string.format("{seen:%d}", e.seenCount) or ""

    local idPart    = fitPlain(string.format("%2d) ", i), w_id)
    local foundPart = fitPlain(foundName .. " -", w_found)
    local truePart  = fitPlain(trueName, w_true)
    local effPart   = fitPlain("[" .. eff .. "]", w_eff)

    local plain = idPart .. foundPart .. " " .. truePart .. " " .. effPart .. " " .. seen
    if #plain > inner then
      seen = ""
      plain = idPart .. foundPart .. " " .. truePart .. " " .. effPart
    end
    local pad = ""
    if #plain < inner then pad = string.rep(" ", inner - #plain) end

    decho(CYAN .. "| "
      .. ID .. idPart
      .. FOUND .. foundPart .. " "
      .. TRUE .. truePart .. " "
      .. EFF .. effPart .. " "
      .. SEEN .. seen
      .. CYAN .. pad .. " |\n")
  end
  decho(CYAN .. "+------------------------------------------------------------------------------------------+\n")
end

function Herb.showEntry(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then box("ZIELNIK", {"Blad: " .. tostring(err)}); return end
  local e = Herb.db[key]
  if not e then box("ZIELNIK", {"Brak wpisu: " .. key}); return end

  local id = "-"
  for i,k in ipairs(Herb.lastList or {}) do if k == key then id = tostring(i); break end end

  local lines = {
    "Stan: " .. (Herb.enabled and "ON" or "OFF"),
    "AUTO ocena: " .. (Herb.autoAssess.enabled and ("ON (" .. tostring(Herb.autoAssess.command) .. ")") or "OFF"),
    "ID (z ostatniej listy): " .. id,
    "Znalezione jako: " .. stripAngleTags(e.foundName or ""),
    "Rozpoznane jako: " .. stripAngleTags(e.trueName or "???"),
    "Efekty: " .. stripAngleTags(e.effects or "BRAK"),
    "Wystapienia: " .. tostring(e.seenCount or 0),
    "",
  }

  if e.note and e.note ~= "" then table.insert(lines, "Notka: " .. stripAngleTags(e.note)) table.insert(lines, "") end

  if e.current and e.current.text then
    for ln in (e.current.text .. "\n"):gmatch("(.-)\n") do
      table.insert(lines, ln)
      if #lines > 900 then table.insert(lines, "... (limit 900 linii)"); break end
    end
  else
    table.insert(lines, "(brak zapisanego opisu)")
  end

  box("ZIELNIK • " .. stripAngleTags(key), lines)
end

function Herb.search(q)
  q = trim(stripAngleTags(q or "")):lower()
  local keys = listKeys()
  local hits = {}
  for _,k in ipairs(keys) do
    if k:lower():find(q, 1, true) then table.insert(hits, k) end
  end
  Herb.showList(hits)
end

-- ---------- edit ops ----------
function Herb.deleteKey(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  Herb.db[key] = nil
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Usunieto: " .. stripAngleTags(key) .. "\n")
end

function Herb.renameKey(oldIdOrKey, newKey)
  local oldKey, err = resolveKey(oldIdOrKey)
  if not oldKey then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end

  newKey = trim(stripAngleTags(newKey))
  if newKey == "" then cecho("\n<red>[ZIELNIK] Nowy klucz pusty.\n"); return end
  if oldKey == newKey then cecho("\n<yellow>[ZIELNIK] Klucz bez zmian.\n"); return end

  if Herb.db[newKey] then
    cecho("\n<red>[ZIELNIK] Taki klucz juz istnieje.\n")
    return
  end

  Herb.db[newKey] = Herb.db[oldKey]
  Herb.db[oldKey] = nil
  Herb.db[newKey].key = newKey

  local f, r = splitKey(newKey)
  Herb.db[newKey].foundName = stripAngleTags(f or Herb.db[newKey].foundName)
  Herb.db[newKey].trueName  = stripAngleTags(r or Herb.db[newKey].trueName)

  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Zmieniono klucz:\n  " .. stripAngleTags(oldKey) .. "\n  -> " .. newKey .. "\n")
end

function Herb.renameRecognized(oldIdOrKey, newRecognized)
  local oldKey, err = resolveKey(oldIdOrKey)
  if not oldKey then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  newRecognized = trim(stripAngleTags(newRecognized))
  local found, _ = splitKey(oldKey)
  if not found then cecho("\n<red>[ZIELNIK] Zly format klucza.\n"); return end
  Herb.renameKey(oldKey, makeKey(found, newRecognized))
end

function Herb.setNote(idOrKey, note)
  local key, err = resolveKey(idOrKey)
  if not key then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  Herb.db[key].note = trim(stripAngleTags(note))
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Notka ustawiona: " .. stripAngleTags(key) .. "\n")
end

function Herb.clearNote(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  Herb.db[key].note = ""
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Notka usunieta: " .. stripAngleTags(key) .. "\n")
end

function Herb.setEffects(idOrKey, eff)
  local key, err = resolveKey(idOrKey)
  if not key then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  eff = trim(stripAngleTags(eff))
  Herb.db[key].effects = (eff ~= "" and eff or "BRAK")
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Efekty ustawione: " .. stripAngleTags(key) .. " = " .. Herb.db[key].effects .. "\n")
end

function Herb.clearEffects(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n"); return end
  Herb.db[key].effects = "BRAK"
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Efekty wyczyszczone: " .. stripAngleTags(key) .. "\n")
end

-- ---------- AUTO OCENA ----------
function Herb.autoAssessNext(foundName)
  if not Herb.enabled then return end
  if not Herb.autoAssess or not Herb.autoAssess.enabled then return end

  local now = nowMs()
  if now < (Herb.autoAssess.busyUntilMs or 0) then return end
  Herb.autoAssess.busyUntilMs = now + 250 -- antyspam

  local cmd = Herb.autoAssess.command or "ocen ziolo"
  local delay = tonumber(Herb.autoAssess.delay) or 0

  tempTimer(delay, function()
    if not Herb.enabled then return end
    -- INFO (RGB -> decho)
    decho(string.format("<180,220,180>[ZIELNIK] AUTO: wysylam '%s' dla: <200,255,200>%s<reset>\n",
      tostring(cmd), stripAngleTags(foundName or "")))
    send(cmd)
  end)
end

-- ---------- dispatcher ----------
function Herb.cmd(raw)
  raw = trim(raw or "")
  local low = raw:lower()

  if low == "on" then Herb.enable(); return end
  if low == "off" then Herb.disable(); return end
  if low == "status" then
    cecho("\n<cyan>[ZIELNIK] Stan: " .. (Herb.enabled and "ON" or "OFF") .. "\n")
    cecho("<cyan>[ZIELNIK] AUTO ocena: " .. (Herb.autoAssess.enabled and ("ON (" .. tostring(Herb.autoAssess.command) .. ")") or "OFF") .. "\n")
    return
  end

  if raw == "" then Herb.showList(); return end
  if low:match("^szukaj%s+") then Herb.search(raw:sub(7)); return end
  if low:match("^pokaz%s+") then Herb.showEntry(raw:sub(7)); return end
  if low:match("^usun%s+") then Herb.deleteKey(raw:sub(6)); return end

  if low:match("^zmien%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*%-%>%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik zmien <id|klucz> -> <nowy_rozpoznany>\n"); return
    end
    Herb.renameRecognized(a, b); return
  end

  if low:match("^klucz%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*%-%>%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik klucz <id|klucz> -> <nowy_klucz>\n"); return
    end
    Herb.renameKey(a, b); return
  end

  if low:match("^notkausun%s+") then Herb.clearNote(raw:sub(11)); return end
  if low:match("^notka%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*=%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik notka <id|klucz> = <tekst>\n"); return
    end
    Herb.setNote(a, b); return
  end

  if low:match("^efektusun%s+") then Herb.clearEffects(raw:sub(11)); return end
  if low:match("^efekt%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*=%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik efekt <id|klucz> = <tekst>\n"); return
    end
    Herb.setEffects(a, b); return
  end

  Herb.showEntry(raw)
end

-- ---------- triggers control ----------
local function killOldTriggers()
  for _,id in ipairs(Herb._triggers or {}) do pcall(killTrigger, id) end
  Herb._triggers = {}
end

local function installTriggers()
  killOldTriggers()
  if not Herb.enabled then return end

  -- 1) Znajdujesz <cos>. (nie "Znajdujesz sie")
  -- UWAGA: łapie też linie z prefixami (np. timestamp), dlatego nie zaczynamy od ^
  local tFound = tempRegexTrigger(".*\\bZnajdujesz (?!sie\\b)(.+)\\.$", function()
    if not Herb.enabled then return end
    local found = trim(matches[2] or "")
    if found == "" then return end

    Herb.pending.foundName = found
    Herb.pending.ts = nowMs()

    local tn = Herb.lookupTrueName(found) or "???"
    decho("<140,220,140>\n[ZIELNIK] Znalazles: <200,255,200>"
      .. stripAngleTags(found)
      .. "<140,220,140> (<90,210,90>"
      .. stripAngleTags(tn)
      .. "<140,220,140>)\n")

    -- AUTO: odpal ocenę
    Herb.autoAssessNext(found)
  end)
  table.insert(Herb._triggers, tFound)

  -- 2) Start oceny: uruchom capture TYLKO jeśli jest pending z "Znajdujesz ..."
  -- UWAGA: łapie też linie z prefixami
  local tAssessStart = tempRegexTrigger(".*\\bStarannie oceniasz (.+)\\.$", function()
    if not Herb.enabled then return end

    local now = nowMs()
    local pendingName = Herb.pending.foundName
    local age = now - (Herb.pending.ts or 0)

    if not pendingName or pendingName == "" or age > (Herb.assessWindowMs or 12000) then
      return
    end

    Herb.pending.foundName = nil
    Herb.pending.ts = 0

    Herb.captureStart(pendingName)
    Herb.captureAdd(matches[0] or "")
  end)
  table.insert(Herb._triggers, tAssessStart)
end

function Herb.enable()
  if Herb.enabled then
    cecho("\n<cyan>[ZIELNIK] Juz ON.\n")
    return
  end
  Herb.enabled = true
  Herb.pending.foundName, Herb.pending.ts = nil, 0
  Herb.captureAbort()
  installTriggers()
  cecho("\n<green>[ZIELNIK] ON\n")
end

function Herb.disable()
  if not Herb.enabled then
    cecho("\n<cyan>[ZIELNIK] Juz OFF.\n")
    return
  end
  Herb.enabled = false
  Herb.pending.foundName, Herb.pending.ts = nil, 0
  Herb.captureAbort()
  killOldTriggers()
  cecho("\n<yellow>[ZIELNIK] OFF (triggery wylaczone)\n")
end

-- ---------- init ----------
Herb.load()

if Herb.alias then pcall(killAlias, Herb.alias) end
Herb.alias = tempAlias("^/zielnik(.*)$", function() Herb.cmd(matches[2] or "") end)

installTriggers()

cecho("\n<green>[ZIELNIK] v2.7a zaladowany. /zielnik (on/off/status)\n")
  end,
}


end
