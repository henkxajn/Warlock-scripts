-- Testy jednostkowe rdzenia: akumulacja wzorcow, konwersja typow wzorcow,
-- pole command, straznik lancucha, sprzatanie.

local BASE = "e:/programy/Warlock-scripts"
local log, live, nextId, failures = {}, {}, 0, {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end

function cecho(s) end
local sent = {}
function expandAlias(c) sent[#sent + 1] = c end

-- Kontrakt Mudleta 4.19.1, odwzorowany 1:1 (TLuaInterpreter*.cpp, TriggerUnit.cpp):
--   * kazdy obiekt ma NAZWE; temp* nazywaja go numerem ID, a
--     tempComplexRegexTrigger - swoim pierwszym argumentem;
--   * killTrigger/killAlias/killKey ubijaja PO NAZWIE jeden zywy obiekt
--     (najnowszy o tej nazwie) i zwracaja false, gdy nie ma czego ubic;
--   * tempComplexRegexTrigger z istniejaca nazwa kopiuje wzorce starego
--     obiektu, dokleja nowy i tworzy NOWY obiekt - stary zostaje zywy.
-- Do 15.09.2026 zaslepka ubijala po ID i przez to przepuszczala wyciek, ktory
-- w grze dawal podwojny wpis "(zb)" po kazdym "Zabiles".
local function newId(info, name)
  nextId = nextId + 1
  live[nextId] = { info = info, name = name or tostring(nextId), active = true, marked = false }
  return nextId
end
-- killTrigger: oznacza NAJNOWSZY obiekt o tej nazwie (takze juz oznaczony -
-- Mudlet tego nie sprawdza); kasuje dopiero doCleanup().
local function killByName(name)
  name = tostring(name)
  local best = nil
  for id, obj in pairs(live) do
    if obj.name == name and (best == nil or id > best) then best = id end
  end
  if best == nil then return false end
  live[best].marked = true
  return true
end
local function doCleanup()
  for id, obj in pairs(live) do if obj.marked then live[id] = nil end end
end
-- disableTrigger: wylacza WSZYSTKIE obiekty o tej nazwie od razu.
function disableTrigger(name)
  name = tostring(name)
  local found = false
  for _, obj in pairs(live) do
    if obj.name == name then obj.active = false found = true end
  end
  return found
end
function tempRegexTrigger(p, c) log[#log+1]={"regex",p,c} return newId("R:"..p) end
function tempTrigger(p, c) log[#log+1]={"sub",p} return newId("S:"..p) end
function tempBeginOfLineTrigger(p, c) log[#log+1]={"bol",p} return newId("B:"..p) end
function tempExactMatchTrigger(p, c) log[#log+1]={"exact",p} return newId("E:"..p) end
function tempAlias(r, c) log[#log+1]={"alias",r,c} return newId("A:"..r) end
function tempKey(m, k, c) log[#log+1]={"key",m,k,c} return newId("K") end
killTrigger, killAlias, killKey = killByName, killByName, killByName
function registerAnonymousEventHandler() return newId("H") end
function killAnonymousEventHandler(id) live[tonumber(id)] = nil return true end

-- complex[name] = wzorce NAJNOWSZEGO obiektu o tej nazwie (tak jak findTrigger)
local complex = {}
local complexCode = {}
function tempComplexRegexTrigger(name, pat, code, ml, fg, bg, fil, ma, hf, hb, snd, fl, ld)
  local prev = complex[name]
  local pats = prev and { unpack(prev) } or {}
  pats[#pats+1] = pat
  complex[name] = pats
  complexCode[name] = code
  log[#log+1] = {"complex", name, pat, ml, fil, ma, hf, hb, snd, fl, ld}
  return newId("C:" .. name .. ":" .. #pats, name)
end
-- "zywy" = moze odpalic: aktywny i nieoznaczony do skasowania
local function zywych()
  local n = 0
  for _, obj in pairs(live) do if obj.active and not obj.marked then n = n + 1 end end
  return n
end
local function zywychONazwie(name)
  local n = 0
  for _, obj in pairs(live) do
    if obj.name == name and obj.active and not obj.marked then n = n + 1 end
  end
  return n
end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
local core = assert(loadfile(BASE .. "/modules/core.lua"))()
core(wl)

print("\n-- wiele wzorcow: osobny obiekt na wzorzec, unikalne nazwy, zero akumulacji --")
-- Do 15.09.2026 trzy wzorce szly pod JEDNA nazwa. Mudlet przy powtorzonej
-- nazwie kopiuje wzorce i tworzy NOWY obiekt, a stary zostaje zywy, bo
-- killTrigger(tostring(id)) szuka po nazwie i nie znajduje niczego. Skutek
-- w grze: kazde "Zabiles" odpalalo podpowiedz (zb) dwa razy (12.09-15.09).
local before = zywych()
local odpalen = 0
wl.trigger{ path="/t/multi", name="multi", active=true,
  patterns={ {"regex","^a$"}, {"regex","^b$"}, {"regex","^c$"} },
  code=function() odpalen = odpalen + 1 end }
ok(zywych() - before == 3, "3 wzorce -> 3 zywe obiekty, po jednym wzorcu (jest " .. (zywych()-before) .. ")")
ok(complex["wl#1:/t/multi"] == nil, "nic nie idzie pod wspolna nazwa bez numeru wzorca")
ok(complex["wl#1:/t/multi#1"] and #complex["wl#1:/t/multi#1"] == 1
   and complex["wl#1:/t/multi#3"] and #complex["wl#1:/t/multi#3"] == 1,
   "kazdy obiekt ma dokladnie jeden wzorzec (#1..#3)")
ok(zywychONazwie("wl#1:/t/multi#1") == 1 and zywychONazwie("wl#1:/t/multi#2") == 1
   and zywychONazwie("wl#1:/t/multi#3") == 1, "kazda nazwa zyje dokladnie raz")
local zapamietane = 0
for _, x in ipairs(wl.ids.triggers) do
  if type(x) == "string" and x:match("^wl#1:/t/multi#%d$") then zapamietane = zapamietane + 1 end
end
ok(zapamietane == 3, "rejestr trzyma NAZWY obiektow zlozonych (tego chce killTrigger), jest " .. zapamietane)

print("\n-- bramka po numerze linii: kilka wzorcow na jednej linii = jedno odpalenie --")
-- Mudlet odpala trigger wielowzorcowy raz na linie. Osobne obiekty odpalilyby
-- kod tyle razy, ile wzorcow pasuje - bramka po getLineNumber() to wyrownuje.
local nrLinii = 100
function getLineNumber() return nrLinii end
complexCode["wl#1:/t/multi#1"]()
complexCode["wl#1:/t/multi#2"]()
ok(odpalen == 1, "dwa obiekty na tej samej linii -> kod raz (jest " .. odpalen .. ")")
nrLinii = 101
complexCode["wl#1:/t/multi#3"]()
ok(odpalen == 2, "nastepna linia -> kod znowu (jest " .. odpalen .. ")")
nrLinii = 101
complexCode["wl#1:/t/multi#1"]()
ok(odpalen == 2, "ta sama linia drugi raz -> nic")
-- Po deleteLine() NASTEPNA linia gry ma ten sam numer (TBuffer 4.19.1:
-- runTriggers(lineBuffer.size()-1), a bufor po skasowaniu jest o linie
-- krotszy). Bramka ma ja poznac po TRESCI: to byla dziura, przez ktora
-- "Oprocz tego wewnatrz zauwazasz pojemniki: ..." przelatywala obok rysunku
-- skrzyni zaraz po skasowanej "Dodatkowo w srodku widzisz ..." (18-20.09.2026).
_G.line = "Dodatkowo w srodku widzisz mikstury: krysztalowe karmazynowe serce."
nrLinii = 102
complexCode["wl#1:/t/multi#1"]()
ok(odpalen == 3, "linia 102 -> kod (jest " .. odpalen .. ")")
_G.line = "Oprocz tego wewnatrz zauwazasz pojemniki: zamkniety skorzany mocny plecak."
complexCode["wl#1:/t/multi#2"]()
ok(odpalen == 4, "ten sam numer, INNA tresc (poprzednia skasowana) -> kod znowu (jest " .. odpalen .. ")")
complexCode["wl#1:/t/multi#3"]()
ok(odpalen == 4, "ten sam numer, ta sama tresc -> nic")
_G.line = nil
getLineNumber = nil
complexCode["wl#1:/t/multi#1"]()
ok(odpalen == 5, "bez getLineNumber (poza Mudletem) bramka przepuszcza")

print("\n-- sprzatanie osieroconych obiektow ze starej wersji (jedna nazwa, bez #nr) --")
-- Symulujemy stan Mudleta uzytkownika z 15.09: dwa obiekty "wl#1:/nowe/x"
-- (akumulacja) z poprzedniego zaladowania, ktorych wl.cleanup po ID nie ubil.
-- Pulapka, ktora wyszla w grze: killTrigger tylko OZNACZA najnowszy obiekt
-- o danej nazwie i kolejne wywolanie trafia w ten sam - wiec sama petla
-- killTrigger ubijala jeden z dwu i po reload zostawaly 3 kopie zamiast 1.
-- Ratuje disableTrigger, ktory wylacza wszystkie o tej nazwie od razu.
tempComplexRegexTrigger("wl#1:/t/stare", "^p$", function() end, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
tempComplexRegexTrigger("wl#1:/t/stare", "^q$", function() end, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
ok(zywychONazwie("wl#1:/t/stare") == 2, "przed: dwa osierocone obiekty o tej samej nazwie")
wl.trigger{ path="/t/stare", name="stare", active=true,
  patterns={ {"regex","^p$"}, {"regex","^q$"} }, code=function() end }
ok(zywychONazwie("wl#1:/t/stare") == 0,
   "rejestracja nowej wersji ucisza OBA osierocone obiekty o starej nazwie (zostalo zywych: "
   .. zywychONazwie("wl#1:/t/stare") .. ")")
ok(zywychONazwie("wl#1:/t/stare#1") == 1 and zywychONazwie("wl#1:/t/stare#2") == 1,
   "...i zostawia dokladnie po jednym nowym")
doCleanup()
local pozostale = 0
for _, obj in pairs(live) do if obj.name == "wl#1:/t/stare" then pozostale = pozostale + 1 end end
ok(pozostale <= 1, "po doCleanup zostaje co najwyzej jeden NIEMY obiekt (Mudlet kasuje po jednym na przebieg)")

print("\n-- konwersja typow wzorcow na PCRE w sciezce zlozonej --")
complex, log = {}, {}
wl.trigger{ path="/t/mix", name="mix", active=true,
  patterns={ {"substring","a.b (c)"}, {"begin","x+y"}, {"exact","koniec."} },
  code=function() end }
local p = { complex["wl#1:/t/mix#1"][1], complex["wl#1:/t/mix#2"][1], complex["wl#1:/t/mix#3"][1] }
ok(p[1] == "a\\.b\\ \\(c\\)", "substring -> escapowany PCRE: " .. tostring(p[1]))
ok(p[2] == "^x\\+y", "begin -> ^escape: " .. tostring(p[2]))
ok(p[3] == "^koniec\\.$", "exact -> ^escape$: " .. tostring(p[3]))

print("\n-- polskie znaki nie sa escapowane (PCRE_UTF8) --")
complex = {}
wl.trigger{ path="/t/pl", name="pl", active=true,
  patterns={ {"substring","zdrów?"}, {"regex","x"} }, code=function() end }
ok(complex["wl#1:/t/pl#1"][1] == "zdrów\\?", "UTF-8 nietkniety: " .. complex["wl#1:/t/pl#1"][1])

print("\n-- sciezka prosta uzywa natywnej funkcji dla typu --")
log = {}
wl.trigger{ path="/t/s1", name="s1", active=true, patterns={{"substring","abc"}}, code=function() end }
wl.trigger{ path="/t/s2", name="s2", active=true, patterns={{"begin","abc"}}, code=function() end }
wl.trigger{ path="/t/s3", name="s3", active=true, patterns={{"exact","abc"}}, code=function() end }
wl.trigger{ path="/t/s4", name="s4", active=true, patterns={{"regex","abc"}}, code=function() end }
ok(log[1][1]=="sub" and log[2][1]=="bol" and log[3][1]=="exact" and log[4][1]=="regex",
   "kazdy typ trafia do wlasciwej funkcji temp*")
ok(log[1][2]=="abc", "wzorzec doslowny NIE jest escapowany w sciezce prostej")

print("\n-- flagi trafiaja na wlasciwe pozycje argumentow --")
complex, log = {}, {}
wl.trigger{ path="/t/flags", name="flags", active=true, patterns={{"regex","z"}},
  multiline=true, matchAll=true, filter=true, fireLength=3, lineDelta=2,
  highlight={fg="#aabbcc", bg="#000000"}, sound="c:/x.wav", code=function() end }
local e = log[1]
ok(e[4]==1, "arg4 multiline=1")
ok(e[5]==1, "arg7 filter=1")
ok(e[6]==1, "arg8 matchAll=1")
ok(e[7]=="#aabbcc" and e[8]=="#000000", "arg9/10 kolory podswietlenia jako stringi")
ok(e[9]=="c:/x.wav", "arg11 plik dzwiekowy")
ok(e[10]==3, "arg12 fireLength=3")
ok(e[11]==2, "arg13 lineDelta=2")

print("\n-- brak podswietlenia => arg9/10 to liczby --")
complex, log = {}, {}
wl.trigger{ path="/t/nohl", name="nohl", active=true, patterns={{"regex","z"}},
  matchAll=true, code=function() end }
ok(type(log[1][7])=="number" and type(log[1][8])=="number", "arg9/10 = 0 gdy brak podswietlenia")

print("\n-- pole command: expandAlias PRZED kodem --")
sent = {}
local orderLog = {}
local realExpand = expandAlias
expandAlias = function(c) orderLog[#orderLog+1] = "cmd:" .. c end
log = {}
wl.alias{ path="/t/a", name="a", active=true, regex="^x$", command="idz na polnoc",
  code=function() orderLog[#orderLog+1] = "kod" end }
log[1][3]()
ok(orderLog[1]=="cmd:idz na polnoc" and orderLog[2]=="kod", "najpierw komenda, potem kod")
expandAlias = realExpand

print("\n-- straznik lancucha (rodzic substring) --")
log = {}
local fired = 0
wl.trigger{ path="/t/child", name="child", active=true, patterns={{"regex","trafia"}},
  parents={ { name="ciecie", patterns={ {"substring","ciecie"}, {"substring","tnie"} } } },
  code=function() fired = fired + 1 end }
local childFn = log[1][3]
_G.line = "cos tam trafia"          -- rodzic NIE pasuje
childFn()
ok(fired == 0, "dziecko nie odpala, gdy linia nie spelnia warunku rodzica")
_G.line = "ciecie i trafia"         -- rodzic pasuje
childFn()
ok(fired == 1, "dziecko odpala, gdy rodzic pasuje do tej samej linii")

print("\n-- element nieaktywny nie jest rejestrowany --")
log = {}
wl.trigger{ path="/t/off", name="off", active=false, patterns={{"regex","q"}}, code=function() end }
ok(#log == 0, "active=false => zero rejestracji")

print("\n-- brokenCode zglasza blad i nie rejestruje --")
log = {}
wl.problems = {}
wl.trigger{ path="/t/broken", name="broken", active=true, patterns={{"regex","q"}},
  brokenCode = "setFgColor(r,  setFgColor(r, g, b)" }
ok(#log == 0, "zepsuty kod => brak rejestracji")
ok(#wl.problems == 1, "zepsuty kod => dokladnie jedno ostrzezenie")

print("\n-- kolizje: obserwator vs element, ktory cos robi --")
-- Podstawiamy wlasny indeks legacy - test ma sprawdzac ZASADE, nie to, co
-- akurat siedzi w profilu uzytkownika (conflicts.lua sie zmienia).
wl._conflicts = {
  aliases = {},
  keys = {},
  triggers = {
    { type = "substring", pattern = "Zabiles", path = "/stare/kosztownosci", active = true },
    { type = "substring", pattern = "Zabiles", path = "/stare/wylaczone", active = false },
  },
}

local function swiezeLiczniki()
  wl.problems, wl.kolizjeWylaczone, wl.kolizjeObserwatora = {}, {}, {}
end

-- Liczymy same KOLIZJE, nie wszystkie ostrzezenia: bez rex_pcre findConflicts
-- slusznie dorzuca "sprawdzenie po probce jest niepelne", a to inna sprawa.
local function ileKolizji()
  local n = 0
  for _, m in ipairs(wl.problems) do
    if m:find("KOLIZJA", 1, true) then n = n + 1 end
  end
  return n
end

-- 1. Element, ktory COS ROBI: kolizja z aktywnym musi blokowac i krzyczec.
swiezeLiczniki()
local wolno = wl.checkConflicts{ path = "/nowe/zbieracz", name = "zbieracz",
  patterns = { { "regex", "^Zabiles (.+)$" } }, sample = "Zabiles goblina." }
ok(wolno == false, "kolizja z AKTYWNYM elementem blokuje rejestracje")
ok(ileKolizji() == 1, "  i zglasza dokladnie jedna kolizje")
ok(#wl.kolizjeWylaczone == 1, "  kolizja z wylaczonym idzie do osobnego spisu")

-- 2. Ten sam wzorzec, ale zadeklarowany jako obserwator: wolno, i po cichu.
swiezeLiczniki()
wolno = wl.checkConflicts{ path = "/nowe/podpowiedz", name = "podpowiedz",
  obserwator = true,
  patterns = { { "regex", "^Zabiles (.+)$" } }, sample = "Zabiles goblina." }
ok(wolno == true, "obserwator moze wspoldzielic linie")
ok(ileKolizji() == 0, "  i nie zglasza problemu przy kazdym przeladowaniu")
ok(#wl.kolizjeObserwatora == 1, "  wspoldzielona linia trafia do wlasnego spisu")

-- 3. Flaga nie moze byc furtka: obserwator nadal LICZY kolizje, tylko inaczej
--    je raportuje. Gdyby ktos ja wpisal do elementu wysylajacego komendy,
--    spis nadal pokaze, ze linia jest dzielona.
ok(type(wl.kolizjeObserwatora[1]) == "string"
   and wl.kolizjeObserwatora[1]:find("kosztownosci", 1, true) ~= nil,
   "  spis mowi, z CZYM linia jest dzielona")

swiezeLiczniki()
wolno = wl.checkConflicts{ path = "/nowe/wolne", name = "wolne", obserwator = true,
  patterns = { { "regex", "^Nic takiego$" } }, sample = "Nic takiego" }
ok(wolno == true and #wl.kolizjeObserwatora == 0,
   "obserwator bez kolizji niczego nie dopisuje")
wl._conflicts = nil

print("\n-- sprzatanie ubija wszystko z rejestru - takze obiekty zlozone --")
local n = zywych()
ok(n > 0, "przed sprzataniem cos zyje (" .. n .. ")")
local zlozonePrzed = 0
for _, obj in pairs(live) do if obj.info:sub(1, 2) == "C:" then zlozonePrzed = zlozonePrzed + 1 end end
ok(zlozonePrzed > 0, "w tym obiekty zlozone (" .. zlozonePrzed .. ")")
wl.cleanup()
local leftIds = 0
for _, id in ipairs(wl.ids.triggers) do leftIds = leftIds + 1 end
ok(leftIds == 0, "rejestr wyczyszczony")
local zlozonePo = 0
for _, obj in pairs(live) do
  if obj.info:sub(1, 2) == "C:" and obj.active and not obj.marked then zlozonePo = zlozonePo + 1 end
end
ok(zlozonePo == 0, "zaden obiekt zlozony nie przezyl sprzatania (zostalo zywych " .. zlozonePo .. ")")
doCleanup()
ok(zywych() == 0, "po doCleanup nie zyje nic (jest " .. zywych() .. ")")

print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY JEDNOSTKOWE ZALICZONE")
