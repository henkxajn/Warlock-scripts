-- Test rozbioru komunikatow o lupie, na materiale z gry.
--
-- tools/tests/logi/lup.txt to zdania wyciete z trzech logow z 11.09.2026
-- i zlozone z powrotem w pojedyncze linie (log zapisuje je zawiniete na
-- szerokosc ekranu, a trigger dostaje kazda wiadomosc w jednej linii).

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

function cecho() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempRegexTrigger", "tempTimer" }) do _G[n] = newId end
for _, n in ipairs({ "killTrigger", "killAlias", "killTimer" }) do _G[n] = function() return true end end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/lup.lua"))()(wl)

-- --- wczytanie materialu ----------------------------------------------------

local sekcje, biezaca = {}, nil
local f = assert(io.open(BASE .. "/tools/tests/logi/lup.txt", "r"))
for l in f:lines() do
  l = l:gsub("\r$", "")
  local naglowek = l:match("^### (%S+)")
  if naglowek then
    biezaca = {}
    sekcje[naglowek] = biezaca
  elseif l:sub(1, 1) ~= "#" and l ~= "" and biezaca then
    biezaca[#biezaca + 1] = l
  end
end
f:close()

ok(sekcje["ROZKLAD"] and #sekcje["ROZKLAD"] > 0, "material zawiera komunikaty o rozkladzie ciala")
ok(sekcje["LUP"] and #sekcje["LUP"] > 0, "material zawiera lup z ciala")

-- ===========================================================================
print("\n-- rdzen nazwy: dopelniacz i mianownik daja to samo --")
-- ===========================================================================
rowne(wl.lup.rdzen("rogatego ciezkiego helmu"), wl.lup.rdzen("rogaty ciezki helm"),
      "helm")
rowne(wl.lup.rdzen("czarnej ciezkiej szabli"), wl.lup.rdzen("czarna ciezka szabla"),
      "szabla")
rowne(wl.lup.rdzen("obreczowej prostej pary butow"), wl.lup.rdzen("obreczowa prosta para butow"),
      "para butow")
rowne(wl.lup.rdzen("matowego malego toporka"), wl.lup.rdzen("matowy maly toporek"),
      "toporek")
rowne(wl.lup.rdzen("cwiekowanej lekkiej palki"), wl.lup.rdzen("cwiekowana lekka palka"),
      "palka")

print("\n-- porownanie slowo po slowie --")
ok(wl.lup.toSamo("rogatego ciezkiego helmu", "rogaty ciezki helm"), "helm w dwoch przypadkach")
ok(wl.lup.toSamo("dlugiej ciezkiej kolczugi", "dluga ciezka kolczuga"), "kolczuga")
ok(wl.lup.toSamo("skorzanych smierdzacych spodni", "skorzane smierdzace spodnie"), "spodnie")
ok(not wl.lup.toSamo("czarnej ciezkiej szabli", "czarnego ciezkiego miecza"),
   "szabla to nie miecz, choc przymiotniki te same")
ok(not wl.lup.toSamo("rogaty ciezki helm", "rogaty ciezki helm bojowy"),
   "rozna liczba slow to inny przedmiot")

-- ===========================================================================
print("\n-- rozklad ciala: stad biora sie bronie i zbroje --")
-- ===========================================================================
local ork = wl.lup.linia(
  "Cialo cuchnacego dlugorekiego orka rozklada sie, pozostawiajac po sobie smetne resztki, " ..
  "w postaci rogatego ciezkiego helmu, obreczowej prostej pary butow, ciezkich czarnych spodni, " ..
  "dlugiej ciezkiej kolczugi i czarnej ciezkiej szabli.")
ok(ork ~= nil, "rozklad rozebrany")
if ork then
  rowne(ork.rodzaj, "rozklad", "rodzaj komunikatu")
  rowne(ork.zrodlo, "cuchnacego dlugorekiego orka", "mob, z ktorego wypadlo")
  rowne(#ork.rzeczy, 5, "piec przedmiotow")
  rowne(ork.rzeczy[1], "rogatego ciezkiego helmu", "pierwszy")
  rowne(ork.rzeczy[4], "dlugiej ciezkiej kolczugi", "czwarty, sprzed ' i '")
  rowne(ork.rzeczy[5], "czarnej ciezkiej szabli", "ostatni, po ' i '")
end

print("\n-- caly material przechodzi przez rozbior --")
local ileRozkladow, ileRzeczy = 0, 0
for _, l in ipairs(sekcje["ROZKLAD"] or {}) do
  local r = wl.lup.linia(l)
  ok(r ~= nil and r.rodzaj == "rozklad", "rozklad: " .. l:sub(7, 45))
  if r then
    ileRozkladow = ileRozkladow + 1
    ileRzeczy = ileRzeczy + #r.rzeczy
    ok(#r.rzeczy >= 3, "  wypadlo co najmniej trzy rzeczy (" .. #r.rzeczy .. ")")
  end
end
ok(ileRozkladow >= 10, "rozebranych rozkladow: " .. ileRozkladow)
ok(ileRzeczy >= 40, "razem przedmiotow: " .. ileRzeczy)

-- ===========================================================================
print("\n-- lup z ciala --")
-- ===========================================================================
local symbole = wl.lup.linia("Bierzesz cztery splugawione symbole z ciala cuchnacego lysego splugawionego orka.")
ok(symbole ~= nil, "lup rozebrany")
if symbole then
  rowne(symbole.rodzaj, "cialo", "rodzaj")
  rowne(symbole.zrodlo, "cuchnacego lysego splugawionego orka", "mob")
  rowne(#symbole.rzeczy, 1, "jedna pozycja")
  rowne(symbole.rzeczy[1], "cztery splugawione symbole", "z liczebnikiem")
end

local monety = wl.lup.linia(
  "Bierzesz dziewiec zlotych monet, 29 srebrnych monet i 15 miedzianych monet z ciala wyrosnietego pobliznionego goblina.")
ok(monety ~= nil, "lup z polbossa rozebrany")
if monety then
  rowne(monety.zrodlo, "wyrosnietego pobliznionego goblina", "polboss jako zrodlo")
  rowne(#monety.rzeczy, 3, "trzy rodzaje monet")
  rowne(monety.rzeczy[3], "15 miedzianych monet", "ostatni po ' i '")
end

-- ===========================================================================
print("\n-- RYTUAL POGRZEBOWY --")
-- ===========================================================================
-- Rytual nie wypisuje rzeczy - podaje tylko, czyje cialo znika. To jedyny
-- slad, po ktorym da sie pozniej rozpoznac, czyj byl ekwipunek podniesiony
-- z ziemi (patrz wl.zbrojownia). Uwaga: to zdanie TEZ zawiera "z ciala <mob>",
-- wiec bez wlasnego wzorca zostaloby wziete za wypadniecie lupu.
local rytual = wl.lup.linia(
  "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo " ..
  "wyrosnietego pobliznionego goblina rownoczesnie proszac Graama by ten w swej laskawosci " ..
  "przyjal ducha wydostajacego sie z ciala wyrosnietego pobliznionego goblina i pokazal krainy.")
ok(rytual ~= nil, "rytual rozpoznany")
if rytual then
  rowne(rytual.rodzaj, "rytual", "wlasny rodzaj, nie 'cialo'")
  rowne(rytual.zrodlo, "wyrosnietego pobliznionego goblina", "czyje cialo znika")
  rowne(#rytual.rzeczy, 0, "rytual NIE wypisuje rzeczy")
end

-- ===========================================================================
print("\n-- wlasny pojemnik to nie lup --")
-- ===========================================================================
local zPlecaka = wl.lup.linia("Bierzesz czarny kolczasty napiersnik z otwartego skorzanego mocnego plecaka.")
ok(zPlecaka ~= nil, "linia rozpoznana")
if zPlecaka then
  rowne(zPlecaka.rodzaj, "pojemnik", "rodzaj: pojemnik, nie lup")
  rowne(zPlecaka.pojemnik, "skorzanego mocnego plecaka", "z czego wyjete")
end

local zZiemi = wl.lup.linia("Bierzesz plytkowa ciezka brygantyne.")
ok(zZiemi ~= nil, "podniesienie z ziemi rozpoznane")
if zZiemi then
  rowne(zZiemi.rodzaj, "ziemia", "rodzaj")
  rowne(zZiemi.rzeczy[1], "plytkowa ciezka brygantyne", "co podniesione")
  ok(zZiemi.zrodlo == nil, "zrodla nie znamy - lezalo na ziemi")
end

-- Wlasny woz (log 2026-10-07#10-32-27, fiz. 1258 i 1365). Zaprzegniety ma
-- w nazwie kuca - ostatnie slowo frazy to "kuca", nie "wozu". Do 07.10 te
-- linie szly jako "ziemia" z nazwa wozu i kuca doklejona do nazwy bala.
local zWozu = wl.lup.linia("Bierzesz drewniany bal z prostego drewnianego wozu zaprzegnietego w wlochatego krepego kuca.")
ok(zWozu ~= nil, "bal z zaprzegnietego wozu rozpoznany")
if zWozu then
  rowne(zWozu.rodzaj, "pojemnik", "woz to wlasny pojemnik (przekladanie), nie ziemia")
  rowne(zWozu.rzeczy[1], "drewniany bal", "nazwa bala BEZ doklejonego wozu i kuca")
end
local zWozu2 = wl.lup.linia("Bierzesz cztery drewniane bale z prostego drewnianego wozu.")
rowne(zWozu2 and zWozu2.rodzaj, "pojemnik", "niezaprzegniety woz tez (ostatnie slowo 'wozu')")
-- Scinanie drzewa (log 2026-10-07#10-32-27, fiz. 684): "Bierzesz zamach" to nie lup.
ok(wl.lup.linia("Bierzesz zamach i z calej sily rabiesz w drzewo, utwierdzajac w nim ostrze stalowego dlugiego oskarda.") == nil,
   "'Bierzesz zamach ...' przy scinaniu drzewa to nie podniesienie")

ok(wl.lup.linia("Zabiles wyrosnietego pobliznionego goblina.") == nil,
   "komunikat o zabiciu to nie lup")
ok(wl.lup.linia("Wyprowadzasz ciecie mieczem.") == nil, "linia walki to nie lup")

-- ===========================================================================
print("\n-- pojemniki swiata: skrzynia i urna (log z 14.09.2026) --")
-- ===========================================================================
-- Stary wzorzec znal tylko "z otwartego" (rodzaj meski). Skrzynia jest zenska,
-- a urna nie ma w nazwie slowa "otwarty" w ogole - obie spadaly do galezi
-- "ziemia", ktora dopina rzeczy do swiezo pochowanego moba.

local zeSkrzyni = wl.lup.linia(
  "Bierzesz cztery zlote monety, 32 srebrne monety i wiele miedzianych monet z otwartej masywnej skrzyni.")
ok(zeSkrzyni ~= nil, "skrzynia (rodzaj zenski) rozpoznana")
if zeSkrzyni then
  rowne(zeSkrzyni.rodzaj, "skrzynia", "wlasny rodzaj, NIE 'ziemia'")
  rowne(zeSkrzyni.pojemnik, "masywnej skrzyni", "z czego wyjete")
  rowne(#zeSkrzyni.rzeczy, 3, "trzy pozycje")
end

-- Tu chodzi o cos wiecej niz rodzaj: przy starym wzorcu nazwa urny wklejala sie
-- do NAZWY PRZEDMIOTU i tak ladowala w katalogu.
local zUrny = wl.lup.linia(
  "Bierzesz lodowa kunsztowna pawez otoczona delikatna szara poswiata z ofiarnej poteznej urny.")
ok(zUrny ~= nil, "urna rozpoznana")
if zUrny then
  rowne(zUrny.rodzaj, "skrzynia", "urna to pojemnik swiata, nie ziemia")
  rowne(zUrny.rzeczy[1], "lodowa kunsztowna pawez otoczona delikatna szara poswiata",
        "nazwa przedmiotu BEZ doklejonej nazwy urny")
end

-- Nierozpoznany pojemnik ma przepasc do "ziemia", a nie zgadywac.
local zNiczego = wl.lup.linia("Bierzesz miedziany gwozdz z pordzewialej podkowy.")
if zNiczego then
  rowne(zNiczego.rodzaj, "ziemia", "nieznany rzeczownik nie udaje pojemnika")
end

-- ===========================================================================
print("\n-- rozklad ciala bez lupu --")
-- ===========================================================================
-- Dziewiec zdarzen na 84 w calym profilu (11%) - same bestie bez ekwipunku.
-- Wczesniej lup.linia zwracala tu nil i wiedza "ten gatunek nic nie nosi"
-- przepadala.
local pusty = wl.lup.linia(
  "Cialo muskularnego czujnego piekielnego ogara rozklada sie, pozostawiajac po sobie tylko smetne resztki.")
ok(pusty ~= nil, "rozklad bez rzeczy rozpoznany")
if pusty then
  rowne(pusty.rodzaj, "rozklad-pusty", "wlasny rodzaj")
  rowne(pusty.zrodlo, "muskularnego czujnego piekielnego ogara", "czyje cialo")
  rowne(#pusty.rzeczy, 0, "zadnych rzeczy")
end

-- ===========================================================================
print("\n-- gatunek moba --")
-- ===========================================================================
-- 98 roznych nazw na 162 zabicia, a gatunkow dziewiec. Klucz MUSI rozdzielac
-- hobgoblina od hobgobora: to 90 ze 162 zabic, a te gatunki nie maja ani jednej
-- wspolnej czesci wyposazenia.
ok(wl.lup.gatunek("czerwonookiego doswiadczonego hobgoblina")
   ~= wl.lup.gatunek("silnego wladczego hobgobora"),
   "hobgoblin =/= hobgobor (na tym wywracal sie lup.rdzen)")
ok(wl.lup.gatunek("przygarbionego niedoswiadczonego ogra")
   ~= wl.lup.gatunek("jaskiniowego wielkiego ogryliona"),
   "ogr =/= ogrylion")
ok(wl.lup.gatunek("muskularnego krwistookiego splugawionego piekielnego ogara")
   ~= wl.lup.gatunek("przygarbionego niedoswiadczonego ogra"),
   "ogar =/= ogr")

-- Dla nieozywionych gra podaje mianownik przy "Zabiles", a dopelniacz
-- przy opisach walki - to musi byc ten sam gatunek.
rowne(wl.lup.gatunek("czerwonooki klekoczacy szkielet"),
      wl.lup.gatunek("czerwonookiego klekoczacego szkieletu"),
      "szkielet: mianownik == dopelniacz")
rowne(wl.lup.gatunek("rozwiane migotliwe widmo"),
      wl.lup.gatunek("rozwianego migotliwego widma"),
      "widmo: mianownik == dopelniacz")
rowne(wl.lup.gatunek("barczystego brzydkiego gobora"), "gobor", "gobor")
rowne(wl.lup.gatunek("czerwonookiego doswiadczonego hobgoblina"), "hobgoblin", "hobgoblin")

-- Bossowie nazwani z imienia sa jednoslowni - maja dostac wlasny klucz.
rowne(wl.lup.gatunek("Mastaha"), "mastah", "boss z imienia ma wlasny klucz")
rowne(wl.lup.gatunek(""), "", "pusta nazwa nie wywraca funkcji")

-- MIANOWNIK z linii walki (modules/walka.lua) i z "ocen <mob>". Ruchome "e"
-- w przyrostku -ec: "ozywieniec" / "ozywienca" (log 2026-09-14#21-34-36,
-- 150 linii walki i 11 zabic). Bez tej reguly bron ozywienca z walki nie
-- laczylaby sie z jego rozkladem.
rowne(wl.lup.gatunek("Odrazajacy atletyczny ozywieniec"),
      wl.lup.gatunek("odrazajacego atletycznego ozywienca"),
      "mianownik -iec = biernik -ca (ozywieniec)")
rowne(wl.lup.gatunek("odrazajacego atletycznego ozywienca"), "ozywienc", "klucz ozywienca")
rowne(wl.lup.gatunek("Tajemniczy surowy medrzec"), wl.lup.gatunek("tajemniczego surowego medrca"),
      "mianownik -rzec = biernik -rca (medrzec)")
rowne(wl.lup.gatunek("samotny wisielec"), wl.lup.gatunek("samotnego wisielca"),
      "mianownik -ec po l = biernik -ca (wisielec)")
rowne(wl.lup.gatunek("Wielki potezny minotaur"), wl.lup.gatunek("wielkiego poteznego minotaura"),
      "mianownik bez koncowki = biernik z -a (minotaur)")
rowne(wl.lup.gatunek("Masywny dlugoreki karzel"), wl.lup.gatunek("masywnego dlugorekiego karla"),
      "mianownik -rzel = biernik -rla (karzel; 31 zabic w logach)")
rowne(wl.lup.gatunek("Masywny dlugoreki karzel"), "karl", "klucz karla")
-- Koncowek bez regularnej odmiany NIE ruszamy:
rowne(wl.lup.gatunek("stary przyjaciel"), "przyjaciel", "-iel zostaje (przyjaciel/przyjaciela)")
rowne(wl.lup.gatunek("Rogaty koszmarny uruk"), "uruk", "-uk zostaje")
rowne(wl.lup.gatunek("Widmowy niebezpieczny rycerz"), "rycerz", "-rz zostaje (rycerz/rycerza)")

-- ===========================================================================
print("\n-- liczebniki --")
-- ===========================================================================
local n, nazwa = wl.lup.ilosc("cztery splugawione symbole")
rowne(n, 4, "liczebnik slowny")
rowne(nazwa, "splugawione symbole", "nazwa bez liczebnika")

n, nazwa = wl.lup.ilosc("29 srebrnych monet")
rowne(n, 29, "liczebnik cyfra")
rowne(nazwa, "srebrnych monet", "nazwa bez liczby")

n, nazwa = wl.lup.ilosc("wiele zlotych monet")
ok(n == nil, "'wiele' to nieznana ilosc - nil, nie zgadywana liczba")
rowne(nazwa, "zlotych monet", "nazwa bez 'wiele'")

n, nazwa = wl.lup.ilosc("splugawiony symbol")
rowne(n, 1, "bez liczebnika to jedna sztuka")
rowne(nazwa, "splugawiony symbol", "nazwa bez zmian")

ok(wl.lup.czyMonety("29 srebrnych monet"), "monety rozpoznane")
ok(not wl.lup.czyMonety("czarna ciezka szabla"), "szabla to nie monety")

-- Wszystkie cztery nominaly, dokladnie tak jak pisze je gra.
ok(wl.lup.czyMonety("41 platynowych monet"), "platyna to monety")
ok(wl.lup.czyMonety("wiele zlotych monet"), "zloto bez liczby to monety")
ok(wl.lup.czyMonety("osiem miedzianych monet"), "miedz z liczebnikiem slownym to monety")
ok(wl.lup.czyMonety("3 srebrne monety"), "mianownik liczby mnogiej tez")

-- Regresja z logu 11.09.2026 (fiz. 14804): ze skrzyni Mastaha wypadla
-- "stara mithrylowa moneta" - przedmiot kolekcjonerski, nie waluta. Filtr
-- na samo slowo "monet" wyrzucal ja z katalogu razem z pieniedzmi.
ok(not wl.lup.czyMonety("stara mithrylowa moneta"),
   "mithrylowa moneta to przedmiot, nie waluta")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f2 in ipairs(failures) do print("   - " .. f2) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ROZBIORU LUPU ZALICZONE")
