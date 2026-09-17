-- Test bazy przedmiotow: cala droga od linii z gry do wyniku wyszukiwania.
--
-- Material wejsciowy to fragment prawdziwego logu (tools/tests/logi/), a zapis
-- idzie przez zaslepke odwzorowujaca kontrakt db: Mudleta - czyli te sama
-- sciezke, ktora w grze chodzi po sqlite.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

function cecho() end
function expandAlias() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempAlias", "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer",
                     "registerAnonymousEventHandler" }) do _G[n] = newId end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler" }) do _G[n] = function() return true end end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1

assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()      -- instaluje globalne db
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/baza.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/skale.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/legendy.lua"))()(wl)   -- jak w enabled.lua: przed zbrojownia
assert(loadfile(BASE .. "/modules/wiedza/ocen.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/lup.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/zbrojownia.lua"))()(wl)

local zb = wl.zbrojownia
rowne(wl.baza.silnik(), "sqlite", "baza chodzi po kontrakcie db:, nie po pamieci")

-- --- material ---------------------------------------------------------------

local function wczytaj(plik)
  local f = assert(io.open(BASE .. "/tools/tests/logi/" .. plik, "r"))
  local t = {}
  for l in f:lines() do
    l = l:gsub("\r$", "")
    if l:sub(1, 1) ~= "#" then t[#t + 1] = l end
  end
  f:close()
  return t
end
local function bloki(linie, prefiks)
  local out, b = {}, nil
  for _, l in ipairs(linie) do
    if l:sub(1, #prefiks) == prefiks then
      if b then out[#out + 1] = b end
      b = { l }
    elseif b then b[#b + 1] = l end
  end
  if b then out[#out + 1] = b end
  return out
end

-- ===========================================================================
print("\n-- rzeczownik z nazwy (do szukania) --")
-- ===========================================================================
rowne(zb.typZNazwy("stalowy dlugi splugawiony miecz otoczony nikla teczowa poswiata"),
      "miecz", "odcina ogon o poswiacie i bierze rzeczownik")
rowne(zb.typZNazwy("zakrzywiona lekka szabla"), "szabla", "nazwa bez poswiaty")
rowne(zb.typZNazwy("snieznobiala luskowa para butow otoczona delikatna szara poswiata"),
      "para butow", "'para butow' zostaje w calosci - samo 'butow' nic nie mowi")

print("\n-- dopasowanie odmienionego zapytania --")
ok(zb.pasuje("zakrzywiona lekka szabla", "szabla"), "mianownik")
ok(zb.pasuje("zakrzywiona lekka szabla", "szabli"), "dopelniacz: 'szabli' znajduje 'szabla'")
ok(zb.pasuje("zakrzywiona lekka szabla", "szable"), "biernik liczby mnogiej")
ok(zb.pasuje("stalowy dlugi miecz", "MIECZ"), "wielkosc liter bez znaczenia")
ok(not zb.pasuje("stalowy dlugi miecz", "tarcza"), "co innego nie pasuje")
ok(not zb.pasuje("stalowy dlugi miecz", "top"), "krotkie zapytanie nie lapie na sile")
-- Regresja z gry: "zb miecz" pokazywalo "skorzane smierdzace spodnie", bo rdzen
-- "mie" trafial w srodek slowa "sMIErdzace". Rdzen musi zaczynac SLOWO.
ok(not zb.pasuje("skorzane smierdzace spodnie", "miecz"),
   "rdzen nie moze trafiac w SRODEK slowa (smierdzace vs miecz)")
ok(zb.pasuje("snieznobiala luskowa para butow", "buty"),
   "ale krotki rdzen na POCZATKU slowa dziala (buty -> but -> butow)")
ok(zb.pasuje("zakrzywiona lekka szabla", "szabel"), "inna odmiana tez")

-- ===========================================================================
print("\n-- zapis calego materialu --")
-- ===========================================================================
-- Udajemy, ze gracz stoi w konkretnej lokacji - tak jak podaje to GMCP paczki.
_G.gmcp = { Room = { Info = { nazwa = "Duza grota", obszar = "Kopalnia goblinow", id = "hash-1" } } }

local nowych = 0
for _, b in ipairs(bloki(wczytaj("ocen_przedmioty.txt"), "Starannie oceniasz")) do
  local r = wl.ocen.przedmiot(b)
  if r then
    local _, nowy = zb.zapiszPrzedmiot(r)
    if nowy then nowych = nowych + 1 end
  end
end
rowne(nowych, 6, "szesc nowych przedmiotow")
rowne(zb.podsumowanie().razem, 6, "w bazie sa wszystkie szesc")
rowne(zb.podsumowanie().wg["bron"], 2, "dwie bronie")
rowne(zb.podsumowanie().wg["zbroja"], 2, "dwie zbroje")
rowne(zb.podsumowanie().wg["bizuteria"], 2, "dwie sztuki bizuterii")

print("\n-- powtorna ocena nadpisuje, nie dubluje --")
local b1 = bloki(wczytaj("ocen_przedmioty.txt"), "Starannie oceniasz")[1]
local r1 = wl.ocen.przedmiot(b1)
local wiersz, nowy = zb.zapiszPrzedmiot(r1)
ok(not nowy, "drugi raz ten sam przedmiot to juz nie nowosc")
rowne(zb.podsumowanie().razem, 6, "liczba przedmiotow bez zmian")
rowne(tonumber(wiersz.ocen), 2, "licznik ocen podbity")

-- ===========================================================================
print("\n-- szukanie --")
-- ===========================================================================
local miecze = zb.szukaj("miecz")
rowne(#miecze, 1, "'miecz' znajduje jeden przedmiot")
rowne(miecze[1].typ, "miecz", "i to wlasciwy")

local odmienione = zb.szukaj("miecza")
rowne(#odmienione, 1, "'miecza' (dopelniacz) tez znajduje")

local bronie = zb.szukaj("", "bron")
rowne(#bronie, 2, "filtr po rodzaju: dwie bronie")
rowne(bronie[1].nazwa, "krotki blekitny gladius otoczony nikla blekitna poswiata",
      "najlepsza bron na gorze (gladius ma Sume 18, miecz 11)")
rowne(tonumber(bronie[1].suma), 18, "suma najlepszej")

local zbroje = zb.szukaj("", "zbroja")
rowne(#zbroje, 2, "dwie zbroje")
rowne(zbroje[1].nazwa, "snieznobiala luskowa para butow otoczona delikatna szara poswiata",
      "przy zbrojach sortuje wartosc - buty za 4 platyny na gorze")

print("\n-- statystyki trafily do osobnych kolumn --")
local gladius = zb.szukaj("gladius")[1]
rowne(tonumber(gladius.wywazenie), 11, "wywazenie")
rowne(tonumber(gladius.skutecznosc), 7, "skutecznosc")
rowne(tonumber(gladius.parowanie), 3, "parowanie")
rowne(tonumber(gladius.szybkosc), 4, "szybkosc")
rowne(tonumber(gladius.krytyczne), 5, "obrazenia krytyczne")
rowne(tonumber(gladius.wartosc), 48000, "wartosc w miedziakach")

local buty = zb.szukaj("buty")[1]
ok(buty ~= nil, "'buty' znajduje 'para butow' mimo innej formy")
if buty then
  rowne(tonumber(buty.unikalny), 1, "unikat zapisany")
  rowne(buty.zakladaNa, "nogi", "slot zbroi")
end

local miecz = zb.szukaj("miecz")[1]
rowne(tonumber(miecz.splugawiony), 1, "splugawienie zapisane")
ok((miecz.efekty or ""):find("nie pozwala na sprzedaz", 1, true) ~= nil,
   "efekty zapisane jako tekst (widac, ze nie do sprzedania)")

-- ===========================================================================
print("\n-- statystyki przychodzace OSOBNO od reszty bloku --")
-- ===========================================================================
-- Gra potrafi przyslac tabelke statystyk z opoznieniem - wtedy nie miesci sie
-- w bloku "ocen" i bron zapisywala sie z zerami. Zszywanie musi dzialac
-- w OBIE strony, bo kolejnosc nie jest pewna.

local STATY = {
  suma = 7, ile = 5,
  statystyki = {
    ["Wywazenie"] = { opis = "dobrze wywazony", wartosc = 9, max = 14 },
    ["Skutecznosc"] = { opis = "skuteczny", wartosc = 8, max = 14 },
    ["Parowanie"] = { opis = "zle", wartosc = 3, max = 14 },
    ["Szybkosc"] = { opis = "szybko", wartosc = 5, max = 7 },
    ["Obrazenia krytyczne"] = { opis = "niezle", wartosc = 6, max = 14 },
  },
}

print("   a) przedmiot najpierw, statystyki potem")
local bezStatow = {
  klucz = "probna bron", nazwa = "probna bron", rodzaj = "bron", reka = "dowolnej",
}
zb.zapiszPrzedmiot(bezStatow)
rowne(tonumber(zb.szukaj("probna bron")[1].suma), 0, "zapisana bez statystyk")
rowne(zb.uzupelnijStatystyki(STATY), "dopiete", "statystyki dopiete do ostatniego przedmiotu")
local pobrana = zb.szukaj("probna bron")[1]
rowne(tonumber(pobrana.suma), 7, "suma uzupelniona")
rowne(tonumber(pobrana.wywazenie), 9, "wywazenie uzupelnione")
rowne(tonumber(pobrana.krytyczne), 6, "obrazenia krytyczne uzupelnione")
ok((pobrana.statyOpis or ""):find("dobrze wywazony", 1, true) ~= nil, "opisy slowne tez")

print("   b) statystyki najpierw, przedmiot potem")
zb.ostatni = nil
rowne(zb.uzupelnijStatystyki(STATY), "odlozone", "bez przedmiotu statystyki czekaja")
zb.zapiszPrzedmiot{ klucz = "druga bron", nazwa = "druga bron", rodzaj = "bron", reka = "prawej" }
rowne(tonumber(zb.szukaj("druga bron")[1].suma), 7, "odlozone statystyki weszly do nowego przedmiotu")
ok(zb.oczekujaceStaty == nil, "po zszyciu nic nie zostaje w poczekalni")

print("   c) statystyki nie nadpisuja przedmiotu, ktory juz je ma")
local gladiusPrzed = tonumber(zb.szukaj("gladius")[1].suma)
zb.zapiszPrzedmiot(wl.ocen.przedmiot(bloki(wczytaj("ocen_przedmioty.txt"), "Starannie oceniasz")[2]))
zb.uzupelnijStatystyki(STATY)
rowne(tonumber(zb.szukaj("gladius")[1].suma), gladiusPrzed,
      "gladius zachowal wlasna sume 18, nie dostal cudzej")

-- ===========================================================================
print("\n-- gdzie znaleziono --")
-- ===========================================================================
local gdzie = zb.gdzieZnaleziono(miecz.klucz)
rowne(#gdzie, 1, "jedno znalezisko")
rowne(gdzie[1].lokacja, "Duza grota", "nazwa lokacji z GMCP")
rowne(gdzie[1].obszar, "Kopalnia goblinow", "obszar z GMCP")

print("\n-- ta sama lokacja nie dubluje znaleziska --")
zb.zapiszPrzedmiot(r1)
rowne(#zb.gdzieZnaleziono(miecz.klucz), 1, "nadal jedno")

print("\n-- inna lokacja dokłada drugie --")
_G.gmcp.Room.Info = { nazwa = "Waska sztolnia", obszar = "Kopalnia goblinow", id = "hash-2" }
zb.zapiszPrzedmiot(r1)
local gdzie2 = zb.gdzieZnaleziono(miecz.klucz)
rowne(#gdzie2, 2, "dwa miejsca")

print("\n-- brak GMCP nie wywala zapisu --")
_G.gmcp = nil
local wiersz2 = zb.zapiszPrzedmiot(r1)
ok(wiersz2 ~= nil, "zapis dziala takze bez GMCP")
rowne(#zb.gdzieZnaleziono(miecz.klucz), 2, "bez lokacji nie dopisuje znaleziska")

-- ===========================================================================
print("\n-- LUP: skad wypadaja bronie i zbroje --")
-- ===========================================================================
_G.gmcp = { Room = { Info = { nazwa = "Kopalnia, poziom 2", obszar = "Gory Mgliste", id = "h9" } } }

local rozklad = wl.lup.linia(
  "Cialo cuchnacego dlugorekiego orka rozklada sie, pozostawiajac po sobie smetne resztki, " ..
  "w postaci rogatego ciezkiego helmu, obreczowej prostej pary butow, ciezkich czarnych spodni, " ..
  "dlugiej ciezkiej kolczugi i czarnej ciezkiej szabli.")
rowne(zb.zapiszLup(rozklad), 5, "piec przedmiotow z rozkladu zapisanych")

print("\n   to samo cialo drugi raz - licznik, nie nowe wiersze")
local przed = #zb.znaleziska:wszystko()
zb.zapiszLup(rozklad)
rowne(#zb.znaleziska:wszystko(), przed, "liczba wierszy bez zmian")
local helm = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("rogaty ciezki helm") }
rowne(tonumber(helm.ile), 2, "licznik wypadniec podbity")

print("\n   monety NIE ida do katalogu przedmiotow")
local monety = wl.lup.linia(
  "Bierzesz dziewiec zlotych monet, 29 srebrnych monet i 15 miedzianych monet z ciala wyrosnietego pobliznionego goblina.")
rowne(zb.zapiszLup(monety), 0, "same monety - nic nie zapisane")

print("\n   przekladanie we wlasnym plecaku to nie lup")
rowne(zb.zapiszLup(wl.lup.linia(
  "Bierzesz czarny kolczasty napiersnik z otwartego skorzanego mocnego plecaka.")), 0,
  "z pojemnika - pominiete")

print("\n   symbole z ciala owszem")
rowne(zb.zapiszLup(wl.lup.linia(
  "Bierzesz cztery splugawione symbole z ciala cuchnacego lysego splugawionego orka.")), 1,
  "symbole zapisane, bez liczebnika w nazwie")
local symbol = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("splugawione symbole") }
rowne(symbol.nazwa, "splugawione symbole", "liczebnik odciety od nazwy")

-- ===========================================================================
print("\n-- LACZENIE LUPU Z KATALOGIEM MIMO ODMIANY --")
-- ===========================================================================
-- W katalogu ("ocen") nazwa stoi w MIANOWNIKU, w lupie w DOPELNIACZU.
-- To jest ten moment, dla ktorego powstal rdzen w wl.lup.
zb.zapiszPrzedmiot{
  klucz = wl.txt.norm("czarna ciezka szabla"), nazwa = "czarna ciezka szabla",
  rodzaj = "bron", reka = "prawej", suma = 21,
}
local gdzieSzabla = zb.gdzieZnaleziono(wl.txt.norm("czarna ciezka szabla"), "czarna ciezka szabla")
ok(#gdzieSzabla >= 1, "szabla z katalogu znalazla swoje wypadniecie")
local zLupu = nil
for _, z in ipairs(gdzieSzabla) do if z.zrodlo ~= "" then zLupu = z end end
ok(zLupu ~= nil, "wsrod znalezisk jest wpis z lupu")
if zLupu then
  rowne(zLupu.zrodlo, "cuchnacego dlugorekiego orka",
        "i wiadomo, z czego wypada - mimo ze gra podala 'czarnej ciezkiej szabli'")
  rowne(zLupu.lokacja, "Kopalnia, poziom 2", "razem z lokacja")
end

print("\n   obcy przedmiot o podobnym rdzeniu sie nie doklei")
local obce = zb.gdzieZnaleziono(wl.txt.norm("czarny ciezki miecz"), "czarny ciezki miecz")
local maSzable = false
for _, z in ipairs(obce) do
  if (z.nazwa or ""):find("szabl", 1, true) then maSzable = true end
end
ok(not maSzable, "do miecza nie dolaczyla szabla")

-- ===========================================================================
print("\n-- RYTUAL: ekwipunek z ziemi dopiety do moba --")
-- ===========================================================================
-- Odtworzony przypadek z logu 13-43-44: gracz odprawia rytual nad polbossem,
-- cialo znika BEZ wypisania rzeczy, a chwile pozniej podnosi z ziemi piec
-- sztuk ekwipunku. Bez dopiecia po rytuale te rzeczy nie mialyby zrodla.
_G.gmcp = { Room = { Info = { nazwa = "Jaskinia goblinow", obszar = "Gory", id = "boss1" } } }

-- Najpierw zwykly goblin sie rozklada - jego rzeczy SA wypisane przez gre.
zb.zapiszLup(wl.lup.linia(
  "Cialo garbatego malego goblina rozklada sie, pozostawiajac po sobie smetne resztki, " ..
  "w postaci matowego malego toporka i debowej lekkiej tarczy."))

-- Potem rytual nad polbossem.
local rytual = wl.lup.linia(
  "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo " ..
  "wyrosnietego pobliznionego goblina rownoczesnie proszac Graama by ten w swej laskawosci " ..
  "przyjal ducha wydostajacego sie z ciala wyrosnietego pobliznionego goblina i pokazal krainy.")
ok(rytual ~= nil and rytual.rodzaj == "rytual", "rytual rozpoznany")
rowne(rytual and rytual.zrodlo, "wyrosnietego pobliznionego goblina", "czyje cialo znika")
rowne(zb.zapiszLup(rytual), 0, "sam rytual nic nie zapisuje - nie ma listy rzeczy")

-- Teraz podnoszenie z ziemi.
zb.zapiszLup(wl.lup.linia("Bierzesz zdobiony starozytny mlot."))
zb.zapiszLup(wl.lup.linia("Bierzesz nowy misterny puklerz."))

local mlot = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("zdobiony starozytny mlot") }
ok(mlot ~= nil, "mlot zapisany")
if mlot then
  rowne(mlot.zrodlo, "wyrosnietego pobliznionego goblina",
        "dopiety do polbossa, mimo ze gra tego nie powiedziala")
  rowne(mlot.skad, "rytual", "oznaczony jako pochodzacy z rytualu")
  rowne(tonumber(mlot.pewne), 0, "i jako NIEPEWNY - to domysl, nie fakt od gry")
end

print("\n   ale to, co tlumaczy juz rozklad, NIE jest dopinane do rytualu")
zb.zapiszLup(wl.lup.linia("Bierzesz matowy maly toporek."))
local toporek = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("matowy maly toporek"),
                                     idLokacji = "boss1", skad = "rytual" }
ok(toporek == nil, "toporka nie przypisano polbossowi - wiadomo, ze byl w goblinie")

print("\n   rytual w INNYM pokoju nie dopina niczego")
_G.gmcp.Room.Info = { nazwa = "Inna jaskinia", obszar = "Gory", id = "inna" }
zb.zapiszLup(wl.lup.linia("Bierzesz skorzana luzna tunike."))
local tunika = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("skorzana luzna tunika") }
ok(tunika ~= nil, "tunika zapisana")
if tunika then
  rowne(tunika.skad, "ziemia", "bez zrodla - rytual byl gdzie indziej")
  rowne(tunika.zrodlo, "", "zrodla nie zgadujemy")
end
_G.gmcp.Room.Info = { nazwa = "Kopalnia, poziom 2", obszar = "Gory Mgliste", id = "h9" }

-- ===========================================================================
print("\n-- CO WYPADA Z DANEGO MOBA --")
-- ===========================================================================
local zOrka = zb.coWypadaZ("cuchnacy dlugoreki ork")
ok(#zOrka >= 5, "zapytanie w MIANOWNIKU znajduje wpisy zapisane w dopelniaczu (" .. #zOrka .. ")")
-- Wpisy jednego moba maja sie trzymac razem, a w jego obrebie najczestsze
-- wypadniecie na gorze.
local zrodla = {}
for _, z in ipairs(zOrka) do zrodla[#zrodla + 1] = z.zrodlo end
local pogrupowane = true
for i = 2, #zrodla do
  if zrodla[i] < zrodla[i - 1] then pogrupowane = false end
end
ok(pogrupowane, "wpisy pogrupowane po zrodle, nie wymieszane")
rowne(tonumber(zOrka[1].ile), 2, "w obrebie moba najczestsze wypadniecie na gorze")
ok(#zb.coWypadaZ("smok") == 0, "z nieznanego moba nic nie wypada")

-- ===========================================================================
print("\n-- CO WARTO WZIAC Z CIALA (podpowiedz po zabiciu) --")
-- ===========================================================================
-- Odpowiedz na "nie wiedzialem, ze jest tam cos wartosciowego".
-- Mob nosi piec rzeczy; w katalogu jest tylko szabla (suma 21).

local wynik = zb.wartoZabrac("cuchnacego dlugorekiego orka")
rowne(wynik.znane, 5, "wiemy o pieciu rzeczach, ktore ten mob nosi")
rowne(#wynik.warte, 1, "jedna przechodzi prog")
if wynik.warte[1] then
  rowne(wynik.warte[1].wpis.nazwa, "czarna ciezka szabla", "i to wlasciwa")
  rowne(wynik.warte[1].powod, "suma 21", "z podanym powodem")
end
rowne(wynik.nieocenione, 4, "o czterech nic nie wiemy - nie byly oceniane")

print("\n   prog dziala: szabla ponizej niego znika z podpowiedzi")
local staryProg = zb.progi.suma
zb.progi.suma = 25
rowne(#zb.wartoZabrac("cuchnacego dlugorekiego orka").warte, 0, "nic nie przechodzi progu 25")
zb.progi.suma = staryProg

print("\n   unikat przechodzi zawsze, niezaleznie od progow")
zb.progi.suma, zb.progi.ochrona, zb.progi.wartosc = 99, 99, 99999999
zb.zapiszPrzedmiot{
  klucz = wl.txt.norm("swiecacy drobiazg"), nazwa = "swiecacy drobiazg",
  rodzaj = "inne", unikalny = true, wartosc = 1,
}
zb.zapiszLup(wl.lup.linia(
  "Cialo testowego stwora rozklada sie, pozostawiajac po sobie smetne resztki, " ..
  "w postaci swiecacego drobiazgu."))
local unikat = zb.wartoZabrac("testowego stwora")
rowne(#unikat.warte, 1, "unikat mimo absurdalnych progow")
if unikat.warte[1] then rowne(unikat.warte[1].powod, "UNIKAT", "z powodem UNIKAT") end
zb.progi.suma, zb.progi.ochrona, zb.progi.wartosc = staryProg, 9, 100000

print("\n   nieznany mob to cisza, nie pusta ramka")
local nieznany = zb.wartoZabrac("zlotego smoka")
rowne(nieznany.znane, 0, "nic o nim nie wiemy")
rowne(#nieznany.warte, 0, "wiec nie ma czego podpowiadac")

-- ===========================================================================
print("\n-- ziolo nie wchodzi do katalogu --")
-- ===========================================================================
-- Druga bramka, niezalezna od rozpoznania w wl.ocen: to ten modul odpowiada
-- za zawartosc katalogu, wiec sprawdzamy go osobno - na wypadek, gdyby ziolo
-- przyszlo tu inna droga niz przez nasluch "ocen".

local przedZiolem = zb.przedmioty:ile()

local ziolo = {
  klucz = "poduszkowaty pekaty grzyb", nazwa = "poduszkowaty pekaty grzyb",
  rodzaj = "inne", ziolo = true, waga = 21, wartosc = 0,
}
local wiersz, nowy = zb.zapiszPrzedmiot(ziolo)
rowne(wiersz, nil, "zapis ziola nic nie zwraca")
rowne(nowy, false, "i nie melduje nowego przedmiotu")
rowne(zb.przedmioty:ile(), przedZiolem, "katalog nie urosl ani o wiersz")
rowne(zb.przedmioty:jeden{ klucz = "poduszkowaty pekaty grzyb" }, nil,
      "ziola nie ma w katalogu takze przy odczycie po kluczu")

-- Ten sam przedmiot BEZ flagi wchodzi normalnie - inaczej bramka blokowalaby
-- wszystko i test przechodzilby dlatego, ze nic nie dziala.
ziolo.ziolo = nil
zb.zapiszPrzedmiot(ziolo)
rowne(zb.przedmioty:ile(), przedZiolem + 1, "bez flagi ten sam wpis wchodzi")
zb.przedmioty:usun{ klucz = "poduszkowaty pekaty grzyb" }

-- ===========================================================================
print("\n-- klucz gatunkowy (log z 14.09.2026) --")
-- ===========================================================================
-- Warlock indywidualizuje moby przymiotnikami: 98 roznych nazw na 162 zabicia
-- przy dziewieciu gatunkach. Baza szukajaca po pelnej nazwie rozpoznawala moba
-- w 58% zabic; po gatunku rozpoznaje w 96% (zmierzone na prawdziwej bazie
-- uzytkownika, 623 wiersze, 217 zabic z logu).
--
-- Nie czyscimy tabeli - tak jak reszta tego pliku mierzymy PRZYROSTY,
-- a nazwy mobow sa z logu i nie kolidowaly z wczesniejszymi.

zb.zapiszLup(wl.lup.linia(
  "Cialo dlugowlosego chudego hobgoblina rozklada sie, pozostawiajac po sobie smetne resztki, w postaci wysokiej wojskowej pary butow i krotkiej bojowej wloczni."))

-- JEDEN okaz to za malo na regule gatunku (czwarty bezpiecznik, 16.09.2026):
-- boss "silny wielki gobor" z kirysem w poswiacie dawal 50 falszywych
-- podpowiedzi na 50 zwyklych goborow w jednej sesji.
rowne(#zb.coWypadaZ("czerwonookiego doswiadczonego hobgoblina"), 0,
      "rzecz widziana u JEDNEGO okazu nie przechodzi na gatunek")

-- Drugi okaz z tym samym wyposazeniem - teraz to wiedza o gatunku.
zb.zapiszLup(wl.lup.linia(
  "Cialo jednookiego wychudzonego hobgoblina rozklada sie, pozostawiajac po sobie smetne resztki, w postaci wysokiej wojskowej pary butow i zakrzywionego stalowego miecza."))

-- Zapytanie o INNY okaz tego samego gatunku: pelna nazwa nie pasuje, gatunek tak.
-- Buty widziano u dwoch okazow - przechodza; wlocznia i miecz u jednego - nie.
local inny = zb.coWypadaZ("czerwonookiego doswiadczonego hobgoblina")
rowne(#inny, 2, "inny okaz tego samego gatunku - buty z obu okazow, bez wloczni i miecza")
if #inny > 0 then
  rowne(inny[1].trafienie, "gatunkowe", "oznaczone jako trafienie gatunkowe")
  rowne(inny[1].zrodlo, "dlugowlosego chudego hobgoblina", "widac, u KTOREGO okazu")
  rowne(wl.lup.rdzen(inny[1].nazwa), wl.lup.rdzen("wysokiej wojskowej pary butow"), "przeszly buty (2 okazy)")
  rowne(wl.lup.rdzen(inny[2].nazwa), wl.lup.rdzen("wysokiej wojskowej pary butow"), "...z obu okazow")
end

-- Ten sam okaz widziany DWA RAZY w roznych przypadkach (walka: mianownik,
-- rozklad: dopelniacz) to nadal jeden okaz - inaczej boss ogladniety
-- i pochowany liczylby sie za dwoch i regula bylaby dziurawa.
zb.znaleziska:dodaj{
  klucz = "", nazwa = "krotka bojowa wlocznia", rdzen = wl.lup.rdzen("krotka bojowa wlocznia"),
  zrodlo = "Dlugowlosy chudy hobgoblin", skad = "walka", ile = 1, pewne = 1,
  gatunek = wl.lup.gatunek("Dlugowlosy chudy hobgoblin"),
  obszar = "", lokacja = "", idLokacji = "",
}
local poWalce = zb.coWypadaZ("czerwonookiego doswiadczonego hobgoblina")
rowne(#poWalce, 2, "ten sam okaz w mianowniku i dopelniaczu = jeden okaz, wlocznia nadal nie przechodzi")
zb.znaleziska:usun{ zrodlo = "Dlugowlosy chudy hobgoblin" }

-- Prog jest w zb.progi.okazy - przy 1 wraca stare zachowanie (kazdy wpis
-- pewny z rodzaju GATUNKOWE przechodzi).
local progOkazow = zb.progi.okazy
zb.progi.okazy = 1
rowne(#zb.coWypadaZ("czerwonookiego doswiadczonego hobgoblina"), 4, "progi.okazy = 1: wszystkie cztery wpisy przechodza")
zb.progi.okazy = progOkazow

-- Ten sam okaz - trafienie ma byc DOKLADNE i stac przed gatunkowym.
local ten = zb.coWypadaZ("dlugowlosego chudego hobgoblina")
ok(#ten > 0, "ten sam okaz rozpoznany")
if #ten > 0 then
  rowne(ten[1].trafienie, "dokladne", "dokladne bije gatunkowe")
end

-- NAJWAZNIEJSZE: hobgobor nie ma dostac wyposazenia hobgoblina. To 90 ze 162
-- zabic w sesji, a te dwa gatunki nie maja ANI JEDNEJ wspolnej czesci
-- wyposazenia. Na tym wywracal sie wl.lup.rdzen - oba daja "hob".
rowne(#zb.coWypadaZ("silnego wladczego hobgobora"), 0,
      "hobgobor NIE dostaje rzeczy hobgoblina")

-- Szukanie po slowie: "gobor" jest podciagiem "hobgobora", wiec zwykle
-- szukanie podciagiem laczylo te gatunki.
zb.zapiszLup(wl.lup.linia(
  "Cialo wrzeszczacego wladczego hobgobora rozklada sie, pozostawiajac po sobie smetne resztki, w postaci glebokiego mosieznego helmu i krotkiego szarego kirysu."))
rowne(#zb.coWypadaZ("gobor"), 0, "szukanie 'gobor' nie lapie hobgobora")
ok(#zb.coWypadaZ("hobgobor") > 0, "szukanie 'hobgobor' lapie hobgobora")

-- Lup Z CIALA (rzeczy noszone przy sobie) NIE uogolnia sie na gatunek:
-- zmierzone 18 przeciekow na 49 - klejnoty chodza po 4-8 gatunkach naraz.
zb.zapiszLup(wl.lup.linia(
  "Bierzesz zdobiony zloty pierscien z ciala jednookiego mlodego minotaura."))
rowne(#zb.coWypadaZ("wielkiego poteznego minotaura"), 0,
      "rzeczy z ciala nie rozlewaja sie na gatunek")

-- Wpis niepewny (dopiety po rytuale) tez nie idzie sciezka gatunkowa -
-- to domysl o jednym mobie, nie wiedza o gatunku.
zb.znaleziska:dodaj{
  klucz = "", nazwa = "widmowy dlugi miecz", rdzen = wl.lup.rdzen("widmowy dlugi miecz"),
  zrodlo = "widmowego niebezpiecznego rycerza", skad = "rozklad", ile = 1,
  pewne = 0, gatunek = wl.lup.gatunek("widmowego niebezpiecznego rycerza"),
  obszar = "", lokacja = "", idLokacji = "",
}
rowne(#zb.coWypadaZ("zlotego dumnego rycerza"), 0,
      "wpis niepewny nie rozlewa sie na gatunek")

-- ===========================================================================
print("\n-- rozklad bez rzeczy i pojemniki swiata --")
-- ===========================================================================
local przedPustym = zb.znaleziska:ile()
zb.zapiszLup(wl.lup.linia(
  "Cialo muskularnego czujnego piekielnego ogara rozklada sie, pozostawiajac po sobie tylko smetne resztki."))
rowne(zb.znaleziska:ile(), przedPustym + 1, "pusty rozklad zostawia slad w bazie")

-- Znacznik "nic nie nosil" nie moze udawac przedmiotu w podpowiedzi.
local pustyWynik = zb.wartoZabrac("dobrze zbudowanego zwinnego piekielnego ogara")
rowne(pustyWynik.nieocenione, 0, "znacznik pustego rozkladu nie udaje przedmiotu")
rowne(#pustyWynik.warte, 0, "i nie ma czego brac")

-- Rzecz z urny nie moze zostac dopieta do swiezo pochowanego moba: zrodlo jest
-- znane i NIE jest nim mob. Przy starym wzorcu nazwa urny wklejala sie
-- dodatkowo do nazwy przedmiotu.
zb.zapamietajRytual("widmowego niebezpiecznego rycerza")
zb.zapiszLup(wl.lup.linia(
  "Bierzesz lodowa kunsztowna pawez otoczona delikatna szara poswiata z ofiarnej poteznej urny."))
local pawez = zb.znaleziska:jeden{ rdzen = wl.lup.rdzen("lodowa kunsztowna pawez otoczona delikatna szara poswiata") }
ok(pawez ~= nil, "przedmiot z urny zapisany")
if pawez then
  rowne(pawez.skad, "skrzynia", "skad = skrzynia, NIE rytual")
  rowne(pawez.zrodlo, "", "zadnego moba nie przypisano")
  rowne(pawez.nazwa, "lodowa kunsztowna pawez otoczona delikatna szara poswiata",
        "nazwa bez doklejonej nazwy urny")
end

-- ===========================================================================
print("\n-- przypomnienia o nieocenionych: raz na pol godziny --")
-- ===========================================================================
-- Log 15.09 13:30-15:10: 146 zabic hobgoblinow z tym samym toporem = 146
-- linii "nie ocenialem jeszcze: zakrzywionym ciezkim toporem". Po zmianie
-- ta sama nazwa wraca dopiero po progi.przypomnienieS.
zb.przypomniane = {}
local t0 = 1000
local a1 = zb.doPrzypomnienia({ "zakrzywionym ciezkim toporem", "inkrustowanym ciezkim buzdyganem" }, t0)
rowne(#a1, 2, "pierwszy raz: obie rzeczy do przypomnienia")
local a2 = zb.doPrzypomnienia({ "zakrzywionym ciezkim toporem" }, t0 + 60)
rowne(#a2, 0, "minute pozniej ta sama rzecz: cicho")
local a3 = zb.doPrzypomnienia({ "zakrzywionym ciezkim toporem", "stalowym szerokim bulatem" }, t0 + 120)
rowne(#a3, 1, "nowa rzecz obok znanej: tylko nowa")
rowne(a3[1], "stalowym szerokim bulatem", "...i jest to ta nowa")
local a4 = zb.doPrzypomnienia({ "Zakrzywionym  ciezkim toporem" }, t0 + 180)
rowne(#a4, 0, "wielkosc liter i podwojne spacje nie robia nowej rzeczy (klucz przez norm)")
local a5 = zb.doPrzypomnienia({ "zakrzywionym ciezkim toporem" }, t0 + zb.progi.przypomnienieS)
rowne(#a5, 1, "po uplywie progu rzecz wraca")
rowne(#zb.doPrzypomnienia({}, t0), 0, "pusta lista -> pusta lista")
rowne(#zb.doPrzypomnienia(nil, t0), 0, "nil -> pusta lista, bez bledu")

-- osobna pamiec dla "warto wziac" (log 16.09.2026 22:24-23:20: 22 orki, 22 razy
-- "warto wziac: ciezkie czarne spodnie") - liczniki nie mieszaja sie z "nie ocenialem"
local w1 = zb.doPrzypomnienia({ "ciezkie czarne spodnie" }, t0, zb.przypomnianeWarte)
rowne(#w1, 1, "warte: pierwszy raz przechodzi")
rowne(#zb.doPrzypomnienia({ "ciezkie czarne spodnie" }, t0 + 60, zb.przypomnianeWarte), 0, "warte: drugi raz po minucie - cisza")
rowne(#zb.doPrzypomnienia({ "ciezkie czarne spodnie" }, t0 + 60), 1, "...a w pamieci 'nie ocenialem' ta nazwa jest swieza (osobne liczniki)")

-- ===========================================================================
print("\n-- SZUM PO ZABICIU: kosztownosci i to, co juz nosisz --")
-- ===========================================================================
-- Kosztownosci (symbole, krysztaly, klejnoty) nie sa sprzetem - "nie ocenialem
-- jeszcze: splugawiony symbol" to szum (log 17.09.2026). Klasyfikuje plecak,
-- ladowany tu dopiero teraz - bez niego zbrojownia niczego nie odsiewa.
rowne(zb.czyKosztownosc("splugawiony symbol"), false, "bez plecaka: nic nie jest kosztownoscia (nie zgadujemy)")
assert(loadfile(BASE .. "/modules/wiedza/widok.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/bloki.lua"))()(wl)
assert(loadfile(BASE .. "/modules/plecak.lua"))()(wl)
ok(zb.czyKosztownosc("splugawiony symbol"), "symbol to kosztownosc")
ok(zb.czyKosztownosc("przezroczysty teczowy krysztal"), "krysztal to kosztownosc")
ok(zb.czyKosztownosc("czarny onyks"), "onyks to kosztownosc")
ok(not zb.czyKosztownosc("czarna ciezka szabla"), "szabla to sprzet")
ok(not zb.czyKosztownosc("skorzane smierdzace splugawione spodnie"), "spodnie to sprzet")
zb.zapiszLup(wl.lup.linia("Bierzesz splugawiony symbol i przezroczysty teczowy krysztal z ciala energicznego malego splugawionego goblina."))
local goblin = zb.wartoZabrac("energicznego malego splugawionego goblina")
rowne(goblin.nieocenione, 0, "symbol i krysztal nie licza sie jako 'nie ocenialem'")

-- to, co juz nosisz (manekin zbrojmistrza), nie wraca jako "warto wziac"
-- - chyba ze przeszlo przez wartosc / UNIKAT / LEGENDE
wl.zbrojmistrz = { stan = { ja = { noszone = { "ciezkie czarne spodnie" }, trzymane = {} },
                            najemnik = { noszone = {}, trzymane = { { nazwa = "czarna ciezka szable", reka = "prawej" } } } } }
ok(zb.noszone("ciezkie czarne spodnie"), "spodnie: nosisz")
ok(zb.noszone("czarna ciezka szabla"), "szabla: najemnik trzyma (biernik vs mianownik)")
ok(not zb.noszone("rogaty ciezki helm"), "helm: nikt nie nosi")
local ork = zb.wartoZabrac("cuchnacego dlugorekiego orka")
rowne(#ork.warte, 0, "szabla (suma 21) znika z 'warto wziac', bo najemnik ja juz trzyma")
wl.zbrojmistrz = nil
rowne(#zb.wartoZabrac("cuchnacego dlugorekiego orka").warte, 1, "bez zbrojmistrza: szabla wraca")

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("   - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ZBROJOWNI ZALICZONE")
