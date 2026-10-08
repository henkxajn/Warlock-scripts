-- Test wymiany peknietej broni (modules/bron.lua) i alarmu "pekniecie"
-- (modules/alarmy.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. Twoja bron peka -> trzy komendy w tej kolejnosci: "odloz zlamane
--      bronie", "wez miecz z plecaka", "dobadz miecza";
--   2. odpowiedzi gry -> jeden wiersz podsumowania: wymieniony / BRAK zapasu /
--      wziety, ale nie dobyty; bez odpowiedzi - po B.CZEKAJ_S;
--   3. bron najemnika i moba ("dzierzona przez X") -> nic nie wysylamy;
--   4. "bron wyl" -> nic nie wysylamy, a alarm krzyczy jak dawniej;
--      "bron wl" -> alarm tylko koloruje TWOJA bron (wymiana juz idzie);
--   5. alarm: Twoja bron i najemnika TAK, moba NIE (dawny wzorzec lapal tylko
--      cudza bron - 5 Twoich peknietych broni w logach przeszlo bez echa);
--   6. bramka najemnika ("Dobywasz swej szabli." po rozkazie to nie Ty),
--      druga bron pekla w trakcie wymiany, tarcza nie uruchamia wymiany;
--   7. trwalosc ustawienia, komendy, karta.
-- Linie z gry przepisane doslownie z logow 2026-09-14 .. 2026-10-05
-- (tools/rozwin_log.py); numer w komentarzu = linia fizyczna logu.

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
local podswietlone = 0
function selectCurrentLine() end
function setFgColor() podswietlone = podswietlone + 1 end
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
                     "najemnik.lua", "alarmy.lua", "bron.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end
local B, A, W = wl.bron, wl.alarmy, wl.widok
ok(B ~= nil, "modul wystawia wl.bron")

local function tekstEkranu() return (table.concat(wypisane):gsub("<[^>]+>", "")) end
local function wyczysc() wypisane = {}; wyslane = {}; podswietlone = 0 end

-- Linia z gry przez WSZYSTKIE zarejestrowane triggery, jak w Mudlecie (kazdy,
-- ktory pasuje, a nie tylko pierwszy). Wzorce spoza podzbioru zaslepki
-- (lookahead w alarmie) - bez lookaheadu; sam wzorzec alarmu sprawdza
-- tools/sprawdz_wzorce.py, a odsiew moba - osobna asercja nizej.
local function linia(tekst)
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      local wz = p[2]
      local wynik = wl.pasuje("regex", wz, tekst)
      if wynik == nil then
        wz = wz:gsub("%(%?![^)]*%)", ""):gsub("%.%*%?", ".*"):gsub("%(%?:a|aja%)", "a")
        wynik = wl.pasuje("regex", wz, tekst)
        -- lookahead alarmu: "dzierzon... przez <mala litera>" = mob
        if wynik and t.name == "alarm-pekniecie" and tekst:find(" dzierzon[aeoy] przez %l") then wynik = false end
      end
      if wynik == true then
        local m = rex_pcre.new(wz):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
  _G.matches = nil
end

local KOMENDY = { "odloz zlamane bronie", "wez miecz z plecaka", "dobadz miecza" }
local function wyslaneTo(lista)
  if #wyslane ~= #lista then return false end
  for i, k in ipairs(lista) do if wyslane[i] ~= k then return false end end
  return true
end

-- Linie z gry (doslownie)
-- 2026-10-04#07-14-31, fiz. 97557 / 105273 / 105294 / 105302
local PEKA_MIECZ = "Dlugi lsniacy miecz otoczony wyrazna czarna poswiata peka!!!"
local ODLOZONY   = "Odkladasz dlugi lsniacy zlamany miecz otoczony wyrazna czarna poswiata."
local WZIETY     = "Bierzesz dlugi lsniacy miecz otoczony wyrazna czarna poswiata z otwartego skorzanego mocnego plecaka."
local DOBYTY     = "Dobywasz prawa reka dlugiego lsniacego miecza otoczonego wyrazna czarna poswiata."
-- 2026-10-04#07-14-31, fiz. 112130 (ostrze w lewej rece) / 121297
local PEKA_OSTRZE = "Lodowate blyszczace ostrze otoczone wyrazna teczowa poswiata peka!!!"
local OSTRZE_ODL  = "Odkladasz lodowate blyszczace zlamane ostrze otoczone wyrazna teczowa poswiata."
-- 2026-09-11#20-20-56, fiz. 7125 (najemnik) / 2026-10-02#08-35-07, fiz. 10150 (mob)
local PEKA_NAJEMNIK = "Czarna ciezka szabla dzierzona przez Gorzoma peka!!!"
local PEKA_MOB      = "Miecz dzierzony przez goblina peka!!!"
-- 2026-10-05#17-48-17, fiz. 7996 (mob z dluga nazwa)
local PEKA_MOB2     = "Stalowy skorodowany topor dzierzony przez silnego pobliznionego goblina peka!!!"

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
for _, n in ipairs({ "bron-peka", "bron-odkladasz", "bron-bierzesz", "bron-dobywasz",
                     "bron-juz-dzierzysz", "bron-nie-dobyl", "alarm-pekniecie" }) do
  ok(nazwy[n] ~= nil, "trigger " .. n)
end
ok(nazwy["bron-peka"] and not nazwy["bron-peka"].obserwator, "bron-peka WYSYLA komendy - nie jest obserwatorem")
ok(nazwy["bron-dobywasz"] and nazwy["bron-dobywasz"].obserwator == true, "triggery odpowiedzi tylko czytaja (obserwatory)")
ok(aliasy["^bron$"] ~= nil and aliasy["^bron (wl|wyl)$"] ~= nil, "komendy: bron, bron wl|wyl")
rowne(B.ust.auto, true, "domyslnie wymiana WLACZONA (o to byla prosba)")
for i, k in ipairs(KOMENDY) do rowne(B.KOMENDY[i], k, "komenda " .. i) end

-- ===========================================================================
print("\n-- rozbior linii 'peka!!!' --")
-- ===========================================================================
local r = B.rozbierz(PEKA_MIECZ)
ok(r and r.moja and r.nazwa == "Dlugi lsniacy miecz otoczony wyrazna czarna poswiata", "Twoja bron: sama nazwa")
r = B.rozbierz("> " .. PEKA_OSTRZE)
ok(r and r.moja, "Twoja bron z doklejonym promptem")
r = B.rozbierz(PEKA_NAJEMNIK)
ok(r and not r.moja and r.czyja == "Gorzoma" and r.nazwa == "Czarna ciezka szabla", "bron najemnika: 'dzierzona przez Gorzoma'")
r = B.rozbierz("Czarna mistyczna szabla otoczona nikla czarna poswiata dzierzona przez Gorzoma peka!!!")
ok(r and not r.moja, "bron najemnika z poswiata przed 'dzierzona'")
r = B.rozbierz(PEKA_MOB2)
ok(r and not r.moja and r.czyja == "silnego pobliznionego goblina", "bron moba: 'dzierzony przez silnego pobliznionego goblina'")
ok(B.rozbierz("6 Z trudem gleboko tniesz zwinnego pobliznionego hobgoblina lodowatym blyszczacym ostrzem otoczonym wyrazna niebieska poswiata trafiajac w prawe ramie, zmrozone cialo peka.") == nil,
   "'zmrozone cialo peka.' (zywiolak w walce) to nie pekniecie broni")
ok(B.czyBron("Dlugi lsniacy miecz otoczony wyrazna czarna poswiata"), "miecz to bron")
ok(B.czyBron("Kunsztowny zielonkawy espadon otoczony nikla brazowa poswiata"), "espadon to bron")
ok(not B.czyBron("Stalowa owalna tarcza"), "tarcza to nie bron")
-- Oskard gornika (log 2026-10-07: "Trzymasz oburacz stalowy dlugi oskard.")
-- peknietego w kopalni nie zastepujemy mieczem z plecaka.
ok(not B.czyBron("Stalowy dlugi oskard"), "oskard (narzedzie gornika) to nie bron do wymiany na miecz")

-- ===========================================================================
print("\n-- Twoj miecz peka: wymiana --")
-- ===========================================================================
wyczysc()
linia(PEKA_MIECZ)
ok(wyslaneTo(KOMENDY), "trzy komendy, w tej kolejnosci: " .. table.concat(wyslane, " / "))
ok(tekstEkranu():find("pekl Dlugi lsniacy miecz", 1, true) ~= nil, "mowi, co peklo i co robi")
ok(tekstEkranu():find("BRON PEKLA", 1, true) == nil, "alarm NIE krzyczy 'sprawdz, czym walczysz' - wymiana juz idzie")
ok(podswietlone > 0, "  ...ale linie koloruje")
ok(B.wymiana ~= nil, "wymiana trwa")
wyczysc()
linia(ODLOZONY)
linia(WZIETY)
linia(DOBYTY)
ok(B.wymiana == nil, "po 'Dobywasz ...' wymiana zakonczona od razu")
ok(tekstEkranu():find("wymieniony", 1, true) ~= nil, "podsumowanie: wymieniony")
ok(tekstEkranu():find("w prawej rece: dlugi lsniacy miecz", 1, true) ~= nil, "  ...w ktorej rece i co (nazwa z 'Bierzesz')")
rowne(B.licznik.wymian, 1, "licznik wymian")
rowne(#wyslane, 0, "po wymianie nic wiecej nie wysyla")
rowne(#timery, 0, "zadnych wiszacych timerow")

-- ===========================================================================
print("\n-- peka ostrze, w drugiej rece miecz (3 z 5 razy w logach) --")
-- ===========================================================================
-- Wlasnie tu "odloz miecz" byloby grozne: 'miecz' to cala klasa broni, a w
-- drugiej rece jest CALY dlugi lsniacy miecz. "odloz zlamane bronie" bierze
-- tylko zlamane.
wyczysc()
linia("> " .. PEKA_OSTRZE)
ok(wyslaneTo(KOMENDY), "ostrze: te same komendy")
ok(not (table.concat(wyslane, ";")):find("odloz miecz", 1, true), "  'odloz miecz' NIE idzie - polozyloby miecz z drugiej reki")
linia(OSTRZE_ODL)
-- zapasu nie ma (log 04.10: po drugim pekniecu plecak byl bez broni);
-- odpowiedz na wez i na dobadz (dobywa juz trzymany miecz)
linia("Wez co?")
linia("Juz dzierzysz dlugi lsniacy miecz otoczony wyrazna czarna poswiata.")
ok(B.wymiana == nil, "'Juz dzierzysz' konczy wymiane")
ok(tekstEkranu():find("nie ma zapasowego miecza", 1, true) ~= nil, "BRAK zapasu mowi glosno")
rowne(B.licznik.bezZapasu, 1, "licznik 'bez zapasu'")

-- ===========================================================================
print("\n-- cudza bron: nic nie wysylamy --")
-- ===========================================================================
wyczysc()
linia(PEKA_NAJEMNIK)
rowne(#wyslane, 0, "szabla najemnika: zadnej komendy")
ok(tekstEkranu():find("BRON PEKLA", 1, true) ~= nil, "  ...ale alarm krzyczy (to bron najemnika)")
wyczysc()
linia(PEKA_MOB)
linia(PEKA_MOB2)
rowne(#wyslane, 0, "bron moba: zadnej komendy")
rowne(podswietlone, 0, "  ...i alarm sie NIE zapala (pekniety miecz moba to dobra wiadomosc)")
ok(tekstEkranu():find("BRON PEKLA", 1, true) == nil, "  ...ani nie krzyczy")
rowne(B.licznik.cudzych, 3, "licznik cudzych peknietych")

-- ===========================================================================
print("\n-- bez odpowiedzi gry: podsumowanie po czasie --")
-- ===========================================================================
wyczysc()
linia(PEKA_MIECZ)
tyknij(B.CZEKAJ_S - 1)
ok(B.wymiana ~= nil, "przed czasem dalej czeka")
linia(ODLOZONY)
linia(WZIETY)
tyknij(1.5)
ok(B.wymiana == nil, "po " .. B.CZEKAJ_S .. " s podsumowanie mimo braku 'Dobywasz'")
ok(tekstEkranu():find("ale nie dobyty", 1, true) ~= nil, "  wziety, ale nie dobyty")
ok(tekstEkranu():find("/dob", 1, true) ~= nil, "  ...i podpowiada Twoj alias /dob")

-- "Nie masz wolnej reki" (2026-09-17, fiz. 2070 okolice) - odpowiedz na dobadz
wyczysc()
linia(PEKA_MIECZ)
linia(ODLOZONY)
linia(WZIETY)
linia("Nie masz wolnej reki, w ktora moglbys dobyc zielonkawego starozytnego miecza otoczonego nikla brazowa poswiata.")
ok(B.wymiana == nil and tekstEkranu():find("Nie masz wolnej reki", 1, true) ~= nil,
   "'Nie masz wolnej reki' konczy wymiane i mowi dlaczego")
wyczysc()
linia(PEKA_MIECZ)
linia("Odloz co?")
linia(WZIETY)
linia("Dobadz czego?")
ok(B.wymiana == nil and tekstEkranu():find("zlamany nie odlozony", 1, true) ~= nil,
   "'Odloz co?' - podsumowanie mowi, ze zlamany zostal")

-- ===========================================================================
print("\n-- bron magiczna mowi po swojemu --")
-- ===========================================================================
-- 2026-09-17#11-46-46, fiz. 2070; 2026-09-14#21-10-36, fiz. 1071
wyczysc()
linia(PEKA_MIECZ)
linia(ODLOZONY)
linia("Bierzesz zielonkawy starozytny miecz otoczony nikla brazowa poswiata z otwartego skorzanego mocnego plecaka.")
linia("> Kiedy dobywasz zielonkawego starozytnego miecza otoczonego nikla brazowa poswiata widzisz jak jezyk weza delikatnie sie porusza, w swojej glowie slyszysz cichutkie syczenie.")
ok(B.wymiana == nil and tekstEkranu():find("wymieniony", 1, true) ~= nil, "'Kiedy dobywasz ...' tez znaczy dobyty")
ok(tekstEkranu():find("w rece: zielonkawy starozytny miecz", 1, true) ~= nil, "  ...z nazwa z 'Bierzesz'")
wyczysc()
linia(PEKA_MIECZ)
linia(WZIETY)
linia("Czujesz glod, nienasycone pragnienie istoty zamieszkujacej w sercach swych wrogow. Niepisana chec pozarcia dusz, wszelkich dusz. Uczucie to zalega w twym sercu kiedy dobywasz tego miecza.")
ok(B.wymiana == nil and tekstEkranu():find("wymieniony", 1, true) ~= nil, "'... kiedy dobywasz tego miecza.' tez")
-- "wydobywasz" to nie "dobywasz"
wyczysc()
linia(PEKA_MIECZ)
linia("Wydobywasz z siebie gluchy jek.")
ok(B.wymiana ~= nil, "'Wydobywasz' nie konczy wymiany")
tyknij(B.CZEKAJ_S + 1)

-- ===========================================================================
print("\n-- bramka najemnika: jego 'Dobywasz' to nie Twoje --")
-- ===========================================================================
-- 2026-10-04#07-14-31, fiz. 106723-106724
wyczysc()
linia(PEKA_MIECZ)
linia(ODLOZONY)
linia(WZIETY)
linia("Rozkazujesz Gorzomowi: dobadz szabli.")
linia("Dobywasz kutej dziwerowanej szabli.")
ok(B.wymiana ~= nil, "'Dobywasz kutej dziwerowanej szabli.' po rozkazie - to najemnik, wymiana trwa")
linia("Juz dzierzysz kuta dziwerowana szable.")
ok(B.wymiana ~= nil, "  'Juz dzierzysz ...' w oknie rozkazu - tez najemnik")
linia("")
linia(DOBYTY)
ok(B.wymiana == nil and tekstEkranu():find("wymieniony", 1, true) ~= nil, "  ...a moje 'Dobywasz' ja konczy")

-- ===========================================================================
print("\n-- dwie bronie pekaja naraz --")
-- ===========================================================================
wyczysc()
linia(PEKA_MIECZ)
linia(PEKA_OSTRZE)
rowne(#wyslane, 3, "druga bron w trakcie wymiany: jeszcze nic nie wysyla")
linia(ODLOZONY)
linia(WZIETY)
linia(DOBYTY)
rowne(#wyslane, 6, "po pierwszej wymianie - druga runda tych samych komend")
ok(B.wymiana ~= nil, "  ...i czeka na jej odpowiedzi")
linia(OSTRZE_ODL)
linia("Bierzesz lodowate blyszczace ostrze otoczone wyrazna teczowa poswiata z otwartego skorzanego mocnego plecaka.")
linia("Dobywasz lewa reka lodowatego blyszczacego ostrza otoczonego wyrazna teczowa poswiata.")
ok(B.wymiana == nil and tekstEkranu():find("w lewej rece: lodowate blyszczace ostrze", 1, true) ~= nil,
   "druga wymiana: ostrze w lewej rece")
rowne(#wyslane, 6, "  ...i koniec, bez trzeciej rundy")

-- ===========================================================================
print("\n-- tarcza nie uruchamia wymiany --")
-- ===========================================================================
-- Linia ZMYSLONA (tarcza w logach nie pekla) - tylko na ksztalt Twojej broni.
wyczysc()
linia("Stalowa owalna tarcza peka!!!")
rowne(#wyslane, 0, "tarcza: zadnej komendy")
ok(tekstEkranu():find("BRON PEKLA", 1, true) ~= nil, "  ...alarm zostaje (B.przejmie = false)")

-- ===========================================================================
print("\n-- poza wymiana odpowiedzi nic nie robia --")
-- ===========================================================================
wyczysc()
linia(ODLOZONY)
linia(WZIETY)
linia(DOBYTY)
linia("Juz dzierzysz dlugi lsniacy miecz otoczony wyrazna czarna poswiata.")
rowne(#wyslane, 0, "zwykle 'Odkladasz/Bierzesz/Dobywasz' nic nie wysylaja")
rowne(tekstEkranu():find("(bron)", 1, true), nil, "  ...ani nic nie wypisuja")

-- ===========================================================================
print("\n-- bron wyl / bron wl --")
-- ===========================================================================
_G.matches = { "bron wyl", "wyl" }
wyczysc()
aliasy["^bron (wl|wyl)$"]()
rowne(B.ust.auto, false, "'bron wyl' wylacza")
local w = B.ustawienia:jeden{ klucz = "auto" }
rowne(w and w.wartosc, "0", "  ...trwale (baza)")
wyczysc()
linia(PEKA_MIECZ)
rowne(#wyslane, 0, "wylaczona: pekniecie nic nie wysyla")
ok(tekstEkranu():find("BRON PEKLA", 1, true) ~= nil, "  ...a alarm krzyczy jak dawniej")
_G.matches = { "bron wl", "wl" }
aliasy["^bron (wl|wyl)$"]()
rowne(B.ust.auto, true, "'bron wl' wlacza")
_G.matches = nil

-- ===========================================================================
print("\n-- karta --")
-- ===========================================================================
wyczysc()
aliasy["^bron$"]()
local ekran = tekstEkranu()
ok(ekran:find(W.rozstrzel("BRON"), 1, true) ~= nil, "'bron' rysuje karte")
ok(ekran:find("odloz zlamane bronie", 1, true) ~= nil, "  karta pokazuje komendy")
ok(ekran:find("wymienione", 1, true) ~= nil, "  ...i liczniki sesji")
ok(ekran:find("Dlugi lsniacy miecz", 1, true) ~= nil, "  ...i ostatnie pekniecia")
local wSpisie = false
for _, k in ipairs(wl.komendy or {}) do if k.komenda == "bron" then wSpisie = true end end
ok(wSpisie, "indra-pomoc: 'bron' w spisie")

-- ===========================================================================
-- Podsumowanie
-- ===========================================================================
print("")
if #failures > 0 then
  print("NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY BRONI ZALICZONE")
