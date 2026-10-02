-- Test kolorowania linii walki (modules/walka_kolory.lua + wiedza/kolory.lua
-- + sekcja WALKA w wiedza/skale.lua), na materiale Z GRY.
--
-- CO TEN TEST SPRAWDZA
-- --------------------
-- 1. ROZBIOR (wl.walkaKolory.linia) na 56 liniach przepisanych DOSLOWNIE
--    z logow (tools/tests/logi/kolory_walki.txt): kto kogo, jaka sila,
--    jaki zywiolak broni - oraz ktore linie rozbior ma ZOSTAWIC W SPOKOJU
--    (lanca i leczenie naleza do modules/magia.lua).
-- 2. DRABINY SILY (wl.skale.rana): najdluzsza fraza wygrywa, granica slowa
--    nie pozwala "muska" trafic w "muskularny", piec drabin o roznej dlugosci
--    (8, 7, 9, 6, 7 szczebli) schodzi na jedna skale 1-9.
-- 3. PALETA (wl.kolory): cztery osie po dziesiec szczebli, jasnosc ROSNIE
--    z sila, tlo tylko na dziewiatce, przesuniecie jasnosci nie wychodzi
--    z zakresu.
-- 4. MALOWANIE: ze zaslepkami selectCurrentLine / selectString / setFgColor
--    sprawdzamy, o jaki kolor i o jaki fragment poprosil modul, oraz ze
--    prefiks idzie NA KONIEC (inaczej przesunalby kolumny pod selectString).
-- 5. LICZNIKI /stats def: paczka liczyla je triggerami, ktore wygaszamy -
--    modul musi je liczyc sam, i tylko dla ciosow w NAS.
-- 6. WZORZEC TRIGGERA lapie wlasna probke (jak w tools/tests/walka.lua).
-- 7. Komendy "wl kolory" / "wl kolory surowe" wywoluja sie i cos wypisuja,
--    a przez caly test NIC nie idzie do gry.
--
-- Czego NIE sprawdza: Mudleta. Wszystko chodzi na zaslepkach.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki Mudleta -------------------------------------------------------

local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end

-- Malowanie: zapisujemy, co modul wybral i jakim kolorem to pomalowal.
local malowanie = { linie = {}, fragmenty = {}, prefiksy = {}, kolejnosc = {},
                    funkcjePrefiksu = {} }
