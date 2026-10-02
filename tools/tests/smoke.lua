-- Test dymny: uruchamia caly zestaw w Lua 5.1 ze zaslepkami API Mudleta.
-- Sprawdza: liczbe rejestracji, poprawnosc argumentow temp*, brak duplikatow
-- po przeladowaniu oraz to, ze sprzatanie ubija dokladnie tyle, ile stworzono.

local BASE = arg[1] or "e:/programy/Warlock-scripts"

local reg = { triggers = {}, aliases = {}, keys = {}, handlers = {} }
local live = { triggers = {}, aliases = {}, keys = {}, handlers = {} }
local nextId = 0
local errors = {}
local unknownGlobals = {}

-- Kazdy zywy obiekt ma NAZWE. Temp-triggery/aliasy/klawisze z tempRegexTrigger,
-- tempAlias itd. Mudlet nazywa numerem ID (TLuaInterpreter.cpp:
-- pT->setName(QString::number(id))), a tempComplexRegexTrigger - pierwszym
-- argumentem. To wazne, bo killTrigger/killAlias/killKey szukaja PO NAZWIE
-- (TriggerUnit::killTrigger(const QString& name) -> mLookupTable), nie po ID.
local function newId(kind, info, name)
  nextId = nextId + 1
  name = name or tostring(nextId)
  reg[kind][#reg[kind] + 1] = { id = nextId, info = info, name = name }
  live[kind][tostring(nextId)] = { info = info, name = name, active = true, marked = false }
  return nextId
end

-- killTrigger w Mudlecie tylko OZNACZA obiekt (TriggerUnit::markCleanup);
-- fizycznie kasuje go doCleanup() po zakonczeniu biezacego przebiegu. Test
-- wola doCleanup po kazdym zaladowaniu - tak jak Mudlet po obsludze komendy.
local function doCleanup()
  for kind, objs in pairs(live) do
    for k, obj in pairs(objs) do
      if obj.marked then objs[k] = nil end
    end
  end
end

local function fail(msg)
  errors[#errors + 1] = msg
end

-- ---- zaslepki API Mudleta -------------------------------------------------

function cecho(s) io.write((s:gsub("<[%a%d_#]+>", ""))) end
function echo(s) io.write(s) end
function expandAlias(cmd) end
function send(cmd) end

local function checkCode(fnName, code)
  if type(code) ~= "function" and type(code) ~= "string" then
    fail(fnName .. ": kod nie jest funkcja ani stringiem (" .. type(code) .. ")")
  end
end

function tempRegexTrigger(p, code)
  if type(p) ~= "string" then fail("tempRegexTrigger: wzorzec nie jest stringiem") end
  checkCode("tempRegexTrigger", code)
  return newId("triggers", "regex " .. tostring(p))
end

function tempTrigger(p, code)
  if type(p) ~= "string" then fail("tempTrigger: wzorzec nie jest stringiem") end
  checkCode("tempTrigger", code)
  return newId("triggers", "substring " .. tostring(p))
end

function tempBeginOfLineTrigger(p, code)
  if type(p) ~= "string" then fail("tempBeginOfLineTrigger: zly wzorzec") end
  checkCode("tempBeginOfLineTrigger", code)
  return newId("triggers", "begin " .. tostring(p))
end

function tempExactMatchTrigger(p, code)
  if type(p) ~= "string" then fail("tempExactMatchTrigger: zly wzorzec") end
  checkCode("tempExactMatchTrigger", code)
  return newId("triggers", "exact " .. tostring(p))
end

function tempPromptTrigger(code)
  checkCode("tempPromptTrigger", code)
  return newId("triggers", "prompt")
end

-- Odwzorowuje kontrakt z TLuaInterpreterMudletObjects.cpp (Mudlet 4.19.1).
local complexByName = {}
local stale = {}
function tempComplexRegexTrigger(name, pattern, code, multiline, fg, bg,
                                 filter, matchAll, hlFg, hlBg, sound,
                                 fireLength, lineDelta, expiry)
  if type(name) ~= "string" then fail("tCRT arg1: nazwa musi byc stringiem") end
  if type(pattern) ~= "string" then fail("tCRT arg2: wzorzec musi byc stringiem") end
  checkCode("tCRT arg3", code)
  if type(multiline) ~= "number" then fail("tCRT arg4 (multiline) musi byc liczba, jest " .. type(multiline)) end
  if type(filter) ~= "number" then fail("tCRT arg7 (filter) musi byc liczba, jest " .. type(filter)) end
  if type(matchAll) ~= "number" then fail("tCRT arg8 (matchAll) musi byc liczba, jest " .. type(matchAll)) end
  if type(fireLength) ~= "number" then fail("tCRT arg12 (fireLength) musi byc liczba") end
  if type(lineDelta) ~= "number" then fail("tCRT arg13 (lineDelta) musi byc liczba") end
  if expiry ~= nil then fail("tCRT arg14 (expiry) powinien byc nil") end
  -- podswietlanie wlacza sie tylko gdy OBA argumenty sa stringami
  local hl = type(hlFg) == "string" and type(hlBg) == "string"
  if type(hlFg) == "string" ~= (type(hlBg) == "string") then
    fail("tCRT: hlFg i hlBg musza byc oba stringami albo oba liczbami (" .. name .. ")")
  end
  -- Akumulacja wzorcow po nazwie - DOKLADNIE jak w Mudlecie 4.19.1
  -- (TLuaInterpreterMudletObjects.cpp): findTrigger(name) daje ostatni obiekt
  -- o tej nazwie, jego wzorce sa kopiowane, doklejany jest nowy i powstaje
  -- NOWY TTrigger. Stary obiekt NIE jest ubijany - zostaje zywy i dalej
  -- odpala na swoich wzorcach. Obiekt dostaje nazwe z argumentu 1, wiec
  -- killTrigger(tostring(id)) go NIE znajdzie.
  local prev = complexByName[name]
  local pats = prev and { unpack(prev.patterns) } or {}
  pats[#pats + 1] = pattern
  local id = newId("triggers", "complex " .. name .. " [" .. #pats .. " wz.]", name)
  if prev then stale[tostring(prev.id)] = name end
  complexByName[name] = { patterns = pats, id = id, highlight = hl }
  return id
end

function tempAlias(regex, code)
  if type(regex) ~= "string" then fail("tempAlias: regex nie jest stringiem") end
  checkCode("tempAlias", code)
  return newId("aliases", "alias " .. tostring(regex))
end

function tempKey(mod, keycode, code)
  if type(mod) ~= "number" then fail("tempKey arg1 (modyfikator) musi byc liczba") end
  if type(keycode) ~= "number" then fail("tempKey arg2 (kod klawisza) musi byc liczba, jest " .. type(keycode)) end
  checkCode("tempKey", code)
  return newId("keys", "key " .. tostring(mod) .. "/" .. tostring(keycode))
end

-- Skrypty legacy (np. "efekty new") same wolaja killTrigger na wlasnych,
-- przechowywanych u siebie ID. Pod zaslepkami te zmienne nie istnieja, wiec
-- dostajemy tam smieci - to artefakt testu, nie blad zestawu. Rdzen zawsze
-- podaje ID liczbowe, wiec po tym je rozrozniamy.
local foreignKills = 0
local function killer(kind)
  return function(id)
    local name = tostring(id)
    -- Kontrakt Mudleta: argument to NAZWA. Oznaczany do skasowania jest jeden
    -- obiekt tymczasowy o tej nazwie - w Qt5 QMultiMap::constFind daje
    -- NAJNOWSZY wpis pod kluczem, wiec przy duplikatach nazwy trafia sie
    -- w ostatnio stworzony - TAKZE gdy jest juz oznaczony (Mudlet tego nie
    -- sprawdza; markCleanup tylko nie dubluje wpisu na liscie). Dlatego
    -- petla "killTrigger poki zwraca true" NIE ubija duplikatow nazwy.
    local najnowszy, klucz = nil, nil
    for k, obj in pairs(live[kind]) do
      if obj.name == name and (najnowszy == nil or tonumber(k) > najnowszy) then
        najnowszy, klucz = tonumber(k), k
      end
    end
    if klucz == nil then
      if tonumber(name) == nil then
        -- Nazwa nie-liczbowa bez zywego obiektu: albo kod legacy z wlasnymi
        -- zmiennymi (artefakt zaslepek), albo sprzatanie osieroconych obiektow
        -- z poprzednich zaladowan (rdzen robi to celowo, wynik false = nie ma).
        foreignKills = foreignKills + 1
        return false
      end
      fail("proba ubicia nieistniejacego " .. kind .. " id=" .. name
           .. " | SKAD: " .. (debug.traceback("", 2):gsub("%s+", " "):sub(1, 200)))
      return false
    end
    live[kind][klucz].marked = true
    return true
  end
end
killTrigger = killer("triggers")
killAlias = killer("aliases")
killKey = killer("keys")

-- disableTrigger(nazwa) przechodzi po WSZYSTKICH obiektach o tej nazwie
-- i wylacza je od razu (TriggerUnit::disableTrigger). Zwraca false, gdy brak.
function disableTrigger(name)
  name = tostring(name)
  local found = false
  for _, obj in pairs(live.triggers) do
    if obj.name == name then obj.active = false found = true end
  end
  return found
end
function enableTrigger(name)
  name = tostring(name)
  local found = false
  for _, obj in pairs(live.triggers) do
    if obj.name == name then obj.active = true found = true end
  end
  return found
end

function registerAnonymousEventHandler(event, fn)
  return newId("handlers", "event " .. tostring(event))
end
function killAnonymousEventHandler(id)
  id = tostring(id)
  if live.handlers[id] == nil then fail("ubijanie nieistniejacego handlera " .. id) return false end
  live.handlers[id] = nil
  return true
end

-- Wszystko inne, czego dotkna skrypty legacy, ma byc cichym no-opem.
local realGlobals = {}
for k in pairs(_G) do realGlobals[k] = true end
setmetatable(_G, {
  __index = function(t, k)
    if k == "wl" then return nil end          -- przestrzen nazw zestawu
    if type(k) == "string" and k:match("^[%a_][%w_]*$") then
      unknownGlobals[k] = (unknownGlobals[k] or 0) + 1
      local stub = function() return nil end
      return stub
    end
    return nil
  end
})

-- ---- przebieg -------------------------------------------------------------

local function countLive(kind)
  local n = 0
  for _ in pairs(live[kind]) do n = n + 1 end
  return n
end

local function run(label)
  print(("\n===== %s ====="):format(label))
  local before = { t = countLive("triggers"), a = countLive("aliases"),
                   k = countLive("keys"), h = countLive("handlers") }
  local f, err = loadfile(BASE .. "/init.lua")
  if not f then fail("loadfile init.lua: " .. tostring(err)) return end
  local ok, err2 = pcall(f)
  if not ok then fail("wykonanie init.lua: " .. tostring(err2)) end
  doCleanup()   -- Mudlet kasuje oznaczone obiekty po zakonczeniu komendy
  print(("\nZYWE PO ZALADOWANIU: triggery=%d aliasy=%d keybindy=%d handlery=%d")
        :format(countLive("triggers"), countLive("aliases"), countLive("keys"), countLive("handlers")))
  return before
end

run("PRZEBIEG 1")
local after1 = { t = countLive("triggers"), a = countLive("aliases"),
                 k = countLive("keys"), h = countLive("handlers") }
run("PRZEBIEG 2 (przeladowanie - nie moze byc duplikatow)")
local after2 = { t = countLive("triggers"), a = countLive("aliases"),
                 k = countLive("keys"), h = countLive("handlers") }
run("PRZEBIEG 3")
local after3 = { t = countLive("triggers"), a = countLive("aliases"),
                 k = countLive("keys"), h = countLive("handlers") }

print("\n===== WYNIK =====")
print(("po 1: T=%d A=%d K=%d H=%d"):format(after1.t, after1.a, after1.k, after1.h))
print(("po 2: T=%d A=%d K=%d H=%d"):format(after2.t, after2.a, after2.k, after2.h))
print(("po 3: T=%d A=%d K=%d H=%d"):format(after3.t, after3.a, after3.k, after3.h))
if after1.t ~= after2.t or after2.t ~= after3.t
   or after1.a ~= after2.a or after2.a ~= after3.a
   or after1.k ~= after2.k or after2.k ~= after3.k then
  fail("PRZELADOWANIE ZOSTAWIA DUPLIKATY albo gubi elementy")
else
  print("OK: przeladowanie stabilne - zero duplikatow, zero gubienia")
end

-- Dwa zywe triggery o tej samej nazwie to jedna rejestracja zyjaca dwa razy:
-- tak zostaja posrednie obiekty z akumulacji tempComplexRegexTrigger, a kazdy
-- z nich odpala kod osobno. To byl podwojny wpis "(zb)" po "Zabiles" od 12.09
-- do 15.09.2026. (Rozne rejestracje moga dzielic WZORZEC - np. "^" u podajnika
-- blokow i u odliczania najemnika - wiec liczymy nazwy, nie wzorce.)
do
  local poNazwie = {}
  for _, obj in pairs(live.triggers) do
    -- liczymy obiekty, ktore moga odpalic: aktywne i nieoznaczone
    if obj.active and not obj.marked then
      poNazwie[obj.name] = (poNazwie[obj.name] or 0) + 1
    end
  end
  local podwojne = {}
  for name, n in pairs(poNazwie) do
    if n > 1 then podwojne[#podwojne + 1] = ("%dx %s"):format(n, name) end
  end
  table.sort(podwojne)
  if #podwojne > 0 then
    fail("TA SAMA NAZWA TRIGGERA ZYJE WIELOKROTNIE (podwojne odpalenie): "
         .. table.concat(podwojne, " | "))
  else
    print("OK: kazda nazwa triggera zyje dokladnie raz")
  end
end

local uk = {}
for k in pairs(unknownGlobals) do uk[#uk + 1] = k end
table.sort(uk)
print(("\nNieznane globalne dotkniete przez kod legacy: %d%s"):format(#uk, #uk > 0 and ("  -- " .. table.concat(uk, ", ")) or ""))
print(("Wywolania killTrigger z kodu legacy (artefakt zaslepek): %d"):format(foreignKills))

if #errors > 0 then
  print(("\n!!! BLEDY (%d):"):format(#errors))
  local seen = {}
  for _, e in ipairs(errors) do
    if not seen[e] then seen[e] = true print("  - " .. e) end
  end
  os.exit(1)
else
  print("\nBRAK BLEDOW KONTRAKTU API")
end
