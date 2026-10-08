-- Test kuca i wozu (modules/kuc.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. "kuc zaprzeg" w kolejnosci, w jakiej doszedles do niej 07.10 rano:
--      kzaloz oglowie kucowi -> kprzyczep wodze kucowi -> zaprzegnij kuca do
--      wozu -> ("Ten kon jest przez kogos prowadzony.") kpusc kuca ->
--      zaprzegnij kuca do wozu -> wejdz na woz;
--   2. nic nie leci na oslep: kazda komenda dopiero po odpowiedzi na poprzednia
--      (albo po K.CZEKAJ_S ciszy);
--   3. odmowa przy oglowiu i wodzach nie przerywa (juz sa na kucu), brak kuca
--      albo wozu przerywa, drugi "prowadzony" po kpusc przerywa;
--   4. "kuc prowadz", "kuc pusc", "kuc stop", "W tej chwili wykonujesz inna
--      czynnosc" (ponowienie, limit), druga seria w trakcie pierwszej;
--   5. komendy wpisane recznie (bez serii) nic nie wysylaja, tylko zmieniaja
--      stan; bramka najemnika (okno rozkazu to jego odpowiedzi);
--   6. gdzie stoi woz (GMCP przy zaprzeganiu i zejsciu, trwale w bazie),
--      karta, spis komend, nieznane slowo po "kuc".
-- Linie z gry przepisane doslownie z logow 2026-10-07#08-30-24 i
-- 2026-10-07#10-32-27 (tools/rozwin_log.py); numer = linia fizyczna logu.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki ---------------------------------------------------------------
local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
local wyslane = {}
function send(c) wyslane[#wyslane + 1] = tostring(c) end
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c) end
function selectCurrentLine() end
function setFgColor() end
function resetFormat() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempTrigger", "tempBeginOfLineTrigger", "tempExactMatchTrigger",
                     "tempComplexRegexTrigger", "tempRegexTrigger", "tempKey",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local zegar = 0
local timery = {}
function tempTimer(s, fn) local id = newId(); timery[#timery + 1] = { id = id, kiedy = zegar + s, fn = fn } return id end
function killTimer(nazwa)
  assert(type(nazwa) == "string", "killTimer: ID jako STRING (CoreMudlet.lua 4.19.1), dostalem " .. type(nazwa))
  for i = #timery, 1, -1 do
    if tostring(timery[i].id) == tostring(nazwa) then table.remove(timery, i); return true end
  end
  return false
end
local function tyknij(dt)
  local cel = zegar + (dt or 0)
  while true do
    table.sort(timery, function(a, b) return a.kiedy < b.kiedy end)
    local t = timery[1]
    if not t or t.kiedy > cel then break end
    table.remove(timery, 1)
    zegar = t.kiedy
    t.fn()
  end
  zegar = cel
end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
for _, n in ipairs({ "killAlias", "killTrigger", "killKey", "killAnonymousEventHandler",
                     "disableTrigger", "deleteLine" }) do _G[n] = function() return true end end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
wl.info = function() end
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wiedza/widok.lua",
                     "najemnik.lua", "kuc.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local K, W = wl.kuc, wl.widok
ok(K ~= nil, "modul wystawia wl.kuc")
ok(#(wl.problems or {}) == 0, "zero problemow przy ladowaniu (kolizje, bledy)")

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {} end

-- Linia z gry przez WSZYSTKIE zarejestrowane triggery, jak w Mudlecie.
local nieocenione = {}
local function linia(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wynik = wl.pasuje("regex", p[2], tekst)
      if wynik == nil then nieocenione[t.name] = p[2] end
      if wynik == true then
        local m = rex_pcre.new(p[2]):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
end
-- Odpowiedz gry i odstep, po ktorym modul wysyla nastepny krok.
local function odpowiedz(tekst)
  linia(tekst)
  tyknij(K.ODSTEP_S + 0.01)
end
local function komenda(slowo)
  if slowo == nil then return aliasy["^kuc$"]() end
  local kod = aliasy["^kuc " .. slowo .. "$"]
  assert(kod, "brak aliasu dla 'kuc " .. slowo .. "'")
  kod()
end
-- Czy KTORYKOLWIEK zarejestrowany alias przechwyci to, co wpisujesz?
local function przechwyci(tekst)
  for rx in pairs(aliasy) do
    if wl.pasuje("regex", rx, tekst) == true then return rx end
  end
  return nil
end
-- Jak w grze: Room.Info ma id i obszar, NAZWE ma Room.Glance (lazik.lua czyta
-- ja stamtad; w Database_wlznaleziska.db kolumna z Info.nazwa jest pusta).
local function gmcpLokacja(id, nazwa, obszar)
  _G.gmcp = { Room = { Info = { id = id, obszar = obszar },
                       Glance = { id = id, nazwa = nazwa, wyjscia = {} } } }
end

-- Linie z gry (doslownie)
-- 2026-10-07#08-30-24, fiz. 3465-3477 (stajnia w Ereborze)
local ZALOZ_CO     = "Zaloz co komu?"
local ZAKLADASZ    = "Zakladasz skorzane oglowie wlochatemu krepemu kucowi."
local CO_TAKIEGO   = "Co takiego chcesz zalozyc?"
local PRZYCZEP_CO  = "Przyczep co komu?"
local PRZYCZEPIASZ = "Przyczepiasz rzemienne dlugie wodze wlochatemu krepemu kucowi do skorzanego oglowia."
local CHWYC_KOGO   = "Chwyc kogo?"
local CHWYTASZ     = "Chwytasz wlochatego krepego kuca za rzemienne dlugie wodze."
-- fiz. 3482 (po kazdym kroku z kucem na wodzach)
local ZA_TOBA      = "Wlochaty krepy kuc przybywa za toba."
-- fiz. 3635-3674 (warsztat powozniczy)
local ZAPRZEGNIJ_CO = "Zaprzegnij konia do wozu?"
local PROWADZONY   = "Ten kon jest przez kogos prowadzony."
local PUSZCZASZ    = "Puszczasz wlochatego krepego kuca."
local ZAPRZEGASZ   = "Zaprzegasz wlochatego krepego kuca do prostego drewnianego wozu."
local WCHODZISZ    = "Wchodzisz na prosty drewniany woz."
local SCHODZISZ    = "Schodzisz z prostego drewnianego wozu."
-- linia, ktora zna lazik i sloiki (2026-09-29 i nast.)
local ZAJETY       = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz."
-- 2026-10-07#20-40-24, fiz. 426-428: zaprzeganie i wsiadanie bez wozu w lokacji
local SLUCHAM      = "Erm... Slucham?"

local function wyslaneTo(lista)
  if #wyslane ~= #lista then return false end
  for i, k in ipairs(lista) do if wyslane[i] ~= k then return false end end
  return true
end

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
local PCHAJACE = { "kuc-oglowie", "kuc-wodze", "kuc-chwytasz", "kuc-puszczasz", "kuc-zaprzegasz",
                  "kuc-wchodzisz", "kuc-prowadzony", "kuc-odmowa-zaloz", "kuc-odmowa-co-takiego",
                  "kuc-odmowa-przyczep", "kuc-odmowa-chwyc", "kuc-odmowa-zaprzegnij", "kuc-slucham" }
for _, n in ipairs(PCHAJACE) do ok(nazwy[n] ~= nil, "trigger " .. n) end
local STANOWE = { "kuc-zajety", "kuc-schodzisz", "kuc-za-toba", "kuc-woz-zaprzegniety",
                  "kuc-woz-niezaprzegniety", "kuc-siedzisz" }
for _, n in ipairs(STANOWE) do ok(nazwy[n] ~= nil, "trigger " .. n) end
for _, n in ipairs(PCHAJACE) do
  ok(nazwy[n] and not nazwy[n].obserwator, n .. ": pcha serie (po nim idzie komenda) - NIE obserwator")
end
-- Kazdy trigger lapie wlasna probke (probki sa doslownie z logu).
for _, t in ipairs(zarejestrowane) do
  if t.name:find("^kuc%-") then
    rowne(wl.pasuje("regex", t.patterns[1][2], t.sample), true, t.name .. ": lapie wlasna probke")
  end
end
for _, n in ipairs(STANOWE) do
  ok(nazwy[n] and nazwy[n].obserwator == true, n .. ": tylko stan - obserwator")
end
for _, s in ipairs({ "", " zaprzeg", " zaprzegnij", " prowadz", " pusc", " stop" }) do
  ok(aliasy["^kuc" .. s .. "$"] ~= nil, "komenda: kuc" .. s)
end
-- "kuc" to tez czasownik gry ("Zaczynasz kuc na zachod." w kopalni, log
-- 2026-10-07#10-32-27 fiz. 1215). Komenda gry to "kuj", ale gdyby wpisac
-- "kuc na zachod", ma isc do gry - nasz alias nie moze jej zjesc.
for _, wpis in ipairs({ "kuc na zachod", "kuj na zachod", "kuc wyprzeg", "kuc", "kucnij" }) do
  local rx = przechwyci(wpis)
  if wpis == "kuc" then
    rowne(rx, "^kuc$", "'kuc' to karta")
  else
    rowne(rx, nil, "'" .. wpis .. "' idzie do gry (zaden alias go nie lapie)")
  end
end
rowne(K.komenda("oglowie"), "kzaloz oglowie kucowi", "krok oglowie")
rowne(K.komenda("wodze"), "kprzyczep wodze kucowi", "krok wodze")
rowne(K.komenda("chwyc"), "kchwyc kuca", "krok chwyc")
rowne(K.komenda("pusc"), "kpusc kuca", "krok pusc")
rowne(K.komenda("zaprzeg"), "zaprzegnij kuca do wozu", "krok zaprzeg")
rowne(K.komenda("woz"), "wejdz na woz", "krok woz (Twoj /ww)")

-- ===========================================================================
print("\n-- kuc zaprzeg: kolejnosc z logu 07.10 (kuc prowadzony za wodze) --")
-- ===========================================================================
gmcpLokacja(70011, "Warsztat powozniczy", "Erebor")
wyczysc()
komenda("zaprzeg")
ok(wyslaneTo({ "kzaloz oglowie kucowi" }), "najpierw TYLKO oglowie: " .. table.concat(wyslane, " / "))
ok(tekstEkranu():find("kzaloz oglowie kucowi -> kprzyczep wodze kucowi -> zaprzegnij kuca do wozu -> wejdz na woz", 1, true) ~= nil,
   "  mowi, co po kolei wysle")
odpowiedz(ZAKLADASZ)
rowne(wyslane[2], "kprzyczep wodze kucowi", "po 'Zakladasz ... oglowie' - wodze")
odpowiedz(PRZYCZEPIASZ)
rowne(wyslane[3], "zaprzegnij kuca do wozu", "po 'Przyczepiasz ... wodze' - zaprzegnij")
odpowiedz(PROWADZONY)
rowne(wyslane[4], "kpusc kuca", "'Ten kon jest przez kogos prowadzony.' - wstawia kpusc")
odpowiedz(PUSZCZASZ)
rowne(wyslane[5], "zaprzegnij kuca do wozu", "po 'Puszczasz' - zaprzega jeszcze raz")
odpowiedz(ZAPRZEGASZ)
rowne(wyslane[6], "wejdz na woz", "po 'Zaprzegasz' - wsiada na woz")
odpowiedz(WCHODZISZ)
rowne(#wyslane, 6, "i koniec - szesc komend")
ok(K.seria == nil, "seria zakonczona")
local e = tekstEkranu()
ok(e:find("gotowe:", 1, true) ~= nil, "podsumowanie: gotowe")
for _, f in ipairs({ "oglowie zalozone", "wodze przyczepione", "kuc puszczony",
                     "zaprzegniety do prostego drewnianego wozu", "siedzisz na wozie" }) do
  ok(e:find(f, 1, true) ~= nil, "  ...'" .. f .. "'")
end
ok(e:find("prowadzi", 1, true) == nil, "  rozwiazany 'prowadzony' nie straszy w podsumowaniu")
rowne(#timery, 0, "zadnych wiszacych timerow")
ok(K.stan.zaprzezony == true and K.stan.naWozie == true and K.stan.prowadzisz == false,
   "stan: zaprzegniety, na wozie, nie prowadzony")
rowne(K.miejsceWozu and K.miejsceWozu.nazwa, "Warsztat powozniczy", "woz zapamietany tam, gdzie zaprzegniety (GMCP)")
rowne(K.licznik.gotowych, 1, "licznik gotowych serii")

-- ===========================================================================
print("\n-- nic nie leci na oslep --")
-- ===========================================================================
wyczysc()
komenda("zaprzeg")
tyknij(K.CZEKAJ_S - 0.5)
rowne(#wyslane, 1, "bez odpowiedzi druga komenda nie idzie (czeka " .. K.CZEKAJ_S .. " s)")
tyknij(0.6)
rowne(wyslane[2], "kprzyczep wodze kucowi", "po " .. K.CZEKAJ_S .. " s ciszy - nastepny krok (cisza to nie odmowa)")
K.stop()

-- ===========================================================================
print("\n-- oglowie i wodze juz na kucu --")
-- ===========================================================================
-- Gdy oglowie jest na kucu, nie masz go przy sobie - gra nie ma czego zalozyc.
-- Co powie przy wodzach, nie wiemy (w logu nie ma) - cisza.
wyczysc()
komenda("zaprzegnij")
rowne(wyslane[1], "kzaloz oglowie kucowi", "'kuc zaprzegnij' to synonim 'kuc zaprzeg'")
odpowiedz(CO_TAKIEGO)
rowne(wyslane[2], "kprzyczep wodze kucowi", "'Co takiego chcesz zalozyc?' nie przerywa - od razu wodze")
tyknij(K.CZEKAJ_S + 0.1)
rowne(wyslane[3], "zaprzegnij kuca do wozu", "nieznana odpowiedz przy wodzach: po ciszy - zaprzegnij")
odpowiedz(ZAPRZEGASZ)
odpowiedz(WCHODZISZ)
e = tekstEkranu()
ok(K.seria == nil and e:find("koniec:", 1, true) ~= nil and e:find("gotowe:", 1, true) == nil,
   "podsumowanie 'koniec' (nie 'gotowe' - nie wszystko potwierdzone)")
ok(e:find("oglowie juz bylo na kucu", 1, true) ~= nil,
   "  ...zaprzeganie sie udalo, wiec odmowa przy oglowiu = oglowie juz bylo na kucu")
ok(e:find("wodze: gra nic nie potwierdzila", 1, true) ~= nil, "  ...i ze przy wodzach byla cisza")
ok(e:find("STOP", 1, true) == nil, "  ...bez STOP")

-- ===========================================================================
print("\n-- nie ma tu kuca albo wozu: STOP --")
-- ===========================================================================
wyczysc()
komenda("zaprzeg")
odpowiedz(ZALOZ_CO)
odpowiedz(PRZYCZEP_CO)
rowne(wyslane[3], "zaprzegnij kuca do wozu", "'Zaloz co komu?' i 'Przyczep co komu?' nie przerywaja")
odpowiedz(ZAPRZEGNIJ_CO)
rowne(#wyslane, 3, "'Zaprzegnij konia do wozu?' przerywa - 'wejdz na woz' NIE idzie")
e = tekstEkranu()
ok(K.seria == nil and e:find("STOP", 1, true) ~= nil, "  STOP w podsumowaniu")
ok(e:find("nie zaprzaglem (Zaprzegnij konia do wozu?) - stoi tu kuc i woz?", 1, true) ~= nil, "  ...i dlaczego")
rowne(#timery, 0, "  zadnych wiszacych timerow")

-- ===========================================================================
print("\n-- kuca prowadzi ktos inny: kpusc tylko raz --")
-- ===========================================================================
wyczysc()
komenda("zaprzeg")
odpowiedz(ZAKLADASZ)
odpowiedz(PRZYCZEPIASZ)
odpowiedz(PROWADZONY)
rowne(wyslane[4], "kpusc kuca", "pierwszy 'prowadzony' - kpusc")
tyknij(K.CZEKAJ_S + 0.1)            -- na kpusc gra milczy (kuca nie trzymasz)
rowne(wyslane[5], "zaprzegnij kuca do wozu", "  ...i jeszcze raz zaprzegnij")
odpowiedz(PROWADZONY)
rowne(#wyslane, 5, "drugi 'prowadzony' - koniec, bez drugiego kpusc i bez wsiadania")
ok(tekstEkranu():find("kuca dalej ktos prowadzi", 1, true) ~= nil, "  mowi, ze prowadzi go ktos inny")
local kpusc = 0
for _, k in ipairs(wyslane) do if k == "kpusc kuca" then kpusc = kpusc + 1 end end
rowne(kpusc, 1, "  kpusc wyslane dokladnie raz")

-- ===========================================================================
print("\n-- kuc prowadz --")
-- ===========================================================================
wyczysc()
komenda("prowadz")
odpowiedz(ZAKLADASZ)
odpowiedz(PRZYCZEPIASZ)
rowne(wyslane[3], "kchwyc kuca", "oglowie, wodze, potem kchwyc kuca")
odpowiedz(CHWYTASZ)
ok(wyslaneTo({ "kzaloz oglowie kucowi", "kprzyczep wodze kucowi", "kchwyc kuca" }), "trzy komendy i koniec")
ok(tekstEkranu():find("prowadzisz kuca - pojdzie za Toba", 1, true) ~= nil, "  podsumowanie: prowadzisz")
rowne(K.stan.prowadzisz, true, "  stan: prowadzisz kuca")
wyczysc()
komenda("prowadz")
odpowiedz(ZAKLADASZ)
odpowiedz(PRZYCZEPIASZ)
odpowiedz(CHWYC_KOGO)
ok(K.seria == nil and tekstEkranu():find("STOP", 1, true) ~= nil
   and tekstEkranu():find("nie chwycilem kuca (Chwyc kogo?)", 1, true) ~= nil,
   "'Chwyc kogo?' - STOP i dlaczego")

-- ===========================================================================
print("\n-- pierwszy raz w grze (log 20:40): bez wozu i z uprzeza juz na kucu --")
-- ===========================================================================
-- fiz. 420-431: oglowie i wodze weszly, a na zaprzeganie "Erm... Slucham?"
-- (wozu nie bylo) - dawniej "juz zaprzegniety?" i mimo to "wejdz na woz".
wyczysc()
komenda("zaprzeg")
odpowiedz(ZAKLADASZ)
odpowiedz(PRZYCZEPIASZ)
rowne(wyslane[3], "zaprzegnij kuca do wozu", "oglowie i wodze - zaprzegnij")
odpowiedz(SLUCHAM)
rowne(#wyslane, 3, "'Erm... Slucham?' na zaprzeganie przerywa - 'wejdz na woz' NIE idzie")
e = tekstEkranu()
ok(K.seria == nil and e:find("STOP", 1, true) ~= nil, "  STOP w podsumowaniu")
ok(e:find("nie ma tu wozu?", 1, true) ~= nil, "  ...'nie ma tu wozu?'")
ok(e:find("juz zaprzegniety?", 1, true) == nil, "  ...a nie 'juz zaprzegniety?'")
rowne(#timery, 0, "  zadnych wiszacych timerow")
-- To samo przy samym wsiadaniu (kuc zaprzegniety gdzie indziej).
wyczysc()
komenda("zaprzeg")
odpowiedz(ZAKLADASZ)
odpowiedz(PRZYCZEPIASZ)
odpowiedz(ZAPRZEGASZ)
rowne(wyslane[4], "wejdz na woz", "po zaprzeganiu - wejdz na woz")
odpowiedz(SLUCHAM)
ok(K.seria == nil and tekstEkranu():find("nie wsiadlem - gra nie zrozumiala", 1, true) ~= nil,
   "'Erm... Slucham?' na wsiadanie: 'nie wsiadlem' i koniec serii")
-- Na oglowie "Erm... Slucham?" nie jest odmowa (zostaje cisza i dalej).
wyczysc()
komenda("zaprzeg")
odpowiedz(SLUCHAM)
rowne(#wyslane, 1, "'Erm... Slucham?' przy oglowiu nie pcha serii")
tyknij(K.CZEKAJ_S + 0.1)
rowne(wyslane[2], "kprzyczep wodze kucowi", "  ...po ciszy - wodze, jak zawsze")
K.stop()
-- Bez serii: nic.
wyczysc()
linia(SLUCHAM)
rowne(#wyslane, 0, "'Erm... Slucham?' bez serii nic nie robi")
rowne(tekstEkranu():find("(kuc)", 1, true), nil, "  ...ani nic nie pisze")

-- fiz. 434-443: oglowie i wodze juz na kucu, chwytanie udane - dawniej
-- pomaranczowe "koniec" mimo, ze wszystko poszlo.
wyczysc()
komenda("prowadz")
odpowiedz(ZALOZ_CO)
odpowiedz(PRZYCZEP_CO)
rowne(wyslane[3], "kchwyc kuca", "'Zaloz co komu?', 'Przyczep co komu?' - i tak chwyta")
odpowiedz(CHWYTASZ)
e = tekstEkranu()
ok(K.seria == nil and e:find("gotowe:", 1, true) ~= nil, "chwytanie udane - podsumowanie 'gotowe' (zielone)")
ok(e:find("oglowie juz bylo na kucu; wodze juz byly przyczepione; prowadzisz kuca", 1, true) ~= nil,
   "  ...'oglowie juz bylo', 'wodze juz byly', 'prowadzisz kuca'")
ok(e:find("pewnie juz je ma", 1, true) == nil, "  ...bez 'gra nie przyjela'")

-- ===========================================================================
print("\n-- kuc pusc --")
-- ===========================================================================
wyczysc()
komenda("pusc")
ok(wyslaneTo({ "kpusc kuca" }), "jedna komenda: kpusc kuca")
odpowiedz(PUSZCZASZ)
ok(K.seria == nil and tekstEkranu():find("gotowe: kuc puszczony", 1, true) ~= nil, "  gotowe: kuc puszczony")
rowne(K.stan.prowadzisz, false, "  stan: nie prowadzisz")

-- ===========================================================================
print("\n-- 'W tej chwili wykonujesz inna czynnosc' --")
-- ===========================================================================
wyczysc()
komenda("pusc")
linia(ZAJETY)
rowne(#wyslane, 1, "zajety: od razu nic nie wysyla")
tyknij(K.ZAJETY_S + 0.01)
ok(wyslaneTo({ "kpusc kuca", "kpusc kuca" }), "po " .. K.ZAJETY_S .. " s ta sama komenda jeszcze raz")
odpowiedz(PUSZCZASZ)
ok(K.seria == nil and tekstEkranu():find("gotowe", 1, true) ~= nil, "  ...i gotowe")
wyczysc()
komenda("pusc")
for _ = 1, K.ZAJETY_PROB + 1 do
  linia(ZAJETY)
  tyknij(K.ZAJETY_S + 0.01)
end
rowne(#wyslane, K.ZAJETY_PROB + 1, "najwyzej " .. K.ZAJETY_PROB .. " ponowienia")
ok(K.seria == nil and tekstEkranu():find("gra zajeta inna czynnoscia", 1, true) ~= nil, "  potem STOP: gra zajeta")
-- Cudze "zajety" w odstepie miedzy krokami (nie czekamy wtedy na odpowiedz)
wyczysc()
komenda("prowadz")
linia(ZAKLADASZ)
linia(ZAJETY)
tyknij(K.ODSTEP_S + 0.01)
rowne(wyslane[2], "kprzyczep wodze kucowi", "'zajety' w odstepie miedzy krokami - nie dotyczy nas, idziemy dalej")
rowne(#wyslane, 2, "  ...bez powtorki oglowia")
K.stop()

-- ===========================================================================
print("\n-- kuc stop i druga seria w trakcie --")
-- ===========================================================================
wyczysc()
komenda("zaprzeg")
komenda("prowadz")
rowne(#wyslane, 1, "druga seria w trakcie pierwszej nic nie wysyla")
ok(tekstEkranu():find("juz robie: zaprzegam kuca", 1, true) ~= nil, "  ...i mowi, co juz robi")
komenda("stop")
ok(K.seria == nil and tekstEkranu():find("przerwane (kuc stop)", 1, true) ~= nil, "kuc stop przerywa")
tyknij(10)
rowne(#wyslane, 1, "  po stop nic juz nie idzie")
rowne(#timery, 0, "  ...i nie wisi zaden timer")
wyczysc()
komenda("stop")
ok(tekstEkranu():find("nic teraz nie robie", 1, true) ~= nil, "kuc stop bez serii: 'nic teraz nie robie'")

-- ===========================================================================
print("\n-- komendy wpisane recznie: tylko stan --")
-- ===========================================================================
K.stan = {}
wyczysc()
linia(ZAKLADASZ)
linia(PRZYCZEPIASZ)
linia(CHWYTASZ)
linia(ZA_TOBA)
rowne(#wyslane, 0, "bez serii odpowiedzi nic nie wysylaja")
rowne(tekstEkranu():find("(kuc)", 1, true), nil, "  ...ani nic nie wypisuja")
ok(K.stan.oglowie and K.stan.wodze and K.stan.prowadzisz, "  ...ale stan widzi oglowie, wodze i prowadzenie")
rowne(K.stan.kuc, "Wlochaty krepy kuc", "  nazwa kuca z 'przybywa za toba'")
-- spozniona odpowiedz na inny krok niz czekajacy nie pcha serii
wyczysc()
komenda("zaprzeg")
odpowiedz(ZAKLADASZ)
odpowiedz(ZAKLADASZ)
rowne(#wyslane, 2, "druga 'Zakladasz' (czekamy na wodze) nie przeskakuje kroku")
K.stop()
-- prompt doklejony z przodu
wyczysc()
komenda("pusc")
odpowiedz("> " .. PUSZCZASZ)
ok(K.seria == nil and tekstEkranu():find("gotowe", 1, true) ~= nil, "odpowiedz z doklejonym promptem '> '")

-- ===========================================================================
print("\n-- bramka najemnika --")
-- ===========================================================================
-- Linie w oknie rozkazu ("Rozkazujesz Gorzomowi: ...") sa JEGO odpowiedziami.
wyczysc()
komenda("zaprzeg")
linia("Rozkazujesz Gorzomowi: kzaloz oglowie kucowi.")
linia(ZAKLADASZ)
tyknij(K.ODSTEP_S + 0.01)
rowne(#wyslane, 1, "'Zakladasz ...' w oknie rozkazu - to najemnik, seria czeka dalej")
linia("")
odpowiedz(ZAKLADASZ)
rowne(wyslane[2], "kprzyczep wodze kucowi", "  ...a moje 'Zakladasz' ja pcha")
K.stop()

-- ===========================================================================
print("\n-- gdzie stoi woz --")
-- ===========================================================================
-- 2026-10-07#10-32-27, fiz. 61: zjechales na Glowna aleje i zszedles.
gmcpLokacja(70042, "Glowna aleja w Ereborze", "Erebor")
K.stan.naWozie = true
wyczysc()
linia(SCHODZISZ)
rowne(#wyslane, 0, "'Schodzisz z ... wozu' nic nie wysyla")
rowne(K.stan.naWozie, false, "  stan: nie na wozie")
rowne(K.miejsceWozu and K.miejsceWozu.nazwa, "Glowna aleja w Ereborze", "  woz zostal na Glownej alei")
local w = K.baza:jeden{ klucz = "woz_nazwa" }
rowne(w and w.wartosc, "Glowna aleja w Ereborze", "  ...trwale (baza)")
w = K.baza:jeden{ klucz = "woz_obszar" }
rowne(w and w.wartosc, "Erebor", "  ...z obszarem")
-- linie, ktore lapie tez cos innego: kuc za wozem, mrugniecie
wyczysc()
komenda("pusc")
odpowiedz("Puszczasz oko do Gorzoma.")
ok(K.seria ~= nil, "'Puszczasz oko do ...' to nie kuc - seria czeka dalej")
K.stop()

-- ===========================================================================
print("\n-- karta, spis komend, nieznane slowo --")
-- ===========================================================================
wyczysc()
komenda()
local ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("KUC I WOZ"), 1, true) ~= nil, "'kuc' rysuje karte")
ok(ekran:find("kzaloz oglowie kucowi", 1, true) ~= nil, "  karta pokazuje komendy gry")
ok(ekran:find("Glowna aleja w Ereborze (Erebor)", 1, true) ~= nil, "  ...i gdzie stoi woz")
ok(ekran:find("prowadzisz kuca", 1, true) ~= nil, "  ...i stan")
ok(ekran:find("Wyprzegania", 1, true) ~= nil, "  ...i czego jeszcze nie umiem")
local wpis
for _, k in ipairs(wl.komendy or {}) do if k.komenda == "kuc" then wpis = k end end
ok(wpis ~= nil, "indra-pomoc: 'kuc' w spisie")
rowne(wpis and #wpis.podkomendy, 4, "  ...z czterema podkomendami")
local ukryty = false
for _, k in ipairs(wl.komendy or {}) do if k.komenda:find("|", 1, true) then ukryty = true end end
ok(not ukryty, "  drugi alias ('kuc [slowo]') nie dubluje sie w spisie")

-- ===========================================================================
print("\n-- stan z 'ob woz' i ze spisu lokacji --")
-- ===========================================================================
-- 2026-10-07#08-30-24 fiz. 3594, #10-32-27 fiz. 1084 i 1198
K.stan = {}
linia("Prosty drewniany woz jest niezaprzegniety.")
rowne(K.stan.zaprzezony, false, "'... woz jest niezaprzegniety.' - stan: nie")
linia("Woz zaprzegniety jest w wlochatego krepego kuca.")
rowne(K.stan.zaprzezony, true, "'Woz zaprzegniety jest w ...' - stan: tak")
linia("Prosty drewniany woz na ktorym siedzisz.")
rowne(K.stan.naWozie, true, "'... woz na ktorym siedzisz.' - na wozie")

-- ===========================================================================
print("\n-- praca przy wozie i w kopalni nie pcha serii --")
-- ===========================================================================
-- Linie z popoludnia 07.10 (2026-10-07#10-32-27): bale na woz, kucie w kopalni.
wyczysc()
komenda("pusc")
for _, l in ipairs({
  "Szesc drewnianych bali, malutka sosna i prosty drewniany woz zaprzegniety w wlochatego krepego kuca.",  -- fiz. 714
  "Bierzesz cztery drewniane bale.",                                                                         -- fiz. 719
  "> Wkladasz cztery drewniane bale do prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.", -- fiz. 720
  "Bierzesz drewniany bal z prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.",            -- fiz. 1258
  "Zaczynasz kuc na zachod.",                                                                                -- fiz. 1215
  "Prosty drewniany woz zawiera wiele drewnianych bali.",                                                    -- fiz. 1085
}) do linia(l) end
tyknij(K.ODSTEP_S + 0.01)
ok(K.seria ~= nil and #wyslane == 1, "bale, kucie i opis wozu nie udaja odpowiedzi na kpusc")
K.stop()

-- ===========================================================================
print("\n-- miejsce wozu przezywa reload --")
-- ===========================================================================
assert(loadfile(BASE .. "/modules/kuc.lua"))()(wl)
rowne(wl.kuc.miejsceWozu and wl.kuc.miejsceWozu.nazwa, "Glowna aleja w Ereborze",
      "po ponownym zaladowaniu modulu woz dalej stoi na Glownej alei")

-- ===========================================================================
print("\n-- wzorce, ktorych zaslepka nie umiala ocenic --")
-- ===========================================================================
local n = 0
for nazwa, wz in pairs(nieocenione) do
  if nazwa:find("^kuc%-") then n = n + 1; print("  (poza zaslepka) " .. nazwa .. ": " .. wz) end
end
rowne(n, 0, "wszystkie wzorce kuc-* ocenione przez zaslepke")

-- ===========================================================================
-- Podsumowanie
-- ===========================================================================
print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY KUCA ZALICZONE")
