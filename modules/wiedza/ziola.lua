-- ---------------------------------------------------------------------------
-- modules/wiedza/ziola.lua - wiedza o ziolach (wl.ziola).
--
-- PO CO TO ISTNIEJE. Gra NIE podaje gatunku ziola w jednym stalym miejscu.
-- Stary zielnik znal jedna forme - "X, czyli 'Lacina'" - i dlatego 18 z 37
-- wpisow w bazie uzytkownika mialo "???" (stan z 15.09.2026), a nazwy trzeba
-- bylo dopisywac recznie. Policzone na WSZYSTKICH opisach ze wszystkich logow
-- (11-15.09.2026) i z historii bazy zielnik_db.json - 47 unikalnych opisow,
-- 37 gatunkow, a gra nazywa je na PIEC roznych sposobow:
--
--   1. "Jest to Twardzioszek czosnaczek, czyli 'Marasmius scorodonius', ..."
--      lacina w APOSTROFACH, polska nazwa z wielkiej litery tuz przed;
--      takze bez "czyli": "Jest to Podgrzybek brunatny, 'Xerocomus badius'."
--   2. "Ziolo to jet nazywane amarylisem (Amaryllis belladonna)."
--      lacina w NAWIASIE, polska nazwa w dowolnym przypadku i malymi literami
--   3. "Przed soba masz Herba Hyperici czyli ziele dziurawca"
--      lacina GOLA, bez apostrofow i nawiasow - trzeba ja znac
--   4. "Jest to kwiat dziewanny wielkokwiatowej, o czym zapewnia cie..."
--      ZADNEJ laciny, nazwa w dopelniaczu w srodku zdania
--   5. "Jest to mieta, ktora powachana moze zregenerowac twoje zmeczenie."
--      zadnej laciny, nazwa malymi literami jako zwykle slowo
--
-- Wyliczanie szykow zdania to droga donikad (osiem form bylo juz w starym
-- zielniku i wciaz nie wystarczaly). Zamiast tego: SLOWNIK GATUNKOW. Warlock
-- ma skonczona liste ziol, a opis kazdego z nich jest STALY - ten sam tekst
-- za kazdym razem. Wystarczy wiec znac rdzen polskiej nazwy i lacine, zeby
-- rozpoznac gatunek w kazdym z pieciu szykow. Na 47 opisach z logow: 47/47.
--
-- Gatunku, ktorego tu nie ma, modul zielnika i tak sprobuje odczytac z laciny
-- (formy 1 i 2 daja sie czytac bez slownika), a w ostatecznosci powie "???"
-- i podpowie, jak nazwac go recznie - raz nazwany zostaje w bazie.
--
-- Czyste funkcje, zero triggerow, zero zapisu - testowane w tools/tests/.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wiedza/ziola.lua wymaga wl.txt - zaladuj wspolne/narzedzia.lua wczesniej")

local ziola = {}
wl.ziola = ziola

-- ===========================================================================
-- Slownik gatunkow
-- ===========================================================================
-- nazwa   - jak ma sie wyswietlac (tam, gdzie gra podaje pelna nazwe gatunku,
--           bierzemy ja doslownie; gdzie mowi tylko "mieta" - to, co mowi)
-- lacina  - DOKLADNIE tak, jak pisze gra, z jej literowkami ("Cantherellus",
--           "lancolata"); po tym szukamy, wiec poprawianie by zepsulo
-- rdzenie - poczatki slow (ASCII, male litery), ktore w opisie z gry oznaczaja
--           ten gatunek; kazdy musi stac na POCZATKU slowa ("miet" lapie
--           "mieta", ale nie "zamietac")
-- slowa   - jak rdzenie, ale CALE slowa - dla nazw za krotkich na rdzen ("mak")
-- tagi    - dzialanie wg opisu gry (do wyswietlania, nie do rozpoznawania)
-- zrodlo  - cytat z gry, na ktorym oparty jest wpis (dowod, nie ozdoba)

