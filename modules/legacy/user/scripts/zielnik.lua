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
  path = "/2026-02-21#20-32-00/Zielnik",
  name = "Zielnik",
  active = false,
  code = function()
-- =========================
--  ZIELNIK (Warlock) v2.2
--  - /zielnik pokaz pokazuje PELNY opis + wrap
--  - nie spamuje "Zaktualizowano" przez wage/cene/czas (hash tylko z opisu)
--  - NIE nadpisuje nazwy/efektow jesli juz znane
--  - edycja:
--      /zielnik notka <id|klucz> = <tekst>
--      /zielnik notkausun <id|klucz>
--      /zielnik efekt <id|klucz> = <tekst>
--      /zielnik efektusun <id|klucz>
--      /zielnik zmien <id|klucz> -> <nowy_rozpoznany>
--      /zielnik klucz <id|klucz> -> <nowy_klucz>
--      /zielnik usun <id|klucz>
--      /zielnik szukaj <fraza>
--  - KOLORY listy:
--      opis (foundName + " - "): cieplejszy zielony
--      nazwa wlasna (trueName): ciemniejsza zielen
--      efekt: jeszcze ciemniejsza
-- =========================

Herb = Herb or {}
Herb.db = Herb.db or {}
Herb.capture = Herb.capture or { active=false, foundName=nil, lines={} }
Herb.saveFile = Herb.saveFile or (getMudletHomeDir() .. "/zielnik_db.json")
Herb.lastList = Herb.lastList or {}

-- ---------- utils ----------
local function trim(s)
  s = s or ""
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function simpleHash(s)
  local h = 5381
  for i = 1, #s do
    h = (h * 33 + s:byte(i)) % 2147483647
  end
  return tostring(h)
end

local function now() return os.time() end

local function fileExists(path)
  local f = io.open(path, "r")
  if f then f:close(); return true end
  return false
end

local function makeKey(foundName, trueName)
  foundName = trim(foundName)
  trueName  = trim(trueName)
  if foundName == "" then foundName = "NIEZNANE" end
  if trueName == "" then trueName = "???" end
  return foundName .. " - " .. trueName
end

local function splitKey(key)
  key = trim(key or "")
  local a, b = key:match("^(.-)%s%-%s(.-)$")
  if not a then return nil, nil end
  return trim(a), trim(b)
end

