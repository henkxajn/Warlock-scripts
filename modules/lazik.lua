-- ---------------------------------------------------------------------------
-- modules/lazik.lua - LAZIK ZIELARSKI: sam chodzi po terenie i szuka ziol
-- (wl.lazik). Nastepca skryptu "Lazik zielarz 2B" z profilu (v2.9/v2.9a).
--
-- PO CO. Uzytkownik (20.09.2026): "chce aby lazik nie tylko mogl chodzic po
-- traktach i zbierac ziola, ale zeby rowniez mogl chodzic po lasach gdzie
-- bedzie wiecej niz 1-2 wyjscia. Chce aby on pamietal ze np. na 1 lokacji
-- byly 4 wyjscia, ignoruje to skad przyszedl ale pamieta, ze jak pojdzie
-- w jedna strone i dojdzie do slepej uliczki to wroci i wybierze inne
-- wyjscia. Na kazdej lokacji ma szukac ziol: jak znajdzie 1 to szuka dalej,
-- znajdzie 2 to szuka dalej, znajdzie 3 to idzie. Jesli po 1 razie nic nie
-- znajdzie to szuka jeszcze raz, jak nic nie znajdzie to idzie dalej."
--
-- CO BYLO NIE TAK ZE STARYM (audyt logow 12-15.09.2026, szczegoly
-- w MIGRACJA-UWAGI.md B19): w grze dzialala WYLACZONA kopia v2.9 (obie
-- pisza do jednej globalnej tabeli Lazik, Mudlet wykonuje kod skryptu
-- niezaleznie od isActive), po kazdym znalezisku szla "otworz woreczek" -
-- gracz nie ma woreczka (84 pytania "Co chcesz otworzyc?" w dwoch sesjach),
-- na skrzyzowaniu i w slepej uliczce stawal ("Czekam na Twoj kierunek"),
-- wyjscia bral z tekstu (a w dzikim terenie gra NIE PISZE linii wyjsc -
-- 428 z 11 808 ruchow), alias ^(n|s|e|w|...)$ przechwytywal kazdy ruch
-- gracza (podwojne echo w 22 logach), zadnej pamieci mapy, zadnego stopu
-- na walke.
--
-- JAK DZIALA (maszyna stanow sterowana ODPOWIEDZIAMI GRY, nie zegarem)
--   1. Lokacja = gmcp.Room.Info.id (paczka warlock_scripts). Przybycie =
--      nowe id; wyjscia = gmcp.Room.Glance.wyjscia (pelne polskie nazwy,
--      wyjscia nazwane obok kierunkow). Tekst "Ruszasz..." pada tylko
--      w 40 % ruchow, linia wyjsc w terenie czesto wcale - dlatego GMCP.
--   2. W lokacji: "szukaj ziol" -> "Rozgladasz sie na wszystkie strony,
--      po czym zaczynasz szukac ziol." (przyjecie) -> po chwili DOKLADNIE
--      jeden wynik: "Znajdujesz X." / "Nie znajdujesz tego co chciales,
--      lecz udaje ci sie znalezc X." / "Szukasz wszedzie, ale nie
--      znajdujesz zadnych ziol." (987 szukan w logach, 0 bez wyniku).
--      Szukanie to czynnosc CZASOWA: ruch, "ocen" i sloik wyslane w jej
--      trakcie dostaja "W tej chwili wykonujesz inna czynnosc" i reszta
--      paczki ginie. Dlatego nic nie wysylamy, dopoki nie ma wyniku.
--   3. Znaleziska dostajemy z zielnika (zaczep w Z.znaleziono, jak sloiki)
--      - zielnik sam wysyla "ocen X" (0,1 s), sloiki same chowaja (0,5 s).
--      Lazik czeka, az gra ucichnie (L.CISZA_S bez linii), i dopiero wtedy
--      szuka dalej albo idzie. Regula: 3 znaleziska -> idz; 2 pudla pod
--      rzad -> idz (zmierzone: po 3 znaleziskach nigdy nie bylo 4.,
--      po 2 pudlach 3. szukanie daje 0/23).
--   4. Wybor wyjscia: DFS po id. Tylko kierunki (nigdy "brama", "schody" -
--      0 wyjsc nazwanych na 363 lokacjach z szukaniem), nie tam, skad
--      przyszedl, nie tam, gdzie juz szukal, nie w zablokowane; na rozstajach
--      najpierw PROSTO. Gdy nic nie zostalo (slepa uliczka, wszystko wokol
--      przeszukane) - idzie najkrotsza znana droga (BFS po mapie) do
--      NAJBLIZSZEJ lokacji, ktora ma jeszcze niezbadane wyjscie, i stamtad
--      probuje dalej. Teren z gmcp.Room.Info.rodzaj (8 las, 12 trakt, 9 rownina,
--      7 wzgorza, 11 bagno, 5/6 gory): do miasta, wioski, budynku, jaskini
--      nie wchodzi (a gdy wejdzie - zaraz wraca). Mapa jest TRWALA
--      (Database_wllazik.db): "lazik mapa", "lazik wroc".
--   5. WALKA = PAUZA, NIE STOP (zgloszenie 27.09.2026: "jak szukanie ziol
--      przerwie walka, lazik sam nie wraca do szukania i chodzenia"; w logach
--      tak stanal na bagnach w Srodziemiu - "Wielka oslizgla osmiornica
--      atakuje cie!" w trakcie "szukaj jemioly", 21.09.2026). Linia walki
--      wstrzymuje maszyne (nic nie idzie do gry - postac bije sie sama),
--      a "Zabiles X." / "<Najemnik> zabil X." / "Uspokajasz sie." wracaja
--      do szukania po L.PO_WALCE_S ciszy. Kolejna linia walki odklada powrot,
--      a gmcp.Objects (czyj attack_num wskazuje na nas) odklada go najwyzej
--      L.PO_WALCE_ODLOZEN razy. Dawne zachowanie: "lazik po-walce wyl".
--      STOP nadal: malo zdrowia (gmcp.Char.Vitals), SMIERC NAJEMNIKA
--      ("... zabil Gorzoma."), Twoj reczny ruch (nowe id bez mojej komendy),
--      walka dluzsza niz L.WALKA_MAX_S. Pauza: zgubiony najemnik ("Gdzies po
--      drodze zagubiles X." -> czeka na "X wbiega lekko zdyszany."),
--      zmeczenie z GMCP. Pelny sloik: ostrzezenie.
--   6. W oknie kwiatu paproci (wl.kalendarz) szuka "szukaj paprotki".
--   7. WODA (zgloszenie 27.09.2026, zmierzone na logu 2026-09-27#09-59-24 -
--      trzy wpadniecia na Martwych Bagnach). Postac spada z lokacji do wody
--      ("Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu
--      z metna, czarna woda!") i jedyne wyjscie nazywa sie "brzeg".
--      GMCP O WODZIE NIE MOWI NIC - to nie jest osobna lokacja: znalezisko
--      z wody zapisalo sie w bazie na lokacji bagna, w mapie lazika (1768
--      lokacji) nie ma ANI JEDNEJ rodzaju 1/2 (woda), a "brzeg" nie pojawil sie
--      w zadnym Glance. Dlatego woda idzie PO TEKSCIE (trigger lazik-woda,
--      L.woda -> L.wyjdzZWody wysyla "brzeg", L.naBrzegu wraca do roboty),
--      a reakcja jest natychmiastowa: po kilku turach na powierzchni postac
--      tonie ("Jestes pod woda." 20x) i sie topi ("Dlawisz sie woda..." 11x).
--      Droga zapasowa (dla wody, ktora JEST osobna lokacja - jeziora, rzeki):
--      wyjscie nazwane z L.RATUNEK w wyjsciach z GMCP.
--   8. CZYNNOSC W TOKU (zgloszenie 02.10.2026: "lazik exp z wlaczonym
--      lowiectwem auto nie przewiduje czasu na lowiectwo przed przejsciem na
--      kolejna lokacje"). Log 2026-09-29#07-16-59: lowiectwo wycinalo mieso
--      z piekielnego ogara, a lazik wyslal "nw" - szesc razy "W tej chwili
--      wykonujesz inna czynnosc" i STOP. Przed KAZDYM ruchem i szukaniem
--      (L.czekajNaCzynnosc) pytamy, czy postac nie jest zajeta: oprawianie
--      (wl.lowiectwo) albo modlitwa/zaklecie (ruch je przerywa: "Nie mozesz
--      opanowac otaczajacej cie energii i ruchu jednoczesnie." - 2.10.2026
--      lazik ruszyl w srodku Twojego leczenia). Czekamy, az sie skonczy.
--
-- CZEGO NIE ROBI: nie ocenia i nie chowa ziol (zielnik + sloiki), nie
-- walczy (bije sie gra sama - lazik tylko czeka), nie otwiera bram, nie
-- wchodzi w wyjscia nazwane POZA wyjsciem z wody, nie sprzedaje.
-- Nie przechwytuje Twoich kierunkow - ruch reczny po prostu go zatrzymuje.
-- Komenda "przestan"/"przerwij" nie jest wysylana - jej brzmienie nie
-- wystepuje w zadnym logu (brak w logach).
--
-- W grze: lazik, lazik start [kierunek], lazik stop, lazik wroc, lazik mapa,
--         lazik pomin, lazik zapomnij, lazik szukaj [co], lazik progi [z] [p],
--         lazik zasieg [n], lazik obszar wl|wyl, lazik teren wl|wyl,
--         lazik paprotka wl|wyl, lazik po-walce wl|wyl, lazik odstep [min],
--         wl lazik.  F9 = stop.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.baza and wl.widok and wl.zielnik,
       "lazik wymaga wl.txt, wl.baza, wl.widok i wl.zielnik (znaleziska ida przez Z.znaleziono)")

local L = {}
wl.lazik = L

local txt, W = wl.txt, wl.widok
local K = W.karta

-- ===========================================================================
-- Slowniki
-- ===========================================================================

-- Pelne nazwy z gmcp.Room.Glance.wyjscia -> komenda ruchu (jak scripts.mapper
-- .kierunki paczki i P.KIERUNKI w podreczny.lua).
L.KIERUNKI = {
  ["polnoc"] = "n", ["poludnie"] = "s", ["wschod"] = "e", ["zachod"] = "w",
  ["polnocny-wschod"] = "ne", ["polnocny-zachod"] = "nw",
  ["poludniowy-wschod"] = "se", ["poludniowy-zachod"] = "sw",
  ["gora"] = "u", ["dol"] = "d",
}
L.PELNE = {}
for pelna, skrot in pairs(L.KIERUNKI) do L.PELNE[skrot] = pelna end
L.ODWROTNE = { n = "s", s = "n", e = "w", w = "e", ne = "sw", sw = "ne", nw = "se", se = "nw", u = "d", d = "u" }

-- gmcp.Room.Info.rodzaj (tabela scripts.mapper.env paczki warlock_scripts,
-- mapper.lua 22-37). Odczytane z kodu paczki, NIE ze zrzutu z gry -
-- "wl lazik" pokazuje surowa wartosc, zeby dalo sie to potwierdzic.
L.TEREN = {
  [0] = "budynek", [1] = "woda", [2] = "pod woda", [3] = "powietrze", [4] = "plaza",
  [5] = "gory", [6] = "wysokie gory", [7] = "wzgorza", [8] = "las", [9] = "rownina",
  [10] = "jaskinia", [11] = "bagno", [12] = "trakt", [13] = "miasto", [14] = "wioska",
  [15] = "nieznany",
}
-- Gdzie wolno wejsc i szukac (teren otwarty). Reszta = "poza" (zaraz wracamy).
L.TEREN_DOZWOLONY = { [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [11] = true, [12] = true }
-- Rodzaje, dla ktorych o "poza" decyduje NAZWA (jak przy braku rodzaju): 14 =
-- "wioska" w mapie Mudleta (map/autosave.dat, env-17) obejmuje tez "Lesne
-- zrodelko" i inne miejsca w terenie (przeglad 20.09.2026: 205 lokacji).
L.TEREN_PO_NAZWIE = { [14] = true }
-- Uslugi z gmcp.Room.Glance.usluga, ktore znacza "budynek/miasto" (mapper.lua
-- paczki: 1 poczta, 2 kowal, 3 sklep, 4 bank, 5 tablica, 7 karczma, 8 fryzjer).
-- 6 = WODA to studnia, zrodelko, strumien - w lesie tez, i tam sie szuka.
L.USLUGA_MIEJSKA = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [7] = true, [8] = true }
-- Rodzaje "jestem w wodzie" (mapper.lua paczki: ROOM_IN_WATER / UNDER_WATER).
L.WODA = { [1] = true, [2] = true }
-- WYJSCIA NAZWANE, ktorymi wychodzi sie z wody. Lazik chodzi kierunkami, ale
-- z wody kierunku nie ma - zgloszenie 27.09.2026 (bagna w Srodziemiu: postac
-- spada z lokacji do wody, a stamtad jedyne wyjscie to "brzeg").
-- UWAGA: na Martwych Bagnach GMCP o wodzie NIE MOWI NIC (dowod w naglowku,
-- punkt 7) - to droga zapasowa, na wypadek wody, ktora jest osobna lokacja
-- (jeziora, rzeki). Pierwsza droga jest tekstowa: L.WODA_LINIE.
L.RATUNEK = { ["brzeg"] = true }
-- WODA PO TEKSCIE. Zmierzone na trzech wpadnieciach (log 2026-09-27#09-59-24):
-- wszystkie trzy brzmialy identycznie. Tonięcie boli, wiec reagujemy na
-- KAZDEJ z tych linii, nie tylko na pierwszej.
L.WODA_LINIE = "Muliste podloze pod twoimi stopami obsuwa sie"   -- do opisu w karcie
L.WODA_WYJSCIE = "brzeg"
-- Zapas, gdy GMCP nie poda rodzaju: slowa w nazwie lokacji, ktore znacza
-- "nie teren" (z nazw w logach: "W korytarzu.", "Na ulicy.", "Skup ziol.",
-- "Wnetrze zajazdu 'Kamiennego'.", "W obozie goborow.", "Grota w jaskini.").
L.NIE_TEREN = { "korytarz", "sala", "komnat", "wiez", "baszt", "mur ", "plac", "ulic", "wiosk", "ruin",
                "oboz", "jaskin", "grot", "jama", "jamie", "kopaln", "cmentarz", "sklep", "skup", "karczm",
                "gospod", "zajazd", "warsztat", "kuzni", "poczt", "wnetrz", "chat", "straznic", "kurhan",
                "w bramie", "sekretariat", "magazyn", "stajni", "swiatyni", "pokoj", "pokoik", "cela" }

-- Czasy (sekundy). Wszystkie kroki sa sterowane odpowiedziami gry; timery to
-- wylacznie odstepy i watchdogi na wypadek, gdyby odpowiedz nie przyszla.
L.PO_PRZYBYCIU_S = 0.5    -- po Glance: chwila na liste obecnych i "Za toba przybywa"
L.GLANCE_S = 2.0          -- ile czekac na Glance po Info, zanim ruszymy z tym, co mamy
L.RUCH_S = 6.0            -- brak Room.Info po kierunku = ruch sie nie udal (lag: blokada tylko na te sesje)
L.SPOZNIENIE_S = 20       -- Room.Info tak dlugo po watchdogu to jeszcze NASZ spozniony ruch, nie reczny
L.PRZYJECIE_S = 4.0       -- brak "Rozgladasz sie" po "szukaj" = ponow
L.SZUKANIE_S = 30.0       -- brak wyniku po przyjeciu = ponow (w logach 0/987 bez wyniku)
L.CISZA_S = 0.7           -- po znalezisku: tyle ciszy po ostatniej linii gry (ocen 0,1 s, sloiki 0,5 s)
L.PO_ZNALEZISKU_MIN_S = 1.2
L.PO_ZNALEZISKU_MAX_S = 8.0
L.WYMIANA_SLOIKA_S = 20.0  -- po "zbyt ciezki": sloiki biora nowy sloik z plecaka - tyle najwyzej na to czekamy
L.ZAJETY_S = 3.0          -- "W tej chwili wykonujesz inna czynnosc" -> ponow po (gra jest w czynnosci czasowej)
L.ZAJETY_MAX_S = 60       -- tyle lacznie czekamy na zajeta gre przy szukaniu (odstep rosnie: 3, 6, 12, 24 s), potem stop
L.ODSTEP_S = 0.3          -- odstep miedzy kolejnymi krokami
L.NAJEMNIK_S = 30         -- ile czekac na zgubionego najemnika
L.ZMECZENIE_S = 20        -- co ile sprawdzac zmeczenie w pauzie
L.MAX_POWTORZEN = 5
L.PO_WALCE_S = 4.0        -- po "Zabiles" / "Uspokajasz sie" tyle ciszy, zanim wrocimy do szukania
                          -- (trigger profilu "kosztownosci" wysyla wtedy cala serie komend)
L.PO_WALCE_ODLOZEN = 8    -- ile razy najwyzej odlozyc powrot, gdy gmcp.Objects mowi, ze ktos nas jeszcze bije
L.WALKA_MAX_S = 300       -- tak dlugo czekamy na koniec walki; potem stop (zamiast cichego zawieszenia)
L.MAX_RATUNKOW = 3        -- ile razy pod rzad wolno wyjsc z wody wyjsciem nazwanym, potem stop
L.WODA_PIERWSZA_S = 0.2   -- tyle po linii o wodzie idzie "brzeg" (komendy wysyla maszyna, nie trigger)
L.WODA_PONOW_S = 3.0      -- brak "Przeplywasz na brzeg." -> ponow "brzeg"
L.WODA_ZAJETY_S = 1.5     -- "brzeg" odbite ("wykonujesz inna czynnosc") -> ponow szybciej
L.WODA_PROB = 6           -- tyle prob wyjscia z wody, potem stop
L.WODA_CISZA_S = 8.0      -- tyle ciszy w wodzie = chyba jestesmy na ladzie (linia mogla umknac)
L.PO_WODZIE_S = 1.0       -- po "Przeplywasz na brzeg." tyle czekamy na GMCP i wracamy do roboty
L.PO_WODZIE_LASKA_S = 10  -- tak dlugo po wyjsciu z wody nowa lokacja to NASZ ruch, nie reczny
L.CZYNNOSC_S = 1.5        -- co tyle sprawdzamy, czy czynnosc czasowa (oprawianie, modlitwa) sie skonczyla
L.CZYNNOSC_MAX_S = 300    -- dluzej nie czekamy - idziemy mimo to (zawieszony modul nie moze nas zatrzymac na dobre)
L.MODLITWA_S = 12         -- modlitwa bez linii wyniku: po tylu sekundach uznajemy, ze juz po niej

-- ===========================================================================
-- Ustawienia (trwale) i stan
-- ===========================================================================

local ustawieniaDb = wl.baza.otworz{
  nazwa = "wllazik", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
local mapaDb = wl.baza.otworz{
  nazwa = "wllazik", tabela = "mapa",
  pola = { id = "", nazwa = "", obszar = "", rodzaj = -1, usluga = 0, wyjscia = "", krawedzie = "",
           zablokowane = "", drzwi = "", szukan = 0, znalezisk = 0, wizyt = 0, przeszukana = 0, ostatnia = 0 },
  klucz = { "id" }, indeks = { "obszar" },
}
L.mapaDb = mapaDb

L.DOMYSLNE = {
  komenda = "szukaj ziol",  -- lazik szukaj [co]
  znaleziska = 3,           -- tyle znalezisk w lokacji -> idz
  pudla = 2,                -- tyle pudel POD RZAD -> idz
  zasieg = 0,               -- max odleglosc (krokow po mapie) od startu (0 = bez limitu)
  obszar = false,           -- trzymaj sie obszaru (gmcp.Room.Info.obszar) startu
  teren = true,             -- filtr terenu z gmcp.Room.Info.rodzaj
  paprotka = true,          -- w oknie kwiatu paproci: "szukaj paprotki"
  odstep = 0,               -- minuty: lokacja przeszukana niedawniej = pomijana (0 = tylko w tym przebiegu)
  odpocznij = 4,            -- gmcp.Char.Vitals.Fatigue (0..9) <= tyle -> pauza
  hp = 4,                   -- gmcp.Char.Vitals.Hp (0..13) <= tyle -> stop
  powalce = true,           -- walka = PAUZA, po niej wracam do szukania (wyl = stop jak dawniej)
}
L.ust = {}

local function odczytajUstawienia()
  for k, v in pairs(L.DOMYSLNE) do L.ust[k] = v end
  for _, w in ipairs(ustawieniaDb:wszystko()) do
    local d = L.DOMYSLNE[w.klucz]
    if d ~= nil then
      if type(d) == "boolean" then L.ust[w.klucz] = (w.wartosc == "1")
      elseif type(d) == "number" then L.ust[w.klucz] = tonumber(w.wartosc) or d
      else L.ust[w.klucz] = w.wartosc end
    end
  end
end

function L.ustaw(klucz, wartosc)
  L.ust[klucz] = wartosc
  local tekst
  if type(wartosc) == "boolean" then tekst = wartosc and "1" or "0" else tekst = tostring(wartosc) end
  ustawieniaDb:zapisz{ klucz = klucz, wartosc = tekst }
end

odczytajUstawienia()

-- ---------------------------------------------------------------------------
-- TRYB: co lazik robi w lokacji. nil = zielarstwo (szukaj ziol). Tabela = tryb
-- zewnetrzny (modules/expowisko.lua: bicie mobow). Nie mylic z S.zadanie, ktore
-- trzyma jednorazowe zlecenie "pomin"/"wroc". Pola trybu:
--   nazwa      - do kart i diagnostyki ("exp")
--   ust        - nadpisania L.ust na czas zadania (teren, obszar, hp, odstep...)
--   wLokacji() - wolane zamiast L.zacznijSzukanie(), gdy dotarlismy na miejsce
--   walka(l)   - linia walki; true = obsluzone (bez tego lazik staje na walke)
--   juzTu(m)   - true = tej lokacji nie ruszamy w tym przebiegu (zamiast odstepu)
--   wyczerpane() - nic niezbadanego w zasiegu; true = zadanie zdecydowalo, co dalej
--   pomin()    - "lazik pomin" w tym trybie
--   stop(powod)  - lazik sie zatrzymal (NIE wolno z tego wolac L.zatrzymaj)
--   witalne(w) - { hp, mana, zmeczenie } z Char.Vitals, ZANIM lazik zareaguje
--                na prog "hp"; true = tryb przejal reakcje i lazik NIE staje
--                (expowisko: odwrot i leczenie zamiast stopu)
--   ruchOdrzucony(powod, kierunek) - gra odmowila ruchu, a trasa po mapie nie
--                pomogla; true = tryb zdecydowal, co dalej (expowisko: mob
--                zablokowal droge ucieczki, probujemy innym wyjsciem)
--   przybycie(id, m) - dotarlismy do lokacji; true = tryb przejmuje i naMiejscu
--                nie robi NIC wiecej (ani juzTu, ani terenu, ani wLokacji)
--   doszlo(cel) - dotarlismy trasa zlecona przez L.zaprowadz(cel)
--   wartoZostac(id, m) - lazik tylko PRZECHODZI (trasa, lokacja odwiedzona albo
--                swiezo wyczyszczona); true = tryb ma tu robote, trasa idzie do
--                kosza i wolamy wLokacji (expowisko: Moria odradza moby -
--                zgloszenie 02.10.2026 "omija lokacje, na ktorych sa wrogowie")
--   przedRuchem() - ostatnia chwila przed ruchem z L.wybierz; true = tryb
--                zostaje w lokacji i lazik wola wLokacji (expowisko: zasadzka
--                po walce, mob, ktory przyszedl w trakcie oprawiania cial)
-- Trybu nie wolno zmieniac w trakcie przebiegu - ustawia go L.start.
L.tryb = nil

-- Ustawienie z nadpisaniem trybu. Czytaj TAK kazde ustawienie, ktore ma
-- znaczyc co innego przy bicie mobow niz przy zbieraniu ziol (teren, obszar,
-- progi zdrowia, odstep, zasieg). Zapis idzie zawsze do L.ust (L.ustaw).
function L.u(klucz)
  local t = L.tryb
  if t and t.ust and t.ust[klucz] ~= nil then return t.ust[klucz] end
  return L.ust[klucz]
end

local function nowyStan()
  return {
    aktywny = false,
    faza = "spoczynek",   -- spoczynek | przybycie | szukanie | po-znalezisku | wybor | ruch | powrot | pauza
    tutaj = { id = "", nazwa = "", obszar = "", rodzaj = nil, wyjscia = {}, drzwi = {}, usluga = 0, glance = false },
    start = nil,          -- { id, nazwa, obszar }
    ostatniKierunek = nil, -- ktorym kierunkiem weszlismy do biezacej lokacji
    odwiedzone = {},      -- id -> true: przeszukane (albo pominiete) w tym przebiegu
    skonczony = nil,      -- true: przebieg zakonczyl "przeszukalem wszystko" - start = NOWY przebieg
    szukanie = { znaleziska = 0, pudla = 0, proby = 0, przyjete = false, powtorzen = 0, komenda = "" },
    ruch = nil,           -- { kierunek, zId, powrot, cel, powtorzen }
    trasa = nil,          -- lista kierunkow do przejscia (lazik wroc)
    pierwszy = nil,       -- kierunek podany przy "lazik start [kierunek]"
    zgubiony = nil,       -- { imie, od }
    walkaStan = nil,      -- { od, ostatnia, linia, dalej, zabitych, odlozen } - pauza na walke
    woda = nil,           -- { od, ostatnia, prob, odbitych, wracamDo } - toniemy, wysylamy tylko "brzeg"
    poWodzie = nil,       -- kiedy wyszlismy z wody (GMCP moze dogonic tekst)
    bezKomendy = nil,     -- przybycie bez naszej komendy (reczny ruch albo wpadniecie do wody)
    ratunkow = nil,       -- ile razy pod rzad wychodzilismy wyjsciem nazwanym z wody
    czynnosc = nil,       -- { od, co, dalej, mimo } - czekamy, az postac skonczy czynnosc czasowa
    modlitwa = nil,       -- kiedy zaczela sie modlitwa/zaklecie (linia gry); nil = nic nie rzucamy
    witalne = { hp = nil, mana = nil, zmeczenie = nil },
    zmeczony = false,
    powod = "",
    od = nil,             -- os.time() startu przebiegu
    zdarzenia = {},
  }
end
L.stan = nowyStan()
L.mapa = {}     -- id -> wpis (patrz L.lokacja)
L.licznik = { lokacji = 0, szukan = 0, znalezisk = 0, kwiatow = 0, pudel = 0, ruchow = 0, powrotow = 0,
              zablokowanych = 0, zajetych = 0, poza = 0, stopow = 0, pauz = 0, walk = 0, wody = 0 }

function L.teraz() return os.time() end     -- podmieniane w testach (sztuczny zegar)
local function teraz() return L.teraz() end

-- ===========================================================================
-- Wypisy
-- ===========================================================================

local function prefiks()
  return "\n" .. W.kz("ozdoba") .. "(lazik)<reset> "
end
local function info(tekst) cecho(prefiks() .. tekst .. "\n") end
local function cicho(tekst) cecho(prefiks() .. W.kz("drugoplan") .. tekst .. "<reset>\n") end
local function blad(tekst) cecho(prefiks() .. W.kz("zle") .. tekst .. "<reset>\n") end
local function dobrze(tekst) cecho(prefiks() .. W.kz("dobrze") .. tekst .. "<reset>\n") end

function L.zdarzenie(tekst)
  local z = L.stan.zdarzenia
  z[#z + 1] = os.date("%H:%M:%S") .. " " .. tekst
  while #z > 20 do table.remove(z, 1) end
end

-- ===========================================================================
-- Wysylanie i timery
-- ===========================================================================

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda)
  return true
end
L.wyslij = wyslij     -- podmieniane w testach

-- Jeden timer na nazwe ("krok", "watchdog", "cisza", "maks"). Ponowne
-- zaplanowanie ubija poprzedni. ID trafia do wl.ids.timers (sprzatanie przy
-- reload) i jest z niego zdejmowane po odpaleniu/ubiciu, zeby lista nie rosla
-- o wpis na kazdy krok lazika.
local timery = {}

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

function L.skasuj(nazwa)
  local id = timery[nazwa]
  if id then
    -- killTimer chce ID jako STRING (CoreMudlet.lua 4.19.1); liczba nic nie ubija.
    pcall(killTimer, tostring(id))
    zapomnijTimer(id)
    timery[nazwa] = nil
  end
end

function L.zaplanuj(nazwa, sekundy, fn)
  L.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then fn(); return end
  local id
  id = t(sekundy, function()
    -- odpala tylko, gdy nadal jest biezacym timerem tej nazwy (stary, ktorego
    -- killTimer nie zdazyl ubic, milczy)
    if timery[nazwa] ~= id then return end
    zapomnijTimer(id)
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end

function L.skasujWszystko()
  for nazwa in pairs(timery) do L.skasuj(nazwa) end
end

-- ===========================================================================
-- Mapa (trwala)
-- ===========================================================================

local function zlacz(lista, sep) return table.concat(lista, sep or ",") end
local function podziel(s, sep)
  local out = {}
  for cz in tostring(s or ""):gmatch("[^" .. (sep or ",") .. "]+") do out[#out + 1] = cz end
  return out
end
local function zbiorDoTekstu(zbior)
  local lista = {}
  for k, v in pairs(zbior) do if v then lista[#lista + 1] = k end end
  table.sort(lista)
  return zlacz(lista)
end
local function tekstDoZbioru(s)
  local z = {}
  for _, k in ipairs(podziel(s)) do z[k] = true end
  return z
end
local function krawedzieDoTekstu(kr)
  local lista = {}
  for k, v in pairs(kr) do lista[#lista + 1] = k .. "=" .. v end
  table.sort(lista)
  return zlacz(lista, ";")
end
local function tekstDoKrawedzi(s)
  local kr = {}
  for _, para in ipairs(podziel(s, ";")) do
    local k, v = para:match("^([^=]+)=(.+)$")
    if k then kr[k] = v end
  end
  return kr
end

local function nowyWpis(id)
  return { id = id, nazwa = "", obszar = "", rodzaj = nil, usluga = 0, wyjscia = {}, krawedzie = {},
           zablokowane = {},        -- trwale: gra powiedziala, ze tedy sie nie da (brak wyjscia, zarosla, przepasc)
           chwilowe = {},           -- tylko ta sesja: brama zamknieta, mob zagradza, watchdog (lag)
           drzwi = {},              -- kierunki z zamknietymi drzwiami (Glance.drzwi) przy ostatniej wizycie
           poza = "",               -- liczone na zywo z rodzaj/usluga/nazwa/obszar (L.pozaMapy), nie z bazy
           szukan = 0, znalezisk = 0, wizyt = 0, przeszukana = 0, ostatnia = 0 }
end

function L.lokacja(id)
  local m = L.mapa[id]
  if not m then m = nowyWpis(id); L.mapa[id] = m end
  return m
end

function L.zapiszLokacje(id)
  local m = L.mapa[id]
  if not m then return end
  mapaDb:zapisz{
    id = m.id, nazwa = m.nazwa, obszar = m.obszar, rodzaj = m.rodzaj or -1, usluga = m.usluga or 0,
    wyjscia = zlacz(m.wyjscia), krawedzie = krawedzieDoTekstu(m.krawedzie),
    zablokowane = zbiorDoTekstu(m.zablokowane), drzwi = zbiorDoTekstu(m.drzwi),
    szukan = m.szukan, znalezisk = m.znalezisk, wizyt = m.wizyt, przeszukana = m.przeszukana, ostatnia = m.ostatnia,
  }
end

function L.wczytajMape()
  L.mapa = {}
  for _, w in ipairs(mapaDb:wszystko()) do
    local m = nowyWpis(tostring(w.id))
    m.nazwa, m.obszar = tostring(w.nazwa or ""), tostring(w.obszar or "")
    m.rodzaj = tonumber(w.rodzaj); if m.rodzaj and m.rodzaj < 0 then m.rodzaj = nil end
    m.wyjscia = podziel(w.wyjscia)
    m.krawedzie = tekstDoKrawedzi(w.krawedzie)
    m.zablokowane = tekstDoZbioru(w.zablokowane)
    m.drzwi = tekstDoZbioru(w.drzwi)
    m.usluga = tonumber(w.usluga) or 0
    m.szukan, m.znalezisk, m.wizyt = tonumber(w.szukan) or 0, tonumber(w.znalezisk) or 0, tonumber(w.wizyt) or 0
    m.przeszukana, m.ostatnia = tonumber(w.przeszukana) or 0, tonumber(w.ostatnia) or 0
    L.mapa[m.id] = m
  end
end

function L.ileNaMapie()
  local n = 0
  for _ in pairs(L.mapa) do n = n + 1 end
  return n
end

-- Najkrotsza droga po ZNANYCH krawedziach (BFS). Zwraca liste kierunkow albo nil.
function L.sciezka(od, do_)
  if od == do_ then return {} end
  local poprzednik, kolejka, i = { [od] = { id = nil } }, { od }, 1
  while i <= #kolejka do
    local id = kolejka[i]; i = i + 1
    local m = L.mapa[id]
    if m then
      for kierunek, cel in pairs(m.krawedzie) do
        if not m.zablokowane[kierunek] and not m.chwilowe[kierunek] and not poprzednik[cel] then
          poprzednik[cel] = { id = id, kierunek = kierunek }
          if cel == do_ then
            local droga = {}
            local x = cel
            while poprzednik[x].id do
              table.insert(droga, 1, poprzednik[x].kierunek)
              x = poprzednik[x].id
            end
            return droga
          end
          kolejka[#kolejka + 1] = cel
        end
      end
    end
  end
  return nil
end

-- ===========================================================================
-- Lokacja z GMCP
-- ===========================================================================

local function tabela(x) return type(x) == "table" and x or {} end

-- Czy lokacja o tych cechach to teren, po ktorym chodzimy. Zwraca powod
-- ("miasto", "usluga", "inny obszar") albo nil, gdy wolno.
-- Czy wpis MAPY to "nie teren" - liczone na zywo (ustawienia moga sie zmienic).
function L.pozaMapy(m)
  if not m then return nil end
  return L.pozaTerenem{ obszar = m.obszar, usluga = m.usluga, rodzaj = m.rodzaj, nazwa = m.nazwa }
end

function L.pozaTerenem(t)
  if L.u("obszar") and L.stan.start and L.stan.start.obszar ~= "" and t.obszar ~= "" and t.obszar ~= L.stan.start.obszar then
    return "inny obszar: " .. t.obszar
  end
  if L.USLUGA_MIEJSKA[tonumber(t.usluga) or 0] then return "usluga (miasto)" end
  if L.u("teren") then
    if t.rodzaj ~= nil and not L.TEREN_PO_NAZWIE[t.rodzaj] then
      if not L.TEREN_DOZWOLONY[t.rodzaj] then return "teren: " .. (L.TEREN[t.rodzaj] or tostring(t.rodzaj)) end
    else
      local n = txt.norm(t.nazwa or "")
      for _, s in ipairs(L.NIE_TEREN) do
        if n:find(s, 1, true) then return "nazwa: " .. s end
      end
    end
  end
  return nil
end

function L.lokacjaInfo(info)
  info = tabela(info)
  local id = tostring(info.id or "")
  if id == "" then return end
  local T = L.stan.tutaj
  local nowa = id ~= T.id
  if nowa then
    T.id, T.nazwa, T.wyjscia, T.drzwi, T.usluga, T.glance = id, "", {}, {}, 0, false
    T.rodzaj = nil
  end
  if info.obszar ~= nil then T.obszar = tostring(info.obszar) end
  if info.rodzaj ~= nil then T.rodzaj = tonumber(info.rodzaj) end
  if info.idprev ~= nil then T.idprev = tostring(info.idprev) end
  if nowa then L.przybycie(id) end
end

function L.lokacjaGlance(glance)
  glance = tabela(glance)
  local id = tostring(glance.id or "")
  local T = L.stan.tutaj
  if id ~= "" and id ~= T.id then
    -- Glance bez Info: nie powinno sie zdarzyc, ale wtedy Glance robi za Info.
    L.lokacjaInfo({ id = id })
  end
  if glance.nazwa ~= nil then T.nazwa = txt.clean(tostring(glance.nazwa)) end
  if glance.wyjscia ~= nil then
    T.wyjscia = {}
    for _, w in ipairs(tabela(glance.wyjscia)) do T.wyjscia[#T.wyjscia + 1] = txt.norm(w) end
  end
  if glance.drzwi ~= nil then T.drzwi = tabela(glance.drzwi) end
  if glance.usluga ~= nil then T.usluga = tonumber(glance.usluga) or 0 end
  T.glance = true
  -- Glance spozniony (naMiejscu juz bylo): dopisz wyjscia/nazwe/drzwi do mapy
  if L.stan.aktywny and L.stan.faza ~= "przybycie" and L.mapa[T.id] then
    L.uzupelnijMape(L.mapa[T.id])
    L.zapiszLokacje(T.id)
  end
  L.poGlance()
end

-- Odczyt biezacej lokacji wprost z tabeli gmcp (przy starcie / po reload).
function L.odczytajGmcp()
  local g = rawget(_G, "gmcp")
  local info = g and g.Room and g.Room.Info
  local glance = g and g.Room and g.Room.Glance
  if type(info) ~= "table" then return false end
  local byloAktywne = L.stan.aktywny
  L.stan.aktywny = false           -- odczyt nie jest przybyciem
  L.lokacjaInfo(info)
  if type(glance) == "table" and tostring(glance.id or "") == L.stan.tutaj.id then L.lokacjaGlance(glance) end
  L.stan.aktywny = byloAktywne
  return L.stan.tutaj.id ~= ""
end

-- Zamkniete drzwi w tym kierunku (gmcp.Room.Glance.drzwi: {kierunek, stan}, 0 = zamkniete).
function L.drzwiZamkniete(pelna)
  for _, d in ipairs(L.stan.tutaj.drzwi) do
    if type(d) == "table" and txt.norm(d[1]) == pelna and tonumber(d[2]) == 0 then return true end
  end
  return false
end

-- Wyjscia-kierunki biezacej lokacji jako skroty, w kolejnosci z gry.
function L.kierunkiTutaj()
  local out = {}
  local T = L.stan.tutaj
  local wyjscia = T.wyjscia
  local m = L.mapa[T.id]
  if #wyjscia == 0 and m and #m.wyjscia > 0 then
    -- Glance nie przyszedl: wyjscia z ostatniej wizyty (mapa)
    for _, w in ipairs(m.wyjscia) do
      local s = L.KIERUNKI[w]
      if s and not m.drzwi[s] then out[#out + 1] = s end
    end
    return out
  end
  for _, w in ipairs(wyjscia) do
    local s = L.KIERUNKI[w]
    if s and not L.drzwiZamkniete(w) then out[#out + 1] = s end
  end
  return out
end

-- Wszystkie wyjscia biezacej lokacji (pelne nazwy) - z Glance, a gdy nie
-- przyszedl, z ostatniej wizyty (mapa). Tak samo jak L.kierunkiTutaj, tylko
-- bez odsiewania nazwanych.
function L.wyjsciaTutaj()
  local T = L.stan.tutaj
  if #T.wyjscia > 0 then return T.wyjscia end
  local m = L.mapa[T.id]
  return (m and m.wyjscia) or {}
end

-- WODA: wyjscie, ktorym wychodzi sie z wody. Trzy sposoby, od najpewniejszego:
--   1. wyjscie o nazwie z L.RATUNEK ("brzeg" - tak mowi uzytkownik);
--   2. wyjscie NAZWANE, w ktorego nazwie siedzi ten rdzen ("na brzeg");
--   3. lokacja jest woda wg GMCP (rodzaj 1/2) i ma DOKLADNIE jedno wyjscie
--      nazwane - wtedy nie ma z czego wybierac, cokolwiek gra je nazwala.
-- W 1 i 2 rodzaju nie wymagamy, bo gra daje takie wyjscie wlasnie w wodzie:
-- w 1768 lokacjach mapy lazika nie ma ANI JEDNEJ z wyjsciem "brzeg", a rodzaju
-- tej lokacji nie widzielismy jeszcze ani razu. Zwraca nazwe wyjscia albo nil.
function L.wyjscieZWody()
  local nazwane = {}
  for _, w in ipairs(L.wyjsciaTutaj()) do
    if L.RATUNEK[w] then return w end
    if not L.KIERUNKI[w] then nazwane[#nazwane + 1] = w end
  end
  for _, w in ipairs(nazwane) do
    for rdzen in pairs(L.RATUNEK) do
      if w:find(rdzen, 1, true) then return w end
    end
  end
  if L.WODA[L.stan.tutaj.rodzaj or -1] and #nazwane == 1 then return nazwane[1] end
  return nil
end

-- Cechy biezacej lokacji (z GMCP) do wpisu mapy - bez liczenia wizyty.
function L.uzupelnijMape(m)
  local T = L.stan.tutaj
  if T.nazwa ~= "" then m.nazwa = T.nazwa end
  if T.obszar ~= "" then m.obszar = T.obszar end
  if T.rodzaj ~= nil then m.rodzaj = T.rodzaj end
  if #T.wyjscia > 0 then m.wyjscia = T.wyjscia end
  m.usluga = tonumber(T.usluga) or 0
  if T.glance then
    m.drzwi = {}
    for _, w in ipairs(T.wyjscia) do
      local sk = L.KIERUNKI[w]
      if sk and L.drzwiZamkniete(w) then m.drzwi[sk] = true end
    end
  end
  m.poza = L.pozaMapy(m) or ""
  return m
end

-- Zapis biezacej lokacji do mapy (po przybyciu / przy starcie).
function L.zapamietajTutaj()
  local T = L.stan.tutaj
  if T.id == "" then return nil end
  local m = L.lokacja(T.id)
  if T.nazwa ~= "" then m.nazwa = T.nazwa end
  if T.obszar ~= "" then m.obszar = T.obszar end
  if T.rodzaj ~= nil then m.rodzaj = T.rodzaj end
  if #T.wyjscia > 0 then m.wyjscia = T.wyjscia end
  m.usluga = tonumber(T.usluga) or 0
  if T.glance then
    m.drzwi = {}
    for _, w in ipairs(T.wyjscia) do
      local sk = L.KIERUNKI[w]
      if sk and L.drzwiZamkniete(w) then m.drzwi[sk] = true end
    end
  end
  m.poza = L.pozaMapy(m) or ""
  m.wizyt = m.wizyt + 1
  m.ostatnia = teraz()
  return m
end

-- ===========================================================================
-- Maszyna stanow
-- ===========================================================================

local function ustawFaze(f)
  L.stan.faza = f
end

-- Czy przybycie do 'id' moglo byc ruchem z 'zId': gmcp.Room.Info.idprev (gdy
-- serwer go podal) musi wskazywac zId, a cel nie moze byc ta sama lokacja.
function L.zTamtad(zId, id)
  if id == zId then return false end
  local prev = L.stan.tutaj.idprev or ""
  if prev ~= "" and prev ~= zId then return false end
  return true
end

-- Nowe id lokacji (gmcp.Room.Info).
function L.przybycie(id)
  local S = L.stan
  if not S.aktywny then
    -- ruch wyslany tuz przed stopem (albo uznany za nieudany przez watchdog
    -- tuz przed stopem) doszedl do skutku: zapisz krawedz i miejsce
    -- zatrzymania, zeby 'lazik start' wznowil ten sam przebieg
    local r = S.ruchWLocie or S.spoznionyRuch
    if r and (teraz() - r.czas) <= L.SPOZNIENIE_S and L.zTamtad(r.zId, id) then
      local m = L.lokacja(r.zId)
      m.krawedzie[r.kierunek] = id
      m.chwilowe[r.kierunek] = nil
      L.zapiszLokacje(r.zId)
      S.zatrzymanyW = id
      L.zdarzenie("przybycie po stopie: " .. r.kierunek .. " -> " .. id:sub(1, 12))
    end
    S.ruchWLocie, S.spoznionyRuch = nil, nil
    return
  end
  local r = S.ruch
  local spozniony = nil
  if S.faza ~= "ruch" and S.faza ~= "powrot" then
    -- Room.Info tuz po watchdogu ruchu: to nasz spozniony ruch (lag), nie
    -- reczny - odblokuj kierunek i przyjmij jak zwykle przybycie
    local sp = S.spoznionyRuch
    if sp and (teraz() - sp.czas) <= L.SPOZNIENIE_S and L.zTamtad(sp.zId, id) then
      spozniony = sp
      r = sp
      L.lokacja(sp.zId).chwilowe[sp.kierunek] = nil
      L.zdarzenie("spozniony Room.Info po watchdogu - to jednak nasz ruch " .. sp.kierunek)
    end
  end
  S.spoznionyRuch = nil
  if S.faza == "ruch" or S.faza == "powrot" or spozniony then
    S.ruch = nil
    L.skasuj("watchdog")
    if r and r.bezKrawedzi then
      -- ruch bez kierunku (panika): nie ma czego zapisac w mapie
      S.ostatniRuch, S.ostatniKierunek = nil, nil
    elseif r then
      local m = L.lokacja(r.zId)
      m.krawedzie[r.kierunek] = id
      L.zapiszLokacje(r.zId)
      -- krawedz powrotna od razu, domniemana (wyjscie w przeciwna strone
      -- prowadzi tam, skad przyszlismy - norma w MUD-ach): gdyby Glance nie
      -- przyszedl, mapa i tak zna droge wstecz. Falszywa (wyjscie
      -- jednokierunkowe) skasuje odmowa gry w ruchNieudany. naMiejscu
      -- potwierdza ja z listy wyjsc.
      local wstecz = L.ODWROTNE[r.kierunek]
      local nm = L.lokacja(id)
      if wstecz and nm.krawedzie[wstecz] == nil then nm.krawedzie[wstecz] = r.zId end
      S.ostatniRuch = r
      S.ostatniKierunek = r.kierunek
      if r.cel and r.cel ~= id then
        L.zdarzenie("ruch trafil do innej lokacji niz mapa obiecywala")
        if S.trasa then
          -- trasa po mapie: przelicz od miejsca, w ktorym naprawde jestesmy
          local droga = S.trasaCel and L.sciezka(id, S.trasaCel)
          if droga then S.trasa = droga else S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil end
        end
      end
    end
    ustawFaze("przybycie")
    L.zdarzenie("przybycie " .. id:sub(1, 12))
    -- Glance zwykle przychodzi tuz po Info; gdyby nie - ruszamy z tym, co mamy.
    L.zaplanuj("krok", L.GLANCE_S, function() L.naMiejscu() end)
  else
    -- Ruch bez naszej komendy: gracz poszedl sam, panika, teleport - albo
    -- ziemia usunela sie pod nogami i WPADLISMY DO WODY (bagna w Srodziemiu).
    -- Z wody wychodzi sie wyjsciem nazwanym ("brzeg"), a wyjscia przychodza
    -- dopiero z Glance - dlatego decyzja (wyjdz albo stan) jest w naMiejscu,
    -- o te pol sekundy pozniej, a nie tutaj.
    -- Toniemy: lokacja moze sie zmienic (albo i nie - na Martwych Bagnach GMCP
    -- nie drgnal), ale to nie reczny ruch gracza. Wyjscie z wody prowadzi
    -- L.woda po tekscie; tutaj nie ma nic do roboty.
    if S.woda then
      L.zdarzenie("nowa lokacja w wodzie " .. id:sub(1, 12))
      return
    end
    -- Chwile po wyjsciu z wody GMCP moze dogonic tekst ("Przeplywasz na brzeg."
    -- pada przed Room.Info): to nadal nasz ruch, nie reczny.
    if S.poWodzie and (teraz() - S.poWodzie) <= L.PO_WODZIE_LASKA_S then
      S.poWodzie = nil
      L.zdarzenie("GMCP dogonilo wyjscie z wody " .. id:sub(1, 12))
      ustawFaze("przybycie")
      L.zaplanuj("krok", L.GLANCE_S, function() L.naMiejscu() end)
      return
    end
    if S.walkaStan then
      -- walka zostala w poprzedniej lokacji (spadniecie do wody, panika,
      -- teleport); mob, ktory za nami pobiegl, i tak odezwie sie nowa linia
      S.walkaStan = nil
      L.skasuj("walka"); L.skasuj("po-walce")
    end
    S.bezKomendy = true
    ustawFaze("przybycie")
    L.zdarzenie("przybycie bez mojej komendy " .. id:sub(1, 12))
    L.zaplanuj("krok", L.GLANCE_S, function() L.naMiejscu() end)
  end
end

function L.poGlance()
  local S = L.stan
  if not S.aktywny then return end
  if S.faza == "przybycie" then
    L.zaplanuj("krok", L.PO_PRZYBYCIU_S, function() L.naMiejscu() end)
  end
end

-- Wywolywane po dotarciu (Glance + chwila) albo przy starcie. Decyduje,
-- co robic w tej lokacji.
function L.naMiejscu()
  local S = L.stan
  if not S.aktywny then return end
  if S.faza ~= "przybycie" then return end
  local T = S.tutaj

  -- Przybycie BEZ naszej komendy (L.przybycie): gracz poszedl sam, teleport -
  -- albo wpadlismy do wody. Jedyne, co robimy sami, to wyjscie z wody; reszta
  -- to stop jak dawniej. Sprawdzamy to pierwsze, przed czekaniem na najemnika
  -- i przed zapisem wizyty - dla recznego ruchu gracza nie ma co robic.
  if S.bezKomendy then
    S.bezKomendy = nil
    if S.woda then return end        -- toniemy: wyjscie prowadzi L.woda po tekscie
    local ratunek = L.wyjscieZWody()
    if ratunek then
      L.zapamietajTutaj()
      return L.naBrzeg(ratunek)
    end
    return L.zatrzymaj("ruszyles sam (nowa lokacja bez mojej komendy) - 'lazik start' wznawia stad")
  end

  -- zgubiony najemnik: poczekaj, az dobiegnie (linia "X wbiega lekko zdyszany")
  -- - ale nie w budynku/miescie, skad i tak zaraz wracamy
  if S.zgubiony and L.pozaTerenem(T) then S.zgubiony = nil end
  if S.zgubiony then
    if teraz() - S.zgubiony.od < L.NAJEMNIK_S then
      if not S.zgubiony.oglaszane then
        S.zgubiony.oglaszane = true
        cicho("zgubiony " .. S.zgubiony.imie .. " - czekam, az dobiegnie")
      end
      L.zaplanuj("krok", 1, function() L.naMiejscu() end)
      return
    end
    cicho("najemnik " .. S.zgubiony.imie .. " nie dobiegl w " .. L.NAJEMNIK_S .. " s - ide dalej")
    S.zgubiony = nil
  end

  local m = L.zapamietajTutaj()
  if not m then return L.zatrzymaj("nie znam lokacji (brak GMCP)") end

  -- krawedz powrotna: jesli nowa lokacja ma wyjscie w przeciwna strone
  local r = S.ostatniRuch
  if r then
    -- zalozenie: wyjscie w przeciwna strone prowadzi tam, skad przyszlismy
    -- (norma w MUD-ach) - ale tylko, gdy nic pewniejszego nie wiemy
    local wstecz = L.ODWROTNE[r.kierunek]
    for _, s in ipairs(L.kierunkiTutaj()) do
      if s == wstecz and m.krawedzie[wstecz] == nil then m.krawedzie[wstecz] = r.zId end
    end
    S.ostatniRuch = nil
  end

  -- Tryb moze prowadzic wlasna sprawe, w ktorej to ON decyduje, co znaczy
  -- przybycie (expowisko: odwrot z walki - uciekamy WLASNIE do lokacji, ktora
  -- sami przed chwila wyczyscilismy, a zwykla sciezka naMiejscu odbilaby ja
  -- przez juzTu i odwrot zamienilby sie w zwykle chodzenie).
  if L.tryb and type(L.tryb.przybycie) == "function" then
    local ok, przejal = pcall(L.tryb.przybycie, T.id, m)
    if ok and przejal == true then L.zapiszLokacje(T.id); return true end
  end

  -- WODA: wyjscie "brzeg" - wychodzimy nim, nie pytajac o teren ani o to, czy
  -- tu bylismy. W wodzie nie ma czego szukac, a kierunku stad nie ma.
  local ratunek = L.wyjscieZWody()
  if ratunek then return L.naBrzeg(ratunek) end
  S.ratunkow = nil

  -- zadanie zlecone w drodze: lazik wroc / lazik pomin
  if S.zadanie == "wroc" then
    S.zadanie = nil
    L.zapiszLokacje(T.id)
    S.aktywny = false
    return L.wroc()
  end

  local powod = L.pozaTerenem(T)
  -- Tryb ma robote w lokacji, przez ktora tylko przechodzimy (expowisko:
  -- w Morii moby odradzaja sie i wedruja - log 2026-10-02#08-35-07: "wracam
  -- 10 kroki" przez osiem lokacji z hobgoblinami bez jednego ciosu). Wtedy
  -- trasa idzie do kosza, a po robocie tryb sam powie L.dalej i wybierzemy
  -- droge od nowa. "lazik wroc" (trasa "wroc") gracz zlecil wprost - jej nie
  -- przerywamy; lokacji "poza" (inny obszar) tez nie.
  -- Pytamy TYLKO wtedy, gdy lazik zamierza przejsc bez zatrzymania: lokacja
  -- odwiedzona w tym przebiegu albo trasa trybu (powrot po odwrocie). Swieza
  -- lokacja i tak trafi do wLokacji; lokacje "wyczyszczona niedawno" tryb
  -- ocenia sam w juzTu.
  local tylkoPrzejscie = S.odwiedzone[T.id] or (S.trasa ~= nil and S.trasaPoCzym == "tryb")
  local zostaje = false
  if tylkoPrzejscie and not powod and S.trasaPoCzym ~= "wroc"
     and L.tryb and type(L.tryb.wartoZostac) == "function" then
    local ok, w = pcall(L.tryb.wartoZostac, T.id, m)
    zostaje = (ok and w == true)
  end
  if zostaje and S.trasa then
    L.zdarzenie("trasa przerwana - tryb ma robote w " .. tostring(T.id):sub(1, 12))
    S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
  end
  if S.trasa and (S.trasaPoCzym == "wroc" or S.trasaPoCzym == "tryb" or S.odwiedzone[T.id] or powod) then
    -- w drodze (wroc / do najblizszej niezbadanej): przez znane lokacje bez szukania
    L.zapiszLokacje(T.id)
    return L.idzTrasa()
  end
  if S.trasa then
    -- po drodze trafilismy na lokacje z POPRZEDNIEGO przebiegu (mapa ja zna,
    -- ale w tym przebiegu nie byla szukana) - szukamy tu, trasa do wyrzucenia
    S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
  end

  if powod then
    m.poza = powod
    S.odwiedzone[T.id] = true
    L.licznik.poza = L.licznik.poza + 1
    L.zapiszLokacje(T.id)
    cicho("to nie teren (" .. powod .. ") - wracam")
    return L.wybierz()
  end
  m.poza = ""

  local juz = S.odwiedzone[T.id]
  if zostaje then
    juz = false                     -- odwiedzona, ale znow jest robota (patrz wyzej)
  elseif not juz and L.tryb and L.tryb.juzTu then
    -- tryb ma wlasny znacznik "bylem tu niedawno" (expowisko: kiedy wyczyszczone)
    local powod = L.tryb.juzTu(T.id, m)
    if powod then
      juz = true
      S.odwiedzone[T.id] = true
      cicho(tostring(powod))
    end
  elseif not juz and L.u("odstep") > 0 and m.przeszukana > 0 and (teraz() - m.przeszukana) < L.u("odstep") * 60 then
    juz = true
    S.odwiedzone[T.id] = true
    cicho("przeszukana " .. math.floor((teraz() - m.przeszukana) / 60) .. " min temu - pomijam")
  end
  if not juz and S.zadanie == "pomin" then
    S.zadanie = nil
    juz = true
    S.odwiedzone[T.id] = true
    cicho("pomijam (na Twoje zadanie)")
  end
  L.zapiszLokacje(T.id)
  if juz then return L.wybierz() end
  L.licznik.lokacji = L.licznik.lokacji + 1
  if L.tryb and L.tryb.wLokacji then return L.tryb.wLokacji() end
  return L.zacznijSzukanie()
end

-- WYJSCIE Z WODY wyjsciem NAZWANYM ("brzeg"). Lokacje znaczymy jako zrobiona:
-- bez tego DFS wroclby tu za chwile (krawedz z brzegu prowadzi z powrotem)
-- i krecilibysmy sie w kolko woda-brzeg-woda. Trase po mapie kasujemy - po
-- wpadnieciu do wody jest nie do uzytku, a naMiejscu policzy nowa.
function L.naBrzeg(wyjscie)
  local S = L.stan
  if not S.aktywny then return false end
  local m = L.lokacja(S.tutaj.id)
  S.odwiedzone[S.tutaj.id] = true
  m.poza = "woda"
  L.zapiszLokacje(S.tutaj.id)
  S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
  S.ratunkow = (S.ratunkow or 0) + 1
  if S.ratunkow > L.MAX_RATUNKOW then
    return L.zatrzymaj("nie moge wyjsc z wody (" .. S.ratunkow .. " x '" .. wyjscie
                       .. "') - wyjdz recznie i 'lazik start'")
  end
  L.licznik.wody = L.licznik.wody + 1
  info(W.kz("uwaga") .. "woda<reset> - wychodze wyjsciem '" .. wyjscie .. "'")
  L.zdarzenie("woda -> " .. wyjscie)
  return L.idz(wyjscie, true, m.krawedzie[wyjscie])
end

-- "skonczylem w tej lokacji, idz dalej" - dla trybu zewnetrznego (expowisko).
-- Odpowiednik L.oznaczPrzeszukana() + L.wybierz() z gala zielarskiej, ale bez
-- licznikow i tekstu o znaleziskach (tryb wypisuje swoje).
function L.dalej(powod)
  local S = L.stan
  if not S.aktywny then return false end
  L.skasuj("watchdog"); L.skasuj("cisza"); L.skasuj("maks"); L.skasuj("min")
  S.odwiedzone[S.tutaj.id] = true
  L.zapiszLokacje(S.tutaj.id)
  if powod and powod ~= "" then cicho(powod) end
  if S.zadanie == "wroc" then
    S.zadanie = nil
    S.aktywny = false
    return L.wroc()
  end
  ustawFaze("wybor")
  L.zaplanuj("krok", L.ODSTEP_S, L.wybierz)
  return true
end

-- Bramka przed kazdym krokiem: walka i zmeczenie. Faze ustawia bramka, nie
-- ten, kto ja wolal - inaczej "walka" zaraz po niej zmienilaby sie w "pauza".
function L.wolnoDzialac(dalej)
  local S = L.stan
  -- Toniemy: jedyna komenda, jaka teraz wolno wyslac, to "brzeg" (L.wyjdzZWody).
  -- Maszyne wznawia "Przeplywasz na brzeg." (L.naBrzegu), nie ten timer -
  -- dlatego tu nic nie planujemy.
  if S.woda then return false end
  -- Walka zaczela sie, gdy cos bylo w toku (szukanie, ruch): pauza zaczyna sie
  -- tutaj, przed pierwsza komenda, ktora poszlaby do gry. 'dalej' to dokladnie
  -- ten krok, od ktorego wznowimy po walce.
  if S.walkaStan then
    L.pauzaWalki(nil, dalej)
    return false
  end
  if S.zmeczony then
    if not S.pauzaOglaszana then
      S.pauzaOglaszana = true
      L.licznik.pauz = L.licznik.pauz + 1
      info(W.kz("uwaga") .. "zmeczenie " .. tostring(S.witalne.zmeczenie) .. "/9 - czekam, az odpoczniesz<reset>")
    end
    ustawFaze("pauza")
    L.zaplanuj("krok", L.ZMECZENIE_S, dalej)
    return false
  end
  S.pauzaOglaszana = false
  return true
end

-- CZYNNOSC CZASOWA W TOKU (punkt 8 w naglowku). Zwraca jej opis albo nil.
-- Pytamy modul lowiectwa (oprawia albo czeka z oprawianiem do konca walki)
-- i patrzymy, czy gra nie jest w srodku modlitwy (L.modlitwaStart z linii gry).
function L.czynnoscWToku()
  local Lw = rawget(wl, "lowiectwo")
  if type(Lw) == "table" and type(Lw.zajete) == "function" then
    local ok, co = pcall(Lw.zajete)
    if ok and co then return co end
  end
  local m = L.stan.modlitwa
  if m and (teraz() - m) < L.MODLITWA_S then return "modlitwa w toku" end
  return nil
end

-- Bramka przed RUCHEM i SZUKANIEM - nie przed walka (bic sie trzeba, choc
-- cos wycinamy; o tym decyduje tryb). 'dalej' to krok, ktory ponawiamy co
-- L.CZYNNOSC_S. Po L.CZYNNOSC_MAX_S idziemy mimo to: zawieszony modul nie moze
-- zatrzymac lazika na dobre, a gra i tak odbije ruch, gdy jest zajeta.
function L.czekajNaCzynnosc(dalej)
  local S = L.stan
  local co = L.czynnoscWToku()
  if not co then
    if S.czynnosc and not S.czynnosc.mimo then
      L.zdarzenie("czynnosc skonczona po " .. (teraz() - S.czynnosc.od) .. " s")
    end
    S.czynnosc = nil
    return true
  end
  local c = S.czynnosc
  if not c then
    c = { od = teraz(), co = co }
    S.czynnosc = c
    cicho(co .. " - czekam z nastepnym krokiem")
    L.zdarzenie("czekam: " .. co)
  end
  c.co = co
  if c.mimo then return true end
  if teraz() - c.od >= L.CZYNNOSC_MAX_S then
    c.mimo = true
    info(W.kz("uwaga") .. co .. " trwa juz " .. math.floor(L.CZYNNOSC_MAX_S / 60) .. " min<reset> - ide mimo to")
    return true
  end
  c.dalej = dalej
  ustawFaze("czynnosc")
  L.zaplanuj("krok", L.CZYNNOSC_S, dalej)
  return false
end

-- Linie gry o modlitwie (triggery lazik-modlitwa-*). Start: "W naboznym
-- skupieniu wyszeptujesz pierwsze slowa..." (takze lanca rzucana przez gre
-- z listy 'mustaw') i "Inkantujesz slowa zaklecia." (sfera). Koniec: wynik
-- albo porazka - a gdy zadna linia nie przyjdzie, L.MODLITWA_S.
function L.modlitwaStart() L.stan.modlitwa = teraz(); return true end
function L.modlitwaKoniec() L.stan.modlitwa = nil; return true end

-- ---------------------------------------------------------------------------
-- Szukanie
-- ---------------------------------------------------------------------------

function L.komendaSzukania()
  if L.ust.paprotka then
    local Kal = rawget(wl, "kalendarz")
    if Kal and Kal.oknoTeraz then
      local ok, okno = pcall(Kal.oknoTeraz)
      if ok and okno then return "szukaj paprotki" end
    end
  end
  return L.ust.komenda
end

function L.zacznijSzukanie()
  local S = L.stan
  S.szukanie = { znaleziska = 0, pudla = 0, proby = 0, przyjete = false, powtorzen = 0, komenda = "" }
  return L.szukaj()
end

function L.szukaj()
  local S = L.stan
  if not S.aktywny then return end
  if not L.wolnoDzialac(L.szukaj) then return end
  if not L.czekajNaCzynnosc(L.szukaj) then return end
  local sz = S.szukanie
  sz.przyjete = false
  sz.komenda = L.komendaSzukania()
  sz.proby = sz.proby + 1
  ustawFaze("szukanie")
  L.licznik.szukan = L.licznik.szukan + 1
  local m = L.lokacja(S.tutaj.id)
  m.szukan = m.szukan + 1
  wyslij(sz.komenda)
  L.zaplanuj("watchdog", L.PRZYJECIE_S, function()
    if S.faza ~= "szukanie" or sz.przyjete then return end
    L.ponowSzukanie("gra nie potwierdzila szukania")
  end)
end

-- Ponowienie "szukaj". Dwa tryby:
--   zwykly (brak "Rozgladasz", brak wyniku): liczy do L.MAX_POWTORZEN, potem stop;
--   zajety ("W tej chwili wykonujesz inna czynnosc"): gra jest w czynnosci
--     czasowej - moze to byc NASZE szukanie (po stop/start), reczne szukanie
--     gracza albo cos innego (wycinanie z ciala). Wynik szukania i tak wejdzie
--     przez L.wynik, wiec nie strzelamy w kolko: odstep rosnie (3, 6, 12,
--     24 s), stop dopiero po L.ZAJETY_MAX_S lacznie.
function L.ponowSzukanie(powod, zajety)
  local S = L.stan
  local sz = S.szukanie
  local czekaj
  if zajety then
    sz.zajetych = (sz.zajetych or 0) + 1
    czekaj = math.min(L.ZAJETY_S * 2 ^ (sz.zajetych - 1), 24)
    sz.czekanoZajety = (sz.czekanoZajety or 0) + czekaj
    if sz.czekanoZajety > L.ZAJETY_MAX_S then
      return L.zatrzymaj("gra caly czas zajeta (" .. math.floor(sz.czekanoZajety) .. " s) - skoncz czynnosc i 'lazik start'")
    end
  else
    sz.powtorzen = sz.powtorzen + 1
    if sz.powtorzen > L.MAX_POWTORZEN then
      return L.zatrzymaj(powod .. " (" .. sz.powtorzen .. " razy)")
    end
    czekaj = L.ZAJETY_S
  end
  L.zdarzenie("ponawiam szukanie za " .. czekaj .. " s: " .. powod)
  L.zaplanuj("krok", czekaj, function()
    -- spoznione "Rozgladasz" w miedzyczasie = gra szuka; drugiego "szukaj" nie wysylamy
    if S.faza == "szukanie" and not S.szukanie.przyjete then L.szukaj() end
  end)
end

-- "Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac X."
function L.szukaniePrzyjete(czego)
  local S = L.stan
  if not S.aktywny or S.faza ~= "szukanie" then return false end
  S.szukanie.przyjete = true
  L.skasuj("krok")   -- zaplanowana ponowka juz niepotrzebna
  L.zaplanuj("watchdog", L.SZUKANIE_S, function()
    if S.faza ~= "szukanie" then return end
    -- ponowienie-ratunek (gdyby linia wyniku umknela): "przyjete" jest juz
    -- nieaktualne, inaczej bramka w ponowce nie puscilaby drugiego "szukaj"
    S.szukanie.przyjete = false
    L.ponowSzukanie("brak wyniku szukania")
  end)
  return true
end

-- Wynik szukania. znalazl = true/false; biernik/wpis/opcje z zielnika.
function L.wynik(znalazl, biernik, wpis, opcje)
  local S = L.stan
  if not S.aktywny then return false end
  opcje = opcje or {}
  if znalazl and opcje.kwiat then
    -- kwiat paproci przychodzi RAZEM z paprotka - to samo znalezisko
    L.licznik.kwiatow = L.licznik.kwiatow + 1
    if S.faza == "po-znalezisku" then L.zaplanuj("cisza", L.CISZA_S, L.poCiszy) end
    return true
  end
  -- Wynik szukania, ktore zaczelo sie PRZED walka: gra konczy je w trakcie
  -- (log 21.09.2026 - korzen aralii przyszedl w srodku walki z osmiornica).
  -- Maszyna stoi, ale licznik ma byc prawdziwy: po walce to na jego podstawie
  -- decyzjaPoSzukaniu zdecyduje, czy szukac dalej, czy isc dalej.
  if S.faza == "walka" or S.faza == "woda" then
    local sz = S.szukanie
    local m = L.lokacja(S.tutaj.id)
    if znalazl then
      sz.znaleziska, sz.pudla = sz.znaleziska + 1, 0
      L.licznik.znalezisk = L.licznik.znalezisk + 1
      m.znalezisk = m.znalezisk + 1
      L.zdarzenie("znalezisko w trakcie " .. S.faza .. ": " .. tostring(biernik))
    else
      sz.pudla = sz.pudla + 1
      L.licznik.pudel = L.licznik.pudel + 1
    end
    return true
  end
  if S.faza ~= "szukanie" then return false end
  L.skasuj("watchdog")
  local sz = S.szukanie
  local m = L.lokacja(S.tutaj.id)
  if znalazl then
    sz.znaleziska = sz.znaleziska + 1
    sz.pudla = 0
    sz.powtorzen = 0
    L.licznik.znalezisk = L.licznik.znalezisk + 1
    m.znalezisk = m.znalezisk + 1
    ustawFaze("po-znalezisku")
    L.zdarzenie("znalezisko " .. sz.znaleziska .. ": " .. tostring(biernik))
    -- zielnik wysle "ocen" (0,1 s), sloiki schowaja (0,5 s) - czekamy na cisze,
    -- ale nie krocej niz PO_ZNALEZISKU_MIN_S (sama linia "Znajdujesz" tez
    -- przechodzi przez podajnik "^" i odswiezylaby cisze do 0,7 s)
    S.minMinela = false
    L.zaplanuj("min", L.PO_ZNALEZISKU_MIN_S, function()
      S.minMinela = true
      if not timery["cisza"] then L.poCiszy() end
    end)
    L.zaplanuj("cisza", L.CISZA_S, L.poCiszy)
    L.zaplanuj("maks", L.PO_ZNALEZISKU_MAX_S, L.poCiszy)
  else
    sz.pudla = sz.pudla + 1
    sz.powtorzen = 0
    L.licznik.pudel = L.licznik.pudel + 1
    L.zdarzenie("pudlo " .. sz.pudla)
    ustawFaze("wybor")
    L.zaplanuj("krok", L.ODSTEP_S, L.decyzjaPoSzukaniu)
  end
  return true
end

-- Kazda linia z gry: w fazie po znalezisku odsuwa moment "ucichlo".
function L.liniaGry()
  local S = L.stan
  if not S.aktywny then return end
  if S.faza == "po-znalezisku" then
    L.zaplanuj("cisza", L.CISZA_S, L.poCiszy)
  end
end

function L.poCiszy()
  local S = L.stan
  if not S.aktywny or S.faza ~= "po-znalezisku" then return end
  if not S.minMinela and timery["maks"] then return end   -- timer "min" zawola jeszcze raz
  -- sloiki dopiero maja wyslac komendy albo biora nowy sloik z plecaka
  -- (S.wymiana)? poczekaj jeszcze chwile - "szukaj" w trakcie tego
  -- zgubiloby ich komendy
  local Sl = rawget(wl, "sloiki")
  if Sl and (Sl.czekaWysylka or Sl.wymiana) and timery["maks"] then
    L.zaplanuj("cisza", L.CISZA_S, L.poCiszy)
    return
  end
  L.skasuj("cisza"); L.skasuj("maks"); L.skasuj("min")
  ustawFaze("wybor")
  L.decyzjaPoSzukaniu()
end

function L.decyzjaPoSzukaniu()
  local S = L.stan
  if not S.aktywny then return end
  if S.zadanie == "wroc" then
    S.zadanie = nil
    L.oznaczPrzeszukana()
    S.aktywny = false
    return L.wroc()
  end
  local sz = S.szukanie
  if sz.znaleziska >= L.ust.znaleziska or sz.pudla >= L.ust.pudla then
    L.oznaczPrzeszukana()
    return L.wybierz()
  end
  return L.szukaj()
end

function L.oznaczPrzeszukana()
  local S = L.stan
  local m = L.lokacja(S.tutaj.id)
  m.przeszukana = teraz()
  S.odwiedzone[S.tutaj.id] = true
  L.zapiszLokacje(S.tutaj.id)
  local sz = S.szukanie
  cicho(string.format("%s: znalezisk %d, pudel %d - ide dalej", S.tutaj.nazwa ~= "" and S.tutaj.nazwa or "lokacja",
        sz.znaleziska, sz.pudla))
end

-- ---------------------------------------------------------------------------
-- Wybor wyjscia (DFS) i ruch
-- ---------------------------------------------------------------------------

-- Kandydaci do przodu z lokacji o danym id: kierunki z gmcp (pelne nazwy
-- z mapy), bez zablokowanych, bez tych, ktore prowadza do lokacji juz
-- przeszukanej w tym przebiegu albo "poza". Dla lokacji biezacej: takze bez
-- zamknietych drzwi i bez kierunku, z ktorego weszlismy (gdy prowadzi
-- w nieznane - inaczej i tak odpada jako "przeszukana").
function L.kandydaciZ(id, biezaca)
  local S = L.stan
  local m = L.mapa[id]
  if not m or L.pozaMapy(m) then return {} end
  local kierunki = {}
  if biezaca then
    kierunki = L.kierunkiTutaj()
  else
    for _, w in ipairs(m.wyjscia) do
      local sk = L.KIERUNKI[w]
      if sk and not m.drzwi[sk] then kierunki[#kierunki + 1] = sk end
    end
  end
  local skad = (biezaca and S.ostatniKierunek) and L.ODWROTNE[S.ostatniKierunek] or nil
  local out = {}
  local function dodaj(s)
    if m.zablokowane[s] or m.chwilowe[s] then return end
    local cel = m.krawedzie[s]
    if cel and (S.odwiedzone[cel] or L.pozaMapy(L.mapa[cel])) then return end
    if cel == nil and s == skad then return end
    for _, x in ipairs(out) do if x == s then return end end
    out[#out + 1] = s
  end
  -- Kolejnosc: kierunek podany przy starcie (na starcie); PROSTO (tak, jak
  -- weszlismy - po trakcie idzie sie przed siebie, a nie w pierwsza boczna
  -- sciezke z listy gry); potem jak gra wymienia wyjscia.
  if biezaca and S.pierwszy and S.start and id == S.start.id then
    for _, s in ipairs(kierunki) do if s == S.pierwszy then dodaj(s) end end
  end
  if biezaca and S.ostatniKierunek then
    for _, s in ipairs(kierunki) do if s == S.ostatniKierunek then dodaj(s) end end
  end
  for _, s in ipairs(kierunki) do dodaj(s) end
  return out
end

function L.kandydaci()
  return L.kandydaciZ(L.stan.tutaj.id, true)
end

-- Odleglosc (krokow po znanej mapie) od startu.
function L.glebokosc(id)
  local S = L.stan
  if not S.start then return 0 end
  local droga = L.sciezka(S.start.id, id or S.tutaj.id)
  return droga and #droga or 0
end

-- Najblizsza (BFS po znanych krawedziach) lokacja, ktora ma jeszcze
-- niezbadane wyjscie. Zwraca id i droge (lista kierunkow) albo nil.
function L.najblizszaNiezbadana()
  local S = L.stan
  local od = S.tutaj.id
  local poprzednik, kolejka, i = { [od] = { id = nil } }, { od }, 1
  while i <= #kolejka do
    local id = kolejka[i]; i = i + 1
    if id ~= od and #L.kandydaciZ(id, false) > 0
       and (L.u("zasieg") <= 0 or L.glebokosc(id) < L.u("zasieg")) then
      local droga, x = {}, id
      while poprzednik[x].id do
        table.insert(droga, 1, poprzednik[x].kierunek)
        x = poprzednik[x].id
      end
      return id, droga
    end
    local m = L.mapa[id]
    if m then
      for kierunek, cel in pairs(m.krawedzie) do
        if not m.zablokowane[kierunek] and not m.chwilowe[kierunek] and not poprzednik[cel]
           and L.mapa[cel] and not L.pozaMapy(L.mapa[cel]) then
          poprzednik[cel] = { id = id, kierunek = kierunek }
          kolejka[#kolejka + 1] = cel
        end
      end
    end
  end
  return nil
end

function L.wybierz()
  local S = L.stan
  if not S.aktywny then return end
  ustawFaze("wybor")
  if not L.wolnoDzialac(L.wybierz) then return end
  -- Ostatnia chwila na decyzje "zostaje" (zaczep trybu, patrz L.tryb). PRZED
  -- bramka czynnosci: mob, ktory przyszedl w trakcie oprawiania cial, ma
  -- pierwszenstwo przed czekaniem na koniec oprawiania.
  if L.tryb and type(L.tryb.przedRuchem) == "function" then
    local ok, zostaje = pcall(L.tryb.przedRuchem)
    if ok and zostaje == true then
      L.skasuj("krok")
      S.czynnosc = nil
      ustawFaze("przybycie")
      L.zdarzenie("tryb zostaje w lokacji " .. tostring(S.tutaj.id):sub(1, 12))
      if type(L.tryb.wLokacji) == "function" then return L.tryb.wLokacji() end
      return true
    end
  end
  if not L.czekajNaCzynnosc(L.wybierz) then return end
  local m = L.lokacja(S.tutaj.id)
  m.poza = L.pozaMapy(m) or ""
  -- z wody nie wyjdzie sie kierunkiem (ani tym, z ktorego przyszlismy - spadlismy)
  local ratunek = L.wyjscieZWody()
  if ratunek then return L.naBrzeg(ratunek) end
  if m.poza ~= "" and S.ostatniKierunek then
    -- nie teren (miasto, sklep): najpierw wyjdz tam, skad przyszedles,
    -- a dopiero na zewnatrz decyduj - zeby nie konczyc w sklepie
    local wstecz = L.ODWROTNE[S.ostatniKierunek]
    for _, sk in ipairs(L.kierunkiTutaj()) do
      if sk == wstecz and not m.zablokowane[sk] then return L.idz(sk, true, m.krawedzie[sk]) end
    end
  end
  local kandydaci = {}
  if m.poza == "" and (L.u("zasieg") <= 0 or L.glebokosc() < L.u("zasieg")) then
    kandydaci = L.kandydaci()
  end
  if #kandydaci > 0 then
    return L.idz(kandydaci[1], false)
  end
  -- nic tutaj: do najblizszej lokacji z niezbadanym wyjsciem
  local cel, droga = L.najblizszaNiezbadana()
  if cel and droga and #droga > 0 then
    S.trasa, S.trasaCel, S.trasaPoCzym = droga, cel, "cofanie"
    L.licznik.powrotow = L.licznik.powrotow + 1
    local mc = L.mapa[cel]
    cicho("nic tu wiecej - wracam " .. #droga .. " krok" .. (#droga == 1 and "" or "i") .. " do: "
          .. ((mc and mc.nazwa ~= "") and mc.nazwa or cel))
    return L.idzTrasa()
  end
  -- nic niezbadanego: tryb moze zdecydowac inaczej (expowisko: nowa runda po respawnie)
  if L.tryb and L.tryb.wyczerpane and L.tryb.wyczerpane() then return true end
  -- Przebieg SKONCZONY: nastepny start zaczyna nowy, zamiast go wznawiac (patrz
  -- L.start). Log 2026-10-04#07-14-31: po "przeszukalem wszystko" gracz osiem
  -- razy pod rzad wpisal "lazik exp start", a lazik za kazdym razem "wznawial"
  -- skonczone przejscie i w tej samej sekundzie stawal znowu.
  S.skonczony = true
  return L.zatrzymaj(string.format("przeszukalem wszystko w zasiegu: lokacji %d, znalezisk %d - 'lazik wroc' zaprowadzi na start,"
                                   .. " start = nowe przejscie",
                                   L.licznik.lokacji, L.licznik.znalezisk), true)
end

-- Zaprowadz mnie do lokacji 'cel' po mapie; po dojsciu wolaj L.tryb.doszlo(cel).
-- Dla trybow (expowisko: powrot do lokacji, z ktorej uciekalismy). Zwraca
-- liczbe krokow albo nil, gdy mapa nie zna drogi.
-- Tryb wie, ze zaraz zmienimy lokacje BEZ naszej komendy (expowisko: "Wpadasz
-- w panike!" - gra sama wyrzuca gracza w losowa strone). Bez tego przybycie
-- wygladaloby na ruch reczny i lazik by stanal ("ruszyles sam").
function L.oczekujRuchu(powod, sekundy)
  local S = L.stan
  if not S.aktywny then return false end
  S.ruch = { kierunek = "?", zId = S.tutaj.id, powtorzen = 0, bezKrawedzi = true }
  ustawFaze("ruch")
  L.zdarzenie("oczekuje ruchu bez komendy: " .. tostring(powod))
  L.zaplanuj("watchdog", sekundy or L.RUCH_S, function()
    if S.faza == "ruch" and S.ruch and S.ruch.bezKrawedzi then
      S.ruch = nil
      ustawFaze("przybycie")
      L.zaplanuj("krok", 0.1, function() L.naMiejscu() end)
    end
  end)
  return true
end

function L.zaprowadz(cel)
  local S = L.stan
  if not S.aktywny or not cel or cel == "" then return nil end
  if cel == S.tutaj.id then
    if L.tryb and type(L.tryb.doszlo) == "function" then pcall(L.tryb.doszlo, cel) end
    return 0
  end
  local droga = L.sciezka(S.tutaj.id, cel)
  if not droga or #droga == 0 then return nil end
  S.trasa, S.trasaCel, S.trasaPoCzym = droga, cel, "tryb"
  ustawFaze("powrot")
  L.zaplanuj("krok", L.ODSTEP_S, L.idzTrasa)
  return #droga
end

function L.idz(skrot, powrot, cel)
  local S = L.stan
  if not S.aktywny then return end
  S.ruch = { kierunek = skrot, zId = S.tutaj.id, powrot = powrot, cel = cel, powtorzen = 0 }
  ustawFaze(S.trasa and "powrot" or "ruch")
  L.licznik.ruchow = L.licznik.ruchow + 1
  L.zdarzenie((powrot and "wracam " or "ide ") .. skrot .. (S.trasa and " (trasa)" or ""))
  wyslij(skrot)
  L.zaplanuj("watchdog", L.RUCH_S, function()
    if S.faza == "ruch" or S.faza == "powrot" then L.ruchNieudany("brak odpowiedzi na " .. skrot) end
  end)
  return skrot
end

-- Kolejny krok zaplanowanej trasy (lazik wroc / cofanie po mapie).
function L.idzTrasa()
  local S = L.stan
  if not S.aktywny then return end
  if not S.trasa or #S.trasa == 0 then
    local cel, poCzym = S.trasaCel, S.trasaPoCzym
    S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
    if poCzym == "cofanie" then
      ustawFaze("wybor")
      return L.wybierz()
    end
    if poCzym == "tryb" then
      ustawFaze("przybycie")
      if L.tryb and type(L.tryb.doszlo) == "function" then
        local ok = pcall(L.tryb.doszlo, cel)
        if ok then return true end
      end
      ustawFaze("wybor")
      return L.wybierz()
    end
    return L.zatrzymaj("jestem na miejscu: " .. (S.tutaj.nazwa ~= "" and S.tutaj.nazwa or tostring(cel)), true)
  end
  if not L.czekajNaCzynnosc(L.idzTrasa) then return end
  local skrot = table.remove(S.trasa, 1)
  local m = L.mapa[S.tutaj.id]
  return L.idz(skrot, true, m and m.krawedzie[skrot] or nil)
end

-- Odmowy TRWALE (gra mowi, ze tedy nie ma przejscia) zapisujemy w mapie na
-- zawsze; reszta (brama zamknieta, mob zagradza, lag) blokuje kierunek
-- tylko w tej sesji.
L.TRWALE = { "Nie widzisz zadnego wyjscia", "Schodzisz z traktu", "przedrzec sie przez geste zarosla",
             "gleboka rozpadline", "Nie umiesz latac", "o krok nad przepascia" }

function L.ruchNieudany(powod)
  local S = L.stan
  if not S.aktywny then
    -- odmowa juz po stopie: ruch w locie nie doszedl do skutku
    S.ruchWLocie, S.spoznionyRuch = nil, nil
    return
  end
  if S.faza ~= "ruch" and S.faza ~= "powrot" then return end
  L.skasuj("watchdog")
  local r = S.ruch
  S.ruch = nil
  if not r then return end
  powod = tostring(powod or "")
  if powod:find("Nie mozesz wyjsc siedzac", 1, true) then
    return L.zatrzymaj("siedzisz - wstan i 'lazik start'")
  end
  local m = L.lokacja(r.zId)
  local trwale = false
  for _, t in ipairs(L.TRWALE) do if powod:find(t, 1, true) then trwale = true end end
  if trwale then
    m.zablokowane[r.kierunek] = true
    m.krawedzie[r.kierunek] = nil
    L.zapiszLokacje(r.zId)
  else
    m.chwilowe[r.kierunek] = true
    if powod:find("brak odpowiedzi", 1, true) then
      -- lag: gdyby Room.Info jednak przyszedl, to nasz ruch, nie reczny
      S.spoznionyRuch = { kierunek = r.kierunek, zId = r.zId, czas = teraz() }
    end
  end
  L.licznik.zablokowanych = L.licznik.zablokowanych + 1
  L.zdarzenie("zablokowane " .. r.kierunek .. (trwale and " (trwale): " or " (ta sesja): ") .. powod)
  if S.trasa then
    -- trasa po mapie nie przeszla: przelicz droge bez tej krawedzi
    local cel, poCzym = S.trasaCel, S.trasaPoCzym
    local droga = cel and L.sciezka(S.tutaj.id, cel)
    if droga and #droga > 0 then
      S.trasa = droga
      return L.zaplanuj("krok", L.ODSTEP_S, L.idzTrasa)
    end
    S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
    if poCzym == "wroc" then return L.zatrzymaj("droga na start zablokowana (" .. powod .. ")") end
  end
  -- Tryb moze miec wlasny plan na odmowe ruchu - expowisko w trakcie odwrotu
  -- probuje innego wyjscia ("X blokuje ci droge ucieczki na Y", 7x w logach;
  -- raz trzeba bylo czterech prob przy pieciu minotaurach).
  if L.tryb and type(L.tryb.ruchOdrzucony) == "function" then
    local ok, przejal = pcall(L.tryb.ruchOdrzucony, powod, r.kierunek)
    if ok and przejal == true then return true end
  end
  ustawFaze("wybor")
  return L.zaplanuj("krok", L.ODSTEP_S, L.wybierz)
end

-- "W tej chwili wykonujesz inna czynnosc. Przerwij ja..." - nasza komenda
-- poszla za wczesnie (gra jeszcze cos robi). Ponow po chwili.
function L.zajety()
  local S = L.stan
  if not S.aktywny then S.ruchWLocie = nil; return false end
  L.licznik.zajetych = L.licznik.zajetych + 1
  -- "brzeg" odbite, bo gra jest w czynnosci czasowej. Tak konczyly sie DWIE
  -- pierwsze proby w kazdym z trzech wpadniec 27.09.2026: wpadamy w trakcie
  -- "szukaj ziol", a szukanie trzeba dokonczyc. To nie jest nieudane wyjscie
  -- z wody - nie liczymy go do limitu, tylko ponawiamy szybciej.
  if S.woda then
    if (S.woda.prob or 0) > 0 then S.woda.prob = S.woda.prob - 1 end
    S.woda.odbitych = (S.woda.odbitych or 0) + 1
    L.zaplanuj("woda", L.WODA_ZAJETY_S, L.wyjdzZWody)
    return true
  end
  if S.faza == "ruch" or S.faza == "powrot" then
    local r = S.ruch
    if not r then return false end
    r.powtorzen = r.powtorzen + 1
    -- Gra jest w czynnosci czasowej, o ktorej nie wiedzielismy (rytual
    -- pogrzebowy, cudze wycinanie). Cierpliwie, jak przy szukaniu: odstep
    -- rosnie (3, 6, 12, 24 s), stop dopiero po L.ZAJETY_MAX_S lacznie. Dawniej
    -- bylo piec prob co 3 s - a jedno cialo ogara to piec kawalkow miesa
    -- i ponad 20 s wycinania (log 2026-09-29#07-16-59: STOP "gra odrzuca ruch
    -- (zajety) 6 razy" w srodku oprawiania).
    local czekaj = math.min(L.ZAJETY_S * 2 ^ (r.powtorzen - 1), 24)
    r.czekano = (r.czekano or 0) + czekaj
    if r.czekano > L.ZAJETY_MAX_S then
      return L.zatrzymaj("gra odrzuca ruch (zajety) " .. r.powtorzen .. " razy przez "
                         .. math.floor(r.czekano) .. " s - skoncz czynnosc i 'lazik start'")
    end
    L.skasuj("watchdog")
    L.zaplanuj("krok", czekaj, function()
      if S.faza ~= "ruch" and S.faza ~= "powrot" then return end
      wyslij(r.kierunek)
      L.zaplanuj("watchdog", L.RUCH_S, function()
        if S.faza == "ruch" or S.faza == "powrot" then L.ruchNieudany("brak odpowiedzi na " .. r.kierunek) end
      end)
    end)
    return true
  elseif S.faza == "szukanie" and not S.szukanie.przyjete then
    L.skasuj("watchdog")
    L.ponowSzukanie("zajety", true)
    return true
  end
  return false
end

-- ---------------------------------------------------------------------------
-- Zdarzenia z gry: znalezisko (z zielnika), walka, najemnik, witalne
-- ---------------------------------------------------------------------------

-- Wola zielnik (Z.znaleziono) po kazdym znalezisku - takze gdy lazik spi.
function L.poZnalezieniu(biernik, wpis, opcje)
  return L.wynik(true, biernik, wpis, opcje)
end

-- "X atakuje Gorzoma." - ktos bije NASZEGO najemnika; obcych walk nie liczymy.
function L.atakNaKogos(kogo)
  if not L.stan.aktywny then return false end
  local M = rawget(wl, "najemnik")
  local nasz = false
  kogo = txt.clean(kogo or "")
  -- "atakuje Gorzoma" - biernik; najemnik zna mianownik (Gorzom). Jak
  -- M.imieZLinii: zdejmij koncowe "a" (Gorzoma -> Gorzom, Brumba -> Brumb).
  local formy = { kogo }
  local rdzen = kogo:match("^(.-)a$")
  if rdzen and #rdzen >= 3 then formy[#formy + 1] = rdzen end
  if M and M.czyZnany then
    for _, f in ipairs(formy) do
      local ok, wynik = pcall(M.czyZnany, f)
      if ok and wynik then nasz = true end
    end
  elseif M and M.imie and M.imie ~= "" then
    nasz = txt.norm(kogo):find(txt.norm(M.imie):sub(1, 4), 1, true) ~= nil
  end
  if not nasz then return false end
  return L.walka("atak na najemnika: " .. tostring(kogo))
end

-- Sloiki (S.pelnyInny): pelny plecak / woreczek - nie ma czym zastapic.
function L.pojemnikPelny(co)
  if not L.stan.aktywny then return false end
  return L.zatrzymaj(tostring(co) .. " pelny - ziolo w rekach; oproznij go i 'lazik start'")
end

-- Sloiki (S.wymianaNieudana): po pelnym sloiku nie bylo zapasowego w plecaku.
function L.brakSloika(powod)
  if not L.stan.aktywny then return false end
  return L.zatrzymaj("brak zapasowego sloika w plecaku - ziolo w rekach (" .. tostring(powod) .. "); wloz sloiki do plecaka i 'lazik start'")
end

-- ---------------------------------------------------------------------------
-- WODA (log 2026-09-27#09-59-24, trzy wpadniecia na Martwych Bagnach)
-- ---------------------------------------------------------------------------
-- GMCP o wodzie nie mowi NIC: znalezisko z wody zapisalo sie na lokacji bagna
-- (Database_wlzielnikmiejsca), w mapie lazika nie ma ani jednej lokacji
-- rodzaju 1/2, a "brzeg" nie pojawil sie w zadnych wyjsciach z Glance.
-- Jedyny slad to TEKST - i trzeba na niego reagowac NATYCHMIAST, bo po chwili
-- na powierzchni postac tonie ("Jestes pod woda." 20x) i sie topi ("Dlawisz
-- sie woda, a twoje pluca nie maja czym oddychac." 11x w jednym wpadnieciu).
-- Dlatego reagujemy na kazdej linii z wody, nie tylko na pierwszej.
function L.woda(linia)
  local S = L.stan
  if not S.aktywny then return false end
  linia = txt.clean(linia or "")
  if not S.woda then
    S.woda = { od = teraz(), ostatnia = teraz(), prob = 0, wracamDo = S.faza }
    L.licznik.wody = L.licznik.wody + 1
    L.skasuj("krok"); L.skasuj("watchdog"); L.skasuj("cisza"); L.skasuj("maks"); L.skasuj("min")
    ustawFaze("woda")
    L.zdarzenie("woda: " .. linia)
    info(W.kz("uwaga") .. "WODA<reset> - wychodze na " .. L.WODA_WYJSCIE .. " (" .. linia .. ")")
    L.zaplanuj("woda", L.WODA_PIERWSZA_S, L.wyjdzZWody)
    return true
  end
  -- kolejna linia z wody: poprzednia proba nie pomogla. Ponowienie chodzi
  -- z timera (co L.WODA_PONOW_S), nie na kazda linie - "Jestes pod woda."
  -- pada co ture.
  S.woda.ostatnia = teraz()
  if not timery["woda"] then L.zaplanuj("woda", L.WODA_PONOW_S, L.wyjdzZWody) end
  return true
end

function L.wyjdzZWody()
  local S = L.stan
  if not S.aktywny or not S.woda then return false end
  -- Linie z wody przestaly przychodzic, a "Przeplywasz na brzeg." mogla umknac
  -- (albo wyszlismy inaczej): nie sypmy komendami w prozne, sprawdz przez
  -- naMiejscu, gdzie jestesmy, i wracaj do roboty.
  if teraz() - (S.woda.ostatnia or S.woda.od) >= L.WODA_CISZA_S then
    return L.naBrzegu("cisza w wodzie")
  end
  S.woda.prob = S.woda.prob + 1
  if S.woda.prob > L.WODA_PROB then
    return L.zatrzymaj("nie moge wyjsc z wody (" .. (S.woda.prob - 1) .. " x '" .. L.WODA_WYJSCIE
                       .. "') - wyjdz recznie i 'lazik start'")
  end
  wyslij(L.WODA_WYJSCIE)
  L.zaplanuj("woda", L.WODA_PONOW_S, L.wyjdzZWody)
  return true
end

-- "Przeplywasz na brzeg." - jestesmy z powrotem na ladzie. Traktujemy to jak
-- przybycie: naMiejscu sprawdzi teren, zapisze lokacje i zdecyduje, czy szukac
-- (gdy przerwalo nam szukanie) czy isc dalej.
function L.naBrzegu(powod)
  local S = L.stan
  if not S.aktywny or not S.woda then return false end
  local prob = S.woda.prob
  S.woda, S.bezKomendy = nil, nil
  S.poWodzie = teraz()          -- GMCP moze przyjsc dopiero po tej linii
  L.skasuj("woda")
  L.zdarzenie("koniec wody (" .. tostring(powod) .. ") po " .. prob .. " x '" .. L.WODA_WYJSCIE .. "'")
  dobrze("wyszedlem z wody - wracam do roboty")
  ustawFaze("przybycie")
  L.zaplanuj("krok", L.PO_WODZIE_S, function() L.naMiejscu() end)
  return true
end

-- Czy to imie NASZEGO najemnika (albo towarzysza z druzyny) - takze
-- w bierniku: "Gorzoma" -> "Gorzom", tak samo jak M.imieZLinii.
function L.czyNasz(imie)
  local M = rawget(wl, "najemnik")
  if type(M) ~= "table" or type(M.czyZnany) ~= "function" then return false end
  imie = txt.clean(imie or "")
  if imie == "" then return false end
  local ok, czy = pcall(M.czyZnany, imie)
  if ok and czy then return true end
  local rdzen = imie:match("^(.-)a$")
  if rdzen and #rdzen >= 3 then
    local ok2, czy2 = pcall(M.czyZnany, rdzen)
    if ok2 and czy2 then return true end
  end
  return false
end

-- Od ktorego kroku wznowic po walce, gdy walka zastala nas miedzy komendami
-- (bramka L.wolnoDzialac nie zdazyla podac wlasnego 'dalej').
local function krokPoWalce(faza)
  if faza == "przybycie" then return L.naMiejscu end
  if faza == "wybor" then return L.wybierz end
  if faza == "czynnosc" and L.stan.czynnosc and L.stan.czynnosc.dalej then return L.stan.czynnosc.dalej end
  return L.decyzjaPoSzukaniu   -- szukanie / po-znalezisku / pauza: szukaj dalej albo idz
end

-- WALKA W TRAKCIE ZBIERANIA (bagna w Srodziemiu; log 21.09.2026: "Wielka
-- oslizgla osmiornica atakuje cie!" w trakcie "szukaj jemioly"). Dawniej lazik
-- stawal na dobre i po walce trzeba bylo wpisywac "lazik start" - a walka
-- konczy sie sama, bo postac bije dalej bez naszych komend. Wiec nie stop,
-- a PAUZA: zadna komenda nie idzie do gry, a koniec walki ("Zabiles X.",
-- "<Najemnik> zabil X.", "Uspokajasz sie.") wraca do szukania i chodzenia.
-- Od cichego zawieszenia ratuja: prog zdrowia (L.witalne -> stop), smierc
-- najemnika i watchdog L.WALKA_MAX_S.
function L.pauzaWalki(linia, dalej)
  local S = L.stan
  local w = S.walkaStan
  if not w then
    w = { od = teraz(), linia = txt.clean(linia or ""), wracamDo = S.faza, zabitych = 0, odlozen = 0 }
    S.walkaStan = w
    L.licznik.walk = L.licznik.walk + 1
    L.zdarzenie("walka: " .. w.linia)
    L.zaplanuj("walka", L.WALKA_MAX_S, function()
      if not S.walkaStan then return end
      L.zatrzymaj("walka trwa juz " .. math.floor(L.WALKA_MAX_S / 60) .. " min - staje; 'lazik start' wznawia")
    end)
  end
  w.ostatnia = teraz()
  if linia and linia ~= "" then w.linia = txt.clean(linia) end
  if dalej then w.dalej = dalej end
  L.skasuj("po-walce")     -- kolejna linia walki odklada powrot
  -- Ruch jest w drodze: niech sie dokonczy (przybycie musi zapisac krawedz),
  -- a pauza zacznie sie na bramce przed nastepna komenda.
  if S.faza == "ruch" or S.faza == "powrot" then return true end
  if S.faza ~= "walka" then
    ustawFaze("walka")
    info(W.kz("uwaga") .. "WALKA<reset> - czekam, az sie skonczy: " .. w.linia)
  end
  return true
end

-- Gra powiedziala, ze walka sie konczy. Nie wracamy od razu: trigger profilu
-- "kosztownosci" wysyla wtedy cala serie komend (1084 x w logach), a po trupie
-- gra sama bierze nastepnego przeciwnika ("Koncentrujesz sie na walce z ...")
-- - to znow linia walki i ona odklada powrot.
function L.koniecWalki(powod)
  local S = L.stan
  if not S.aktywny or not S.walkaStan then return false end
  if powod and powod:lower():find("zabil", 1, true) then     -- "Zabiles X" i "Gorzom zabil X"
    S.walkaStan.zabitych = S.walkaStan.zabitych + 1
  end
  L.zaplanuj("po-walce", L.PO_WALCE_S, function() L.poWalce(powod) end)
  return true
end

function L.poWalce(powod)
  local S = L.stan
  local w = S.walkaStan
  if not S.aktywny or not w then return false end
  -- gmcp.Objects: jesli czyjs attack_num nadal wskazuje na nas albo na
  -- druzyne, to walka trwa (expowisko liczy to tak samo - nie po "enemy",
  -- bo wrogi mob, ktory jeszcze nie zaatakowal, ma enemy = 0). Odkladamy
  -- powrot, ale POLICZALNA liczbe razy: nieaktualne GMCP nie moze zatrzymac
  -- lazika na dobre.
  local E = rawget(wl, "expowisko")
  if E and type(E.wrogowie) == "function" and w.odlozen < L.PO_WALCE_ODLOZEN then
    local ok, wrogowie = pcall(E.wrogowie)
    if ok and type(wrogowie) == "table" and #wrogowie > 0 then
      w.odlozen = w.odlozen + 1
      L.zdarzenie("po walce: jeszcze mnie bija (" .. #wrogowie .. ") - czekam")
      L.zaplanuj("po-walce", L.PO_WALCE_S, function() L.poWalce(powod) end)
      return false
    end
  end
  local dalej = w.dalej or krokPoWalce(w.wracamDo)
  local wracamDo = w.wracamDo
  S.walkaStan = nil
  L.skasuj("walka"); L.skasuj("po-walce")
  L.zdarzenie("koniec walki (" .. tostring(powod) .. ")")
  dobrze("koniec walki (" .. tostring(powod) .. ") - wracam do roboty")
  -- ruch wyslany przed walka jeszcze nie doszedl: przybycie samo poprowadzi dalej
  if S.faza == "ruch" or S.faza == "powrot" then return true end
  if S.faza == "walka" then ustawFaze(wracamDo ~= "walka" and wracamDo or "wybor") end
  L.zaplanuj("krok", L.ODSTEP_S, dalej)
  return true
end

-- "<Imie> zabil X." - najemnik albo towarzysz skonczyl walke. Tym samym
-- zdaniem gra mowi o SMIERCI NASZEGO NAJEMNIKA ("Tytaniczny ogromny troll
-- zabil Gorzoma." - 2 x w 48 logach), dlatego sprawdzamy ofiare.
function L.zabilKtos(kto, kogo)
  if not L.stan.aktywny then return false end
  if L.czyNasz(kogo) then return L.najemnikZginal(kogo, kto) end
  if not L.czyNasz(kto) then return false end    -- obca walka w lokacji, nie nasza
  return L.koniecWalki(txt.clean(kto or "") .. " zabil " .. txt.clean(kogo or ""))
end

-- Smierc najemnika przy zbieraniu ziol: stop. Dalsze chodzenie samemu konczy
-- sie zwykle druga smiercia, a najemnika trzeba wynajac od nowa - o tym trzeba
-- wiedziec od razu (expowisko ma to samo: E.najemnikZginal).
function L.najemnikZginal(kogo, kto)
  local S = L.stan
  if not S.aktywny then return false end
  -- W trybie zewnetrznym to jego sprawa (expowisko ma na to wlasna ramke
  -- z rada, co dalej: E.najemnikZginal). Gdybysmy zatrzymali lazika pierwsi,
  -- tryb zobaczylby juz "nie chodzimy" i nie powiedzialby nic.
  if L.tryb then return false end
  kto = txt.clean(kto or "")
  return L.zatrzymaj("ZGINAL " .. txt.clean(kogo or "najemnik")
                     .. (kto ~= "" and (" (zabil go: " .. kto .. ")") or "")
                     .. " - wynajmij nowego i 'lazik start'")
end

function L.walka(linia)
  if not L.stan.aktywny then return false end
  linia = txt.clean(linia)
  -- Tryb walki (expowisko) TEGO CHCE - oddaj mu linie. Zwrocone true = obsluzone.
  if L.tryb and L.tryb.walka then
    local ok, wynik = pcall(L.tryb.walka, linia)
    if ok and wynik then return true end
  end
  L.stan.walka = linia
  if not L.u("powalce") then
    L.zatrzymaj("WALKA: " .. linia)
    return true
  end
  -- "Wpadasz w panike!" - gra SAMA wyrzuca nas z lokacji (8 x w logach, zawsze
  -- tak samo: "Uciekles X.", nowa lokacja, "Udalo ci sie gdzies uciec!").
  -- Uprzedzamy maszyne, ze zmiana lokacji bedzie nasza - inaczej przybycie
  -- wyglada jak reczny ruch gracza i lazik staje z mylacym powodem.
  if linia:find("Wpadasz w panike", 1, true) then L.oczekujRuchu("panika") end
  return L.pauzaWalki(linia)
end

function L.najemnikZgubiony(imie)
  local S = L.stan
  if not S.aktywny then return false end
  S.zgubiony = { imie = imie, od = teraz() }
  L.zdarzenie("zgubiony najemnik " .. imie)
  return true
end

function L.najemnikDobiegl(imie)
  local S = L.stan
  if not S.zgubiony then return false end
  S.zgubiony = nil
  L.zdarzenie("najemnik dobiegl: " .. imie)
  return true
end

-- gmcp.Char.Vitals { self, Hp (0..13), Mana (0..11), Fatigue (0..9) } - z kodu
-- paczki (gmcp_Vitals.lua; skale z statystyka/opisy_poziomow.lua: kondycje 14
-- stopni, mana 12, zmeczenie 10). Okienko kondycji paczki pokazuje Mana+1 "/12".
function L.witalne(v)
  v = tabela(v)
  local ja = v.self
  if ja ~= nil and not (ja == 1 or ja == true or ja == "1") then return false end
  local S = L.stan
  local zm, hp, mana = tonumber(v.Fatigue), tonumber(v.Hp), tonumber(v.Mana)
  if zm ~= nil then
    S.witalne.zmeczenie = zm
    if zm <= L.u("odpocznij") then S.zmeczony = true
    elseif zm >= 7 then
      if S.zmeczony then L.zdarzenie("odpoczety (" .. zm .. ")") end
      S.zmeczony = false
    end
  end
  if mana ~= nil then S.witalne.mana = mana end
  if hp ~= nil then S.witalne.hp = hp end
  -- Tryb dostaje witalne PIERWSZY i moze przejac reakcje na niskie zdrowie
  -- (expowisko: odwrot z lokacji i leczenie zamiast stopu w srodku walki -
  --  stop nie ratuje, bo mobki bija dalej: log 26.09, "STOP - malo zdrowia
  --  (5/13)" i 25 linii ciosow po nim).
  local przejal = false
  if S.aktywny and L.tryb and type(L.tryb.witalne) == "function" then
    local ok, w = pcall(L.tryb.witalne, { hp = hp, mana = mana, zmeczenie = zm })
    przejal = (ok and w == true)
  end
  if hp ~= nil and S.aktywny and not przejal and hp <= L.u("hp") then
    L.zatrzymaj("malo zdrowia (" .. hp .. "/13)")
  end
  return true
end

-- ---------------------------------------------------------------------------
-- Start / stop / wroc
-- ---------------------------------------------------------------------------

function L.zatrzymaj(powod, spokojnie)
  local S = L.stan
  local byl = S.aktywny
  S.aktywny = false
  if S.ruch then S.ruchWLocie = { kierunek = S.ruch.kierunek, zId = S.ruch.zId, czas = teraz() } end
  S.ruch, S.ostatniRuch, S.zadanie = nil, nil, nil
  S.walkaStan, S.woda, S.bezKomendy, S.ratunkow, S.poWodzie = nil, nil, nil, nil, nil
  S.czynnosc = nil
  S.trasa, S.trasaCel, S.trasaPoCzym = nil, nil, nil
  S.zatrzymanyW = S.tutaj.id
  ustawFaze("spoczynek")
  L.skasujWszystko()
  S.powod = powod or ""
  if byl then
    L.licznik.stopow = L.licznik.stopow + 1
    L.zdarzenie("stop: " .. tostring(powod))
    if spokojnie then dobrze("stop - " .. tostring(powod)) else info(W.kz("uwaga") .. "STOP<reset> - " .. tostring(powod)) end
    if L.tryb and L.tryb.stop then pcall(L.tryb.stop, powod) end
  end
  return true
end

local function usypStaryLazik()
  local stary = rawget(_G, "Lazik")
  if type(stary) ~= "table" then return false end
  if type(stary._stopInternal) == "function" then pcall(stary._stopInternal, true) end
  stary.active = false
  for _, id in ipairs(stary._trigs or {}) do wl.uciszIZabij(tostring(id)) end
  for _, id in ipairs(stary._aliases or {}) do pcall(killAlias, tostring(id)) end
  stary._trigs, stary._aliases = {}, {}
  return true
end
L.usypStaryLazik = usypStaryLazik

function L.start(kierunek, tryb)
  local S = L.stan
  usypStaryLazik()
  if S.aktywny then
    info("juz chodze (" .. S.faza .. ") - 'lazik stop' zatrzymuje")
    return false
  end
  -- Zmiana trybu = nowy przebieg: co przeszukane przy zbieraniu ziol nie znaczy
  -- nic przy biciu mobow (i odwrotnie).
  if ((L.tryb and L.tryb.nazwa) or "") ~= ((tryb and tryb.nazwa) or "") then
    S.start, S.odwiedzone = nil, {}
  end
  L.tryb = tryb
  if not L.odczytajGmcp() or S.tutaj.id == "" then
    blad("nie wiem, gdzie jestem - brak gmcp.Room.Info (paczka warlock_scripts). Ruszsie o krok i sprobuj znowu.")
    return false
  end
  if kierunek and kierunek ~= "" then
    local s = L.KIERUNKI[txt.norm(kierunek)] or (L.ODWROTNE[txt.norm(kierunek)] and txt.norm(kierunek)) or nil
    if not s then blad("nie znam kierunku '" .. kierunek .. "' (n/s/e/w/ne/nw/se/sw/u/d)"); return false end
    S.pierwszy = s
  else
    S.pierwszy = nil
  end
  -- Wznowienie (ten sam przebieg: co przeszukane, punkt startu) tylko z miejsca
  -- zatrzymania albo z lokacji juz przeszukanej; z obcego miejsca = nowy przebieg.
  -- Nigdy po "przeszukalem wszystko" (S.skonczony): wznowiony skonczony przebieg
  -- staje w tej samej sekundzie - i tak w kolko, za kazdym "lazik exp start".
  -- Nigdy tez z innego obszaru, gdy trzymamy sie obszaru startu: stary start
  -- uznalby te lokacje za "nie teren" i nie ruszylibysmy wcale (log
  -- 2026-10-05#17-48-17: "tu nie ma czego szukac (inny obszar: Moria, Kopalnia01)").
  local skonczony = S.skonczony == true
  local wznowienie = S.start ~= nil and next(S.odwiedzone) ~= nil and not skonczony
                     and (S.zatrzymanyW == S.tutaj.id or S.odwiedzone[S.tutaj.id] == true)
  if wznowienie and L.u("obszar") and (S.start.obszar or "") ~= "" and (S.tutaj.obszar or "") ~= ""
     and S.tutaj.obszar ~= S.start.obszar then
    wznowienie = false
  end
  S.skonczony = nil
  if not wznowienie then
    S.start = { id = S.tutaj.id, nazwa = S.tutaj.nazwa, obszar = S.tutaj.obszar }
    S.odwiedzone = {}
    S.od = teraz()
    L.licznik = { lokacji = 0, szukan = 0, znalezisk = 0, kwiatow = 0, pudel = 0, ruchow = 0, powrotow = 0,
                  zablokowanych = 0, zajetych = 0, poza = 0, stopow = 0, pauz = 0, walk = 0, wody = 0 }
  end
  S.zgubiony, S.walka, S.powod, S.ostatniKierunek = nil, nil, "", nil
  S.ruchWLocie, S.spoznionyRuch, S.zadanie, S.ostatniRuch = nil, nil, nil, nil
  S.walkaStan, S.woda, S.bezKomendy, S.ratunkow, S.poWodzie = nil, nil, nil, nil, nil
  S.czynnosc = nil
  S.aktywny = true
  local Sl = rawget(wl, "sloiki")
  local ostrz = ""
  if Sl and Sl.ust and not Sl.ust.auto then ostrz = "  (sloiki auto wyl - ziola zostana w rekach; 'sloiki auto wl')" end
  -- w trybie zewnetrznym (exp) nie mowimy o ziolach ani o sloikach
  local opisTrybu = "  [" .. L.komendaSzukania() .. ", " .. L.ust.znaleziska .. " znalezisk / " .. L.ust.pudla .. " pudla]"
  if L.tryb then
    opisTrybu = "  [tryb " .. tostring(L.tryb.nazwa) .. "]"
    ostrz = ""
  end
  local powod = L.pozaTerenem(S.tutaj)
  -- W wodzie startujemy mimo "nie teren": wiemy, jak z niej wyjsc (naMiejscu
  -- wysle wyjscie nazwane), a "przejdz w teren" z wody sie nie da.
  if powod and not S.pierwszy and not L.wyjscieZWody() then
    S.aktywny = false
    blad("tu nie ma czego szukac (" .. powod .. ") - przejdz w teren albo podaj kierunek: lazik start [kierunek]")
    return false
  end
  info((wznowienie and "wznawiam" or "start") .. " z: " .. (S.tutaj.nazwa ~= "" and S.tutaj.nazwa or S.tutaj.id)
       .. opisTrybu
       .. (skonczony and "  - poprzednie przejscie bylo skonczone, zaczynam od nowa" or "")
       .. (powod and ("  UWAGA: tu nie szukam - " .. powod) or "") .. ostrz)
  ustawFaze("przybycie")
  L.zaplanuj("krok", L.ODSTEP_S, L.naMiejscu)
  return true
end

function L.stop()
  if not L.stan.aktywny then info("nie chodze"); return false end
  return L.zatrzymaj("na Twoje zadanie", true)
end

function L.pomin()
  local S = L.stan
  if not S.aktywny then info("nie chodze"); return false end
  if L.tryb and L.tryb.pomin then return L.tryb.pomin() end
  if S.faza == "ruch" or S.faza == "powrot" or S.faza == "przybycie" then
    S.zadanie = "pomin"
    info("jestem w drodze - pomine nastepna lokacje")
    return true
  end
  if S.faza == "szukanie" or S.faza == "po-znalezisku" then
    info("gra jeszcze szuka - pomine po wyniku")
    S.szukanie.znaleziska = L.ust.znaleziska
    S.szukanie.pudla = L.ust.pudla
    return true
  end
  L.skasujWszystko()
  L.oznaczPrzeszukana()
  return L.wybierz()
end

function L.zapomnij()
  local S = L.stan
  local byl = S.aktywny
  L.zatrzymaj("zapominam przebieg", true)
  S.start, S.odwiedzone, S.skonczony = nil, {}, nil
  info("pamiec przebiegu wyczyszczona (mapa zostaje); 'lazik start' zaczyna od nowa")
  return byl
end

function L.wroc()
  local S = L.stan
  if not S.start then blad("nie mam punktu startu - 'lazik start' go ustawia"); return false end
  if S.aktywny and (S.faza == "ruch" or S.faza == "powrot" or S.faza == "przybycie"
                    or S.faza == "szukanie" or S.faza == "po-znalezisku") then
    S.zadanie = "wroc"
    info("skoncze biezacy krok i wroce na start")
    return true
  end
  if S.aktywny then L.zatrzymaj("wracam na start", true) end
  if not L.odczytajGmcp() then blad("brak GMCP"); return false end
  if S.tutaj.id == S.start.id then info("jestes na starcie"); return false end
  local droga = L.sciezka(S.tutaj.id, S.start.id)
  if not droga then blad("nie znam drogi na start po mojej mapie"); return false end
  L.skasujWszystko()
  S.aktywny = true
  S.trasa, S.trasaCel, S.trasaPoCzym = droga, S.start.id, "wroc"
  S.zgubiony = nil
  info("wracam na start: " .. #droga .. " krokow (" .. zlacz(droga, " ") .. ")")
  ustawFaze("przybycie")
  L.zaplanuj("krok", L.ODSTEP_S, L.idzTrasa)
  return true
end

-- ===========================================================================
-- Karty: lazik, lazik mapa, wl lazik
-- ===========================================================================

local function tekstKierunkow(lista)
  if #lista == 0 then return "-" end
  return zlacz(lista, " ")
end

function L.pokaz()
  local S = L.stan
  local T = S.tutaj
  local tryb = (L.tryb and L.tryb.nazwa) and (" [" .. L.tryb.nazwa .. "]") or ""
  K.naglowek("LAZIK" .. tryb, S.aktywny and ("chodze: " .. S.faza) or ("stoi" .. (S.powod ~= "" and (": " .. S.powod) or "")))
  K.pusta()
  local m = L.mapa[T.id]
  K.wiersz("tutaj", (T.nazwa ~= "" and T.nazwa or "(brak GMCP)")
           .. (T.rodzaj and ("  [" .. (L.TEREN[T.rodzaj] or T.rodzaj) .. "]") or ""))
  K.wiersz("wyjscia", tekstKierunkow(L.kierunkiTutaj()) .. (#T.wyjscia > #L.kierunkiTutaj() and "  (+ nazwane / drzwi)" or ""))
  if m then
    local wolne = {}
    for _, s in ipairs(L.kierunkiTutaj()) do
      local cel = m.krawedzie[s]
      if not m.zablokowane[s] and not (cel and S.odwiedzone[cel]) then wolne[#wolne + 1] = s end
    end
    K.wiersz("do sprawdzenia", tekstKierunkow(wolne))
    K.wiersz("tu szukano", m.szukan .. " razy, znalezisk " .. m.znalezisk)
  end
  if S.start then
    K.wiersz("start", (S.start.nazwa ~= "" and S.start.nazwa or S.start.id) .. "  (" .. L.glebokosc() .. " krokow stad)")
  end
  K.przegroda()
  local Lc = L.licznik
  K.wiersz("przebieg", string.format("lokacji %d, szukan %d, znalezisk %d%s, pudel %d",
           Lc.lokacji, Lc.szukan, Lc.znalezisk, Lc.kwiatow > 0 and (" (kwiatow " .. Lc.kwiatow .. ")") or "", Lc.pudel))
  K.wiersz("ruchy", string.format("%d, cofniec %d, zablokowanych %d, poza terenem %d", Lc.ruchow, Lc.powrotow, Lc.zablokowanych, Lc.poza))
  if S.od then K.wiersz("czas", math.floor((teraz() - S.od) / 60) .. " min") end
  K.wiersz("mapa", L.ileNaMapie() .. " lokacji zapamietanych")
  K.przegroda()
  K.wiersz("szukam", L.komendaSzukania() .. (L.ust.paprotka and "  (paprotka w oknie kwiatu: wl)" or ""))
  local Sl = rawget(wl, "sloiki")
  if Sl and Sl.ust then
    K.wiersz("pojemnik", tostring(Sl.ust.pojemnik) .. (Sl.ust.auto and "  (chowanie auto wl)" or "  (sloiki auto WYL - ziola zostana w rekach)"))
  end
  K.wiersz("progi", L.ust.znaleziska .. " znaleziska -> idz; " .. L.ust.pudla .. " pudla pod rzad -> idz")
  K.wiersz("zasieg", L.u("zasieg") > 0 and (L.u("zasieg") .. " lokacji od startu") or "bez limitu")
  K.wiersz("teren", (L.u("teren") and "tylko teren otwarty" or "wszedzie") .. (L.u("obszar") and ", tylko obszar startu" or ""))
  K.wiersz("odstep", L.u("odstep") > 0 and (L.u("odstep") .. " min") or "tylko ten przebieg")
  K.wiersz("walka", L.u("powalce") and "pauza, po walce wracam do szukania" or "STOP na walke (dawne zachowanie)")
  K.pusta()
  K.akapit("lazik exp - bicie mobow na expowisku (osobna karta i ustawienia)", 2)
  K.akapit("lazik start [kierunek];  lazik stop (F9);  lazik wroc;  lazik pomin;  lazik mapa;  lazik zapomnij;  "
           .. "lazik szukaj [co];  lazik progi [znaleziska] [pudla];  lazik zasieg [n];  lazik obszar wl|wyl;  "
           .. "lazik teren wl|wyl;  lazik paprotka wl|wyl;  lazik po-walce wl|wyl;  lazik odstep [min];  "
           .. "lazik pojemnik sloik|woreczek|plecak", 2)
  K.stopka()
end

function L.pokazMape()
  local lista = {}
  for _, m in pairs(L.mapa) do lista[#lista + 1] = m end
  table.sort(lista, function(a, b)
    if a.znalezisk ~= b.znalezisk then return a.znalezisk > b.znalezisk end
    if a.szukan ~= b.szukan then return a.szukan > b.szukan end
    return a.ostatnia > b.ostatnia
  end)
  K.naglowek("MAPA LAZIKA", #lista .. " lokacji")
  K.pusta()
  if #lista == 0 then
    K.srodkiem("pusto - zapelnia sie, gdy lazik chodzi", nil, W.KZ.drugoplan)
  else
    local ile = 0
    for _, m in ipairs(lista) do
      ile = ile + 1
      if ile > 20 then break end
      local wolne, zabl = 0, 0
      for _, w in ipairs(m.wyjscia) do
        local s = L.KIERUNKI[w]
        if s then
          if m.zablokowane[s] then zabl = zabl + 1 elseif not m.krawedzie[s] then wolne = wolne + 1 end
        end
      end
      local opis = string.format("%d z %d szukan, wyjsc %d (niezbadanych %d%s)%s",
        m.znalezisk, m.szukan, #m.wyjscia, wolne, zabl > 0 and (", zablok. " .. zabl) or "",
        m.poza ~= "" and ("  poza: " .. m.poza) or "")
      K.wiersz(W.skroc(m.nazwa ~= "" and m.nazwa or m.id, 16), opis,
               m.znalezisk >= 3 and W.KZ.dobrze or (m.poza ~= "" and W.KZ.drugoplan or nil))
    end
    if #lista > 20 then K.srodkiem("... i " .. (#lista - 20) .. " innych", nil, W.KZ.drugoplan) end
  end
  K.pusta()
  K.akapit("lazik wroc - najkrotsza znana droga na start;  lazik odstep [min] - pomijaj lokacje przeszukane niedawno", 2)
  K.stopka()
end

function L.diagnostyka()
  local S = L.stan
  local T = S.tutaj
  W.naglowek("WL LAZIK", "diagnostyka")
  W.pusta()
  W.wiersz("aktywny", tostring(S.aktywny) .. "  faza " .. S.faza .. (S.powod ~= "" and ("  powod: " .. S.powod) or ""))
  W.wiersz("lokacja", (T.nazwa ~= "" and T.nazwa or "-") .. "  [" .. (T.id ~= "" and T.id or "brak GMCP") .. "]")
  W.wiersz("obszar", (T.obszar ~= "" and T.obszar or "-") .. "  rodzaj " .. tostring(T.rodzaj) .. " (" .. (T.rodzaj and (L.TEREN[T.rodzaj] or "?") or "brak") .. ")  usluga " .. tostring(T.usluga))
  W.wiersz("wyjscia GMCP", #T.wyjscia > 0 and zlacz(T.wyjscia, ", ") or "-")
  W.wiersz("glance", tostring(T.glance))
  W.wiersz("weszlismy", S.ostatniKierunek and (S.ostatniKierunek .. "  (od startu " .. L.glebokosc() .. " krokow)") or "-")
  local sz = S.szukanie
  W.wiersz("szukanie", string.format("znalezisk %d, pudel %d, prob %d, przyjete %s, powtorzen %d", sz.znaleziska, sz.pudla, sz.proby, tostring(sz.przyjete), sz.powtorzen))
  W.wiersz("ruch", S.ruch and (S.ruch.kierunek .. (S.ruch.powrot and " (powrot)" or "")) or "-")
  W.wiersz("trasa", S.trasa and zlacz(S.trasa, " ") or "-")
  local mm = L.mapa[T.id]
  W.wiersz("zablokowane", mm and (zbiorDoTekstu(mm.zablokowane) .. "  chwilowe: " .. zbiorDoTekstu(mm.chwilowe) .. "  drzwi: " .. zbiorDoTekstu(mm.drzwi)) or "-")
  W.wiersz("tryb", (L.tryb and L.tryb.nazwa) or "ziola (domyslny)")
  W.wiersz("zadanie", S.zadanie or "-")
  W.wiersz("witalne", "hp " .. tostring(S.witalne.hp) .. "  mana " .. tostring(S.witalne.mana)
           .. "  zmeczenie " .. tostring(S.witalne.zmeczenie) .. (S.zmeczony and "  ZMECZONY" or ""))
  W.wiersz("najemnik", S.zgubiony and ("zgubiony " .. S.zgubiony.imie) or "-")
  local cz = L.czynnoscWToku()
  W.wiersz("czynnosc", (cz or "-") .. (S.czynnosc and (S.czynnosc.mimo and "  (poszedlem mimo to)"
           or ("  - czekam " .. (teraz() - S.czynnosc.od) .. " s")) or ""))
  local w = S.walkaStan
  W.wiersz("walka", w and string.format("PAUZA %d s, zabitych %d, odlozen %d, wracam do '%s': %s",
           teraz() - (w.od or teraz()), w.zabitych or 0, w.odlozen or 0, tostring(w.wracamDo), w.linia or "")
           or (L.u("powalce") and "-  (po walce wracam do szukania)" or "-  (po-walce wyl: walka = stop)"))
  W.wiersz("woda", S.woda and string.format("W WODZIE %d s, prob '%s': %d, odbitych %d (ostatnia linia %d s temu)",
           teraz() - (S.woda.od or teraz()), L.WODA_WYJSCIE, S.woda.prob or 0, S.woda.odbitych or 0,
           teraz() - (S.woda.ostatnia or S.woda.od or teraz()))
           or ((L.licznik.wody or 0) .. " x wyjscie z wody w tym przebiegu"
               .. (L.wyjscieZWody() and ("  wyjscie nazwane TERAZ: '" .. L.wyjscieZWody() .. "'") or "")
               .. (S.ratunkow and ("  pod rzad: " .. S.ratunkow) or "")))
  local akt = {}
  for n in pairs(timery) do akt[#akt + 1] = n end
  table.sort(akt)
  W.wiersz("timery", #akt > 0 and zlacz(akt, ", ") or "-")
  local Lc = L.licznik
  W.wiersz("liczniki", string.format("lok %d szuk %d znal %d pud %d ruch %d cof %d zabl %d zajety %d poza %d stop %d pauz %d walk %d woda %d",
           Lc.lokacji, Lc.szukan, Lc.znalezisk, Lc.pudel, Lc.ruchow, Lc.powrotow, Lc.zablokowanych, Lc.zajetych, Lc.poza, Lc.stopow, Lc.pauz, Lc.walk or 0, Lc.wody or 0))
  W.wiersz("stary Lazik", rawget(_G, "Lazik") and "byl w profilu (uspiony)" or "brak")
  W.przegroda()
  local z = S.zdarzenia
  if #z == 0 then W.srodkiem("brak zdarzen", nil, W.K.drugoplan) end
  for i = math.max(1, #z - 11), #z do W.linia("  " .. W.k("drugoplan") .. z[i] .. "<reset>", 2 + W.dlugosc(z[i])) end
  W.stopka()
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

local function wlwyl(arg)
  arg = txt.norm(arg or "")
  if arg == "wl" or arg == "tak" or arg == "on" then return true end
  if arg == "wyl" or arg == "nie" or arg == "off" then return false end
  return nil
end

function L.komenda(arg)
  arg = txt.clean(arg or "")
  local slowo, reszta = arg:match("^(%S+)%s*(.*)$")
  slowo = txt.norm(slowo or "")
  if slowo == "" or slowo == "status" then return L.pokaz() end
  if slowo == "start" or slowo == "idz" then return L.start(reszta) end
  if slowo == "stop" or slowo == "off" or slowo == "koniec" then return L.stop() end
  if slowo == "wroc" then return L.wroc() end
  if slowo == "pomin" then return L.pomin() end
  if slowo == "mapa" then return L.pokazMape() end
  if slowo == "zapomnij" then return L.zapomnij() end
  if slowo == "exp" or slowo == "walka" then
    local E = rawget(wl, "expowisko")
    if not (E and E.komenda) then blad("brak modulu expowiska (modules/expowisko.lua w enabled.lua)"); return end
    -- pcall, zeby blad Lua w expowisku wyladowal W GRZE, a nie tylko w konsoli
    -- bledow Mudleta: "lazik exp start" bez zadnej odpowiedzi to najgorsze,
    -- co moze sie stac (25.09.2026 - godzina na szukanie przyczyny)
    local ok, err = pcall(E.komenda, reszta)
    if not ok then blad("expowisko sie wywrocilo: " .. tostring(err)) end
    return
  end
  if slowo == "pojemnik" then
    local Sl = rawget(wl, "sloiki")
    if not (Sl and Sl.komenda) then blad("brak modulu sloikow"); return end
    return Sl.komenda("pojemnik " .. reszta)
  end
  if slowo == "szukaj" then
    if reszta == "" then info("szukam: " .. L.ust.komenda); return end
    L.ustaw("komenda", txt.norm(reszta):find("^szukaj ") and txt.norm(reszta) or ("szukaj " .. txt.norm(reszta)))
    info("bede szukac: " .. L.ust.komenda)
    return
  end
  if slowo == "progi" then
    local z, p = reszta:match("^(%d+)%s+(%d+)$")
    if not z then blad("lazik progi [znaleziska] [pudla], np. lazik progi 3 2"); return end
    L.ustaw("znaleziska", tonumber(z)); L.ustaw("pudla", tonumber(p))
    info("progi: " .. z .. " znaleziska -> idz; " .. p .. " pudla pod rzad -> idz")
    return
  end
  if slowo == "zasieg" or slowo == "odstep" then
    local n = tonumber(reszta)
    if not n then blad("lazik " .. slowo .. " [liczba] (0 = wylaczone)"); return end
    L.ustaw(slowo, n)
    info(slowo .. ": " .. n)
    return
  end
  if slowo == "obszar" or slowo == "teren" or slowo == "paprotka" then
    local v = wlwyl(reszta)
    if v == nil then blad("lazik " .. slowo .. " wl|wyl"); return end
    L.ustaw(slowo, v)
    info(slowo .. ": " .. (v and "wl" or "wyl"))
    return
  end
  if slowo == "po-walce" or slowo == "powalce" then
    local v = wlwyl(reszta)
    if v == nil then blad("lazik po-walce wl|wyl"); return end
    L.ustaw("powalce", v)
    info("po walce: " .. (v and "czekam i wracam do szukania" or "STOP (jak dawniej)"))
    return
  end
  blad("nie znam: lazik " .. arg .. "  -  lazik (bez nic) pokazuje karte i komendy")
end

wl.komenda{
  komenda = "lazik", regex = "^lazik$", sample = "lazik", grupa = "zielarstwo",
  opis = "LAZIK: karta - gdzie jest, co zrobi, liczniki; z podkomendami chodzi sam i szuka ziol",
  podkomendy = {
    { "lazik start [kierunek]", "rusza stad: szuka ziol tu i w kolejnych lokacjach (DFS po kierunkach, cofa sie ze slepych uliczek)" },
    { "lazik stop", "zatrzymuje (tez klawisz F9)" },
    { "lazik exp", "EXPOWISKO: chodzi i bije moby - karta, ustawienia i 'lazik exp start'" },
    { "lazik wroc", "najkrotsza znana droga na miejsce startu" },
    { "lazik pomin", "pomija te lokacje - idzie dalej" },
    { "lazik mapa", "zapamietane lokacje: gdzie ile znalazl, ktore wyjscia niezbadane" },
    { "lazik zapomnij", "czysci pamiec przebiegu (co przeszukane), mapa zostaje" },
    { "lazik szukaj [co]", "co wysylac w lokacji (domyslnie szukaj ziol; np. lazik szukaj paprotki)" },
    { "lazik pojemnik sloik|woreczek|plecak", "gdzie chowac znaleziska (ustawienie sloikow; plecak - ziola nie schna)" },
    { "lazik progi [znaleziska] [pudla]", "ile znalezisk konczy lokacje, ile pudel pod rzad (domyslnie 3 i 2)" },
    { "lazik zasieg [n]", "nie dalej niz n lokacji od startu (0 = bez limitu)" },
    { "lazik obszar wl|wyl", "trzymaj sie obszaru startu (GMCP)" },
    { "lazik teren wl|wyl", "wchodz tylko w teren otwarty: las, trakt, rownina, wzgorza, bagno, gory" },
    { "lazik paprotka wl|wyl", "w oknie kwiatu paproci szukaj paprotki zamiast ziol" },
    { "lazik po-walce wl|wyl", "walka = pauza i powrot do szukania po 'Zabiles' (domyslnie wl; wyl = stop jak dawniej)" },
    { "lazik odstep [min]", "pomijaj lokacje przeszukane w ostatnich [min] minutach (0 = tylko ten przebieg)" },
  },
  code = function() L.komenda("") end,
}
wl.komenda{
  komenda = "lazik [...]", regex = "^lazik (.+)$", sample = "lazik start", grupa = "zielarstwo", ukryta = true,
  opis = "podkomendy lazika (patrz 'lazik')",
  code = function() L.komenda(matches[2]) end,
}
wl.komenda{
  komenda = "wl lazik", regex = "^wl lazik$", sample = "wl lazik", grupa = "diagnostyka",
  opis = "diagnostyka lazika: faza, lokacja z GMCP (rodzaj terenu), szukanie, timery, ostatnie zdarzenia",
  code = function() L.diagnostyka() end,
}

-- Klawisz F9 = lazik stop (wolny wg przyklad.lua; sprawdza wl.checkConflicts).
local klawisz = {
  path = "/nowe/lazik/klawisz-stop", name = "lazik F9 stop", active = true,
  keyCode = 0x01000030 + 8, keyModifier = 0,
  code = function()
    -- F9 = "stoj" dla kazdego automatu: gornik i drwal (modules/gornik.lua,
    -- modules/drwal.lua) tez. Drwal w lesie jedzie lazikiem - jego stop
    -- zatrzymuje oba.
    local Gm = rawget(wl, "gornik")
    if Gm and type(Gm.stan) == "table" and Gm.stan.aktywny then return Gm.stop() end
    local Dr = rawget(wl, "drwal")
    if Dr and type(Dr.stan) == "table" and Dr.stan.aktywny then return Dr.stop() end
    if L.stan.aktywny then L.stop() else info("nie chodze (F9 zatrzymuje lazika, gornika i drwala)") end
  end,
}
if wl.checkConflicts(klawisz) then wl.key(klawisz) end

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Wszystkie ponizsze tylko CZYTAJA linie i ustawiaja stan lazika; komendy
-- wysyla maszyna stanow ze swoich timerow. Zadna z tych linii nie jest
-- obslugiwana przez wysylajacy element starego zestawu (paczka podnosi na
-- "Nie widzisz zadnego wyjscia" zdarzenie moveNoExit dla speedwalka, legacy
-- "wykonujesz inna czynnosc" kasuje powtorki z ekranu) - dlatego obserwator.

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

trigger{
  path = "/nowe/lazik/rozgladasz", name = "lazik-rozgladasz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac (.+)\\.$" } },
  sample = "Rozgladasz sie na wszystkie strony, po czym zaczynasz szukac ziol.",
  code = function() L.szukaniePrzyjete(matches[2]) end,
}
trigger{
  path = "/nowe/lazik/nic", name = "lazik-nic", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Szukasz wszedzie, ale nie znajdujesz zadnych ziol\\.$" },
    { "regex", "^[> ]*Nie znajdujesz zadnych ziol\\. Wydaje ci sie ze .+ tutaj nie rosnie\\.$" },
  },
  sample = "Szukasz wszedzie, ale nie znajdujesz zadnych ziol.",
  code = function() L.wynik(false) end,
}
-- "Nie udalo ci sie znalezc niczego interesujacego." pada WYLACZNIE po
-- "szukaj <nazwa, ktorej gra nie zna>" (kwiatu paproci, jemiole) - i po
-- "przeszukaj cialo". Dla lazika: zla komenda szukania.
trigger{
  path = "/nowe/lazik/zla-nazwa", name = "lazik-zla-nazwa", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Nie udalo ci sie znalezc niczego interesujacego\\.$" } },
  sample = "Nie udalo ci sie znalezc niczego interesujacego.",
  code = function()
    local S = L.stan
    -- Od 02.10.2026 lowiectwo przeszukuje KAZDE cialo i dostaje ta sama
    -- linie, gdy cialo jest puste - to jego odpowiedz, nie nasza.
    local Lw = rawget(wl, "lowiectwo")
    local fazaLw = type(Lw) == "table" and type(Lw.stan) == "table" and Lw.stan.faza or ""
    if fazaLw == "szukam" or fazaLw == "szukam-trwa" then return end
    if S.aktywny and S.faza == "szukanie" then
      L.zatrzymaj("gra nie zna '" .. S.szukanie.komenda .. "' - zmien: lazik szukaj [co]")
    end
  end,
}
trigger{
  path = "/nowe/lazik/zajety", name = "lazik-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() L.zajety() end,
}
-- Ruch sie nie udal (brzmienia z logow; liczby = wystapienia w 41 logach).
trigger{
  path = "/nowe/lazik/ruch-nieudany", name = "lazik-ruch-nieudany", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Nie widzisz zadnego wyjscia prowadzacego na (.+)\\.$" },                       -- 238
    { "regex", "^[> ]*Schodzisz z traktu na (.+), lecz zawracasz nie znalazlszy sciezki\\.$" },       -- 125
    { "regex", "^[> ]*Probujesz przedrzec sie przez geste zarosla, ale ci sie to nie udaje\\.$" },    -- 11
    { "regex", "^[> ]*Nagle ku twojemu przerazeniu, w miejscu gdzie chciales postawic stope zauwazasz .+ nie isc w tym kierunku\\.$" }, -- 11
    { "regex", "^[> ]*Gdzie\\? Na gore\\? Nie umiesz latac\\.\\.\\.$" },                              -- 6
    { "regex", "^[> ]*Pewnie ruszasz w ciemnosc probujac zejsc z wytyczonego szlaku, lecz w ostatniej chwili zatrzymujesz sie o krok nad przepascia!$" },
    { "regex", "^[> ]*Brama prowadzaca (?:na|do) .+ jest zamknieta\\.$" },
    { "regex", "^[> ]*Brama jest w tej chwili zamknieta\\.$" },
    { "regex", "^[> ]*Kamienna plyta jest zamknieta\\.$" },
    { "regex", "^[> ]*Dalej wstep maja tylko Dzieci Natury i ich goscie\\.$" },
    { "regex", "^[> ]*Nie masz pozwolenia na wejscie to tego pokoju\\. Sprobuj przespac sie w innym\\.$" },
    { "regex", "^[> ]*.+ zagradza przejscie na .+\\.$" },
    { "regex", "^[> ]*.+ zastawia droge w tym kierunku\\.$" },
    { "regex", "^[> ]*.+ blokuje ci droge ucieczki na .+\\.$" },
    { "regex", "^[> ]*Nie mozesz wyjsc siedzac!$" },
  },
  sample = "Nie widzisz zadnego wyjscia prowadzacego na zachod.",
  code = function() L.ruchNieudany(txt.clean(rawget(_G, "line") or matches[1] or "")) end,
}
-- Walka: stop. (zbrojmistrz i alarmy czytaja te linie tez - obserwatory.)
trigger{
  path = "/nowe/lazik/walka", name = "lazik-walka", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*[A-Z].+ atakuje cie!$" },                          -- 432
    { "regex", "^[> ]*[A-Z].+ przebija sie przez twoja obrone!$" },      -- 369
    { "regex", "^[> ]*Koncentrujesz sie na walce z .+\\.$" },            -- 1998
    { "regex", "^[> ]*Wpadasz w panike!$" },                             -- 8
  },
  sample = "Wielki niebiezpieczny wilk atakuje cie!",
  code = function() L.walka(rawget(_G, "line") or matches[1] or "") end,
}
-- KONIEC WALKI -> wracamy do szukania (zgloszenie 27.09.2026: "jak szukanie
-- ziol przerwie walka, lazik sam nie wraca do szukania i chodzenia"). Te same
-- linie maja swoje triggery w profilu (kosztownosci zbiera lup), w dzienniku
-- bossow i w expowisku - wszystkie tylko czytaja, my tez.
trigger{
  path = "/nowe/lazik/zabity", name = "lazik-zabity", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zabiles ([^.]+)\\." } },
  sample = "Zabiles wielka oslizgla osmiornice.",
  code = function() L.koniecWalki("Zabiles " .. txt.clean(matches[2] or "")) end,
}
trigger{
  path = "/nowe/lazik/zabity-druzyna", name = "lazik-zabity-druzyna", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][a-z]+) zabil ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabila ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabilo ([^.]+)\\." },
  },
  sample = "Gorzom zabil czerwonookiego wychudzonego hobgoblina.",
  code = function() L.zabilKtos(matches[2], matches[3]) end,
}
-- Gra mowi WPROST, ze walka sie skonczyla - pewniejsze niz trup (po trupie
-- moze byc jeszcze nastepny przeciwnik). Liczby = wystapienia w 48 logach.
trigger{
  path = "/nowe/lazik/koniec-walki", name = "lazik-koniec-walki", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Uspokajasz sie\\.$" },                  -- 505
    { "regex", "^[> ]*Uciekles ([^.]+)\\.$" },                -- 228 (panika albo wyjscie z walki)
    { "regex", "^[> ]*Udalo ci sie gdzies uciec!$" },         -- 9   (po panice, w nowej lokacji)
    { "regex", "^[> ]*Twoja trwoga mija\\.$" },               -- 10
  },
  sample = "Uspokajasz sie.",
  code = function() L.koniecWalki(txt.clean(rawget(_G, "line") or matches[1] or "koniec walki")) end,
}
-- SMIERC NAJEMNIKA: stop. Zabojca moze byc czymkolwiek ("Tytaniczny ogromny
-- troll zabil Gorzoma." - trzy slowa, wiec wzorzec wyzej go nie lapie),
-- dlatego sprawdzamy OFIARE (wl.najemnik.czyZnany, takze w bierniku).
trigger{
  path = "/nowe/lazik/najemnik-zginal", name = "lazik-najemnik-zginal", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(.+) zabil ([A-Z][a-z]+)\\.$" } },
  sample = "Tytaniczny ogromny troll zabil Gorzoma.",
  code = function()
    if L.czyNasz(matches[3]) then L.najemnikZginal(matches[3], txt.clean(matches[2] or "")) end
  end,
}
-- "X atakuje Gorzoma." (329) - stop tylko, gdy to NASZ najemnik (wl.najemnik).
trigger{
  path = "/nowe/lazik/walka-najemnik", name = "lazik-walka-najemnik", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*[A-Z].+ atakuje ([A-Z][a-z]+)\\.$" } },
  sample = "Wielki niebiezpieczny wilk atakuje Gorzoma.",
  code = function() L.atakNaKogos(matches[2]) end,
}
-- WODA. Zgloszenie 27.09.2026 + log 2026-09-27#09-59-24 (trzy wpadniecia,
-- wszystkie identyczne). Ten trigger NIE jest obserwatorem: to on uruchamia
-- wyjscie z wody, czyli komende do gry (wysyla ja maszyna, L.wyjdzZWody).
-- W starym zestawie nic tych linii nie lapie - kolizji nie ma zadnej.
trigger{
  path = "/nowe/lazik/woda", name = "lazik-woda", active = true,
  patterns = {
    { "regex", "^[> ]*Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z .+!$" },  -- 3
    { "regex", "^[> ]*Utrzymujesz sie na powierzchni wody\\.$" },                                        -- 18
    { "regex", "^[> ]*Nie udaje ci sie utrzymac na powierzchni i zanurzasz sie pod wode\\.$" },           -- 1
    { "regex", "^[> ]*Jestes pod woda\\.$" },                                                            -- 20
    { "regex", "^[> ]*Dlawisz sie woda, a twoje pluca nie maja czym oddychac\\.$" },                      -- 11
  },
  sample = "Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!",
  code = function() L.woda(rawget(_G, "line") or matches[1] or "") end,
}
-- "Przeplywasz na brzeg." (3) - uwaga, jest tez "Przeplywasz na zachod." (4),
-- czyli plyniecie kierunkiem; tu chodzi tylko o wyjscie z wody.
trigger{
  path = "/nowe/lazik/woda-koniec", name = "lazik-woda-koniec", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Przeplywasz na brzeg\\.$" } },
  sample = "Przeplywasz na brzeg.",
  code = function() L.naBrzegu(txt.clean(rawget(_G, "line") or "")) end,
}
-- Najemnik: zgubiony / dobiegl (68 / 72 w logach).
trigger{
  path = "/nowe/lazik/najemnik-zgubiony", name = "lazik-najemnik-zgubiony", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Gdzies po drodze zagubiles ([A-Z][a-z]+)\\.$" } },
  sample = "Gdzies po drodze zagubiles Gorzoma.",
  code = function() L.najemnikZgubiony(matches[2]) end,
}
trigger{
  path = "/nowe/lazik/najemnik-dobiegl", name = "lazik-najemnik-dobiegl", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][a-z]+) wbiega lekko zdyszany\\.$" },            -- 78
    { "regex", "^[> ]*Za toba przybywa ([A-Z][a-z]+)" },                       -- 10 739 (tez "... unoszacy sie na powierzchni wody.")
    { "regex", "^[> ]*Za toba przybywaja ([A-Z][a-z]+)" },                     -- 11 ("Grunlu, Krynnn i Gorzom")
  },
  sample = "Gorzom wbiega lekko zdyszany.",
  code = function() L.najemnikDobiegl(matches[2] or txt.clean(rawget(_G, "line") or "")) end,
}
-- Pelny sloik (sloiki.lua liczy pojemnosc; tu tylko ostrzezenie dla chodzacego).
trigger{
  path = "/nowe/lazik/sloik-pelny", name = "lazik-sloik-pelny", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*\\t?(.+) jest zbyt ciezk\\w+ i nie wejdzie do otwartego (.+ sloika)\\.$" } },
  sample = "Wlosiasty lisc jest zbyt ciezki i nie wejdzie do otwartego szklanego niebieskawego sloika.",
  code = function()
    local S = L.stan
    if not S.aktywny then return end
    L.licznik.pelnychSloikow = (L.licznik.pelnychSloikow or 0) + 1
    local Sl = rawget(wl, "sloiki")
    if Sl and Sl.ust and Sl.ust.nowy then
      -- sloiki wysla "wez sloik z plecaka" i wloza ziola z rak do nowego;
      -- dajemy im na to czas, zanim wyslemy kolejne "szukaj"
      if S.faza == "po-znalezisku" then L.zaplanuj("maks", L.WYMIANA_SLOIKA_S, L.poCiszy) end
      cicho("sloik pelny - sloiki biora nowy z plecaka, czekam")
    elseif L.licznik.pelnychSloikow <= 1 then
      info(W.kz("uwaga") .. "sloik pelny - ziolo zostalo w rekach (sloiki nowy wl = sam wezmie nastepny z plecaka)<reset>")
    end
  end,
}
-- MODLITWA W TOKU (punkt 8 w naglowku). Ruch w jej trakcie ja przerywa - 2.10.2026
-- lazik ruszyl w srodku Twojego leczenia: "Otwierasz dlonie i slowami zaklecia
-- przywolujesz na ich powierzchnie zlociste, lsniace symbole." -> "(lazik)
-- czysto ... ide dalej" -> "Nie mozesz opanowac otaczajacej cie energii i ruchu
-- jednoczesnie." Policzone w 64 logach: 8139 startow, a w 97,5 % z nich jedna
-- z linii konca w ciagu 25 linii (wynik leczenia, lancy, sfery albo porazka);
-- reszte zamyka L.MODLITWA_S. Obserwatory - tylko notuja, kiedy postac jest
-- zajeta.
trigger{
  path = "/nowe/lazik/modlitwa-start", name = "lazik-modlitwa-start", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy" },
    { "regex", "^[> ]*Inkantujesz slowa zaklecia\\.$" },
  },
  sample = "W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy do Graama.",
  code = function() L.modlitwaStart() end,
}
trigger{
  path = "/nowe/lazik/modlitwa-koniec", name = "lazik-modlitwa-koniec", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Wyciagasz reke nad zranion" },                       -- leczenie (siebie i najemnika)
    { "regex", "posylasz go w strone " },                                   -- lanca
    { "regex", "^[> ]*Otwierasz dlon i uwalniasz " },                        -- sfera
    { "regex", "umyka ci\\.$" },                                            -- "Skupienie niezbedne od tej modlitwy umyka ci."
    { "regex", "^[> ]*Nagle tracisz koncentracje nad zakleciem" },
    { "regex", "^[> ]*Cel twojego zaklecia gwaltownie i niespodziewanie zniknal\\.$" },
  },
  sample = "Wyciagasz reke nad zranionym miejscem, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.",
  code = function() L.modlitwaKoniec() end,
}

-- Kazda linia: cisza po znalezisku. "^" lapie wszystko - rejestrowane wprost,
-- jak podajnik blokow (wspolne/bloki.lua); kontrola kolizji nie ma tu sensu.
wl.remember("triggers", tempRegexTrigger("^", function() L.liniaGry() end))

-- ===========================================================================
-- GMCP
-- ===========================================================================

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Room.Info", function()
    local g = rawget(_G, "gmcp")
    local info = g and g.Room and g.Room.Info
    if type(info) == "table" then L.lokacjaInfo(info) end
  end))
  wl.remember("handlers", rejestruj("gmcp.Room.Glance", function()
    local g = rawget(_G, "gmcp")
    local glance = g and g.Room and g.Room.Glance
    if type(glance) == "table" then L.lokacjaGlance(glance) end
  end))
  wl.remember("handlers", rejestruj("gmcp.Char.Vitals", function()
    local g = rawget(_G, "gmcp")
    local v = g and g.Char and g.Char.Vitals
    if type(v) == "table" then L.witalne(v) end
  end))
end

-- ===========================================================================
-- Start modulu
-- ===========================================================================

L.wczytajMape()
usypStaryLazik()
L.odczytajGmcp()

end
