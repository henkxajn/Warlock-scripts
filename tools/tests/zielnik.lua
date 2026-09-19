-- Test zielnika (modules/wiedza/ziola.lua + modules/zielnik.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. wl.ziola.rozpoznaj na KAZDYM unikalnym opisie ziola z logow i ze starej
--      bazy (tools/tests/logi/ziola_opisy.txt, 51 opisow) - oczekiwany gatunek
--      sprawdzony recznie z trescia; do tego formy, ktorych slownik nie zna
--      (lacina w apostrofach -> nazwa czytana wstecz; w nawiasie -> lacina);
--   2. tagi dzialania i linia "Wiesz jak rozpoznac" -> RZGK;
--   3. wl.ocen: cena ziola "jest to 1 sztuka warta ..." (inna forma niz bron);
--   4. obieg: "Znajdujesz X" -> zalazek + miejsce z GMCP + "ocen X" (pelna
--      nazwa, nie "ocen ziolo"); blok "ocen" -> wpis pod MIANOWNIKIEM,
--      zalazek przeniesiony, licznik zachowany; grzyb (biernik != mianownik);
--      ocena INNEGO ziola niz znalezione trafia pod wlasna nazwe (to byl blad
--      starego zielnika: 11/98 opisow pod zlym wpisem);
--   4b. log 19.09.2026: "Nie znajdujesz tego co chciales, lecz udaje ci sie
--      znalezc X" (druga forma znaleziska), kwiat paproci (osobna linia, licznik,
--      kalendarz), reczna nazwa rowna slownikowej -> slownik, ta sama nazwa
--      = dwa gatunki (Borowik szatanski/szlachetny -> "takze"), liczba mnoga
--      nazw (regula + forma z gry), skrot "zielnik <nazwa> = X";
--   5. "Co chcesz ocenic?" -> jedno awaryjne "ocen ziolo", nie wiecej;
--   6. tryby auto (zawsze / nowe / nie);
--   7. komendy: lista, karta, nazwa (reczna wygrywa z automatem; pusta = powrot),
--      notka, gdzie, usun z potwierdzeniem, szukanie po tagu;
--   8. import starej bazy: opis laduje pod nazwa z naglowka oceny, nie pod
--      starym kluczem; reczna nazwa tylko tam, gdzie gra nie podaje gatunku;
--      inna stara nazwa -> notka "dawniej";
--   9. uspienie starego skryptu Herb przy ladowaniu;
--  10. karta: zadna wypisana linia nie jest szersza niz 92 znaki.
-- Linie z gry przepisane doslownie z logow 12-15.09.2026.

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
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger" }) do _G[n] = newId end
local timery = {}
function tempTimer(s, fn) timery[#timery + 1] = fn return newId() end
local function odpalTimery()
  local t = timery; timery = {}
  for _, fn in ipairs(t) do fn() end
end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
function registerAnonymousEventHandler() return newId() end
local zabiteAliasy = {}
function killAlias(n) zabiteAliasy[#zabiteAliasy + 1] = n return true end
for _, n in ipairs({ "killTrigger", "killKey", "killTimer",
                     "killAnonymousEventHandler", "disableTrigger" }) do _G[n] = function() return true end end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

-- Stary skrypt z profilu - ma zostac uspiony przy ladowaniu.
Herb = { enabled = true, alias = 77, wylaczony = 0 }
function Herb.disable() Herb.enabled = false; Herb.wylaczony = Herb.wylaczony + 1 end

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
for _, m in ipairs({ "wspolne/narzedzia.lua", "wspolne/baza.lua", "wspolne/bloki.lua",
                     "wiedza/skale.lua", "wiedza/ocen.lua", "wiedza/lup.lua", "wiedza/widok.lua",
                     "wiedza/zbrojownia.lua", "wiedza/zbrojownia_ui.lua", "wiedza/ziola.lua",
                     "najemnik.lua", "zielnik.lua" }) do
  assert(loadfile(BASE .. "/modules/" .. m))()(wl)
end

local Z, ZI, W = wl.zielnik, wl.ziola, wl.widok
ok(Z ~= nil and ZI ~= nil, "moduly wystawiaja wl.zielnik i wl.ziola")

local function tekstEkranu()
  return (table.concat(wypisane):gsub("<[^>]+>", ""))
end
local function wyczysc() wypisane = {}; wyslane = {} end

-- ============================================================================
print("\n=== 1. rozpoznawanie gatunku na wszystkich opisach z gry ===")
-- ============================================================================
local ile, trafione = 0, 0
for linia in io.lines(BASE .. "/tools/tests/logi/ziola_opisy.txt") do
  if not linia:match("^#") and linia ~= "" then
    local found, oczekiwany, wiesz, opis = linia:match("^(.-)\t(.-)\t(.-)\t(.*)$")
    ile = ile + 1
    local r = ZI.rozpoznaj(opis)
    local dostal = r and r.gatunek or "???"
    if dostal == oczekiwany then trafione = trafione + 1 end
    ok(dostal == oczekiwany, string.format("%-36s -> %-26s [%s]", found, oczekiwany, r and r.jak or "-")
       .. (dostal ~= oczekiwany and ("  DOSTALEM: " .. dostal) or ""))
    if wiesz ~= "" then
      ok(ZI.znajomosc(wiesz) ~= nil, "  znajomosc odczytana z: " .. wiesz:sub(1, 40))
    end
  end
end
ok(ile == 51, "w pliku jest 51 opisow (jest " .. ile .. ")")
print(string.format("  rozpoznane: %d/%d", trafione, ile))

-- formy, ktorych slownik NIE zna
local r = ZI.rozpoznaj("Masz przed soba niewielka rosline. Jest to Krwawnik pospolity, czyli 'Achillea millefolium', ziolo tamujace krew.")
rowne(r and r.gatunek, "Krwawnik pospolity", "nieznany gatunek z 'czyli' - nazwa czytana wstecz od laciny")
rowne(r and r.lacina, "Achillea millefolium", "  ...z lacina z apostrofow")
rowne(r and r.jak, "wstecz", "  ...oznaczony jako 'wstecz'")

r = ZI.rozpoznaj("Jest to Kozlek lekarski, 'Valeriana officinalis'. Uspokaja.")
rowne(r and r.gatunek, "Kozlek lekarski", "nieznany gatunek BEZ 'czyli' przed lacina")

r = ZI.rozpoznaj("W dloni trzymasz kwiat nagietka (Calendula officinalis), ktory goi rany.")
rowne(r and r.gatunek, "Calendula officinalis", "nieznana lacina w nawiasie - nazwa = lacina")
rowne(r and r.jak, "nawias", "  ...oznaczona jako 'nawias'")

r = ZI.rozpoznaj("Jest to kurka, czyli 'Cantherellus cibarius'.")
rowne(r and r.gatunek, "Pieprznik jadalny", "znana lacina wygrywa z tym, co stoi przed nia")

r = ZI.rozpoznaj("Jest to kurka, czyli 'Xxxx yyyy'.")
rowne(r and r.jak, "rdzen", "nazwa z malej litery przed nieznana lacina - nie zmyslamy 'Jest to kurka', bierzemy rdzen")

r = ZI.rozpoznaj("Bron na ktora patrzysz nie przypomina w niczym klasycznego noza. Dluga, wykonana z dobrej jakosci stali klinga (zamiast noza) tnie.")
ok(r == nil, "opis broni - zadnego gatunku (nawias bez laciny nie liczy sie)")

r = ZI.rozpoznaj("Rosnie maksymalnie wysoko. Nic wiecej nie wiesz.")
ok(r == nil, "'maksymalnie' NIE jest makiem (cale slowo, nie rdzen)")
r = ZI.rozpoznaj("Kwiat pospolitego maku polnego.")
rowne(r and r.gatunek, "Mak polny", "'maku' jest makiem")

-- ============================================================================
print("\n=== 2. tagi i znajomosc ===")
-- ============================================================================
local function tagiTekst(opis) return table.concat(ZI.tagi(opis), ",") end
rowne(tagiTekst("Sa to zdzbla najzwyczajniejszej w swiecie trawy. Nie maja zadnego zastosowania w lecznictwie - porastaja pobocza."),
      "", "trawa: 'w lecznictwie' NIE daje tagu leczy")
rowne(tagiTekst("Masz przed soba zwykla jarzebina, przysmak wszelakich ptakow. Mozna sie nia powaznie zatruc."),
      "trujace", "jarzebina: trujace, a 'przysmak' nie daje jadalne")
rowne(tagiTekst("Jest to mieta, ktora powachana moze zregenerowac twoje zmeczenie."), "zmeczenie", "mieta: zmeczenie")
rowne(tagiTekst("sok, ktory wycisniety na rany przyspiesza ich gojenie"), "leczy", "dziewanna: leczy")
rowne(table.concat(ZI.tagi("Jadalny.", { tagi = { "przyprawa" } }), ","), "jadalne,przyprawa", "tagi ze slownika + z opisu, posortowane")

rowne(ZI.znajomosc("Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.").skrot, "RZGK", "znajomosc pelna: RZGK")
rowne(ZI.znajomosc("Wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo.").skrot, "RZG.", "bez 'kiedy': RZG.")
rowne(ZI.znajomosc("Wiesz jak rozpoznac, i umiesz znalezc to ziolo.").skrot, "RZ..", "tylko rozpoznac i znalezc: RZ..")
rowne(ZI.znajomosc("Nie wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo.").skrot, ".ZG.", "'Nie wiesz jak rozpoznac': .ZG.")
rowne(ZI.znajomosc("> Wiesz jak rozpoznac, i umiesz znalezc to ziolo.").skrot, "RZ..", "prompt przyklejony do linii nie przeszkadza")
ok(ZI.znajomosc("Oceniasz, ze dlugi prosty lisc wazy 3 gramy") == nil, "inna linia -> nil")
rowne(ZI.znajomoscSlowami("RZ.."), "rozpoznajesz, umiesz znalezc", "znajomosc slowami")

-- ============================================================================
print("\n=== 3. wl.ocen: cena ziola ===")
-- ============================================================================
local blokPaprotka = {
  "Starannie oceniasz dluga lisciasta rosline.",
  "Roslina o dlugiej, sztywnej lodydze z lancetowatymi, zabkowanymi liscmi ulozonymi w jednej plaszczyznie pojawiajacymi sie pojedynczo na plozacym sie klaczu. Ciemnozielona barwa z wierzchu na dole przechodzi w nieco jasniejsza. Bez watpienia jest to przedstawicielka jednej z rozlicznych paproci - Paprotka zwyczajna, czyli 'Polypodium vulgare'.",
  "",
  "Oceniasz, ze dluga lisciasta roslina wazy 11 gramow, zas jej objetosc wynosi 3 mililitry.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 7 srebrnych i 15 miedzianych monet.",
  "Wyglada na to, ze moglaby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.",
  ">",
}
local rp = wl.ocen.przedmiot(blokPaprotka)
ok(rp and rp.ziolo, "blok paprotki rozpoznany jako ziolo")
rowne(rp and rp.nazwa, "dluga lisciasta roslina", "mianownik z linii o wadze")
rowne(rp and rp.nazwaBiernik, "dluga lisciasta rosline", "biernik z naglowka")
rowne(rp and rp.wartosc, 7 * 250 + 15, "cena ziola 'jest to 1 sztuka warta 7 srebrnych i 15 miedzianych' -> miedziaki")
rowne(rp and rp.sztuk, 1, "liczba sztuk")
rowne(rp and rp.waga, 11, "waga")

local blokAmarylis = {
  "Starannie oceniasz rozowo-czerwony grzbiecisty kwiat.",
  "Masz przed soba kwiat o wysokosci okolo jednego saznia. Ziolo to jet nazywane amarylisem (Amaryllis belladonna). Jego korona jest grzbiecista, koloru rozowo-czerwonego. Posiada rowniez krotka rurke. Przewaznie hoduje sie ja, jednak gdzieniegdzie rosnie rowniez dziko.",
  "", "",
  "Oceniasz, ze rozowo-czerwony grzbiecisty kwiat wazy 7 gramow, zas jego objetosc wynosi 2 mililitry.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 38 srebrnych monet.",
  "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i umiesz znalezc to ziolo.",
  ">",
}
local ra = wl.ocen.przedmiot(blokAmarylis)
rowne(ra and ra.wartosc, 38 * 250, "cena '38 srebrnych monet'")

-- ============================================================================
print("\n=== 4. obieg: Znajdujesz -> ocen -> baza ===")
-- ============================================================================
gmcp = { Room = { Info = { id = "1001", nazwa = "W lesie", obszar = "Las Pradawny" } } }

wyczysc()
Z.znaleziono("dluga lisciasta rosline")
local w = Z.poBierniku("dluga lisciasta rosline")
ok(w ~= nil, "po 'Znajdujesz' jest zalazek wpisu")
rowne(w and w.ile, 1, "  ...z licznikiem 1")
rowne(w and w.gatunek, "", "  ...bez gatunku (jeszcze nie oceniane)")
ok(tekstEkranu():find("gatunek nieznany", 1, true) ~= nil, "  ...na ekranie: gatunek nieznany")
rowne(#Z.miejsca:znajdz{ klucz = w.klucz }, 1, "  ...miejsce z GMCP zapisane")
rowne(Z.miejsca:jeden{ klucz = w.klucz }.obszar, "Las Pradawny", "  ...z obszarem")
ok(Z.oczekuje ~= nil, "  ...czekamy na ocene")
rowne(#wyslane, 0, "  ...'ocen' idzie z opoznieniem (timer), nie od razu")
odpalTimery()
rowne(wyslane[1], "ocen dluga lisciasta rosline", "  ...wyslane 'ocen <pelna nazwa>', nie 'ocen ziolo'")

wyczysc()
local wpis, co = Z.zOceny(rp)
rowne(co, "rozpoznane", "ocena paprotki: zalazek -> rozpoznane")
rowne(wpis and wpis.klucz, "dluga lisciasta roslina", "  ...wpis pod MIANOWNIKIEM")
rowne(wpis and wpis.biernik, "dluga lisciasta rosline", "  ...z biernikiem")
rowne(wpis and wpis.gatunek, "Paprotka zwyczajna", "  ...gatunek")
rowne(wpis and wpis.lacina, "Polypodium vulgare", "  ...lacina")
rowne(wpis and wpis.znajomosc, "RZGK", "  ...znajomosc")
rowne(wpis and wpis.wartosc, 7 * 250 + 15, "  ...cena")
rowne(wpis and wpis.ile, 1, "  ...licznik przeniesiony z zalazka")
ok(Z.poBierniku("dluga lisciasta rosline") ~= nil and Z.poKluczu("dluga lisciasta rosline") == nil,
   "  ...zalazka pod biernikiem juz nie ma, biernik prowadzi do wpisu")
rowne(#Z.miejsca:znajdz{ klucz = "dluga lisciasta roslina" }, 1, "  ...miejsce przeniesione pod nowy klucz")
rowne(#Z.miejsca:znajdz{ klucz = "dluga lisciasta rosline" }, 0, "  ...i zniknelo spod starego")
ok(Z.oczekuje == nil, "  ...oczekiwanie na ocene zdjete")
ok(tekstEkranu():find("rozpoznane", 1, true) ~= nil and tekstEkranu():find("Paprotka zwyczajna", 1, true) ~= nil,
   "  ...na ekranie: rozpoznane + gatunek")

wyczysc()
Z.zOceny(rp)
ok(tekstEkranu() == "", "ta sama ocena drugi raz: cisza (bez zmian)")

wyczysc()
Z.znaleziono("dluga lisciasta rosline")
rowne(Z.poKluczu("dluga lisciasta roslina").ile, 2, "drugie 'Znajdujesz' tej samej rosliny: licznik 2 (po bierniku)")
ok(tekstEkranu():find("Paprotka zwyczajna", 1, true) ~= nil, "  ...na ekranie od razu gatunek")
ok(tekstEkranu():find("x2", 1, true) ~= nil, "  ...i x2")
rowne(Z.miejsca:jeden{ klucz = "dluga lisciasta roslina", idLokacji = "1001" }.ile, 2, "  ...miejsce: 2 razy tutaj")

-- grzyb: biernik "dzwonkowatego chudego grzyba", mianownik "dzwonkowaty chudy grzyb"
local blokGrzyb = {
  "Starannie oceniasz dzwonkowatego chudego grzyba.",
  "Guzikowaty kapelusz o lekko czerwonawym zabarwieniu i srednicy okolo dwoch centymetrow, podtrzymywany na chudej czarnej nozce. Jest to Twardzioszek czosnaczek, czyli 'Marasmius scorodonius', czesto uzywany jako przyprawa (zamiast czosnku).",
  "",
  "Oceniasz, ze dzwonkowaty chudy grzyb wazy 5 gramow, zas jego objetosc wynosi 1 mililitr.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 44 srebrne monety.",
  "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.",
  ">",
}
wyczysc()
Z.znaleziono("dzwonkowatego chudego grzyba")
odpalTimery()
Z.zOceny(wl.ocen.przedmiot(blokGrzyb))
local g = Z.poKluczu("dzwonkowaty chudy grzyb")
ok(g ~= nil, "grzyb: wpis pod mianownikiem 'dzwonkowaty chudy grzyb'")
rowne(g and g.biernik, "dzwonkowatego chudego grzyba", "  ...biernik zapamietany")
rowne(g and g.gatunek, "Twardzioszek czosnaczek", "  ...gatunek")
rowne(g and g.ile, 1, "  ...licznik z zalazka")
rowne(Z.ziola:ile(), 2, "  ...w bazie sa 2 wpisy, nie 3 (zalazek scalony)")
wyczysc()
Z.znaleziono("dzwonkowatego chudego grzyba")
rowne(Z.poKluczu("dzwonkowaty chudy grzyb").ile, 2, "  ...kolejne 'Znajdujesz' grzyba trafia po bierniku")

-- ocena INNEGO ziola niz znalezione
local blokPoziomka = {
  "Starannie oceniasz czerwony niepozorny owoc.",
  "Maly owoc, barwy czerwonej. Jego powierzchnia jest chropowata, pokryta malutkimi, zoltymi ziarenkami. Jest lekko podluzny w ksztalcie, rozpoznajesz, ze to Poziomka pospolita, czyli 'Fragaria vesca'.",
  "",
  "Oceniasz, ze czerwony niepozorny owoc wazy 2 gramy, zas jego objetosc wynosi 1 mililitr.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 11 srebrnych i 9 miedzianych monet.",
  "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.",
  ">",
}
wyczysc()
Z.znaleziono("czerwony maly owoc")
odpalTimery()
wpis, co = Z.zOceny(wl.ocen.przedmiot(blokPoziomka))
rowne(co, "nowe", "ocena poziomki po znalezieniu maliny: poziomka to NOWY wpis")
rowne(wpis and wpis.klucz, "czerwony niepozorny owoc", "  ...pod swoja nazwa")
rowne(Z.poKluczu("czerwony maly owoc").gatunek, "", "  ...malina zostaje bez gatunku - nie dostaje cudzego opisu")
ok(Z.oczekuje ~= nil and Z.oczekuje.biernik == "czerwony maly owoc", "  ...oczekiwanie na ocene maliny trwa")
ok(tekstEkranu():find("nowe w zielniku", 1, true) ~= nil, "  ...na ekranie: nowe w zielniku")

-- ============================================================================
print("\n=== 4b. log 19.09.2026: 'Nie znajdujesz...', kwiat paproci, dwa gatunki pod jedna nazwa ===")
-- ============================================================================
local function triggerKod(nazwa)
  for _, spec in ipairs(zarejestrowane) do if spec.name == nazwa then return spec.code end end
end
local function odpalTrigger(nazwa, linia, dopasowania)
  _G.line = linia
  _G.matches = dopasowania
  triggerKod(nazwa)()
  _G.matches = nil
end
-- "szukaj jemioly" tam, gdzie jej nie ma: gra daje cos innego (40 razy w logu)
wyczysc()
odpalTrigger("zielnik-nie-znajdujesz",
  "Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc jasnoszary rozgaleziony korzen.",
  { "", "jasnoszary rozgaleziony korzen" })
ok(Z.poBierniku("jasnoszary rozgaleziony korzen") ~= nil, "'Nie znajdujesz tego co chciales, lecz...' zaklada wpis jak 'Znajdujesz'")
odpalTimery()
rowne(wyslane[1], "ocen jasnoszary rozgaleziony korzen", "  ...i wysyla 'ocen <nazwa>'")
ok(tekstEkranu():find("(zielnik)", 1, true) ~= nil, "  ...z linia (zielnik)")

-- kwiat paproci: osobna linia, bez "Znajdujesz"; zielnik liczy i woli kalendarz
local kwiatyKal = {}
wl.kalendarz = { poKwiecie = function(l) kwiatyKal[#kwiatyKal + 1] = l end }
wyczysc()
local liniaKwiatu = "Po dokladnym przygladnieciu sie dlugiej lisciastej roslinie ktora znalazles zauwazasz cos dziwnego - czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach."
odpalTrigger("zielnik-kwiat-paproci", liniaKwiatu, { "", "czerwonozloty pozwijany kwiat" })
ok(tekstEkranu():find("KWIAT PAPROCI!", 1, true) ~= nil, "kwiat paproci: wykrzyknik na ekranie")
rowne(Z.licznik.kwiaty, 1, "  ...licznik kwiatow 1")
rowne(#kwiatyKal, 1, "  ...kalendarz dostal linie (godzina gry do okna)")
ok(Z.poBierniku("czerwonozloty pozwijany kwiat") ~= nil, "  ...wpis zalozony")
odpalTimery()
rowne(wyslane[#wyslane], "ocen czerwonozloty pozwijany kwiat", "  ...ocen pelna nazwa")
wl.kalendarz = nil
-- ocena kwiatu: slownik zna 'Osmunda regalis' (gola lacina)
local blokKwiat = {
  "Starannie oceniasz czerwonozloty pozwijany kwiat.",
  "Kwiat wyrastajacy bezposrednio z lodygi paproci, zwanej Krolewska, lub jak uczeni mawiaja - Osmunda regalis, wyglada troche jak zawinieta gorna czesc mlodziutkiej lodygi czesciowo przeksztalconej w sporofilostany. Masz pewnosc, ze jest to legendarny kwiat paproci majacy mistyczne moce, zdolny nawet, przy odpowiedniej wiedzy, przywracac zycie i zdrowie. Suszony traci czesc nadprzyrodzonych mocy leczniczych.",
  "", "",
  "Oceniasz, ze czerwonozloty pozwijany kwiat wazy 10 gramow, zas jego objetosc wynosi 3 mililitry.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 22 zlote monety.",
  "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i nie umiesz znalezc to ziolo.",
  ">",
}
-- gracz nazwal go recznie 'Kwiat Paproci' (log 19.09) - slownik mowi to samo, wiec przejmuje pisownie
Z.komenda("czerwonozloty pozwijany kwiat = Kwiat Paproci")
rowne(Z.poKluczu("czerwonozloty pozwijany kwiat").jak, "reka", "skrot 'zielnik <nazwa> = X' (bez slowa nazwa) dziala")
wyczysc()
wpis, co = Z.zOceny(wl.ocen.przedmiot(blokKwiat))
rowne(wpis and wpis.gatunek, "Kwiat paproci", "reczna 'Kwiat Paproci' = slownikowy 'Kwiat paproci' -> pisownia ze slownika")
rowne(wpis and wpis.lacina, "Osmunda regalis", "  ...z lacina")
rowne(wpis and wpis.jak, "lacina", "  ...juz nie 'reka'")
rowne(wpis and wpis.znajomosc, "R...", "  ...'nie umiesz znalezc' = brak Z (bylo czytane jako umiesz)")
rowne(wpis and wpis.wartosc, 22 * 25000, "  ...22 zlote")
ok((wpis.tagi or ""):find("legenda", 1, true) ~= nil and (wpis.tagi or ""):find("leczy", 1, true) ~= nil, "  ...tagi: legenda, leczy")

-- ta sama nazwa, dwa gatunki: Borowik szatanski / szlachetny
local function blokBorowik(gatunekZdanie, cena)
  return {
    "Starannie oceniasz poduszkowatego pekatego grzyba.",
    "Zwarty, poczatkowo polkolisty, pozniej poduszkowato wypukly kapelusz ma barwe brudnoszara. Wsparty jest na pekatym trzonku. " .. gatunekZdanie,
    "",
    "Oceniasz, ze poduszkowaty pekaty grzyb wazy 21 gramow, zas jego objetosc wynosi 6 mililitrow.",
    "Wydaje ci sie, ze jest to 1 sztuka warta " .. cena .. ".",
    "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
    "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.",
    ">",
  }
end
wyczysc()
Z.znaleziono("poduszkowatego pekatego grzyba"); odpalTimery()
wpis, co = Z.zOceny(wl.ocen.przedmiot(blokBorowik("Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', znany grzyb trujacy.", "40 srebrnych monet")))
rowne(wpis and wpis.gatunek, "Borowik szatanski", "pierwsza ocena: Borowik szatanski")
rowne(wpis and wpis.takze, "", "  ...bez 'takze'")
wyczysc()
wpis, co = Z.zOceny(wl.ocen.przedmiot(blokBorowik("Rozpoznajesz, iz jest to Borowik szlachetny, czyli 'Boletus edulis', bardzo smaczny grzyb jadalny.", "1 zlota i 4 srebrne monety")))
rowne(co, "rozpoznane", "druga ocena tej samej nazwy: inny gatunek -> 'rozpoznane'")
rowne(wpis and wpis.gatunek, "Borowik szlachetny", "  ...biezacy gatunek = z ostatniej oceny")
rowne(wpis and wpis.takze, "Borowik szatanski 'Boletus satanas'", "  ...poprzedni zapamietany w 'takze'")
ok(tekstEkranu():find("ta sama nazwa bywa tez: Borowik szatanski", 1, true) ~= nil, "  ...na ekranie ostrzezenie o dwoch gatunkach")
wyczysc()
wpis, co = Z.zOceny(wl.ocen.przedmiot(blokBorowik("Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', znany grzyb trujacy.", "40 srebrnych monet")))
rowne(wpis and wpis.gatunek, "Borowik szatanski", "trzecia ocena: znow szatanski")
rowne(wpis and wpis.takze, "Borowik szlachetny 'Boletus edulis'", "  ...szlachetny przeszedl do 'takze' (nie ma duplikatow)")
Z.ziola:usun{ klucz = "poduszkowaty pekaty grzyb" }
Z.ziola:usun{ klucz = "czerwonozloty pozwijany kwiat" }
Z.ziola:usun{ klucz = "jasnoszary rozgaleziony korzen" }

-- liczba mnoga: regula na nazwach z logow (formy potwierdzone przez gre w komentarzu)
local MNOGIE = {
  { "czerwonozloty pozwijany kwiat", "czerwonozlote pozwijane kwiaty" },
  { "dluga lisciasta roslina", "dlugie lisciaste rosliny" },
  { "poduszkowaty pekaty grzyb", "poduszkowate pekate grzyby" },        -- gra: "dwa poduszkowate pekate grzyby"
  { "jasnoszary rozgaleziony korzen", "jasnoszare rozgalezione korzenie" }, -- gra: "dwa jasnoszare rozgalezione korzenie"
  { "rozowy miesisty kwiat", "rozowe miesiste kwiaty" },                -- gra: "dwa rozowe miesiste kwiaty"
  { "wlosiasty lisc", "wlosiaste liscie" },                             -- alias gracza: "wez wlosiaste liscie"
  { "nerwiasty lancetowaty lisc", "nerwiaste lancetowate liscie" },     -- alias gracza
  { "okragly zielony kwiatek", "okragle zielone kwiatki" },             -- sloik: "okragle zielone kwiatki"
  { "lekki rozowawy kwiat", "lekkie rozowawe kwiaty" },                 -- sloik
  { "kruchy bialy kwiat", "kruche biale kwiaty" },                      -- sloik
  { "czerwony maly owoc", "czerwone male owoce" },                      -- sloik
  { "rozlozysty fioletowo-bialy kwiat", "rozlozyste fioletowo-biale kwiaty" }, -- sloik
  { "ukwiecona niedluga galazka", "ukwiecone niedlugie galazki" },
  { "wilgotny polyskliwy mech", "wilgotne polyskliwe mchy" },
  { "aromatyczne pnacze", "aromatyczne pnacza" },
  { "maly zolty grzyb", "male zolte grzyby" },
  { "dzwonkowaty chudy grzyb", "dzwonkowate chude grzyby" },            -- gra: "dwa dzwonkowate chude grzyby"
}
for _, para in ipairs(MNOGIE) do
  local f, skad = Z.formaMnoga(para[1])
  rowne(f, para[2], "mnoga: " .. para[1])
  rowne(skad, "regula", "  ...z reguly")
end
-- forma z gry wygrywa z regula
Z.znaleziono("dluga lisciasta rosline")
local wz = Z.zapamietajMnoga("dwie dlugie lisciaste rosliny")
ok(wz == nil, "zapamietajMnoga dostaje forme BEZ liczebnika (z liczebnikiem nie pasuje)")
wz = Z.zapamietajMnoga("dlugie lisciaste rosliny")
rowne(wz and wz.klucz, "dluga lisciasta roslina", "mnoga z gry dopasowana po temacie do paprotki")
rowne(select(2, Z.formaMnoga(Z.poKluczu("dluga lisciasta roslina"))), "gra", "  ...i od teraz formaMnoga bierze ja z bazy")
-- 19.09.2026 wieczorem: po liczebniku 5+ gra pisze dopelniacz ("Bierzesz 50
-- czerwonozlotych pozwijanych kwiatow", "35 dlugich lisciastych roslin") i to
-- trafialo do bazy jako liczba mnoga -> przesyp slal "wez ... kwiatow"
for _, n in ipairs({ 2, 3, 4, 22, 23, 24, 34, 102, 134 }) do ok(Z.liczebnikMianownik(n), "liczebnik " .. n .. ": mianownik (kwiaty)") end
for _, n in ipairs({ 1, 5, 11, 12, 13, 14, 15, 20, 21, 25, 37, 50, 112, 114 }) do ok(not Z.liczebnikMianownik(n), "liczebnik " .. n .. ": dopelniacz (kwiatow)") end
ok(Z.mnogaWyglada("czerwonozlote pozwijane kwiaty"), "mnogaWyglada: 'czerwonozlote pozwijane kwiaty' tak")
ok(Z.mnogaWyglada("wlosiaste liscie") and Z.mnogaWyglada("male fioletowe owoce") and Z.mnogaWyglada("jasnoszare rozgalezione korzenie"),
   "  ...liscie / owoce / korzenie tak")
ok(not Z.mnogaWyglada("czerwonozlotych pozwijanych kwiatow"), "  ...'czerwonozlotych pozwijanych kwiatow' NIE (-ych, -ow)")
ok(not Z.mnogaWyglada("dlugich lisciastych roslin"), "  ...'dlugich lisciastych roslin' NIE (-ich, spolgloska)")
ok(not Z.mnogaWyglada("roslin") and not Z.mnogaWyglada(""), "  ...'roslin' i pusta NIE")
rowne(Z.zapamietajMnoga("czerwonozlotych pozwijanych kwiatow", 50), nil, "zapamietajMnoga('... kwiatow', 50): odrzucone (liczebnik 5+)")
rowne(Z.zapamietajMnoga("dlugich lisciastych roslin", 35), nil, "zapamietajMnoga('... roslin', 35): odrzucone")
rowne(Z.poKluczu("dluga lisciasta roslina").mnoga, "dlugie lisciaste rosliny", "  ...zapamietana forma zostala")
rowne(Z.zapamietajMnoga("dlugich lisciastych roslin"), nil, "bez liczebnika, ale wyglada na dopelniacz: tez odrzucone")
rowne((Z.zapamietajMnoga("dlugie lisciaste rosliny", 23) or {}).klucz, "dluga lisciasta roslina", "z liczebnikiem 23: przyjete")
-- naprawa bazy: wpis z dopelniaczem zapisanym przed poprawka
local wp = Z.poKluczu("dluga lisciasta roslina"); wp.mnoga = "dlugich lisciastych roslin"; Z.ziola:zapisz(wp)
rowne(Z.naprawMnoga(), 1, "naprawMnoga: 1 wpis z dopelniaczem wykreslony")
rowne(Z.poKluczu("dluga lisciasta roslina").mnoga, "", "  ...pole puste")
rowne(Z.formaMnoga(Z.poKluczu("dluga lisciasta roslina")), "dlugie lisciaste rosliny", "  ...formaMnoga wraca do reguly: 'dlugie lisciaste rosliny'")
rowne(Z.naprawMnoga(), 0, "  ...drugi raz: nic do naprawy")
Z.zapamietajMnoga("dlugie lisciaste rosliny", 3)

-- ============================================================================
print("\n=== 5. 'Co chcesz ocenic?' ===")
-- ============================================================================
wyczysc()
ok(Z.niePotrafiOcenic() == true, "po nieprzyjetym 'ocen X' - probujemy raz jeszcze")
rowne(wyslane[1], "ocen ziolo", "  ...po staremu: 'ocen ziolo'")
ok(Z.niePotrafiOcenic() == false, "  ...ale tylko raz")
rowne(#wyslane, 1, "  ...zadnego drugiego wyslania")
Z.oczekuje = nil
ok(Z.niePotrafiOcenic() == false, "'Co chcesz ocenic?' bez naszego 'ocen' - nic")

-- ============================================================================
print("\n=== 6. tryby auto ===")
-- ============================================================================
rowne(Z.trybAuto(), "zawsze", "domyslnie: zawsze")
Z.komenda("auto nowe")
rowne(Z.trybAuto(), "nowe", "zielnik auto nowe")
wyczysc()
Z.znaleziono("dluga lisciasta rosline"); odpalTimery()
rowne(#wyslane, 0, "  ...znane ziolo w trybie 'nowe': bez 'ocen'")
wyczysc()
Z.znaleziono("czerwony maly owoc"); odpalTimery()
rowne(wyslane[1], "ocen czerwony maly owoc", "  ...ziolo bez gatunku w trybie 'nowe': 'ocen'")
Z.komenda("auto nie")
wyczysc()
Z.znaleziono("czerwony maly owoc"); odpalTimery()
rowne(#wyslane, 0, "tryb 'nie': nigdy 'ocen'")
wyczysc()
Z.komenda("auto zle")
ok(tekstEkranu():find("zawsze, nowe albo nie", 1, true) ~= nil, "zly tryb: podpowiedz")
rowne(Z.trybAuto(), "nie", "  ...tryb bez zmian")
Z.komenda("auto zawsze")

-- ============================================================================
print("\n=== 7. komendy ===")
-- ============================================================================
wyczysc()
Z.komenda("")
local ekran = tekstEkranu()
ok(ekran:find("Z I E L N I K", 1, true) ~= nil, "zielnik: naglowek karty")
ok(ekran:find("Paprotka zwyczajna", 1, true) ~= nil and ekran:find("???", 1, true) ~= nil,
   "  ...lista z gatunkami i ??? dla nienazwanych")
ok(#Z.ostatniaLista == 4, "  ...4 wpisy ponumerowane")
rowne(Z.ostatniaLista[#Z.ostatniaLista], "czerwony maly owoc", "  ...nienazwane na koncu")

wyczysc()
Z.komenda("? 1")
ekran = tekstEkranu()
ok(ekran:find("Polypodium vulgare", 1, true) ~= nil, "zielnik ? 1: karta z lacina")
ok(ekran:find("Roslina o dlugiej", 1, true) ~= nil, "  ...i opisem")
ok(ekran:find("Las Pradawny", 1, true) ~= nil, "  ...i miejscem")

wyczysc()
Z.komenda("? nieistniejace ziolo")
ok(tekstEkranu():find("nie znam ziola", 1, true) ~= nil, "zielnik ? cos: nie znam")

wyczysc()
Z.komenda("nazwa czerwony maly owoc = Malina")
rowne(Z.poKluczu("czerwony maly owoc").gatunek, "Malina", "zielnik nazwa: reczny gatunek")
rowne(Z.poKluczu("czerwony maly owoc").jak, "reka", "  ...oznaczony jako reczny")
local blokMalina = {
  "Starannie oceniasz czerwony maly owoc.",
  "Masz przed soba lesny owoc - maline. Choc jest mala i malo pozywna to spora garscia tych przepysznych owocow moze sie najesc nawet najwiekszy glodomor.",
  "",
  "Oceniasz, ze czerwony maly owoc wazy 2 gramy, zas jego objetosc wynosi 1 mililitr.",
  "Wydaje ci sie, ze jest to 1 sztuka warta 8 srebrnych i 3 miedzianych monet.",
  "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
  "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo.",
  ">",
}
Z.komenda("nazwa czerwony maly owoc = Malina lesna")
Z.zOceny(wl.ocen.przedmiot(blokMalina))
rowne(Z.poKluczu("czerwony maly owoc").gatunek, "Malina lesna", "reczna nazwa WYGRYWA z automatem po ocenie")
rowne(Z.poKluczu("czerwony maly owoc").tagi, "jadalne", "  ...ale tagi z opisu wchodza")
Z.komenda("nazwa czerwony maly owoc =")
rowne(Z.poKluczu("czerwony maly owoc").gatunek, "Malina", "pusta nazwa = powrot do automatu (slownik: Malina)")
rowne(Z.poKluczu("czerwony maly owoc").jak, "", "  ...bez znacznika reka")

wyczysc()
Z.komenda("notka 1 = rosnie za mostem")
rowne(Z.poKluczu("dluga lisciasta roslina").notka, "rosnie za mostem", "zielnik notka")
Z.komenda("notka 1 =")
rowne(Z.poKluczu("dluga lisciasta roslina").notka, "", "  ...pusta = usunieta")

wyczysc()
Z.komenda("gdzie 1")
ok(tekstEkranu():find("R O S N I E", 1, true) ~= nil and tekstEkranu():find("Las Pradawny", 1, true) ~= nil,
   "zielnik gdzie 1: obszar z GMCP")
wyczysc()
Z.komenda("gdzie")
ok(tekstEkranu():find("Las Pradawny", 1, true) ~= nil, "zielnik gdzie: obszary")

wyczysc()
Z.komenda("trujace")
ok(tekstEkranu():find("nic nie pasuje", 1, true) ~= nil, "zielnik trujace: nic (nie ma jeszcze trujacych)")
wyczysc()
Z.komenda("paprotka")
ok(tekstEkranu():find("Paprotka zwyczajna", 1, true) ~= nil and #Z.ostatniaLista == 1, "zielnik paprotka: szuka po gatunku")
wyczysc()
Z.komenda("grzyb")
ok(#Z.ostatniaLista == 1 and Z.ostatniaLista[1] == "dzwonkowaty chudy grzyb", "zielnik grzyb: szuka po nazwie")

wyczysc()
Z.komenda("usun 1")
ok(tekstEkranu():find("usun 1 tak", 1, true) ~= nil, "zielnik usun: pyta")
rowne(Z.ziola:ile(), 4, "  ...i nic nie kasuje")
Z.komenda("usun 1 tak")
rowne(Z.ziola:ile(), 3, "zielnik usun ... tak: kasuje")
ok(Z.poKluczu("dzwonkowaty chudy grzyb") == nil, "  ...ten, ktory byl nr 1 na ostatniej liscie")

rowne(Z.cenaKrotko(7 * 250 + 15), "7s15m", "cena krotko: 7s15m")
rowne(Z.cenaKrotko(2 * 25000 + 84 * 250 + 5), "2z84s5m", "cena krotko: 2z84s5m")
rowne(Z.cenaKrotko(0), "-", "cena krotko: brak")

-- ============================================================================
print("\n=== 8. import starej bazy ===")
-- ============================================================================
local function tekstBloku(b) return table.concat(b, "\n") end
local stara = {
  -- opis poziomki przyklejony do maliny (blad starego zielnika) + wlasny opis maliny
  ["czerwony maly owoc - Malina"] = {
    foundName = "czerwony maly owoc", trueName = "Malina", seenCount = 6, note = "",
    versions = { { text = tekstBloku(blokPoziomka) }, { text = tekstBloku(blokMalina) } },
  },
  -- reczna nazwa inna niz gra: "Mak Pospolity" vs "maku polnego"
  ["czerwony delikatny kwiat - Mak Pospolity"] = {
    foundName = "czerwony delikatny kwiat", trueName = "Mak Pospolity", seenCount = 1,
    versions = { { text = tekstBloku({
      "Starannie oceniasz czerwony delikatny kwiat.",
      "Kwiat pospolitego maku polnego, uzywany przez wiejskie dziewczyny do dekorowania warkoczy. Ponoc z makowek alchemicy potrafia otrzymac tajemniczy proszek zwany opium.",
      "",
      "Oceniasz, ze czerwony delikatny kwiat wazy 2 gramy, zas jego objetosc wynosi 1 mililitr.",
      "Wydaje ci sie, ze jest to 1 sztuka warta 16 srebrnych i 6 miedzianych monet.",
      "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
      "Wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo.",
    }) } },
  },
  -- gatunek, ktorego gra nie nazywa i slownik nie zna - reczna nazwa wchodzi
  ["dziwny sinawy grzyb - Sinak"] = {
    foundName = "dziwny sinawy grzyb", trueName = "Sinak", seenCount = 2, note = "przy wodospadzie",
    versions = { { text = tekstBloku({
      "Starannie oceniasz dziwny sinawy grzyb.",
      "Grzyb o sinawym kapeluszu. Nic wiecej nie potrafisz o nim powiedziec.",
      "",
      "Oceniasz, ze dziwny sinawy grzyb wazy 9 gramow, zas jego objetosc wynosi 3 mililitry.",
      "Wydaje ci sie, ze jest to 1 sztuka warta 1 miedziana moneta.",
      "Wyglada na to, ze moglby ci jeszcze chwile sluzyc.",
      "Nie wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo.",
    }) } },
  },
  -- bez opisu, tylko "???"
  ["wlosiasty lisc - ???"] = { foundName = "wlosiasty lisc", trueName = "???", seenCount = 3, versions = {} },
}
wyczysc()
local wynik = Z.importuj(stara)
rowne(wynik.wpisow, 4, "import: 4 wpisy")
rowne(wynik.blokow, 4, "  ...4 opisy przepuszczone przez rozbior")
rowne(Z.poKluczu("czerwony niepozorny owoc").gatunek, "Poziomka pospolita", "  ...opis poziomki wyladowal pod POZIOMKA, nie pod malina")
rowne(Z.poKluczu("czerwony maly owoc").gatunek, "Malina", "  ...malina ma gatunek z wlasnego opisu")
rowne(Z.poKluczu("czerwony maly owoc").ile, 6, "  ...licznik ze starej bazy (6 > 1)")
rowne(Z.poKluczu("czerwony delikatny kwiat").gatunek, "Mak polny", "  ...mak: gatunek z gry, nie 'Mak Pospolity'")
rowne(Z.poKluczu("czerwony delikatny kwiat").notka, "dawniej: Mak Pospolity", "  ...stara nazwa w notce")
rowne(Z.poKluczu("dziwny sinawy grzyb").gatunek, "Sinak", "  ...nieznany gatunek: reczna nazwa wchodzi")
rowne(Z.poKluczu("dziwny sinawy grzyb").jak, "import", "  ...oznaczony jako import")
rowne(Z.poKluczu("dziwny sinawy grzyb").notka, "przy wodospadzie", "  ...notka przeniesiona")
rowne(Z.poKluczu("dziwny sinawy grzyb").znajomosc, ".ZG.", "  ...znajomosc z bloku")
ok(Z.poKluczu("wlosiasty lisc") ~= nil and Z.poKluczu("wlosiasty lisc").ile == 3, "  ...wpis bez opisu: sam licznik")
ok(tekstEkranu() == "", "  ...import jest cichy")

-- ============================================================================
print("\n=== 9. stary skrypt Herb ===")
-- ============================================================================
rowne(Herb.enabled, false, "Herb.disable() wywolany przy ladowaniu")
rowne(Herb.wylaczony, 1, "  ...dokladnie raz")
rowne(zabiteAliasy[1], "77", "  ...alias /zielnik starego skryptu zdjety")
ok(Z.uspionoStary == true, "  ...modul o tym wie")

-- ============================================================================
print("\n=== 10. rejestracja i szerokosc karty ===")
-- ============================================================================
local nazwy = {}
for _, t in ipairs(zarejestrowane) do nazwy[t.name] = t end
ok(nazwy["zielnik-znajdujesz"] ~= nil, "trigger zielnik-znajdujesz zarejestrowany")
ok(nazwy["zielnik-co-ocenic"] ~= nil, "trigger zielnik-co-ocenic zarejestrowany")
ok(wl.pasuje("regex", nazwy["zielnik-co-ocenic"].patterns[1][2], "Co chcesz ocenic?") == true, "  ...wzorzec 'Co chcesz ocenic?' lapie")
ok(wl.pasuje("regex", nazwy["zielnik-co-ocenic"].patterns[1][2], "> Co chcesz ocenic?") == true, "  ...takze z przyklejonym promptem")
local jest = {}
for _, k in ipairs(wl.komendy or {}) do jest[k.komenda] = true end
ok(jest["zielnik"] and jest["zielnik [slowo]"] and jest["wl zielnik"], "komendy w spisie indra-pomoc")
ok(aliasy["^zielnik$"] ~= nil and aliasy["^zielnik (.+)$"] ~= nil, "aliasy zalozone")

wyczysc()
Z.komenda("")
Z.komenda("? 1")
Z.komenda("gdzie")
local zaSzerokie, linii = 0, 0
for l in tekstEkranu():gmatch("[^\n]+") do
  linii = linii + 1
  if W.dlugosc(l:gsub("%s+$", "")) > 92 then zaSzerokie = zaSzerokie + 1; print("    ZA SZEROKA: " .. l) end
end
ok(linii > 20 and zaSzerokie == 0, "zadna z " .. linii .. " linii karty nie jest szersza niz 92 znaki")

wyczysc()
Z.ziola:usun()
Z.komenda("")
ok(tekstEkranu():find("pusto", 1, true) ~= nil, "pusty zielnik: podpowiedz zamiast pustej tabeli")

-- ============================================================================
print("")
if #failures > 0 then
  print("NIE ZALICZONE (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  - " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY ZIELNIKA ZALICZONE")
