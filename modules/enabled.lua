-- ---------------------------------------------------------------------------
-- modules/enabled.lua - lista NOWYCH modulow do zaladowania.
--
-- Sciezki wzgledem katalogu modules/. Kolejnosc ma znaczenie: modul moze
-- korzystac z rzeczy zdefiniowanych przez wczesniejszy.
--
-- Kazdy modul to plik, ktory ZWRACA funkcje przyjmujaca wl:
--
--     return function(wl)
--       if wl.checkConflicts{ regex = "^/cos$" } then
--         wl.remember("aliases", tempAlias("^/cos$", function()
--           wl.info("dziala")
--         end))
--       end
--     end
--
-- Wzorzec startowy: modules/przyklad.lua (wylaczony, do skopiowania).
--
-- WAZNE: nowe rzeczy rejestruj zawsze przez wl.remember(...), inaczej nie
-- zostana posprzatane przy przeladowaniu i zrobia sie duplikaty.
-- ---------------------------------------------------------------------------

return {

  -- Fundament (krok 2 planu). Kolejnosc ma znaczenie: baza i bloki korzystaja
  -- z wl.txt. Same nie robia nic widocznego w grze poza trzema aliasami
  -- diagnostycznymi: "wl baza", "wl baza test", "wl bloki".
  "wspolne/narzedzia.lua",   -- wl.txt   - trim, clean, norm, split...
  "wspolne/baza.lua",        -- wl.baza  - trwaly zapis nad db: Mudleta
  "wspolne/bloki.lua",       -- wl.blok  - przechwytywanie wieloliniowych blokow

  -- Wiedza o grze (krok 2b planu).
  "wiedza/skale.lua",         -- wl.skale      - slowa Warlocka na liczby (gra NIE podaje liczb)
  "wiedza/kolory.lua",        -- wl.kolory     - JEDNA paleta: cztery osie walki, zywiolaki, magia
  "wiedza/legendy.lua",       -- wl.legendy    - wiedza z wiki: runy nazw, poswiaty, unikaty, typy broni, warstwy zbroi
  "wiedza/ocen.lua",          -- wl.ocen       - rozbior "ocen" (czyste funkcje, zero triggerow)
  "wiedza/lup.lua",           -- wl.lup        - rozbior komunikatow o lupie
  "wiedza/widok.lua",         -- wl.widok      - ramki, paski, tabele w ASCII
  "wiedza/zbrojownia.lua",    -- wl.zbrojownia - baza przedmiotow + szukanie
  "wiedza/zbrojownia_ui.lua", -- nasluch "ocen" -> baza, oraz komenda "zb"
  "wiedza/ziola.lua",         -- wl.ziola      - slownik gatunkow ziol, rozpoznawanie z opisu
  "wiedza/bossowie.lua",      -- wl.bossowie   - slownik bossow: kto jest bossem, dopasowanie w kazdym przypadku

  -- Bramka najemnika. Serwer opisuje dzialania Gorzoma W DRUGIEJ OSOBIE,
  -- slowo w slowo tak samo jak Twoje - w tresci linii nie ma ZADNEGO markera,
  -- ktory by je odroznial (zmierzone: 106 wystapien w sesji z 14.09.2026).
  -- Modul nic nie wysyla do gry; wystawia tylko flage wl.najemnik.teraz()
  -- dla innych modulow, zeby jego pawez nie trafila do katalogu jako Twoja.
  -- MUSI stac przed walka.lua, ktore z tej flagi korzysta. W grze: "wl najemnik".
  "najemnik.lua",

  -- Czym bije ktory mob. Czyta linie "<Mob> wyprowadza ciecie <bronia>"
  -- i odklada pare (mob, bron) do katalogu znalezisk jako skad = "walka" -
  -- dzieki temu "zb z [mob]" i podpowiedz po zabiciu wiedza o broni ZANIM
  -- cialo sie rozlozy. Nic nie wysyla do gry. Stoi PO najemnik.lua (odsiewa
  -- ciosy Gorzoma) i PO zbrojownia.lua (do niej pisze). W grze: "wl walka".
  "walka.lua",

  -- Jeden klawisz (ctrl+\) robi to, co pasuje do lokacji: otwiera brame
  -- (i uczy sie, ktorym czasownikiem), poi Ciebie i najemnika, kupuje bilet
  -- na balon, ktory wlasnie wyladowal, czyta tablice, wchodzi w wyjscie
  -- nazwane. Kontekst z GMCP paczki (Room.Glance: drzwi, usluga, wyjscia)
  -- i z linii gry. WYSYLA komendy - ale tylko po nacisnieciu klawisza
  -- (wyjatek: rozkaz picia dla najemnika tuz po Twoim "f"). Stoi PO
  -- najemnik.lua (bramka odroznia "Pijesz" Twoje od Gorzoma).
  -- W grze: ctrl+\ , "wl podreczny".
  "podreczny.lua",

  -- Bossowie. Dziennik zabic ("Zabiles <boss>" -> czas i miejsce z GMCP),
  -- alarm z ramka, gdy boss pojawi sie w linii z gry (co nosi wartego uwagi,
  -- czym bije, kiedy ostatnio zabity), karta "bossowie [imie]". Nic nie
  -- wysyla. Czyta katalog zbrojowni (co boss nosil) - stoi PO zbrojownia.lua
  -- i PO walka.lua (bron z walki jest w tym samym katalogu).
  -- W grze: bossowie, bossowie [imie], bossowie dziennik, wl bossowie.
  "bossowie.lua",

  -- Zielnik. Po "Znajdujesz <ziolo>" mowi, co to jest, zapisuje miejsce
  -- (obszar z GMCP) i WYSYLA "ocen <ziolo>" (tryb: zielnik auto). Blok
  -- "ocen" ziola dostaje od nasluchu zbrojowni (zbrojownia_ui.lua), wiec
  -- MUSI stac po nim i po wiedza/ziola.lua. Przy ladowaniu usypia stary
  -- skrypt "Zielnik nowy" z profilu (dwa zielniki = dwie oceny).
  -- W grze: "zielnik", "wl zielnik".
  "zielnik.lua",

  -- Zawartosc pojemnika ("ob plecak", ctrl+p, /oslo, /owor) jako rysunek
  -- plecaka: kategorie obok siebie, szerokosc z okna gry. Klasyfikuje po
  -- rzeczowniku i pyta zielnik (gatunki ziol) oraz zbrojownie (Suma,
  -- ochrona) - MUSI stac po nich. Nic nie wysyla; kasuje z ekranu oryginalna
  -- linie gry (wl plecak surowe). Przy ladowaniu wylacza trigger paczki
  -- "plecaki" i zdejmuje aliasy starego skryptu "Pojemniki" (dwa rysunki).
  -- W grze: ob plecak, wl plecak.
  "plecak.lua",

  -- Sloiki na ziola: reguly "gatunek -> sloik" (kwiat paproci osobno),
  -- auto-chowanie po znalezisku (zaczep z zielnik.lua), przesypywanie
  -- jedna komenda, licznik zapelnienia z wagami z zielnika. Po zielniku
  -- (nazwy, liczba mnoga) i po plecaku (rysunek sloika przelicza licznik).
  -- W grze: sloiki, sloiki auto wl, sloiki przesyp ..., wl sloiki.
  "sloiki.lua",

  -- Zbrojmistrz. Z linii "Masz na sobie ..." / "Trzymasz ..." (odpowiedz na
  -- "i") trzyma, co nosisz i czym walczysz - rysuje manekin z warstwami
  -- zbroi i dziurami (wiedza z wiki: wl.legendy). Z linii walki o ciosach
  -- w Ciebie pisze kronike ran (gdzie trafiaja, na czym staja). Po "ocen"
  -- dopowiada runy nazwy, poswiate, legende z wiki i porownanie z tym, co
  -- masz. Nic nie wysyla. Stoi PO zbrojowni (czyta katalog), PO najemniku
  -- (bramka: "Masz na sobie" po "narozkaz inwentarz" to najemnik).
  -- W grze: manekin, kronika, wl zbrojmistrz.
  "zbrojmistrz.lua",

  -- Kalendarz Orchii: zegar gry liczony z czasu realnego (doba = 2 h, doba
  -- zaczyna sie o nieparzystej godzinie + 20:30), fazy ksiezyca z modelu
  -- 28-dniowego sprawdzanego kazda obserwacja, alarm i pasek na PELNIE
  -- (kwiat paproci). Czyta "data", "czas", "ob niebo/ksiezyc", wschody
  -- i zachody; nic nie wysyla sam (kalendarz sync / kalendarz auto - na
  -- zyczenie). Usypia stary skrypt "Kalendarz najnowszy" z profilu.
  -- Stoi PO zbrojowni (miejsce z GMCP do bazy). W grze: kalendarz, wl kalendarz.
  "kalendarz.lua",

  -- Lazik zielarski: sam chodzi po terenie (DFS po id lokacji z GMCP,
  -- tylko kierunki, cofa sie ze slepych uliczek) i w kazdej lokacji WYSYLA
  -- "szukaj ziol" wg reguly 3 znaleziska / 2 pudla. Znaleziska dostaje
  -- z zielnika (zaczep w Z.znaleziono), czeka na "ocen" zielnika i chowanie
  -- sloikow (cisza), w oknie kwiatu paproci pyta kalendarz - stoi PO nich.
  -- Stop na walke, reczny ruch, malo zdrowia; pauza na zmeczenie i zgubionego
  -- najemnika. Przy ladowaniu usypia stary skrypt "Lazik zielarz 2B" z profilu.
  -- W grze: lazik, lazik start, lazik stop (F9), lazik wroc, lazik mapa, wl lazik.
  "lazik.lua",

  -- Lazik po expowiskach: tryb "exp" lazika. Chodzenie robi lazik.lua (ten sam
  -- DFS po id z GMCP, ta sama mapa), tutaj jest tylko walka: w kazdej lokacji
  -- "gzabij wszystkich", w trybie zaslony jeszcze "przejdz za najemnika"
  -- (Twoj ctrl+1), i czekanie, az zginie ostatni wrog z bialej listy obszaru.
  -- Kto stoi w lokacji, bierze z gmcp.Objects (paczka warlock_scripts).
  -- Biala liste celow zasiewa z katalogu znalezisk zbrojowni - MUSI stac po
  -- zbrojownia.lua, po najemnik.lua (bramka i imiona), po bossowie.lua
  -- (boss w lokacji = stop) i po lazik.lua (rejestruje sie jako jego tryb).
  -- W grze: lazik exp, lazik exp start, wl exp, wl obiekty.
  "expowisko.lua",

  -- Lowiectwo: oprawianie cial JEDNA komenda na raz ("wytnij X z ciala")
  -- zamiast serii 25 komend z aliasu /low, i wiedza o tym, co wychodzi
  -- z ktorego gatunku. Pudlo ("W ciele X nie ma niczego takiego") nie jest
  -- wieczne: ma znacznik epoki umiejetnosci i wraca do prob po awansie
  -- ("Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily
  -- sie") albo po piatym ciele gatunku. Stoi PO wiedza/lup.lua (klucz
  -- gatunku) i PO wiedza/widok.lua (tablica). Przy ladowaniu usypia dwa
  -- triggery profilu: "lowca" (wysyla /low) i "w ciele nie ma" (kasuje
  -- z ekranu linie, z ktorych sie uczymy).
  -- W grze: lowiectwo, lowiectwo tnij (ctrl+L), wl lowiectwo.
  "lowiectwo.lua",

  -- Skroty klawiszowe do wlasnych aliasow gracza: ctrl+w = /nw (najemnik
  -- wspiera w walce). Klawisz rozwija alias przez expandAlias, wiec robi
  -- dokladnie to, co wpisanie aliasu z reki. W grze: ctrl+w, "wl klawisze".
  "klawisze.lua",

  -- Kolorowanie linii, ktore nie powinny umknac. Nic nie wysyla do gry -
  -- czyta linie i zmienia jej kolor. W grze: "wl alarmy".
  "alarmy.lua",

  -- Pekla Twoja bron ("<nazwa> peka!!!", bez "dzierzona przez"): WYSYLA
  -- "odloz zlamane bronie", "wez miecz z plecaka", "dobadz miecza" i mowi,
  -- jak poszlo (glosno, gdy w plecaku nie ma zapasu). Alarm "pekniecie"
  -- wtedy tylko koloruje linie. W grze: "bron", "bron wl|wyl".
  "bron.lua",

  -- Test antybotowy: gra przenosi postac do "Tajemniczego surowego medrca"
  -- i czeka na odpowiedzi (06.10.2026 nikt nie odpowiedzial - kula u nogi).
  -- Modul NIC nie wysyla i za Ciebie nie odpowiada: rysuje ramke ze
  -- sciagawka, gra dzwiek co 30 s, pokazuje dymek Windows, miga na pasku
  -- zadan i zatrzymuje lazika. Stoi PO alarmy.lua (czerwien krytycznych)
  -- i PO lazik.lua (zatrzymuje go). W grze: "medrzec", "medrzec test".
  "medrzec.lua",

  -- Kuc i woz: zaprzeganie jedna komenda. "kuc zaprzeg" WYSYLA po kolei
  -- "kzaloz oglowie kucowi", "kprzyczep wodze kucowi", "zaprzegnij kuca do
  -- wozu" i "wejdz na woz" - kazda dopiero po odpowiedzi gry na poprzednia;
  -- gdy prowadzisz kuca za wodze, wstawia "kpusc kuca". "kuc prowadz" =
  -- oglowie, wodze, "kchwyc kuca". Pamieta, gdzie zostawiles woz (GMCP).
  -- Stoi PO najemnik.lua (bramka: odpowiedzi w oknie rozkazu to najemnik).
  -- W grze: kuc, kuc zaprzeg, kuc prowadz, kuc pusc, kuc stop.
  "kuc.lua",

  -- Automatyczny gornik: WYSYLA cykl "wloz rudy do wozu", "wez bale z wozu",
  -- wejscie do kopalni, droga do sciany, "ustaw bal" x2 + "wsun bal" (podpora),
  -- "kuj na X" az do "Sciana peka", "wez rudy", powrot - i od nowa. Kazda
  -- komenda po odpowiedzi gry; w trakcie kucia nic (kazda komenda je przerywa).
  -- Baza kopaln w Database_wlgornik.db, uczy sie komendy wejscia z Twojego
  -- recznego wejscia (sysDataSendRequest). Usypia stary skrypt "Gornik" z
  -- profilu i przejmuje jego /gs. Stoi PO wiedza/lup.lua (listy, liczebniki),
  -- PO najemnik.lua (bramka) i PO kuc.lua (czy siedzisz na wozie).
  -- W grze: gornik, gornik start [n], gornik stop (F9), gornik raz, /gs, wl gornik.
  "gornik.lua",

  -- Automatyczny drwal: WYSYLA "zetnij drzewo", czeka, az drzewo padnie,
  -- "ociosaj drzewo" do "Nie mozesz juz bardziej obciosac...", "wez bale" +
  -- "wloz bale do wozu" do pustej ziemi - i nastepne drzewo. "drwal start"
  -- jedzie potem wozem do nastepnej lokacji lasu jako TRYB lazika ("wejdz na
  -- woz" przed ruchem, "zejdz z wozu" po). Stoi PO lazik.lua (tryb), PO
  -- kuc.lua (czy siedzisz na wozie), PO najemnik.lua (bramka) i PO wiedza/lup.lua.
  -- W grze: drwal, drwal tutaj, drwal start [kierunek], drwal stop (F9), wl drwal.
  "drwal.lua",

  -- Kolory linii walki: JEDEN malarz na linie. Barwa mowi kto kogo (cztery
  -- osie), jasnosc - jak mocno (0-9 na wspolnej skali). Przy ladowaniu wygasza
  -- kolorowanie walki z paczki warlock_scripts (foldery bez_obrazen,
  -- ciosy_obrazenia, spece + zgony/ataki/opis_walki) i Twoj trigger
  -- "niewielkie rana" - inaczej dwa zestawy nadpisywalyby sie nawzajem.
  -- Liczniki /stats def przejmuje po nich. Nic nie wysyla do gry.
  -- Stoi PO najemnik.lua (imiona naszych) i PO wiedza/kolory.lua (paleta).
  -- W grze: wl kolory.
  "walka_kolory.lua",
  -- Kolory czarow i modlitw: sila uderzenia lancy na tej samej rampie, co
  -- ciosy bronia (os "ja -> wrog"), blekity na leczeniu. Bierze barwy
  -- z wl.kolory - nic nie wysyla do gry. W grze: "wl magia".
  "magia.lua",

  -- Spis komend. MUSI byc ostatni: czyta wl.komendy, ktore wypelniaja
  -- wszystkie wczesniejsze moduly przez wl.komenda{...}. W grze: "indra-pomoc".
  "pomoc.lua",

  -- "przyklad.lua",

}