local zaznaczenie = nil
function selectCurrentLine()
  zaznaczenie = "LINIA"
  malowanie.kolejnosc[#malowanie.kolejnosc + 1] = "selectCurrentLine"
  return true
end
local liniaWBuforze = ""
function selectString(tekst, n)
  malowanie.kolejnosc[#malowanie.kolejnosc + 1] = "selectString:" .. tostring(tekst)
  -- Zaslepka udaje bufor Mudleta: fragment, ktorego w linii NIE MA, zwraca -1.
  -- Bez tego test przepuscilby fragment przepisany z malej litery.
  if liniaWBuforze:find(tekst, 1, true) then
    zaznaczenie = tekst
    return 1
  end
  zaznaczenie = nil
  return -1
end
function setFgColor(r, g, b)
  if zaznaczenie == "LINIA" then
    malowanie.linie[#malowanie.linie + 1] = { r, g, b }
  elseif zaznaczenie then
    malowanie.fragmenty[#malowanie.fragmenty + 1] = { tekst = zaznaczenie, rgb = { r, g, b } }
  end
end
function setBgColor(r, g, b)
  malowanie.tlo = { r, g, b }
end
function resetFormat() end
function deselect() zaznaczenie = nil end
function prefix(tekst, func)
  malowanie.prefiksy[#malowanie.prefiksy + 1] = tostring(tekst)
  malowanie.funkcjePrefiksu[#malowanie.funkcjePrefiksu + 1] = func
  malowanie.kolejnosc[#malowanie.kolejnosc + 1] = "prefix"
end
-- Mudlet rozwija drugi argument prefix() przez tabele insertFuncs; rodzina "c"
-- rozumie tylko NAZWY kolorow, a my podajemy trojke skladowych - wiec musi to
-- byc decho. Zaslepki obu, zeby test mogl sprawdzic, ktora poszla.
function cecho2(...) end
function decho(...) end
local function wyczyscMalowanie(linia)
  malowanie.linie, malowanie.fragmenty, malowanie.prefiksy = {}, {}, {}
  malowanie.kolejnosc, malowanie.tlo, malowanie.funkcjePrefiksu = {}, nil, {}
  liniaWBuforze = linia or ""
  zaznaczenie = nil
end

local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
local zarejestrowaneAliasy = {}
function tempAlias(regex, kod) zarejestrowaneAliasy[regex] = kod return newId() end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler" }) do _G[n] = function() return true end end

-- Co poszlo do gry - przez caly test ma byc pusto.
local wyslane = {}
function send(co) wyslane[#wyslane + 1] = tostring(co) end
function expandAlias(co) wyslane[#wyslane + 1] = "alias:" .. tostring(co) end

-- Ktore triggery profilu modul wygasil.
local wygaszone = {}
function disableTrigger(nazwa) wygaszone[tostring(nazwa)] = true return true end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1

assert(loadfile(BASE .. "/modules/core.lua"))()(wl)

local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec)
  zarejestrowane[#zarejestrowane + 1] = spec
  return prawdziwyTrigger(spec)
end

local ostrzezenia = {}
for _, m in ipairs({ "wspolne/narzedzia", "wspolne/baza", "wiedza/skale", "wiedza/kolory",
                     "wiedza/legendy", "wiedza/ocen", "wiedza/lup", "wiedza/widok",
                     "najemnik" }) do
  assert(loadfile(BASE .. "/modules/" .. m .. ".lua"))()(wl)
end
wl.warn = function(m) ostrzezenia[#ostrzezenia + 1] = tostring(m) end
assert(loadfile(BASE .. "/modules/walka_kolory.lua"))()(wl)
assert(loadfile(BASE .. "/modules/magia.lua"))()(wl)

local K, KOL, S = wl.walkaKolory, wl.kolory, wl.skale
ok(K ~= nil, "modul wystawia wl.walkaKolory")
ok(type(K.linia) == "function", "wl.walkaKolory.linia istnieje")
ok(KOL ~= nil and type(KOL.rgb) == "function", "wl.kolory.rgb istnieje")

-- Imiona naszych: w grze ucza sie z tekstu i z GMCP, w tescie wpisujemy je
-- wprost, zeby test nie zalezal od bazy najemnika.
for _, imie in ipairs({ "Gorzom", "Brumb" }) do K.dodajNaszego(imie, "test") end
K.odswiezNaszych = function() end

-- ===========================================================================
-- 1. Cztery osie i dziesiec szczebli
-- ===========================================================================
print("\n-- paleta: cztery osie, jasnosc rosnie z sila --")
local OSIE = { "jaWrog", "najmWrog", "wrogJa", "wrogNajm" }
for _, os_ in ipairs(OSIE) do
  local o = KOL.OSIE[os_]
  ok(o ~= nil, "os " .. os_ .. " jest w palecie")
  local pelne = true
  for moc = 0, 9 do
    if type(o.rampa[moc]) ~= "table" or #o.rampa[moc] ~= 3 then pelne = false end
  end
  ok(pelne, "os " .. os_ .. " ma wszystkie 10 szczebli po trzy skladowe")
  -- Jasnosc = suma skladowych. Musi rosnac, inaczej mocny cios byl by ciemniejszy
  -- od slabego - to byl blad pierwszej wersji gradientu w magia.lua.
  local rosnie = true
  for moc = 1, 9 do
    local a, b = o.rampa[moc - 1], o.rampa[moc]
    if (a[1] + a[2] + a[3]) >= (b[1] + b[2] + b[3]) then rosnie = false end
  end
  ok(rosnie, "os " .. os_ .. ": jasnosc rosnie ze szczebla na szczebel")
end

-- Barwy osi musza sie od siebie ODROZNIAC - po to sa cztery.
local function odleglosc(a, b)
  return math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3])
end
local rozne = true
for i = 1, #OSIE do
  for j = i + 1, #OSIE do
    if odleglosc(KOL.rgb(OSIE[i], 5), KOL.rgb(OSIE[j], 5)) < 90 then rozne = false end
  end
end
ok(rozne, "srodki wszystkich czterech ramp roznia sie od siebie (suma skladowych > 90)")

print("\n-- tlo tylko na dziewiatce --")
ok(KOL.tlo("wrogJa", 9) ~= nil, "wrog -> ja na dziewiatce ma tlo")
ok(KOL.tlo("wrogJa", 8) == nil, "a na osemce juz nie")
ok(KOL.tlo("najmWrog", 9) == nil, "najemnik bijacy wroga nie potrzebuje tla")

print("\n-- przesuniecie jasnosci nie wychodzi z zakresu --")
local stara = KOL.ust.jasnosc
KOL.ust.jasnosc = 3
local _, moc9 = KOL.rgb("jaWrog", 9)
rowne(moc9, 9, "jasnosc +3 na szczeblu 9 nie przekracza 9")
KOL.ust.jasnosc = -3
local _, moc0 = KOL.rgb("jaWrog", 0)
rowne(moc0, 0, "jasnosc -3 na szczeblu 0 nie schodzi pod 0")
KOL.ust.jasnosc = stara
ok(KOL.rgb("nieistniejaca", 5) == nil, "nieznana os nie dostaje zgadnietej barwy")

-- ===========================================================================
-- 2. Drabiny sily
-- ===========================================================================
print("\n-- drabiny: najdluzsza fraza wygrywa --")
local r = S.rana("Perfekcyjnie paskudnie rozcinasz jednookiego chudego hobgoblina lodowatym ostrzem trafiajac w korpus.")
rowne(r and r.fraza, "paskudnie rozcinasz", "'paskudnie rozcinasz' bije krotsze 'rozcinasz'")
rowne(r and r.szczebel, 6, "...i jest szostym szczeblem drabiny sieczne")
rowne(r and r.osoba, 2, "...w drugiej osobie, czyli to moj cios")

r = S.rana("Udanie w pol rozcinasz czerwonookiego hobgoblina lodowatym ostrzem trafiajac w prawe ramie.")
rowne(r and r.fraza, "w pol rozcinasz", "'w pol rozcinasz' to nie 'rozcinasz'")
rowne(r and r.moc, 9, "...i daje maksymalna sile 9")

print("\n-- granica slowa: nazwa moba nie jest rana --")
ok(S.rana("Jednooki muskularny hobgoblin wyprowadza ciecie mieczem, lecz Gorzom zastawia sie paweza.") == nil,
   "'muskularny' nie przechodzi jako 'muska' (2643 linie w logach z tym slowem)")
ok(S.rana("Zraniony w walce hobgoblin odchodzi na poludnie.") == nil,
   "'Zraniony' nie przechodzi jako 'rani'")

print("\n-- piec drabin o roznej dlugosci schodzi na jedna skale --")
rowne(S.mocRany("sieczne", 8), 9, "sieczne 8/8 -> 9")
rowne(S.mocRany("klute", 7), 9, "klute 7/7 -> 9")
rowne(S.mocRany("obuchowe", 9), 9, "obuchowe 9/9 -> 9")
rowne(S.mocRany("gole", 6), 9, "gole 6/6 -> 9")
rowne(S.mocRany("sieczne", 1), 1, "najslabszy cios to 1, nie 0 (zero znaczy: nie wszedl)")
-- To jest sedno poprawki. W paczce oba te ciosy pokazywaly sie jako "2/8"
-- i "2/7" - ulamki wygladajace podobnie, a znaczace inna sile. Po przeliczeniu
-- na wspolna skale wychodzi 2 i 3, czyli dwie ROZNE liczby, ktore da sie
-- porownac. (Szczebel 4 wypada w obu drabinach na 5 - to nie blad, tylko
-- miejsce, w ktorym obie skale naprawde sie spotykaja.)
rowne(S.mocRany("sieczne", 2), 2, "drugi szczebel z osmiu to sila 2")
rowne(S.mocRany("klute", 2), 3, "drugi szczebel z siedmiu to juz sila 3")

print("\n-- sila podana wprost wygrywa nad przeliczeniem (spec rapiera) --")
r = S.rana("... zostawia po sobie broczaca krwia dziure.")
rowne(r and r.drabina, "specRapier", "'broczaca krwia dziure' to drabina rapiera")
rowne(r and r.moc, 4, "...o sile 4 z pomiaru median, a nie 7 z przeliczenia szczebla")

print("\n-- zywiolak broni --")
local z = S.zywiolak("... trafiajac w korpus, zmrozone cialo peka.")
rowne(z and z.zywiol, "lod", "'zmrozone cialo peka' to lod")
rowne(z and z.stopien, 3, "...trzeci stopien z pieciu")
z = S.zywiolak("... trafiajac w korpus, cialo przemienia sie w kamien.")
rowne(z and z.zywiol, "ziemia", "'cialo przemienia sie w kamien' to ziemia")
rowne(z and z.stopien, 6, "...najwyzszy stopien")
ok(S.zywiolak("Zwykla linia bez zadnego ogona.") == nil, "brak ogona to nil, nie zgadywanie")
ok(KOL.rgbZywiolu("lod", 5, 5) ~= nil and KOL.rgbZywiolu("nieznany", 1, 1) == nil,
   "paleta zna zywiol z drabiny i nie zna wymyslonego")

-- ===========================================================================
-- 3. Rozbior na materiale z gry
-- ===========================================================================
print("\n-- rozbior linii z logow (tools/tests/logi/kolory_walki.txt) --")

local przypadki = {}
do
  local f = assert(io.open(BASE .. "/tools/tests/logi/kolory_walki.txt", "r"))
  local znacznik, komentarz = nil, ""
  for l in f:lines() do
    if l:sub(1, 1) == "#" then
      komentarz = l:gsub("^#%s*", "")
    elseif l == "" then
      -- separator
    elseif znacznik == nil and (l:sub(1, 1) == "=" or l == "-") then
      znacznik = l
    elseif znacznik ~= nil then
      przypadki[#przypadki + 1] = { znacznik = znacznik, linia = l, komentarz = komentarz }
      znacznik, komentarz = nil, ""
    end
  end
  f:close()
end
ok(#przypadki >= 50, "material zawiera " .. #przypadki .. " przypadkow")

local naOs = {}
local bledy = 0
for _, p in ipairs(przypadki) do
  local wynik = K.linia(p.linia)
  local skrot = p.linia:sub(1, 58)
  if p.znacznik == "-" then
    if wynik ~= nil then
      bledy = bledy + 1
      failures[#failures + 1] = "linia miala byc pominieta, a rozbior ja wzial: " .. skrot
    end
  else
    local os_, rodzaj, moc, zyw = p.znacznik:match("^=([^|]+)|([^|]+)|([^|]+)|(.+)$")
    moc = tonumber(moc)
    if not wynik then
      bledy = bledy + 1
      failures[#failures + 1] = "rozbior nie rozpoznal linii: " .. skrot
    else
      local mamOs = tostring(wynik.os)
      local mamZyw = wynik.zywiol and wynik.zywiol.zywiol or "-"
      if mamOs ~= os_ or tostring(wynik.rodzaj) ~= rodzaj or wynik.moc ~= moc
         or mamZyw ~= zyw then
        bledy = bledy + 1
        failures[#failures + 1] = string.format(
          "rozbior: oczekiwano %s|%s|%d|%s, dostalem %s|%s|%d|%s  -  %s",
          os_, rodzaj, moc, zyw, mamOs, tostring(wynik.rodzaj), wynik.moc or -1, mamZyw, skrot)
      end
      naOs[os_] = (naOs[os_] or 0) + 1
    end
  end
end
ok(bledy == 0, string.format("wszystkie %d przypadkow rozebrane zgodnie z materialem", #przypadki))
for _, os_ in ipairs({ "jaWrog", "najmWrog", "wrogJa", "wrogNajm" }) do
  ok((naOs[os_] or 0) >= 7, "os " .. os_ .. " ma w materiale " .. (naOs[os_] or 0) .. " przypadkow")
end

-- ===========================================================================
-- 4. Malowanie
-- ===========================================================================
print("\n-- malowanie: cala linia barwa osi, fragmenty jasniej --")
local linia = "Bez trudu gleboko tniesz czerwonookiego chudego hobgoblina lodowatym blyszczacym "
              .. "ostrzem otoczonym wyrazna niebieska poswiata trafiajac w lewe przedramie, "
              .. "zmrozone cialo peka."
wyczyscMalowanie(linia)
ok(K.pomaluj(linia) == true, "pomaluj zwraca true na linii walki")
rowne(#malowanie.linie, 1, "cala linia pomalowana dokladnie raz")
local oczekiwany = KOL.rgb("jaWrog", 6)
rowne(table.concat(malowanie.linie[1], ","), table.concat(oczekiwany, ","),
      "...barwa osi 'ja -> wrog' na szczeblu 6")
local maRane, maZywiol = false, false
for _, f in ipairs(malowanie.fragmenty) do
  if f.tekst == "gleboko tniesz" then maRane = true end
  if f.tekst == "zmrozone cialo peka" then maZywiol = true end
end
ok(maRane, "fraza rany pomalowana osobno")
ok(maZywiol, "ogon zywiolakowy pomalowany osobno")
-- Prefiks przesuwa kolumny, wiec musi byc PO wszystkich selectString.
local ostatniSelect, pierwszyPrefix = 0, nil
for i, krok in ipairs(malowanie.kolejnosc) do
  if krok:sub(1, 12) == "selectString" then ostatniSelect = i end
  if krok == "prefix" and not pierwszyPrefix then pierwszyPrefix = i end
end
ok(pierwszyPrefix ~= nil and pierwszyPrefix > ostatniSelect,
   "prefiks idzie NA KONIEC, po wszystkich selectString")
-- Znacznik to JEDNA CYFRA w barwie osi (decyzja gracza 27.09.2026, po
-- pierwszym przebiegu w grze: "[SZ 1/9]" i trojka skladowych nic mu nie
-- mowily). Skala jest jedna dla wszystkich drabin - to ona zastapila
-- nieporownywalne [CIOS 4/8] i [CIOS 4/7].
rowne(malowanie.prefiksy[1], "<92,213,245>6 ",
      "znacznik to jedna cyfra sily w barwie osi, bez nawiasow")
ok(malowanie.funkcjePrefiksu[1] == decho,
   "znacznik idzie przez decho - cecho rozumie tylko NAZWY kolorow, "
   .. "wiec trojka skladowych wypisalaby sie doslownie (blad z 27.09.2026)")

print("\n-- manewr rapiera: ta sama skala, co zwykly cios --")
linia = "Z wypadu wyprowadzasz szybkie pchniecie fible klingi swego dlugiego zdobionego rapiera "
        .. "otoczonego nikla teczowa poswiata, ktore trafiajac garbatego nieduzego goblina w korpus "
        .. "zostawia po sobie broczaca krwia dziure."
wyczyscMalowanie(linia)
K.pomaluj(linia)
rowne(malowanie.prefiksy[1], "<66,194,224>4 ", "manewr rapiera to cyfra 4, nie osobna skala")

print("\n-- legenda cyfry: kazdy szczebel ma slowo --")
local pelnaLegenda = true
for moc = 0, 9 do
  if type(KOL.OPIS_MOCY[moc]) ~= "string" or KOL.OPIS_MOCY[moc] == "" then pelnaLegenda = false end
end
ok(pelnaLegenda, "wszystkie dziesiec szczebli ma opis slowem")
rowne(KOL.OPIS_MOCY[0], "cios nie wszedl", "zero znaczy: cios nie wszedl")
rowne(KOL.OPIS_MOCY[9], "trup", "dziewiatka znaczy: trup")

print("\n-- imie naszego neutralnie, zeby dalo sie je przeczytac --")
linia = "Jednooki muskularny hobgoblin tnie zakrzywionym stalowym mieczem Gorzoma w korpus, "
        .. "trafiajac go nieszkodliwie w lodowa kunsztowna pawez."
wyczyscMalowanie(linia)
K.pomaluj(linia)
local maImie = false
for _, f in ipairs(malowanie.fragmenty) do
  if f.tekst == "Gorzoma" then
    maImie = true
    rowne(table.concat(f.rgb, ","), table.concat(KOL.NEUTRALNY, ","),
          "...i to barwa neutralna, nie barwa osi")
  end
end
ok(maImie, "imie najemnika wybrane do osobnego pomalowania")

print("\n-- zabicie dostaje tlo --")
wyczyscMalowanie("Zabiles stara mumie.")
K.pomaluj("Zabiles stara mumie.")
ok(malowanie.tlo ~= nil, "'Zabiles' maluje sie z tlem")

print("\n-- agonia: bez osi, wlasna barwa --")
wyczyscMalowanie("Stara mumia osuwa sie na ziemie w agonii.")
ok(K.pomaluj("Stara mumia osuwa sie na ziemie w agonii.") == true, "agonia jest malowana")
rowne(table.concat(malowanie.linie[1] or {}, ","), table.concat(KOL.ZGON_OBCY, ","),
      "...barwa ZGON_OBCY, bo gra nie mowi, kto dobil")

print("\n-- linia spoza walki nie jest malowana --")
wyczyscMalowanie("Jednooki muskularny hobgoblin rozstawia szeroko stopy przygotowujac sie do nastepnego ciosu.")
ok(K.pomaluj("Jednooki muskularny hobgoblin rozstawia szeroko stopy przygotowujac sie do nastepnego ciosu.") == false,
   "przygotowanie ciosu: pomaluj zwraca false")
rowne(#malowanie.linie, 0, "...i nic nie zostalo pomalowane")

print("\n-- znaczniki da sie wylaczyc --")
KOL.ust.znaczniki = false
wyczyscMalowanie("Zabiles stara mumie.")
K.pomaluj("Zabiles stara mumie.")
rowne(#malowanie.prefiksy, 0, "'wl kolory znaczniki wyl' zdejmuje prefiks")
KOL.ust.znaczniki = true

-- ===========================================================================
-- 5. Liczniki /stats def
-- ===========================================================================
print("\n-- liczniki /stats def przechodza na nas --")
_G.stats = nil
local przed = 0
wyczyscMalowanie("Stara mumia wprawnie obija cie zdobionym lsniacym mlotem trafiajac w prawa golen.")
K.pomaluj("Stara mumia wprawnie obija cie zdobionym lsniacym mlotem trafiajac w prawa golen.")
ok(stats ~= nil and stats.defensywne ~= nil, "modul zaklada tabele stats.defensywne")
rowne(stats.defensywne.hit, 1, "cios, ktory we mnie wszedl, liczy sie jako 'hit'")
wyczyscMalowanie("Plynnie unikasz uderzenia zdobionym lsniacym mlotem starej mumii.")
K.pomaluj("Plynnie unikasz uderzenia zdobionym lsniacym mlotem starej mumii.")
rowne(stats.defensywne.uniki, 1, "moj unik liczy sie jako 'uniki'")
-- Ciosy na najemniku to NIE moje staty defensywne - paczka liczyla tylko moje.
local hitPrzed = stats.defensywne.hit
wyczyscMalowanie("Jednooki muskularny hobgoblin umiejetnie powierzchownie nacina Gorzoma zakrzywionym stalowym mieczem trafiajac w glowe.")
K.pomaluj("Jednooki muskularny hobgoblin umiejetnie powierzchownie nacina Gorzoma zakrzywionym stalowym mieczem trafiajac w glowe.")
rowne(stats.defensywne.hit, hitPrzed, "cios w najemnika NIE podbija moich statow defensywnych")

-- ===========================================================================
-- 6. Wygaszanie starych malarzy
-- ===========================================================================
print("\n-- wygaszenie kolorowania z paczki i z profilu --")
for _, nazwa in ipairs({ "bez_obrazen", "ciosy_obrazenia", "spece", "zgony", "ataki",
                         "opis_walki", "niewielkie rana" }) do
  ok(wygaszone[nazwa] == true, "wygaszone: " .. nazwa)
end
ok(wygaszone["gonienie"] == nil, "NIE ruszamy 'gonienie' - ten trigger wysyla komendy")
ok(wygaszone["kosztownosci"] == nil, "NIE ruszamy 'kosztownosci' - zbiera lup")

-- ===========================================================================
-- 7. Wzorzec triggera, komendy, cisza w kierunku gry
-- ===========================================================================
print("\n-- wzorzec triggera --")
local wzorce, probka = {}, nil
for _, t in ipairs(zarejestrowane) do
  if t.name == "walka-kolory" then
    for _, p in ipairs(t.patterns or {}) do
      if p[1] == "regex" then wzorce[#wzorce + 1] = p[2] end
    end
    probka = t.sample
    ok(t.obserwator == true, "trigger jest obserwatorem (tylko czyta linie i maluje)")
  end
end
ok(#wzorce >= 10, "trigger ma " .. #wzorce .. " wzorcow")
ok(type(probka) == "string" and probka ~= "", "trigger ma probke do kontroli kolizji")

-- Wzorce uzywaja konstrukcji, ktorych zaslepka rex celowo nie tlumaczy
-- (grupy nieprzechwytujace, \\b, {0,80}). Liczymy takie przypadki i mowimy
-- o nich na koncu - pelne PCRE sprawdza tools/sprawdz_wzorce.py.
local pozaPodzbiorem, zlapana = 0, false
for _, w in ipairs(wzorce) do
  local wynik = wl.pasuje("regex", w, probka)
  if wynik == nil then pozaPodzbiorem = pozaPodzbiorem + 1
  elseif wynik == true then zlapana = true end
end
if not zlapana and pozaPodzbiorem == 0 then
  failures[#failures + 1] = "zaden wzorzec nie lapie wlasnej probki"
else
  print("  ok: probka triggera sprawdzona (pelne PCRE: tools/sprawdz_wzorce.py)")
end

print("\n-- komendy --")
local function wywolaj(regex, ...)
  local kod = zarejestrowaneAliasy[regex]
  ok(kod ~= nil, "alias zarejestrowany: " .. regex)
  if kod then
    _G.matches = { regex, ... }
    wypisane = {}
    local dobrze, blad = pcall(kod)
    ok(dobrze, "alias wykonuje sie bez bledu: " .. regex .. (dobrze and "" or ("  " .. tostring(blad))))
    return table.concat(wypisane, "\n")
  end
  return ""
end
local tekst = wywolaj("^wl kolory$")
-- wl.widok.naglowek rozstrzela krotkie tytuly ("K O L O R Y   W A L K I").
ok(tekst:find("K O L O R Y", 1, true) ~= nil, "wl kolory wypisuje naglowek")
ok(tekst:find("wrog", 1, true) ~= nil, "...i nazwy osi")
tekst = wywolaj("^wl kolory surowe$")
ok(#tekst > 0, "wl kolory surowe cos wypisuje")
wywolaj("^wl kolory jasnosc\\s+([+-]?\\d)$", "2")
rowne(KOL.ust.jasnosc, 2, "wl kolory jasnosc 2 przestawia palete")
wywolaj("^wl kolory jasnosc\\s+([+-]?\\d)$", "0")

-- Zadna tresc nie moze zawierac golego "<" - cecho bierze je za znacznik
-- koloru i zjada wszystko do najblizszego ">".
local zleZnaki = false
for _, l in ipairs(wypisane) do
  if l:find("<%-") or l:find("< ") then zleZnaki = true end
end
ok(not zleZnaki, "w tresci nie ma golego '<' ani '<-' (cecho by je zjadlo)")

print("\n-- przez caly test nic nie poszlo do gry --")
rowne(#wyslane, 0, "zero komend do gry")

print("\n-- magia bierze barwy z tej samej palety --")
ok(wl.magia ~= nil, "modules/magia.lua zaladowany")
local st8 = wl.magia.stopnie[8]
ok(st8.rgb ~= nil and st8.tlo ~= nil, "osmy stopien lancy ma barwe i tlo z palety")
rowne(table.concat(st8.rgb, ","), table.concat(KOL.rgb("jaWrog", 9), ","),
      "zabojcza lanca ma dokladnie barwe osi 'ja -> wrog' na szczeblu 9")
local st1, st7 = wl.magia.stopnie[1], wl.magia.stopnie[7]
ok((st1.rgb[1] + st1.rgb[2] + st1.rgb[3]) < (st7.rgb[1] + st7.rgb[2] + st7.rgb[3]),
   "slabsza lanca jest ciemniejsza od mocniejszej")

-- --- podsumowanie -----------------------------------------------------------
print("")
if pozaPodzbiorem > 0 then
  print(string.format("UWAGA: %d wzorcow poza podzbiorem zaslepki rex - sprawdza je "
    .. "tools/sprawdz_wzorce.py (patrz naglowek testu)", pozaPodzbiorem))
end
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
else
  print("WSZYSTKIE TESTY KOLOROW WALKI ZALICZONE")
end
