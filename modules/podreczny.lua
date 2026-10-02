-- ---------------------------------------------------------------------------
-- modules/podreczny.lua - JEDEN KLAWISZ, AKCJA Z KONTEKSTU LOKACJI (ctrl+\).
--
-- PO CO
--   Uzytkownik (15.09.2026): "chcialbym miec takiego tymczasowego binda np.
--   ctrl+\, ktory bedzie sie aktywowal jak gracz dojdzie w jakies miejsce -
--   na brame to otwiera brame, w poblizu studni pije (ja i najemnik), przy
--   balonie kupuje bilet i wchodzi". Do tej pory kazda z tych rzeczy to
--   osobny alias-strzelba (/brama = 7 komend, /t = 7 komend, f = kilka),
--   z ktorych wieksza czesc dostaje "Erm... Slucham?".
--
-- SKAD WIEMY, GDZIE JESTESMY
--   Paczka warlock_scripts odbiera z serwera GMCP i zostawia w _G.gmcp:
--     gmcp.Room.Info   { id, nazwa, obszar, ... }
--     gmcp.Room.Glance { id, nazwa, wyjscia = {...}, drzwi = {{kierunek, stan}},
--                        usluga = n }
--   (struktura odczytana z mapper.lua paczki: enrichMapRoom, insertVisibleDoors,
--   service[6] = ROOM_SERVICE_WATER, service[5] = MESSAGEBOARD, [7] = PUB;
--   drzwi[i][2] == 0 znaczy zamkniete, 1 otwarte - mapper robi setDoor(2 - stan)).
--   Do tego linie z gry, bo serwer nie wszystko oddaje przez GMCP:
--     "Brama prowadzaca na polnoc jest zamknieta."      -> brama + kierunek
--     "Brama prowadzaca do wioski jest zamknieta."      -> brama, kierunek nieznany
--     "Czerwony ogromny balon laduje nieopodal."        -> balon
--     "Kolorowy zeppelin nadlatuje i zgrabnie laduje"   -> zeppelin
--     "Niewielki statek wplywa do przystani."           -> statek u pomostu
--     "Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg." -> przybilismy
--     "Pijesz wode z misy." / "Pijesz wode ze zrodelka." / "...wyciagasz ze
--     studni" / "Czerpiesz troche wody ze studni"      -> nazwa zrodla wody
--   Wszystkie brzmienia przepisane z logow 11-16.09.2026; liczby w kodzie.
--
-- CO ROBI KLAWISZ (pierwsza pasujaca pozycja)
--   1. zamknieta brama      -> otwiera. Kazda brama ma inny czasownik: zwykla
--                              "otworz brame", Erebor "przyloz dlon do bramy",
--                              Impur-kir "zastukaj w brame", twierdza "uderz
--                              w brame". Modul UCZY SIE, ktory zadzialal w tej
--                              lokacji (po komunikacie sukcesu) i zapisuje to
--                              w bazie; nastepnym razem wysyla jedna komende.
--                              Bez wiedzy - seria jak w /brama.
--   2. brama wlasnie otwarta -> idzie w jej kierunku (gdy go znamy).
--   0. przylot na miejsce   -> "/y" (Twoj alias wysiadania) - gdy kapitan
--                              krzyknie "Dolecielismy ..." a my jestesmy na
--                              pokladzie (wsiedlismy klawiszem albo lokacja
--                              to "Kosz"). Linia z gry 15.09: "Jednooki
--                              niezrownowazony karzel krzyczy: Dolecielismy do
--                              Orchii. Ziemie te sa mi obce, zatem czas wracac."
--   3. balon / zeppelin      -> zz;wmzp;kup bilet;wejdz na <to, co przylecialo>;
--      / STATEK                nawezwij;wmdp  (bez "wejdz na zeppelin" przy
--                              balonie - to dawalo "Wejdz gdzie ?")
--                              Statek dolozony 26.09.2026: w logu z tego dnia
--                              gracz trzy razy wsiadal i wysiadal recznie, a
--                              klawisz mowil "nic podrecznego w tej lokacji".
--                              Jego alias /t jest o balonie - przy statku
--                              "wejdz na zeppelin" i "wejdz na balon" dostaly
--                              dwa razy "Wejdz gdzie ?", a "wejdz na statek"
--                              trzeba bylo dopisac z reki.
--                              WYSIADANIE zalezy od pojazdu: z balonu "/y"
--                              (alias gracza: wyjdz z zeppelina;zejdz z balonu),
--                              ze statku "zejdz ze statku" - /y statku nie zna.
--   4. woda                  -> "f" (Twoja seria picia) dla Ciebie; gdy gra
--                              odpowie "Pijesz wode z X", najemnik dostaje
--                              "narozkaz napij sie z X". Zrodlo zapamietane dla
--                              lokacji - kolejny raz oba od razu.
--   5. tablica ogloszen      -> przejrzyj   (19 z 22 "przejrzyj" w logu szlo
--                              w prozne, bo tablicy nie bylo)
--   5b. sklep / karczma       -> "/tab" (Twoj alias: ob tablice;ob tabliczke;
--       (GMCP usluga 3 / 7)      przeczytaj tablice;przeczytaj tabliczke;
--                              przejrzyj) - w sklepie czyta cennik/wskazowki
--                              z tabliczki i wypisuje towar ("Na sprzedaz mam
--                              takie ziola"), w karczmie menu. Uzytkownik
--                              (20.09.2026): "chce aby ctrl+\ rowniez
--                              w gospodach i karczmach i sklepach wywolywal
--                              moj alias /tab". W logach 14x /tab recznie,
--                              w Sklepie z ekwipunkiem, Skupie ziol, Sklepie
--                              wojskowym. DRUGIE nacisniecie w tej samej
--                              lokacji przepuszcza do wyjscia nazwanego
--                              (w sklepach prawie zawsze "wyjscie").
--   6. wyjscie nazwane       -> wchodzi w nie ("brama", "schody", "pomost",
--                              "drzwi", "wyjscie" - wpisywane recznie 40 razy)
--   Przy zmianie kontekstu jedna cicha linijka mowi, co klawisz zrobi.
--
-- CZEGO MODUL NIE ROBI
--   Nie chodzi sam, nie otwiera bram bez nacisniecia klawisza, nie poi
--   najemnika bez Twojego "f". Jedyne, co wysyla bez klawisza, to
--   "narozkaz napij sie z X" - i to tylko w ciagu kilku sekund po Twoim
--   nacisnieciu, raz na nacisniecie, i NIE wtedy, gdy linie "Pijesz..."
--   dotycza najemnika (bramka wl.najemnik.teraz()). Bez tej bramki po
--   "narozkaz napij sie" gra pisze "Pijesz wode z misy" o Gorzomie
--   i modul rozkazywalby w kolko.
--
-- W grze:  ctrl+\ ,  wl podreczny  (stan + surowe GMCP, do zglaszania bledow)
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/podreczny.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/podreczny.lua wymaga wl.baza (modules/wspolne/baza.lua)")

local P = {}
wl.podreczny = P

-- ===========================================================================
-- Slowniki
-- ===========================================================================

-- Kierunki, ktore gra rozumie jako komendy ruchu (z linii "Sa tutaj ... wyjscia").
P.KIERUNKI = {
  ["polnoc"] = "n", ["poludnie"] = "s", ["wschod"] = "e", ["zachod"] = "w",
  ["polnocny-wschod"] = "ne", ["polnocny-zachod"] = "nw",
  ["poludniowy-wschod"] = "se", ["poludniowy-zachod"] = "sw",
  ["gora"] = "u", ["dol"] = "d",
}

-- Czasowniki otwierania bramy i komunikat, po ktorym wiadomo, ze TEN
-- czasownik zadzialal. Kolejnosc = kolejnosc strzelania, gdy lokacji nie znamy
-- (od najczestszego). Kazda para (komenda, sukces) jest z logu:
--   otworz brame          -> "Otwierasz brame prowadzaca na polnoc."   (3x)
--   przyloz dlon do bramy -> "Przykladasz dlon do kamiennej bramy, ..." (4x, Erebor)
--   zastukaj w brame      -> "Energicznie stukasz w brame."            (Impur-kir;
--                            potem "Zgrzyty i trzaski ... Brama zostala otwarta.")
--   uderz w brame         -> "Lomoczesz co sil w brame."               (twierdza)
-- "krzyknij Otwierac!", "zastukaj we wrota", "zadzwon" z /brama nie mialy
-- w logach ani jednego sukcesu - zostaja w serii na koncu, bez uczenia.
P.BRAMY = {
  { komenda = "otworz brame",          sukces = "^[> ]*Otwierasz brame" },
  { komenda = "przyloz dlon do bramy", sukces = "^[> ]*Przykladasz dlon do .-bramy" },
  { komenda = "zastukaj w brame",      sukces = "^[> ]*Energicznie stukasz w brame" },
  { komenda = "uderz w brame",         sukces = "^[> ]*Lomoczesz co sil w brame" },
  { komenda = "zastukaj we wrota" },
  { komenda = "zadzwon" },
  { komenda = "krzyknij Otwierac!" },
}

-- Kody uslug lokacji z GMCP (mapper.lua paczki: scripts.mapper.service[n]).
P.USLUGA = { POCZTA = 1, KOWAL = 2, SKLEP = 3, BANK = 4, TABLICA = 5, WODA = 6, KARCZMA = 7, FRYZJER = 8 }

-- Slowa w nazwie lokacji, ktore zdradzaja wode, gdy GMCP milczy
-- ("Przy studni.", "Trakt nad brzegiem jeziora.").
P.WODA_W_NAZWIE = { "studni", "zrodl", "jezior", "strumie", "fontann", "sadzawk", "poidl" }

-- Zrodla, ktore sa w plecaku, a nie w lokacji - nie zapamietujemy ich dla miejsca.
P.ZRODLA_WLASNE = { "buklak", "bukłak", "manierk", "butelk", "flaszk" }

-- Ile sekund po nacisnieciu klawisza wolno modulowi dopowiedziec rozkaz picia.
P.OKNO_PICIA_S = 8
-- Ile sekund balon "stoi" po wyladowaniu, gdy nie zobaczymy odlotu (log: ~1 min).
P.BALON_STOI_S = 150
-- Ile sekund po zauwazeniu balonu w opisie lokacji zmiana lokacji (GMCP) go
-- NIE kasuje - kolejnosc "opis lokacji" / "GMCP" nie jest pewna.
P.BALON_LASKA_S = 2
-- Po ilu sekundach komunikat "brama zamknieta" przestaje obowiazywac, gdy nie
-- zmienilismy lokacji (bez GMCP nie wiemy, ze gracz odszedl).
P.BRAMA_PAMIEC_S = 180
-- Ile sekund po "Dolecielismy" klawisz jeszcze znaczy "wysiadamy".
P.PRZYLOT_S = 120
-- Komenda wysiadania z BALONU - alias gracza ("wyjdz z zeppelina;zejdz
-- z balonu;"). Statku ten alias nie zna, wiec ma wlasna komende - dokladnie
-- ta, ktora gracz wpisywal z reki (3x w logu 26.09.2026).
P.WYSIADKA = "/y"
P.WYSIADKA_STATEK = "zejdz ze statku"
-- Kowal / platnerz (GMCP usluga = 2). Komendy z wiki Warlocka (wiedza/
-- sprzet-wiki.md, "Starzenie i zuzywanie sie"): "napraw wszystkie zbroje"
-- i "naostrz wszystkie bronie" oddaja hurtowo, "odbierz zbroje" / "odbierz
-- bronie" upewniaja, ze nic nie zostalo u rzemieslnika. W logach uzytkownika
-- pada tylko "naostrz szable" (6x) i "odbierz wszystko" (1x) - forma
-- "wszystkie" NIE jest sprawdzona w grze. Pierwsze nacisniecie oddaje,
-- drugie w ciagu P.KOWAL_ODBIOR_S odbiera.
--
-- MONETY (17.09.2026, uzytkownik: "musi miec wczesniej komende wez monety
-- z plecaka a na koniec wloz monety do plecaka"). Tak wyglada jego wlasny
-- obieg w logach: "wmzp" -> "naostrz szable" -> "Placisz 55 srebrnych..."
-- w TEJ SAMEJ odpowiedzi -> "wmdp". Kowal kasuje przy oddaniu, nie przy
-- odbiorze, wiec caly ciag idzie jednym nacisnieciem: wmzp / wmdp to
-- aliasy SERWERA (monety z / do plecaka), te same co w akcji balonu.
P.KOWAL_ODDANIE = { "wmzp", "napraw wszystkie zbroje", "naostrz wszystkie bronie", "wmdp" }
-- Po odbiorze bron trzeba dobyc na nowo - kowal bierze ja z reki ("Opuszczasz
-- swoja szable. Dajesz ... szable"). "/dob" to alias PROFILU uzytkownika
-- (conflicts.lua: "^/dob$", aktywny; w logach 5x, rozwija sie w "dobadz
-- broni;dobadz drugiej broni") - idzie przez expandAlias, tak jak "/y".
-- Uzytkownik (17.09.2026): "chce /dob dla siebie, dla najemnika jeszcze nie".
P.KOWAL_ODBIOR = { "odbierz zbroje", "odbierz bronie", "/dob" }
P.KOWAL_ODBIOR_S = 15 * 60
-- Nazwa lokacji na pokladzie: balon "Kosz." (log 15.09), statek "Poklad."
-- (log 26.09, 3x); zeppelina nie znamy.
P.NA_POKLADZIE = { "kosz", "poklad" }

-- Pojazdy, na ktore klawisz kupuje bilet i wsiada. Wartosc = komenda
-- wysiadania. "okret" NIE jest tu celowo: "Przedziwny smukly okret." stal
-- w porcie w Ongir-garze, ale gracz nigdy na niego nie wchodzil - nie wiemy,
-- czy "wejdz na okret" cokolwiek robi.
P.POJAZDY = {
  balon    = P.WYSIADKA,
  zeppelin = P.WYSIADKA,
  statek   = P.WYSIADKA_STATEK,
}
-- Nazwa lokacji pokladu -> pojazd (gdy wsiadl z reki, a nie klawiszem).
P.POKLAD_POJAZD = { kosz = "balon", poklad = "statek" }
-- Sklep / karczma: alias PROFILU uzytkownika (conflicts.lua: "^/tab$",
-- aktywny; snapshot 2026-09-20#11-02-36: isActive="yes"), rozwija sie w
-- "ob tablice;ob tabliczke;przeczytaj tablice;przeczytaj tabliczke;przejrzyj".
-- Idzie przez expandAlias jak "/y" i "/dob".
P.TABLICZKA = "/tab"
-- Uslugi GMCP, przy ktorych klawisz wysyla /tab (mapper.lua paczki:
-- service[3] = ROOM_SERVICE_SHOP, service[7] = ROOM_SERVICE_PUB).
P.TABLICZKA_USLUGI = { [3] = true, [7] = true }
-- Slowa w nazwie lokacji, gdy GMCP nie podaje uslugi. Nazwy z logow
-- 11-20.09.2026: "Sklep z ekwipunkiem.", "Sklep wojskowy.", "W sklepie.",
-- "Skup ziol.", "Gospoda Gornicza.", "Karczma 'Pod Gora'.", "Gospoda
-- \"U Hassana\"". Nazwy zaczynajace sie od P.TABLICZKA_NIE ("Przed sklepami.")
-- to ulica przed budynkiem - tam /tab dostaje piec razy "Nie ma tu niczego".
P.TABLICZKA_W_NAZWIE = { "sklep", "skup", "karczm", "gospod", "tawern", "oberz", "zajazd" }
P.TABLICZKA_NIE = { "przed", "obok", "przy", "za", "nieopodal", "kolo", "naprzeciw" }

-- ===========================================================================
-- Stan
-- ===========================================================================

P.stan = {
  lokacja = { id = "", nazwa = "", wyjscia = {}, drzwi = {}, usluga = 0 },
  brama = nil,      -- { kierunek = "polnoc" | nil, czas = t }  gdy gra powiedziala "zamknieta"
  otwarta = nil,    -- { kierunek = ... }  gdy wlasnie sie otworzyla
  balon = nil,      -- { rodzaj = "balon"|"zeppelin", czas = t }
  picie = nil,      -- { czas = t, dopowiedziano = false }  po nacisnieciu klawisza przy wodzie
  strzelanie = nil, -- { czas = t }  po serii komend do bramy - czekamy na sukces
  pojazd = nil,     -- { rodzaj = "balon"|"zeppelin", czas = t }  wsiedlismy klawiszem
  przylot = nil,    -- { czas = t }  kapitan krzyknal "Dolecielismy"
  kowal = nil,      -- { czas = t, idLokacji = id }  oddalismy rzeczy do naprawy
  tabliczka = nil,  -- { czas = t, idLokacji = id }  /tab juz poszlo w tej lokacji
  ostatniaPodpowiedz = nil,
}
P.licznik = { nacisniec = 0, bram = 0, picia = 0, balonow = 0, wysiadek = 0, tablic = 0, wyjsc = 0,
              pustych = 0, nauczonoBram = 0, nauczonoWody = 0, kowali = 0, odbiorow = 0, tabliczek = 0 }

local function teraz()
  return os.time()
end

-- ===========================================================================
-- Pamiec trwala: co zadzialalo w ktorej lokacji
-- ===========================================================================
-- rodzaj = "brama" -> wartosc = komenda otwierajaca ("przyloz dlon do bramy")
-- rodzaj = "woda"  -> wartosc = zrodlo w formie z komendy ("z misy", "ze studni")

local pamiec = wl.baza.otworz{
  nazwa = "wlpodreczny",
  pola  = { idLokacji = "", nazwa = "", rodzaj = "", wartosc = "", kiedy = wl.baza.CZAS },
  klucz = { "idLokacji", "rodzaj" },
  indeks = { "idLokacji", "rodzaj" },
}
P.pamiec = pamiec

function P.zapamietaj(rodzaj, wartosc)
  local id = P.stan.lokacja.id
  if id == "" or not wartosc or wartosc == "" then return false end
  local byl = pamiec:jeden{ idLokacji = id, rodzaj = rodzaj }
  pamiec:zapisz{ idLokacji = id, nazwa = P.stan.lokacja.nazwa, rodzaj = rodzaj, wartosc = wartosc }
  return byl == nil or byl.wartosc ~= wartosc
end

function P.znane(rodzaj)
  local id = P.stan.lokacja.id
  if id == "" then return nil end
  local w = pamiec:jeden{ idLokacji = id, rodzaj = rodzaj }
  return w and w.wartosc ~= "" and w.wartosc or nil
end

-- To samo, ale po NAZWIE lokacji - dla miejsca, w ktorym jeszcze nie pilismy.
-- Uzywane WYLACZNIE do podpowiedzenia zrodla tam, gdzie woda juz jest pewna
-- (GMCP usluga = 6 albo slowo w nazwie): "Przy studni" to zawsze "ze studni",
-- "Lesne zrodelko" zawsze "ze zrodelka". O tym, CZY tu jest woda, nadal
-- decyduje id - inaczej jedna studnia przy trakcie zrobilaby wode z kazdego
-- "Traktu Krolewskiego" (w logach 26.09.2026 jest ich kilkanascie).
-- Domysl sam sie poprawia: nasze "f" i tak wywola "Pijesz wode z X",
-- a P.napiles zapisze prawdziwe zrodlo pod ID tej lokacji.
function P.zNazwy(rodzaj)
  local n = wl.txt.norm(P.stan.lokacja.nazwa)
  if n == "" then return nil end
  for _, w in ipairs(pamiec:wszystko()) do
    if w.rodzaj == rodzaj and w.wartosc ~= "" and wl.txt.norm(w.nazwa) == n then return w.wartosc end
  end
  return nil
end

-- ===========================================================================
-- Lokacja z GMCP
-- ===========================================================================

local function tabela(x) return type(x) == "table" and x or {} end

-- Przyjmuje gmcp.Room.Glance (albo Info - wtedy tylko id/nazwa). Czysta
-- funkcja: nic nie wysyla, tylko ustawia stan - testowalna bez Mudleta.
function P.lokacjaZ(glance)
  glance = tabela(glance)
  local L = P.stan.lokacja
  local noweId = tostring(glance.id or L.id or "")
  if noweId ~= L.id then
    -- nowa lokacja: kontekst poprzedniej nie obowiazuje
    local balon = P.stan.balon
    P.stan.brama, P.stan.otwarta, P.stan.balon, P.stan.picie, P.stan.strzelanie = nil, nil, nil, nil, nil
    P.stan.przylot, P.stan.tabliczka = nil, nil
    -- Balon, ktory STOI w lokacji, poznajemy z opisu ("Czerwony ogromny
    -- balon.") - a nie wiemy, czy GMCP nowej lokacji przyjdzie przed ta linia,
    -- czy po niej. Zapis sprzed chwili (P.BALON_LASKA_S) przezywa zmiane
    -- lokacji; starszy znaczy, ze naprawde odeszlismy od balonu.
    if balon and balon.zOpisu and (teraz() - balon.czas) <= P.BALON_LASKA_S then P.stan.balon = balon end
  end
  local nowa = noweId ~= L.id
  L.id = noweId
  L.nazwa = tostring(glance.nazwa or L.nazwa or "")
  -- Pamiec o pojezdzie przezywa JEDNA zmiane lokacji (wsiadanie: balon daje
  -- "Kosz.", gondoli zeppelina nie znamy) - druga zmiana to wysiadanie,
  -- choćby reczne. Lokacja o nazwie kosza nie liczy sie jako zmiana.
  if nowa and noweId ~= "" and P.stan.pojazd and not P.koszNazwa(L.nazwa) then
    P.stan.pojazd.przesiadki = (P.stan.pojazd.przesiadki or 0) + 1
    if P.stan.pojazd.przesiadki >= 2 then P.stan.pojazd = nil end
  end
  if glance.wyjscia ~= nil then L.wyjscia = tabela(glance.wyjscia) end
  if glance.drzwi ~= nil then L.drzwi = tabela(glance.drzwi) end
  if glance.usluga ~= nil then L.usluga = tonumber(glance.usluga) or 0 end
  return L
end

-- Zamkniete drzwi/brama z GMCP: { kierunek, stan } gdzie stan 0 = zamkniete.
function P.zamknieteDrzwi()
  for _, d in ipairs(P.stan.lokacja.drzwi) do
    if type(d) == "table" and tonumber(d[2]) == 0 then return tostring(d[1] or "") end
  end
  return nil
end

-- Wyjscie, ktore nie jest kierunkiem ("brama", "kuznia", "schody").
function P.wyjscieNazwane()
  for _, w in ipairs(P.stan.lokacja.wyjscia) do
    local n = wl.txt.norm(w)
    if n ~= "" and not P.KIERUNKI[n] then return n end
  end
  return nil
end

function P.wodaTutaj()
  if P.stan.lokacja.usluga == P.USLUGA.WODA then return true end
  if P.znane("woda") then return true end
  local n = wl.txt.norm(P.stan.lokacja.nazwa)
  for _, s in ipairs(P.WODA_W_NAZWIE) do
    if n:find(s, 1, true) then return true end
  end
  return false
end

-- Sklep / karczma / gospoda: usluga z GMCP, a bez niej - slowo w nazwie
-- lokacji (nie liczac ulicy "Przed sklepami.").
function P.tabliczkaTutaj()
  if P.TABLICZKA_USLUGI[P.stan.lokacja.usluga] then return true end
  if P.stan.lokacja.usluga ~= 0 then return false end
  local n = wl.txt.norm(P.stan.lokacja.nazwa)
  if n == "" then return false end
  for _, s in ipairs(P.TABLICZKA_NIE) do
    if n:find("^" .. s .. "%f[%W]") then return false end
  end
  for _, s in ipairs(P.TABLICZKA_W_NAZWIE) do
    if n:find(s, 1, true) then return true end
  end
  return false
end

-- Czy /tab juz poszlo w TEJ lokacji (drugie nacisniecie = wyjscie nazwane).
function P.tabliczkaPrzeczytana()
  local tb = P.stan.tabliczka
  return tb ~= nil and tb.idLokacji == P.stan.lokacja.id
end

-- Czy ta nazwa lokacji to poklad ("Kosz.", "Poklad.").
function P.koszNazwa(nazwa)
  local n = wl.txt.norm(nazwa)
  for _, s in ipairs(P.NA_POKLADZIE) do
    if n == s or n:find("^" .. s .. "%f[%W]") then return true end
  end
  return false
end

-- Pojazd, na ktorego pokladzie stoimy: z zapamietanego wsiadania, a gdy
-- gracz wsiadl z reki - z nazwy lokacji ("Poklad." = statek).
function P.pojazdTeraz()
  if P.stan.pojazd and P.stan.pojazd.rodzaj then return P.stan.pojazd.rodzaj end
  local n = wl.txt.norm(P.stan.lokacja.nazwa)
  for nazwa, rodzaj in pairs(P.POKLAD_POJAZD) do
    if n == nazwa or n:find("^" .. nazwa .. "%f[%W]") then return rodzaj end
  end
  return nil
end

-- Czym sie wysiada z tego, na czym stoimy. Domyslnie "/y" (balon) - tak
-- bylo, zanim doszedl statek.
function P.komendaWysiadki()
  return P.POJAZDY[P.pojazdTeraz() or ""] or P.WYSIADKA
end

-- Czy jestesmy na pokladzie: wsiedlismy klawiszem albo lokacja to poklad.
function P.naPokladzie()
  return P.stan.pojazd ~= nil or P.koszNazwa(P.stan.lokacja.nazwa)
end

-- "Jednooki niezrownowazony karzel krzyczy: Dolecielismy do Orchii. ..."
function P.przylecielismy()
  P.stan.przylot = { czas = teraz() }
  return P.stan.przylot
end

-- ===========================================================================
-- Wybor akcji - czysta funkcja, zwraca { co, opis, komendy = {...} } albo nil
-- ===========================================================================

function P.akcja()
  local S = P.stan
  local t = teraz()

  if S.brama and (t - S.brama.czas) > P.BRAMA_PAMIEC_S then S.brama = nil end
  if S.przylot and (t - S.przylot.czas) > P.PRZYLOT_S then S.przylot = nil end

  -- 0. dolecielismy - wysiadamy (tylko gdy jestesmy na pokladzie; kapitan
  --    krzyczy tak samo, gdy balon przylatuje do nas z zewnatrz)
  if S.przylot and P.naPokladzie() then
    local k = P.komendaWysiadki()
    return { co = "wysiadka", komendy = { k }, rodzaj = P.pojazdTeraz(),
             opis = "wysiadamy (" .. k .. ")" }
  end

  -- 1. brama zamknieta (komunikat gry albo GMCP)
  local kierunek = S.brama and S.brama.kierunek or nil
  local drzwi = P.zamknieteDrzwi()
  if S.brama or drzwi then
    kierunek = kierunek or drzwi
    local znana = P.znane("brama")
    local komendy
    if znana then
      komendy = { znana }
    else
      komendy = {}
      for _, b in ipairs(P.BRAMY) do komendy[#komendy + 1] = b.komenda end
    end
    return { co = "brama", kierunek = kierunek, komendy = komendy,
             opis = (znana and znana or "otworz brame (seria)")
                    .. (kierunek and ("  ->  " .. kierunek) or "") }
  end

  -- 2. brama wlasnie otwarta - idziemy
  if S.otwarta and S.otwarta.kierunek then
    local k = S.otwarta.kierunek
    return { co = "przejscie", kierunek = k, komendy = { P.KIERUNKI[k] or k },
             opis = "idz przez brame na " .. k }
  end

  -- 3. balon / zeppelin / statek
  if S.balon and (t - S.balon.czas) <= P.BALON_STOI_S then
    return { co = "balon", rodzaj = S.balon.rodzaj,
             komendy = { "zz", "wmzp", "kup bilet", "wejdz na " .. S.balon.rodzaj, "nawezwij", "wmdp" },
             opis = "bilet i na " .. S.balon.rodzaj }
  end

  -- 4. woda
  if P.wodaTutaj() then
    local zrodlo, zNazwy = P.znane("woda"), nil
    if not zrodlo then zrodlo = P.zNazwy("woda"); zNazwy = zrodlo ~= nil end
    local komendy = { "f" }
    if zrodlo then komendy[#komendy + 1] = "narozkaz napij sie " .. zrodlo end
    return { co = "woda", zrodlo = zrodlo, zNazwy = zNazwy, komendy = komendy,
             opis = zrodlo and ("pijecie oboje " .. zrodlo .. (zNazwy and " (zrodlo z lokacji o tej samej nazwie)" or ""))
                    or "pijesz (f); najemnik, gdy poznam zrodlo" }
  end

  -- 5. kowal / platnerz: oddaj do naprawy, a drugim nacisnieciem odbierz.
  --    Odbior tylko w TEJ SAMEJ lokacji i tylko chwile po oddaniu - w innej
  --    kuzni klawisz znow oddaje.
  if S.lokacja.usluga == P.USLUGA.KOWAL then
    local k = S.kowal
    if k and (t - k.czas) <= P.KOWAL_ODBIOR_S and k.idLokacji == S.lokacja.id then
      return { co = "odbior", komendy = P.KOWAL_ODBIOR, opis = "odbierz zbroje i bronie od kowala, dobadz broni (/dob)" }
    end
    return { co = "kowal", komendy = P.KOWAL_ODDANIE,
             opis = "monety z plecaka, napraw wszystkie zbroje + naostrz wszystkie bronie, monety do plecaka (drugi raz: odbierz)" }
  end

  -- 6. tablica ogloszen
  if S.lokacja.usluga == P.USLUGA.TABLICA then
    return { co = "tablica", komendy = { "przejrzyj" }, opis = "przejrzyj tablice" }
  end

  -- 6b. sklep / karczma / gospoda: tabliczka i towar Twoim aliasem /tab.
  --     Po nim klawisz w tej samej lokacji przepuszcza do wyjscia nazwanego,
  --     zeby dalo sie wyjsc ze sklepu tym samym klawiszem.
  if P.tabliczkaTutaj() and not P.tabliczkaPrzeczytana() then
    local w = P.wyjscieNazwane()
    return { co = "tabliczka", komendy = { P.TABLICZKA },
             opis = "tabliczka i towar (" .. P.TABLICZKA .. ")" .. (w and ("; drugi raz: " .. w) or "") }
  end

  -- 7. wyjscie nazwane
  local w = P.wyjscieNazwane()
  if w then
    return { co = "wyjscie", komendy = { w }, opis = "wyjscie: " .. w }
  end

  return nil
end

-- ===========================================================================
-- Wysylanie
-- ===========================================================================

local function wyslij(komendy)
  local f = rawget(_G, "expandAlias") or rawget(_G, "send")
  if type(f) ~= "function" then return false end
  -- Jedno wywolanie z separatorem ";" - dokladnie jak pole "command" w Mudlecie
  -- (Host::send dzieli po separatorze i rozwija aliasy).
  f(table.concat(komendy, ";"))
  return true
end
P.wyslij = wyslij   -- podmieniane w testach

local function podpowiedz(tekst)
  local W = rawget(wl, "widok")
  local kolor = W and W.k("drugoplan") or "<grey>"
  local klawisz = W and W.k("komenda") or "<khaki>"
  cecho("\n" .. klawisz .. "[ctrl+\\]<reset> " .. kolor .. tekst .. "<reset>\n")
end

-- Pokazuje, co zrobi klawisz - tylko gdy sie zmienilo i tylko gdy cos jest.
function P.odswiezPodpowiedz()
  local a = P.akcja()
  local klucz = a and (a.co .. "|" .. a.opis) or nil
  if klucz ~= P.stan.ostatniaPodpowiedz then
    P.stan.ostatniaPodpowiedz = klucz
    -- Wyjscia nazwane sa w miastach w co drugiej lokacji (sklep, poczta,
    -- swiatynia) - klawisz je obsluguje, ale podpowiedz o nich bylaby szumem.
    if a and a.co ~= "wyjscie" then podpowiedz(a.opis) end
  end
end

-- Nacisniecie klawisza.
function P.nacisnij()
  P.licznik.nacisniec = P.licznik.nacisniec + 1
  local a = P.akcja()
  if not a then
    P.licznik.pustych = P.licznik.pustych + 1
    podpowiedz("nic podrecznego w tej lokacji (brama / woda / balon / kowal / tablica / sklep / karczma / wyjscie nazwane)")
    return nil
  end
  local t = teraz()
  if a.co == "brama" then
    P.licznik.bram = P.licznik.bram + 1
    -- seria: czekamy na komunikat sukcesu, zeby zapamietac czasownik
    P.stan.strzelanie = { czas = t, kierunek = a.kierunek }
  elseif a.co == "przejscie" then
    P.stan.otwarta = nil
  elseif a.co == "balon" then
    P.licznik.balonow = P.licznik.balonow + 1
    P.stan.pojazd = { rodzaj = a.rodzaj, czas = t }
  elseif a.co == "wysiadka" then
    P.licznik.wysiadek = P.licznik.wysiadek + 1
    P.stan.przylot, P.stan.pojazd = nil, nil
  elseif a.co == "woda" then
    P.licznik.picia = P.licznik.picia + 1
    -- okno na dopowiedzenie rozkazu najemnikowi, gdy zrodla jeszcze nie znamy
    P.stan.picie = { czas = t, dopowiedziano = a.zrodlo ~= nil }
  elseif a.co == "tablica" then
    P.licznik.tablic = P.licznik.tablic + 1
  elseif a.co == "kowal" then
    P.licznik.kowali = P.licznik.kowali + 1
    P.stan.kowal = { czas = t, idLokacji = P.stan.lokacja.id }
  elseif a.co == "odbior" then
    P.licznik.odbiorow = P.licznik.odbiorow + 1
    P.stan.kowal = nil
  elseif a.co == "tabliczka" then
    P.licznik.tabliczek = P.licznik.tabliczek + 1
    P.stan.tabliczka = { czas = t, idLokacji = P.stan.lokacja.id }
  elseif a.co == "wyjscie" then
    P.licznik.wyjsc = P.licznik.wyjsc + 1
  end
  wyslij(a.komendy)
  return a
end

-- ===========================================================================
-- Reakcje na linie z gry (czyste funkcje + triggery-obserwatory)
-- ===========================================================================

-- Czy linia dotyczy najemnika (odpowiedz na "narozkaz ...")? Bez tej bramki
-- "Pijesz wode z misy" po rozkazie bralibysmy za swoje i rozkazywali w kolko.
local function toNajemnik()
  local n = rawget(wl, "najemnik")
  if type(n) == "table" and type(n.teraz) == "function" then
    local ok, czy = pcall(n.teraz)
    return ok and czy == true
  end
  return false
end

-- "Brama prowadzaca na polnoc jest zamknieta." / "...do wioski jest zamknieta."
function P.bramaZamknieta(dokad)
  dokad = wl.txt.norm(dokad or "")
  local kierunek = P.KIERUNKI[dokad] and dokad or nil
  P.stan.brama = { kierunek = kierunek, czas = teraz(), dokad = dokad }
  P.stan.otwarta = nil
  return P.stan.brama
end

-- Sukces otwarcia. 'komenda' - ktory czasownik zadzialal (z P.BRAMY), moze byc nil
-- (np. "Brama zostala otwarta." - skutek stukania, czasownik byl wczesniej).
function P.bramaOtwarta(komenda, kierunek)
  local k = kierunek and wl.txt.norm(kierunek) or (P.stan.brama and P.stan.brama.kierunek) or nil
  if k == nil and P.stan.strzelanie then k = P.stan.strzelanie.kierunek end
  if komenda and P.stan.strzelanie then
    if P.zapamietaj("brama", komenda) then P.licznik.nauczonoBram = P.licznik.nauczonoBram + 1 end
  end
  -- GMCP dostalismy przy wejsciu, gdy drzwi byly zamkniete - po sukcesie
  -- oznaczamy je jako otwarte, inaczej klawisz otwieralby w kolko.
  for _, d in ipairs(P.stan.lokacja.drzwi) do
    if type(d) == "table" and (k == nil or wl.txt.norm(d[1] or "") == k) then d[2] = 1 end
  end
  P.stan.brama = nil
  P.stan.strzelanie = nil
  P.stan.otwarta = { kierunek = k }
  return P.stan.otwarta
end

-- "Czerwony ogromny balon laduje nieopodal." / "Kolorowy zeppelin nadlatuje..."
-- / "Niewielki statek wplywa do przystani."
function P.balonPrzylecial(rodzaj)
  rodzaj = wl.txt.norm(rodzaj or "")
  if not P.POJAZDY[rodzaj] then return nil end
  P.stan.balon = { rodzaj = rodzaj, czas = teraz() }
  return P.stan.balon
end

-- Balon, ktory JUZ STOI, gdy wchodzisz do lokacji: opis wymienia go jak
-- przedmiot - "Czerwony ogromny balon." / "Kolorowy zeppelin." (log 17.09.2026,
-- "Droga nieopodal gory" pod Ereborem: klawisz mowil "nic podrecznego", bo
-- znal balon tylko z "laduje nieopodal"). Ta sama akcja klawisza, co po
-- wyladowaniu.
function P.balonStoi(linia)
  local l = wl.txt.norm(linia or "")
  if l:find(" wsiada ", 1, true) or l:find(" laduje", 1, true) or l:find(" odlatuje", 1, true)
     or l:find(" zsiada ", 1, true) or l:find(" wplywa", 1, true) or l:find(" odplywa", 1, true) then return nil end
  local rodzaj = l:match("(%a+)%.?$")
  if not P.POJAZDY[rodzaj or ""] then return nil end
  local b = P.balonPrzylecial(rodzaj)
  if b then b.zOpisu = true end     -- tylko taki przezywa zmiane lokacji tuz po
  return b
end

function P.balonOdlecial()
  P.stan.balon = nil
end

-- "Pijesz wode z misy." -> zrodlo "z misy"; "...wyciagasz ze studni wiadro" -> "ze studni".
-- Zwraca komendy do wyslania (rozkaz dla najemnika) albo nil.
function P.napiles(zrodlo)
  zrodlo = wl.txt.norm(zrodlo or "")
  if zrodlo == "" then return nil end
  -- zrodlo z plecaka nie jest cecha lokacji
  for _, w in ipairs(P.ZRODLA_WLASNE) do
    if zrodlo:find(w, 1, true) then return nil end
  end
  if P.zapamietaj("woda", zrodlo) then P.licznik.nauczonoWody = P.licznik.nauczonoWody + 1 end

  local p = P.stan.picie
  if p and not p.dopowiedziano and (teraz() - p.czas) <= P.OKNO_PICIA_S then
    p.dopowiedziano = true
    return { "narozkaz napij sie " .. zrodlo }
  end
  return nil
end

-- ===========================================================================
-- Rejestracja: GMCP, triggery, klawisz, komenda
-- ===========================================================================

local function naGlance()
  local g = rawget(_G, "gmcp")
  local glance = g and g.Room and g.Room.Glance
  if type(glance) == "table" then
    P.lokacjaZ(glance)
    P.odswiezPodpowiedz()
  end
end

local function naInfo()
  local g = rawget(_G, "gmcp")
  local info = g and g.Room and g.Room.Info
  if type(info) == "table" then
    -- Info przychodzi przed Glance i niesie id/nazwe; wyjscia dojda za chwile.
    P.lokacjaZ({ id = info.id, nazwa = info.nazwa })
  end
end

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Room.Info", naInfo))
  wl.remember("handlers", rejestruj("gmcp.Room.Glance", naGlance))
end

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Wszystkie ponizsze CZYTAJA linie. Jedyny wysylajacy to "podreczny-picie"
-- (rozkaz dla najemnika w oknie po nacisnieciu klawisza) - i on nie jest
-- obserwatorem.

trigger{
  path = "/nowe/podreczny/brama-zamknieta", name = "podreczny-brama-zamknieta", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Brama prowadzaca (?:na|do) (.+) jest zamknieta\\.$" } },
  sample = "Brama prowadzaca na polnocny-wschod jest zamknieta.",
  code = function()
    P.bramaZamknieta(matches[2])
    P.odswiezPodpowiedz()
  end,
}

-- Sukcesy otwarcia - po jednym triggerze na czasownik, bo z komunikatu
-- rozpoznajemy, KTORA komenda zadzialala (to jest cala nauka).
trigger{
  path = "/nowe/podreczny/brama-otworz", name = "podreczny-brama-otworz", active = true,
  obserwator = true,
  -- Tylko forma z kierunkiem - innej gra nie pokazala (3 wystapienia,
  -- kazde "prowadzaca na <kierunek>"). "Otwierasz brame." bez kierunku byloby
  -- zgadywaniem brzmienia.
  patterns = { { "regex", "^[> ]*Otwierasz brame prowadzaca na (.+)\\.$" } },
  sample = "Otwierasz brame prowadzaca na polnoc.",
  code = function()
    P.bramaOtwarta("otworz brame", matches[2])
    P.odswiezPodpowiedz()
  end,
}
trigger{
  path = "/nowe/podreczny/brama-dlon", name = "podreczny-brama-dlon", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Przykladasz dlon do .*bramy, a chwile pozniej wrota .* rozstepuja sie" } },
  sample = "Przykladasz dlon do kamiennej bramy, a chwile pozniej wrota Ereboru rozstepuja sie przed toba niemal bezszelestnie.",
  code = function()
    P.bramaOtwarta("przyloz dlon do bramy")
    P.odswiezPodpowiedz()
  end,
}
trigger{
  path = "/nowe/podreczny/brama-stukanie", name = "podreczny-brama-stukanie", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Energicznie stukasz w brame\\.$" } },
  sample = "Energicznie stukasz w brame.",
  code = function()
    -- czasownik przyjety; brama otworzy sie za chwile ("Brama zostala otwarta.")
    if P.stan.strzelanie then
      if P.zapamietaj("brama", "zastukaj w brame") then P.licznik.nauczonoBram = P.licznik.nauczonoBram + 1 end
    end
  end,
}
trigger{
  path = "/nowe/podreczny/brama-lomot", name = "podreczny-brama-lomot", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Lomoczesz co sil w brame\\.$" } },
  sample = "Lomoczesz co sil w brame.",
  code = function()
    if P.stan.strzelanie then
      if P.zapamietaj("brama", "uderz w brame") then P.licznik.nauczonoBram = P.licznik.nauczonoBram + 1 end
    end
  end,
}
trigger{
  path = "/nowe/podreczny/brama-zostala-otwarta", name = "podreczny-brama-zostala-otwarta", active = true,
  obserwator = true,
  patterns = { { "regex", "Brama zostala otwarta\\.$" } },
  sample = "Zgrzyty i trzaski zaklocily cisze panujaca w tym miejscu. Brama zostala otwarta.",
  code = function()
    P.bramaOtwarta(nil)
    P.odswiezPodpowiedz()
  end,
}

trigger{
  path = "/nowe/podreczny/balon-laduje", name = "podreczny-balon-laduje", active = true,
  obserwator = true,
  -- Osobno balon i zeppelin (grupa z alternatywa jest poza zaslepka rex);
  -- rodzaj czytamy z linii.
  patterns = {
    { "regex", "^[> ]*[A-Z].* balon (?:laduje|nadlatuje)" },
    { "regex", "^[> ]*[A-Z].* zeppelin (?:laduje|nadlatuje)" },
  },
  sample = "Czerwony ogromny balon laduje nieopodal.",
  code = function()
    local l = tostring(rawget(_G, "line") or "")
    P.balonPrzylecial(l:find(" zeppelin ", 1, true) and "zeppelin" or "balon")
    P.odswiezPodpowiedz()
  end,
}
trigger{
  path = "/nowe/podreczny/balon-stoi", name = "podreczny-balon-stoi", active = true,
  obserwator = true,
  -- Opis lokacji w trybie krotkim: kazdy przedmiot w osobnej linii, jedno
  -- lub dwa slowa przed rzeczownikiem, kropka na koncu. "Jednooki
  -- niezrownowazony karzel wsiada na balon." ma cztery slowa - nie pasuje
  -- (i tak odsiewa go kod).
  patterns = {
    { "regex", "^[> ]*[A-Z][a-z]+ [a-z]+ balon\\.$" },
    { "regex", "^[> ]*[A-Z][a-z]+ balon\\.$" },
    { "regex", "^[> ]*[A-Z][a-z]+ [a-z]+ zeppelin\\.$" },
    { "regex", "^[> ]*[A-Z][a-z]+ zeppelin\\.$" },
    -- statek u pomostu: "Niewielki statek." / "Niezwykly statek."
    -- (log 26.09.2026, 4x - w przystani i po przybiciu do brzegu)
    { "regex", "^[> ]*[A-Z][a-z]+ [a-z]+ statek\\.$" },
    { "regex", "^[> ]*[A-Z][a-z]+ statek\\.$" },
  },
  sample = "Czerwony ogromny balon.",
  code = function()
    if P.balonStoi(rawget(_G, "line") or "") then P.odswiezPodpowiedz() end
  end,
}
trigger{
  path = "/nowe/podreczny/balon-odlatuje", name = "podreczny-balon-odlatuje", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*[A-Z].* (?:balon|zeppelin) (?:odlatuje|majestatycznie wzbija sie)" } },
  sample = "Czerwony ogromny balon odlatuje.",
  code = function()
    P.balonOdlecial()
    P.odswiezPodpowiedz()
  end,
}

-- Statek przy pomoscie. Kapitan zaraz potem wola "Wszyscy na poklad! Bilety
-- za ..." - ale kazda rasa mowi to po swojemu ("Wszuscu na puklad! Biletu za
-- joedune 90 miedziakuw!" stary ork, "Mmrrau! Wszyscy mrrr, na poklad! mrrr,
-- Bilety mrrr, za mrrr, jedyne mrrr, 200 mmiedziakow!" rudy kmaran), wiec
-- zaczepiamy sie na zdaniu GRY, nie na mowie kapitana.
trigger{
  path = "/nowe/podreczny/statek-przystan", name = "podreczny-statek-przystan", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*[A-Z].* statek wplywa do przystani" } },
  sample = "Niewielki statek wplywa do przystani.",
  code = function()
    P.balonPrzylecial("statek")
    P.odswiezPodpowiedz()
  end,
}

-- Przybilismy do brzegu. To JEDYNE czyste zdanie w calym rejsie: krzyk
-- kapitana jest przekrecany ("Doplunelismu du purtu wh Ungir-garze! Mozna
-- wusiadac!", "Wrrrau! Doplynelismmy do mrrr, prrrzystani na Wyspie
-- Edorrral! MMozna wysiadac!"), a ta linia wyszla w logu 26.09.2026 trzy
-- razy na trzy rejsy, slowo w slowo.
trigger{
  path = "/nowe/podreczny/statek-przybil", name = "podreczny-statek-przybil", active = true,
  obserwator = true,
  patterns = { { "regex", "^[> ]*Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg\\.$" } },
  sample = "Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg.",
  code = function()
    P.przylecielismy()
    P.odswiezPodpowiedz()
  end,
}

trigger{
  path = "/nowe/podreczny/przylot", name = "podreczny-przylot", active = true,
  obserwator = true,
  -- Stala czesc to "krzyczy: Dolecielismy" - reszta zdania zalezy od miejsca
  -- ("w okolice Pol Pelennoru i ogromnej cytadeli Minas-Tirith!", "do Orchii.
  -- Ziemie te sa mi obce, zatem czas wracac."). Kapitana zeppelina w logach
  -- nie ma, wiec podmiot jest dowolny.
  patterns = { { "regex", "^[> ]*[A-Z].* krzyczy: Dolecielismy" } },
  sample = "Jednooki niezrownowazony karzel krzyczy: Dolecielismy do Orchii. Ziemie te sa mi obce, zatem czas wracac.",
  code = function()
    P.przylecielismy()
    P.odswiezPodpowiedz()
  end,
}

-- Picie: jedyny trigger, ktory moze cos WYSLAC (rozkaz najemnikowi) - wiec
-- bez flagi obserwatora, z bramka najemnika i oknem czasowym.
trigger{
  path = "/nowe/podreczny/picie", name = "podreczny-picie", active = true,
  -- Przyimek jest dwojaki: "z misy", "z jeziorka" - ale "ZE zrodelka"
  -- (Lesne zrodelko, log 16.09.2026: 3x "Pijesz wode ze zrodelka.", ani razu
  -- nie zlapane, wiec najemnik nigdy nie dostal rozkazu). Osobne wzorce
  -- zamiast "ze?" - zaslepka rex nie zna "?", a te dwa nie nakladaja sie
  -- ("ze zrodelka" nie zaczyna sie od "z "). Wszystkie formy z 21 logow:
  -- z misy (10), ze zrodelka (3), z jeziorka (3), z buklaka (3, odsiew w kodzie).
  -- Studnia ma DWA brzmienia: z lina i wiadrem ("Nachylasz sie i za pomoca
  -- liny wyciagasz ze studni wiadro z woda...", 34x) oraz na placu
  -- w Impur-kir "Czerpiesz troche wody ze studni i zaspokajasz swoje
  -- pragnienie." (3x, log 2026-09-16#20-15-00 fiz. 5641 - klawisz wyslal "f",
  -- gra odpowiedziala, a zestaw nie nauczyl sie niczego).
  patterns = {
    { "regex", "^[> ]*Pijesz wode (z .+)\\.$" },
    { "regex", "^[> ]*Pijesz wode (ze .+)\\.$" },
    { "regex", "^[> ]*Pijesz troche wody (z .+)\\.$" },
    { "regex", "^[> ]*Pijesz troche wody (ze .+)\\.$" },
    { "regex", "^[> ]*Nachylasz sie i za pomoca liny wyciagasz (ze studni) wiadro" },
    { "regex", "^[> ]*Czerpiesz troche wody (z .+) i zaspokajasz swoje pragnienie\\.$" },
    { "regex", "^[> ]*Czerpiesz troche wody (ze .+) i zaspokajasz swoje pragnienie\\.$" },
    -- Jasna dzungla na Wyspie Edorral (log 26.09.2026): gra ma tu wlasne
    -- zdanie, bez slowa "Pijesz" na poczatku - "Ostroznie schodzisz do
    -- oczka wodnego i pijesz wode o dziwnym smaku i zapachu, ale raczej
    -- nie jest ona trujaca." Rzeczownik lapiemy z linii ("oczka wodnego"),
    -- a przyimek do rozkazu robimy z "z" - tak jak w kazdej innej formie
    -- ("z misy", "z jeziorka"). Sam ROZKAZ dla najemnika jest tu
    -- NIESPRAWDZONY w grze; gdy gra go nie przyjmie, najgorsze, co sie
    -- stanie, to jedno "Erm... Slucham?" - a lokacja i tak zostanie
    -- zapamietana jako miejsce z woda.
    { "regex", "^[> ]*Ostroznie schodzisz do (.+) i pijesz wode" },
  },
  sample = "Pijesz wode z misy.",
  code = function()
    if toNajemnik() then return end
    local zrodlo = matches[2]
    -- forma "schodzisz DO oczka wodnego" - dopelniacz juz jest, brakuje przyimka
    if type(zrodlo) == "string" and not zrodlo:find("^ze? ") then zrodlo = "z " .. zrodlo end
    local komendy = P.napiles(zrodlo)
    if komendy then wyslij(komendy) end
    P.odswiezPodpowiedz()
  end,
}

-- Klawisz: ctrl+\  (Qt::Key_Backslash = 92, ControlModifier = 67108864).
-- Wolny w profilu - sprawdzone w snapshotcie 2026-09-14#23-22-34 (97 keybindow).
local klawisz = {
  path = "/nowe/podreczny/klawisz", name = "podreczny ctrl+\\", active = true,
  keyCode = 92, keyModifier = 67108864,
  code = function() P.nacisnij() end,
}
if wl.checkConflicts(klawisz) then wl.key(klawisz) end

-- ===========================================================================
-- Komenda diagnostyczna
-- ===========================================================================

wl.komenda{
  komenda = "wl podreczny", regex = "^wl podreczny$", sample = "wl podreczny",
  grupa = "diagnostyka",
  opis = "co zrobi ctrl+\\ tutaj: lokacja z GMCP, brama/woda/balon/statek/kowal/sklep, nauczone miejsca",
  code = function()
    local W = wl.widok
    local L, S = P.stan.lokacja, P.stan
    local a = P.akcja()
    W.naglowek("PODRECZNY", a and ("ctrl+\\  =  " .. a.opis) or "ctrl+\\ nie ma tu nic do roboty")
    W.pusta()
    W.wiersz("lokacja", (L.nazwa ~= "" and L.nazwa or "(brak GMCP)") .. (L.id ~= "" and ("  [" .. L.id .. "]") or ""))
    W.wiersz("wyjscia", #L.wyjscia > 0 and table.concat(L.wyjscia, ", ") or "-")
    local drzwi = {}
    for _, d in ipairs(L.drzwi) do
      if type(d) == "table" then drzwi[#drzwi + 1] = tostring(d[1]) .. (tonumber(d[2]) == 0 and " (zamkniete)" or " (otwarte)") end
    end
    W.wiersz("drzwi", #drzwi > 0 and table.concat(drzwi, ", ") or "-")
    local nazwyUslug = {}
    for k, v in pairs(P.USLUGA) do nazwyUslug[v] = k:lower() end
    W.wiersz("usluga", L.usluga > 0 and (tostring(L.usluga) .. " = " .. (nazwyUslug[L.usluga] or "?")) or "-")
    W.przegroda()
    W.wiersz("brama", S.brama and ("ZAMKNIETA" .. (S.brama.kierunek and (" na " .. S.brama.kierunek) or "")) or "-")
    W.wiersz("otwarta", S.otwarta and (S.otwarta.kierunek or "tak") or "-")
    W.wiersz("balon", S.balon and (S.balon.rodzaj .. " (" .. (teraz() - S.balon.czas) .. " s temu)") or "-")
    W.wiersz("na pokladzie", P.naPokladzie() and ((S.pojazd and S.pojazd.rodzaj or "kosz")
             .. (S.przylot and "  - DOLECIELISMY, klawisz wysiada" or "")) or "-")
    W.wiersz("woda", P.wodaTutaj() and ("tak" .. (P.znane("woda") and ("  " .. P.znane("woda")) or "  (zrodlo nieznane)")) or "-")
    W.wiersz("brama tutaj", P.znane("brama") or "-")
    W.wiersz("sklep/karczma", P.tabliczkaTutaj()
             and ("tak" .. (P.tabliczkaPrzeczytana() and ("  (" .. P.TABLICZKA .. " juz poszlo - klawisz: wyjscie)") or ("  (" .. P.TABLICZKA .. ")")))
             or "-")
    W.przegroda()
    local Lc = P.licznik
    W.wiersz("nacisniec", tostring(Lc.nacisniec))
    W.wiersz("z tego", string.format("bramy %d, woda %d, balony %d/%d, kowal %d/%d, tablice %d, sklepy %d, wyjscia %d, pustych %d",
      Lc.bram, Lc.picia, Lc.balonow, Lc.wysiadek, Lc.kowali, Lc.odbiorow, Lc.tablic, Lc.tabliczek, Lc.wyjsc, Lc.pustych))
    W.wiersz("nauczone dzis", string.format("bram %d, zrodel wody %d", Lc.nauczonoBram, Lc.nauczonoWody))
    local wszystkie = pamiec:wszystko()
    if #wszystkie > 0 then
      W.przegroda()
      local ile = 0
      for _, w in ipairs(wszystkie) do
        ile = ile + 1
        if ile <= 12 then
          W.linia("  " .. W.k("wartosc") .. W.pole(w.nazwa ~= "" and w.nazwa or w.idLokacji, 36) .. "<reset>"
                  .. W.k("drugoplan") .. W.pole(w.rodzaj, 7) .. "<reset>" .. W.k("etykieta") .. w.wartosc .. "<reset>",
                  2 + 36 + 7 + W.dlugosc(w.wartosc))
        end
      end
      if ile > 12 then W.linia(W.k("drugoplan") .. "  ... i " .. (ile - 12) .. " wiecej<reset>", 8 + #tostring(ile - 12) + 7) end
    end
    W.stopka()
  end,
}

end