-- Wytnie tylko część opisową (bez wagi/ceny/czasu)
local function cutToDescription(fullText)
  fullText = fullText or ""
  local desc = {}
  for ln in (fullText .. "\n"):gmatch("(.-)\n") do
    if ln:match("^Oceniasz,%s*ze") then break end
    table.insert(desc, ln)
  end
  return table.concat(desc, "\n")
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
  if t:find("regenerac") and t:find("zmeczen") then add("ZMEcZENIE") end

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

  -- "Jest to <nazwa>,"
  do
    local line = text:match("Jest to ([^\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand:gsub("^%l", string.upper) end
    end
  end

  -- "rozpoznajesz, ze to <nazwa>."
  do
    local line = text:match("rozpoznajesz,%s*ze to%s+([^\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand end
    end
  end

  -- "rozpoznajesz, że to <nazwa>."
  do
    local line = text:match("rozpoznajesz,%s*że to%s+([^\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand end
    end
  end

  -- " ... - maline."
  do
    local cand2 = text:match("%s%-%s([^%.%\n]+)%.")
    if cand2 then
      cand2 = trim(cand2)
      if #cand2 >= 3 then return cand2:gsub("^%l", string.upper) end
    end
  end

  return nil
end

-- ---------- persistence (JSON) ----------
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
end

-- ---------- merge helper ----------
local function mergeEntries(fromKey, toKey)
  if fromKey == toKey then return end
  local from = Herb.db[fromKey]
  if not from then return end

  local to = Herb.db[toKey]
  if not to then
    Herb.db[toKey] = from
    Herb.db[fromKey] = nil
    Herb.db[toKey].key = toKey
    return
  end

  to.versions = to.versions or {}
  local seen = {}
  for _,v in ipairs(to.versions) do if v.hash then seen[v.hash] = true end end

  if from.versions then
    for _,v in ipairs(from.versions) do
      if v.hash and not seen[v.hash] then
        table.insert(to.versions, v)
        seen[v.hash] = true
      end
    end
  end

  table.sort(to.versions, function(a,b) return (a.ts or 0) < (b.ts or 0) end)
  to.current = to.versions[#to.versions]

  to.firstSeen = math.min(to.firstSeen or now(), from.firstSeen or now())
  to.lastSeen  = math.max(to.lastSeen  or now(), from.lastSeen  or now())
  to.seenCount = (to.seenCount or 0) + (from.seenCount or 0)

  if (not to.trueName or to.trueName == "???") and from.trueName and from.trueName ~= "???" then
    to.trueName = from.trueName
  end
  if (not to.effects or to.effects == "BRAK") and from.effects and from.effects ~= "BRAK" then
    to.effects = from.effects
  end
  if (not to.note or to.note == "") and from.note and from.note ~= "" then
    to.note = from.note
  end

  Herb.db[fromKey] = nil
end

-- ---------- list + resolver ----------
local function listKeys()
  local keys = {}
  for k,_ in pairs(Herb.db) do table.insert(keys, k) end
  table.sort(keys)
  return keys
end

local function resolveKey(idOrKey)
  local s = trim(idOrKey or "")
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
      hit = k
      count = count + 1
      if count > 1 then break end
    end
  end
  if count == 1 then return hit end

  return nil, "nie znaleziono wpisu (podaj ID z /zielnik albo pelny klucz)"
end

-- ---------- WRAP (dla /zielnik pokaz) ----------
local function wrapTextLine(line, maxWidth)
  line = line or ""
  maxWidth = math.max(10, maxWidth or 70)
  if trim(line) == "" then return {""} end

  local out, current = {}, ""
  for word in line:gmatch("%S+") do
    if current == "" then
      current = word
    elseif #current + 1 + #word <= maxWidth then
      current = current .. " " .. word
    else
      table.insert(out, current)
      current = word
    end
  end
  if current ~= "" then table.insert(out, current) end
  return out
end

local function wrapLines(lines, maxWidth)
  local out = {}
  for _,ln in ipairs(lines or {}) do
    local wrapped = wrapTextLine(ln, maxWidth)
    for _,w in ipairs(wrapped) do table.insert(out, w) end
  end
  return out
end

-- ---------- ASCII BOX (cyan) ----------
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

local function tagStrForEntry(e)
  if not e then return "BRAK" end
  if e.effects and e.effects ~= "BRAK" then return e.effects end
  if e.current and e.current.tags and #e.current.tags > 0 then return table.concat(e.current.tags, ", ") end
  return "BRAK"
end

-- komunikat tylko (nie zmieniamy wygladu listy)
local function msgNewOrUpdated(key, alreadyKnownName)
  if alreadyKnownName then
    cecho("\n<DarkGreen>[ZIELNIK] Zaktualizowano: " .. key .. "\n")
  else
    cecho("\n<green>[ZIELNIK] Dodano/zmieniono: " .. key .. "\n")
  end
end

-- ---------- main upsert (hash stabilny) ----------
function Herb.upsert(foundName, fullText)
  foundName = trim(foundName)
  fullText  = trim(fullText)
  if foundName == "" or fullText == "" then return end

  local parsedName = parseTrueName(fullText)
  local autoTags = extractTags(fullText)

  -- jeśli istnieje już wpis dla foundName, nie twórz nowego klucza
  local existingKeyWithFound = nil
  do
    local prefix = foundName:lower() .. " - "
    for k,_ in pairs(Herb.db) do
      if k:lower():sub(1, #prefix) == prefix then
        existingKeyWithFound = k
        break
      end
    end
  end

  local key = existingKeyWithFound or makeKey(foundName, parsedName or "???")

  local e = Herb.db[key]
  local hadKnownNameBefore = false

  if not e then
    e = {
      key = key,
      foundName = foundName,
      trueName = parsedName or "???",
      effects = "BRAK",
      note = "",
      firstSeen = now(),
      lastSeen = now(),
      seenCount = 0,
      versions = {},
      current = nil,
    }
    Herb.db[key] = e
  else
    if e.trueName and e.trueName ~= "???" then hadKnownNameBefore = true end
  end

  e.seenCount = (e.seenCount or 0) + 1
  e.lastSeen = now()
  e.foundName = foundName

  -- NIE nadpisuj nazwy, tylko uzupełnij jeśli brak
  if (not e.trueName or e.trueName == "???") and parsedName and parsedName ~= "" then
    e.trueName = parsedName

    local found, currentTrue = splitKey(key)
    if found and currentTrue == "???" then
      local newKey = makeKey(found, e.trueName)
      if newKey ~= key then
        if Herb.db[newKey] then
          mergeEntries(key, newKey)
          key = newKey
          e = Herb.db[key]
        else
          Herb.db[newKey] = Herb.db[key]
          Herb.db[key] = nil
          key = newKey
          e = Herb.db[key]
          e.key = key
        end
      end
    end
  end

  -- NIE nadpisuj efektów, tylko uzupełnij jeśli BRAK
  if (not e.effects or e.effects == "BRAK") and autoTags and #autoTags > 0 then
    e.effects = table.concat(autoTags, ", ")
  end

  -- hash tylko z CZESCI OPISOWEJ (stabilny)
  local stableText = cutToDescription(fullText)
  local h = simpleHash(stableText)

  e.versions = e.versions or {}
  if (not e.current) or (e.current.hash ~= h) then
    table.insert(e.versions, { ts=now(), hash=h, text=fullText, tags=autoTags })
    e.current = e.versions[#e.versions]
    Herb.save()
    msgNewOrUpdated(key, hadKnownNameBefore)
  end
end

-- ---------- capture ----------
function Herb.captureStart(foundNameFromAssessLine)
  Herb.capture.active = true
  Herb.capture.foundName = trim(foundNameFromAssessLine or "")
  Herb.capture.lines = {}
end

function Herb.captureAdd(line)
  if Herb.capture.active then table.insert(Herb.capture.lines, line) end
end

function Herb.captureFinish()
  if not Herb.capture.active then return end
  Herb.capture.active = false
  local found = Herb.capture.foundName
  local text  = table.concat(Herb.capture.lines, "\n")
  Herb.capture.foundName = nil
  Herb.capture.lines = {}
  Herb.upsert(found, text)
end

-- ---------- UI ----------
-- LISTA: kolorowanie fragmentow w linijce
function Herb.showList(keys)
  keys = keys or listKeys()
  Herb.lastList = keys

  -- Ramka naglowka (tekstowo)
  local header = {}
  table.insert(header, "Liczba wpisow: " .. tostring(#keys))
  table.insert(header, "Uzycie (ID lub klucz):")
  table.insert(header, "/zielnik pokaz <id|klucz>")
  table.insert(header, "/zielnik usun <id|klucz>")
  table.insert(header, "/zielnik zmien <id|klucz> -> <nowy_rozpoznany>")
  table.insert(header, "/zielnik klucz <id|klucz> -> <nowy_klucz>")
  table.insert(header, "/zielnik notka <id|klucz> = <tekst>")
  table.insert(header, "/zielnik notkausun <id|klucz>")
  table.insert(header, "/zielnik efekt <id|klucz> = <tekst>")
  table.insert(header, "/zielnik efektusun <id|klucz>")
  table.insert(header, "/zielnik szukaj <fraza>")
  box("ZIELNIK", header)

  -- Teraz lista z kolorami
  cecho("<cyan>\n+------------------------------------------------------------------------------------------+\n")

  local maxShow = math.min(#keys, 70)
  for i = 1, maxShow do
    local k = keys[i]
    local e = Herb.db[k]

    local foundName, trueNameFromKey = splitKey(k)
    foundName = foundName or k
    local trueName = (e and e.trueName) or trueNameFromKey or "???"
    local eff = tagStrForEntry(e)
    local seenPart = ""
    if e and e.seenCount then seenPart = string.format(" {seen:%d}", e.seenCount) end

    local idPart = string.format("%3d) ", i)

    -- Budujemy plain do policzenia paddingu (90 znakow w srodku)
    local plain = idPart .. foundName .. " - " .. trueName .. "  [" .. (eff or "BRAK") .. "]" .. seenPart

    -- ewentualne skracanie (bezpieczne)
    if #plain > 90 then
      -- zdejmij seen
      if #seenPart > 0 then
        seenPart = ""
        plain = idPart .. foundName .. " - " .. trueName .. "  [" .. (eff or "BRAK") .. "]"
      end
      if #plain > 90 then
        local maxEff = math.max(4, 90 - (#(idPart .. foundName .. " - " .. trueName .. "  []")))
        if #(eff or "BRAK") > maxEff then
          eff = (eff or "BRAK"):sub(1, maxEff-3) .. "..."
        end
        plain = idPart .. foundName .. " - " .. trueName .. "  [" .. eff .. "]"
      end
      if #plain > 90 then
        local maxTrue = math.max(3, 90 - (#(idPart .. foundName .. " - " .. "  [" .. (eff or "BRAK") .. "]")))
        if #trueName > maxTrue then trueName = trueName:sub(1, maxTrue-3) .. "..." end
        plain = idPart .. foundName .. " - " .. trueName .. "  [" .. (eff or "BRAK") .. "]"
      end
      if #plain > 90 then
        local maxFound = math.max(3, 90 - (#(idPart .. "" .. " - " .. trueName .. "  [" .. (eff or "BRAK") .. "]")))
        if #foundName > maxFound then foundName = foundName:sub(1, maxFound-3) .. "..." end
        plain = idPart .. foundName .. " - " .. trueName .. "  [" .. (eff or "BRAK") .. "]"
      end
    end

    local pad = ""
    if #plain < 90 then pad = string.rep(" ", 90 - #plain) end

    -- Kolory:
    -- opis: cieplejszy zielony (GreenYellow)
    -- nazwa: ciemniejszy (Green)
    -- efekt: jeszcze ciemniejszy (DarkGreen)
    cecho("<cyan>| ")
    cecho("<LightGray>" .. idPart)
    cecho("<GreenYellow>" .. foundName .. " - ")
    cecho("<Green>" .. trueName)
    cecho("<DarkGreen>" .. "  [" .. (eff or "BRAK") .. "]" .. seenPart)
    cecho("<cyan>" .. pad .. " |\n")
  end

  if #keys > 70 then
    local msg = "... (pokazuje pierwsze 70)"
    local pad = ""
    if #msg < 90 then pad = string.rep(" ", 90 - #msg) end
    cecho("<cyan>| <LightGray>" .. msg .. "<cyan>" .. pad .. " |\n")
  end

  cecho("<cyan>+------------------------------------------------------------------------------------------+\n")
end

function Herb.showEntry(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then
    box("ZIELNIK", {"Blad: " .. tostring(err)})
    return
  end

  local e = Herb.db[key]
  if not e then
    box("ZIELNIK", {"Brak wpisu: " .. key})
    return
  end

  local id = "-"
  for i,k in ipairs(Herb.lastList or {}) do if k == key then id = tostring(i); break end end

  local lines = {}
  table.insert(lines, "ID (z ostatniej listy): " .. id)
  table.insert(lines, "Znalezione jako: " .. (e.foundName or ""))
  table.insert(lines, "Rozpoznane jako: " .. (e.trueName or "???"))
  table.insert(lines, "Efekty: " .. (e.effects or "BRAK"))
  table.insert(lines, "Wystapienia: " .. tostring(e.seenCount or 0))
  if e.note and e.note ~= "" then table.insert(lines, "Notka: " .. e.note) end
  table.insert(lines, "")

  if e.current and e.current.text then
    for ln in (e.current.text .. "\n"):gmatch("(.-)\n") do
      table.insert(lines, ln)
      if #lines > 900 then
        table.insert(lines, "... (osiagnieto limit wyswietlania 900 linii)")
        break
      end
    end
  else
    table.insert(lines, "(brak zapisanego opisu)")
  end

  box("ZIELNIK • " .. key, lines)
end

function Herb.search(q)
  q = trim(q):lower()
  local keys = listKeys()
  local hits = {}
  for _,k in ipairs(keys) do
    if k:lower():find(q, 1, true) then table.insert(hits, k) end
  end
  Herb.showList(hits)
end

function Herb.deleteKey(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  Herb.db[key] = nil
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Usunieto: " .. key .. "\n")
end

function Herb.renameKey(oldIdOrKey, newKey)
  local oldKey, err = resolveKey(oldIdOrKey)
  if not oldKey then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end

  newKey = trim(newKey)
  if newKey == "" then
    cecho("\n<red>[ZIELNIK] Nowy klucz jest pusty.\n")
    return
  end

  if oldKey == newKey then
    cecho("\n<yellow>[ZIELNIK] Klucz bez zmian.\n")
    return
  end

  if Herb.db[newKey] then
    mergeEntries(oldKey, newKey)
    Herb.db[newKey].key = newKey
    Herb.save()
    cecho("\n<yellow>[ZIELNIK] Scalono do: " .. newKey .. "\n")
    return
  end

  Herb.db[newKey] = Herb.db[oldKey]
  Herb.db[oldKey] = nil
  Herb.db[newKey].key = newKey

  local f, r = splitKey(newKey)
  Herb.db[newKey].foundName = f or Herb.db[newKey].foundName
  Herb.db[newKey].trueName  = r or Herb.db[newKey].trueName

  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Zmieniono klucz:\n  " .. oldKey .. "\n  -> " .. newKey .. "\n")
end

function Herb.renameRecognized(oldIdOrKey, newRecognized)
  local oldKey, err = resolveKey(oldIdOrKey)
  if not oldKey then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  newRecognized = trim(newRecognized)
  local found, _ = splitKey(oldKey)
  if not found then
    cecho("\n<red>[ZIELNIK] Zly format klucza.\n")
    return
  end
  local newKey = makeKey(found, newRecognized)
  Herb.renameKey(oldKey, newKey)
end

function Herb.setNote(idOrKey, note)
  local key, err = resolveKey(idOrKey)
  if not key then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  local e = Herb.db[key]
  if not e then return end
  e.note = trim(note)
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Zapisano notke dla: " .. key .. "\n")
end

function Herb.clearNote(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  local e = Herb.db[key]
  if not e then return end
  e.note = ""
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Usunieto notke dla: " .. key .. "\n")
end

function Herb.setEffects(idOrKey, eff)
  local key, err = resolveKey(idOrKey)
  if not key then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  local e = Herb.db[key]
  if not e then return end
  e.effects = trim(eff)
  if e.effects == "" then e.effects = "BRAK" end
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Ustawiono efekty dla: " .. key .. " = " .. e.effects .. "\n")
end

function Herb.clearEffects(idOrKey)
  local key, err = resolveKey(idOrKey)
  if not key then
    cecho("\n<red>[ZIELNIK] " .. tostring(err) .. "\n")
    return
  end
  local e = Herb.db[key]
  if not e then return end
  e.effects = "BRAK"
  Herb.save()
  cecho("\n<yellow>[ZIELNIK] Wyczyszczono efekty dla: " .. key .. "\n")
end

-- ---------- dispatcher ----------
function Herb.cmd(raw)
  raw = trim(raw or "")

  if raw == "" then Herb.showList(); return end
  if raw:lower():match("^szukaj%s+") then Herb.search(raw:sub(7)); return end
  if raw:lower():match("^pokaz%s+") then Herb.showEntry(raw:sub(7)); return end
  if raw:lower():match("^usun%s+") then Herb.deleteKey(raw:sub(6)); return end

  if raw:lower():match("^zmien%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*%-%>%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik zmien <id|klucz> -> <nowy_rozpoznany>\n"); return
    end
    Herb.renameRecognized(a, b); return
  end

  if raw:lower():match("^klucz%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*%-%>%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik klucz <id|klucz> -> <nowy_klucz>\n"); return
    end
    Herb.renameKey(a, b); return
  end

  if raw:lower():match("^notkausun%s+") then Herb.clearNote(raw:sub(11)); return end
  if raw:lower():match("^notka%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*=%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik notka <id|klucz> = <tekst>\n"); return
    end
    Herb.setNote(a, b); return
  end

  if raw:lower():match("^efektusun%s+") then Herb.clearEffects(raw:sub(11)); return end
  if raw:lower():match("^efekt%s+") then
    local rest = trim(raw:sub(7))
    local a, b = rest:match("^(.-)%s*=%s*(.-)$")
    if not a or not b then
      cecho("\n<red>[ZIELNIK] Uzycie: /zielnik efekt <id|klucz> = <tekst>\n"); return
    end
    Herb.setEffects(a, b); return
  end

  -- domyslnie: pokaz
  Herb.showEntry(raw)
end

-- init
Herb.load()
if Herb.alias then pcall(killAlias, Herb.alias) end
Herb.alias = tempAlias("^/zielnik(.*)$", function() Herb.cmd(matches[2] or "") end)

cecho("\n<green>[ZIELNIK] v2.2 zaladowany. /zielnik\n")
  end,
}


end