ziola.GATUNKI = {
  -- --- forma 1: "X, czyli 'Lacina'" -----------------------------------------
  { nazwa = "Paprotka zwyczajna",     lacina = "Polypodium vulgare",      rdzenie = { "paprotk" },
    zrodlo = "przedstawicielka jednej z rozlicznych paproci - Paprotka zwyczajna, czyli 'Polypodium vulgare'" },
  { nazwa = "Twardzioszek czosnaczek", lacina = "Marasmius scorodonius",  rdzenie = { "twardzioszk", "twardzioszek" },
    tagi = { "przyprawa", "jadalne" },
    zrodlo = "Jest to Twardzioszek czosnaczek, czyli 'Marasmius scorodonius', czesto uzywany jako przyprawa" },
  { nazwa = "Muchomor sromotnikowy",  lacina = "Amanita phalloides",      rdzenie = { "muchomor" },
    tagi = { "trujace" },
    zrodlo = "smiertelnie trujacy grzyb znany jako Muchomor sromotnikowy, czyli 'Amanita phalloides'" },
  { nazwa = "Poziomka pospolita",     lacina = "Fragaria vesca",          rdzenie = { "poziomk" },
    tagi = { "jadalne" },
    zrodlo = "rozpoznajesz, ze to Poziomka pospolita, czyli 'Fragaria vesca'" },
  { nazwa = "Pieknorog lepki",        lacina = "Calocera viscosa",        rdzenie = { "pieknorog", "pieknoro" },
    tagi = { "jadalne" },
    zrodlo = "Jest to niewatpliwie Pieknorog lepki, czyli 'Calocera viscosa'. ... Grzyb niewatpliwie jadalny" },
  { nazwa = "Naparstnica zwyczajna",  lacina = "Digitalis grandiflora",   rdzenie = { "naparstnic" },
    tagi = { "trujace" },
    zrodlo = "Jest to trujaca Naparstnica zwyczajna, czyli 'Digitalis grandiflora'" },
  { nazwa = "Opienka miodowa",        lacina = "Armillariella mellea",    rdzenie = { "opienk" },
    tagi = { "jadalne" },
    zrodlo = "Niewielki zoltawy grzybek, znany jako Opienka miodowa, czyli 'Armillariella mellea'" },
  { nazwa = "Ciemiernik zielony",     lacina = "Helleborus viridis",      rdzenie = { "ciemiernik" },
    tagi = { "trujace" },
    zrodlo = "Jest to Ciemiernik zielony, czyli 'Helleborus viridis', roslina znana z wlasciwosci trujacych" },
  { nazwa = "Lilia zlotoglow",        lacina = "Lilium martagon",         rdzenie = { "lilia", "lilii", "lilie" },
    zrodlo = "Jest to Lilia zlotoglow, czyli 'Lilium martagon'" },
  { nazwa = "Borowik szatanski",      lacina = "Boletus satanas",         rdzenie = { "borowik" },
    tagi = { "trujace" },
    zrodlo = "Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', znany grzyb trujacy" },
  -- TEN SAM WYGLAD ("poduszkowaty pekaty grzyb") co szatanski - dopiero
  -- "ocen" mowi, ktory to; skup placi za prawdziwka 3x wiecej (19.09.2026).
  { nazwa = "Borowik szlachetny",     lacina = "Boletus edulis",          rdzenie = { "prawdziwek", "prawdziwk" },
    tagi = { "jadalne" },
    zrodlo = "Rozpoznajesz, iz jest to Borowik szlachetny, czyli 'Boletus edulis', bardzo smaczny grzyb jadalny" },
  { nazwa = "Storczyk kukawka",       lacina = "Orchis militaris",        rdzenie = { "storczyk" },
    zrodlo = "Ten charakterystyczny wyglad posiadac moze jedynie Storczyk kukawka, czyli 'Orchis militaris'" },
  -- Rdzen "storczyk" lapal "z rodziny storczykowatych" u wanilii - wygrywa
  -- wczesniejsze slowo "wanilia" (regula: najwczesniej wspomniany gatunek).
  { nazwa = "Wanilia plaskolistna",   rdzenie = { "wanili" }, tagi = { "pachnidla" },
    zrodlo = "Jest to wanilia plaskolistna, pnacze z rodziny storczykowatych. Nie jest wlasciwie przydatna, lecz posiada piekny, slodki zapach." },
  -- Kwiat paproci: gola lacina w opisie ("lub jak uczeni mawiaja - Osmunda
  -- regalis"), znaleziony 19.09.2026 przy paprotce w pelnie ksiezyca.
  { nazwa = "Kwiat paproci",          lacina = "Osmunda regalis",         rdzenie = { "kwiat paproci", "kwiatem paproci" },
    tagi = { "leczy", "legenda" },
    zrodlo = "Kwiat wyrastajacy bezposrednio z lodygi paproci, zwanej Krolewska, lub jak uczeni mawiaja - Osmunda regalis ... Masz pewnosc, ze jest to legendarny kwiat paproci majacy mistyczne moce, zdolny nawet, przy odpowiedniej wiedzy, przywracac zycie i zdrowie." },
  -- lacina w apostrofach, ale BEZ "czyli" przed nia:
  { nazwa = "Pieprznik jadalny",      lacina = "Cantherellus cibarius",   rdzenie = { "pieprznik", "kurka", "kurki" },
    tagi = { "jadalne" },
    zrodlo = "Jest to Pieprznik jadalny, 'Cantherellus cibarius', czyli grzyb pospolicie znany jako kurka" },
  { nazwa = "Podgrzybek brunatny",    lacina = "Xerocomus badius",        rdzenie = { "podgrzybek", "podgrzybk" },
    tagi = { "jadalne" },
    zrodlo = "Jest to Podgrzybek brunatny, 'Xerocomus badius'. Jadalny." },

  -- --- forma 2: lacina w nawiasie ---------------------------------------------
  { nazwa = "Amarylis",               lacina = "Amaryllis belladonna",    rdzenie = { "amarylis" },
    zrodlo = "Ziolo to jet nazywane amarylisem (Amaryllis belladonna)" },
  { nazwa = "Aralia wysoka",          lacina = "Radix Araliae",           rdzenie = { "arali" },
    tagi = { "zmeczenie" },
    zrodlo = "rozpoznajesz korzen aralii wysokiej (Radix Araliae), ktorej ssanie ma dzialanie niwelujace zmeczenie" },
  { nazwa = "Babka lancetowata",      lacina = "Plantago lancolata",      rdzenie = { "babk" },
    tagi = { "leczy" },
    zrodlo = "prawidlowa nazwa brzmi babka lancetowata (Plantago lancolata). Przylozona do rany powoduje ustanie krwawienia" },

  -- --- forma 3: lacina gola -----------------------------------------------------
  { nazwa = "Skrzyp drzewiasty",      lacina = "Rhizoma Eleutherococci",  rdzenie = { "skrzyp" },
    tagi = { "zmeczenie" },
    zrodlo = "przed soba masz Rhizoma Eleutherococci - korzen skrzypu drzewiastego ... ozywiaja cialo odpedzajac zmeczenie" },
  { nazwa = "Dziurawiec",             lacina = "Herba Hyperici",          rdzenie = { "dziuraw" },
    tagi = { "leczy" },
    zrodlo = "Przed soba masz Herba Hyperici czyli ziele dziurawca, ktorego sok, wycisniety na rany, wplywa na nie kojaco" },
  { nazwa = "Stulisz lekarski",       lacina = "Sisymbrium officinale",   rdzenie = { "stulisz" },
    tagi = { "leczy" },
    zrodlo = "Jest to kwiat stulisza lekarskiego, przez madrych zwanego Sisymbrium officinale, ziola o wlasciwosciach lekkoleczniczych" },

  -- --- formy 4 i 5: bez laciny, po polsku w srodku zdania -------------------------
  { nazwa = "Dziewanna wielkokwiatowa", rdzenie = { "dziewann" }, tagi = { "leczy" },
    zrodlo = "Jest to kwiat dziewanny wielkokwiatowej ... sok, ktory wycisniety na rany przyspiesza ich gojenie" },
  { nazwa = "Szmaciak galezisty",     rdzenie = { "szmaciak" },
    zrodlo = "Masz przed soba szmaciaka galezistego, jest grzybem z klasy podstawczakow" },
  { nazwa = "Meczennica cielista",    rdzenie = { "meczennic" }, tagi = { "uspokaja" },
    zrodlo = "Dokladnie przygladasz sie meczennicy cielistej ... znane ze swoich wlasciwosci uspokajajacych" },
  { nazwa = "Chrzan",                 rdzenie = { "chrzan" },
    zrodlo = "Jest to nic innego jak zwykly, pospolity chrzan." },
  { nazwa = "Konwalia",               rdzenie = { "konwali" }, tagi = { "trujace" },
    zrodlo = "Jest to niewatpliwie konwalia, ktora niestety po zjedzeniu moze sie okazac trujaca." },
  -- "mak" jest za krotki na rdzen (zlapalby "maksymalnie"), wiec cale slowa:
  { nazwa = "Mak polny",              slowa = { "mak", "maku", "makiem", "makow", "makowek", "makowki", "maki" },
    tagi = { "alchemia" },
    zrodlo = "Kwiat pospolitego maku polnego ... z makowek alchemicy potrafia otrzymac tajemniczy proszek zwany opium" },
  { nazwa = "Malina",                 rdzenie = { "malin" }, tagi = { "jadalne" },
    zrodlo = "Masz przed soba lesny owoc - maline." },
  { nazwa = "Jagoda",                 rdzenie = { "jagod" }, tagi = { "jadalne" },
    zrodlo = "Jest to najzwyklejsza jagoda. Spotkac mozna je w lasach." },
  { nazwa = "Jarzebina",              rdzenie = { "jarzebin" }, tagi = { "trujace" },
    zrodlo = "Masz przed soba zwykla jarzebina, przysmak wszelakich ptakow ... Mozna sie nia powaznie zatruc." },
  { nazwa = "Jemiola",                rdzenie = { "jemiol" }, tagi = { "uroki" },
    zrodlo = "Jest to najzwyczajniejsza w swiecie jemiola ... zjedzenie jej bardzo dobrze chroni przed wszelkimi urokami" },
  { nazwa = "Jasmin",                 rdzenie = { "jasmin" }, tagi = { "pachnidla" },
    zrodlo = "Jest to jasmin, uzywany powszechnie do wyrobu perfum" },
  { nazwa = "Mieta",                  rdzenie = { "miet" }, tagi = { "zmeczenie" },
    zrodlo = "Jest to mieta, ktora powachana moze zregenerowac twoje zmeczenie." },
  { nazwa = "Trawa",                  rdzenie = { "traw" },
    zrodlo = "Sa to zdzbla najzwyczajniejszej w swiecie trawy. Nie maja zadnego zastosowania w lecznictwie" },
  -- Kwiaty drzew owocowych: gra opisuje je jako kwiat danego drzewa.
  { nazwa = "Kwiat sliwy",            rdzenie = { "sliw" }, tagi = { "pachnidla" },
    zrodlo = "kwiat, ktory trzymasz w dloni musi byc kwiatem dzikiej, choc niezwykle ozdobnej sliwy" },
  { nazwa = "Kwiat jabloni",          rdzenie = { "jablon" },
    zrodlo = "tak orzezwiajaca a za razem subtelna won moze wydzielac tylko jeden kwiat. Kwiat jabloni." },
  { nazwa = "Kwiat wisni",            rdzenie = { "wisni" },
    zrodlo = "wykrojone przez nature w ksztalt lezki platki wisni koja swoja prosta acz niebanalna forma" },
  -- "brzoskiwni" to literowka GRY - w obu zdaniach opisu, wiec to nie przypadek.
  { nazwa = "Kwiat brzoskwini",       rdzenie = { "brzoskwi", "brzoskiwni" }, tagi = { "pachnidla" },
    zrodlo = "kwiatostan brzoskiwni wykorzystywany jest z powodzeniem do przygotowania naprawde cennych pachnidel" },
  -- Gra nie nazywa tej rosliny - mowi tylko, ze PRZYPOMINA szpinak. Nazwa jest
  -- wiec etykieta z opisu, nie gatunkiem z gry; da sie ja zmienic recznie.
  { nazwa = "Szpinak",                rdzenie = { "szpinak" }, tagi = { "jadalne" },
    zrodlo = "Jest to zielona roslina przypominajaca szpinak ... Dodany do salatki lub innego dania zapewne wzbogaci smak" },

  -- --- z cennika zielarki (Rianea, Habbanaya, 14.09.2026) - opisu jeszcze nie widzialem,
  --     ale slowa sa jednoznaczne, wiec rdzen nie zaszkodzi:
  { nazwa = "Marchewka",              rdzenie = { "marchew" }, tagi = { "jadalne" },
    zrodlo = "cennik: Marchewka 6 srebrnych i 12 miedzianych monet" },
  { nazwa = "Brzytwokwiat",           rdzenie = { "brzytwokwiat" },
    zrodlo = "cennik: Brzytwokwiat 2 zlote, 84 srebrne i 5 miedzianych monet" },
}

-- Indeks po lacinie (znormalizowanej), budowany raz.
local poLacinie = {}
for _, g in ipairs(ziola.GATUNKI) do
  if g.lacina then poLacinie[wl.txt.norm(g.lacina)] = g end
end

function ziola.gatunekPoLacinie(lacina)
  if not lacina then return nil end
  return poLacinie[wl.txt.norm(lacina)]
end

-- ===========================================================================
-- Rozpoznawanie gatunku z opisu
-- ===========================================================================

-- Slowa, na ktorych czytanie wstecz ma sie ZATRZYMAC, bo to juz nie nazwa,
-- tylko spoiwo zdania. Bez tego "jest to kurka, czyli '...'" dalby "Jest to kurka".
local GRANICA = {
  ["to"] = true, ["jest"] = true, ["jako"] = true, ["czyli"] = true, ["ze"] = true,
  ["iz"] = true, ["znany"] = true, ["znana"] = true, ["znane"] = true, ["-"] = true,
  ["niewatpliwie"] = true, ["jedynie"] = true,
}

-- Czyta polska nazwe WSTECZ od miejsca, w ktorym stoi lacina: od ostatniego
-- slowa w lewo, dopoki nie trafi na slowo z wielkiej litery (nazwa gatunku
-- zaczyna sie wielka litera - tak pisze gra w kazdej z form z apostrofem).
-- Zwraca nil, gdy po drodze trafi na spoiwo zdania albo gdy slow jest za duzo:
-- lepiej uczciwe "nie wiem" niz zmyslona nazwa, ktora zostanie w bazie.
local function nazwaWstecz(przed)
  local slowa = {}
  for s in tostring(przed or ""):gmatch("%S+") do slowa[#slowa + 1] = s end
  local nazwa = {}
  for i = #slowa, 1, -1 do
    local s = slowa[i]:gsub("[,;:%.]+$", "")
    if s == "" or s == "czyli" then
      -- przecinek albo "czyli" tuz przed lacina - pomijamy, to nie czesc nazwy
    else
      if GRANICA[s:lower()] then return nil end
      table.insert(nazwa, 1, s)
      if s:match("^%u") then return table.concat(nazwa, " ") end
      if #nazwa >= 4 then return nil end
    end
  end
  return nil
end

-- Czy tekst wyglada na lacinska nazwe gatunku: 2-3 slowa z liter, pierwsze
-- z wielkiej. Odsiewa "(zamiast czosnku)" i inne nawiasy w opisach.
local function wygladaNaLacine(s)
  s = wl.txt.trim(s or "")
  if not s:match("^%u%a+[%a ]*$") then return false end
  local ile = 0
  for _ in s:gmatch("%S+") do ile = ile + 1 end
  return ile >= 2 and ile <= 3
end

-- Tekst do szukania rdzeni: znormalizowany, interpunkcja zamieniona na spacje
-- i spacja na obu koncach - wtedy "poczatek slowa" to po prostu " rdzen",
-- a "cale slowo" to " slowo ".
local function doRdzeni(opis)
  local t = wl.txt.norm(opis):gsub("[%p]", " ")
  return " " .. t:gsub("%s+", " ") .. " "
end

-- Pozycja pierwszego slowa zaczynajacego sie od rdzenia (albo rownego slowu),
-- albo nil.
local function pozycjaRdzenia(tekst, rdzen, caleSlowo)
  local szukane = " " .. rdzen .. (caleSlowo and " " or "")
  return (tekst:find(szukane, 1, true))
end

-- ziola.rozpoznaj(opis) -> { gatunek, lacina, jak } albo nil
--   jak = "lacina"  gatunek ze slownika, po lacinie z apostrofow / nawiasu / golej
--         "wstecz"  laciny w apostrofach slownik nie zna; nazwa odczytana ze zdania
--         "nawias"  laciny w nawiasie slownik nie zna; nazwa = ta lacina
--         "rdzen"   bez laciny; gatunek po polskim rdzeniu ze slownika
-- Kolejnosc jest celowa: lacina jest najpewniejsza (gra pisze ja tylko przy
-- wlasciwym gatunku), rdzen polskiej nazwy - najmniej (opis potrafi wspomniec
-- inna rosline: "zamiast czosnku", "przypominajaca szpinak").
function ziola.rozpoznaj(opis)
  opis = tostring(opis or "")
  if wl.txt.trim(opis) == "" then return nil end

  -- 1. lacina w apostrofach
  local przed, lacina = opis:match("^(.-)%s*'([^']+)'")
  if lacina and wygladaNaLacine(lacina) then
    local g = ziola.gatunekPoLacinie(lacina)
    if g then return { gatunek = g.nazwa, lacina = g.lacina, jak = "lacina", wpis = g } end
    local nazwa = nazwaWstecz(przed)
    if nazwa then return { gatunek = nazwa, lacina = wl.txt.trim(lacina), jak = "wstecz" } end
  end

  -- 2. lacina w nawiasie
  for wNawiasie in opis:gmatch("%(([^()]+)%)") do
    if wygladaNaLacine(wNawiasie) then
      local g = ziola.gatunekPoLacinie(wNawiasie)
      if g then return { gatunek = g.nazwa, lacina = g.lacina, jak = "lacina", wpis = g } end
      return { gatunek = wl.txt.trim(wNawiasie), lacina = wl.txt.trim(wNawiasie), jak = "nawias" }
    end
  end

  -- 3. lacina gola - tylko ze slownika, bo bez apostrofow nie ma jej po czym poznac
  local norm = wl.txt.norm(opis)
  for _, g in ipairs(ziola.GATUNKI) do
    if g.lacina and norm:find(wl.txt.norm(g.lacina), 1, true) then
      return { gatunek = g.nazwa, lacina = g.lacina, jak = "lacina", wpis = g }
    end
  end

  -- 4. polski rdzen. Gdy pasuje kilka gatunkow, wygrywa ten wspomniany
  --    NAJWCZESNIEJ - gra nazywa ziolo, zanim zacznie je z czyms porownywac.
  local tekst = doRdzeni(opis)
  local najlepszy, gdzie = nil, nil
  for _, g in ipairs(ziola.GATUNKI) do
    for _, rdzen in ipairs(g.rdzenie or {}) do
      local p = pozycjaRdzenia(tekst, rdzen, false)
      if p and (not gdzie or p < gdzie) then najlepszy, gdzie = g, p end
    end
    for _, slowo in ipairs(g.slowa or {}) do
      local p = pozycjaRdzenia(tekst, slowo, true)
      if p and (not gdzie or p < gdzie) then najlepszy, gdzie = g, p end
    end
  end
  if najlepszy then
    return { gatunek = najlepszy.nazwa, lacina = najlepszy.lacina, jak = "rdzen", wpis = najlepszy }
  end

  return nil
end

-- ===========================================================================
-- Dzialanie ziola - tagi z opisu
-- ===========================================================================
-- Slowa-klucze z opisow gry (wszystkie z logow). Uzupelniaja tagi ze slownika,
-- zeby nieznany gatunek tez dostal chocby "trujace". Pulapka: "Nie maja zadnego
-- zastosowania w lecznictwie" (trawa) - dlatego nie ma tu golego "lecz".
local SLOWA_TAGOW = {
  { "trujace",   { "truj", "zatru" } },
  { "leczy",     { "rany", "gojen", "krwawien", "lecznicz", "goi " } },
  { "zmeczenie", { "zmeczen" } },
  { "uspokaja",  { "uspokaj" } },
  { "jadalne",   { "jadaln", "przysmak", "najesc", "salatk", "pozywn", "smak" } },
  { "przyprawa", { "przypraw" } },
  { "pachnidla", { "pachnid", "perfum" } },
  { "alchemia",  { "alchemi", "opium" } },
  { "uroki",     { "urok" } },
}

-- ziola.tagi(opis, wpis) -> posortowana lista tagow (moze byc pusta)
function ziola.tagi(opis, wpis)
  local zbior = {}
  for _, t in ipairs((wpis and wpis.tagi) or {}) do zbior[t] = true end
  local norm = wl.txt.norm(opis or "")
  for _, para in ipairs(SLOWA_TAGOW) do
    for _, slowo in ipairs(para[2]) do
      if norm:find(slowo, 1, true) then zbior[para[1]] = true; break end
    end
  end
  -- Jarzebina: "przysmak ptakow", a dla Ciebie trucizna. Trujace wyklucza jadalne.
  if zbior.trujace then zbior.jadalne = nil end
  local out = {}
  for t in pairs(zbior) do out[#out + 1] = t end
  table.sort(out)
  return out
end

-- ===========================================================================
-- Znajomosc ziola - linia "Wiesz jak rozpoznac, ..."
-- ===========================================================================
-- Gra konczy opis ziola zdaniem o tym, co JUZ o nim wiesz. Cztery stopnie,
-- wszystkie warianty z logow (138 linii):
--   "Wiesz jak rozpoznac, i umiesz znalezc, wiesz gdzie i kiedy rosnie to ziolo."
--   "Wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo."
--   "Wiesz jak rozpoznac, i umiesz znalezc to ziolo."
--   "Nie wiesz jak rozpoznac, i umiesz znalezc i wiesz gdzie rosnie to ziolo."
-- Zwraca { rozpoznac, znalezc, gdzie, kiedy, skrot } - skrot to 4 znaki
-- "RZGK", z kropka w miejscu tego, czego jeszcze nie umiesz ("RZG.").
function ziola.znajomosc(linia)
  linia = wl.txt.norm(linia or "")
  if not linia:find("jak rozpoznac", 1, true) then return nil end
  local z = {
    rozpoznac = not linia:find("nie wiesz jak rozpoznac", 1, true),
    znalezc   = linia:find("umiesz znalezc", 1, true) ~= nil and not linia:find("nie umiesz znalezc", 1, true),
    gdzie     = linia:find("gdzie", 1, true) ~= nil,
    kiedy     = linia:find("kiedy", 1, true) ~= nil,
  }
  z.skrot = (z.rozpoznac and "R" or ".") .. (z.znalezc and "Z" or ".")
         .. (z.gdzie and "G" or ".") .. (z.kiedy and "K" or ".")
  return z
end

-- Tekst dla czlowieka: "rozpoznajesz, znajdujesz, wiesz gdzie" itd.
function ziola.znajomoscSlowami(skrot)
  skrot = tostring(skrot or "")
  local czesci = {}
  if skrot:sub(1, 1) == "R" then czesci[#czesci + 1] = "rozpoznajesz" end
  if skrot:sub(2, 2) == "Z" then czesci[#czesci + 1] = "umiesz znalezc" end
  if skrot:sub(3, 3) == "G" then czesci[#czesci + 1] = "wiesz gdzie" end
  if skrot:sub(4, 4) == "K" then czesci[#czesci + 1] = "wiesz kiedy" end
  if #czesci == 0 then return "nic jeszcze" end
  return table.concat(czesci, ", ")
end

end
