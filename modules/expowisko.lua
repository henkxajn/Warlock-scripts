-- ---------------------------------------------------------------------------
-- modules/expowisko.lua - LAZIK PO EXPOWISKACH: chodzi i bije moby
-- (wl.expowisko). Tryb "exp" lazika: chodzenie zostaje w modules/lazik.lua,
-- tutaj jest tylko to, co sie robi W LOKACJI - walka.
--
-- PO CO. Uzytkownik (25.09.2026): "zrobmy dodatkowy modul w laziku, aby lazil
-- po expowiskach i expil, zabijajac NPC. 2 opcje: pierwsza ot tak, gdzie nie
-- uzywamy Gorzoma jako walczacego w pierwszej linii i zaslaniajacego, a druga
-- gdzie od razu na wejscie na lokacje wykonujemy komende, ktora kaze Gorzomowi
-- mnie zaslonic (ctrl+1). Jak zabijemy wszystkich wrogow na lokacji to idziemy
-- dalej." Oraz: "podzielmy to na domeny gry - na Orchii nie bije orkow, bo to
-- inne orki, sa dobre; orki bije w Srodziemiu".
--
-- TWOJA RUTYNA Z LOGOW (2026-09-17#11-46-46, linie 4425-5029) - modul robi
-- doslownie to samo:
--   n                                     <- ruch (to robi lazik)
--   Mur wschodni.
--   Sa tutaj trzy widoczne wyjscia: ...
--   Wytatuowany ..., przebiegly ... i czerwonooki mlody hobgoblin.
--   gzabij wszystkich                     <- 321 razy w 7 logach
--   Atakujesz wytatuowanego ..., ... i czerwonookiego mlodego hobgoblina.
--   przejdz za gorzoma                    <- 300 razy (ctrl+1)
--   Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.
--   Zabiles wytatuowanego doswiadczonego hobgoblina.
--   Koncentrujesz sie na walce z przebieglym chudym hobgoblinem.   <- gra SAMA
--   Gorzom zabil czerwonookiego wychudzonego hobgoblina.
--   ... Zabiles ostatniego ...
--   w                                     <- dalej
--
-- TRZY RZECZY, KTORE TO UPRASZCZAJA (zmierzone na 7 logach, 1074 zabicia)
--   1. "gzabij wszystkich" atakuje WSZYSTKICH naraz (470 razy "Atakujesz A, B,
--      C."), a po kazdym trupie gra SAMA bierze nastepnego celu ("Koncentrujesz
--      sie na walce z ..." 828 razy). Jedna komenda na lokacje, zero celowania.
--      Gdy juz walczysz, ta sama komenda daje tylko "Tak, tak." (29 razy).
--   2. Kto stoi w lokacji, mowi GMCP: gmcp.Objects.Nums / .Data (paczka
--      warlock_scripts, walka/walka.lua). Nie parsujemy linii "A, B i C." -
--      ta miesza moby z przedmiotami i trupami ("Kosc piekielnego ogara i dluga
--      ostra halabarda.") i liczy je slownie ("dwa wytatuowane chude hobgobliny").
--   3. "przejdz za najemnika" dziala BEZ IMIENIA (2 razy w logach, te same
--      odpowiedzi co "przejdz za gorzoma") - nie trzeba odmieniac Gorzom /
--      Grunlu / Brumb.
--
-- CZEGO MODUL NIE ROBI, SWIADOMIE
--   - nie zbiera lupu: robi to TWOJ trigger z profilu "kosztownosci"
--     (aktywny, na "Zabiles" i "<Imie> zabil": "wez kosztownosci z ciala;
--     wloz monety do plecaka;wloz symbole do plecaka;wez kosztownosci;/zsk" -
--     1084 razy w logach). Modul tylko CZEKA, az ta paczka komend ucichnie,
--     bo rytual pogrzebowy jest czynnoscia czasowa;
--   - nie rzuca lancy sam - rzuca ja GRA z listy 'mustaw'; modul tylko te
--     liste przelacza (E.ust.magia; "wyl" = nic nie czaruje, takze nie leczy);
--   - nie oprawia cial sam: robi to modules/lowiectwo.lua (tryb auto), a lazik
--     czeka z ruchem, az skonczy (L.czekajNaCzynnosc, 02.10.2026);
--   - nie ucieka przy niskim zdrowiu - alarm i stop. Wejscie w nieznana
--     lokacje w trakcie walki bywa gorsze niz stanie w niej;
--   - nie wzywa nowego najemnika (kosztuje: "Wzywasz Gorzoma, placac
--     30 zlotych i 48 srebrnych monet.").
--
-- BEZPIECZENSTWO (bo bot bije, a nie zbiera kwiatki)
--   1. ZAMEK NA OBSZAR domyslnie wlaczony. Kazde expowisko to osobny obszar
--      w GMCP - zmierzone na Twojej bazie: "Gobory", "Trakt_Krolewski,
--      hobgobliny", "Dol-Guldur, Wieza", "Moria, Kopalnia03", "Gory,
--      Jaskinie_Goblinow". Bot nie wyjdzie z obszaru, w ktorym go puscisz.
--   2. BIALA LISTA GATUNKOW NA OBSZAR, zasiana z Twoich wlasnych zabic
--      (Database_wl_znaleziska.db, skad = walka / rozklad / cialo): gatunek
--      wchodzi na liste, gdy widziales tam co najmniej E.ust.okazy (3) ROZNYCH
--      okazow. Stad "na Orchii nie bijemy orkow" wychodzi samo - nigdy ich
--      tam nie zabijales, wiec nie ma ich na liscie. Gdzie nie masz historii,
--      modul NIE ATAKUJE i czeka na "lazik exp cele +gatunek".
--   3. NIGDY nie atakuje: siebie, druzyny, gracza, najemnika, wierzchowca,
--      ani gatunku z listy E.NIGDY (elf, czlowiek, krasnolud, straznik...).
--   3a. LECZENIE NAJEMNIKA wg reguly gracza (27.09.2026): "jak gorzomowi HP
--      spadnie o 2 kreski wtedy ja musze go wyleczyc" - prog 11/13, bo jedno
--      rzucenie leczy "kilka ran" i tyle wlasnie wraca. Rzucamy TYLKO z drugiego
--      szeregu ("z pierwszej lini staram sie nie leczyc bo czesto czary wtedy
--      nie wchodza"); gdy leczenie jest potrzebne, a stoimy z przodu - najpierw
--      chowamy sie za najemnika.
--   3b. MANA ZAMIAST LECZENIA: gdy many nie ma (<= E.ust.manaPrzod), a najemnik
--      obrywa, ide PRZED niego ("przejdz do przodu" + "narozkaz przejdz do
--      tylu") i zbieram ciosy na siebie - "czasami wybieram wejscie przed
--      niego, jak mam malo many". Z przodu nie czarujemy wcale. Mana wraca
--      (>= E.ust.manaTyl) - chowamy sie znowu.
--   4. ODWROT zamiast stopu, gdy MNIE jest zle (kondycja <= E.ust.hpOdwrot):
--      wychodzimy z lokacji (kierunkiem - to jest ucieczka, mob moze zablokowac
--      droge), szukamy cichego miejsca, leczymy sie do E.ust.hpWrot i WRACAMY
--      tam, skad uciekalismy. "Wpadasz w panike!" tez tu wpada - gra wyrzuca
--      nas sama, wiec tylko uprzedzamy lazika i leczymy sie po wyladowaniu.
--      Stop w srodku walki nic nie dawal: log 26.09 ma "(lazik) STOP - malo
--      zdrowia (5/13)" i 25 linii ciosow PO nim.
--   4a. CZEGO NIE ZACZYNAMY (27.09.2026, po smierci Gorzoma): lokacji, w
--      ktorej celow jest wiecej niz E.ust.maksCelow (8) - w logu z tego dnia
--      dwunastu hobgoblinow zabilo najemnika, przy trzynastu gracz uciekal sam,
--      a siedmiu dalo sie wyczyscic w 4:39. I walki przy manie <= E.ust.manaWalka
--      (3/11): bez many nie ma czym leczyc najemnika, a to ON stoi z przodu -
--      wtedy czekamy w miejscu, a gdy mana nie wraca, staje z podpowiedzia.
--      Gdy celow przybedzie ponad limit w TRAKCIE walki - odwrot.
--   4b. NAJEMNIK jest drugim powodem odwrotu, na rownych prawach ze mna.
--      Tego wlasnie brakowalo 27.09: modul patrzyl tylko na MOJE zdrowie,
--      a ja stalem schowany za Gorzomem i nic mi nie bylo, gdy on padal.
--   5. Gracz w lokacji, boss w lokacji, atak kogos spoza listy celow, panika
--      albo ucieczka najemnika, SMIERC NAJEMNIKA, walka dluzsza niz E.ust.maks,
--      cisza w trakcie walki, nieudany odwrot - STOP z alarmem.
--   6. Nie zaczyna walki przy zdrowiu <= E.ust.hpWalka ani przy zmeczeniu
--      <= ustawienia lazika: czeka w miejscu, az sie wylizesz. Gdy ktos NAS
--      atakuje, bramki zdrowia i many nie dzialaja - walka i tak trwa.
--
-- ZGLOSZENIE 02.10.2026 (piec spraw naraz)
--   1. Lowiectwo auto: lazik nie dawal czasu na oprawianie - patrz lazik.lua,
--      punkt 8 (czynnosc w toku) i lowiectwo.lua ("W WALCE NIE OPRAWIAMY").
--   2. "lazik exp magia wl|wyl|auto": WYL = NIC nie czarujemy - ani lancy,
--      ani leczenia (decyzja gracza). Odwrot zostaje, ale po ucieczce
--      czekamy, az kondycja wroci sama. Opcja jest teraz w indra-pomoc.
--   3. SOLO: brak najemnika w GMCP = solo. Nie wysylamy "przejdz za
--      najemnika" (gra: "Alez nie masz zadnej druzyny!"), w walce nie leczymy,
--      a PO walce doleczamy sie, zanim pojdziemy dalej (decyzja gracza).
--   4. Czekanie na zasadzki TYLKO tam, gdzie gra je zapowiada (E.zasadzkiTu):
--      Moria z logow + kazdy region, w ktorym padla zapowiedz.
--   5. Moby, ktore staly w lokacji, przez ktora lazik tylko PRZECHODZIL (trasa
--      po mapie, lokacja odwiedzona) - bijemy (zaczepy lazika wartoZostac
--      i przedRuchem). Log 2026-10-02#08-35-07: "wracam 10 kroki" przez osiem
--      lokacji z hobgoblinami bez jednego ciosu.
--
-- ZGLOSZENIE 03.10.2026: "czesto ja nie atakuje wrogow - lazik powinien
-- profilaktycznie raz na jakis czas wysylac podczas walki 'wesprzyj
-- najemnika'". Przyczyna (18 logow, 847 walk): gdy MOJ cel ucieka ("X uciekl
-- ci."), gra nie daje mi nastepnego, a reszta wrogow bije Gorzoma - stoje.
-- Szczegoly i pomiary: sekcja "Wsparcie najemnika" (E.pilnujWsparcia).
--
-- W grze: lazik exp, lazik exp start [kierunek], lazik exp stop (F9),
--         lazik exp tryb sam|zaslona, lazik exp cele [+/-gatunek],
--         lazik exp lecz [n], lazik exp odwrot wl|wyl, lazik exp odwrot [prog] [do],
--         lazik exp mana [przod] [tyl], lazik exp ztylu wl|wyl,
--         lazik exp makscelow [n] (limit celow dla TEGO obszaru), ... wszedzie [n],
--         ... usun, lazik exp manawalka [n], lazik exp odwrotnajm [n],
--         lazik exp wsparcie wl|wyl, lazik exp wesprzyj [s]|wl|wyl,
--         lazik exp progi [...],
--         lazik exp odstep [min], lazik exp zasieg [n], lazik exp boss wl|wyl,
--         lazik exp maks [s], lazik exp mapa, lazik exp magia wl|wyl|auto|nie,
--         lazik exp czekaj [s], lazik exp czekaj tu wl|wyl, wl exp, wl obiekty.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.baza and wl.widok and wl.lazik and wl.zbrojownia and wl.lup,
       "expowisko wymaga wl.txt, wl.baza, wl.widok, wl.lazik, wl.zbrojownia i wl.lup")

local E = {}
wl.expowisko = E

local txt, W, L = wl.txt, wl.widok, wl.lazik
local T = W.tablica

-- ===========================================================================
-- Slowniki i stale
-- ===========================================================================

-- Komendy do gry. "gzabij wszystkich" i "przejdz za najemnika" sa komendami
-- SERWERA (w profilu Mudleta ich nie ma - ctrl+1 wpisuje tylko tekst).
E.KOMENDA_ATAKU   = "gzabij wszystkich"
E.KOMENDA_ZASLONY = "przejdz za najemnika"
E.KOMENDA_PRZODU  = "przejdz do przodu"
-- Rozkaz dla najemnika: do tylu. W logach zawsze para z "przejdz do przodu"
-- (88 / 90 razy) - zamiana miejsc w szeregu, nie samo wyjscie przed niego.
E.KOMENDA_NAJM_TYL = "narozkaz przejdz do tylu"
E.ALIAS_LECZ_NAJM = "/mlekn"        -- mwypowiedz leczenie ciezkich ran wskazujac najemnika
E.ALIAS_LECZ_MNIE = "/mlek"         -- ... wskazujac siebie
E.ALIAS_WSPARCIE  = "/nw"           -- narozkaz wesprzyj (najemnik wspiera MNIE)
-- Odwrotny kierunek: JA wspieram najemnika - bije to, co on (03.10.2026).
-- Komenda serwera, w profilu jej nie ma; "najemnika" bez imienia, tak jak
-- w "przejdz za najemnika".
E.KOMENDA_WESPRZYJ = "wesprzyj najemnika"

-- entity_type z GMCP, ktore znacza "to nie mob do bicia" (paczka,
-- walka/manewry.lua: player == 1 or entity_type == "mercenary"/"servant"/"horse"
-- -> "PK jest obecnie wylaczone").
E.POMOCNICY = { mercenary = true, servant = true, horse = true }

-- Gatunki (ostatnie slowo nazwy, wl.lup.gatunek), ktorych modul NIE ATAKUJE
-- nigdy, nawet gdy siedza w bazie zabic. To istoty, ktore w Warlocku bywaja
-- graczami albo NPC-ami z zadaniami - jedna pomylka to straz na karku.
-- W Twojej bazie stoja np. "Bagna, MartweBagna -> elf 4, mezczyzn 3"
-- i "Morgul-Mirkwood -> mezczyzn 10": z ta lista te obszary zostaja puste.
E.NIGDY = {
  "elf", "czlowiek", "mezczyzn", "kobiet", "dziewk", "krasnolud", "karzel",
  "hobbit", "niziolek", "gnom", "straznik", "strazniczk", "gwardzist",
  "zolnierz", "kupiec", "karczmarz", "handlarz", "sklepikarz", "zebrak",
  "chlop", "wiesniak", "mieszczan", "uczen", "mistrz", "kaplank",
}

-- Nazwy, ktore na wszelki wypadek uznajemy za "to nie zywa istota".
-- Czy gra wsadza zwloki i przedmioty do gmcp.Objects, NIE WIEMY - paczka
-- uzywa tej tabeli wylacznie do walki, a jej okienko kondycji czyta v.hp+1
-- dla KAZDEGO obiektu (okno_kondycji.lua), wiec przedmiot bez kondycji
-- wywalilby je z bledem. Skoro Twoje okienko dziala, w Objects sa same
-- istoty - ale odsiew zostaje, a "wl obiekty" pokazuje surowa tabele.
E.NIE_ISTOTA = { "^cialo ", "^zwloki", "^resztki", "^szczatki", "^martw", "^trup" }

-- Skad w katalogu znalezisk (wl.zbrojownia) bierzemy "tu sie bijemy":
-- walka = linia walki z mobem, rozklad = cialo sie rozlozylo, cialo = lup.
E.SKAD_WALKA = { walka = true, rozklad = true, cialo = true, ["rozklad-pusty"] = true }

-- Czasy (sekundy). Wszystko sterowane odpowiedziami gry; timery to odstepy
-- i watchdogi. Tempo z logow: 23-140 s na moba (znaczniki czasu licznika
-- postepow), 5 mobow w lokacji = 2-10 minut. Dlatego cierpliwie.
E.ZASLONA_S     = 1.5    -- po "gzabij" tyle czekamy z komenda zaslony (zmiana szeregu to czynnosc czasowa)
E.ZASLONA_PONOW_S = 8    -- "Musisz sie skupic po ostatniej zmianie szeregow!" -> ponow po
E.PULS_S        = 3.0    -- co tyle sprawdzamy stan walki (GMCP, zdrowie, szereg)
E.CISZA_S       = 2.5    -- po ostatnim wrogu: tyle ciszy (Twoj trigger lupu + rytual pogrzebowy)
E.CISZA_MAKS_S  = 25.0   -- ale nie dluzej (rytual pogrzebowy trwa i odswieza cisze)
E.BEZRUCHU_S    = 45     -- zywy wrog, a w grze cisza przez tyle = cos nie tak
E.ZDROWIE_S     = 20     -- co tyle sprawdzamy, czy mozna juz zaczac walke
E.ATAK_PONOW_S  = 4.0    -- brak potwierdzenia "Atakujesz"/"Tak, tak" -> ponow
E.ATAK_PROB     = 3
E.ATAK_COFNIETY_S = 2.5  -- "Spokojnie... walka dopiero sie zaczela" -> ponow po tylu s

-- ===========================================================================
-- Ustawienia (trwale) i stan
-- ===========================================================================

local ustawieniaDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
-- Biala lista: obszar + gatunek -> wolno (1/0). Zasiana z katalogu znalezisk,
-- poprawiana komenda "lazik exp cele +/-gatunek". Wpis z wolno = 0 wygrywa
-- z zasiewem - raz zabroniony gatunek nie wroci sam.
local celeDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "cele",
  pola = { obszar = "", gatunek = "", wolno = 1, skad = "", kiedy = wl.baza.CZAS },
  klucz = { "obszar", "gatunek" }, indeks = { "obszar" },
}
local lokacjeDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "lokacje",
  pola = { id = "", obszar = "", nazwa = "", walk = 0, zabic = 0, pusto = 0, mobow = 0, kiedy = 0 },
  klucz = { "id" }, indeks = { "obszar" },
}
-- LIMIT CELOW NA OBSZAR (zgloszenie gracza 28.09.2026: "sa expowiska gdzie
-- mozemy bic 8 wrogow i jest OK, a sa takie gdzie 1 czy 2 to max"). Brak wpisu
-- = limit ogolny z E.ust.maksCelow. Wpis na REGION (pierwszy czlon obszaru)
-- obejmuje wszystkie podobszary - tak samo jak biala lista celow.
local limityDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "limity",
  pola = { obszar = "", maks = 0, kiedy = wl.baza.CZAS },
  klucz = { "obszar" },
}
-- REGIONY Z ZASADZKAMI (zgloszenie 02.10.2026: "lazik traktuje kazde
-- expowisko jak Morie, gdzie trzeba czekac 5 sekund na spawn"). Region =
-- pierwszy czlon obszaru ("Moria, Kopalnia04" -> "Moria"). Wiersz zaklada
-- PIERWSZA zapowiedz zasadzki w regionie (E.uczZasadzke) albo gracz komenda
-- "lazik exp czekaj tu wl|wyl"; wolno = 0 znaczy "tu nie czekaj", nawet gdy
-- region jest na liscie znanych (E.ZASADZKI_ZNANE).
local zasadzkiDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "zasadzki",
  pola = { obszar = "", wolno = 1, skad = "", kiedy = wl.baza.CZAS },
  klucz = { "obszar" },
}
E.celeDb, E.lokacjeDb, E.limityDb, E.zasadzkiDb = celeDb, lokacjeDb, limityDb, zasadzkiDb

E.DOMYSLNE = {
  tryb = "zaslona",     -- sam | zaslona  (dwie opcje z opisu uzytkownika)
  -- 11/13 = DWIE KRESKI w dol. Uzytkownik (27.09.2026): "jak gorzomowi HP
  -- spadnie o 2 kreski wtedy ja musze go wyleczyc". Do 21.09 stalo tu 7, czyli
  -- szesc kresek - trzy razy za pozno. Jedno rzucenie leczy "kilka ran"
  -- (w 45 logach 246 razy) i tyle wlasnie wraca; rzucone o kreske za wczesnie
  -- daje "jedna z ran" (59 razy) i polowa czaru idzie w powietrze.
  lecz = 11,            -- kondycja najemnika (0..13) <= tyle -> /mlekn ; 0 = wyl
  -- Siebie w walce NIE leczymy: jeden cooldown, dwoch pacjentow, a w logach
  -- stosunek to 583 : 62 na rzecz najemnika. Poobijanego siebie zalatwia
  -- ODWROT (E.odwrot) - tam leczymy sie w spokoju i bez konkurencji.
  leczMnie = 0,         -- moja kondycja <= tyle -> /mlek w walce ; 0 = wyl
  -- Uzytkownik (27.09.2026): "z pierwszej lini staram sie nie leczyc bo czesto
  -- czary wtedy nie wchodza". Wiec leczymy TYLKO z drugiego szeregu; gdy
  -- stoimy z przodu, a najemnik potrzebuje leczenia - najpierw za niego.
  zTylu = true,         -- czaruj tylko z 2. szeregu
  -- Uzytkownik: "czasami wybieram wejscie przed niego, jak mam malo many".
  -- Pierwszy szereg to NIE sposob na leczenie, tylko ZAMIAST leczenia:
  -- nie mam czym leczyc, wiec zbieram ciosy na siebie. Mana z Char.Vitals
  -- ma 12 stopni (0..11; okienko paczki pokazuje Mana+1 "/12").
  manaPrzod = 2,        -- mana <= tyle i najemnik poobijany -> ide przed niego ; 0 = wyl
  manaTyl = 5,          -- mana >= tyle -> wracam za niego
  wsparcie = false,     -- po kazdym nowym celu /nw (narozkaz wesprzyj)
  -- WESPRZYJ NAJEMNIKA (03.10.2026): tyle sekund walki BEZ MOJEGO CIOSU
  -- -> "wesprzyj najemnika" (0 = wyl). Moje ciosy ida gesto - mediana przerwy
  -- 2,3 s, 99% przerw ponizej 8 s (761 walk o znanym czasie) - wiec 10 s
  -- bez ciosu to juz stanie, a nie przerwa miedzy ciosami. Ucieczka MOJEGO
  -- celu nie czeka na ten prog (patrz E.pilnujWsparcia).
  wesprzyj = 10,
  hpWalka = 10,         -- nie zaczynaj walki przy kondycji <= tyle (0..13)
  -- 27.09.2026: Gorzom zginal w lokacji z DWUNASTOMA hobgoblinami, przy manie
  -- 0/11 (czyli bez zadnej mozliwosci leczenia). W tym samym logu 7 celow
  -- udalo sie wyczyscic w 4:39, a przy 13 celach gracz musial uciekac sam.
  -- Stad dwie bramki: ile najwyzej celow i ile najmniej many.
  maksCelow = 8,        -- wiecej celow w lokacji -> pomijam ja (0 = bez limitu)
  -- BRAMKA MANY WYLACZONA (29.09.2026). Do 28.09 stalo tu 3 i to ona byla
  -- najczestszym powodem, dla ktorego modul nie bil. Trzy logi z 28-29.09:
  -- 26 razy "czekam, bo bez many nie wylecze najemnika", z czego w 25 walka
  -- I TAK TRWALA (moby atakuja same) i padlo w tych "czekaniach" 49 trupow.
  -- Dwa razy doszlo do "mana 3/11 nie wraca od 10 min" -> STOP, raz dokladnie
  -- w chwili, gdy postac dobijala trolla. Bramka nie chronila przed walka -
  -- zabierala tylko "gzabij wszystkich", czyli skupienie ognia calej druzyny.
  -- A zalozenie bylo falszywe: w 7,7 MB logow mana nie zablokowala ANI JEDNEGO
  -- czaru. Leczenie odbijal wspolny cooldown modlitw ("W twym umysle
  -- pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon." - 48 razy na 136
  -- prob), ktory zajmowala automatycznie rzucana lanca. Stad E.ust.magia.
  manaWalka = 0,        -- nie zaczynaj walki przy manie <= tyle (0..11); 0 = wyl
  manaCzekanieMaks = 600, -- sekundy czekania na mane, potem alarm i stop
  -- LISTA CZAROW AUTOMATYCZNYCH (29.09.2026). Gra ma wlasna liste czarow
  -- rzucanych sama z siebie - "mustaw <czar>" dokłada, "mustaw czysc" czysci.
  -- Gracz przelaczal ja RECZNIE 115 razy w trzech sesjach (59 x "czysc",
  -- 56 x "swietlista lanca"): zdejmuje lance, gdy mana potrzebna na leczenie,
  -- wraca, gdy jest. Lanca poszla 988 razy wobec 88 leczen i to ona trzymala
  -- mane na 2-3/11 oraz zajmowala kanal modlitwy.
  --   wl   - lanca ma byc na liscie (modul ja dokłada na starcie)
  --   wyl  - NIC nie czarujemy: lista pusta i ZADNEGO leczenia - ani
  --          najemnika, ani siebie (decyzja gracza 02.10.2026: "wylaczenie
  --          magii" = bije sama stala). Po odwrocie czekamy, az kondycja
  --          wroci sama.
  --   auto - modul przelacza wg many i stanu najemnika (to, co gracz recznie)
  --   nie  - modul nie rusza listy (zachowanie sprzed 29.09.2026)
  magia = "auto",
  magiaOd = 4,          -- auto: mana <= tyle -> zdejmij liste (0 = nie zdejmuj)
  magiaDo = 8,          -- auto: mana >= tyle i najemnik zdrowy -> przywroc
  -- Co przywrocic po "mustaw czysc". Uczymy sie tego z ODPOWIEDZI GRY na
  -- "mustaw <czar>" ("Aktualna liste czarow do automatycznego rzucania:"
  -- i wiersze " -- <czar>"), zeby nasze "czysc" nie skasowalo na stale
  -- czegos, czego gracz sobie ustawil. Domyslna wartosc to jedyny czar,
  -- jaki pojawil sie na tej liscie w trzech sesjach.
  magiaCzary = "swietlista lanca",
  -- ZASADZKI (Moria, 29.09.2026). Lokacja wyglada pusto, a po chwili przychodzi
  -- mob - w logu 11 razy na 104 pozornie pustych wejsc. Mob nie wchodzi
  -- pieszo (zadnej linii o wejsciu), wiec widzi go dopiero GMCP. Tyle sekund
  -- stoimy i patrzymy jeszcze raz; 0 = nie czekamy wcale. Od 02.10.2026
  -- TYLKO w regionach z zasadzkami (E.zasadzkiTu) - gdzie indziej pusta
  -- lokacja = idziemy od razu.
  czekaj = 6,
  -- Drabinka na najemniku (13 = w pelni zdrow):
  --   11/13 (2 kreski) -> lecze go /mlekn
  --   10..9/13 bez many -> ide przed niego i zbieram ciosy (E.pilnujMany)
  --    8/13 bez many    -> odwrot, bo leczenie i tak nie pomoze
  --    6/13 zawsze      -> odwrot; jesli spadl tak nisko PRZY leczeniu,
  --                        to znaczy, ze przegrywamy te walke
  hpOdwrotNajm = 6,     -- kondycja NAJEMNIKA <= tyle -> odwrot (0 = wyl)
  hpOdwrotNajmBezMany = 2, -- ...a bez many o tyle wyzej
  -- ODWROT zamiast stopu. Stop w srodku walki nie ratuje: log 26.09 pokazuje
  -- "(lazik) STOP - malo zdrowia (5/13)" i 25 linii ciosow PO nim, a potem
  -- cztery ruchy, zeby znalezc cicha lokacje. Modul ma nad graczem te
  -- przewage, ze wie, ktore lokacje sam wyczyscil minute temu.
  odwrot = true,        -- kondycja <= hpOdwrot -> wyjdz z walki, wylecz sie, wroc
  hpOdwrot = 7,         -- moja kondycja (0..13) <= tyle -> odwrot
  hpWrot = 11,          -- lecze sie (i najemnika) do tyle, potem wracam
  odwrotKrokow = 3,     -- tyle lokacji najwyzej na szukanie spokoju
  leczMaks = 300,       -- sekundy na leczenie; dluzej = alarm i stop
  hpStop = 5,           -- kondycja <= tyle -> alarm i stop (prog lazika, gdy odwrot wyl.)
  boss = true,          -- boss w lokacji -> stop
  okazy = 3,            -- tyle roznych okazow gatunku w obszarze -> wchodzi na biala liste
  odstep = 8,           -- minuty: po tylu wracamy do wyczyszczonej lokacji (respawn; 0 = jedno przejscie)
  zasieg = 0,           -- max krokow od startu (0 = bez limitu)
  obszar = true,        -- trzymaj sie obszaru startu
  maks = 600,           -- sekundy: dluzsza walka w jednej lokacji -> stop
}
E.ust = {}

local function odczytajUstawienia()
  for k, v in pairs(E.DOMYSLNE) do E.ust[k] = v end
  for _, w in ipairs(ustawieniaDb:wszystko()) do
    local d = E.DOMYSLNE[w.klucz]
    if d ~= nil then
      if type(d) == "boolean" then E.ust[w.klucz] = (w.wartosc == "1")
      elseif type(d) == "number" then E.ust[w.klucz] = tonumber(w.wartosc) or d
      else E.ust[w.klucz] = w.wartosc end
    end
  end
end

function E.ustaw(klucz, wartosc)
  E.ust[klucz] = wartosc
  local tekst
  if type(wartosc) == "boolean" then tekst = wartosc and "1" or "0" else tekst = tostring(wartosc) end
  ustawieniaDb:zapisz{ klucz = klucz, wartosc = tekst }
  E.odswiezTryb()
  E.zapomnijCache()
end

odczytajUstawienia()

local function nowaWalka()
  return { celow = 0, zywych = 0, zabitych = 0, uciekli = 0, nowych = 0,
           gzabij = 0, prob = 0, zaslon = 0, zaslonieta = false, leczen = 0,
           zaslonaWyslana = 0, od = 0, ostatniaLinia = 0, cel = "", szereg = nil,
           wszyscyZajeci = false,
           -- wsparcie najemnika (E.pilnujWsparcia)
           ciosow = nil,        -- ostatnio widziany licznik moich ciosow (malarz walki)
           ostatniCios = 0,     -- kiedy ostatnio bylo widac, ze walcze
           celUciekl = nil,     -- kiedy MOJ cel uciekl (nil = nie uciekl albo juz walcze)
           wesprzyjPilne = 0,   -- ile "wesprzyj" po tej ucieczce
           wesprzyjKiedy = 0, wesprzyj = 0 }
end

local function nowyStan()
  return {
    aktywny = false,
    faza = "spoczynek",   -- spoczynek | rozpoznanie | atak | walka | po-walce | pauza
    walka = nowaWalka(),
    powod = "",
    od = nil,
    -- cooldowny modlitw (z logow: 1753 razy "Graam zezwoli ci ponownie...",
    -- 1838 razy "mozesz ponownie oddac sie naboznemu skupieniu")
    skupienie = true,
    modlitwa = true,
    ostatnieLeczenie = 0,
    ostatniPacjent = nil,
    przodZBrakuMany = false,   -- stoje z przodu, bo nie mam many na leczenie
    przodWyslany = 0,
    manaCzekaOd = nil,         -- od kiedy czekam na mane przed walka
    pauzaManaOglaszana = false,
    -- lista czarow automatycznych (E.ust.magia)
    magiaStan = nil,           -- "wl" | "wyl" - co gra ma teraz na liscie (nil = nie wiem)
    magiaWyslano = 0,          -- kiedy ostatnio ruszylismy liste (odstep)
    magiaZbieram = false,      -- gra wlasnie wypisuje liste
    magiaOglaszana = false,
    czekanoW = nil,            -- w ktorej lokacji juz odczekalismy na zasadzke
    czekanoKiedy = 0,
    zasadzka = nil,            -- { id, od, odczekana } - gra zapowiedziala zasadzke w tej lokacji
    odwrot = nil,              -- { zId, kroki, uzyte, od, powod } - trwa odwrot
    solo = false,              -- najemnika przy mnie nie ma (GMCP) - patrz E.solo
    soloOglaszane = false,
    doleczOd = nil,            -- SOLO: od kiedy doleczamy sie po walce
    zostan = nil,              -- { id, ile, od } - ile razy zostalismy w lokacji na prosbe lazika
    zdarzenia = {},
  }
end
E.stan = nowyStan()
E.lokacje = {}        -- id -> wpis z lokacjeDb
local function nowyLicznik()
  return { lokacji = 0, pustych = 0, walk = 0, zabic = 0, ucieczek = 0, nowych = 0,
           gzabij = 0, zaslon = 0, leczen = 0, rund = 0, stopow = 0, pominietych = 0,
           leczTrafione = 0, leczZaWczesnie = 0, przodow = 0, odwrotow = 0, powrotow = 0,
           zaTlumnych = 0, zgonowNajemnika = 0, zasadzek = 0, zajetychCelow = 0,
           doleczen = 0, poDrodze = 0, ponownie = 0,
           wesprzyj = 0, wesprzyjOk = 0, wesprzyjJuz = 0, ucieczekCelu = 0 }
end
E.licznik = nowyLicznik()

function E.teraz() return os.time() end     -- podmieniane w testach
local function teraz() return E.teraz() end

-- ===========================================================================
-- Wypisy
-- ===========================================================================

local function prefiks()
  return "\n" .. W.kb("ozdoba") .. "(exp)<reset> "
end
function E.info(tekst) cecho(prefiks() .. tekst .. "\n") end
function E.cicho(tekst) cecho(prefiks() .. W.kb("drugoplan") .. tekst .. "<reset>\n") end
function E.blad(tekst) cecho(prefiks() .. W.kb("zle") .. tekst .. "<reset>\n") end

function E.zdarzenie(tekst)
  local z = E.stan.zdarzenia
  z[#z + 1] = os.date("%H:%M:%S") .. " " .. tekst
  while #z > 20 do table.remove(z, 1) end
end

-- Alarm z ramka - tego nie wolno przegapic, nawet gdy patrzysz w inne okno.
function E.alarm(naglowek, linie)
  local k = W.kb
  cecho("\n" .. k("ozdoba") .. "  /\\/\\/\\  " .. k("tytul") .. naglowek .. "<reset>"
        .. k("ozdoba") .. "  /\\/\\/\\<reset>")
  for _, l in ipairs(linie or {}) do
    cecho("\n" .. k("uwaga") .. "        " .. l .. "<reset>")
  end
  cecho("\n")
end

-- ===========================================================================
-- Wysylanie i timery
-- ===========================================================================

function E.wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda)
  E.zdarzenie("-> " .. komenda)
  return true
end

-- Aliasy z TWOJEGO profilu (/mlekn, /nw) rozwijamy przez expandAlias - robia
-- wtedy dokladnie to, co wpisanie ich z reki, i zmieniaja sie razem z profilem.
function E.rozwin(alias)
  local f = rawget(_G, "expandAlias")
  if type(f) ~= "function" then return false end
  f(alias)
  E.zdarzenie("=> " .. alias)
  return true
end

-- Jeden timer na nazwe - taka sama dyscyplina jak w laziku (L.zaplanuj):
-- ponowne zaplanowanie ubija poprzedni, stary nigdy nie odpala, a ID
-- schodzi z wl.ids.timers, zeby lista nie rosla o wpis na kazdy puls.
-- WLASNY rejestr, nie lazika: lazik trzyma "krok"/"watchdog" na swoje fazy
-- i nie wolno mu ich podmieniac spod reki.
local timery = {}

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

function E.skasuj(nazwa)
  local id = timery[nazwa]
  if id then
    pcall(killTimer, tostring(id))   -- killTimer chce ID jako STRING (CoreMudlet.lua 4.19.1)
    zapomnijTimer(id)
    timery[nazwa] = nil
  end
end

function E.zaplanuj(nazwa, sekundy, fn)
  E.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then fn(); return end
  local id
  id = t(sekundy, function()
    if timery[nazwa] ~= id then return end
    zapomnijTimer(id)
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end

function E.skasujWszystko()
  for nazwa in pairs(timery) do E.skasuj(nazwa) end
end

function E.timeryNazwy()
  local out = {}
  for n in pairs(timery) do out[#out + 1] = n end
  table.sort(out)
  return out
end

local function faza(f)
  E.stan.faza = f
end
E.faza = faza

-- ===========================================================================
-- Lokacje (trwale): ile razy tu bilismy, kiedy ostatnio wyczyszczone
-- ===========================================================================

function E.wczytajLokacje()
  E.lokacje = {}
  for _, w in ipairs(lokacjeDb:wszystko()) do
    if w.id and w.id ~= "" then
      E.lokacje[w.id] = { id = w.id, obszar = w.obszar or "", nazwa = w.nazwa or "",
                          walk = tonumber(w.walk) or 0, zabic = tonumber(w.zabic) or 0,
                          pusto = tonumber(w.pusto) or 0, mobow = tonumber(w.mobow) or 0,
                          kiedy = tonumber(w.kiedy) or 0 }
    end
  end
end

function E.lokacja(id)
  local w = E.lokacje[id]
  if not w then
    w = { id = id, obszar = "", nazwa = "", walk = 0, zabic = 0, pusto = 0, mobow = 0, kiedy = 0 }
    E.lokacje[id] = w
  end
  return w
end

function E.zapiszLokacje(id)
  local w = E.lokacje[id]
  if not w or id == "" then return false end
  lokacjeDb:zapisz{ id = w.id, obszar = w.obszar, nazwa = w.nazwa, walk = w.walk,
                    zabic = w.zabic, pusto = w.pusto, mobow = w.mobow, kiedy = w.kiedy }
  return true
end

-- ===========================================================================
-- Biala lista celow
-- ===========================================================================

-- Region = pierwszy czlon obszaru ("Moria, Kopalnia03" -> "Moria"). Nowa
-- kopalnia Morii dziedziczy liste Morii; nowy obszar bez historii - nie.
function E.region(obszar)
  local r = tostring(obszar or ""):match("^([^,]+)")
  return txt.clean(r or "")
end

function E.zakazany(gatunek)
  local g = txt.norm(gatunek or "")
  if g == "" then return true end
  for _, s in ipairs(E.NIGDY) do
    if g:find("^" .. s) then return true end
  end
  -- imiona najemnikow i towarzyszy (Gorzom, Grunlu) - katalog zdarza sie
  -- zapisac ich jako moba, zanim bramka najemnika zdazy sie nauczyc imienia
  -- ("Indra, v1 -> gorzom 1" w Twojej bazie)
  local M = rawget(wl, "najemnik")
  if M and M.czyZnany then
    local ok, znany = pcall(M.czyZnany, g)
    if ok and znany then return true end
  end
  return false
end

-- Ile ROZNYCH okazow danego gatunku widzialem w walce. Liczymy okazy
-- (distinct zrodlo), nie wiersze: jeden boss z pieciu rzeczy dalby 5 wierszy,
-- a to nadal jeden okaz (ta sama regula, co w zbrojowni: zb.progi.okazy).
--
-- `region = true` bierze WSZYSTKIE obszary, ktorych pierwszy czlon to `gdzie`.
-- Trzeba tak, bo w bazie nie ma wiersza o obszarze rownym samemu regionowi:
-- sa "Gory, Jaskinie_Goblinow", "Moria, Kopalnia03", a nie "Gory" czy "Moria".
-- Zapytanie o rownosc nigdy nic nie znajdowalo, wiec zapas "wez liste regionu"
-- byl martwy - i w jaskini goblinow lista celow wychodzila pusta, choc baza
-- miala tam 62 okazy goblina (blad z gry, 25.09.2026).
function E.okazyZHistorii(gdzie, region)
  local out = {}
  if gdzie == nil or gdzie == "" then return out end
  local zb = wl.zbrojownia
  if not (zb and zb.znaleziska) then return out end
  local ok, wiersze
  if region then
    ok, wiersze = pcall(zb.znaleziska.wszystko, zb.znaleziska)
  else
    ok, wiersze = pcall(zb.znaleziska.znajdz, zb.znaleziska, { obszar = gdzie })
  end
  if not ok or type(wiersze) ~= "table" then return out end
  local zbior = {}
  for _, z in ipairs(wiersze) do
    local g = txt.norm(z.gatunek or "")
    local tutaj = region and (E.region(z.obszar) == gdzie) or (z.obszar == gdzie)
    if g ~= "" and tutaj and E.SKAD_WALKA[z.skad] then
      zbior[g] = zbior[g] or {}
      zbior[g][txt.norm(z.zrodlo or "")] = true
    end
  end
  for g, okazy in pairs(zbior) do
    local n = 0
    for _ in pairs(okazy) do n = n + 1 end
    out[g] = n
  end
  return out
end

-- Wpisy z bazy dla obszaru: gatunek -> wolno (true/false).
local function wpisyBazy(obszar)
  local out = {}
  for _, w in ipairs(celeDb:znajdz{ obszar = obszar } or {}) do
    out[txt.norm(w.gatunek or "")] = (tonumber(w.wolno) or 0) == 1
  end
  return out
end

-- Cache: puls pyta o biala liste co E.PULS_S, a kazde pytanie to dwa
-- zapytania do bazy znalezisk (obszar + region). Kasuje go kazda zmiana
-- ustawien i kazde "cele +/-".
E.cache = { obszar = nil, lista = nil, skad = nil }
-- To samo dla limitu celow: puls pyta o niego co E.PULS_S, a to zapytanie
-- do bazy. Kasowany razem z tamtym cache'em.
E.cacheLimit = { obszar = nil, maks = nil, skad = nil }

function E.zapomnijCache()
  E.cache = { obszar = nil, lista = nil, skad = nil }
  E.cacheLimit = { obszar = nil, maks = nil, skad = nil }
end

-- ILE NAJWYZEJ CELOW wolno zaatakowac w tej lokacji. Kolejnosc zrodel:
--   1. wpis dla TEGO obszaru ("lazik exp makscelow 2", stojac tutaj);
--   2. wpis dla REGIONU (pierwszy czlon obszaru) - jak biala lista celow;
--   3. ustawienie ogolne E.ust.maksCelow ("lazik exp makscelow wszedzie 8").
-- Zwraca liczbe (0 = bez limitu) i skad sie wziela (do karty i komunikatow).
function E.maksCelow(obszar)
  obszar = obszar or L.stan.tutaj.obszar or ""
  local c = E.cacheLimit
  if c.obszar == obszar and c.maks ~= nil then return c.maks, c.skad end
  local maks, skad = E.ust.maksCelow, "wszedzie"
  if obszar ~= "" then
    local w = limityDb:jeden{ obszar = obszar }
    if w and tonumber(w.maks) then
      maks, skad = tonumber(w.maks), "ten obszar"
    else
      local region = E.region(obszar)
      if region ~= "" and region ~= obszar then
        local r = limityDb:jeden{ obszar = region }
        if r and tonumber(r.maks) then maks, skad = tonumber(r.maks), "region " .. region end
      end
    end
  end
  E.cacheLimit = { obszar = obszar, maks = maks, skad = skad }
  return maks, skad
end

-- Limit dla obszaru, w ktorym stoje (albo dla podanego). n < 0 = skasuj wpis
-- i wroc do ustawienia ogolnego.
function E.ustawLimit(n, obszar)
  obszar = obszar or L.stan.tutaj.obszar or ""
  if obszar == "" then
    E.blad("nie wiem, w jakim obszarze jestem (brak GMCP) - 'lazik exp makscelow wszedzie "
           .. math.max(0, n) .. "' ustawi limit ogolny")
    return false
  end
  if n < 0 then
    local ile = limityDb:usun{ obszar = obszar }
    E.zapomnijCache()
    local maks = E.maksCelow(obszar)
    E.info((tonumber(ile) or 0) > 0 and ("skasowany limit dla " .. obszar .. " - teraz jak wszedzie: "
           .. (maks > 0 and maks or "bez limitu"))
           or (obszar .. " i tak nie mial wlasnego limitu"))
    return true
  end
  limityDb:zapisz{ obszar = obszar, maks = n, kiedy = wl.baza.teraz() }
  E.zapomnijCache()
  E.info("limit celow w obszarze " .. obszar .. ": " .. (n > 0 and n or "bez limitu"))
  return true
end

-- Wszystkie obszary z wlasnym limitem (do karty), posortowane po nazwie.
function E.limity()
  local out = {}
  for _, w in ipairs(limityDb:wszystko() or {}) do
    out[#out + 1] = { obszar = tostring(w.obszar or ""), maks = tonumber(w.maks) or 0 }
  end
  table.sort(out, function(a, b) return a.obszar < b.obszar end)
  return out
end

-- Biala lista dla obszaru (domyslnie biezacego): gatunek -> true.
-- Zrodla, po kolei:
--   1. wpis w bazie dla TEGO obszaru (Twoje "+gatunek" / "-gatunek") - wygrywa;
--   2. historia zabic w TYM obszarze (>= E.ust.okazy roznych okazow);
--   3. historia zabic w REGIONIE (pierwszy czlon obszaru);
-- a na koncu odsiew E.NIGDY. Zwraca tez, skad lista sie wziela (do karty).
function E.bialaLista(obszar)
  obszar = obszar or L.stan.tutaj.obszar or ""
  if E.cache.obszar == obszar and E.cache.lista then return E.cache.lista, E.cache.skad end
  local zapis = wpisyBazy(obszar)
  local lista, skad = {}, {}
  for g, wolno in pairs(zapis) do
    if wolno then lista[g] = true; skad[g] = "Twoj wpis" end
  end
  local hist = E.okazyZHistorii(obszar)
  for g, n in pairs(hist) do
    if n >= E.ust.okazy and zapis[g] == nil then
      lista[g] = true; skad[g] = "historia: " .. n .. " okazow"
    end
  end
  local region = E.region(obszar)
  if region ~= "" and region ~= obszar then
    for g, n in pairs(E.okazyZHistorii(region, true)) do
      if n >= E.ust.okazy and zapis[g] == nil and not lista[g] then
        lista[g] = true; skad[g] = "region " .. region .. ": " .. n .. " okazow"
      end
    end
  end
  for g in pairs(lista) do
    if E.zakazany(g) then lista[g] = nil; skad[g] = nil end
  end
  E.cache = { obszar = obszar, lista = lista, skad = skad }
  return lista, skad
end

function E.dopusc(gatunek, wolno)
  local obszar = L.stan.tutaj.obszar or ""
  if obszar == "" then E.blad("nie wiem, w jakim obszarze jestem (brak GMCP)"); return false end
  local g = txt.norm(gatunek)
  if g == "" then return false end
  if wolno and E.zakazany(g) then
    E.blad("'" .. g .. "' jest na stalej liscie zakazanych (E.NIGDY) - tego nie dopuszczam")
    return false
  end
  celeDb:zapisz{ obszar = obszar, gatunek = g, wolno = wolno and 1 or 0, skad = "uzytkownik",
                 kiedy = wl.baza.teraz() }
  E.zapomnijCache()
  E.info((wolno and "dopuszczam " or "zabraniam ") .. g .. " w obszarze " .. obszar)
  return true
end

-- ===========================================================================
-- Zasadzki: gdzie warto czekac w pustej lokacji (02.10.2026)
-- ===========================================================================
-- Zgloszenie: "lazik traktuje kazde expowisko jak Morie, gdzie trzeba czekac
-- 5 sekund na spawn orkow, hobgoblinow itd." Czekamy wiec TYLKO w regionach,
-- w ktorych gra zasadzki zapowiada. Zapowiedzi zmierzone w 64 logach: 274,
-- w 9 logach, wszystkie w korytarzach i salach Morii; 256 skonczylo sie
-- atakiem w ciagu 25 linii, a z 18 pozostalych w 16 postac zdazyla wyjsc.
-- Brzmienia (liczby wystapien):
--   Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.         128
--   Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.          78
--   W ciemnosci rozlega sie metaliczny chrzest i glosny, narastajacy ...   37
--   Z cienia wylania sie wielka, barczysta postac, stawiajaca ...          22
--   Slyszysz glosny tupot i skrzeki, a po chwili z ciemnosci wylania ...    9
-- Region, w ktorym padla zapowiedz, zapamietujemy sam (E.uczZasadzke) - nowe
-- miejsce z zasadzkami nie wymaga wiec zadnej komendy. Moria jest wpisana
-- z gory, zeby dzialalo od pierwszego wejscia.
E.ZASADZKI_ZNANE = { ["Moria"] = "logi 2026-09-29..10-02" }

-- Czy w regionie tego obszaru (domyslnie: biezacego) czekamy na zasadzki.
-- Zwraca true/false i skad to wiemy (do karty).
function E.zasadzkiTu(obszar)
  obszar = obszar or L.stan.tutaj.obszar or ""
  local region = E.region(obszar)
  if region == "" then return false, "brak GMCP" end
  local w = zasadzkiDb:jeden{ obszar = region }
  if w then
    local wolno = (tonumber(w.wolno) or 0) == 1
    local skad = (w.skad == "uzytkownik") and "Twoj wpis" or "zapowiedz w grze"
    return wolno, skad
  end
  if E.ZASADZKI_ZNANE[region] then return true, "z logow" end
  return false, "nie bylo zapowiedzi"
end

-- Ile sekund czekac w pustej lokacji TUTAJ (0 = wcale).
function E.czekajTu(obszar)
  if (E.ust.czekaj or 0) <= 0 then return 0 end
  if E.zasadzkiTu(obszar) then return E.ust.czekaj end
  return 0
end

-- Gra zapowiedziala zasadzke: zapamietaj region. Wiersz zakladamy RAZ (kazdy
-- zapis to commit bazy, a w Morii zapowiedzi padaja co kilka minut) i nigdy
-- nie nadpisujemy decyzji gracza ("lazik exp czekaj tu wyl").
E.zasadzkiSesji = {}         -- region -> ile zapowiedzi w tej sesji (do karty)
function E.uczZasadzke()
  local region = E.region(L.stan.tutaj.obszar or "")
  if region == "" then return false end
  E.zasadzkiSesji[region] = (E.zasadzkiSesji[region] or 0) + 1
  if zasadzkiDb:jeden{ obszar = region } then return false end
  zasadzkiDb:zapisz{ obszar = region, wolno = 1, skad = "zapowiedz", kiedy = wl.baza.teraz() }
  if not E.ZASADZKI_ZNANE[region] then
    E.info(W.kb("uwaga") .. "w regionie " .. region .. " gra zapowiada zasadzki<reset> - od teraz czekam tu "
           .. E.ust.czekaj .. " s w pustej lokacji  ['lazik exp czekaj tu wyl' wylacza]")
  end
  return true
end

-- "lazik exp czekaj tu wl|wyl" - decyzja gracza dla regionu, w ktorym stoi.
function E.ustawZasadzkiTu(wolno)
  local region = E.region(L.stan.tutaj.obszar or "")
  if region == "" then E.blad("nie wiem, w jakim regionie jestem (brak GMCP)"); return false end
  zasadzkiDb:zapisz{ obszar = region, wolno = wolno and 1 or 0, skad = "uzytkownik", kiedy = wl.baza.teraz() }
  E.info("zasadzki w regionie " .. region .. ": " .. (wolno
         and ("czekam " .. E.ust.czekaj .. " s w pustej lokacji") or "nie czekam - pusta lokacja = ide dalej od razu"))
  return true
end

-- Wszystkie regiony z wpisem albo z listy znanych (do karty).
function E.regionyZasadzek()
  local out, byl = {}, {}
  for _, w in ipairs(zasadzkiDb:wszystko() or {}) do
    local r = tostring(w.obszar or "")
    if r ~= "" and not byl[r] then
      byl[r] = true
      out[#out + 1] = { region = r, wolno = (tonumber(w.wolno) or 0) == 1,
                        skad = (w.skad == "uzytkownik") and "Twoj wpis" or "zapowiedz w grze" }
    end
  end
  for r, skad in pairs(E.ZASADZKI_ZNANE) do
    if not byl[r] then out[#out + 1] = { region = r, wolno = true, skad = "z logow" } end
  end
  table.sort(out, function(a, b) return a.region < b.region end)
  return out
end

-- ===========================================================================
-- Obecni w lokacji (GMCP)
-- ===========================================================================

-- KTO JEST OBECNY MOWI WYLACZNIE gmcp.Objects.Nums. `gmcp.Objects.Data` to
-- PACZKA ZMIAN, nie stan lokacji - dowod z gry (25.09.2026, "wl obiekty"
-- w Wysokiej jaskini po walce):
--
--     Nums    495274, 495101      <- obecni: Gorzom i Indra
--     495274  Gorzom              <- w Data JEST
--                                 <- Indry (495101) w Data NIE MA
--
-- Pelna liste trzyma narastajaco PACZKA w `scripts.walka.objects`: jej
-- `process_objects` najpierw wyrzuca z tej tabeli wszystko, czego nie ma
-- w `nums`, a potem doklada do niej to, co przyszlo w `Data` (walka/walka.lua).
-- Dlatego czytamy tak:
--   obecnosc  <- Nums (gdy jest; inaczej klucze tego, co mamy),
--   dane      <- scripts.walka.objects, a gdy tam pusto - Data.
-- Czytanie samego `Data` pokazywalo losowy podzbior obecnych: raz pustke, raz
-- moby, ktore juz wyszly z lokacji. To byl blad, z ktorego "lazik exp" nie
-- atakowal (25.09.2026).
--
-- Pola (zrzut z gry potwierdzil wszystkie): desc, hp 0..13, enemy, team,
-- avatar, player, mercenary, entity_type ("living" / "player" / "mercenary"),
-- attack_num, team_rank, oraz dodane przez paczke symbol i hostile.
-- Zwraca liste (moze byc pusta) albo nil, gdy GMCP nic nie podal.
-- Drugi zwracany argument: ile id z Nums nie mialo nigdzie danych.
function E.obiekty()
  local g = rawget(_G, "gmcp")
  local O = g and g.Objects
  if type(O) ~= "table" then return nil end
  local delta = (type(O.Data) == "table") and O.Data or nil
  local sc = rawget(_G, "scripts")
  local zebrane = (type(sc) == "table" and type(sc.walka) == "table"
                   and type(sc.walka.objects) == "table") and sc.walka.objects or nil
  local nums = (type(O.Nums) == "table") and O.Nums or nil
  if not nums and not delta and not zebrane then return nil end

  -- Kim sie zajmujemy: Nums, a bez niego wszystkim, o czym cokolwiek wiemy.
  local kolejnosc, wZbiorze = {}, {}
  local function wezId(id)
    local klucz = tostring(id)
    if wZbiorze[klucz] then return end
    wZbiorze[klucz] = true
    kolejnosc[#kolejnosc + 1] = klucz
  end
  if nums then
    for _, id in ipairs(nums) do wezId(id) end
  else
    for id in pairs(zebrane or delta or {}) do wezId(id) end
    if zebrane and delta then for id in pairs(delta) do wezId(id) end end
  end

  local out, braki = {}, 0
  for _, klucz in ipairs(kolejnosc) do
    local v = (zebrane and zebrane[klucz]) or (delta and delta[klucz])
    if type(v) ~= "table" then
      braki = braki + 1
    else
      local o = {
        id = klucz,
        desc = txt.clean(tostring(v.desc or "")),
        hp = tonumber(v.hp),
        enemy = tonumber(v.enemy) or 0,
        team = tonumber(v.team) or 0,
        avatar = tonumber(v.avatar) or 0,
        player = tonumber(v.player) or 0,
        mercenary = tonumber(v.mercenary) or 0,
        szereg = tonumber(v.team_rank),
        atakuje = tostring(tonumber(v.attack_num) or 0),
        typ = txt.norm(tostring(v.entity_type or "")),
        symbol = v.symbol ~= nil and tostring(v.symbol) or nil,
      }
      o.gatunek = wl.lup.gatunek(o.desc)
      out[#out + 1] = o
    end
  end
  return out, braki
end

function E.nieIstota(o)
  if o.hp == nil then return true end
  local d = txt.norm(o.desc)
  for _, w in ipairs(E.NIE_ISTOTA) do
    if d:find(w) then return true end
  end
  return false
end

-- Moje imie: gmcp.Char.Vitals (self = 1) albo gmcp.Gmcp.Init, a w ostatniej
-- kolejnosci scripts.character_name paczki. Potrzebne jako zabezpieczenie:
-- gdyby serwer w jakiejs sytuacji nie oznaczyl mnie polem avatar, bramka
-- "w lokacji jest gracz" zatrzymywalaby bota na moj wlasny widok.
function E.mojeImie()
  local g = rawget(_G, "gmcp")
  local v = g and g.Char and g.Char.Vitals
  if type(v) == "table" and (v.self == 1 or v.self == true) and v.nazwa then return txt.norm(v.nazwa) end
  local i = g and g.Gmcp and g.Gmcp.Init
  if type(i) == "table" and i.nazwa then return txt.norm(i.nazwa) end
  local sc = rawget(_G, "scripts")
  if type(sc) == "table" and type(sc.character_name) == "string" then return txt.norm(sc.character_name) end
  return ""
end

-- entity_type ze zrzutu z gry (25.09.2026): "living" (mob), "player" (gracz),
-- "mercenary" (najemnik). Cokolwiek innego to dla nas "inne" - nie atakujemy
-- czegos, czego nie umiemy nazwac, a "wl obiekty" to pokaze.
E.TYP_MOBA = { living = true, [""] = true }

-- ja | druzyna | gracz | najemnik | sluga | cialo | inne | mob
function E.rola(o)
  if o.avatar == 1 then return "ja" end
  local ja = E.mojeImie()
  if ja ~= "" and txt.norm(o.desc) == ja then return "ja" end
  if o.team == 1 then return "druzyna" end
  if o.player == 1 then return "gracz" end
  if o.mercenary == 1 or o.typ == "mercenary" then return "najemnik" end
  if E.POMOCNICY[o.typ] then return "sluga" end
  if E.nieIstota(o) then return "cialo" end
  if not E.TYP_MOBA[o.typ] then return "inne" end
  return "mob"
end

-- Cel = mob z bialej listy obszaru. Tylko takie atakujemy sami.
function E.cele(lista)
  lista = lista or E.obiekty() or {}
  local wolno = E.bialaLista()
  local out = {}
  for _, o in ipairs(lista) do
    if E.rola(o) == "mob" and wolno[o.gatunek] then out[#out + 1] = o end
  end
  return out
end

-- Wrog = ktokolwiek, kto WALCZY z nami (ze mna albo z druzyna) - niezaleznie
-- od bialej listy. Po tym poznajemy "zaatakowala mnie straz". Bierzemy
-- attack_num (kogo bije), a nie samo enemy: z kodu paczki nie wynika, czy
-- enemy = 1 znaczy "wrogi z natury" czy "wlasnie walczy" - do potwierdzenia
-- przez "wl obiekty" w lokacji z mobem, ktory jeszcze nie zaatakowal.
function E.wrogowie(lista)
  lista = lista or E.obiekty() or {}
  local nasi = {}
  for _, o in ipairs(lista) do
    if o.avatar == 1 or o.team == 1 then nasi[o.id] = true end
  end
  local out = {}
  for _, o in ipairs(lista) do
    local r = E.rola(o)
    if (r == "mob" or r == "gracz" or r == "najemnik") and nasi[o.atakuje] then
      out[#out + 1] = o
    end
  end
  return out
end

function E.jaZListy(lista)
  for _, o in ipairs(lista or {}) do
    if o.avatar == 1 then return o end
  end
  return nil
end

function E.najemnikZListy(lista)
  for _, o in ipairs(lista or {}) do
    if o.team == 1 and o.avatar ~= 1 then return o end
  end
  return nil
end

function E.bossWLokacji(lista)
  local B = rawget(wl, "bossowie")
  if not (B and B.znajdz) then return nil end
  for _, o in ipairs(lista or {}) do
    if E.rola(o) == "mob" then
      local ok, wpis = pcall(B.znajdz, o.desc)
      if ok and wpis then return o.desc, wpis end
    end
  end
  return nil
end

-- SOLO (zgloszenie 02.10.2026: "lazik nie przewiduje chodzenia solo bez
-- najemnika"). Solo = w GMCP nie ma nikogo z druzyny poza mna. Wtedy nie ma
-- za kim sie chowac (gra: "Alez nie masz zadnej druzyny!"), nie ma kogo
-- leczyc w walce, a po walce doleczamy SIEBIE (decyzja gracza: "w walce nic
-- nie rzuca, dolecza dopiero w spokoju, przed pojsciem dalej").
-- Sprawdzane przy KAZDYM wejsciu do lokacji - najemnik moze dobiec albo odejsc.
function E.solo(lista)
  if lista == nil then return E.stan.solo end
  return E.najemnikZListy(lista) == nil
end

-- Ustala E.stan.solo przy wejsciu do lokacji i mowi o ZMIANIE (nie co lokacje).
-- Brak najemnika przy jednym wejsciu to jeszcze nie solo: GMCP bywa o chwile
-- za "Za toba przybywa Gorzom." - dopiero dwa wejscia pod rzad albo odpowiedz
-- gry na zaslone ("Alez nie masz zadnej druzyny!", E.brakNajemnika).
function E.ustalSolo(lista, opis)
  local S = E.stan
  local brak = E.solo(lista)
  S.brakNajemnikaWejsc = brak and ((S.brakNajemnikaWejsc or 0) + 1) or 0
  local solo = brak and (S.solo or S.brakNajemnikaWejsc >= 2 or opis ~= nil)
  if solo and not S.solo then
    E.info(W.kb("uwaga") .. "solo - najemnika przy mnie nie ma<reset>" .. (opis and (" (" .. opis .. ")") or "")
           .. ": nie chowam sie za nikogo, w walce nie lecze, "
           .. (E.magiaWolno() and "po walce doleczam sie przed dalsza droga" or "magia wyl - nie lecze wcale"))
  elseif not solo and S.solo then
    E.info(W.kb("dobrze") .. "najemnik znow przy mnie<reset> - wracam do zwyklego trybu (" .. E.ust.tryb .. ")")
  end
  S.solo = solo and true or false
  return S.solo
end

-- Czy w tej lokacji jest robota - pytanie lazika, gdy chce isc dalej albo
-- tylko PRZEJSC (zaczepy wartoZostac i przedRuchem). Te same warunki co
-- w E.wLokacji: cel z bialej listy, nie wiecej niz limit, albo ktos, kto nas
-- juz bije. Gracz albo boss w lokacji to NIE robota: w E.wLokacji skonczylyby
-- sie stopem, a przechodzac obok nie ma powodu stawac.
-- Zwraca krotki opis ("3 cele") albo nil.
function E.coTuDoRoboty(lista)
  lista = lista or E.obiekty()
  if lista == nil then return nil end
  local wrogowie = E.wrogowie(lista)
  for _, o in ipairs(lista) do
    if E.rola(o) == "gracz" then return nil end
  end
  if #wrogowie > 0 then return "bije mnie " .. wrogowie[1].desc end
  local cele = E.cele(lista)
  if #cele == 0 then return nil end
  local maks = E.maksCelow()
  if maks > 0 and #cele > maks then return nil end
  if E.ust.boss and E.bossWLokacji(lista) then return nil end
  return #cele .. (#cele == 1 and " cel" or " celow")
end

-- ===========================================================================
-- Tryb dla lazika
-- ===========================================================================

E.trybLazika = {
  nazwa = "exp",
  ust = {},
  wLokacji   = function() return E.wLokacji() end,
  walka      = function(linia) return E.liniaWalki(linia) end,
  juzTu      = function(id, m) return E.juzTu(id, m) end,
  wyczerpane = function() return E.wyczerpane() end,
  pomin      = function() return E.pomin() end,
  stop       = function(powod) return E.poStopie(powod) end,
  witalne    = function(w) return E.witalne(w) end,
  ruchOdrzucony = function(powod, kierunek) return E.ruchOdrzucony(powod, kierunek) end,
  przybycie  = function(id, m) return E.przybycie(id, m) end,
  doszlo     = function(cel) return E.doszlo(cel) end,
  wartoZostac = function(id, m) return E.wartoZostac(id, m) end,
  przedRuchem = function() return E.przedRuchem() end,
}

-- Nadpisania ustawien lazika na czas expienia. Teren WYLACZONY: expowiska to
-- obozy, mury, korytarze i jaskinie - dokladnie to, co filtr terenu lazika
-- zielarskiego odrzuca (L.NIE_TEREN ma "oboz", "mur ", "jaskin", "korytarz",
-- "ruin", "baszt", "wiez", "plac"). Zamiast terenu trzyma nas obszar.
-- Odstep lazika na 0: o powrotach decyduje E.juzTu (wlasne znaczniki).
function E.odswiezTryb()
  E.trybLazika.ust = {
    teren = false,
    obszar = E.ust.obszar,
    zasieg = E.ust.zasieg,
    odstep = 0,
    hp = E.ust.hpStop,
  }
end
E.odswiezTryb()

-- ===========================================================================
-- Maszyna walki
-- ===========================================================================

function E.juzTu(id, m)
  if E.ust.odstep <= 0 then return nil end
  local w = E.lokacje[id]
  if not w or w.kiedy == 0 then return nil end
  local minelo = teraz() - w.kiedy
  if minelo < E.ust.odstep * 60 then
    -- Swiezo wyczyszczona, ale znow ktos tu stoi (Moria odradza szybciej niz
    -- 'odstep') - nie pomijamy (zgloszenie 02.10.2026).
    if E.coTuDoRoboty() then return nil end
    return "wyczyszczona " .. math.floor(minelo / 60) .. " min temu - pomijam"
  end
  return nil
end

-- Lazik tylko PRZECHODZI przez te lokacje (trasa po mapie, lokacja odwiedzona
-- w tym przebiegu) - a tu stoja cele. Zgloszenie 02.10.2026: "lazik w morii
-- ignoruje juz zespawnowane npc, omija lokacje, na ktorych sa wrogowie do
-- zabicia". Log 2026-10-02#08-35-07: "nic tu wiecej - wracam 10 kroki" przez
-- osiem lokacji z hobgoblinami (4, 2, 5, 3, 2, 4, 2, 3) bez jednego ciosu.
function E.wartoZostac(id, m)
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza ~= "spoczynek" and S.faza ~= "powrot" then return false end
  local co = E.coTuDoRoboty()
  if not co then return false end
  E.licznik.poDrodze = (E.licznik.poDrodze or 0) + 1
  E.zdarzenie("po drodze: " .. co)
  E.cicho("po drodze: " .. co .. " - zostaje i bije")
  return true
end

-- Ostatnia chwila przed ruchem (L.wybierz). Zostajemy, gdy w lokacji pojawil
-- sie ktos do bicia (zasadzka po walce, mob w trakcie oprawiania cial) albo
-- gdy gra zapowiedziala tu zasadzke, a mob jeszcze nie stanal. Najwyzej
-- E.ZOSTAN_MAKS razy na lokacje w E.ZOSTAN_OKNO_S - bezpiecznik przed
-- krazeniem wLokacji -> dalej -> wybierz -> wLokacji.
E.ZOSTAN_MAKS = 6
E.ZOSTAN_OKNO_S = 120
function E.przedRuchem()
  local S = E.stan
  if not S.aktywny or S.faza ~= "spoczynek" then return false end
  local id = L.stan.tutaj.id
  local z = S.zostan
  if not z or z.id ~= id or (teraz() - z.od) > E.ZOSTAN_OKNO_S then
    z = { id = id, ile = 0, od = teraz() }
    S.zostan = z
  end
  if z.ile >= E.ZOSTAN_MAKS then return false end
  local powod = nil
  if E.zasadzkaTutaj() and not S.zasadzka.odczekana then
    powod = "zapowiedz zasadzki"
  else
    powod = E.coTuDoRoboty()
  end
  if not powod then return false end
  z.ile = z.ile + 1
  E.licznik.ponownie = (E.licznik.ponownie or 0) + 1
  E.zdarzenie("zostaje: " .. powod)
  return true
end

-- Zapowiedziana zasadzka w BIEZACEJ lokacji (E.zasadzka) - wazna przez
-- E.ZASADZKA_WAZNA_S, bo tyle najdluzej mob idzie po zapowiedzi.
E.ZASADZKA_WAZNA_S = 20
function E.zasadzkaTutaj()
  local z = E.stan.zasadzka
  return z ~= nil and z.id == L.stan.tutaj.id and (teraz() - z.od) <= E.ZASADZKA_WAZNA_S
end

local function opisListy(lista, ile)
  local nazwy = {}
  for _, o in ipairs(lista) do
    nazwy[#nazwy + 1] = o.desc
    if #nazwy >= (ile or 4) then break end
  end
  return table.concat(nazwy, ", ") .. (#lista > #nazwy and (" i " .. (#lista - #nazwy) .. " wiecej") or "")
end

-- Wywolywane przez lazika, gdy dotarl do lokacji (L.tryb.wLokacji).
function E.wLokacji()
  local S = E.stan
  if not S.aktywny then return end
  if not L.wolnoDzialac(E.wLokacji) then faza("pauza"); return end
  E.skasujWszystko()
  S.walka = nowaWalka()
  S.walka.od = teraz()
  S.przodZBrakuMany = false
  S.walka.ostatniaLinia = teraz()
  S.walka.ostatniCios = teraz()
  S.walka.ciosow = E.licznikCiosow()
  faza("rozpoznanie")

  local T2 = L.stan.tutaj
  local w = E.lokacja(T2.id)
  w.obszar, w.nazwa = T2.obszar or "", T2.nazwa or ""

  local lista = E.obiekty()
  if lista == nil then
    return E.stopAlarm("brak gmcp.Objects - nie wiem, kto stoi w lokacji",
                       { "paczka warlock_scripts musi byc wlaczona (to ona dostarcza te tabele)",
                         "sprawdz komenda: wl obiekty" })
  end

  -- gracz w lokacji: staje. Nie chcemy ani PK, ani bicia mobow komus pod nosem.
  for _, o in ipairs(lista) do
    if E.rola(o) == "gracz" then
      return E.stopAlarm("w lokacji jest gracz: " .. o.desc, { "staje - zdecyduj sam" })
    end
  end

  if E.ust.boss then
    local nazwa = E.bossWLokacji(lista)
    if nazwa then
      return E.stopAlarm("BOSS w lokacji: " .. nazwa,
                         { "bossa nie bije automatem - 'bossowie " .. nazwa .. "' pokaze karte",
                           "gdy chcesz, wylacz strazy: lazik exp boss wyl" })
    end
  end

  local cele = E.cele(lista)
  local wrogowie = E.wrogowie(lista)
  w.mobow = #cele

  -- SOLO (02.10.2026): sprawdzane przy kazdym wejsciu - najemnik moze dobiec
  -- albo zostac w tyle. Jedno wejscie bez niego to jeszcze nie solo (GMCP
  -- bywa o chwile za "Za toba przybywa Gorzom."); dwa pod rzad albo odpowiedz
  -- gry "Alez nie masz zadnej druzyny!" (E.brakNajemnika) - juz tak.
  E.ustalSolo(lista)

  if #cele == 0 then
    if #wrogowie > 0 then
      local o = wrogowie[1]
      return E.stopAlarm("atakuje mnie " .. o.desc .. " - a nie ma go na liscie celow",
                         { "dopusc go:  lazik exp cele +" .. o.gatunek,
                           "albo uciekaj sam - modul nie ucieka" })
    end
    -- Gra ZAPOWIEDZIALA zasadzke w tej lokacji (E.zasadzka) - czekamy na nia,
    -- nawet jesli w tej wizycie juz raz czekalismy.
    if E.zasadzkaTutaj() and not S.zasadzka.odczekana then
      S.zasadzka.odczekana = true
      S.czekanoW, S.czekanoKiedy = T2.id, teraz()   -- to jest czekanie tej wizyty
      faza("czekam")
      E.zaplanuj("czekam", E.ZASADZKA_S, function()
        if E.stan.aktywny and E.stan.faza == "czekam" then E.wLokacji() end
      end)
      return
    end
    -- ZASADZKA (Moria, 29.09.2026). Zgloszenie: "jak wchodzimy na lokacje,
    -- wydaje sie pusta ale wystarczy chwile poczekac i pojawiaja sie wrogowie".
    -- Log 2026-09-29#20-20-36: ze 123 wejsc az 104 wygladalo pusto, a mimo to
    -- 11 razy przyszla zasadzka - zapowiadana ZAWSZE tym samym zdaniem
    -- ("Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.",
    -- 11/11 zakonczone atakiem). Mob NIE wchodzi do lokacji na piechote:
    -- w calym logu nie ma ani jednej linii o wejsciu moba, wiec jedynym
    -- zrodlem prawdy jest GMCP - a ono pokazuje go dopiero, gdy juz stoi.
    -- Stad: chwila czekania i ponowne spojrzenie w Objects.
    -- Czekamy RAZ na wizyte. Sama rownosc id nie wystarczy, bo do lokacji
    -- wracamy po 'odstep' minut na nowa runde - stad drugi warunek na czas.
    -- Od 02.10.2026 TYLKO w regionie, w ktorym gra zasadzki zapowiada
    -- (E.czekajTu) - zgloszenie: "lazik traktuje kazde expowisko jak Morie".
    local czekaj = E.czekajTu(T2.obszar)
    if czekaj > 0
       and (S.czekanoW ~= T2.id or (teraz() - (S.czekanoKiedy or 0)) > E.CZEKANIE_WAZNE_S) then
      S.czekanoW, S.czekanoKiedy = T2.id, teraz()
      faza("czekam")
      E.zaplanuj("czekam", czekaj, function()
        if E.stan.aktywny and E.stan.faza == "czekam" then E.wLokacji() end
      end)
      return
    end

    S.zasadzka = nil
    w.pusto = w.pusto + 1
    w.kiedy = teraz()
    E.zapiszLokacje(T2.id)
    E.licznik.pustych = E.licznik.pustych + 1
    local mobow, obcy = 0, nil
    for _, o in ipairs(lista) do
      if E.rola(o) == "mob" then mobow = mobow + 1; obcy = obcy or o end
    end
    local powod = "pusto - ide dalej"
    if mobow > 0 then
      powod = mobow .. " mobow, zaden nie jest na liscie celow (" .. obcy.gatunek
              .. ") - ide dalej;  lazik exp cele +" .. obcy.gatunek .. " dopuszcza"
    end
    -- "spoczynek" PRZED L.dalej: w drodze modul nie walczy, a zaczepy lazika
    -- (wartoZostac, przedRuchem) pytaja wlasnie o te faze. Do 02.10.2026 zostawala
    -- tu "rozpoznanie" - i cala droga do nastepnej lokacji wygladala jak walka.
    faza("spoczynek")
    return L.dalej(powod)
  end

  -- BRAMKA LICZBY CELOW (27.09.2026). Dwunastu hobgoblinow zabilo Gorzoma,
  -- przy trzynastu gracz musial uciekac sam; siedmiu udalo sie wyczyscic.
  -- Takiej lokacji nie zaczynamy - idziemy dalej i mowimy o tym glosno.
  -- Limit jest NA OBSZAR (zgloszenie 28.09.2026): jedno expowisko wytrzymuje
  -- osmiu, inne dwoch. Brak wpisu dla obszaru = limit ogolny.
  local maksCelow, skadLimit = E.maksCelow()
  if maksCelow > 0 and #cele > maksCelow then
    w.kiedy = 0                    -- nie udajemy, ze wyczyszczona
    E.zapiszLokacje(T2.id)
    E.licznik.zaTlumnych = (E.licznik.zaTlumnych or 0) + 1
    E.info(W.kb("uwaga") .. "za duzo celow: " .. #cele .. " (limit " .. maksCelow
           .. ", " .. skadLimit .. ")<reset> - nie wchodze. " .. opisListy(cele, 3)
           .. "   [lazik exp makscelow " .. (#cele) .. " gdyby jednak - tu, w tym obszarze]")
    -- Tlum juz nas bije (zasadzka ponad limit): zwykle "ide dalej" byloby
    -- ucieczka na oslep - odwrot przynajmniej wie, dokad uciekac.
    if #wrogowie > 0 and E.ust.odwrot then
      return E.odwrot("zaatakowalo mnie " .. #cele .. " celow (limit " .. maksCelow .. ")")
    end
    faza("spoczynek")
    return L.dalej("")
  end

  -- Gdy ktos NAS juz bije, bramki many i zdrowia nie maja sensu: walka i tak
  -- trwa, a czekanie zabieraloby tylko "gzabij wszystkich" i leczenie.
  -- Za nisko na walke chroni odwrot (E.witalne), nie stanie w miejscu.
  local atakowany = #wrogowie > 0

  -- BRAMKA MANY (27.09.2026). Przy manie 0/11 nie ma czym leczyc najemnika -
  -- a to on stoi z przodu. Wchodzenie w walke bez leczenia to byla dokladnie
  -- ta pomylka, ktora skonczyla sie smiercia Gorzoma.
  local mana = L.stan.witalne.mana
  if not atakowany and E.magiaWolno() and E.ust.manaWalka > 0 and mana and mana <= E.ust.manaWalka then
    faza("pauza")
    S.manaCzekaOd = S.manaCzekaOd or teraz()
    if (teraz() - S.manaCzekaOd) > E.ust.manaCzekanieMaks then
      S.manaCzekaOd = nil
      return E.stopAlarm("mana " .. mana .. "/11 nie wraca od " .. math.floor(E.ust.manaCzekanieMaks / 60) .. " min",
                         { "bez many nie mam czym leczyc najemnika, a on stoi z przodu",
                           "wypij miksture many albo odpocznij i 'lazik exp start'" })
    end
    if not S.pauzaManaOglaszana then
      S.pauzaManaOglaszana = true
      E.cicho("mana " .. mana .. "/11 (prog " .. E.ust.manaWalka .. ") - czekam, bo bez many nie wylecze najemnika  ["
              .. opisListy(cele) .. "]")
    end
    E.zaplanuj("zdrowie", E.ZDROWIE_S, function() if E.stan.aktywny then E.wLokacji() end end)
    return
  end
  S.manaCzekaOd, S.pauzaManaOglaszana = nil, false

  -- bramka zdrowia: w walce nie wchodzimy poobijani
  local hp = L.stan.witalne.hp
  if not atakowany and hp and hp <= E.ust.hpWalka then
    faza("pauza")
    if not S.pauzaOglaszana then
      S.pauzaOglaszana = true
      E.cicho("kondycja " .. hp .. "/13 (prog " .. E.ust.hpWalka .. ") - czekam, az sie wylizesz  ["
              .. opisListy(cele) .. "]")
    end
    E.zaplanuj("zdrowie", E.ZDROWIE_S, function() if E.stan.aktywny then E.wLokacji() end end)
    return
  end
  S.pauzaOglaszana = false

  -- Oprawianie cial w toku (modules/lowiectwo.lua) blokowaloby atak i leczenie
  -- do konca kazdego ciecia - wstrzymujemy je; wroci do cial po walce.
  local Lw = rawget(wl, "lowiectwo")
  if type(Lw) == "table" and type(Lw.wstrzymaj) == "function" then pcall(Lw.wstrzymaj, "walka") end

  S.pusteObroty = 0
  S.odrodzenieOglaszane = false     -- po walce nowe czekanie na odrodzenie = nowy komunikat
  E.licznik.lokacji = E.licznik.lokacji + 1
  E.licznik.walk = E.licznik.walk + 1
  w.walk = w.walk + 1
  E.zapiszLokacje(T2.id)
  S.walka.celow = #cele
  S.walka.zywych = #cele
  E.zdarzenie("walka: " .. #cele .. " celow (" .. opisListy(cele, 3) .. ")")
  E.cicho(#cele .. (#cele == 1 and " cel: " or " celow: ") .. opisListy(cele, 4))
  -- Lista czarow ustawiana PRZED walka: miedzy walkami mana odrasta, wiec to
  -- tutaj lanca wraca na liste, gdy jest z czego ja rzucac.
  E.pilnujMagii(lista)
  return E.atak()
end

-- Jedna komenda na cala lokacje. Zaslona OSOBNO i chwile pozniej: zmiana
-- szeregu to czynnosc czasowa ("Zaczynasz zmieniac swoja pozycje w szeregu."),
-- a w logach robisz to dokladnie w tej kolejnosci.
function E.atak()
  local S = E.stan
  if not S.aktywny then return false end
  -- Gra juz powiedziala, ze nie ma kogo dolozyc (patrz E.atakToNajemnik).
  -- Ponawianie w tym stanie to prosta droga do "Chcesz zaatakowac Gorzoma".
  -- Znaczek zdejmuje nowy cel (E.przybyl) albo trup (E.zabity).
  if S.walka.wszyscyZajeci then
    faza("walka")
    return false
  end
  faza("atak")
  S.walka.gzabij = S.walka.gzabij + 1
  S.walka.prob = S.walka.prob + 1
  E.licznik.gzabij = E.licznik.gzabij + 1
  E.wyslij(E.KOMENDA_ATAKU)
  E.zaplanuj("atak", E.ATAK_PONOW_S, function()
    -- brak potwierdzenia ("Atakujesz ..." / "Tak, tak.") - ale najpierw GMCP:
    -- moby moga byc juz martwe (zginely, zanim potwierdzenie doszlo), a wtedy
    -- ponowny "gzabij wszystkich" leci w pusta lokacje
    if not E.stan.aktywny or E.stan.faza ~= "atak" then return end
    local lista = E.obiekty()
    if lista ~= nil and #E.cele(lista) == 0 and #E.wrogowie(lista) == 0 then
      faza("walka")
      return E.koniecWalki()
    end
    if E.stan.walka.prob >= E.ATAK_PROB then
      return E.stopAlarm("gra nie odpowiada na '" .. E.KOMENDA_ATAKU .. "' (" .. E.ATAK_PROB .. " proby)")
    end
    E.atak()
  end)
  if E.ust.tryb == "zaslona" and not S.solo then
    E.zaplanuj("zaslona", E.ZASLONA_S, function() E.zaslon() end)
  end
  return true
end

function E.zaslon()
  local S = E.stan
  if not S.aktywny then return false end
  if E.ust.tryb ~= "zaslona" then return false end
  -- SOLO: nie ma za kim sie schowac (gra: "Alez nie masz zadnej druzyny!")
  if S.solo then return false end
  -- 27.09.2026, SMIERC GORZOMA: E.atak planuje zaslone na +1,5 s, a mana
  -- w tym czasie kazala nam wyjsc PRZED najemnika. Zaplanowana zaslona
  -- cofala nas za niego, wiec Gorzom stal z przodu, a ja bez many nie
  -- mialem czym go leczyc. Jedno miejsce, ktore o tym wie - tutaj.
  if S.przodZBrakuMany then return false end
  S.walka.zaslon = S.walka.zaslon + 1
  S.walka.zaslonaWyslana = teraz()
  E.licznik.zaslon = E.licznik.zaslon + 1
  E.wyslij(E.KOMENDA_ZASLONY)
  return true
end

-- Atak przyjety: "Atakujesz A, B i C." albo "Tak, tak." (gdy juz walczysz).
function E.atakPrzyjety(wyliczenie)
  local S = E.stan
  if not S.aktywny then return false end
  E.skasuj("atak")
  S.walka.prob = 0
  E.zaangazowany()
  if wyliczenie and wyliczenie ~= "" then
    local ile = #wl.lup.rozdziel(wyliczenie)
    if ile > 0 then
      S.walka.zywych = math.max(S.walka.zywych, ile)
      S.walka.celow = math.max(S.walka.celow, ile)
    end
  end
  if S.faza == "atak" then
    faza("walka")
    E.puls()
  end
  return true
end

-- "Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie."
-- (log 2026-09-29#21-23-42, 12 razy; w starszych logach tez Brumb - czyli
-- dowolny czlonek druzyny). Zmierzone: ta odmowa pada WYLACZNIE wtedy, gdy
-- walka juz trwa - 12 na 23 takie wyslania, a przy 11 wyslaniach przed walka
-- nie padla ANI RAZU. Znaczenie jest wiec takie: wszystko wrogie jest juz
-- zaatakowane i "wszystkich" nie ma juz kogo dolozyc procz naszego najemnika.
-- To NIE jest blad - to potwierdzenie, ze walka idzie. Dawniej wygladalo jak
-- cisza: modul ponawial komende (i dopiero ponowienia robily z tego serie
-- prob zaatakowania najemnika), a po E.ATAK_PROB stawal z alarmem
-- "gra nie odpowiada na 'gzabij wszystkich'" - 4 razy w jednym przebiegu.
function E.atakToNajemnik(kto)
  local S = E.stan
  if not S.aktywny then return false end
  E.skasuj("atak")
  S.walka.prob = 0
  S.walka.wszyscyZajeci = true
  E.licznik.zajetychCelow = (E.licznik.zajetychCelow or 0) + 1
  E.zdarzenie("gzabij odbite: wszystko juz zaatakowane (" .. txt.clean(kto or "") .. ")")
  if S.faza == "atak" then
    faza("walka")
    E.puls()
  end
  return true
end

-- "Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby
-- zaatakowac kogos innego." - 712 razy w logach. To cierpliwosc, nie porazka:
-- ponawiamy po chwili i NIE liczymy tego do E.ATAK_PROB (taka sama dyscyplina
-- jak "zajety" w laziku).
function E.atakZaSzybko()
  local S = E.stan
  if not S.aktywny or S.faza ~= "atak" then return false end
  E.skasuj("atak")
  S.walka.prob = math.max(0, S.walka.prob - 1)
  E.zaplanuj("atak", E.ATAK_COFNIETY_S, function()
    if E.stan.aktywny and E.stan.faza == "atak" then E.atak() end
  end)
  return true
end

-- Serce walki: co E.PULS_S patrzymy, co mowi GMCP. Wszystkie decyzje sa TU,
-- w jednym miejscu - triggery tylko notuja, ze cos sie stalo.
-- Przyspieszenie pulsu po zdarzeniu (trup, ucieczka, zmiana obiektow w GMCP).
-- OSOBNA nazwa timera, zeby NIE przestawiac zwyklego pulsu: gdyby zdarzenia
-- szly gestiej niz to opoznienie, ciagle przesuwany "puls" nigdy by nie
-- odpalil - a to on podejmuje wszystkie decyzje.
function E.pobudka(sekundy)
  if not E.stan.aktywny then return false end
  if E.stan.faza ~= "walka" then return false end
  E.zaplanuj("pobudka", sekundy or 0.7, function() E.puls() end)
  return true
end

function E.puls()
  local S = E.stan
  E.skasuj("pobudka")
  if not S.aktywny then return end
  if S.faza ~= "walka" then return end
  local lista = E.obiekty()
  if lista == nil then
    -- GMCP zamilklo w trakcie walki: jedziemy na licznikach z tekstu
    if S.walka.zywych <= 0 then return E.koniecWalki() end
  else
    -- najemnik dobiegl w trakcie walki - koniec solo (zaslona i leczenie wracaja)
    if S.solo and E.najemnikZListy(lista) then
      S.solo, S.brakNajemnikaWejsc = false, 0
      E.zdarzenie("najemnik dobiegl w trakcie walki - koniec solo")
    end
    local cele = E.cele(lista)
    local wrogowie = E.wrogowie(lista)
    S.walka.zywych = #cele
    if #cele == 0 and #wrogowie == 0 then return E.koniecWalki() end
    if #cele == 0 and #wrogowie > 0 then
      local o = wrogowie[1]
      return E.stopAlarm("walczy ze mna " .. o.desc .. " - nie ma go na liscie celow",
                         { "dopusc go:  lazik exp cele +" .. o.gatunek })
    end
    -- POSILKI: jesli w trakcie walki celow przybylo ponad limit, wychodzimy.
    -- Bramka w E.wLokacji patrzy tylko na moment wejscia, a hobgobliny
    -- dolaczaja po kolei ("X koncentruje sie na walce z toba!").
    local maksCelow = E.maksCelow()
    if maksCelow > 0 and #cele > maksCelow and E.ust.odwrot then
      if E.odwrot("w lokacji juz " .. #cele .. " celow (limit " .. maksCelow .. ")") then return end
    end

    -- KONDYCJA NAJEMNIKA -> ODWROT (27.09.2026). To jest brakujaca bramka,
    -- ktora zabila Gorzoma: modul patrzyl tylko na MOJE zdrowie, a ja stalem
    -- schowany za nim i nic mi nie bylo. On tankowal dwunastu hobgoblinow,
    -- mana byla na zerze, wiec leczenie nie mialo z czego dzialac - i padl.
    -- Ucieczka ratuje tez jego: "Za toba przybywa Gorzom" w 193 z 219
    -- ucieczek w logach, czyli najemnik idzie za nami.
    if E.odwrotDlaNajemnika(lista) then return end
    E.mozeLeczyc(lista)
    -- NAJPIERW lista czarow, potem szeregi: zdjecie lancy oddaje mane
    -- i cooldown modlitwy, wiec moze zalatwic sprawe, zanim E.pilnujMany
    -- uzna, ze trzeba isc przed najemnika.
    E.pilnujMagii(lista)
    E.pilnujMany(lista)
    E.pilnujSzeregu(lista)
  end
  -- Czy ja w ogole bije (03.10.2026). Po zdrowiu i szeregach: odwrot ma
  -- pierwszenstwo, a "wesprzyj" i tak idzie tylko w fazie walki.
  E.pilnujWsparcia(lista)

  local hp = L.stan.witalne.hp
  if hp and E.ust.leczMnie > 0 and hp <= E.ust.leczMnie then
    E.lecz(E.ALIAS_LECZ_MNIE, "siebie")
  end

  if (teraz() - S.walka.od) > E.ust.maks then
    return E.stopAlarm("walka trwa " .. math.floor((teraz() - S.walka.od) / 60) .. " min",
                       { "zostalo " .. S.walka.zywych .. " celow - cos nie idzie" })
  end
  if (teraz() - S.walka.ostatniaLinia) > E.BEZRUCHU_S then
    return E.stopAlarm("cisza " .. E.BEZRUCHU_S .. " s, a wrog zyje",
                       { "moze stoi w innym szeregu albo nie da sie go trafic" })
  end
  E.zaplanuj("puls", E.PULS_S, E.puls)
end

function E.koniecWalki()
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza == "po-walce" then return false end
  faza("po-walce")
  E.skasuj("puls"); E.skasuj("atak"); E.skasuj("zaslona")
  -- Twoj trigger "kosztownosci" wyslal po kazdym zabiciu piec komend, a rytual
  -- pogrzebowy (/zsk) jest czynnoscia czasowa - ruch w jej trakcie dostaje
  -- "W tej chwili wykonujesz inna czynnosc" i ginie. Czekamy na cisze.
  E.zaplanuj("cisza", E.CISZA_S, function() E.poCiszy() end)
  E.zaplanuj("ciszaMaks", E.CISZA_MAKS_S, function() E.poCiszy() end)
  return true
end

-- Ksiegowanie skonczonej walki w lokacji (zabici, kiedy czysto) - takze gdy
-- z ciszy po walce przechodzimy prosto do nastepnej walki albo do leczenia,
-- bo E.wLokacji zaczyna licznik walki od zera. Zwraca opis do wypisania.
function E.zaksiegujWalke()
  local S = E.stan
  local T2 = L.stan.tutaj
  local w = E.lokacja(T2.id)
  w.zabic = w.zabic + S.walka.zabitych
  w.kiedy = teraz()
  E.zapiszLokacje(T2.id)
  local czas = teraz() - S.walka.od
  local opis = string.format("czysto: zabitych %d%s w %d:%02d",
      S.walka.zabitych,
      S.walka.uciekli > 0 and (", ucieklo " .. S.walka.uciekli) or "",
      math.floor(czas / 60), czas % 60)
  S.walka.zabitych, S.walka.uciekli = 0, 0       -- zaksiegowane
  return opis
end

function E.poCiszy()
  local S = E.stan
  if not S.aktywny or S.faza ~= "po-walce" then return false end
  E.skasuj("cisza"); E.skasuj("ciszaMaks")
  local opis = E.zaksiegujWalke()
  -- Ktos przyszedl, gdy zbieralismy lup (zasadzka po walce - Moria): zostajemy
  -- i bijemy, zamiast wychodzic spod ciosow (zgloszenie 02.10.2026).
  local co = E.coTuDoRoboty()
  if co then
    E.cicho(opis .. " - ale " .. co .. ", zostaje")
    E.licznik.ponownie = (E.licznik.ponownie or 0) + 1
    return E.wLokacji()
  end
  -- SOLO: doleczamy sie, zanim pojdziemy dalej (decyzja gracza 02.10.2026).
  if S.solo and E.potrzebaDoleczenia() then return E.dolecz(opis) end
  faza("spoczynek")
  return L.dalej(opis .. " - ide dalej")
end

-- Kazda linia z gry: w fazie "po-walce" odsuwa moment "ucichlo" (to samo,
-- co L.liniaGry robi dla lazika po znalezisku).
-- Czy ta linia to wymiana ciosow? Do WATCHDOGA, nie do rozbioru - pelny
-- rozbior ma wl.walkaKolory.linia i tam nalezy siegac, gdy trzeba wiedziec
-- KTO KOGO i JAK MOCNO. Tutaj pytanie jest jedno: czy w grze cokolwiek sie
-- dzieje. Slowa zmierzone na liniach z logu 29.09, na ktorych watchdog
-- strzelil falszywie (mob parowal wszystko, wiec zaden cios nie wchodzil).
local SLOWA_WALKI = {
  "trafiaj", "unika", "unikasz", "paruje", "parujesz", "zastawia", "zastawiasz",
  "wyprowadz", "uderza", "uderzasz", "nie udaje sie trafic", "zostawia",
  "markuje cios", "uchyla", "uchylasz", "blokowac", "przebija sie",
}

local function czyLiniaWalki(tekst)
  if tekst == nil or tekst == "" then return false end
  local m = txt.male(tekst)
  for _, s in ipairs(SLOWA_WALKI) do
    if m:find(s, 1, true) then return true end
  end
  return false
end

function E.liniaGry(tekst)
  local S = E.stan
  -- Wypis listy czarow konczy pierwsza linia, ktora nie jest jej wierszem.
  -- Poza bramka "aktywny": gracz wpisuje "mustaw" takze przy wylaczonym
  -- laziku, a my chcemy wiedziec, co ma na liscie, zanim ja wyczyscimy.
  if S.magiaZbieram == "naglowek" then
    S.magiaZbieram = true            -- naglowek doszedl tu razem z triggerem
  elseif S.magiaZbieram then
    local czar = tekst and txt.clean(tekst):match("^[> ]*%-%-%s*(.+)$")
    if czar then E.magiaListaWpis(czar) else E.magiaListaKoniec() end
  end
  if not S.aktywny then return end
  if S.faza == "po-walce" then
    E.zaplanuj("cisza", E.CISZA_S, function() E.poCiszy() end)
    return
  end
  -- WATCHDOG CISZY (naprawa 29.09.2026). S.walka.ostatniaLinia odswiezaly
  -- tylko cztery typy linii ("X atakuje cie!", "przebija sie", "Koncentrujesz
  -- sie na walce", panika) plus DELTY gmcp.Objects.Data. Gdy mob paruje
  -- wszystko, obrazen nie ma, wiec HP sie nie zmienia, wiec delty nie ma -
  -- i po 45 s szedl "cisza 45 s, a wrog zyje" w srodku pelnej wymiany ciosow
  -- (dwa razy w logu 29.09). Zwykla linia walki ma teraz prawo odswiezyc
  -- licznik; watchdog dalej lapie prawdziwa cisze, bo wtedy takich linii nie ma.
  if S.faza == "walka" or S.faza == "atak" then
    if czyLiniaWalki(tekst) then S.walka.ostatniaLinia = teraz() end
    -- Moje ciosy policzyl malarz walki - jestem w walce (E.pilnujWsparcia).
    E.odswiezCiosy()
  end
end

-- ---------------------------------------------------------------------------
-- Zdarzenia walki
-- ---------------------------------------------------------------------------

-- Fazy, w ktorych NIE walczymy, choc stoimy w lokacji - atak w nich wraca do
-- E.wLokacji (patrz E.liniaWalki). "spoczynku" tu nie ma: tam lazik juz
-- idzie dalej, a zostanie w lokacji zalatwia jego zaczep przedRuchem.
-- "odrodzenie" (05.10.2026): czekamy na respawn, stojac w miejscu.
local PONOWNIE = { czekam = true, ["po-walce"] = true, dolecz = true, pauza = true, odrodzenie = true }

-- Linia walki od lazika (L.tryb.walka): "X atakuje cie!", "X przebija sie
-- przez twoja obrone!", "Koncentrujesz sie na walce z X.", "Wpadasz w panike!".
-- true = obsluzone (lazik NIE staje).
function E.liniaWalki(linia)
  local S = E.stan
  if not S.aktywny then return false end
  linia = txt.clean(linia or "")
  if linia:find("Wpadasz w panike", 1, true) then
    if E.panika() then return true end
    E.stopAlarm("PANIKA - gra wyrzuca Cie z lokacji",
                { "sprawdz, gdzie jestes ('lazik' pokaze), dolecz sie i 'lazik exp start'" })
    return true
  end
  -- Ktos zaatakowal w trakcie leczenia: nie stoimy i nie bijemy sie poobijani.
  if S.faza == "leczenie" and linia:find(" cie", 1, true) then
    E.zaplanuj("lecz", 0.2, function() E.leczSie() end)
    return true
  end
  S.walka.ostatniaLinia = teraz()
  -- Atak, gdy NIE walczymy: czekanie na zasadzke, cisza po walce, doleczanie,
  -- pauza na zdrowie. Ktos przyszedl - wracamy do lokacji, E.wLokacji
  -- zdecyduje (bic, uciekac, stanac). Dawniej modul notowal tylko linie
  -- i po chwili wychodzil z lokacji, czyli uciekal na oslep spod ciosow.
  if PONOWNIE[S.faza] then
    E.zaplanuj("ponownie", 0.3, function()
      if E.stan.aktywny and PONOWNIE[E.stan.faza] then
        E.licznik.ponownie = (E.licznik.ponownie or 0) + 1
        E.zdarzenie("atak poza walka (" .. E.stan.faza .. ") - wracam do walki")
        if E.stan.faza == "po-walce" then E.zaksiegujWalke() end
        E.wLokacji()
      end
    end)
  end
  return true
end

-- "Koncentrujesz sie na walce z X." - gra sama wzielo nastepny cel.
function E.nowyCel(kogo)
  local S = E.stan
  if not S.aktywny then return false end
  local M = rawget(wl, "najemnik")
  if M and M.teraz and M.teraz() then return false end   -- to najemnik, nie ja
  S.walka.cel = txt.clean(kogo or "")
  S.walka.ostatniaLinia = teraz()
  E.zaangazowany()                        -- mam nowy cel: "wesprzyj" niepotrzebne
  if E.ust.wsparcie then E.rozwin(E.ALIAS_WSPARCIE) end
  return true
end

function E.zabity(kogo, kto)
  E.stan.walka.wszyscyZajeci = false     -- po trupie znowu warto sprobowac
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.zabitych = S.walka.zabitych + 1
  S.walka.zywych = math.max(0, S.walka.zywych - 1)
  S.walka.ostatniaLinia = teraz()
  E.licznik.zabic = E.licznik.zabic + 1
  E.zdarzenie("zabity " .. txt.clean(kogo or "") .. (kto and (" (" .. kto .. ")") or ""))
  -- decyzje podejmuje puls; tutaj tylko go przyspieszamy, zeby nie czekac
  -- pelnego odstepu na ostatnim trupie
  E.pobudka(0.7)
  return true
end

-- mojCel = true: "X uciekl ci." - uciekl ktos, z kim JA walczylem (prawie
-- zawsze moj biezacy cel). "X w panice wybiega na Y." moze byc o celu
-- najemnika, wiec stamtad przychodzi bez tej flagi.
function E.uciekl(kogo, mojCel)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.uciekli = S.walka.uciekli + 1
  S.walka.zywych = math.max(0, S.walka.zywych - 1)
  S.walka.ostatniaLinia = teraz()
  E.licznik.ucieczek = E.licznik.ucieczek + 1
  E.zdarzenie("uciekl " .. txt.clean(kogo or ""))
  if mojCel then E.celUciekl() end
  E.pobudka(0.7)
  return true
end

-- "X przybywa z polnocy." - nowy mob w trakcie walki (35 razy w logach).
-- Jeden "gzabij wszystkich" wiecej; puls sprawdzi, czy w ogole jest na liscie.
-- ZASADZKA ZAPOWIEDZIANA TEKSTEM (Moria, 29.09.2026). Gra uprzedza, ze ktos
-- nadchodzi, i robi to zawsze tym samym zdaniem: w logu 2026-09-29#20-20-36
-- "Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop." pada 11 razy
-- i ZA KAZDYM z tych razow konczy sie atakiem. To jedyne wyprzedzenie, jakie
-- mamy - GMCP pokazuje moba dopiero, gdy juz stoi w lokacji. Wiec: nie
-- wychodzimy, tylko odswiezamy czekanie i zagladamy do Objects.
-- Od 02.10.2026 takze: (1) region zapamietujemy, nawet gdy lazik stoi - stad
-- wiadomo, gdzie warto czekac (E.zasadzkiTu); (2) zapowiedz po walce (cisza,
-- doleczanie) zatrzymuje nas w lokacji; (3) zapowiedz tuz po "ide dalej"
-- zostaje zapisana i lazik pyta o nia przed ruchem (E.przedRuchem).
function E.zasadzka(linia)
  local S = E.stan
  E.uczZasadzke()
  if not S.aktywny then return false end
  E.zdarzenie("zasadzka: " .. txt.clean(linia or ""))
  E.licznik.zasadzek = (E.licznik.zasadzek or 0) + 1
  S.zasadzka = { id = L.stan.tutaj.id, od = teraz(), odczekana = false }
  local f = S.faza
  if f == "czekam" or f == "rozpoznanie" or f == "po-walce" or f == "dolecz" or f == "odrodzenie" then
    if f == "dolecz" then E.skasuj("dolecz") end
    if f == "odrodzenie" then E.skasuj("runda"); E.skasuj("odrodzenie") end
    if f == "po-walce" then E.zaksiegujWalke() end
    E.skasuj("cisza"); E.skasuj("ciszaMaks")
    S.zasadzka.odczekana = true
    S.czekanoW, S.czekanoKiedy = L.stan.tutaj.id, teraz()   -- to jest czekanie tej wizyty
    faza("czekam")
    E.zaplanuj("czekam", E.ZASADZKA_S, function()
      if E.stan.aktywny and E.stan.faza == "czekam" then E.wLokacji() end
    end)
    return true
  end
  -- "spoczynek" (lazik juz idzie dalej): E.przedRuchem zobaczy zapis i zostanie;
  -- w walce i w odwrocie nic nie zmieniamy - mob i tak dolaczy sam.
  return true
end

function E.przybyl(kogo)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.wszyscyZajeci = false          -- nowy cel: jest kogo dolozyc
  S.walka.nowych = S.walka.nowych + 1
  S.walka.ostatniaLinia = teraz()
  E.licznik.nowych = E.licznik.nowych + 1
  E.zdarzenie("przybyl " .. txt.clean(kogo or ""))
  if S.faza ~= "walka" and S.faza ~= "po-walce" then return false end
  -- wracamy do walki: moze to nowy cel
  E.zaplanuj("nowy", 1.5, function()
    if not E.stan.aktywny then return end
    local lista = E.obiekty()
    local cele = E.cele(lista)
    if #cele == 0 then
      E.pobudka(0.5)
      return
    end
    E.skasuj("cisza"); E.skasuj("ciszaMaks")
    E.stan.walka.zywych = #cele
    E.atak()
  end)
  return true
end

-- Panika albo ucieczka najemnika. W trybie zaslony to koniec zaslony -
-- gra przestawia Cie wtedy do pierwszego szeregu ("Przechodzisz do pierwszego
-- szeregu druzyny, bo z tylu nie ma miejsca.").
function E.najemnikPanikuje(imie, gdzie)
  if not E.stan.aktywny then return false end
  imie = txt.clean(imie or "")
  -- Moby maja przymiotniki ("Czerwonooki wychudzony hobgoblin"), najemnicy
  -- i towarzysze to jedno slowo z wielkiej litery (Gorzom, Grunlu, Brumb).
  if imie == "" or imie:find("%s") then return false end
  local M = rawget(wl, "najemnik")
  local nasz = false
  if M and M.czyZnany then
    local ok, znany = pcall(M.czyZnany, imie)
    nasz = (ok and znany) and true or false
  end
  if not nasz then return false end
  E.stan.walka.zaslonieta = false
  return E.stopAlarm((imie or "najemnik") .. " w panice"
                     .. (gdzie and (" ucieka na " .. gdzie) or ""),
                     { "w trybie zaslony to koniec zaslony - stoje",
                       "dolecz go, sprowadz z powrotem i 'lazik exp start'" })
end

-- ---------------------------------------------------------------------------
-- Szeregi (tryb zaslona)
-- ---------------------------------------------------------------------------

-- Odpowiedzi gry na "przejdz za najemnika" (liczby = wystapienia w 7 logach):
--   Zaczynasz zmieniac swoja pozycje w szeregu.                          296
--   Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.   221  OK
--   Alez Gorzom stoi przed toba...                                        70  juz OK
--   Przechodzisz do pierwszego szeregu druzyny, bo z tylu nie ma miejsca. 20  nie wyszlo
--   Musisz sie skupic po ostatniej zmianie szeregow!                      12  cooldown
--   Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed kogo?                8  BRAK NAJEMNIKA
function E.szeregZmieniony(ktory, zaKogo)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.ostatniaLinia = teraz()
  if ktory == "drugiego" or ktory == "trzeciego" then
    S.walka.zaslonieta = true
    S.walka.szereg = (ktory == "trzeciego") and 3 or 2
    E.zdarzenie("zaslona OK (" .. ktory .. " szereg" .. (zaKogo and (", za " .. zaKogo) or "") .. ")")
  else
    S.walka.zaslonieta = false
    S.walka.szereg = 1
    E.zdarzenie("w pierwszym szeregu")
    if E.ust.tryb == "zaslona" and S.faza == "walka" then
      E.zaplanuj("zaslona", E.ZASLONA_PONOW_S, function() E.zaslon() end)
    end
  end
  return true
end

function E.zaslonaJuzJest()
  if not E.stan.aktywny then return false end
  E.stan.walka.zaslonieta = true
  E.stan.walka.szereg = 2
  E.stan.walka.ostatniaLinia = teraz()
  return true
end

function E.szeregCooldown()
  if not E.stan.aktywny then return false end
  if E.ust.tryb ~= "zaslona" then return false end
  E.zaplanuj("zaslona", E.ZASLONA_PONOW_S, function() E.zaslon() end)
  return true
end

-- "Przejdz gdzie? ..." / "Nie widzisz przy sobie nikogo takiego." to odpowiedzi
-- OGOLNE - gra mowi je tez na inne komendy. Reagujemy tylko, gdy to my przed
-- chwila wyslalismy komende zaslony.
function E.brakNajemnika(linia)
  local S = E.stan
  if not S.aktywny then return false end
  local kiedy = S.walka.zaslonaWyslana or 0
  if kiedy == 0 or (teraz() - kiedy) > 5 then return false end
  E.skasuj("zaslona")
  S.walka.zaslonieta = false
  S.walka.szereg = 1
  -- "Alez nie masz zadnej druzyny!" - gra mowi wprost: chodzisz SOLO.
  if tostring(linia or ""):find("nie masz zadnej druzyny", 1, true) then
    S.brakNajemnikaWejsc = 2
    if not S.solo then
      S.solo = true
      E.info(W.kb("uwaga") .. "solo - gra mowi, ze nie masz druzyny<reset>: nie chowam sie za nikogo, "
             .. "w walce nie lecze, " .. (E.magiaWolno() and "po walce doleczam sie przed dalsza droga"
                                         or "magia wyl - nie lecze wcale"))
    end
    return true
  end
  E.info(W.kb("uwaga") .. "gra nie wie, kogo mam sie chowac za - najemnika przy mnie nie ma<reset>. "
         .. "Bije sam (nawezwij go albo: lazik exp tryb sam)")
  return true
end

-- Puls: czy nadal jestem zasloniety. team_rank z GMCP (paczka: 0 = poza
-- druzyna, 10 = trzeci szereg, inaczej numer szeregu).
function E.pilnujSzeregu(lista)
  if E.ust.tryb ~= "zaslona" then return end
  if E.stan.przodZBrakuMany then return end   -- stoimy z przodu swiadomie (brak many)
  local ja = E.jaZListy(lista)
  local najm = E.najemnikZListy(lista)
  if not ja or ja.szereg == nil or not najm then return end
  local szereg = (ja.szereg == 10) and 3 or ja.szereg
  if szereg and szereg >= 2 then
    E.stan.walka.zaslonieta = true
    E.stan.walka.szereg = szereg
    return
  end
  if szereg == 1 and not timery["zaslona"] then
    E.stan.walka.zaslonieta = false
    E.zdarzenie("wypadlem do 1. szeregu - wracam za najemnika")
    E.zaslon()
  end
end

-- ---------------------------------------------------------------------------
-- Wsparcie najemnika: nie stoje bezczynnie (zgloszenie 03.10.2026)
-- ---------------------------------------------------------------------------
-- "Lazik exp czasami, a nawet czesto - ja nie atakuje wrogow. Powinien
-- profilaktycznie raz na jakis czas wysylac podczas walki komende wesprzyj
-- najemnika."
--
-- CO SIE DZIEJE. 18 logow z lazikiem exp (26.09-03.10.2026), 847 walk, kazda
-- linia przez rozbior malarza walki (wl.walkaKolory, os "jaWrog" = moj cios).
-- Moje ciosy ida gesto: mediana przerwy 2,3 s, 99% przerw ponizej 8 s.
-- Odcinkow, w ktorych walka trwa, a ja przez 15+ linii nie wyprowadzam ani
-- jednego ciosu, jest 45 - i 29 z nich (93% wszystkich takich linii) zaczyna
-- sie tak samo (log 2026-10-03#08-10-15, linia 3457):
--
--   Przebiegly wychudzony hobgoblin uciekl ci.
--   Przebiegly wychudzony hobgoblin w panice wybiega na polnoc.
--   Gorzom koncentruje sie na walce z jednookim chudym hobgoblinem.
--   ... i Gorzom bije sam: 148 linii (tam), 298, 195, 710 (w innych walkach)
--
-- UCIEKA MOJ CEL. Po trupie gra sama daje mi nastepnego ("Koncentrujesz sie
-- na walce z ...") - na 2000 moich zabic stanalem tak RAZ. Po ucieczce - nie:
-- na 58 ucieczek w trwajacej walce tylko 4 razy wzialem nowy cel sam. Reszta
-- wrogow bije Gorzoma (stoje za nim), wiec nikt mnie nie zaczepia, a "gzabij
-- wszystkich" tez nic nie da - druzyna walczy juz ze wszystkimi, gra odpowie
-- "Chcesz zaatakowac Gorzoma?!?!" (E.atakToNajemnik). 03.10.2026 trzy razy
-- STOP "walka trwa 10 min" - za kazdym razem wlasnie tak.
-- Pozostale 16 odcinkow: 14 krotkich (15-22 linie - gesto bijacy wrogowie,
-- nie bezczynnosc), trup bez nowego celu 1 i cel dobity przez Gorzoma 1.
--
-- ODPOWIEDZI GRY NA "wesprzyj". Gracz nigdy nie wspieral najemnika sam, ale
-- serwer relacjonuje rozkaz /nw z punktu widzenia NAJEMNIKA - tym samym
-- szablonem, ktory dostaje wspierajacy (65 logow):
--   Juz walczysz z X.                                                    222
--   Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac ...  200
--   Wspierasz Indre w walce z X.                                          71
--   Nikt z twojej druzyny nie jest zaangazowany w walke.                   4
--   Uhh.. Nie, nie odwazysz sie na to!                                     3
-- "Spokojnie..." i "Juz walczysz" znacza, ze wspierajacy JUZ z kims walczy.
-- Dlatego nie strzelamy na slepo, gdy widac moje ciosy - w srodku walki
-- dawaloby to tylko te dwie linie.
--
-- KIEDY "wesprzyj najemnika" (decyduje puls, triggery tylko notuja):
--   1. zaraz po ucieczce mojego celu ("X uciekl ci." / "Twoj cel zniknal
--      z pola widzenia."), o ile od tej chwili nie bylo mojego ciosu ani
--      nowego celu - najwyzej E.WESPRZYJ_PILNE_MAX razy na ucieczke;
--   2. profilaktycznie: E.ust.wesprzyj sekund (10) bez mojego ciosu - na
--      przyczyny rzadkie albo nieznane (trup bez nowego celu, cel dobity
--      przez Gorzoma, cokolwiek, czego logi jeszcze nie pokazaly).
--      Bez malarza walki (walka_kolory wylaczony) moich ciosow nie widac -
--      wtedy co E.ust.wesprzyj sekund walki, od ostatniego znaku, ze walcze.
-- Nigdy: solo, poza faza walki (odwrot, leczenie, cisza po walce), gdy nie
-- ma juz kogo bic.
E.WESPRZYJ_ODSTEP_S = 2       -- nie czesciej (dwie drogi naraz, seria linii ucieczki)
E.WESPRZYJ_PILNE_MAX = 3      -- tyle "wesprzyj" na jedna ucieczke, potem prog zwykly
E.WESPRZYJ_MIN_S = 5          -- krotszy prog bilby w srodku zwyklej walki (10% przerw > 4,9 s)

local function toNajemnik()
  local M = rawget(wl, "najemnik")
  return (M and M.teraz and M.teraz()) and true or false
end

-- Licznik moich ciosow u malarza walki (modules/walka_kolory.lua liczy
-- pomalowane linie wg osi; "jaWrog" = ja bije wroga). nil, gdy malarza nie
-- ma. Czytany LENIWIE: walka_kolory laduje sie PO nas (modules/enabled.lua).
-- Sprawdzone na logach: wzorce malarza lapia 48 203 z 48 240 moich ciosow.
function E.licznikCiosow()
  local K = rawget(wl, "walkaKolory")
  local l = type(K) == "table" and K.licznik or nil
  local osie = type(l) == "table" and l.osie or nil
  if type(osie) ~= "table" then return nil end
  return tonumber(osie.jaWrog) or 0
end

-- Jestem w walce: cios, nowy cel albo odpowiedz gry na atak / wsparcie.
function E.zaangazowany()
  local b = E.stan.walka
  b.ostatniCios = teraz()
  b.celUciekl = nil
  b.wesprzyjPilne = 0
end

-- Czy od ostatniego spojrzenia przybylo moich ciosow. Wolane z kazdej linii
-- (E.liniaGry) i z pulsu.
-- KOLEJNOSC TRIGGEROW: nasz catch-all jest zalozony PRZED triggerem malarza,
-- wiec cios z linii L widzimy dopiero przy linii L+1. Dlatego E.celUciekl
-- najpierw wchlania zalegly przyrost - inaczej ostatni cios w uciekajacego
-- wygladalby na cios PO ucieczce i odwolywal wsparcie.
function E.odswiezCiosy()
  local b = E.stan.walka
  local n = E.licznikCiosow()
  if n == nil then return false end
  local bylo = b.ciosow
  b.ciosow = n
  if bylo == nil or n == bylo then return false end
  E.zaangazowany()
  return true
end

-- "X uciekl ci." (przez E.uciekl) albo "Twoj cel zniknal z pola widzenia."
-- Tylko notuje - decyzja zapada w pulsie, ktory budzimy za chwile: w tej samej
-- paczce linii najemnik bierze nowy cel ("Gorzom koncentruje sie na walce
-- z ..."), wiec do wysylki jest juz kogo wspierac.
function E.celUciekl()
  local S = E.stan
  if not S.aktywny then return false end
  -- linia z odpowiedzi na rozkaz: to cel NAJEMNIKA uciekl, nie moj
  if toNajemnik() then return false end
  local b = S.walka
  E.odswiezCiosy()                    -- cios sprzed ucieczki to jeszcze nie walka po niej
  if not b.celUciekl then
    b.celUciekl = teraz()
    b.wesprzyjPilne = 0
    E.licznik.ucieczekCelu = (E.licznik.ucieczekCelu or 0) + 1
    E.zdarzenie("moj cel uciekl")
  end
  E.pobudka(0.7)
  return true
end

-- Czy jest sens wspierac: walka trwa, najemnik stoi przy mnie, a w lokacji
-- jest jeszcze ktos do bicia. Bez GMCP (lista nil) - nie wiemy, wiec tak.
local function wsparcieMozliwe(lista)
  local S = E.stan
  if not S.aktywny or S.faza ~= "walka" then return false end
  if (E.ust.wesprzyj or 0) <= 0 then return false end
  if S.solo then return false end
  if lista ~= nil then
    if not E.najemnikZListy(lista) then return false end
    if #E.cele(lista) == 0 and #E.wrogowie(lista) == 0 then return false end
  end
  return true
end

function E.wesprzyj(powod)
  local b = E.stan.walka
  if (teraz() - (b.wesprzyjKiedy or 0)) < E.WESPRZYJ_ODSTEP_S then return false end
  b.wesprzyjKiedy = teraz()
  b.wesprzyj = (b.wesprzyj or 0) + 1
  E.licznik.wesprzyj = (E.licznik.wesprzyj or 0) + 1
  E.zdarzenie("wesprzyj: " .. tostring(powod))
  E.cicho(tostring(powod) .. " - " .. E.KOMENDA_WESPRZYJ)
  return E.wyslij(E.KOMENDA_WESPRZYJ)
end

-- Wolane z pulsu.
function E.pilnujWsparcia(lista)
  if not wsparcieMozliwe(lista) then return false end
  local b = E.stan.walka
  E.odswiezCiosy()
  -- 1. moj cel uciekl, a ja od tamtej chwili nie bije
  if b.celUciekl and (b.wesprzyjPilne or 0) < E.WESPRZYJ_PILNE_MAX then
    local n = (b.wesprzyjPilne or 0) + 1
    if E.wesprzyj("moj cel uciekl" .. (n > 1 and (" (" .. n .. ". raz)") or "")) then
      b.wesprzyjPilne = n
      return true
    end
    return false
  end
  -- 2. profilaktycznie: dlugo bez mojego ciosu
  local prog = math.max(E.WESPRZYJ_MIN_S, E.ust.wesprzyj)
  local bez = teraz() - (b.ostatniCios or b.od or teraz())
  if bez < prog then return false end
  if (teraz() - (b.wesprzyjKiedy or 0)) < prog then return false end
  if E.licznikCiosow() == nil then return E.wesprzyj("profilaktycznie") end
  return E.wesprzyj("nie bije od " .. bez .. " s")
end

-- "Wspierasz Gorzoma w walce z X." - poszlo. Po rozkazie /nw ta sama linia
-- ("Wspierasz Indre ...") jest o najemniku - te odsiewa bramka najemnika.
function E.wsparcieOk(kogo, zKim)
  local S = E.stan
  if not S.aktywny or toNajemnik() then return false end
  E.licznik.wesprzyjOk = (E.licznik.wesprzyjOk or 0) + 1
  S.walka.cel = txt.clean(zKim or "")
  S.walka.ostatniaLinia = teraz()
  E.zaangazowany()
  E.zdarzenie("wspieram " .. txt.clean(kogo or "") .. " w walce z " .. S.walka.cel)
  return true
end

-- "Juz walczysz z X." - wsparcie bylo niepotrzebne, ale to tez wiadomosc:
-- walcze z X (zegar bezczynnosci od nowa).
function E.juzWalcze(zKim)
  local S = E.stan
  if not S.aktywny or toNajemnik() then return false end
  if (teraz() - (S.walka.wesprzyjKiedy or 0)) <= E.WESPRZYJ_ODSTEP_S + 1 then
    E.licznik.wesprzyjJuz = (E.licznik.wesprzyjJuz or 0) + 1
  end
  S.walka.cel = txt.clean(zKim or "")
  E.zaangazowany()
  return true
end

-- ---------------------------------------------------------------------------
-- Leczenie najemnika
-- ---------------------------------------------------------------------------

-- Dwa niezalezne cooldowny (z logow):
--   skupienie - "W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw,
--               ochlon." -> czekaj na "Czujesz, ze mozesz ponownie oddac sie
--               naboznemu skupieniu przed modlitwa." (1838 razy)
--   modlitwa  - "Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy."
--               -> czekaj na "Czujesz, ze Graam zezwoli ci ponownie odwolac
--               sie do modlitwy leczenie ciezkich ran." (1753 razy)
--
-- UWAGA o lancy: gdy masz "mustaw swietlista lanca", gra rzuca lance SAMA
-- i zjada tym skupienie, ktore potrzebujemy na leczenie. Twoja recznie
-- uzywana odpowiedz na to ("mustaw czysc" - 158 razy w logach) jest TWOJA
-- lista, wiec modul jej NIE tyka; po prostu ponawia leczenie w kazdym pulsie,
-- dopoki oba cooldowny nie beda wolne.
E.LECZ_ODSTEP_S = 6

-- Ktory szereg zajmuje. team_rank z GMCP (paczka: 0 = poza druzyna, 10 =
-- trzeci szereg), a gdy go nie ma - to, co gra powiedziala o szeregach.
-- nil = NIE WIEM.
function E.szereg(lista)
  local ja = lista and E.jaZListy(lista)
  if ja and ja.szereg ~= nil and ja.szereg ~= 0 then
    return (ja.szereg == 10) and 3 or ja.szereg
  end
  return E.stan.walka.szereg
end

-- Czy stoje z tylu (2. lub 3. szereg). Gdy gra jeszcze nie powiedziala, w
-- ktorym jestem szeregu, zakladamy ZE Z TYLU: modul wysyla zaslone na starcie
-- kazdej walki, a gorzej nie leczyc wcale niz raz rzucic z przodu.
function E.zTylu(lista)
  local sz = E.szereg(lista)
  if sz == nil then return not E.stan.przodZBrakuMany end
  return sz >= 2
end

-- Czy wolno nam czarowac. "lazik exp magia wyl" = NIC (decyzja gracza
-- 02.10.2026): ani lancy z listy gry, ani leczenia - najemnika ani siebie.
function E.magiaWolno() return E.ust.magia ~= "wyl" end

-- Bezpiecznik: E.lecz zaklada, ze rzucenie zajelo skupienie, i czeka na
-- "Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu...". Gdy gra
-- rzucenie ODBILA ("W tej chwili wykonujesz inna czynnosc" - np. w trakcie
-- wycinania), tej linii nie bedzie nigdy, a leczenie staneloby na dobre.
E.SKUPIENIE_MAKS_S = 30
function E.bezpiecznikSkupienia()
  local S = E.stan
  if not S.skupienie and (teraz() - (S.ostatnieLeczenie or 0)) > E.SKUPIENIE_MAKS_S then
    S.skupienie = true
    E.zdarzenie("skupienie odblokowane bezpiecznikiem (" .. E.SKUPIENIE_MAKS_S .. " s bez odpowiedzi)")
  end
end

function E.lecz(alias, kogo)
  local S = E.stan
  if not E.magiaWolno() then return false end
  E.bezpiecznikSkupienia()
  if not S.skupienie or not S.modlitwa then return false end
  if (teraz() - S.ostatnieLeczenie) < E.LECZ_ODSTEP_S then return false end
  S.ostatnieLeczenie = teraz()
  S.skupienie = false       -- rzucanie zajmuje skupienie; gra powie, kiedy wolne
  S.walka.leczen = S.walka.leczen + 1
  E.licznik.leczen = E.licznik.leczen + 1
  S.ostatniPacjent = kogo
  E.zdarzenie("lecze " .. (kogo or "?"))
  return E.rozwin(alias)
end

function E.mozeLeczyc(lista)
  if E.ust.lecz <= 0 then return false end
  if not E.magiaWolno() then return false end   -- magia wyl: nie leczymy wcale
  -- Stoimy z przodu, bo NIE MAMY MANY na leczenie (E.pilnujMany) - nie ma po
  -- co probowac, a z pierwszego szeregu czary i tak czesto nie wchodza.
  if E.stan.przodZBrakuMany then return false end
  local najm = E.najemnikZListy(lista)
  if not najm or najm.hp == nil then return false end
  if najm.hp > E.ust.lecz then return false end
  -- Pierwszy szereg: czary "czesto wtedy nie wchodza" (uzytkownik 27.09.2026).
  -- Nie leczymy stamtad - najpierw chowamy sie za najemnika, chyba ze to my
  -- swiadomie stoimy z przodu, bo nie mamy many (E.przodZBraukuMany).
  if E.ust.zTylu and not E.zTylu(lista) then
    if E.stan.przodZBrakuMany then return false end
    if E.ust.tryb == "zaslona" and not timery["zaslona"] then
      E.zdarzenie("leczenie potrzebne, a stoje z przodu - najpierw za najemnika")
      E.zaslon()
    end
    return false
  end
  return E.lecz(E.ALIAS_LECZ_NAJM, "najemnika (" .. najm.hp .. "/13)")
end

-- Odpowiedz gry na leczenie. "kilka ran" = trafione; "jedna z ran" = byla
-- tylko jedna rana, czyli rzucone o kreske za wczesnie (w logach 59 razy na
-- 305 leczen Gorzoma); "nie niosac zadnej poprawy" = cel byl zdrowy.
-- Nie stroimy progu automatycznie - pokazujemy licznik w "wl exp", zebys mogl
-- go poprawic swiadomie (lazik exp lecz [n]).
-- Po kazdej zmianie cooldownow i wyniku leczenia: kolejne rzucenie w fazach,
-- w ktorych leczymy poza walka (odwrot i doleczanie solo).
local function leczDalej()
  local f = E.stan.faza
  if f == "leczenie" then E.zaplanuj("lecz", 0.5, function() E.leczSie() end)
  elseif f == "dolecz" then E.zaplanuj("dolecz", 0.5, function() E.doleczKrok() end) end
end

function E.leczenieWynik(jakosc)
  if jakosc == "kilka" then
    E.licznik.leczTrafione = (E.licznik.leczTrafione or 0) + 1
  else
    E.licznik.leczZaWczesnie = (E.licznik.leczZaWczesnie or 0) + 1
    E.zdarzenie("leczenie za wczesnie (" .. tostring(jakosc) .. ")")
  end
  leczDalej()
  return true
end

function E.skupienieWolne(wolne)
  E.stan.skupienie = wolne and true or false
  if wolne then leczDalej() end
  return true
end

function E.modlitwaWolna(wolna)
  E.stan.modlitwa = wolna and true or false
  if wolna then leczDalej() end
  return true
end

-- ---------------------------------------------------------------------------
-- Lista czarow automatycznych ("mustaw")
-- ---------------------------------------------------------------------------
-- Gra rzuca sama czary z wlasnej listy. Kontrakt odczytany z logow 28-29.09:
--   "mustaw czysc"          -> "Czyscisz liste czarow do automatycznego rzucania."
--   "mustaw <czar>"         -> "Aktualna liste czarow do automatycznego rzucania:"
--                              " -- <czar>"            (cala lista, po jednym w wierszu)
--   "mustaw <czar>" gdy jest -> "Juz masz taki czar na liscie."
-- Po co nam to: lanca na tej liscie szla 988 razy przy 88 leczeniach, trzymala
-- mane na 2-3/11 i zajmowala WSPOLNY cooldown modlitw - to przez nia 48 ze 136
-- prob leczenia najemnika odbilo sie o "ochlon". Gracz zdejmowal ja i wracal
-- recznie 115 razy w trzech sesjach; tu robi to modul.
E.MAGIA_ODSTEP_S = 10     -- nie ruszamy listy czesciej niz co tyle sekund

local function czaryZUstawien()
  local lista = {}
  for czar in tostring(E.ust.magiaCzary or ""):gmatch("[^;]+") do
    czar = txt.trim(czar)
    if czar ~= "" then lista[#lista + 1] = czar end
  end
  return lista
end

-- Gra wypisala liste - zapamietujemy ja, zeby "czysc" bylo odwracalne.
-- Stan "naglowek" jest po to, ze catch-all (E.liniaGry) dostaje TE SAMA linie
-- co ten trigger, tylko chwile pozniej. Bez niego zamykalby wypis natychmiast,
-- na wlasnym naglowku, i lista zawsze wychodzilaby pusta.
function E.magiaListaStart()
  E.stan.magiaZbieram = "naglowek"
  E.stan.magiaNowa = {}
  return true
end

function E.magiaListaWpis(czar)
  local S = E.stan
  if not S.magiaZbieram then return false end
  czar = txt.trim(czar or "")
  if czar == "" then return false end
  S.magiaNowa[#S.magiaNowa + 1] = czar
  return true
end

-- Koniec wypisu (pusta linia albo nastepna komenda): utrwalamy.
function E.magiaListaKoniec()
  local S = E.stan
  if not S.magiaZbieram then return false end
  S.magiaZbieram = false
  local nowa = S.magiaNowa or {}
  S.magiaNowa = nil
  if #nowa == 0 then return false end
  S.magiaStan = "wl"
  local tekst = table.concat(nowa, "; ")
  if tekst ~= tostring(E.ust.magiaCzary or "") then E.ustaw("magiaCzary", tekst) end
  return true
end

function E.magiaWyczyszczona()
  E.stan.magiaStan = "wyl"
  E.stan.magiaZbieram = false
  return true
end

-- Czego chcemy w tej chwili: "wl" (lista pelna) albo "wyl" (pusta).
-- nil = modul nie ma zdania (E.ust.magia == "nie").
function E.magiaChciana(lista)
  local m = E.ust.magia
  if m == "wl" or m == "wyl" then return m end
  if m ~= "auto" then return nil end
  local mana = L.stan.witalne.mana
  if mana == nil then return nil end
  -- Dwa powody, zeby zdjac lance: malo many ORAZ ranny najemnik. Ten drugi
  -- jest wazniejszy - konkurencja idzie o cooldown modlitwy, nie o mane.
  local najm = lista and E.najemnikZListy(lista) or nil
  local rannyNajemnik = (najm ~= nil and najm.hp ~= nil and E.ust.lecz > 0 and najm.hp <= E.ust.lecz)
  if rannyNajemnik then return "wyl" end
  if E.ust.magiaOd > 0 and mana <= E.ust.magiaOd then return "wyl" end
  if mana >= E.ust.magiaDo then return "wl" end
  return nil                      -- miedzy progami: zostaw, jak jest (histereza)
end

function E.magiaZastosuj(chce)
  local S = E.stan
  if chce ~= "wl" and chce ~= "wyl" then return false end
  if S.magiaStan == chce then return false end
  if (teraz() - (S.magiaWyslano or 0)) < E.MAGIA_ODSTEP_S then return false end
  S.magiaWyslano = teraz()
  if chce == "wyl" then
    E.wyslij("mustaw czysc")
    S.magiaStan = "wyl"           -- potwierdzi to odpowiedz gry
    return true
  end
  local czary = czaryZUstawien()
  if #czary == 0 then return false end
  for _, czar in ipairs(czary) do E.wyslij("mustaw " .. czar) end
  S.magiaStan = "wl"
  return true
end

-- Wolane z pulsu i przy wejsciu do lokacji.
function E.pilnujMagii(lista)
  if E.ust.magia == "nie" then return false end
  local chce = E.magiaChciana(lista)
  if chce == nil then return false end
  return E.magiaZastosuj(chce)
end

-- ---------------------------------------------------------------------------
-- Mana: pierwszy szereg ZAMIAST leczenia
-- ---------------------------------------------------------------------------
-- Uzytkownik (27.09.2026): "czasami wybieram wejscie przed niego, jak mam malo
-- many". Sens jest taki: nie mam czym leczyc, wiec zamiast patrzec, jak
-- najemnik obrywa, zbieram ciosy na siebie. Z pierwszego szeregu i tak nie
-- czarujemy, wiec nic nie tracimy. W logach: "przejdz do przodu" + "narozkaz
-- przejdz do tylu" 88 / 90 razy, prawie zawsze jedno po drugim.
E.PRZOD_ODSTEP_S = 8      -- "Musisz sie skupic po ostatniej zmianie szeregow!" (65x)
E.MANA_PO_ZDJECIU_S = 30  -- po "mustaw czysc" tyle czekamy, zanim uznamy, ze nie pomoglo
E.CZEKANIE_WAZNE_S  = 60  -- po tylu sekundach wizyta w lokacji liczy sie jako nowa
E.ZASADZKA_S        = 5   -- po zapowiedzi zasadzki tyle czekamy na moba

function E.doPrzodu()
  local S = E.stan
  if (teraz() - (S.przodWyslany or 0)) < E.PRZOD_ODSTEP_S then return false end
  S.przodWyslany = teraz()
  S.przodZBrakuMany = true
  S.walka.zaslonieta = false
  S.walka.szereg = 1
  E.licznik.przodow = (E.licznik.przodow or 0) + 1
  E.wyslij(E.KOMENDA_PRZODU)
  E.wyslij(E.KOMENDA_NAJM_TYL)
  return true
end

-- Wraca do tego, co modul robi normalnie: za najemnika i czarowanie.
function E.zTylowZnowu()
  local S = E.stan
  S.przodZBrakuMany = false
  if E.ust.tryb ~= "zaslona" then return false end
  return E.zaslon()
end

-- Decyzja o szeregach wg many. Wolane z pulsu.
function E.pilnujMany(lista)
  local S = E.stan
  -- Magia wyl: many na leczenie nie ma po co pilnowac. Gdybysmy stali z przodu
  -- z czasow, gdy magia byla wlaczona - wracamy za najemnika.
  if not E.magiaWolno() then
    if S.przodZBrakuMany and (teraz() - (S.przodWyslany or 0)) >= E.PRZOD_ODSTEP_S then
      S.przodWyslany = teraz()
      E.zTylowZnowu()
      return true
    end
    return false
  end
  if E.ust.manaPrzod <= 0 then return false end
  if E.ust.tryb ~= "zaslona" then return false end
  local mana = L.stan.witalne.mana
  if mana == nil then return false end
  local najm = E.najemnikZListy(lista)
  if not najm then return false end
  local potrzebujeLeczenia = (najm.hp ~= nil and E.ust.lecz > 0 and najm.hp <= E.ust.lecz)
  if not S.przodZBrakuMany then
    -- mam malo many, a najemnik potrzebuje leczenia, ktorego nie mam czym dac
    if mana <= E.ust.manaPrzod and potrzebujeLeczenia then
      -- TANSZE WYJSCIE NAJPIERW (29.09.2026): gdy mana idzie na automatycznie
      -- rzucana lance, to nie brak many jest problemem, tylko lanca. Zdjecie
      -- jej oddaje i mane, i cooldown modlitwy - czyli naprawia leczenie
      -- zamiast z niego rezygnowac. Pierwszy szereg jest wtedy OSTATECZNOSCIA:
      -- idziemy przed najemnika dopiero, gdy zdjecie czarow nic nie dalo przez
      -- E.MANA_PO_ZDJECIU_S. Bez tej drugiej galezi puls zdejmowalby czary
      -- i w tej samej chwili i tak wypychal nas do przodu.
      if E.ust.magia ~= "nie" then
        if S.magiaStan ~= "wyl" then
          if E.magiaZastosuj("wyl") then
            E.info(W.kb("uwaga") .. "mana " .. mana .. "/11<reset> - zdejmuje czary z listy"
                   .. " ('mustaw czysc'), zeby bylo czym leczyc "
                   .. (najm.desc ~= "" and najm.desc or "najemnika"))
            return true
          end
        elseif (teraz() - (S.magiaWyslano or 0)) < E.MANA_PO_ZDJECIU_S then
          return false            -- czary zdjete chwile temu, dajmy manie wrocic
        end
      end
      if E.doPrzodu() then
        E.info(W.kb("uwaga") .. "mana " .. mana .. "/11<reset> - nie mam czym leczyc, ide przed "
               .. (najm.desc ~= "" and najm.desc or "najemnika") .. " i zbieram ciosy na siebie")
        return true
      end
    end
    return false
  end
  -- WRACAMY ZA NIEGO. Do 28.09 warunkiem bylo wylacznie "mana >= manaTyl"
  -- (5/11) - prog, ktorego ta postac nie osiaga, dopoki lanca siedzi na
  -- liscie automatycznej. W trzech logach "ide przed Gorzoma" padlo dwa razy,
  -- a "wracam za najemnika" ANI RAZU: modul zostawal w pierwszym szeregu na
  -- stale, czyli tankowal bez leczenia. Powodem powrotu jest teraz kazdy
  -- z trzech: mana wrocila, najemnik jest juz zdrowy (nie ma kogo leczyc,
  -- wiec nie ma po co stac z przodu) albo przod zostal wylaczony.
  local powod = nil
  if mana >= E.ust.manaTyl then powod = "mana " .. mana .. "/11"
  elseif not potrzebujeLeczenia then
    powod = "najemnik zdrowy (" .. (najm.hp and (najm.hp .. "/13") or "?") .. ")"
  elseif E.ust.manaPrzod <= 0 then powod = "pierwszy szereg wylaczony"
  end
  if powod then
    if (teraz() - (S.przodWyslany or 0)) < E.PRZOD_ODSTEP_S then return false end
    S.przodWyslany = teraz()
    E.info(W.kb("dobrze") .. powod .. "<reset> - wracam za najemnika i znow lecze")
    E.zTylowZnowu()
    return true
  end
  return false
end

-- ---------------------------------------------------------------------------
-- Odwrot: wyjdz z walki, wylecz sie, wroc
-- ---------------------------------------------------------------------------
-- Uzytkownik (27.09.2026): "musimy miec jakas forme ucieczki na wyleczenie
-- i potem kontynuowanie expienia".
--
-- Dlaczego nie wystarczy STOP. Log 2026-09-26#07-49-22 (fiz. 11630): moduł
-- napisal "(lazik) STOP - malo zdrowia (5/13)" i przez nastepne 25 linii
-- siedem hobgoblinow bilo dalej. Potem gracz uciekal cztery razy, bo kazda
-- kolejna lokacja tez byla pelna hobgoblinow, i dopiero w piatej ("Przy
-- zwodzonym moscie") rzucil /mlek.
--
-- Co modul ma nad graczem: pamieta, ktore lokacje SAM wyczyscil i kiedy
-- (E.lokacje[id].kiedy), wiec potrafi uciekac tam, gdzie wlasnie bylo pusto,
-- zamiast na oslep.
--
-- MECHANIKA UCIECZKI z logow (45 plikow):
--   ruch kierunkiem w walce = proba ucieczki. Kazdy mob probuje zablokowac:
--     "Omijasz bezskuteczny blok X."            47   minelismy tego
--     "X blokuje ci droge ucieczki na Y."        7   ZOSTAJEMY, trzeba inaczej
--     "Uciekles A, B i C."                     219   wyszlismy
--   Najemnik idzie za nami: "Za toba przybywa Gorzom" w 193 z 219 ucieczek.
--   W RUCHU NIE DA SIE CZAROWAC: "Nie mozesz opanowac otaczajacej cie energii
--   i ruchu jednoczesnie" + "Skupienie niezbedne od tej modlitwy umyka ci"
--   po 46 razy. Dlatego faza "leczenie" nie wysyla ani jednego ruchu.

E.ODWROT_PONOW_S     = 1.5   -- po zablokowanej ucieczce: nastepne wyjscie
E.ODWROT_ROZEJRZYJ_S = 1.2   -- po wejsciu do lokacji: chwila na gmcp.Objects
E.LECZ_PULS_S        = 5.0   -- co tyle sprawdzamy, czy jestesmy juz zdrowi
E.ODWROT_POWTORKA_S  = 120   -- drugi odwrot z tej samej lokacji w tym czasie = stop

-- Kierunki do ucieczki, w kolejnosci: (1) skad przyszlismy - te lokacje
-- wyczyscilismy minute temu; (2) wyjscia do lokacji, ktore SAMI wyczyscilismy
-- (najswiezsze pierwsze); (3) cokolwiek, byle wyjsc.
function E.kierunkiOdwrotu()
  local S = E.stan
  local tu = L.stan.tutaj.id
  local m = L.mapa[tu]
  local out, widziane = {}, {}
  local uzyte = (S.odwrot and S.odwrot.uzyte) or {}
  local byli = (S.odwrot and S.odwrot.odwiedzone) or {}
  -- "uzyte" trzymamy per LOKACJA (id/kierunek): to, ze w poprzedniej lokacji
  -- probowalismy juz polnocy, nie znaczy, ze tu tez nie warto.
  local function dodaj(k)
    if not k or k == "" or widziane[k] or uzyte[tu .. "/" .. k] then return end
    if m and (m.zablokowane[k] or m.drzwi[k]) then return end
    -- NIE wracamy tam, skad uciekamy, ani tam, gdzie w tym odwrocie juz
    -- bylismy (inaczej drugi krok zawrocilby nas w sama walke)
    if m and m.krawedzie[k] and byli[m.krawedzie[k]] then return end
    widziane[k] = true
    out[#out + 1] = k
  end
  -- PIERWSZY krok: droga, ktora przyszlismy - te lokacje sprzatnelismy chwile
  -- temu. Dalsze kroki juz nie, bo cofalyby nas w strone walki.
  if S.odwrot and S.odwrot.kroki == 0 then
    dodaj(L.stan.ostatniKierunek and L.ODWROTNE[L.stan.ostatniKierunek] or nil)
  end
  if m then
    local kandydaci = {}
    for k, cel in pairs(m.krawedzie) do
      local w = E.lokacje[cel]
      if w and (tonumber(w.kiedy) or 0) > 0 then
        kandydaci[#kandydaci + 1] = { k = k, kiedy = tonumber(w.kiedy) or 0 }
      end
    end
    table.sort(kandydaci, function(a, b) return a.kiedy > b.kiedy end)
    for _, x in ipairs(kandydaci) do dodaj(x.k) end
  end
  for _, k in ipairs(L.kierunkiTutaj()) do dodaj(k) end
  return out
end

-- Czy najemnikowi grozi smierc. Dwie reguly:
--   1. spadl do E.ust.hpOdwrotNajm - uciekamy, koniec dyskusji;
--   2. jest nisko (prog + 3) i NIE MA MANY, wiec leczenie nie pomoze - tez.
-- Zwraca true, gdy odwrot poszedl.
function E.odwrotDlaNajemnika(lista)
  local S = E.stan
  if not E.ust.odwrot or E.ust.hpOdwrotNajm <= 0 then return false end
  local najm = E.najemnikZListy(lista)
  if not najm or najm.hp == nil then return false end
  local mana = L.stan.witalne.mana
  -- Magia wyl to tez "nie mam czym leczyc" - wyzszy prog, jak bez many.
  local bezMagii = not E.magiaWolno()
  local bezMany = bezMagii or (mana ~= nil and mana <= 0)
  local prog = bezMany and math.min(13, E.ust.hpOdwrotNajm + E.ust.hpOdwrotNajmBezMany) or E.ust.hpOdwrotNajm
  if najm.hp > prog then return false end
  local kto = (najm.desc ~= "" and najm.desc) or "najemnik"
  return E.odwrot(kto .. " ma " .. najm.hp .. "/13"
                  .. (bezMagii and ", a magia wyl - nie lecze"
                      or (bezMany and (", a mana " .. tostring(mana) .. "/11 - nie mam czym leczyc") or "")))
end

-- Najemnik zginal. Dalsza walka w tej lokacji to walka samemu - stop
-- natychmiast, z ramka, ktorej nie da sie przegapic.
function E.najemnikZginal(imie, zabojca)
  local S = E.stan
  if not S.aktywny then return false end
  E.skasujWszystko()
  E.licznik.zgonowNajemnika = (E.licznik.zgonowNajemnika or 0) + 1
  return E.stopAlarm("ZGINAL " .. tostring(imie or "najemnik")
                     .. (zabojca and zabojca ~= "" and (" - zabil go " .. zabojca) or ""),
                     { "dalej bilbym sie sam - staje TUTAJ, nie ruszam sie",
                       "zabierz cialo, wskrzes albo wezwij nowego; potem 'lazik exp start'" })
end

function E.odwrot(powod)
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza == "odwrot" or S.faza == "leczenie" or S.faza == "powrot" then return true end
  local zId = L.stan.tutaj.id
  if S.ostatniOdwrotId == zId and (teraz() - (S.ostatniOdwrotCzas or 0)) < E.ODWROT_POWTORKA_S then
    return E.stopAlarm("drugi odwrot z tej samej lokacji w niecale " .. E.ODWROT_POWTORKA_S .. " s",
                       { "to expowisko jest na nas za mocne - zmien miejsce",
                         "albo podnies progi: lazik exp odwrot [prog] [do]" })
  end
  E.skasujWszystko()
  -- Uciekamy: oprawianie cial tutaj traci sens (i odbijaloby nasz ruch).
  local Lw = rawget(wl, "lowiectwo")
  if type(Lw) == "table" and type(Lw.stop) == "function" then pcall(Lw.stop, "odwrot") end
  S.odwrot = { zId = zId, kroki = 0, uzyte = {}, odwiedzone = { [zId] = true },
               od = teraz(), powod = tostring(powod or "") }
  S.ostatniOdwrotId, S.ostatniOdwrotCzas = zId, teraz()
  E.licznik.odwrotow = (E.licznik.odwrotow or 0) + 1
  faza("odwrot")
  E.alarm("EXP ODWROT", { tostring(powod or ""), "wychodze z walki, lecze sie i wracam tu" })
  return E.krokOdwrotu()
end

function E.krokOdwrotu()
  local S = E.stan
  if S.faza ~= "odwrot" then return false end
  local o = S.odwrot
  if not o then return false end
  if o.kroki >= E.ust.odwrotKrokow then
    -- limit krokow: jesli tu nikt na nas nie leci, leczmy sie tutaj - to
    -- i tak lepsze niz stanie w miejscu z pelna lokacja mobow za plecami
    local lista = E.obiekty()
    if lista == nil or #E.wrogowie(lista) == 0 then
      E.cicho("odwrot: " .. o.kroki .. " lokacje, ale tu nikt mnie nie bije - lecze sie tutaj")
      return E.zacznijLeczenie()
    end
    return E.stopAlarm("odwrot: " .. o.kroki .. " lokacje i wszedzie ktos mnie bije",
                       { "sprawdz, gdzie jestes ('lazik'), dolecz sie i 'lazik exp start'" })
  end
  local kierunki = E.kierunkiOdwrotu()
  local k = kierunki[1]
  if not k then
    return E.stopAlarm("odwrot: nie mam czym wyjsc z tej lokacji",
                       { "wszystkie wyjscia zablokowane albo nieznane" })
  end
  o.uzyte[L.stan.tutaj.id .. "/" .. k] = true
  o.kroki = o.kroki + 1
  local m = L.mapa[L.stan.tutaj.id]
  E.zdarzenie("odwrot " .. k .. " (krok " .. o.kroki .. "/" .. E.ust.odwrotKrokow .. ")")
  L.idz(k, false, m and m.krawedzie[k] or nil)
  return true
end

-- Gra odmowila ruchu (L.tryb.ruchOdrzucony). W odwrocie: inne wyjscie.
function E.ruchOdrzucony(powod, kierunek)
  local S = E.stan
  if not S.aktywny or S.faza ~= "odwrot" then return false end
  powod = tostring(powod or "")
  if kierunek and S.odwrot then S.odwrot.uzyte[L.stan.tutaj.id .. "/" .. kierunek] = true end
  -- "X blokuje ci droge ucieczki na Y" znaczy TERAZ, nie na cala sesje -
  -- lazik zapisal to w chwilowych, wiec zdejmujemy, zeby nie okaleczyc mapy.
  if kierunek and powod:find("blokuje ci droge ucieczki", 1, true) then
    local m = L.mapa[L.stan.tutaj.id]
    if m then m.chwilowe[kierunek] = nil end
  end
  E.zdarzenie("odwrot: " .. tostring(kierunek) .. " nie wyszlo (" .. powod:sub(1, 40) .. ")")
  E.zaplanuj("odwrot", E.ODWROT_PONOW_S, function()
    if E.stan.faza == "odwrot" then E.krokOdwrotu() end
  end)
  return true
end

-- Dotarlismy do lokacji (L.tryb.przybycie). W odwrocie i w leczeniu to MY
-- decydujemy, co znaczy przybycie - zwykla sciezka lazika odbilaby te lokacje
-- przez juzTu (uciekamy wlasnie tam, gdzie sami sprzatalismy).
function E.przybycie(id, m)
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza == "odwrot" then
    if S.odwrot and id then S.odwrot.odwiedzone[id] = true end
    E.zaplanuj("odwrot", E.ODWROT_ROZEJRZYJ_S, function() E.poKrokuOdwrotu() end)
    return true
  end
  if S.faza == "leczenie" then return true end
  return false
end

function E.poKrokuOdwrotu()
  local S = E.stan
  if S.faza ~= "odwrot" then return false end
  local lista = E.obiekty()
  if lista ~= nil then
    local wrogowie = E.wrogowie(lista)
    if #wrogowie > 0 then
      E.zdarzenie("odwrot: tu tez mnie bija (" .. #wrogowie .. ") - dalej")
      return E.krokOdwrotu()
    end
  end
  return E.zacznijLeczenie()
end

function E.zacznijLeczenie()
  local S = E.stan
  E.skasuj("odwrot")
  faza("leczenie")
  S.leczenieOd = teraz()
  local hp = L.stan.witalne.hp
  local magia = E.magiaWolno()
  -- Bez odwrotu (S.odwrot == nil) leczymy sie tam, gdzie stoimy - zostalismy
  -- poobijani, ale nikt nas juz nie bije (E.witalne poza walka).
  local potem = S.odwrot and "potem wracam" or "potem ide dalej"
  E.info(W.kb("dobrze") .. (S.odwrot and "cicho tutaj" or "nikt mnie nie bije") .. "<reset> - "
         .. (magia and "lecze sie" or "odpoczywam (magia wyl - nie rzucam)") .. " do " .. E.ust.hpWrot .. "/13"
         .. (hp and ("  (teraz " .. hp .. "/13)") or "") .. ", " .. potem)
  E.zaplanuj("lecz", 0.5, function() E.leczSie() end)
  E.zaplanuj("leczPuls", E.LECZ_PULS_S, function() E.leczPuls() end)
  -- bez magii kondycja wraca sama, wolniej - dajemy jej dwa razy wiecej czasu
  local maks = magia and E.ust.leczMaks or (2 * E.ust.leczMaks)
  E.zaplanuj("leczMaks", maks, function()
    if E.stan.faza == "leczenie" then
      E.stopAlarm((magia and "lecze sie juz " or "odpoczywam juz ") .. maks .. " s i nie ma poprawy",
                  { "kondycja " .. tostring(L.stan.witalne.hp) .. "/13, mana "
                    .. tostring(L.stan.witalne.mana) .. "/11 - sprawdz, co sie dzieje" })
    end
  end)
  return true
end

function E.leczPuls()
  if E.stan.faza ~= "leczenie" then return false end
  E.zaplanuj("leczPuls", E.LECZ_PULS_S, function() E.leczPuls() end)
  return E.leczSie()
end

-- Jedno rzucenie na obieg; kolejne odpalaja cooldowny z gry albo leczPuls.
-- W tej fazie NIE WYSYLAMY RUCHU - w ruchu czary nie wchodza.
function E.leczSie()
  local S = E.stan
  if S.faza ~= "leczenie" then return false end
  local lista = E.obiekty()
  if lista ~= nil and #E.wrogowie(lista) > 0 then
    E.skasuj("lecz"); E.skasuj("leczPuls"); E.skasuj("leczMaks")
    if not S.odwrot then
      -- leczenie na miejscu (bez ucieczki), a tu ktos przyszedl: E.wLokacji
      -- zdecyduje, czy bic (atakowany idzie do walki mimo progu zdrowia),
      -- a gdy kondycja spadnie do progu - E.witalne zarzadzi odwrot
      E.zdarzenie("w trakcie leczenia ktos zaatakowal - walcze")
      faza("rozpoznanie")
      return E.wLokacji()
    end
    E.zdarzenie("w trakcie leczenia ktos zaatakowal - uciekam dalej")
    faza("odwrot")
    return E.krokOdwrotu()
  end
  local hp = L.stan.witalne.hp
  local najm = lista and E.najemnikZListy(lista) or nil
  local cel = E.ust.hpWrot
  local brakMnie = (hp ~= nil) and (cel - hp) or -1
  local brakNajm = (najm and najm.hp ~= nil) and (cel - najm.hp) or -1
  if brakMnie <= 0 and brakNajm <= 0 then return E.koniecLeczenia() end
  -- Magia wyl: nie rzucamy nic - czekamy, az kondycja wroci sama (E.leczPuls
  -- sprawdza co E.LECZ_PULS_S, E.witalne przy kazdej zmianie).
  if not E.magiaWolno() then return false end
  local mana = L.stan.witalne.mana
  if mana ~= nil and mana <= 0 then
    return E.stopAlarm("mana na zero, a kondycja " .. tostring(hp) .. "/13",
                       { "odpocznij albo napij sie czegos i 'lazik exp start'" })
  end
  E.bezpiecznikSkupienia()
  if not S.skupienie or not S.modlitwa then return false end
  if brakMnie >= brakNajm then
    return E.lecz(E.ALIAS_LECZ_MNIE, "siebie (" .. tostring(hp) .. "/13)")
  end
  return E.lecz(E.ALIAS_LECZ_NAJM, "najemnika (" .. najm.hp .. "/13)")
end

function E.koniecLeczenia()
  local S = E.stan
  E.skasuj("lecz"); E.skasuj("leczPuls"); E.skasuj("leczMaks")
  local o = S.odwrot
  S.odwrot = nil
  local hp = L.stan.witalne.hp
  local ile = math.floor((teraz() - (S.leczenieOd or teraz())))
  E.info(W.kb("dobrze") .. "wyleczony<reset> (" .. tostring(hp) .. "/13, " .. ile .. " s)")
  if not o or not o.zId or o.zId == "" or o.zId == L.stan.tutaj.id then
    faza("spoczynek")
    return L.dalej("wyleczony - ide dalej")
  end
  faza("powrot")
  local krokow = L.zaprowadz(o.zId)
  if not krokow then
    faza("spoczynek")
    return L.dalej("wyleczony, ale nie znam drogi z powrotem - ide dalej")
  end
  E.licznik.powrotow = (E.licznik.powrotow or 0) + 1
  E.cicho("wracam " .. krokow .. " krok" .. (krokow == 1 and "" or "i") .. " tam, skad uciekalem")
  return true
end

-- Dotarlismy trasa zlecona przez L.zaprowadz (L.tryb.doszlo).
function E.doszlo(cel)
  local S = E.stan
  if not S.aktywny or S.faza ~= "powrot" then return false end
  E.zdarzenie("wrocilem: " .. tostring(cel):sub(1, 12))
  return E.wLokacji()
end

-- ---------------------------------------------------------------------------
-- SOLO: doleczanie po walce (decyzja gracza 02.10.2026)
-- ---------------------------------------------------------------------------
-- "W walce nic nie rzuca (z pierwszej linii czary czesto nie wchodza),
-- dolecza dopiero w spokoju, przed pojsciem dalej." Prog ten sam, co przy
-- najemniku: dwie kreski w dol (E.ust.lecz, 11/13) to sygnal do leczenia.
-- Tak gracz robil recznie 2.10.2026 - i wtedy lazik ruszyl w srodku jego
-- modlitwy. Doleczanie jest wiec PRZED ruchem, a bramka czynnosci lazika
-- pilnuje, zeby ruch nie przerwal ostatniego rzucenia.
E.DOLECZ_MAKS_S = 90      -- dluzej nie doleczamy - idziemy dalej (gorzej sie stalo? odwrot)
E.DOLECZ_PULS_S = 3

function E.potrzebaDoleczenia()
  if not E.magiaWolno() then return false end
  if E.ust.lecz <= 0 then return false end
  local hp = L.stan.witalne.hp
  return hp ~= nil and hp <= E.ust.lecz
end

function E.dolecz(opis)
  local S = E.stan
  E.skasujWszystko()
  faza("dolecz")
  S.doleczOd = teraz()
  E.licznik.doleczen = (E.licznik.doleczen or 0) + 1
  E.cicho((opis and (opis .. "; ") or "") .. "solo, kondycja " .. tostring(L.stan.witalne.hp)
          .. "/13 - doleczam sie przed dalsza droga")
  E.zaplanuj("dolecz", 0.5, function() E.doleczKrok() end)
  return true
end

function E.doleczKrok()
  local S = E.stan
  if not S.aktywny or S.faza ~= "dolecz" then return false end
  E.zaplanuj("dolecz", E.DOLECZ_PULS_S, function() E.doleczKrok() end)
  -- ktos przyszedl: najpierw walka
  if E.coTuDoRoboty() then return E.wLokacji() end
  if not E.potrzebaDoleczenia() then
    return E.poDoleczeniu("doleczony (" .. tostring(L.stan.witalne.hp) .. "/13) - ide dalej")
  end
  local mana = L.stan.witalne.mana
  if mana ~= nil and mana <= 0 then return E.poDoleczeniu("brak many na doleczenie - ide dalej") end
  if teraz() - (S.doleczOd or teraz()) > E.DOLECZ_MAKS_S then
    return E.poDoleczeniu("doleczam sie juz " .. E.DOLECZ_MAKS_S .. " s - ide dalej")
  end
  -- Wycinanie w toku: rzucenie odbiloby sie o "W tej chwili wykonujesz inna
  -- czynnosc". Czekamy na NAPRAWDE trwajace ciecie - nie na oprawianie odlozone
  -- do konca walki (to czeka z kolei na nas - inaczej zakleszczenie).
  local Lw = rawget(wl, "lowiectwo")
  if type(Lw) == "table" and type(Lw.zajete) == "function" then
    local ok, _, tnie = pcall(Lw.zajete)
    if ok and tnie then return false end
  end
  E.lecz(E.ALIAS_LECZ_MNIE, "siebie po walce (" .. tostring(L.stan.witalne.hp) .. "/13)")
  return true
end

function E.poDoleczeniu(powod)
  local S = E.stan
  if S.faza ~= "dolecz" then return false end
  E.skasuj("dolecz")
  S.doleczOd = nil
  faza("spoczynek")
  return L.dalej(powod)
end

-- "Wpadasz w panike!" - gra JUZ nas wyrzuca z lokacji, w losowa strone.
-- Nie uciekamy drugi raz; uprzedzamy lazika, ze zmiana lokacji jest
-- oczekiwana (inaczej wzialby ja za ruch reczny i stanal), i po przybyciu
-- leczymy sie tam, gdzie wyladujemy.
function E.panika()
  local S = E.stan
  if not S.aktywny then return false end
  if not E.ust.odwrot then return false end
  if S.faza == "leczenie" or S.faza == "powrot" then return true end
  E.skasujWszystko()
  S.odwrot = { zId = L.stan.tutaj.id, kroki = 0, uzyte = {},
               odwiedzone = { [L.stan.tutaj.id] = true }, od = teraz(), powod = "panika" }
  S.ostatniOdwrotId, S.ostatniOdwrotCzas = L.stan.tutaj.id, teraz()
  E.licznik.odwrotow = (E.licznik.odwrotow or 0) + 1
  faza("odwrot")
  E.alarm("EXP PANIKA", { "gra wyrzuca Cie z lokacji", "po wyladowaniu lecze sie i wracam" })
  L.oczekujRuchu("panika")
  return true
end

-- Witalne z lazika (L.tryb.witalne) - ZANIM lazik zareaguje na prog "hp".
-- Fazy, w ktorych stoimy w lokacji, ale nie walczymy (patrz PONOWNIE).
local POZA_WALKA = { czekam = true, ["po-walce"] = true, dolecz = true, pauza = true, odrodzenie = true }

function E.witalne(w)
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza == "odwrot" or S.faza == "leczenie" or S.faza == "powrot" then
    if S.faza == "leczenie" then E.zaplanuj("lecz", 0.5, function() E.leczSie() end) end
    return true
  end
  local hp = tonumber(w and w.hp)
  if S.faza == "dolecz" then E.zaplanuj("dolecz", 0.5, function() E.doleczKrok() end) end
  if hp == nil then return false end
  if not E.ust.odwrot or E.ust.hpOdwrot <= 0 then return false end
  if hp > E.ust.hpOdwrot then return false end
  local walczy = (S.faza == "walka" or S.faza == "atak" or S.faza == "rozpoznanie")
  if not walczy and POZA_WALKA[S.faza] then
    local lista = E.obiekty()
    if lista ~= nil and #E.wrogowie(lista) > 0 then
      walczy = true                     -- nie walczylismy, ale juz nas bija
    else
      -- Poobijani, a nikt nas nie bije (po ciezkiej walce, zwlaszcza SOLO):
      -- nie ma przed czym uciekac - leczymy sie tutaj. Dawniej lazik stawal
      -- tu na progu "malo zdrowia", choc wystarczylo sie wyleczyc.
      if S.faza == "po-walce" then E.zaksiegujWalke() end
      E.skasujWszystko()                -- "zdrowie", "czekam", "cisza", "dolecz"...
      S.odwrot = nil
      E.zdarzenie("kondycja " .. hp .. "/13 poza walka - lecze sie na miejscu")
      return E.zacznijLeczenie()
    end
  end
  if not walczy then return false end
  return E.odwrot("kondycja " .. hp .. "/13 (prog odwrotu " .. E.ust.hpOdwrot .. ")")
end

-- ---------------------------------------------------------------------------
-- Koniec rundy, pomijanie, stop
-- ---------------------------------------------------------------------------

-- Lazik nie ma gdzie isc (wszystko w zasiegu obeszlismy). Przy odstepie > 0
-- zaczynamy NOWA runde - moby sie odradzaja (w logach 21 wejsc do "W obozie
-- goborow" i za kazdym razem piec nowych goborow).
-- Ile razy pod rzad "nic niezbadanego" nie ruszylo sprawy z miejsca. Zerowane
-- w E.wLokacji (czyli gdy cokolwiek sie stalo); po E.RUNDY_PUSTE stop, zeby
-- nie krecic w kolko co minute po lokacjach, do ktorych nie ma jak wejsc.
E.RUNDY_PUSTE = 30
-- Co tyle sekund, czekajac na odrodzenie, patrzymy w GMCP, czy w NASZEJ
-- lokacji ktos nie stanal (Moria: zasadzki i respawn na miejscu).
E.ODRODZENIE_S = 10

function E.wyczerpane()
  local S = E.stan
  if not S.aktywny then return false end
  if E.ust.odstep <= 0 then
    -- Jedno przejscie: lazik zaraz stanie ("przeszukalem wszystko"). Mowimy
    -- glosno, DLACZEGO i co z tym zrobic - z samej linii lazika tego nie
    -- widac. Log 2026-10-04#07-14-31: po 184 lokacjach Morii gracz probowal
    -- "lazik exp runda", "lazik exp reset", "lazik odstep" i osmiu startow,
    -- a "odstep 0" zostal mu z rady na pierwszy, probny przebieg (MANUAL.md).
    local ile = 0
    for _ in pairs(L.stan.odwiedzone) do ile = ile + 1 end
    E.alarm("EXP - KONIEC PRZEJSCIA", {
      "obszedlem cale expowisko: " .. ile .. " lokacji, zabitych " .. E.licznik.zabic,
      "ustawione jest JEDNO PRZEJSCIE (lazik exp odstep 0) - dlatego staje",
      "chodzenie w kolko, z biciem tego, co sie odrodzi:  lazik exp odstep 8",
      "nowe przejscie od zaraz:  F10 albo lazik exp start",
    })
    return false
  end
  S.pusteObroty = (S.pusteObroty or 0) + 1
  if S.pusteObroty > E.RUNDY_PUSTE then
    return E.stopAlarm("kreci sie w miejscu (" .. S.pusteObroty .. " razy nic do zrobienia)",
                       { "sprawdz 'lazik mapa' - moze wszystkie wyjscia sa zablokowane" })
  end
  local LS = L.stan
  local gotowe, czekaja = 0, 0
  for id in pairs(LS.odwiedzone) do
    local w = E.lokacje[id]
    if not w or w.kiedy == 0 or (teraz() - w.kiedy) >= E.ust.odstep * 60 then
      LS.odwiedzone[id] = nil
      gotowe = gotowe + 1
    else
      czekaja = czekaja + 1
    end
  end
  if gotowe == 0 then
    -- Czekanie na odrodzenie to NIE stanie w miejscu (zgloszenie 05.10.2026:
    -- "nowe npce sie pojawiaja a on stoi"). Faza "odrodzenie" jest w PONOWNIE
    -- (atak = walka od razu), E.zasadzka czeka w niej na zapowiedziana
    -- zasadzke, a co E.ODRODZENIE_S patrzymy, czy ktos nie stanal tutaj.
    -- Dawniej przez minute nie dzialo sie nic - bili nas, a modul nie leczyl.
    if not S.odrodzenieOglaszane then
      S.odrodzenieOglaszane = true
      local za = nil
      for id in pairs(LS.odwiedzone) do
        local w = E.lokacje[id]
        local zostalo = w and (w.kiedy + E.ust.odstep * 60 - teraz()) or nil
        if zostalo and (za == nil or zostalo < za) then za = zostalo end
      end
      E.cicho("cale expowisko czyste (" .. czekaja .. " lokacji) - czekam na odrodzenie"
              .. (za and (", najblizsza lokacja za " .. math.max(1, math.ceil(za / 60)) .. " min") or "")
              .. "; tu pilnuje, czy ktos nie przyjdzie")
    end
    faza("odrodzenie")
    E.zaplanuj("runda", 60, function()
      if E.stan.aktywny and E.stan.faza == "odrodzenie" then
        faza("spoczynek")              -- E.przedRuchem pyta wlasnie o te faze
        L.wybierz()
      end
    end)
    E.zaplanuj("odrodzenie", E.ODRODZENIE_S, E.pilnujOdrodzenia)
    return true
  end
  S.odrodzenieOglaszane = false
  E.licznik.rund = E.licznik.rund + 1
  E.info("runda " .. (E.licznik.rund + 1) .. " zaczyna sie: " .. gotowe .. " lokacji gotowych na nowo")
  E.zaplanuj("runda", 1, function() if E.stan.aktywny then L.wybierz() end end)
  return true
end

-- Puls czekania na odrodzenie: ktos stanal w NASZEJ lokacji (cel z bialej
-- listy albo ktos, kto nas bije) - zostajemy i bijemy, jak przy przejsciu
-- przez lokacje (E.coTuDoRoboty). Lazik stoi wtedy w fazie "wybor" bez
-- wlasnych timerow, wiec E.wLokacji moze ruszyc od razu.
function E.pilnujOdrodzenia()
  local S = E.stan
  if not S.aktywny or S.faza ~= "odrodzenie" then return end
  local co = E.coTuDoRoboty()
  if co then
    E.licznik.ponownie = (E.licznik.ponownie or 0) + 1
    E.zdarzenie("w czasie czekania na odrodzenie: " .. co)
    E.cicho("czekajac na odrodzenie: " .. co .. " - zostaje i bije")
    E.skasuj("runda")
    faza("spoczynek")
    return E.wLokacji()
  end
  E.zaplanuj("odrodzenie", E.ODRODZENIE_S, E.pilnujOdrodzenia)
end

function E.pomin()
  local S = E.stan
  if not S.aktywny then return false end
  E.licznik.pominietych = E.licznik.pominietych + 1
  if S.faza == "walka" or S.faza == "atak" then
    E.info("jestem w walce - z niej nie wychodze; 'lazik stop' (F9) zatrzymuje")
    return false
  end
  E.skasujWszystko()
  local w = E.lokacja(L.stan.tutaj.id)
  w.kiedy = teraz()
  E.zapiszLokacje(L.stan.tutaj.id)
  -- Gracz kazal te lokacje pominac - E.przedRuchem nie moze nas w niej
  -- zatrzymac z powrotem (wyczerpany licznik "zostan" na te lokacje).
  S.zostan = { id = L.stan.tutaj.id, ile = E.ZOSTAN_MAKS, od = teraz() }
  faza("spoczynek")
  return L.dalej("pomijam (na Twoje zadanie)")
end

-- Stop z ramka. Lazik zatrzymuje sie sam (L.zatrzymaj wola nasz E.poStopie).
function E.stopAlarm(powod, linie)
  E.alarm("EXP STOP", { powod, unpack(linie or {}) })
  E.stan.powod = powod
  return L.zatrzymaj("exp: " .. powod)
end

-- Lazik sie zatrzymal (z dowolnego powodu) - sprzatamy swoje timery.
function E.poStopie(powod)
  E.skasujWszystko()
  E.stan.aktywny = false
  faza("spoczynek")
  if powod and powod ~= "" and not tostring(powod):find("^exp: ") then
    E.stan.powod = tostring(powod)
  end
  E.licznik.stopow = E.licznik.stopow + 1
  return true
end

-- ===========================================================================
-- Start / stop
-- ===========================================================================

function E.start(kierunek)
  local S = E.stan
  if L.stan.aktywny then
    E.blad("lazik juz chodzi (" .. L.stan.faza .. ") - 'lazik stop' (F9) zatrzymuje")
    return false
  end
  if not L.odczytajGmcp() or L.stan.tutaj.id == "" then
    E.blad("nie wiem, gdzie jestem - brak gmcp.Room.Info (paczka warlock_scripts). "
           .. "Ruszsie o krok i sprobuj znowu.")
    return false
  end
  if E.obiekty() == nil then
    E.blad("brak gmcp.Objects - nie umiem sprawdzic, kto stoi w lokacji. "
           .. "Wpisz 'wl obiekty', zeby zobaczyc, co podaje GMCP.")
    return false
  end
  local obszar = L.stan.tutaj.obszar or ""
  local lista, skad = E.bialaLista(obszar)
  local ile = 0
  for _ in pairs(lista) do ile = ile + 1 end
  if ile == 0 then
    E.blad("w obszarze '" .. (obszar ~= "" and obszar or "?") .. "' nie mam ani jednego dopuszczonego"
           .. " gatunku - nie wiem, co tu wolno bic.")
    E.info("kto tu stoi teraz i jak go dopuscic: wpisz 'lazik exp cele'")
    return false
  end
  E.odswiezTryb()
  E.skasujWszystko()
  S.aktywny = true
  S.powod = ""
  S.od = teraz()
  S.walka = nowaWalka()
  faza("rozpoznanie")
  E.licznik = nowyLicznik()
  local gatunki = {}
  for g in pairs(lista) do gatunki[#gatunki + 1] = g end
  table.sort(gatunki)
  -- SOLO od pierwszej chwili, gdy najemnika nie ma (02.10.2026). Mowi o tym
  -- linia startu - E.ustalSolo odezwie sie dopiero przy ZMIANIE.
  S.solo = E.solo(E.obiekty())
  S.brakNajemnikaWejsc = S.solo and 2 or 0
  S.zasadzka, S.zostan, S.doleczOd = nil, nil, nil
  S.odrodzenieOglaszane, S.pusteObroty = false, 0
  local magiaOpis = ({ wl = "lanca wl", wyl = "magia WYL - nie czaruje", auto = "magia auto",
                       nie = "listy czarow nie ruszam" })[E.ust.magia] or ("magia " .. tostring(E.ust.magia))
  local leczOpis = ""
  if E.magiaWolno() and E.ust.lecz > 0 then
    leczOpis = S.solo and (", doleczam sie po walce od " .. E.ust.lecz .. "/13")
                      or (", lecze najemnika od " .. E.ust.lecz .. "/13 w dol")
  end
  local czekaj = E.czekajTu(obszar)
  E.info("start: " .. (L.stan.tutaj.nazwa ~= "" and L.stan.tutaj.nazwa or L.stan.tutaj.id)
         .. "  obszar " .. (obszar ~= "" and obszar or "?")
         .. "  [" .. (S.solo and "SOLO - bez najemnika" or ("tryb " .. E.ust.tryb)) .. ", " .. magiaOpis .. leczOpis
         .. (czekaj > 0 and (", zasadzki: czekam " .. czekaj .. " s") or "")
         .. (E.ust.odstep > 0 and (", runda co " .. E.ust.odstep .. " min") or ", jedno przejscie") .. "]")
  E.cicho("bije: " .. table.concat(gatunki, ", "))
  -- Lista czarow automatycznych: "wl"/"wyl" ustawiamy od razu na starcie,
  -- "auto" zostawiamy pulsowi (on zna mane i stan najemnika).
  S.magiaStan = nil
  S.magiaWyslano = 0
  -- nowy przebieg to nowa wizyta takze dla czekania na zasadzki
  S.czekanoW, S.czekanoKiedy = nil, 0
  if E.ust.magia == "wl" or E.ust.magia == "wyl" then
    E.magiaZastosuj(E.ust.magia)
  end
  if not L.start(kierunek, E.trybLazika) then
    S.aktywny = false
    faza("spoczynek")
    return false
  end
  return true
end

function E.stop()
  if not E.stan.aktywny then E.info("nie expie"); return false end
  return L.zatrzymaj("na Twoje zadanie", true)
end

-- ===========================================================================
-- Karty
-- ===========================================================================

local function hpTekst(o)
  if not o or o.hp == nil then return "?" end
  return o.hp .. "/13"
end

function E.pokaz()
  local S = E.stan
  local T2 = L.stan.tutaj
  T.naglowek("EXPOWISKO", S.aktywny and ("walczy: " .. S.faza)
             or ("stoi" .. (S.powod ~= "" and (": " .. W.skroc(S.powod, 40)) or "")))
  T.pusta()
  T.wiersz("tutaj", (T2.nazwa ~= "" and T2.nazwa or "(brak GMCP)")
           .. (T2.obszar ~= "" and ("   obszar: " .. T2.obszar) or ""))
  local lista = E.obiekty()
  if lista == nil then
    T.wiersz("obecni", "brak gmcp.Objects - wpisz 'wl obiekty'", W.KB.zle)
  else
    local cele = E.cele(lista)
    local wrogowie = E.wrogowie(lista)
    local najm = E.najemnikZListy(lista)
    local ja = E.jaZListy(lista)
    T.wiersz("cele tutaj", #cele == 0 and "-" or (#cele .. ": " .. opisListy(cele, 4)),
             #cele > 0 and W.KB.akcent or nil)
    T.wiersz("walczy ze mna", #wrogowie == 0 and "-" or (#wrogowie .. ": " .. opisListy(wrogowie, 3)))
    T.wiersz("ja", ja and (hpTekst(ja) .. "  szereg " .. tostring(ja.szereg or "?")) or "-")
    T.wiersz("najemnik", najm and (najm.desc .. "  " .. hpTekst(najm)
             .. "  szereg " .. tostring(najm.szereg or "?")) or "nie ma go przy mnie")
  end
  local w = E.lokacje[T2.id]
  if w then
    T.wiersz("ta lokacja", string.format("walk %d, zabitych %d, pusto %d razy%s",
             w.walk, w.zabic, w.pusto,
             w.kiedy > 0 and ("; czysta " .. math.floor((teraz() - w.kiedy) / 60) .. " min") or ""))
  end
  T.przegroda()
  local Lc = E.licznik
  T.wiersz("przebieg", string.format("lokacji %d (pustych %d), walk %d, zabic %d, ucieczek %d, rund %d",
           Lc.lokacji, Lc.pustych, Lc.walk, Lc.zabic, Lc.ucieczek, Lc.rund + 1))
  if S.od then T.wiersz("czas", math.floor((teraz() - S.od) / 60) .. " min") end
  if S.aktywny and (S.faza == "walka" or S.faza == "po-walce") then
    local b = S.walka
    T.wiersz("ta walka", string.format("celow %d, zywych %d, zabitych %d, uciekli %d%s",
             b.celow, b.zywych, b.zabitych, b.uciekli,
             E.ust.tryb == "zaslona" and (b.zaslonieta and ", zaslonieta" or ", BEZ ZASLONY") or ""))
  end
  T.przegroda()
  T.wiersz("tryb", (E.ust.tryb == "zaslona"
           and ("zaslona - na wejsciu '" .. E.KOMENDA_ZASLONY .. "' (ctrl+1)")
           or "sam - bez chowania sie za najemnika")
           .. (S.solo and "   TERAZ SOLO (bez najemnika)" or ""))
  local leczenie
  if not E.magiaWolno() then
    leczenie = "wyl - magia wyl, nie czaruje wcale"
  elseif E.ust.lecz <= 0 then
    leczenie = "wyl"
  else
    leczenie = "najemnik " .. E.ust.lecz .. "/13 i mniej (" .. (13 - E.ust.lecz) .. " kreski): " .. E.ALIAS_LECZ_NAJM
               .. (E.ust.zTylu and ", tylko z 2. szeregu" or "")
               .. ";  solo: siebie PO walce (" .. E.ALIAS_LECZ_MNIE .. ")"
  end
  T.wiersz("leczenie", leczenie)
  local lt, lz = E.licznik.leczTrafione or 0, E.licznik.leczZaWczesnie or 0
  if lt + lz > 0 then
    T.wiersz("  weszlo", lt .. " x kilka ran, " .. lz .. " x za wczesnie (jedna rana)"
             .. (lz > 0 and "  - prog mozna obnizyc: lazik exp lecz " .. math.max(0, E.ust.lecz - 1) or ""))
  end
  local zTu, zSkad = E.zasadzkiTu(T2.obszar)
  local regiony = {}
  for _, r in ipairs(E.regionyZasadzek()) do
    if r.wolno then regiony[#regiony + 1] = r.region end
  end
  T.wiersz("zasadzki", E.ust.czekaj <= 0 and "wyl - pusta lokacja = ide dalej od razu"
           or ((zTu and ("TU czekam " .. E.ust.czekaj .. " s w pustej lokacji") or "tu nie czekam")
               .. " (" .. zSkad .. ");  czekam w: "
               .. (#regiony > 0 and table.concat(regiony, ", ") or "nigdzie")
               .. ((E.licznik.zasadzek or 0) > 0 and ("   zlapanych: " .. E.licznik.zasadzek) or "")))
  T.wiersz("magia", ({
    wl   = "czary zostaja na liscie gry",
    wyl  = "WYL - nic nie czaruje: lista czarow pusta i zadnego leczenia",
    auto = "sam zdejmuje przy manie " .. E.ust.magiaOd .. "/11 i mniej (albo gdy najemnik ranny), "
           .. "przywracam przy " .. E.ust.magiaDo .. "/11",
    nie  = "nie ruszam listy czarow",
  })[E.ust.magia] or tostring(E.ust.magia))
  T.wiersz("  na liscie", E.stan.magiaStan == "wyl" and "teraz pusta"
           or ((E.stan.magiaStan == "wl" and "teraz: " or "ostatnio znane: ")
               .. tostring(E.ust.magiaCzary or "?")))
  T.wiersz("mana", E.ust.manaPrzod > 0
           and ("przy " .. E.ust.manaPrzod .. "/11 i mniej ide PRZED najemnika (" .. E.KOMENDA_PRZODU
                .. "), wracam przy " .. E.ust.manaTyl .. "/11, gdy najemnik zdrowy albo mana wroci"
                .. (E.stan.przodZBrakuMany and "   TERAZ Z PRZODU" or ""))
           or "wyl - szeregow nie zamieniam")
  T.wiersz("odwrot", E.ust.odwrot
           and ("ja " .. E.ust.hpOdwrot .. "/13, NAJEMNIK " .. E.ust.hpOdwrotNajm .. "/13 (bez many "
                .. math.min(13, E.ust.hpOdwrotNajm + E.ust.hpOdwrotNajmBezMany) .. "/13) -> wyjdz, wylecz do " .. E.ust.hpWrot
                .. "/13, wroc (najwyzej " .. E.ust.odwrotKrokow .. " lokacje)")
           or ("wyl - przy " .. E.ust.hpStop .. "/13 stop"))
  local maksTu, skadTu = E.maksCelow()
  T.wiersz("nie wchodze", "gdy celow wiecej niz " .. (maksTu > 0 and maksTu or "bez limitu")
           .. "  (" .. skadTu .. (skadTu ~= "wszedzie" and (", wszedzie " ..
              (E.ust.maksCelow > 0 and E.ust.maksCelow or "bez limitu")) or "") .. ")"
           .. (E.ust.manaWalka > 0 and ("; gdy mana " .. E.ust.manaWalka .. "/11 i mniej - czekam") or ""))
  local wlasne = E.limity()
  if #wlasne > 0 then
    local opis = {}
    for i = 1, math.min(4, #wlasne) do
      opis[#opis + 1] = wlasne[i].obszar .. " " .. (wlasne[i].maks > 0 and wlasne[i].maks or "bez limitu")
    end
    T.wiersz("  wlasne limity", table.concat(opis, ";  ")
             .. (#wlasne > 4 and ("  ... i " .. (#wlasne - 4) .. " innych") or ""))
  end
  T.wiersz("wsparcie", "najemnik mnie: " .. (E.ust.wsparcie and ("po kazdym celu " .. E.ALIAS_WSPARCIE) or "wyl"))
  T.wiersz("wesprzyj", E.ust.wesprzyj > 0
           and ("ja najemnika: '" .. E.KOMENDA_WESPRZYJ .. "' zaraz, gdy moj cel ucieknie, i po "
                .. math.max(E.WESPRZYJ_MIN_S, E.ust.wesprzyj) .. " s bez mojego ciosu"
                .. ((E.licznik.wesprzyj or 0) > 0 and ("   wyslane: " .. E.licznik.wesprzyj) or ""))
           or "wyl - nie wysylam, gdy stoje bez celu")
  T.wiersz("progi", "walke zaczynam od " .. E.ust.hpWalka .. "/13; stop przy " .. E.ust.hpStop .. "/13"
           .. (E.ust.leczMnie > 0 and ("; lecze siebie w walce przy " .. E.ust.leczMnie .. "/13") or ""))
  T.wiersz("runda", E.ust.odstep > 0 and ("powrot po " .. E.ust.odstep .. " min (respawn)")
                    or "jedno przejscie i stop;  w kolko: lazik exp odstep 8")
  T.wiersz("granice", (E.ust.obszar and "tylko obszar startu" or "bez zamka na obszar")
           .. (E.ust.zasieg > 0 and ("; " .. E.ust.zasieg .. " krokow od startu") or "")
           .. (E.ust.boss and "; boss = stop" or "; bossow nie sprawdzam"))
  T.pusta()
  T.akapit("lazik exp start [kierunek];  lazik exp stop (F9);  lazik exp tryb sam|zaslona;  "
           .. "lazik exp magia wl|wyl|auto|nie;  lazik exp magia progi [od] [do];  "
           .. "lazik exp czekaj [s];  lazik exp czekaj tu wl|wyl;  "
           .. "lazik exp cele [+gatunek|-gatunek];  lazik exp lecz [n];  lazik exp odwrot wl|wyl;  "
           .. "lazik exp odwrot [prog] [do];  lazik exp odwrotnajm [n];  lazik exp makscelow [n] (tu);  "
           .. "lazik exp manawalka [n];  lazik exp mana [przod] [tyl];  lazik exp ztylu wl|wyl;  "
           .. "lazik exp wsparcie wl|wyl;  lazik exp wesprzyj [s]|wl|wyl;  "
           .. "lazik exp progi [walka] [stop];  lazik exp odstep [min];  "
           .. "lazik exp zasieg [n];  lazik exp boss wl|wyl;  lazik exp maks [s];  lazik exp mapa;  "
           .. "wl exp;  wl obiekty", 2)
  T.stopka()
end

-- "lazik exp makscelow" bez liczby: co gdzie obowiazuje.
function E.pokazLimity()
  local obszar = L.stan.tutaj.obszar or ""
  local maks, skad = E.maksCelow(obszar)
  T.naglowek("LIMIT CELOW", obszar ~= "" and obszar or "(brak GMCP)")
  T.pusta()
  T.wiersz("tutaj", (maks > 0 and (maks .. " celow najwyzej") or "bez limitu") .. "   (" .. skad .. ")",
           maks > 0 and W.KB.dobrze or W.KB.uwaga)
  T.wiersz("wszedzie", E.ust.maksCelow > 0 and (E.ust.maksCelow .. " celow") or "bez limitu")
  local wlasne = E.limity()
  if #wlasne > 0 then
    T.przegroda()
    for _, w in ipairs(wlasne) do
      T.wiersz(W.skroc(w.obszar, 24), (w.maks > 0 and (w.maks .. " celow") or "bez limitu"),
               w.obszar == obszar and W.KB.dobrze or nil)
    end
  end
  T.pusta()
  T.akapit("Lokacja, w ktorej celow jest WIECEJ niz limit, jest pomijana od razu - nie wchodze "
           .. "w walke, ktorej nie da sie wygrac. Gdy cele dobiegna w trakcie walki i przekrocza "
           .. "limit - odwrot. Limit liczy tylko cele z bialej listy ('lazik exp cele').", 2)
  T.akapit("lazik exp makscelow [n] - limit dla TEGO obszaru;  lazik exp makscelow wszedzie [n] - "
           .. "gdy obszar nie ma swojego;  lazik exp makscelow usun - z powrotem jak wszedzie;  "
           .. "0 = bez limitu", 2)
  T.stopka()
end

function E.pokazMagie()
  local mana = L.stan.witalne.mana
  T.naglowek("MAGIA W WALCE", "lista czarow rzucanych przez GRE ('mustaw')")
  T.pusta()
  T.wiersz("tryb", ({
    wl   = "wl - czary zostaja na liscie, mana idzie na lance",
    wyl  = "wyl - NIC nie czaruje: lista pusta i zadnego leczenia",
    auto = "auto - przelaczam sam wg many i stanu najemnika",
    nie  = "nie - nie ruszam listy, ustawiasz ja sam przez 'mustaw'",
  })[E.ust.magia] or tostring(E.ust.magia), W.KB.dobrze)
  T.wiersz("na liscie", E.stan.magiaStan == "wyl" and "pusta"
           or ((E.stan.magiaStan == "wl" and "" or "(ostatnio znane) ")
               .. tostring(E.ust.magiaCzary or "?")))
  T.wiersz("mana teraz", mana and (mana .. "/11") or "? (brak gmcp.Char.Vitals)")
  if E.ust.magia == "auto" then
    T.wiersz("progi", "zdejmuje przy " .. E.ust.magiaOd .. "/11 i mniej, przywracam przy "
             .. E.ust.magiaDo .. "/11 i wiecej;  ranny najemnik zdejmuje zawsze")
  end
  T.pusta()
  T.akapit("Gra ma wlasna liste czarow rzucanych automatycznie. W logach 28-29.09.2026 lanca "
           .. "poszla z niej 988 razy przy 88 leczeniach - i to ona trzymala mane na 2-3/11 "
           .. "oraz zajmowala WSPOLNY cooldown modlitw: 48 ze 136 prob leczenia najemnika "
           .. "odbilo sie wtedy o 'ochlon'.", 2)
  T.akapit("Recznie przelaczales te liste 115 razy w trzech sesjach. 'auto' robi dokladnie to: "
           .. "zdejmuje czary, gdy mana potrzebna na leczenie, i przywraca, gdy jest jej dosc. "
           .. "Leczenie najemnika dziala w trybach wl, auto i nie.", 2)
  T.akapit("'wyl' (02.10.2026) to bicie sama stala: lista czarow pusta, zadnego leczenia ani "
           .. "najemnika, ani siebie. Odwrot przy niskiej kondycji zostaje - ale po ucieczce "
           .. "czekam, az kondycja wroci sama, a najemnika wyprowadzam z walki wczesniej, "
           .. "tak jak bez many.", 2)
  T.akapit("lazik exp magia wl|wyl|auto|nie;  lazik exp magia progi [od] [do]", 2)
  T.stopka()
end

-- "lazik exp czekaj" bez liczby: gdzie i jak dlugo czekam na zasadzki.
function E.pokazZasadzki()
  local obszar = L.stan.tutaj.obszar or ""
  local tu, skad = E.zasadzkiTu(obszar)
  T.naglowek("ZASADZKI", obszar ~= "" and E.region(obszar) or "(brak GMCP)")
  T.pusta()
  T.wiersz("czekanie", E.ust.czekaj > 0 and (E.ust.czekaj .. " s w pustej lokacji") or "wyl (0 s)")
  T.wiersz("tutaj", (tu and E.ust.czekaj > 0) and ("czekam  (" .. skad .. ")") or ("nie czekam  (" .. skad .. ")"),
           (tu and E.ust.czekaj > 0) and W.KB.dobrze or W.KB.drugoplan)
  local lista = E.regionyZasadzek()
  if #lista > 0 then
    T.przegroda()
    for _, r in ipairs(lista) do
      local sesja = E.zasadzkiSesji[r.region]
      T.wiersz(W.skroc(r.region, 24), (r.wolno and "czekam" or "NIE czekam") .. "  (" .. r.skad .. ")"
               .. (sesja and ("   zapowiedzi w tej sesji: " .. sesja) or ""),
               r.wolno and W.KB.dobrze or W.KB.uwaga)
    end
  end
  T.pusta()
  T.akapit("Gdzie indziej pusta lokacja = ide dalej od razu. Region z zasadzkami zapamietuje sam: "
           .. "wystarczy jedna zapowiedz w grze (np. 'Z ciemnych korytarzy Khazad-Dum dobywa sie "
           .. "gluchy tupot stop.'). Zapowiedz zawsze zatrzymuje mnie w lokacji, az mob stanie.", 2)
  T.akapit("lazik exp czekaj [s] - jak dlugo;  lazik exp czekaj tu wl|wyl - ten region "
           .. "(pierwszy czlon obszaru);  0 = nie czekam nigdzie", 2)
  T.stopka()
end

function E.pokazCele()
  local obszar = L.stan.tutaj.obszar or ""
  local lista, skad = E.bialaLista(obszar)
  T.naglowek("CELE", obszar ~= "" and obszar or "(brak GMCP)")
  T.pusta()
  local gatunki = {}
  for g in pairs(lista) do gatunki[#gatunki + 1] = g end
  table.sort(gatunki)
  if #gatunki == 0 then
    T.srodkiem("nic tu nie wolno bic - nie mam historii z tego obszaru", nil, W.KB.uwaga)
  end
  for _, g in ipairs(gatunki) do
    T.wiersz(g, skad[g] or "", W.KB.dobrze)
  end
  -- co stoi w lokacji i nie jest dopuszczone
  local obecni = E.obiekty()
  if obecni then
    local obce = {}
    for _, o in ipairs(obecni) do
      if E.rola(o) == "mob" and not lista[o.gatunek] then
        obce[o.gatunek] = (obce[o.gatunek] or 0) + 1
      end
    end
    local nazwy = {}
    for g in pairs(obce) do nazwy[#nazwy + 1] = g end
    table.sort(nazwy)
    if #nazwy > 0 then
      T.przegroda()
      T.wiersz("tu stoi, a nie bije", table.concat(nazwy, ", "), W.KB.uwaga)
      for _, g in ipairs(nazwy) do
        T.wiersz("", (E.zakazany(g) and "ZAKAZANY na stale" or ("lazik exp cele +" .. g)),
                 E.zakazany(g) and W.KB.zle or W.KB.komenda)
      end
    end
  end
  T.pusta()
  T.akapit("Gatunek wchodzi na liste sam, gdy w TYM obszarze widzialem co najmniej "
           .. E.ust.okazy .. " roznych okazow (z Twojej bazy zabic). Dzieki temu orkow "
           .. "na Orchii nie bije - nigdy ich tam nie zabijales.", 2)
  T.akapit("lazik exp cele +gatunek - dopusc;  lazik exp cele -gatunek - zabron;  "
           .. "lazik exp okazy [n] - ile okazow wystarczy", 2)
  T.stopka()
end

function E.pokazMape()
  local lista = {}
  local obszar = L.stan.tutaj.obszar or ""
  for _, w in pairs(E.lokacje) do
    if obszar == "" or w.obszar == obszar or w.obszar == "" then lista[#lista + 1] = w end
  end
  table.sort(lista, function(a, b)
    if a.zabic ~= b.zabic then return a.zabic > b.zabic end
    return a.walk > b.walk
  end)
  T.naglowek("EXPOWISKO - MAPA", #lista .. " lokacji" .. (obszar ~= "" and (" w " .. obszar) or ""))
  T.pusta()
  if #lista == 0 then
    T.srodkiem("pusto - zapelnia sie, gdy lazik bije", nil, W.KB.drugoplan)
  end
  for i, w in ipairs(lista) do
    if i > 20 then T.srodkiem("... i " .. (#lista - 20) .. " innych", nil, W.KB.drugoplan); break end
    T.wiersz(W.skroc(w.nazwa ~= "" and w.nazwa or w.id, 16),
             string.format("zabic %d w %d walkach, pusto %d%s", w.zabic, w.walk, w.pusto,
             w.kiedy > 0 and ("; czysta " .. math.floor((teraz() - w.kiedy) / 60) .. " min") or ""),
             w.zabic > 0 and W.KB.dobrze or W.KB.drugoplan)
  end
  T.pusta()
  T.akapit("lazik exp odstep [min] - po ilu minutach wracac do wyczyszczonej lokacji", 2)
  T.stopka()
end

function E.diagnostyka()
  local S = E.stan
  W.naglowek("WL EXP", "diagnostyka expowiska")
  W.pusta()
  W.wiersz("aktywny", tostring(S.aktywny) .. "  faza " .. S.faza
           .. (S.powod ~= "" and ("  powod: " .. S.powod) or ""))
  W.wiersz("lazik", tostring(L.stan.aktywny) .. "  faza " .. L.stan.faza
           .. "  tryb " .. ((L.tryb and L.tryb.nazwa) or "ziola"))
  W.wiersz("obszar", (L.stan.tutaj.obszar ~= "" and L.stan.tutaj.obszar or "-"))
  local lista = E.obiekty()
  W.wiersz("gmcp.Objects", lista and (#lista .. " obiektow") or "BRAK", lista and nil or W.K.zle)
  if lista then
    for _, o in ipairs(lista) do
      W.wiersz("  " .. o.id, string.format("%s | %s | hp %s | szereg %s | bije %s | %s",
               W.skroc(o.desc, 34), E.rola(o), tostring(o.hp), tostring(o.szereg),
               o.atakuje, o.gatunek))
    end
  end
  local b = S.walka
  W.wiersz("ta walka", string.format("celow %d, zywych %d, zabitych %d, uciekli %d, nowych %d, gzabij %d, zaslon %d, leczen %d",
           b.celow, b.zywych, b.zabitych, b.uciekli, b.nowych, b.gzabij, b.zaslon, b.leczen))
  W.wiersz("zaslonieta", tostring(b.zaslonieta) .. "  szereg " .. tostring(b.szereg)
           .. "  cel: " .. (b.cel ~= "" and b.cel or "-"))
  W.wiersz("modlitwy", "skupienie " .. tostring(S.skupienie) .. ", leczenie " .. tostring(S.modlitwa))
  W.wiersz("witalne", "kondycja " .. tostring(L.stan.witalne.hp) .. "/13, mana "
           .. tostring(L.stan.witalne.mana) .. "/11"
           .. (S.przodZBrakuMany and "  (stoje z PRZODU - brak many)" or ""))
  if S.odwrot then
    W.wiersz("odwrot", "z " .. tostring(S.odwrot.zId):sub(1, 12) .. ", krokow " .. S.odwrot.kroki
             .. ", powod: " .. tostring(S.odwrot.powod))
  end
  W.wiersz("timery", #E.timeryNazwy() > 0 and table.concat(E.timeryNazwy(), ", ") or "-")
  local Lc = E.licznik
  W.wiersz("liczniki", string.format("lok %d pust %d walk %d zab %d ucie %d nowe %d gzab %d zasl %d lecz %d rund %d stop %d",
           Lc.lokacji, Lc.pustych, Lc.walk, Lc.zabic, Lc.ucieczek, Lc.nowych, Lc.gzabij,
           Lc.zaslon, Lc.leczen, Lc.rund, Lc.stopow))
  W.wiersz("leczenie", string.format("kilka ran %d, za wczesnie %d, odwrotow %d, powrotow %d, do przodu %d",
           Lc.leczTrafione or 0, Lc.leczZaWczesnie or 0, Lc.odwrotow or 0, Lc.powrotow or 0, Lc.przodow or 0))
  W.wiersz("bramki", string.format("lokacji za tlumnych %d, zgonow najemnika %d",
           Lc.zaTlumnych or 0, Lc.zgonowNajemnika or 0))
  local temu = (b.ostatniCios or 0) > 0 and (math.max(0, teraz() - b.ostatniCios) .. " s temu") or "-"
  W.wiersz("wesprzyj", string.format("ucieczek celu %d, wyslane %d, przyjete %d, juz walczylem %d;  %s",
           Lc.ucieczekCelu or 0, Lc.wesprzyj or 0, Lc.wesprzyjOk or 0, Lc.wesprzyjJuz or 0,
           E.licznikCiosow() == nil and "moich ciosow nie widze (brak malarza walki)"
           or ("ostatni moj cios: " .. temu .. (b.celUciekl and ", MOJ CEL UCIEKL" or ""))))
  W.wiersz("lokacje", (function() local n = 0; for _ in pairs(E.lokacje) do n = n + 1 end; return n end)() .. " w bazie")
  W.przegroda()
  local z = S.zdarzenia
  if #z == 0 then W.srodkiem("brak zdarzen", nil, W.K.drugoplan) end
  for i = math.max(1, #z - 11), #z do
    W.linia("  " .. W.k("drugoplan") .. z[i] .. "<reset>", 2 + W.dlugosc(z[i]))
  end
  W.stopka()
end

-- Surowe gmcp.Objects - krok zerowy: bez tego "lokacja czysta" jest zgadywaniem.
function E.pokazObiekty()
  local g = rawget(_G, "gmcp")
  local O = g and g.Objects
  W.naglowek("WL OBIEKTY", "surowe gmcp.Objects z paczki")
  W.pusta()
  if type(O) ~= "table" or type(O.Data) ~= "table" then
    W.srodkiem("gmcp.Objects.Data nie istnieje", nil, W.K.zle)
    W.akapit("Ta tabela przychodzi z serwera i obsluguje ja paczka warlock_scripts "
             .. "(gmcp/gmcp_Objects_Data.lua). Jesli jej nie ma: paczka wylaczona albo "
             .. "serwer nie wysyla Objects w tej sesji.", 2)
    W.stopka()
    return
  end
  local nums = {}
  for _, id in ipairs(type(O.Nums) == "table" and O.Nums or {}) do nums[#nums + 1] = tostring(id) end
  W.wiersz("Nums", #nums > 0 and table.concat(nums, ", ") or "-")
  W.przegroda()
  local ile = 0
  for id, v in pairs(O.Data) do
    ile = ile + 1
    W.wiersz(tostring(id), W.skroc(tostring(type(v) == "table" and v.desc or v), 60))
    if type(v) == "table" then
      local pola = {}
      for k in pairs(v) do pola[#pola + 1] = k end
      table.sort(pola)
      local czesci = {}
      for _, k in ipairs(pola) do
        if k ~= "desc" then czesci[#czesci + 1] = k .. "=" .. tostring(v[k]) end
      end
      W.akapit(table.concat(czesci, "  "), 4, W.K.drugoplan)
    end
  end
  if ile == 0 then W.srodkiem("Data puste", nil, W.K.drugoplan) end
  W.przegroda()
  local lista = E.obiekty() or {}
  W.wiersz("moj odsiew", #lista .. " obiektow")
  for _, o in ipairs(lista) do
    W.wiersz("  " .. E.rola(o), W.skroc(o.desc, 40) .. "   gatunek: " .. o.gatunek
             .. "   hp " .. tostring(o.hp) .. "   bije " .. o.atakuje)
  end
  W.pusta()
  W.akapit("Co tu sprawdzic: czy w Data siedza TYLKO zywe istoty (wejdz w lokacje "
           .. "z trupami i rzeczami na ziemi), jak nazywaja sie pola, czy team_rank "
           .. "pokazuje szereg i co znaczy enemy u moba, ktory jeszcze nie zaatakowal.", 2)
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

function E.komenda(arg)
  arg = txt.clean(arg or "")
  local slowo, reszta = arg:match("^(%S+)%s*(.*)$")
  slowo = txt.norm(slowo or "")
  if slowo == "" or slowo == "status" then return E.pokaz() end
  if slowo == "start" or slowo == "idz" then return E.start(reszta) end
  if slowo == "stop" or slowo == "koniec" then return E.stop() end
  if slowo == "mapa" then return E.pokazMape() end
  if slowo == "cele" then
    if reszta == "" then return E.pokazCele() end
    local znak, gatunek = reszta:match("^([+-])%s*(.+)$")
    if not znak then
      E.blad("lazik exp cele +gatunek (dopusc) albo -gatunek (zabron); samo 'lazik exp cele' pokazuje liste")
      return
    end
    return E.dopusc(gatunek, znak == "+")
  end
  if slowo == "tryb" then
    local t = txt.norm(reszta)
    if t ~= "sam" and t ~= "zaslona" then
      E.blad("lazik exp tryb sam|zaslona  (sam = bije w pierwszej linii; zaslona = '"
             .. E.KOMENDA_ZASLONY .. "' na wejsciu)")
      return
    end
    E.ustaw("tryb", t)
    E.info("tryb: " .. t)
    return
  end
  if slowo == "lecz" then
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp lecz [0..13]  (kondycja najemnika, przy ktorej rzucam "
                         .. E.ALIAS_LECZ_NAJM .. "; 11 = dwie kreski w dol; 0 = wylaczone)"); return end
    E.ustaw("lecz", math.max(0, math.min(13, math.floor(n))))
    E.info("lecze najemnika przy kondycji " .. E.ust.lecz .. "/13 i nizszej ("
           .. (13 - E.ust.lecz) .. " kreski w dol)" .. (E.ust.lecz == 0 and " (wylaczone)" or ""))
    return
  end
  if slowo == "leczmnie" then
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp leczmnie [0..13]  (0 = wylaczone)"); return end
    E.ustaw("leczMnie", math.max(0, math.min(13, math.floor(n))))
    E.info("lecze siebie przy kondycji " .. E.ust.leczMnie .. "/13 i nizszej" .. (E.ust.leczMnie == 0 and " (wylaczone)" or ""))
    return
  end
  -- lazik exp odwrot wl|wyl   albo   lazik exp odwrot [prog] [do]
  if slowo == "odwrot" then
    local v = wlwyl(reszta)
    if v ~= nil then
      E.ustaw("odwrot", v)
      E.info("odwrot z walki na leczenie: " .. (v and ("wl - przy kondycji " .. E.ust.hpOdwrot
             .. "/13 wychodze, lecze sie do " .. E.ust.hpWrot .. "/13 i wracam") or "wyl (zamiast tego stop)"))
      return
    end
    local a1, b1 = reszta:match("^(%d+)%s+(%d+)$")
    if not a1 then
      E.blad("lazik exp odwrot wl|wyl   albo   lazik exp odwrot [prog] [do], np. lazik exp odwrot 7 11 "
             .. "(przy 7/13 wychodze z walki, lecze sie do 11/13 i wracam)")
      return
    end
    a1, b1 = math.max(0, math.min(13, tonumber(a1))), math.max(1, math.min(13, tonumber(b1)))
    if b1 <= a1 then E.blad("prog powrotu musi byc WYZSZY od progu odwrotu"); return end
    E.ustaw("hpOdwrot", a1); E.ustaw("hpWrot", b1)
    E.info("odwrot przy " .. a1 .. "/13, lecze sie do " .. b1 .. "/13, potem wracam tam, skad uciekalem")
    return
  end
  -- lazik exp mana [przod] [tyl]  -  pierwszy szereg ZAMIAST leczenia
  if slowo == "mana" then
    local a1, b1 = reszta:match("^(%d+)%s+(%d+)$")
    if not a1 then
      E.blad("lazik exp mana [przod] [tyl], np. lazik exp mana 2 5 (przy manie 2/11 i mniej ide "
             .. "przed najemnika i zbieram ciosy, przy 5/11 i wiecej wracam za niego; 0 0 = wylaczone)")
      return
    end
    a1, b1 = math.max(0, math.min(11, tonumber(a1))), math.max(0, math.min(11, tonumber(b1)))
    E.ustaw("manaPrzod", a1); E.ustaw("manaTyl", b1)
    E.info(a1 == 0 and "mana: nie zamieniam szeregow (wylaczone)"
           or ("mana: przy " .. a1 .. "/11 i mniej ide przed najemnika, przy " .. b1 .. "/11 wracam za niego"))
    return
  end
  -- lazik exp magia wl|wyl|auto|nie  -  lista czarow rzucanych przez GRE
  if slowo == "magia" then
    local co = txt.male(txt.trim(reszta or ""))
    local progA, progB = co:match("^progi%s+(%d+)%s+(%d+)$")
    if progA then
      progA = math.max(0, math.min(11, tonumber(progA)))
      progB = math.max(0, math.min(11, tonumber(progB)))
      E.ustaw("magiaOd", progA); E.ustaw("magiaDo", progB)
      E.info("magia auto: przy manie " .. progA .. "/11 i mniej zdejmuje czary z listy, "
             .. "przy " .. progB .. "/11 i wiecej przywracam")
      return
    end
    if co == "" then return E.pokazMagie() end
    if co ~= "wl" and co ~= "wyl" and co ~= "auto" and co ~= "nie" then
      E.blad("lazik exp magia wl|wyl|auto|nie   albo   lazik exp magia progi [od] [do]")
      E.info("wl = lanca ma byc na liscie;  wyl = lista pusta, bije stala;  "
             .. "auto = przelaczam wg many i stanu najemnika;  nie = nie ruszam listy")
      return
    end
    E.ustaw("magia", co)
    E.stan.magiaWyslano = 0
    if co == "wl" or co == "wyl" then E.magiaZastosuj(co) end
    E.info("magia: " .. ({
      wl   = "czary zostaja na liscie gry (mana idzie na lance)",
      wyl  = "WYL - nic nie czaruje: lista czarow pusta i zadnego leczenia (najemnika ani siebie)",
      auto = "przelaczam sam: mana " .. E.ust.magiaOd .. "/11 i mniej albo ranny najemnik -> zdejmuje, "
             .. "mana " .. E.ust.magiaDo .. "/11 i wiecej -> przywracam",
      nie  = "nie ruszam listy czarow (ustawiasz ja sam przez 'mustaw')",
    })[co])
    return
  end
  -- lazik exp czekaj [s]  -  zasadzki w pozornie pustej lokacji (Moria)
  -- lazik exp czekaj tu wl|wyl  -  ten region tak / nie (02.10.2026)
  -- lazik exp czekaj  -  karta: gdzie czekam
  if slowo == "czekaj" then
    local r = txt.norm(reszta)
    if r == "" then return E.pokazZasadzki() end
    local tu = r:match("^tu%s+(%S+)$") or r:match("^tutaj%s+(%S+)$")
    if tu then
      local v = wlwyl(tu)
      if v == nil then E.blad("lazik exp czekaj tu wl|wyl"); return end
      return E.ustawZasadzkiTu(v)
    end
    local n = tonumber(reszta)
    if not n then
      E.blad("lazik exp czekaj [sekundy]  (ile stac w pustej lokacji i patrzec, czy ktos nie nadejdzie; 0 = wcale)"
             .. ";  lazik exp czekaj tu wl|wyl  (ten region)")
      return
    end
    n = math.max(0, math.min(120, math.floor(n)))
    E.ustaw("czekaj", n)
    E.info(n == 0 and "czekanie: wylaczone - pusta lokacja = ide dalej od razu"
           or ("czekanie: " .. n .. " s w pozornie pustej lokacji - tylko tam, gdzie gra zapowiada zasadzki"
               .. " ('lazik exp czekaj' pokaze gdzie)"))
    return
  end
  if slowo == "ztylu" then
    local v = wlwyl(reszta)
    if v == nil then E.blad("lazik exp ztylu wl|wyl  (czy czarowac tylko z 2. szeregu)"); return end
    E.ustaw("zTylu", v)
    E.info("leczenie tylko z 2. szeregu: " .. (v and "wl" or "wyl - rzucam tez z pierwszego"))
    return
  end
  -- lazik exp wesprzyj [s] | wl | wyl  -  "wesprzyj najemnika", gdy stoje
  -- bez celu (03.10.2026). Bez argumentu: co jest ustawione.
  if slowo == "wesprzyj" then
    local r = txt.norm(reszta)
    local n = tonumber(r)
    local v = wlwyl(r)
    if r == "" then
      E.info("wesprzyj: " .. (E.ust.wesprzyj > 0
             and ("'" .. E.KOMENDA_WESPRZYJ .. "' zaraz, gdy moj cel ucieknie, i po "
                  .. math.max(E.WESPRZYJ_MIN_S, E.ust.wesprzyj) .. " s bez mojego ciosu")
             or "wyl") .. "   [lazik exp wesprzyj [s] | wl | wyl]")
      return
    end
    if n == nil and v == nil then
      E.blad("lazik exp wesprzyj [sekundy]  (po tylu s bez mojego ciosu wysylam '" .. E.KOMENDA_WESPRZYJ
             .. "'; 0 = wyl);  lazik exp wesprzyj wl|wyl")
      return
    end
    if v == false then n = 0
    elseif v == true then n = (E.ust.wesprzyj > 0) and E.ust.wesprzyj or E.DOMYSLNE.wesprzyj end
    n = math.max(0, math.min(120, math.floor(n)))
    local przyciete = n > 0 and n < E.WESPRZYJ_MIN_S
    if przyciete then n = E.WESPRZYJ_MIN_S end
    E.ustaw("wesprzyj", n)
    E.info(n == 0 and ("wesprzyj: wyl - nie wysylam '" .. E.KOMENDA_WESPRZYJ .. "', nawet gdy stoje bez celu")
           or ("wesprzyj: '" .. E.KOMENDA_WESPRZYJ .. "' zaraz, gdy moj cel ucieknie, i po " .. n
               .. " s bez mojego ciosu" .. (przyciete and ("  (najmniej " .. E.WESPRZYJ_MIN_S
               .. " s - krocej wysylalbym w srodku zwyklej walki)") or "")))
    return
  end
  if slowo == "wsparcie" or slowo == "boss" or slowo == "obszar" then
    local v = wlwyl(reszta)
    if v == nil then E.blad("lazik exp " .. slowo .. " wl|wyl"); return end
    E.ustaw(slowo, v)
    E.info(slowo .. ": " .. (v and "wl" or "wyl"))
    return
  end
  if slowo == "progi" then
    local a, b = reszta:match("^(%d+)%s+(%d+)$")
    if not a then E.blad("lazik exp progi [walka] [stop], np. lazik exp progi 10 5 "
                         .. "(walke zaczynam od 10/13, stop przy 5/13)"); return end
    E.ustaw("hpWalka", tonumber(a)); E.ustaw("hpStop", tonumber(b))
    E.info("progi: walke zaczynam od " .. a .. "/13, stop przy " .. b .. "/13")
    return
  end
  -- LIMIT CELOW: domyslnie NA OBSZAR, w ktorym stoje (zgloszenie 28.09.2026 -
  -- "sa expowiska gdzie mozemy bic 8 wrogow, a sa takie gdzie 1 czy 2 to max").
  -- "wszedzie [n]" ustawia limit ogolny, "-" kasuje wpis obszaru.
  if slowo == "makscelow" then
    local arg2 = txt.norm(reszta)
    if arg2 == "" then return E.pokazLimity() end
    local ogolny = arg2:match("^wszedzie%s*(.*)$") or arg2:match("^ogolnie%s*(.*)$")
    if ogolny then
      local n = tonumber(ogolny)
      if not n then E.blad("lazik exp makscelow wszedzie [liczba] (0 = bez limitu)"); return end
      E.ustaw("maksCelow", math.max(0, math.floor(n)))
      E.info("limit celow WSZEDZIE (gdzie obszar nie ma swojego): "
             .. (E.ust.maksCelow > 0 and E.ust.maksCelow or "bez limitu"))
      return
    end
    if arg2 == "-" or arg2 == "usun" or arg2 == "domyslnie" then return E.ustawLimit(-1) end
    local n = tonumber(arg2)
    if not n then
      E.blad("lazik exp makscelow [liczba] - limit dla TEGO obszaru;  ... wszedzie [liczba] - ogolny;"
             .. "  ... usun - z powrotem jak wszedzie;  lazik exp makscelow (bez nic) - co gdzie obowiazuje")
      return
    end
    return E.ustawLimit(math.max(0, math.floor(n)))
  end
  if slowo == "odstep" or slowo == "zasieg" or slowo == "maks" or slowo == "okazy"
     or slowo == "odwrotkrokow" or slowo == "leczmaks"
     or slowo == "manawalka" or slowo == "odwrotnajm" then
    local klucze = { odstep = "odstep", zasieg = "zasieg", maks = "maks", okazy = "okazy",
                     odwrotkrokow = "odwrotKrokow", leczmaks = "leczMaks",
                     manawalka = "manaWalka", odwrotnajm = "hpOdwrotNajm" }
    local klucz = klucze[slowo]
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp " .. slowo .. " [liczba]"); return end
    E.ustaw(klucz, math.max(0, math.floor(n)))
    E.info(slowo .. ": " .. E.ust[klucz])
    return
  end
  E.blad("nie znam: lazik exp " .. arg .. "  -  'lazik exp' pokazuje karte i komendy")
end

wl.komenda{
  komenda = "wl exp", regex = "^wl exp$", sample = "wl exp", grupa = "diagnostyka",
  opis = "diagnostyka expowiska: faza walki, co GMCP mowi o obecnych, timery, liczniki",
  code = function() E.diagnostyka() end,
}
wl.komenda{
  komenda = "wl obiekty", regex = "^wl obiekty$", sample = "wl obiekty", grupa = "diagnostyka",
  opis = "SUROWE gmcp.Objects: kto stoi w lokacji wedlug serwera i jak to odsiewam (nic nie wysyla)",
  code = function() E.pokazObiekty() end,
}

-- PODKOMENDY EXPOWISKA W indra-pomoc (zgloszenie 02.10.2026: "brakuje opcji
-- w laziku exp wlaczenie/wylaczenie magii" - a opcja byla od 29.09, tylko
-- spis pokazywal samo "lazik exp"). "lazik exp ..." obsluguje alias lazika
-- ("lazik (.+)"), wiec nie zakladamy nowego - dopisujemy wiersze pod jego
-- wpisem, zaraz za "lazik exp". Spis buduje sie od nowa przy kazdym reload.
E.PODKOMENDY = {
  { "lazik exp start [kierunek]", "rusza: chodzi po expowisku i bije moby z bialej listy (tez F10)" },
  { "lazik exp magia wl|wyl|auto", "wyl = NIC nie czaruje (ani lancy, ani leczenia); auto = lanca wg many" },
  { "lazik exp tryb sam|zaslona", "zaslona = chowam sie za najemnika (solo wykrywam sam)" },
  { "lazik exp wesprzyj [s]|wl|wyl", "gdy stoje bez celu (moj cel uciekl, 10 s bez ciosu): 'wesprzyj najemnika'" },
  { "lazik exp czekaj [s]", "ile czekac na zasadzke w pustej lokacji (tylko tam, gdzie gra je zapowiada)" },
  { "lazik exp czekaj tu wl|wyl", "czekac na zasadzki w tym regionie czy nie (karta: lazik exp czekaj)" },
  { "lazik exp cele [+/-gatunek]", "co wolno bic w tym obszarze" },
  { "lazik exp makscelow [n]", "najwiecej celow w lokacji dla tego obszaru (wiecej = omijam)" },
  { "lazik exp lecz [n]", "lecze najemnika od tej kondycji (11 = dwie kreski); solo - siebie po walce" },
  { "lazik exp odwrot wl|wyl", "przy niskiej kondycji wychodze z walki, lecze sie i wracam" },
  { "lazik exp odstep [min]", "po ilu minutach wracac do wyczyszczonej lokacji (0 = jedno przejscie)" },
}
function E.dopiszDoSpisu()
  for _, k in ipairs(wl.komendy or {}) do
    if k.komenda == "lazik" and type(k.podkomendy) == "table" then
      local gdzie = #k.podkomendy + 1
      for i, p in ipairs(k.podkomendy) do
        if p[1] == "lazik exp" then gdzie = i + 1 end
        if p[1] == E.PODKOMENDY[1][1] then return false end   -- juz dopisane
      end
      for i, p in ipairs(E.PODKOMENDY) do table.insert(k.podkomendy, gdzie + i - 1, p) end
      return true
    end
  end
  return false
end
E.dopiszDoSpisu()

-- Klawisz F10 = wlacz/wylacz expienie (F9 zostaje "stop" calego lazika).
-- F10 i F11 sa wolne: w profilu F1/F2 to pomoc paczki, F5/F6/F8 kondycja
-- i stan, F12 przerwanie speedwalka, F9 stop lazika.
local klawisz = {
  path = "/nowe/exp/klawisz", name = "exp F10 start-stop", active = true,
  keyCode = 0x01000030 + 9, keyModifier = 0,
  code = function()
    if E.stan.aktywny or L.stan.aktywny then E.stop() else E.start("") end
  end,
}
if wl.checkConflicts(klawisz) then wl.key(klawisz) end

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Wszystkie tylko CZYTAJA linie i notuja stan; komendy wysyla maszyna
-- (E.puls, E.atak, E.zaslon) ze swoich timerow. Dlatego obserwator = true:
-- stary zestaw ma na tych liniach swoje triggery (Twoj "kosztownosci" na
-- "Zabiles" zbiera lup, paczka liczy zgony i rysuje okienka) - i ma tak
-- zostac. Zaden z naszych triggerow nie wysyla nic do gry.

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Potwierdzenie ataku. "Atakujesz A, B i C." (470) / "Tak, tak." (29).
trigger{
  path = "/nowe/exp/atak-przyjety", name = "exp-atak-przyjety", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Atakujesz ([^.]+)\\." },
    { "regex", "^[> ]*Tak, tak\\.$" },
    { "regex", "^[> ]*Tak, tak, robisz co mozesz\\.$" },
  },
  sample = "Atakujesz wytatuowanego doswiadczonego hobgoblina, przebieglego chudego hobgoblina i okrutnego dojrzalego hobgoblina.",
  code = function() E.atakPrzyjety(matches[2]) end,
}
-- ODMOWY NA "gzabij wszystkich" - obie zmierzone, obie dotad wygladaly na cisze.
-- "Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie."
-- 21 razy w logach, w dwoch imionach (Gorzom, Brumb), wiec imie z grupy.
trigger{
  path = "/nowe/exp/atak-to-najemnik", name = "exp-atak-to-najemnik", active = true,
  patterns = { { "regex", "^[> ]*Chcesz zaatakowac ([^?]+)\\?!\\?! Przeciez jestescie razem w jednej druzynie\\.$" } },
  sample = "Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie.",
  code = function() E.atakToNajemnik(matches[2]) end,
}
-- "Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby
-- zaatakowac kogos innego." - 712 razy w logach.
trigger{
  path = "/nowe/exp/atak-za-szybko", name = "exp-atak-za-szybko", active = true,
  patterns = { { "regex", "^[> ]*Spokojnie\\.\\.\\. walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego\\.$" } },
  sample = "Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego.",
  code = function() E.atakZaSzybko() end,
}
-- Gra sama wziela nastepny cel po trupie (828 razy).
trigger{
  path = "/nowe/exp/nowy-cel", name = "exp-nowy-cel", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Koncentrujesz sie na walce z ([^.]+)\\." } },
  sample = "Koncentrujesz sie na walce z przebieglym chudym hobgoblinem.",
  code = function() E.nowyCel(matches[2]) end,
}
-- Zabicie: moje (825) i druzyny (250). Te same dwa wzorce, co podpowiedz
-- zbrojowni i dziennik bossow - wszystkie trzy tylko czytaja.
trigger{
  path = "/nowe/exp/zabity", name = "exp-zabity", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zabiles ([^.]+)\\." } },
  sample = "Zabiles wytatuowanego doswiadczonego hobgoblina.",
  code = function() E.zabity(matches[2], "ja") end,
}
trigger{
  path = "/nowe/exp/zabity-druzyna", name = "exp-zabity-druzyna", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][a-z]+) zabil ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabila ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabilo ([^.]+)\\." },
  },
  sample = "Gorzom zabil czerwonookiego wychudzonego hobgoblina.",
  code = function() E.zabity(matches[3], matches[2]) end,
}
-- SMIERC NAJEMNIKA (27.09.2026 - Gorzom zginal przy 12 hobgoblinach).
-- Gra pisze to dwiema liniami:
--   "Gorzom osuwa sie na ziemie w agonii."
--   "Jednooki dojrzaly hobgoblin zabil Gorzoma."
-- Uwaga: wzorzec exp-zabity-druzyna ("^([A-Z][a-z]+) zabil ...") tej drugiej
-- NIE lapal, bo zabojca ma trzy slowa - dlatego modul nawet nie wiedzial,
-- ze najemnik padl. Tu zabojca moze byc czymkolwiek, a sprawdzamy OFIARE.
local function czyNasz(imie)
  local M = rawget(wl, "najemnik")
  if type(M) ~= "table" or type(M.czyZnany) ~= "function" then return false end
  imie = txt.clean(imie or "")
  if imie == "" then return false end
  local ok, czy = pcall(M.czyZnany, imie)
  if ok and czy then return true end
  -- biernik: "Gorzoma" -> "Gorzom" (tak samo robi M.imieZLinii)
  local rdzen = imie:match("^(.-)a$")
  if rdzen and #rdzen >= 3 then
    local ok2, czy2 = pcall(M.czyZnany, rdzen)
    if ok2 and czy2 then return true end
  end
  return false
end

trigger{
  path = "/nowe/exp/najemnik-zginal", name = "exp-najemnik-zginal", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(.+) zabil ([A-Z][a-z]+)\\.$" } },
  sample = "Jednooki dojrzaly hobgoblin zabil Gorzoma.",
  code = function()
    if czyNasz(matches[3]) then E.najemnikZginal(matches[3], txt.clean(matches[2] or "")) end
  end,
}
trigger{
  path = "/nowe/exp/najemnik-agonia", name = "exp-najemnik-agonia", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*([A-Z][a-z]+) osuwa sie na ziemie w agonii\\.$" } },
  sample = "Gorzom osuwa sie na ziemie w agonii.",
  code = function()
    if czyNasz(matches[2]) then E.najemnikZginal(matches[2], nil) end
  end,
}
-- Mob zwial: "X uciekl ci." (134) / "X w panice wybiega na Y." (87, takze
-- o najemniku - dlatego rozdzielone).
trigger{
  path = "/nowe/exp/uciekl", name = "exp-uciekl", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([^.]+) uciekl ci\\." },
    { "regex", "^[> ]*([^.]+) uciekla ci\\." },
    { "regex", "^[> ]*([^.]+) ucieklo ci\\." },
  },
  sample = "Czerwonooki chudy hobgoblin uciekl ci.",
  -- "ci" = uciekl MNIE: to moj cel (03.10.2026 - po tym stoje bezczynnie,
  -- E.pilnujWsparcia). Paczka ma na tej linii trigger "gonienie" - rysuje
  -- strzalke, niczego nie wysyla.
  code = function() E.uciekl(matches[2], true) end,
}
-- WSPARCIE NAJEMNIKA (03.10.2026). "Twoj cel zniknal z pola widzenia." -
-- 30 razy w logach, zawsze ta sama forma; bywa po "X uciekl ci.", bywa sama.
trigger{
  path = "/nowe/exp/cel-zniknal", name = "exp-cel-zniknal", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Twoj cel zniknal z pola widzenia\\.$" } },
  sample = "Twoj cel zniknal z pola widzenia.",
  code = function() E.celUciekl() end,
}
-- Odpowiedzi na "wesprzyj najemnika". Szablon z rozkazow /nw, ktore serwer
-- relacjonuje z punktu widzenia najemnika: "Wspierasz Indre w walce z ..."
-- (71 razy) i "Juz walczysz z ..." (222). Tamte linie stoja w oknie bramki
-- najemnika i E.wsparcieOk / E.juzWalcze je pomijaja; nasze nazwa Gorzoma.
trigger{
  path = "/nowe/exp/wspieram", name = "exp-wspieram", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wspierasz (\\S+) w walce z ([^.]+)\\.$" } },
  sample = "Wspierasz Indre w walce z dlugowlosym dojrzalym hobgoblinem.",
  code = function() E.wsparcieOk(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/exp/juz-walcze", name = "exp-juz-walcze", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Juz walczysz z ([^.]+)\\.$" } },
  sample = "Juz walczysz z przebieglym muskularnym hobgoblinem.",
  code = function() E.juzWalcze(matches[2]) end,
}
trigger{
  path = "/nowe/exp/panika-ucieczka", name = "exp-panika-ucieczka", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][^.!]+) wpada w panike!$" },
    { "regex", "^[> ]*([A-Z][^.]+) w panice wybiega na ([^.]+)\\." },
  },
  sample = "Gorzom wpada w panike!",
  code = function()
    local kto, gdzie = matches[2], matches[3]
    -- E.najemnikPanikuje samo odsiewa moby (maja przymiotniki; najemnik to
    -- jedno slowo, ktore zna bramka najemnika)
    if E.najemnikPanikuje(kto, gdzie) then return end
    -- mob: "wpada w panike" to jeszcze nie ucieczka, dopiero "wybiega na X"
    if gdzie then E.uciekl(kto) else E.liniaWalki(rawget(_G, "line") or "") end
  end,
}
-- Nowy mob w lokacji w trakcie walki (35).
trigger{
  path = "/nowe/exp/przybyl", name = "exp-przybyl", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][^.]+) przybywa z ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][^.]+) przybywa ze ([^.]+)\\." },
  },
  sample = "Zdecydowany wyniosly hobgobor przybywa z polnocnego-wschodu.",
  code = function() E.przybyl(matches[2]) end,
}
-- Szeregi: odpowiedzi na "przejdz za najemnika".
trigger{
  path = "/nowe/exp/szereg", name = "exp-szereg", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny, chowajac sie za ([^.]+)\\." },
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny\\.$" },
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny, bo z tylu nie ma miejsca\\.$" },
  },
  sample = "Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.",
  code = function() E.szeregZmieniony(txt.norm(matches[2]), matches[3]) end,
}
trigger{
  path = "/nowe/exp/zaslona-jest", name = "exp-zaslona-jest", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Alez ([^.]+) stoi przed toba\\.\\.\\." } },
  sample = "Alez Gorzom stoi przed toba...",
  code = function() E.zaslonaJuzJest() end,
}
trigger{
  path = "/nowe/exp/szereg-cooldown", name = "exp-szereg-cooldown", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Musisz sie skupic po ostatniej zmianie szeregow!$" } },
  sample = "Musisz sie skupic po ostatniej zmianie szeregow!",
  code = function() E.szeregCooldown() end,
}
-- "Alez nie masz zadnej druzyny!" - odpowiedz na "przejdz za najemnika", gdy
-- chodzisz SOLO (log 2026-10-02#08-35-07). Ta sama reakcja: brak najemnika.
trigger{
  path = "/nowe/exp/brak-najemnika", name = "exp-brak-najemnika", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Przejdz gdzie\\? Do przodu\\? Do tylu\\? Za kogo\\? Przed kogo\\?$" },
    { "regex", "^[> ]*Nie widzisz przy sobie nikogo takiego\\.$" },
    { "regex", "^[> ]*Alez nie masz zadnej druzyny!$" },
  },
  sample = "Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed kogo?",
  code = function() E.brakNajemnika(rawget(_G, "line") or (matches and matches[1])) end,
}
-- Jak mocno weszlo leczenie. "kilka ran" = trafione (w 45 logach 246 razy na
-- Gorzomie), "jedna z ran" = byla tylko jedna rana, czyli rzucone o kreske za
-- wczesnie (59 razy), "nie niosac zadnej poprawy" = cel byl zdrowy (1 raz).
-- Liczniki widac w "wl exp" - po nich poznasz, czy prog leczenia jest dobry.
trigger{
  path = "/nowe/exp/lecz-kilka", name = "exp-lecz-kilka", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wyciagasz reke nad .+zasklepia i leczy kilka ran\\.$" } },
  sample = "Wyciagasz reke nad zranione miejsce Gorzoma, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.",
  code = function() E.leczenieWynik("kilka") end,
}
trigger{
  path = "/nowe/exp/lecz-jedna", name = "exp-lecz-jedna", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wyciagasz reke nad .+zasklepia i leczy jedna z ran\\.$" } },
  sample = "Wyciagasz reke nad zranione miejsce Gorzoma, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy jedna z ran.",
  code = function() E.leczenieWynik("jedna z ran") end,
}
trigger{
  path = "/nowe/exp/lecz-nic", name = "exp-lecz-nic", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wyciagasz reke nad .+nie niosac zadnej poprawy\\.$" } },
  sample = "Wyciagasz reke nad zranionym miejscem, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore rozprasza sie jednak szybko, nie niosac zadnej poprawy.",
  code = function() E.leczenieWynik("bez poprawy") end,
}
-- "Twoja trwoga mija." (10x) - po panice mozna znowu dzialac.
trigger{
  path = "/nowe/exp/trwoga-mija", name = "exp-trwoga-mija", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Twoja trwoga mija\\.$" } },
  sample = "Twoja trwoga mija.",
  code = function()
    if E.stan.aktywny and E.stan.faza == "leczenie" then
      E.zaplanuj("lecz", 0.3, function() E.leczSie() end)
    end
  end,
}
-- "Alez jestes juz w pierwszym szeregu." (29x) - zamiana szeregow niepotrzebna.
trigger{
  path = "/nowe/exp/juz-z-przodu", name = "exp-juz-z-przodu", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Alez jestes juz w pierwszym szeregu\\.$" } },
  sample = "Alez jestes juz w pierwszym szeregu.",
  code = function()
    if not E.stan.aktywny then return end
    E.stan.walka.szereg = 1
    E.stan.walka.zaslonieta = false
  end,
}
-- ZASADZKA. Piec zdan z 64 logow, wszystkie w Morii (liczby i skutki - patrz
-- E.ZASADZKI_ZNANE). Do 02.10.2026 wzorzec znal tylko "ciezki tupot" i trolla,
-- wiec "gluchy tupot" (128 razy, najczestszy!), "metaliczny chrzest" i "tupot
-- i skrzeki" przechodzily bez echa - lazik wychodzil z lokacji tuz przed
-- atakiem. NIE obserwator: przez czekanie prowadzi do "gzabij wszystkich".
trigger{
  path = "/nowe/exp/zasadzka", name = "exp-zasadzka", active = true,
  patterns = {
    { "regex", "^[> ]*Z ciemnych korytarzy Khazad-Dum dobywa sie [a-z]+ tupot stop\\.$" },
    { "regex", "^[> ]*W ciemnosci rozlega sie metaliczny chrzest i glosny, narastajacy tupot stop\\.$" },
    { "regex", "^[> ]*Slyszysz glosny tupot i skrzeki, a po chwili z ciemnosci wylania sie zgraja" },
    { "regex", "^[> ]*Z cienia wylania sie wielka, barczysta postac" },
  },
  sample = "Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.",
  code = function() E.zasadzka(rawget(_G, "line")) end,
}
-- LISTA CZAROW AUTOMATYCZNYCH. Trzy odpowiedzi gry, przepisane z logow
-- 28-29.09.2026 (59 x "czysc", 48 x wypis listy, 10 x "juz masz"). Czytamy je
-- takze wtedy, gdy gracz wpisze "mustaw" z reki - dzieki temu modul wie, co
-- jest na liscie, i "mustaw czysc" da sie odwrocic bez zgadywania.
trigger{
  path = "/nowe/exp/magia-lista", name = "exp-magia-lista", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Aktualna liste czarow do automatycznego rzucania:$" } },
  sample = "Aktualna liste czarow do automatycznego rzucania:",
  code = function() E.magiaListaStart() end,
}
-- Wiersze listy (" -- swietlista lanca") zbiera catch-all w E.liniaGry:
-- konczy je pierwsza linia, ktora nie jest wpisem, a samo "-- cos" jest za
-- pospolite, zeby zakladac na nie osobny trigger.
trigger{
  path = "/nowe/exp/magia-czysc", name = "exp-magia-czysc", active = true, obserwator = true,
  -- Tylko ta jedna forma - 59 razy w trzech logach. Drugiego brzmienia
  -- ("lista jest juz pusta") gra w nich nie powiedziala ani razu, wiec go
  -- nie zgadujemy.
  patterns = { { "regex", "^[> ]*Czyscisz liste czarow do automatycznego rzucania\\.$" } },
  sample = "Czyscisz liste czarow do automatycznego rzucania.",
  code = function() E.magiaWyczyszczona() end,
}
trigger{
  path = "/nowe/exp/magia-juz-jest", name = "exp-magia-juz-jest", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Juz masz taki czar na liscie\\.$" } },
  sample = "Juz masz taki czar na liscie.",
  code = function() E.stan.magiaStan = "wl" end,
}
-- Cooldowny modlitw - do leczenia najemnika.
trigger{
  path = "/nowe/exp/modlitwa-wolna", name = "exp-modlitwa-wolna", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy (.+)\\.$" } },
  sample = "Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie ciezkich ran.",
  code = function()
    if txt.norm(matches[2] or ""):find("leczenie", 1, true) then E.modlitwaWolna(true) end
  end,
}
trigger{
  path = "/nowe/exp/modlitwa-czekaj", name = "exp-modlitwa-czekaj", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy\\.$" } },
  sample = "Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy.",
  code = function() E.modlitwaWolna(false) end,
}
trigger{
  path = "/nowe/exp/skupienie-wolne", name = "exp-skupienie-wolne", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa\\.$" },
    { "regex", "^[> ]*Twoj umysl osiagnal juz stan naboznego skupienia niezbednego do modlitwy\\.$" },
  },
  sample = "Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.",
  code = function() E.skupienieWolne(true) end,
}
trigger{
  path = "/nowe/exp/skupienie-czekaj", name = "exp-skupienie-czekaj", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon\\.$" } },
  sample = "W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon.",
  code = function() E.skupienieWolne(false) end,
}
-- Kazda linia: cisza po ostatnim trupie. "^" lapie wszystko - rejestrowane
-- wprost, jak podajnik blokow i licznik ciszy lazika.
wl.remember("triggers", tempRegexTrigger("^", function()
  E.liniaGry(rawget(_G, "line"))
end))

-- ===========================================================================
-- GMCP: kazda zmiana obiektow w lokacji przyspiesza decyzje
-- ===========================================================================

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Objects.Data", function()
    local S = E.stan
    if not S.aktywny then return end
    -- Czekamy na odrodzenie: zmiana obecnych = ktos przyszedl (albo odszedl).
    -- Patrzymy od razu, nie dopiero przy nastepnym pulsie czekania.
    if S.faza == "odrodzenie" then
      E.zaplanuj("odrodzenie", 0.6, E.pilnujOdrodzenia)
      return
    end
    S.walka.ostatniaLinia = teraz()
    E.pobudka(0.6)
  end))
end

-- ===========================================================================
-- Start modulu
-- ===========================================================================

E.wczytajLokacje()

end
