-- ---------------------------------------------------------------------------
-- modules/lowiectwo.lua - OPRAWIANIE CIAL, JEDNA KOMENDA NA RAZ.
--
-- PO CO
--   Uzytkownik (26.09.2026) o pomysle: "to co umiemy znalezc w ciele i co
--   mozemy wyciac/wyrwac zalezy od umiejetnosci. a umiejetnosc rosnie wraz
--   z tym ile nowych cial nowych gatunkow potniemy i powycinamy, 1 cialo na
--   typ nie wystarczy. gra nawet informuje ze um lekko rosnie jak juz
--   odkryjemy wystarczajaco z danego gatunku."
--   Dlatego ten modul NIE zamyka wiedzy o gatunku. Kazde "nie ma niczego
--   takiego" jest w bazie ZE ZNACZNIKIEM CZASU UMIEJETNOSCI (patrz EPOKA)
--   i sam przestaje obowiazywac, gdy umiejetnosc podskoczy albo gdy od
--   ostatniej proby minelo dosc cial tego gatunku.
--
-- CO BYLO DO TEJ PORY (i dlaczego to bolalo)
--   W profilu siedzi alias /low - 24 komendy "wytnij X z ciala" plus
--   "przeszukaj cialo" - i AKTYWNY trigger "lowca" (substring "Wycinasz",
--   komenda /low), ktory po kazdym udanym ciosie wysyla cala serie od nowa.
--   Wycinanie jest CZYNNOSCIA CZASOWA, wiec z 25 komend zawsze wychodzi
--   jedna: pierwsza, ktora ma co ciac. Reszta dostaje "W ciele X nie ma
--   niczego takiego." albo "W tej chwili wykonujesz inna czynnosc".
--   W logu 2026-09-26#20-35-49: 44 przebiegi /low = ~1100 komend do serwera,
--   z czego 35 wyciec i 8 przeszukan. Dwa dalsze triggery profilu
--   ("w ciele nie ma", "wykonujesz inna czynnosc") istnialy tylko po to, by
--   deleteLine() sprzatnal ten zgielk z ekranu - dlatego w logu widac po
--   JEDNEJ takiej linii na przebieg, a nie po dziewieciu.
--
--   Ten modul wysyla JEDNA komende i czeka na odpowiedz. Dzieki temu
--   dowiaduje sie po kolei, co w tym gatunku jest - a to jest jedyna rzecz,
--   ktorej gracz nie widzi, gdy seria leci na oslep.
--
-- CO PRZEJMUJE Z PROFILU (usypiane przy ladowaniu, nie kasowane)
--   "lowca"          - bo WYSYLA /low; dwa silniki na jedno cialo to chaos.
--   "w ciele nie ma" - bo kasuje z ekranu wlasnie te linie, z ktorych sie
--                      uczymy. Z jedna komenda na raz nie ma czego zagluszac.
--   "wykonujesz inna czynnosc" zostaje: pierwsze wystapienie zawsze puszcza,
--   a tylko ono nas interesuje.
--   Trwale wylaczenie w profilu: tools/profil_wylacz_przejete.py (Mudlet
--   zamkniety).
--
-- ODPOWIEDZI GRY (przepisane z 41 logow; liczby = wystapienia)
--   Zaczynasz sprawnie wycinac <czesc> z ciala <mob>.          46   przyjete
--   Wycinasz <rzecz> z ciala <mob>.                            56   udalo sie
--   W ciele <mob> nie ma niczego takiego.                      37   tej czesci
--                                                                  tu (juz) nie ma
--   W tej chwili wykonujesz inna czynnosc. Przerwij ja ...           jestesmy
--                                                                  w polowie ciecia
--   Nie mozesz tego tak po prostu wyrwac. Uzyj noza, ...        5   to odpowiedz
--       na "wyrwij" z /low - my zawsze wysylamy "wytnij", wiec nie powinna padac
--   Zaczynasz przeszukiwac cialo <mob>.                        20   (w 64 logach: 79)
--   Nie udalo ci sie znalezc niczego interesujacego.           20   puste cialo (64 x)
--   Po dokladnym przeszukaniu ciala stwierdzasz, ze ...              lista czesci (12 x)
--   - patrz "NAJPIERW PRZESZUKANIE" nizej
--   Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie.  3
--
--   TA SAMA CZESC WYCHODZI KILKA RAZY. Jedna strzyga dala trzy zeby i dwie
--   lopatki (log 2026-09-17#19-56-45, fiz. 1245-1315), wiec po kazdym
--   "Wycinasz" powtarzamy TE SAMA czesc, a dopiero "nie ma niczego takiego"
--   przenosi nas do nastepnej.
--
-- NAJPIERW PRZESZUKANIE (zgloszenie 02.10.2026: "zrob branie listy
-- z wyszukanych czesci cial do wyrwania lub wyciecia, ale zawsze wycinaj bez
-- wyrywania"). Gra MOWI, co jeszcze jest w ciele:
--   Zaczynasz przeszukiwac cialo krzywozebego pobliznionego hobgoblina.
--   Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac
--   lub wyciac dwie rzepki oraz upuscic troche krwi.
-- 12 takich list w logach 29.09 - KAZDA po tym, jak modul skonczyl swoja
-- kolejke prob, i KAZDA z czesciami, ktorych modul nie probowal (mial je za
-- "pudlo" po innych cialach tego gatunku - a co jest w ciele, rozni sie od
-- ciala do ciala). Gracz wycinal je potem recznie ("wytnij rzepke z ciala"),
-- raz probowal "wyrwij lopatke" ("Nie mozesz tego tak po prostu wyrwac. Uzyj
-- noza...") i raz liczby mnogiej "wytnij kosci" ("nie ma niczego takiego") -
-- dziala tylko "wytnij kosc". Dlatego: "przeszukaj <cialo>" na poczatku,
-- z listy - zawsze "wytnij" i zawsze POJEDYNCZA (L.CZESCI), tyle razy, ile
-- gra podala. "Nie udalo ci sie znalezc niczego interesujacego." znaczy
-- "pusto": 64 razy w logach i ANI RAZU po nim nie wyszlo nic z tego ciala
-- (17 razy na ciele nietknietym - te same, na ktorych stary /low dostal na
-- kazda czesc "nie ma"). Krew ("upuscic troche krwi") to nie ciecie - pomijamy.
-- Czesci, ktore gatunek oddaje, a ktorych zadna lista jeszcze nie wymienila
-- (oko, serce, mieso, skora...), sprawdzamy po liscie wprost: nie wiemy, czy
-- przeszukanie je w ogole zglasza (L.zaufane uczy sie z kazdej listy).
-- "lowiectwo przeszukuj wyl" = dawne proby czesc po czesci, bez przeszukania.
-- (Linia "Nie udalo ci sie..." jest tez odpowiedzia na "szukaj <nieznane
-- ziolo>" - rozdziela je faza: lowiectwo reaguje tylko, gdy samo szuka.)
--
-- W WALCE NIE OPRAWIAMY (02.10.2026)
--   Wycinanie to czynnosc czasowa: w jej trakcie gra odbija kazda inna -
--   ruch, atak i LECZENIE najemnika ("W tej chwili wykonujesz inna
--   czynnosc"). Tryb auto dostaje sygnal ("Rytual ten podziala tylko na ciala
--   humanoidow.") po PIERWSZYM trupie, czyli zwykle w srodku walki z reszta
--   stada. Dlatego: w walce sygnal tylko odkladamy (L.czeka) i zaczynamy, gdy
--   nikt nas juz nie bije; walka, ktora wybuchnie w trakcie oprawiania,
--   wstrzymuje je (L.wstrzymaj) do konca. Lazik pyta L.zajete() przed kazdym
--   ruchem - tak dostaje czas na oprawianie, zanim pojdzie dalej (zgloszenie:
--   "lazik exp z wlaczonym lowiectwem auto nie przewiduje czasu na lowiectwo").
--
-- EPOKA UMIEJETNOSCI
--   Gra nie podaje liczby: "umiejetnosci" mowi tylko "lowiectwo: poprawnie,
--   podnosi osiagniecia minimalnie" - jedno slowo, ktore nie drgnelo ani raz
--   przy trzech awansach. Liczymy wiec SAMI: kazde "Czujesz ze twoje
--   umiejetnosci w lowieniu dzikich zwierzat poprawily sie." podnosi licznik
--   epoki. Pudlo zapisane w epoce starszej niz biezaca jest niewazne -
--   probujemy jeszcze raz.
--
-- W grze:  lowiectwo, lowiectwo [gatunek], lowiectwo tnij (ctrl+L),
--          lowiectwo stop, lowiectwo auto|przeszukuj wl|wyl,
--          lowiectwo czesc +[co]|-[co],  wl lowiectwo
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/lowiectwo.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/lowiectwo.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.lup, "modules/lowiectwo.lua wymaga wl.lup (modules/wiedza/lup.lua)")
assert(wl.widok, "modules/lowiectwo.lua wymaga wl.widok (modules/wiedza/widok.lua)")

local L = {}
wl.lowiectwo = L

local txt, W, lup = wl.txt, wl.widok, wl.lup
local T = W.tablica

-- ===========================================================================
-- Stale
-- ===========================================================================

-- Czesci w bierniku, dokladnie jak w aliasie /low gracza i w tej samej
-- kolejnosci (on ustawil je od najcenniejszych). Zdjete: powtorzona
-- "lopatke" i wariant "wyrwij czaszke" (gra odpowiada na niego "Nie mozesz
-- tego tak po prostu wyrwac. Uzyj noza, albo czegos w tym stylu...").
L.CZESCI = {
  "skore", "mieso", "nerke", "ucho", "serce", "kiel", "czaszke", "zab",
  "lapke", "igielke", "kosc", "pioro", "oko", "lopatke", "nos", "skalp",
  "rzepke", "paznokiec", "odnoze", "gruczol", "skrzydlo", "pancerz",
}

-- ===========================================================================
-- Odkladanie lupu: /om
-- ===========================================================================
-- Liczba mnoga KAZDEJ czesci. Odkladamy zawsze WSZYSTKIE sztuki naraz, a gra
-- chce wtedy mnogiej ("odloz uszy"), podczas gdy wycinanie mowi pojedyncza
-- ("wytnij ucho z ciala"). Formy przepisane co do znaku z dwoch zrodel:
--   * alias gracza /sak (snapshot profilu 2026-09-28#23-31-01) - komplet nazw,
--   * jego wlasne komendy z logow: "odloz czaszki", "odloz kly", "odloz uszy",
--     "odloz zeby", "odloz lopatki", "odloz rzepki", "odloz serca",
--     "odloz miesa" - czyli gra te formy przyjmuje.
-- Reguly tu nie ma i byc nie moze: ucho->uszy, oko->oczy, kiel->kly,
-- zab->zeby sa nieregularne. Nowa czesc = nowy wpis (lowiectwo mnoga ...).
L.MNOGA = {
  skore = "skory",      mieso = "miesa",      nerke = "nerki",
  ucho = "uszy",        serce = "serca",      kiel = "kly",
  czaszke = "czaszki",  zab = "zeby",         lapke = "lapki",
  igielke = "igielki",  kosc = "kosci",       pioro = "piora",
  oko = "oczy",         lopatke = "lopatki",  nos = "nosy",
  skalp = "skalpy",     rzepke = "rzepki",    paznokiec = "paznokcie",
  odnoze = "odnoza",    gruczol = "gruczoly", skrzydlo = "skrzydla",
  pancerz = "pancerze",
}

L.PRZESZUKAJ = "przeszukaj cialo"

-- Dopelniacz liczby mnogiej - forma po "piec" ("piec paznokci") i po
-- liczebnikach zbiorowych ("dwoje uszu"). Z logow: "paznokci", "uszu"; reszta
-- wedlug tej samej gramatyki - sluzy WYLACZNIE do rozpoznania czesci w liscie
-- przeszukania, wiec zla forma niczego nie psuje (czesc trafi do "nie znam").
L.DOPELNIACZ = {
  skore = "skor",       mieso = "mies",       nerke = "nerek",
  ucho = "uszu",        serce = "serc",       kiel = "klow",
  czaszke = "czaszek",  zab = "zebow",        lapke = "lapek",
  igielke = "igielek",  kosc = "kosci",       pioro = "pior",
  oko = "oczu",         lopatke = "lopatek",  nos = "nosow",
  skalp = "skalpow",    rzepke = "rzepek",    paznokiec = "paznokci",
  odnoze = "odnozy",    gruczol = "gruczolow", skrzydlo = "skrzydel",
  pancerz = "pancerzy",
}
-- Liczebniki zbiorowe ("dwoje uszu") - lup.ilosc zna tylko zwykle.
L.ZBIOROWE = { dwoje = 2, troje = 3, czworo = 4, piecioro = 5, szescioro = 6 }
-- Czesci, ktore przeszukanie JUZ wymienialo - z 12 list w logach 29.09.2026.
-- Kazda nowa lista dopisuje swoje (trwale, ustawienie "zaufane").
L.PRZESZUKANIE_ZNA = { "czaszke", "ucho", "rzepke", "nerke", "paznokiec", "lopatke", "kosc", "zab" }
-- Cialo w BIERNIKU, do "przeszukaj": "ob drugie cialo" -> "Jest to cialo
-- prostonosego zielonowlosego orka." (forma z logu, dwa razy; "trzecie" raz).
L.PORZADKOWE_B = { "", "drugie", "trzecie", "czwarte", "piate", "szoste", "siodme", "osme" }

L.ODPOWIEDZ_S   = 4.0   -- ile czekac na odpowiedz na "wytnij ..."
L.WYCINANIE_S   = 15.0  -- ile czekac na "Wycinasz ..." po "Zaczynasz sprawnie wycinac"
L.ODSTEP_S      = 0.4   -- odstep miedzy komendami (gra i tak jest w czynnosci czasowej)
L.ZAJETY_S      = 2.5   -- "W tej chwili wykonujesz inna czynnosc" -> ponow po
L.ZAJETY_PROB   = 4     -- tyle razy najwyzej
L.PONOW_CIAL    = 5     -- pudlo z tej samej epoki probujemy znowu po tylu cialach gatunku
L.MAKS_CZESCI   = 60    -- bezpiecznik: tyle najwyzej wyciec z jednego ciala
L.PO_WALCE_S    = 2.0   -- co tyle sprawdzamy, czy walka sie skonczyla (oprawianie czeka)
L.CZEKA_MAKS_S  = 600   -- dluzej nie czekamy na koniec walki - oprawianie przepada

-- Wiedza z 41 logow gracza (11-26.09.2026) - to, co GRA JUZ POTWIERDZILA
-- wycieciem. Trafia do bazy raz, przy pierwszym ladowaniu, zeby modul nie
-- kazal odkrywac od zera tego, co gracz ma juz w rekach. Klucz gatunku
-- liczy wl.lup.gatunek z nazwy moba w dopelniaczu ("jaguara" -> "jaguar",
-- "strzygi" -> "strzyg", "zombiego" -> "zombieg").
L.ZNANE = {
  { gatunek = "jaguar",   nazwa = "jaguar",     czesci = { skore = 3, mieso = 3, serce = 1, kiel = 2, czaszke = 1, oko = 2, ucho = 2, zab = 6 } },
  { gatunek = "lampart",  nazwa = "lampart",    czesci = { skore = 2, mieso = 2, serce = 1, oko = 2, ucho = 2 } },
  { gatunek = "pum",      nazwa = "puma",       czesci = { skore = 1, mieso = 1, czaszke = 1, oko = 2 } },
  { gatunek = "ocelot",   nazwa = "ocelot",     czesci = { skore = 1, mieso = 1, serce = 1 } },
  { gatunek = "strzyg",   nazwa = "strzyga",    czesci = { lopatke = 4, zab = 3, rzepke = 4, czaszke = 1 } },
  { gatunek = "ghoul",    nazwa = "ghoul",      czesci = { czaszke = 1, rzepke = 2, zab = 5 } },
  { gatunek = "zombieg",  nazwa = "zombie",     czesci = { czaszke = 1, rzepke = 2 } },
  { gatunek = "kosciej",  nazwa = "kosciej",    czesci = { lopatke = 2 } },
  { gatunek = "pajeczyc", nazwa = "pajeczyca",  czesci = { czaszke = 1 } },
  { gatunek = "pajak",    nazwa = "pajak",      czesci = { mieso = 1 } },
  { gatunek = "jaszczur", nazwa = "jaszczur",   czesci = { skore = 1 } },
}

-- ===========================================================================
-- Baza
-- ===========================================================================
-- Trzy tabele w jednej bazie - WYLACZNIE przez wl.baza.otworz (gole
-- db:create na tej samej nazwie zabiera schemat poprzednim tabelom;
-- CLAUDE.md, "Pulapki API Mudleta").

local czesci = wl.baza.otworz{
  nazwa = "wllowiectwo", tabela = "czesci",
  pola = { gatunek = "", czesc = "", udane = 0, pudel = 0,
           epokaProby = 0, cialProby = 0, epokaUdane = 0, rzecz = "", kiedy = wl.baza.CZAS },
  klucz = { "gatunek", "czesc" },
  indeks = { "gatunek" },
}
local gatunki = wl.baza.otworz{
  nazwa = "wllowiectwo", tabela = "gatunki",
  pola = { gatunek = "", nazwa = "", cial = 0, wyciete = 0, kiedy = wl.baza.CZAS },
  klucz = { "gatunek" },
}
local ustawienia = wl.baza.otworz{
  nazwa = "wllowiectwo", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
L.czesci, L.gatunki, L.ustawienia = czesci, gatunki, ustawienia

local function ust(klucz, domyslna)
  local w = ustawienia:jeden{ klucz = klucz }
  if w and w.wartosc ~= "" then return w.wartosc end
  return domyslna
end
local function ustaw(klucz, wartosc)
  ustawienia:zapisz{ klucz = klucz, wartosc = tostring(wartosc) }
end

L.ust = {
  auto = ust("auto", "0") == "1",
  -- Od 02.10.2026 domyslnie WLACZONE: przeszukanie na poczatku i ciecie tylko
  -- tego, co gra wymieni (naglowek, "NAJPIERW PRZESZUKANIE").
  przeszukuj = ust("przeszukuj", "1") == "1",
}
L.epoka = tonumber(ust("epoka", "0")) or 0
L.licznik = { cial = 0, wyciete = 0, pudel = 0, nowych = 0, awansow = 0, komend = 0 , przebiegow = 0,
              przeszukan = 0, zListy = 0, sprawdzonych = 0, pustych = 0 }

-- Czesci, ktore przeszukanie zglasza (patrz L.PRZESZUKANIE_ZNA). Czesc spoza
-- tego zbioru sprawdzamy po liscie wprost, jesli gatunek ja oddaje.
L.zaufane = {}
for _, c in ipairs(L.PRZESZUKANIE_ZNA) do L.zaufane[c] = true end
for c in tostring(ust("zaufane", "")):gmatch("[^,]+") do L.zaufane[c] = true end

-- Przeszukanie wymienilo te czesci - od teraz mu w nich ufamy (zapis tylko,
-- gdy doszla nowa - kazdy zapis to commit bazy).
function L.zaufajPrzeszukaniu(czesci)
  local nowa = false
  for _, x in ipairs(czesci or {}) do
    if not L.zaufane[x.czesc] then L.zaufane[x.czesc] = true; nowa = true end
  end
  if nowa then
    local lista = {}
    for c in pairs(L.zaufane) do lista[#lista + 1] = c end
    table.sort(lista)
    ustaw("zaufane", table.concat(lista, ","))
  end
  return nowa
end

local function teraz() return os.time() end

local function prefiks()
  return "\n" .. W.kb("ozdoba") .. "(lowiectwo)<reset> "
end
local function info(tekst) cecho(prefiks() .. tekst .. "\n") end
local function blad(tekst) cecho(prefiks() .. W.kb("zle") .. tekst .. "<reset>\n") end
local function cicho(tekst) cecho(prefiks() .. W.kb("drugoplan") .. tekst .. "<reset>\n") end

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  L.licznik.komend = L.licznik.komend + 1
  f(komenda, false)
  return true
end
L.wyslij = wyslij     -- podmieniane w testach

-- Timery: jeden na nazwe, stary nigdy nie odpala (ten sam wzor co w laziku).
local timery = {}
function L.zaplanuj(nazwa, sekundy, fn)
  L.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return nil end
  local id
  id = t(sekundy, function()
    if timery[nazwa] ~= id then return end
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end
function L.skasuj(nazwa)
  local id = timery[nazwa]
  if not id then return false end
  timery[nazwa] = nil
  local k = rawget(_G, "killTimer")
  if type(k) == "function" then pcall(k, tostring(id)) end
  return true
end
L.timery = timery

-- ===========================================================================
-- Wiedza: co z ktorego gatunku wychodzi
-- ===========================================================================

function L.wpisCzesci(gatunek, czesc)
  return czesci:jeden{ gatunek = gatunek, czesc = czesc }
end

function L.wpisGatunku(gatunek)
  return gatunki:jeden{ gatunek = gatunek }
end

-- Gatunek musi miec wiersz, zeby pokazal sie w spisie - nawet gdy poznalismy
-- go biernie (gracz cial starym /low, a my tylko patrzylismy).
function L.dopiszGatunek(gatunek, mob)
  if gatunek == "" then return nil end
  local g = L.wpisGatunku(gatunek)
  if g then return g end
  local nazwa = mob and (txt.clean(mob):match("(%S+)%s*$") or gatunek) or gatunek
  gatunki:zapisz{ gatunek = gatunek, nazwa = nazwa, cial = 0, wyciete = 0 }
  return L.wpisGatunku(gatunek)
end

function L.cialGatunku(gatunek)
  local g = L.wpisGatunku(gatunek)
  return g and (tonumber(g.cial) or 0) or 0
end

-- Zasiew z logow - raz na baze, i to LENIWIE: kazdy wiersz to osobny commit
-- (fsync) bazy Mudleta, wiec nie robimy 40 zapisow przy kazdym "reload",
-- tylko przy pierwszym uzyciu modulu.
function L.zasiej()
  if L.zasianych then return 0 end
  if ust("zasiane", "") == "1" then L.zasianych = 0; return 0 end
  local ile = 0
  for _, w in ipairs(L.ZNANE) do
    gatunki:zapisz{ gatunek = w.gatunek, nazwa = w.nazwa, cial = 0, wyciete = 0 }
    for czesc, n in pairs(w.czesci) do
      czesci:zapisz{ gatunek = w.gatunek, czesc = czesc, udane = n, pudel = 0,
                     epokaProby = 0, cialProby = 0, epokaUdane = 0, rzecz = "" }
      ile = ile + 1
    end
  end
  ustaw("zasiane", "1")
  L.zasianych = ile
  return ile
end

-- Ile gatunkow oddaje te czesc (do kolejnosci prob w nieznanym gatunku).
function L.popularnosc()
  local out = {}
  for _, w in ipairs(czesci:wszystko()) do
    if (tonumber(w.udane) or 0) > 0 then out[w.czesc] = (out[w.czesc] or 0) + 1 end
  end
  return out
end

-- KOLEJNOSC PROB dla gatunku. Zwraca liste { czesc, powod, udane } - i to
-- jest cale serce modulu, bo tu mieszka uwaga uzytkownika o umiejetnosci.
--
--   1. "pewne"   - ta czesc JUZ z tego gatunku wyszla (wiecej wyciec wyzej)
--   2. "nowe"    - nigdy tu nie probowana (czesci czeste u innych gatunkow wyzej)
--   3. "awans"   - pudlo, ale w STARSZEJ epoce umiejetnosci: od tamtej proby
--                  umiejetnosc podskoczyla, wiec moze teraz sie uda
--   4. "ponowka" - pudlo z tej epoki, ale od tamtej proby przeszlo
--                  L.PONOW_CIAL cial tego gatunku (umiejetnosc rosnie tez
--                  bez komunikatu - "1 cialo na typ nie wystarczy")
--   pomijane     - pudlo z tej epoki i swieze
function L.kolejkaDla(gatunek)
  local cial = L.cialGatunku(gatunek)
  local pop = L.popularnosc()
  local kolejnosc = {}
  for i, c in ipairs(L.CZESCI) do kolejnosc[c] = i end
  local pewne, nowe, awans, ponowka = {}, {}, {}, {}
  for _, c in ipairs(L.CZESCI) do
    local w = L.wpisCzesci(gatunek, c)
    local udane = w and (tonumber(w.udane) or 0) or 0
    local pudel = w and (tonumber(w.pudel) or 0) or 0
    local epokaProby = w and (tonumber(w.epokaProby) or 0) or 0
    local cialProby = w and (tonumber(w.cialProby) or 0) or 0
    if udane > 0 then
      pewne[#pewne + 1] = { czesc = c, powod = "pewne", udane = udane }
    elseif pudel == 0 then
      nowe[#nowe + 1] = { czesc = c, powod = "nowe", udane = 0, pop = pop[c] or 0 }
    elseif epokaProby < L.epoka then
      awans[#awans + 1] = { czesc = c, powod = "awans", udane = 0 }
    elseif (cial - cialProby) >= L.PONOW_CIAL then
      ponowka[#ponowka + 1] = { czesc = c, powod = "ponowka", udane = 0 }
    end
  end
  table.sort(pewne, function(a, b)
    if a.udane ~= b.udane then return a.udane > b.udane end
    return kolejnosc[a.czesc] < kolejnosc[b.czesc]
  end)
  table.sort(nowe, function(a, b)
    if a.pop ~= b.pop then return a.pop > b.pop end
    return kolejnosc[a.czesc] < kolejnosc[b.czesc]
  end)
  local out = {}
  for _, g in ipairs({ pewne, nowe, awans, ponowka }) do
    for _, x in ipairs(g) do out[#out + 1] = x end
  end
  return out
end

-- Czesci, o ktorych w tym gatunku nic nie wiemy (do postepu i do karty).
function L.nieznane(gatunek)
  local n = 0
  for _, c in ipairs(L.CZESCI) do
    local w = L.wpisCzesci(gatunek, c)
    if not w or ((tonumber(w.udane) or 0) == 0 and (tonumber(w.pudel) or 0) == 0) then n = n + 1 end
  end
  return n
end

function L.zapiszUdane(gatunek, czesc, rzecz)
  local w = L.wpisCzesci(gatunek, czesc) or {}
  local nowa = (tonumber(w.udane) or 0) == 0
  czesci:zapisz{ gatunek = gatunek, czesc = czesc,
                 udane = (tonumber(w.udane) or 0) + 1, pudel = tonumber(w.pudel) or 0,
                 epokaProby = L.epoka, cialProby = L.cialGatunku(gatunek),
                 epokaUdane = L.epoka, rzecz = txt.clean(rzecz or w.rzecz or "") }
  if nowa then L.licznik.nowych = L.licznik.nowych + 1 end
  return nowa
end

function L.zapiszPudlo(gatunek, czesc)
  local w = L.wpisCzesci(gatunek, czesc) or {}
  czesci:zapisz{ gatunek = gatunek, czesc = czesc,
                 udane = tonumber(w.udane) or 0, pudel = (tonumber(w.pudel) or 0) + 1,
                 epokaProby = L.epoka, cialProby = L.cialGatunku(gatunek),
                 epokaUdane = tonumber(w.epokaUdane) or 0, rzecz = w.rzecz or "" }
end

-- "Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie."
-- Od tej chwili kazde wczesniejsze pudlo jest tylko domyslem - probujemy
-- wszystkiego od nowa.
function L.awans()
  L.epoka = L.epoka + 1
  ustaw("epoka", L.epoka)
  L.licznik.awansow = L.licznik.awansow + 1
  local S = L.stan
  if S.aktywny and S.gatunek ~= "" then
    -- w trakcie oprawiania: dolozmy pominiete czesci na koniec kolejki
    S.kolejka = L.kolejkaDla(S.gatunek)
    S.i = math.min(S.i, #S.kolejka)
  end
  info(W.kb("dobrze") .. "umiejetnosc lowiectwa w gore<reset> (epoka " .. L.epoka
       .. ") - to, co dotad nie wychodzilo, probuje od nowa")
  return L.epoka
end

-- ===========================================================================
-- Stan oprawiania
-- ===========================================================================

L.stan = {
  aktywny = false,
  gatunek = "", nazwa = "", mob = "",
  kolejka = {}, i = 0,
  czesc = "",          -- czesc, na ktora czekamy
  faza = "",           -- "wysylka" | "ciecie" | "przeszukanie"
  prob = 0,            -- ile razy odbilo sie o "zajety"
  wyciete = {},        -- czesc -> ile w TYM ciele
  ile = 0,
  od = 0,
  cialo = 1,           -- ktore cialo w lokacji oprawiamy (1 = ostatnio zabite)
  wszystkie = false,   -- po skonczeniu tego ciala brac sie za nastepne
  zrobione = {},       -- znormalizowane nazwy cial juz obrobionych w tej lokacji
  pominiete = 0,       -- ile cial przeskoczylismy (bo juz zrobione)
}

-- ===========================================================================
-- Cialo po ciele: adresowanie i rejestr lokacji
-- ===========================================================================
-- Zgloszenie 29.09.2026: "moge ciac z jednego ciala tylko, tego ktore zabilem
-- jako ostatnie". Zmierzone na logu 2026-09-29#20-20-36: przy trzech trupach
-- w lokacji gole "wytnij ... z ciala" trafialo w ZABITEGO NAJPOZNIEJ - czyli
-- swieze cialo staje na poczatku listy, tak samo jak swiezo wziety przedmiot
-- (patrz sloiki, S.przesunWGore). W tym samym logu 49 z 60 cial wyszlo
-- nietknietych.
-- Do pozostalych gra pozwala siegnac liczebnikiem porzadkowym: "wez miecz
-- z drugiego ciala" -> "Bierzesz wysluzony masywny miecz z ciala prostonosego
-- zielonowlosego orka." (trzy takie pary w logach; forma potwierdzona
-- odpowiedzia gry). Wyzsze liczebniki sa tworzone ta sama regula co w sloikach.
L.PORZADKOWE = { "", "drugiego", "trzeciego", "czwartego", "piatego",
                 "szostego", "siodmego", "osmego" }
L.MAKS_CIAL = #L.PORZADKOWE

-- "z ciala" / "z drugiego ciala" / "z trzeciego ciala" ...
function L.adresCiala(nr)
  local p = L.PORZADKOWE[nr or 1]
  if p == nil then return nil end
  if p == "" then return "z ciala" end
  return "z " .. p .. " ciala"
end

-- To samo cialo w bierniku, do "przeszukaj": "cialo" / "drugie cialo" / ...
function L.cialoBiernik(nr)
  local p = L.PORZADKOWE_B[nr or 1]
  if p == nil then return nil end
  if p == "" then return "cialo" end
  return p .. " cialo"
end

-- ===========================================================================
-- Przeszukanie: co JESZCZE jest w ciele (naglowek, "NAJPIERW PRZESZUKANIE")
-- ===========================================================================

-- Jedna pozycja listy -> czesc z L.CZESCI (biernik pojedynczej, czyli forma do
-- "wytnij") i ile sztuk. "dwie rzepki" -> rzepke, 2;  "piec paznokci" ->
-- paznokiec, 5;  "dwoje uszu" -> ucho, 2;  "czaszke" -> czaszke, 1.
-- Nieznana -> nil, ile, slowo (bez liczebnika).
function L.czescZFrazy(fraza)
  local f = txt.norm(fraza or "")
  local ile, nazwa
  local pierwsze, ogon = f:match("^(%S+)%s+(.+)$")
  if pierwsze and L.ZBIOROWE[pierwsze] then
    ile, nazwa = L.ZBIOROWE[pierwsze], ogon
  else
    ile, nazwa = lup.ilosc(f)
  end
  ile = ile or 1
  nazwa = txt.trim(nazwa or "")
  for _, c in ipairs(L.CZESCI) do
    if nazwa == c or nazwa == L.MNOGA[c] or nazwa == L.DOPELNIACZ[c] then return c, ile end
  end
  return nil, ile, nazwa
end

-- "Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac
--  lub wyciac dwie kosci, dwie lopatki i dwie nerki oraz upuscic troche krwi."
-- -> { {czesc="kosc", ile=2}, {czesc="lopatke", ile=2}, {czesc="nerke", ile=2} },
--    lista fraz, ktorych nie znamy. nil, gdy to nie ta linia.
function L.rozbierzPrzeszukanie(linia)
  local reszta = txt.clean(linia or ""):match("stwierdzasz, ze moglbys sprobowac%s+(.-)%.?$")
  if not reszta then return nil end
  -- krew to nie ciecie ("upuscic troche krwi") - odcinamy ja razem z "oraz"
  reszta = reszta:gsub("%s*oraz%s+upuscic.*$", "")
  if reszta:find("^upuscic") then reszta = "" end
  reszta = reszta:gsub("^wyrwac lub wyciac%s*", ""):gsub("^wyciac lub wyrwac%s*", "")
  reszta = reszta:gsub("^wyciac%s+", ""):gsub("^wyrwac%s+", "")
  local czesci, nieznane = {}, {}
  if txt.trim(reszta) == "" then return czesci, nieznane end
  for _, fraza in ipairs(lup.rozdziel(reszta)) do
    local c, ile, slowo = L.czescZFrazy(fraza)
    if c then
      czesci[#czesci + 1] = { czesc = c, ile = ile }
    else
      nieznane[#nieznane + 1] = { fraza = txt.trim(fraza), slowo = slowo, ile = ile }
    end
  end
  return czesci, nieznane
end

-- Kolejka ciala z listy przeszukania: najpierw to, co gra wymienila (tyle
-- sztuk, ile podala), potem "sprawdzam" - czesci, ktore TEN gatunek juz
-- oddawal, a ktorych zadna lista jeszcze nie wymienila (L.zaufane): nie wiemy,
-- czy przeszukanie je zglasza, a jedno "nie ma" kosztuje ulamek sekundy.
function L.kolejkaZPrzeszukania(czesci, gatunek)
  local out, jest = {}, {}
  for _, x in ipairs(czesci or {}) do
    if not jest[x.czesc] then
      out[#out + 1] = { czesc = x.czesc, powod = "przeszukanie", udane = 0, ile = x.ile }
      jest[x.czesc] = true
    end
  end
  if gatunek and gatunek ~= "" then
    for _, w in ipairs(L.kolejkaDla(gatunek)) do
      if w.powod == "pewne" and not jest[w.czesc] and not L.zaufane[w.czesc] then
        out[#out + 1] = { czesc = w.czesc, powod = "sprawdzam", udane = w.udane }
        jest[w.czesc] = true
      end
    end
  end
  return out
end

-- Rejestr cial w BIEZACEJ lokacji. Najswiezsze jest pierwsze - tak jak widzi
-- je gra. Trzymamy same nazwy, bo tylko one wracaja w odpowiedziach.
L.trupy = {}

function L.nowaLokacja()
  L.trupy = {}
  L.stan.zrobione = {}
  -- oprawianie odlozone do konca walki dotyczylo cial z TAMTEJ lokacji
  if L.czeka then L.czeka = nil; L.skasuj("po-walce") end
  return true
end

function L.trupPrzybyl(mob)
  mob = txt.clean(mob or "")
  if mob == "" then return false end
  table.insert(L.trupy, 1, mob)               -- swieze cialo na poczatek
  if #L.trupy > L.MAKS_CIAL * 2 then table.remove(L.trupy) end
  return true
end

-- Cialo znika: pogrzeb ("Wonnymi olejkami nacierasz cialo X rownoczesnie...")
-- albo rozklad ("Cialo X rozklada sie, ..."). Oba podaja nazwe, wiec nie
-- musimy zgadywac, ktore to bylo.
function L.trupZniknal(mob)
  mob = txt.norm(mob or "")
  if mob == "" then return false end
  for i, t in ipairs(L.trupy) do
    if lup.toSamo(t, mob) or txt.norm(t) == mob then table.remove(L.trupy, i); return true end
  end
  return false
end

function L.iloscCial() return #L.trupy end

local function wyczyscTimery()
  L.skasuj("odpowiedz"); L.skasuj("ciecie"); L.skasuj("krok"); L.skasuj("zajety")
end

-- To cialo juz obrobilismy w tej lokacji. Znaczy to, ze lista przesunela sie
-- pod nami - najczesciej przez pogrzeb (alias gracza '/zsk zskpogrzeb cialo'
-- zabiera cialo nr 1; w logach 622 udane rytualy). Nie marnujemy na nie
-- kolejnych komend, tylko siegamy po nastepny liczebnik.
function L.pomincJesliZrobione(mob)
  local S = L.stan
  if not S.wszystkie then return false end
  local klucz = txt.norm(txt.clean(mob or ""))
  if klucz == "" or not S.zrobione[klucz] then return false end
  wyczyscTimery()
  S.pominiete = (S.pominiete or 0) + 1
  cicho("to cialo juz obrobilem - biore nastepne")
  if S.cialo >= L.MAKS_CIAL then
    S.aktywny = false
    L.podsumujLokacje()
    return true
  end
  S.cialo = S.cialo + 1
  L.zaplanuj("krok", L.ODSTEP_S, function() L.zacznijCialo() end)
  return true
end

-- Nowe cialo: gatunek policzony, kolejka zbudowana.
-- 'zachowaj' = kolejka pochodzi z przeszukania TEGO ciala - nie budujemy jej
-- od nowa z wiedzy o gatunku (inaczej lista z gry przepadlaby przy pierwszej
-- odpowiedzi, ktora nazwie cialo).
function L.nowaTusza(mob, zachowaj)
  local S = L.stan
  S.mob = txt.clean(mob or "")
  S.gatunek = lup.gatunek(S.mob)
  local g = L.wpisGatunku(S.gatunek)
  S.nazwa = (g and g.nazwa ~= "" and g.nazwa) or (S.mob:match("(%S+)%s*$") or S.gatunek)
  L.obserwacja = nil
  gatunki:zapisz{ gatunek = S.gatunek, nazwa = S.nazwa,
                  cial = (g and (tonumber(g.cial) or 0) or 0) + 1,
                  wyciete = g and (tonumber(g.wyciete) or 0) or 0 }
  L.licznik.cial = L.licznik.cial + 1
  if zachowaj then return S end
  S.kolejka = L.kolejkaDla(S.gatunek)
  S.i = 0
  S.wyciete = {}
  S.ile = 0
  return S
end

-- Start. 'mob' opcjonalny - gdy go nie znamy, poznamy go z pierwszej
-- odpowiedzi gry ("Zaczynasz sprawnie wycinac skore z ciala <mob>").
function L.tnij(mob, opcje)
  L.zasiej()
  local S = L.stan
  opcje = opcje or {}
  if S.aktywny then blad("juz oprawiam (" .. (S.nazwa ~= "" and S.nazwa or "cialo") .. ") - 'lowiectwo stop' przerywa"); return false end
  -- reczne "tnij" (ctrl+L) zastepuje oprawianie odlozone do konca walki
  if L.czeka then L.czeka = nil; L.skasuj("po-walce") end
  S.aktywny = true
  S.od = teraz()
  S.prob = 0
  S.cialo = opcje.cialo or 1
  S.wszystkie = opcje.wszystkie and true or false
  -- wznowienie po walce (L.wstrzymaj): ciala obrobione przed nia pomijamy
  S.zrobione = opcje.zrobione or {}
  S.pominiete = 0
  L.licznik.przebiegow = (L.licznik.przebiegow or 0) + 1
  if mob and txt.clean(mob) ~= "" then
    S.przeszukane = false
    L.nowaTusza(mob)
    if L.ust.przeszukuj then
      cicho("oprawiam " .. S.nazwa .. ": najpierw przeszukanie")
      return L.przeszukaj()
    end
    cicho("oprawiam " .. S.nazwa .. ": " .. #S.kolejka .. " czesci do sprawdzenia")
    return L.nastepna()
  end
  if S.wszystkie then
    local ile = L.iloscCial()
    cicho("oprawiam po kolei" .. (ile > 0 and (" " .. ile .. " cial z tej lokacji") or " wszystkie ciala tutaj"))
  elseif S.cialo > 1 then
    cicho("oprawiam " .. S.cialo .. ". cialo (" .. tostring(L.adresCiala(S.cialo)) .. ")")
  end
  return L.zacznijCialo()
end

-- Poczatek pracy nad JEDNYM cialem. Gatunku jeszcze nie znamy - poznamy go
-- z pierwszej odpowiedzi gry, bo kazda z nich nazywa cialo po imieniu.
function L.zacznijCialo()
  local S = L.stan
  S.mob, S.gatunek, S.nazwa = "", "", ""
  S.kolejka, S.i, S.wyciete, S.ile = {}, 0, {}, 0
  S.prob = 0
  S.przeszukane = false
  -- najpierw pytamy gre, co jest w tym ciele (naglowek, "NAJPIERW PRZESZUKANIE")
  if L.ust.przeszukuj then return L.przeszukaj() end
  for _, c in ipairs(L.CZESCI) do S.kolejka[#S.kolejka + 1] = { czesc = c, powod = "nowe", udane = 0 } end
  return L.nastepna()
end

-- Kolejna czesc z kolejki. Zwraca true, gdy cos poszlo do gry.
function L.nastepna()
  local S = L.stan
  if not S.aktywny then return false end
  if S.ile >= L.MAKS_CZESCI then return L.koniec("bezpiecznik: " .. L.MAKS_CZESCI .. " wyciec z jednego ciala") end
  S.i = S.i + 1
  local wpis = S.kolejka[S.i]
  if not wpis then
    return L.koniec(S.przeszukane and "lista z przeszukania wycieta" or "koniec listy czesci")
  end
  S.czesc = wpis.czesc
  S.faza = "wysylka"
  S.prob = 0
  wyslij("wytnij " .. S.czesc .. " " .. (L.adresCiala(S.cialo) or "z ciala"))
  L.zaplanuj("odpowiedz", L.ODPOWIEDZ_S, function() L.bezOdpowiedzi() end)
  return true
end

-- Ta sama czesc jeszcze raz (strzyga dala trzy zeby z jednego ciala).
function L.jeszczeRaz()
  local S = L.stan
  if not S.aktywny then return false end
  S.faza = "wysylka"
  S.prob = 0
  wyslij("wytnij " .. S.czesc .. " " .. (L.adresCiala(S.cialo) or "z ciala"))
  L.zaplanuj("odpowiedz", L.ODPOWIEDZ_S, function() L.bezOdpowiedzi() end)
  return true
end

-- PRZESZUKANIE NA POCZATKU CIALA. Faza "szukam": czekamy na "Zaczynasz
-- przeszukiwac cialo X." (nazywa cialo - stad gatunek), a potem na wynik:
-- liste (L.przeszukanieWynik) albo "Nie udalo ci sie..." (pusto).
function L.przeszukaj()
  local S = L.stan
  if not S.aktywny then return false end
  S.faza = "szukam"
  S.czesc = ""
  wyslij("przeszukaj " .. (L.cialoBiernik(S.cialo) or "cialo"))
  L.zaplanuj("odpowiedz", L.ODPOWIEDZ_S, function() L.przeszukanieBezOdpowiedzi() end)
  return true
end

-- "Zaczynasz przeszukiwac cialo X." - przeszukanie trwa (czynnosc czasowa).
function L.przeszukujeStart(mob)
  local S = L.stan
  if not S.aktywny or S.faza ~= "szukam" then return false end
  L.skasuj("odpowiedz"); L.skasuj("zajety")
  mob = txt.clean(mob or "")
  if mob ~= "" and lup.gatunek(mob) ~= S.gatunek then
    if L.pomincJesliZrobione(mob) then return true end
    L.nowaTusza(mob)
  end
  S.faza = "szukam-trwa"
  L.zaplanuj("ciecie", L.WYCINANIE_S, function() L.przeszukanieBezOdpowiedzi() end)
  return true
end

-- Wynik przeszukania. 'linia' = "Po dokladnym przeszukaniu ..."; nil =
-- "Nie udalo ci sie znalezc niczego interesujacego." (pusto). Liste z gry
-- zapamietujemy (L.zaufane) takze wtedy, gdy przeszukal gracz - z reki.
function L.przeszukanieWynik(linia)
  local S = L.stan
  local czesci, nieznane = {}, {}
  if linia then
    czesci, nieznane = L.rozbierzPrzeszukanie(linia)
    if not czesci then return false end
    L.zaufajPrzeszukaniu(czesci)
  end
  if not S.aktywny or (S.faza ~= "szukam" and S.faza ~= "szukam-trwa") then return false end
  wyczyscTimery()
  L.licznik.przeszukan = (L.licznik.przeszukan or 0) + 1
  S.przeszukane = true
  S.kolejka = L.kolejkaZPrzeszukania(czesci, S.gatunek)
  S.i = 0
  -- Czesc, ktorej nie znamy, ale gra podala ja bez liczebnika: to juz jest
  -- biernik pojedynczej ("wytnij <to> z ciala") - probujemy. Z liczebnikiem
  -- formy pojedynczej nie zgadujemy - mowimy i czekamy na wpis gracza.
  for _, n in ipairs(nieznane) do
    if n.ile == 1 and n.slowo and n.slowo ~= "" and not n.slowo:find("%s") then
      table.insert(S.kolejka, 1, { czesc = n.slowo, powod = "przeszukanie", udane = 0, ile = 1 })
    end
    blad("przeszukanie wymienilo '" .. n.fraza .. "' - nie znam tej czesci"
         .. ((n.ile == 1) and " (probuje wprost)" or "; dopisz ja: lowiectwo czesc +[forma] i lowiectwo mnoga"))
  end
  local zListy = 0
  for _, w in ipairs(S.kolejka) do if w.powod == "przeszukanie" then zListy = zListy + 1 end end
  if zListy == 0 then L.licznik.pustych = (L.licznik.pustych or 0) + 1 end
  if #S.kolejka == 0 then
    return L.koniec(linia and "przeszukane - nic do wyciecia" or "przeszukane - pusto")
  end
  local opis = {}
  for _, w in ipairs(S.kolejka) do
    if w.powod == "przeszukanie" then opis[#opis + 1] = w.czesc .. ((w.ile or 1) > 1 and (" x" .. w.ile) or "") end
  end
  local sprawdzam = #S.kolejka - zListy
  cicho((S.nazwa ~= "" and S.nazwa or "cialo") .. ": "
        .. (#opis > 0 and ("w ciele " .. table.concat(opis, ", ")) or "przeszukanie nic nie wymienilo")
        .. (sprawdzam > 0 and ("; sprawdzam jeszcze " .. sprawdzam .. " znanych z tego gatunku") or ""))
  L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
  return true
end

-- Gra nie odpowiedziala na "przeszukaj" (albo nie skonczyla). Jak przy
-- "wytnij": brak odpowiedzi przy kolejnym liczebniku = koniec stosu; przy
-- pierwszym - wracamy do dawnych prob czesc po czesci, zeby nie zostawic ciala.
function L.przeszukanieBezOdpowiedzi()
  local S = L.stan
  if not S.aktywny or (S.faza ~= "szukam" and S.faza ~= "szukam-trwa") then return false end
  wyczyscTimery()
  if S.faza == "szukam" and S.gatunek == "" and S.cialo > 1 then
    S.aktywny = false
    S.faza = ""
    L.podsumujLokacje()
    return true
  end
  cicho("przeszukanie bez odpowiedzi - probuje czesc po czesci")
  S.przeszukane = false
  if S.gatunek ~= "" then
    S.kolejka = L.kolejkaDla(S.gatunek)
  else
    S.kolejka = {}
    for _, c in ipairs(L.CZESCI) do S.kolejka[#S.kolejka + 1] = { czesc = c, powod = "nowe", udane = 0 } end
  end
  S.i = 0
  L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
  return true
end

-- Gra milczy. NIE liczymy tego jako pudla - cisza nie jest wiedza o gatunku
-- (moze zagluszyl ja inny skrypt, moze nie ma tu ciala).
function L.bezOdpowiedzi()
  local S = L.stan
  if not S.aktywny then return false end
  if S.gatunek == "" then
    -- Gatunku nie poznalismy, czyli gra nie powiedziala o tym ciele NIC.
    -- Przy kolejnym liczebniku to normalny koniec stosu (gra zwykle mowi
    -- wtedy "Nie ma tu niczego takiego.", ale gdy milczy - wniosek ten sam),
    -- a nie blad. Blad jest tylko wtedy, gdy nie odpowiedziala na PIERWSZE.
    if S.cialo > 1 then
      S.aktywny = false
      S.faza = ""
      L.podsumujLokacje()
      return true
    end
    return L.stop("gra nie odpowiedziala na 'wytnij " .. S.czesc .. " "
                  .. (L.adresCiala(S.cialo) or "z ciala") .. "' - nie ma tu ciala?")
  end
  L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
  return true
end

function L.koniec(powod)
  local S = L.stan
  wyczyscTimery()
  S.faza = ""
  if S.nazwa ~= "" then S.zrobione[txt.norm(S.mob ~= "" and S.mob or S.nazwa)] = true end
  L.podsumujCialo(powod)
  -- Nastepne cialo w tej samej lokacji. Konca listy NIE zgadujemy z licznika
  -- zabic (pogrzeby i rozklad zabieraja ciala spod reki) - mowi go gra:
  -- "Nie ma tu niczego takiego." na kolejny liczebnik. Patrz L.niemaCiala.
  if S.wszystkie and S.cialo < L.MAKS_CIAL then
    S.cialo = S.cialo + 1
    L.zaplanuj("krok", L.ODSTEP_S, function() L.zacznijCialo() end)
    return true
  end
  S.aktywny = false
  if S.wszystkie then L.podsumujLokacje() end
  return true
end

-- Gra nie zna takiego ciala - czyli przeszlismy caly stos. To jest naturalny
-- koniec pracy w lokacji; "Nie ma tu niczego takiego." pada tez, gdy cial
-- nie ma wcale (150 wystapien w logach, zawsze o brakujacym obiekcie).
function L.niemaCiala()
  local S = L.stan
  if not S.aktywny or (S.faza ~= "wysylka" and S.faza ~= "szukam") then return false end
  wyczyscTimery()
  S.aktywny = false
  S.faza = ""
  if S.cialo <= 1 then
    cicho("nie ma tu ciala do oprawienia")
  else
    L.podsumujLokacje()
  end
  return true
end

function L.podsumujLokacje()
  local S = L.stan
  local ile = S.cialo - 1 - (S.pominiete or 0)
  if ile < 0 then ile = 0 end
  cicho("koniec lokacji: cial obrobionych " .. ile
        .. (S.pominiete > 0 and (", pominietych " .. S.pominiete .. " (juz zrobione)") or "")
        .. ", lacznie wyciec " .. (L.licznik.wyciete or 0) .. " w tej sesji")
  return true
end

function L.podsumujCialo(powod)
  local S = L.stan
  local lista = {}
  for c, n in pairs(S.wyciete) do lista[#lista + 1] = c .. (n > 1 and (" x" .. n) or "") end
  table.sort(lista)
  local nazwa = S.nazwa ~= "" and S.nazwa or "cialo"
  if #lista == 0 then
    cicho(nazwa .. ": nic nie wyszlo (" .. tostring(powod) .. ")")
  else
    info(W.kb("dobrze") .. nazwa .. ": " .. S.ile .. " szt.<reset>  " .. table.concat(lista, ", ")
         .. W.kb("drugoplan") .. "   nieznanych czesci jeszcze " .. L.nieznane(S.gatunek)
         .. "; miesa i skory schowa ctrl+M<reset>")
  end
  return true
end

function L.stop(powod)
  local S = L.stan
  wyczyscTimery()
  local czekalo = L.czeka ~= nil
  L.czeka = nil
  L.skasuj("po-walce")
  if not S.aktywny then
    if czekalo then cicho("odlozone oprawianie odwolane: " .. tostring(powod)) end
    return czekalo
  end
  S.aktywny = false
  S.faza = ""
  blad("przerwane: " .. tostring(powod))
  return true
end

-- ===========================================================================
-- W walce nie oprawiamy (naglowek, "W WALCE NIE OPRAWIAMY")
-- ===========================================================================

-- Czy trwa walka. Pytamy modul expowiska: jego faza (bije, ucieka, leczy sie,
-- dolecza po walce) albo GMCP - ktos, czyj attack_num wskazuje na mnie albo
-- na druzyne (E.wrogowie dziala takze przy wylaczonym expowisku). Bez modulu
-- expowiska nie wiemy nic - i wtedy, jak dawniej, nie czekamy.
function L.wWalce()
  local E = rawget(wl, "expowisko")
  if type(E) ~= "table" then return false end
  local S = E.stan
  if type(S) == "table" and S.aktywny then
    local f = S.faza
    if f == "walka" or f == "atak" or f == "odwrot" or f == "leczenie" or f == "powrot" or f == "dolecz" then
      return true
    end
  end
  if type(E.wrogowie) == "function" then
    local ok, w = pcall(E.wrogowie)
    if ok and type(w) == "table" and #w > 0 then return true end
  end
  return false
end

-- Co robimy - dla lazika, ktory przed kazdym ruchem pyta, czy postac nie jest
-- zajeta (L.czynnoscWToku w modules/lazik.lua). Drugi wynik: true, gdy
-- NAPRAWDE tniemy (a nie tylko czekamy na koniec walki).
function L.zajete()
  if L.stan.aktywny then return "oprawiam ciala", true end
  local c = L.czeka
  if c then
    if c.powod == "auto" then return "zaraz oprawiam ciala", false end
    return "czekam z oprawianiem do konca walki", false
  end
  return nil
end

-- Oprawianie odlozone: zaczniemy (albo wznowimy), gdy walka sie skonczy.
-- Takze start trybu auto poza walka idzie tedy (powod "auto", krotki odstep) -
-- dzieki temu od pierwszej chwili L.zajete() mowi lazikowi, ze zaraz tniemy.
-- (Nie mylic z L.odloz - to "/om", odkladanie wycietych czesci.)
function L.poKoncuWalki(powod, zrobione, sekundy)
  if not L.czeka then
    L.czeka = { od = teraz(), powod = tostring(powod or ""), zrobione = zrobione }
  else
    if powod == "walka" then L.czeka.powod = "walka" end
    if zrobione then L.czeka.zrobione = zrobione end
  end
  L.zaplanuj("po-walce", sekundy or L.PO_WALCE_S, function() L.poWalce() end)
  return true
end

function L.poWalce()
  local c = L.czeka
  if not c then return false end
  if L.stan.aktywny then L.czeka = nil; return false end
  if L.wWalce() then
    if teraz() - c.od > L.CZEKA_MAKS_S then
      L.czeka = nil
      cicho("walka trwa ponad " .. math.floor(L.CZEKA_MAKS_S / 60) .. " min - odpuszczam oprawianie")
      return false
    end
    L.zaplanuj("po-walce", L.PO_WALCE_S, function() L.poWalce() end)
    return false
  end
  L.czeka = nil
  if c.powod ~= "auto" then cicho("po walce - biore sie za ciala") end
  return L.tnij(nil, { wszystkie = true, zrobione = c.zrobione })
end

-- Walka wybuchla w trakcie oprawiania (wola expowisko, gdy zaczyna walke).
-- Nie wysylamy juz nic (biezace ciecie gra i tak dokonczy, a jego "Wycinasz"
-- zapisze nauka bierna), a po walce wracamy do cial, pomijajac obrobione.
function L.wstrzymaj(powod)
  local S = L.stan
  if not S.aktywny then return false end
  wyczyscTimery()
  -- Biezace cialo NIE trafia do obrobionych: jego lista nie jest skonczona,
  -- wiec po walce zaczniemy je od nowa (wyciete czesci odpowiedza wtedy
  -- szybkim "nie ma niczego takiego").
  local zrobione = S.zrobione or {}
  S.aktywny = false
  S.faza = ""
  cicho("przerywam oprawianie (" .. tostring(powod or "walka") .. ") - wroce do cial po walce")
  return L.poKoncuWalki(powod, zrobione)
end

-- ===========================================================================
-- Odpowiedzi gry
-- ===========================================================================

-- "Zaczynasz sprawnie wycinac skore z ciala zwinnej czarnej pumy."
-- Nauka BIERNA: gdy to nie my tniemy (gracz siegnal po stary /low), linia
-- "Zaczynasz sprawnie wycinac <czesc> z ciala <mob>" i tak mowi wszystko,
-- czego nam trzeba - para (gatunek, czesc). Trzymamy ja na chwile i doliczamy
-- przy nastepnym "Wycinasz".
L.obserwacja = nil
L.OBSERWACJA_S = 30

function L.przyjete(czesc, mob)
  local S = L.stan
  if not S.aktywny then
    czesc, mob = txt.clean(czesc or ""), txt.clean(mob or "")
    if czesc ~= "" and mob ~= "" then
      L.obserwacja = { gatunek = lup.gatunek(mob), czesc = czesc, mob = mob, czas = teraz() }
    end
    return false
  end
  L.skasuj("odpowiedz")
  czesc = txt.clean(czesc or "")
  mob = txt.clean(mob or "")
  -- gatunku moglismy jeszcze nie znac (start bez nazwy) albo gra przeszla
  -- na NASTEPNE cialo w lokacji - jedno i drugie poznajemy tutaj
  if mob ~= "" and lup.gatunek(mob) ~= S.gatunek then
    if L.pomincJesliZrobione(mob) then return true end
    local staryI, stara = S.i, S.czesc
    -- Lista z przeszukania nalezy do TEGO ciala: zostaje, gdy gatunku jeszcze
    -- nie znalismy; gdy gra przeszla na cialo INNEGO gatunku - juz nie.
    local zachowaj = S.przeszukane and S.gatunek == ""
    if S.przeszukane and not zachowaj then S.przeszukane = false end
    L.nowaTusza(mob, zachowaj)
    -- ustaw sie w kolejce na tej czesci, ktora wlasnie sie udaje
    for i, w in ipairs(S.kolejka) do if w.czesc == czesc then S.i = i break end end
    if S.i == 0 then S.kolejka[#S.kolejka + 1] = { czesc = czesc, powod = "nowe", udane = 0 }; S.i = #S.kolejka end
    if staryI > 0 and stara ~= "" then cicho("gra przeszla na inne cialo: " .. S.nazwa) end
  end
  if czesc ~= "" then S.czesc = czesc end
  S.faza = "ciecie"
  L.zaplanuj("ciecie", L.WYCINANIE_S, function()
    if L.stan.aktywny and L.stan.faza == "ciecie" then L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end) end
  end)
  return true
end

-- "Wycinasz krwisty kawalek miesa pumy z ciala zwinnej czarnej pumy."
function L.udane(rzecz, mob)
  local S = L.stan
  if not S.aktywny then
    -- nauka bierna: to nie nasze ciecie, ale wiemy z "Zaczynasz ...", co i z kogo
    local o = L.obserwacja
    if o and (teraz() - o.czas) <= L.OBSERWACJA_S
       and (mob == nil or lup.gatunek(txt.clean(mob)) == o.gatunek) then
      L.dopiszGatunek(o.gatunek, o.mob)
      if L.zapiszUdane(o.gatunek, o.czesc, rzecz) then
        local g = L.wpisGatunku(o.gatunek)
        info(W.kb("dobrze") .. "NOWE: " .. ((g and g.nazwa ~= "" and g.nazwa) or o.gatunek)
             .. " oddaje " .. o.czesc .. "<reset>" .. W.kb("drugoplan")
             .. "  (zapisane z Twojego ciecia)<reset>")
      end
    end
    return false
  end
  wyczyscTimery()
  if S.gatunek == "" and mob then
    if L.pomincJesliZrobione(mob) then return true end
    L.nowaTusza(mob, S.przeszukane)
  end
  local nowa = L.zapiszUdane(S.gatunek, S.czesc, rzecz)
  local g = L.wpisGatunku(S.gatunek)
  if g then gatunki:zapisz{ gatunek = g.gatunek, nazwa = g.nazwa, cial = tonumber(g.cial) or 0,
                            wyciete = (tonumber(g.wyciete) or 0) + 1 } end
  S.wyciete[S.czesc] = (S.wyciete[S.czesc] or 0) + 1
  S.ile = S.ile + 1
  L.licznik.wyciete = L.licznik.wyciete + 1
  if nowa then
    info(W.kb("dobrze") .. "NOWE: " .. S.nazwa .. " oddaje " .. S.czesc .. "<reset>"
         .. W.kb("drugoplan") .. "  (" .. txt.clean(rzecz or "") .. ")<reset>")
  end
  local wpis = S.kolejka[S.i]
  if wpis and wpis.czesc == S.czesc then
    if wpis.powod == "przeszukanie" then
      L.licznik.zListy = (L.licznik.zListy or 0) + 1
    elseif wpis.powod == "sprawdzam" and (S.wyciete[S.czesc] or 0) == 1 then
      -- Gatunek oddal czesc, o ktorej przeszukanie milczalo: przeszukanie
      -- jej nie zglasza (albo nie zawsze) - dalej bedziemy ja sprawdzac wprost.
      L.licznik.sprawdzonych = (L.licznik.sprawdzonych or 0) + 1
      cicho("przeszukanie nie wymienilo '" .. S.czesc .. "', a wyszlo - sprawdzam takie dalej")
    end
    -- Gra podala, ile sztuk jest w ciele - tyle i koniec, bez proby "na pusto".
    if wpis.ile and (S.wyciete[S.czesc] or 0) >= wpis.ile then
      L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
      return true
    end
  end
  -- ta sama czesc moze wyjsc jeszcze raz
  L.zaplanuj("krok", L.ODSTEP_S, function() L.jeszczeRaz() end)
  return true
end

-- "W ciele zwinnej czarnej pumy nie ma niczego takiego."
function L.brak(mob)
  local S = L.stan
  if not S.aktywny then return false end
  wyczyscTimery()
  if S.gatunek == "" and mob then
    if L.pomincJesliZrobione(mob) then return true end
    L.nowaTusza(mob, S.przeszukane)
  end
  -- Pudlo zapisujemy tylko wtedy, gdy ta czesc nie dala dzis NIC z tego
  -- ciala. Gdy dala, to znaczy tylko "wiecej tu nie ma" - a nie "gatunek
  -- tego nie ma", i nie wolno tym zatruc wiedzy. Po przeszukaniu pudel nie
  -- zapisujemy WCALE: brak czesci w jednym ciele nie mowi nic o gatunku (to
  -- wlasnie takie "pudla" kazaly pomijac rzepki i nerki, ktore gra wymienila).
  if (S.wyciete[S.czesc] or 0) == 0 and not S.przeszukane then
    L.zapiszPudlo(S.gatunek, S.czesc)
    L.licznik.pudel = L.licznik.pudel + 1
  end
  L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
  return true
end

-- "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co
-- chcesz." - wyslalismy za szybko; ta sama komenda jeszcze raz.
function L.zajety()
  local S = L.stan
  if not S.aktywny or (S.faza ~= "wysylka" and S.faza ~= "szukam") then return false end
  L.skasuj("odpowiedz")
  S.prob = S.prob + 1
  if S.prob > L.ZAJETY_PROB then
    return L.stop("gra zajeta " .. L.ZAJETY_PROB .. " razy pod rzad")
  end
  L.zaplanuj("zajety", L.ZAJETY_S, function()
    if not L.stan.aktywny then return end
    if L.stan.faza == "szukam" then
      wyslij("przeszukaj " .. (L.cialoBiernik(L.stan.cialo) or "cialo"))
      L.zaplanuj("odpowiedz", L.ODPOWIEDZ_S, function() L.przeszukanieBezOdpowiedzi() end)
      return
    end
    wyslij("wytnij " .. L.stan.czesc .. " " .. (L.adresCiala(L.stan.cialo) or "z ciala"))
    L.zaplanuj("odpowiedz", L.ODPOWIEDZ_S, function() L.bezOdpowiedzi() end)
  end)
  return true
end

-- "Nie mozesz tego tak po prostu wyrwac. Uzyj noza, albo czegos w tym
-- stylu..." - my zawsze wysylamy "wytnij", wiec to nie nasza linia; gdyby
-- jednak byla, idziemy dalej bez zapisywania pudla.
function L.zlyCzasownik()
  local S = L.stan
  if not S.aktywny or S.faza ~= "wysylka" then return false end
  wyczyscTimery()
  L.zaplanuj("krok", L.ODSTEP_S, function() L.nastepna() end)
  return true
end

-- "Nie udalo ci sie znalezc niczego interesujacego." po przeszukaniu = pusto
-- (64 razy w logach, ani razu nic potem nie wyszlo). Ta sama linia odpowiada
-- tez na "szukaj <nieznane ziolo>" - dlatego tylko w naszej fazie szukania.
function L.nicWCiele()
  local S = L.stan
  if not S.aktywny or (S.faza ~= "szukam" and S.faza ~= "szukam-trwa") then return false end
  return L.przeszukanieWynik(nil)
end

-- "Rytual ten podziala tylko na ciala humanoidow." - gra sama mowi, ze przed
-- nami cialo ZWIERZECIA, wiec jest co oprawiac. Sygnal dla trybu auto.
function L.nieHumanoid()
  if not L.ust.auto then return false end
  if L.stan.aktywny then return false end
  -- W walce tylko odkladamy (naglowek, "W WALCE NIE OPRAWIAMY"): wycinanie
  -- zablokowaloby leczenie najemnika i ataki do konca kazdego ciecia.
  if L.wWalce() then
    if not L.czeka or L.czeka.powod == "auto" then
      cicho("cialo zwierzecia - oprawie je, gdy skonczy sie walka")
    end
    return L.poKoncuWalki("walka")
  end
  if L.czeka then return true end          -- juz czekamy, timer "po-walce" zacznie
  return L.poKoncuWalki("auto", nil, L.ODSTEP_S)
end

-- ===========================================================================
-- Widok
-- ===========================================================================

local function nazwaGatunku(g)
  return (g.nazwa ~= "" and g.nazwa) or g.gatunek
end

-- Spis gatunkow: ile cial, ile czesci znanych, ile jeszcze nieznanych.
-- Ta ostatnia kolumna jest tu po to, o czym mowil uzytkownik: zeby bylo
-- widac, GDZIE jeszcze mozna cos odkryc (a wiec i podniesc umiejetnosc).
function L.lista()
  L.zasiej()
  local wszystkie = gatunki:wszystko()
  T.naglowek("LOWIECTWO", #wszystkie .. " gatunkow, epoka umiejetnosci " .. L.epoka)
  T.pusta()
  local k = W.kb
  -- 22 + 2 + 5 + 2 + 7 + 2 + 7 + 2 + 26 = 75 = W.WNETRZE
  T.linia(k("drugoplan") .. W.pole("gatunek", 22) .. "  " .. W.pole("cial", 5) .. "  "
          .. W.pole("czesci", 7) .. "  " .. W.pole("nieznan", 7) .. "  "
          .. W.pole("co wychodzi", 26) .. "<reset>", 75)
  local wiersze = {}
  for _, g in ipairs(wszystkie) do
    local znane, lista = 0, {}
    for _, w in ipairs(czesci:znajdz{ gatunek = g.gatunek } or {}) do
      if (tonumber(w.udane) or 0) > 0 then znane = znane + 1; lista[#lista + 1] = w.czesc end
    end
    table.sort(lista)
    wiersze[#wiersze + 1] = { nazwa = nazwaGatunku(g), cial = tonumber(g.cial) or 0,
                              znane = znane, nieznane = L.nieznane(g.gatunek),
                              co = table.concat(lista, " ") }
  end
  table.sort(wiersze, function(a, b)
    if a.znane ~= b.znane then return a.znane > b.znane end
    return txt.norm(a.nazwa) < txt.norm(b.nazwa)
  end)
  for _, r in ipairs(wiersze) do
    T.linia(k("wartosc") .. W.pole(r.nazwa, 22) .. "<reset>  "
            .. k(r.cial == 0 and "drugoplan" or "akcent") .. W.pole(tostring(r.cial), 5) .. "<reset>  "
            .. k("dobrze") .. W.pole(tostring(r.znane), 7) .. "<reset>  "
            .. k(r.nieznane > 0 and "uwaga" or "drugoplan") .. W.pole(tostring(r.nieznane), 7) .. "<reset>  "
            .. k("drugoplan") .. W.pole(r.co, 26) .. "<reset>", 75)
  end
  T.przegroda()
  T.akapit("Umiejetnosc rosnie od NOWYCH odkryc - i jedno cialo na gatunek nie "
           .. "wystarczy. Kolumna 'nieznan' mowi, ile czesci w tym gatunku jeszcze "
           .. "nie probowalem; 'cial' - ile razy go oprawialem. Najwiecej do "
           .. "zyskania tam, gdzie 'cial' male, a 'nieznan' duze.", 2, W.KB.drugoplan)
  T.pusta()
  T.linia(k("komenda") .. "  lowiectwo tnij (ctrl+L) - wszystkie ciala tutaj;  tnij [nr] - jedno<reset>", 74)
  T.stopka()
end

-- Karta jednego gatunku.
function L.karta(szukane)
  L.zasiej()
  local n = txt.norm(szukane or "")
  local trafiony
  for _, g in ipairs(gatunki:wszystko()) do
    if txt.norm(g.gatunek):find(n, 1, true) or txt.norm(g.nazwa):find(n, 1, true) then trafiony = g break end
  end
  if not trafiony then
    info("nie oprawialem jeszcze niczego takiego jak '" .. txt.clean(szukane or "") .. "' - spis: lowiectwo")
    return false
  end
  local k = W.kb
  T.naglowek(string.upper(nazwaGatunku(trafiony)), "cial " .. tostring(trafiony.cial)
             .. ", wyciec " .. tostring(trafiony.wyciete))
  T.pusta()
  local kol = L.kolejkaDla(trafiony.gatunek)
  local powody = {}
  for _, w in ipairs(kol) do powody[w.czesc] = w.powod end
  T.linia(k("drugoplan") .. W.pole("czesc", 14) .. "  " .. W.pole("wyciec", 7) .. "  "
          .. W.pole("pudel", 6) .. "  " .. W.pole("kolejka", 9) .. "  "
          .. W.pole("co z tego wychodzi", 33) .. "<reset>", 75)
  for _, c in ipairs(L.CZESCI) do
    local w = L.wpisCzesci(trafiony.gatunek, c)
    local udane = w and (tonumber(w.udane) or 0) or 0
    local pudel = w and (tonumber(w.pudel) or 0) or 0
    if udane > 0 or pudel > 0 or powody[c] then
      local powod = powody[c] or "pomijam"
      T.linia(k(udane > 0 and "wartosc" or "drugoplan") .. W.pole(c, 14) .. "<reset>  "
              .. k(udane > 0 and "dobrze" or "drugoplan") .. W.pole(udane > 0 and tostring(udane) or "-", 7) .. "<reset>  "
              .. k("drugoplan") .. W.pole(pudel > 0 and tostring(pudel) or "-", 6) .. "<reset>  "
              .. k(powod == "pewne" and "dobrze" or (powod == "pomijam" and "drugoplan" or "uwaga"))
              .. W.pole(powod, 9) .. "<reset>  "
              .. k("drugoplan") .. W.pole(w and w.rzecz or "", 33) .. "<reset>", 75)
    end
  end
  T.przegroda()
  T.akapit("'kolejka' mowi, co zrobi nastepne oprawianie: pewne = wiem, ze to "
           .. "wychodzi; nowe = nigdy tu nie probowalem; awans = probowalem i nie "
           .. "wyszlo, ale umiejetnosc od tamtej pory poszla w gore; ponowka = nie "
           .. "wyszlo, lecz minelo " .. L.PONOW_CIAL .. " cial tego gatunku; pomijam = "
           .. "nie wyszlo niedawno, przy tej samej umiejetnosci.", 2, W.KB.drugoplan)
  T.stopka()
  return true
end

-- ===========================================================================
-- /om - odloz wszystko, co wycinasz
-- ===========================================================================
-- Zgloszenie 29.09.2026: "stworz mi nowy alias /om, ktory odlozy wszystkie
-- nosy, rzepki, uszy itd. - wszystko co wycinam; jak bedziemy odkrywac nowe
-- czesci ciala to dodamy do aliasu". Dlatego lista NIE jest przepisana na
-- sztywno, tylko liczona z L.CZESCI - tej samej, wedlug ktorej tniemy.
-- Dolozenie czesci ('lowiectwo czesc +grzywe') wchodzi do /om samo.

-- Formy nauczone przez gracza ('lowiectwo mnoga X = Y') siedza w tej samej
-- tabeli ustawien, co reszta modulu - dzieki temu nowa czesc zostaje na stale.
local function wczytajOdkladanie()
  local zapis = ust("mnoga", "")
  for para in tostring(zapis):gmatch("[^;]+") do
    local c, m = para:match("^%s*(.-)%s*=%s*(.-)%s*$")
    if c and c ~= "" and m ~= "" then L.MNOGA[c] = m end
  end
end

local function zapiszMnoga()
  local pary = {}
  for c, m in pairs(L.MNOGA) do pary[#pary + 1] = c .. "=" .. m end
  table.sort(pary)
  ustaw("mnoga", table.concat(pary, ";"))
end

-- Zwraca liste komend oraz liste czesci bez znanej liczby mnogiej.
-- Kazda czesc osobno, bo gra odklada jeden rodzaj na komende, a to, czego
-- nie masz przy sobie, kwituje niegroznym "Odloz co?" (18 razy w logach).
function L.planOdkladania()
  local komendy, bezMnogiej, widziane = {}, {}, {}
  for _, c in ipairs(L.CZESCI) do
    if not widziane[c] then
      widziane[c] = true
      local mn = L.MNOGA[c]
      if not mn then bezMnogiej[#bezMnogiej + 1] = c; mn = c end
      komendy[#komendy + 1] = "odloz " .. mn
    end
  end
  return komendy, bezMnogiej
end

wczytajOdkladanie()

function L.odloz()
  local komendy, bezMnogiej = L.planOdkladania()
  for _, k in ipairs(komendy) do wyslij(k) end
  cicho("odkladam " .. #komendy .. " rodzajow czesci  (czego nie masz przy sobie, "
        .. "gra kwituje 'Odloz co?')")
  if #bezMnogiej > 0 then
    blad("nie znam liczby mnogiej: " .. table.concat(bezMnogiej, ", ")
         .. " - poszly w pojedynczej, wiec pewnie nie zadzialaly")
    info("napraw tak:  lowiectwo mnoga " .. bezMnogiej[1] .. " = " .. bezMnogiej[1] .. "y")
  end
  return true
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

function L.komenda(arg)
  arg = txt.clean(arg or "")
  local low = txt.norm(arg)
  if arg == "" then return L.lista() end

  -- lowiectwo tnij            -> wszystkie ciala w lokacji, od najswiezszego
  -- lowiectwo tnij 2          -> tylko drugie cialo
  -- lowiectwo tnij 1          -> tylko ostatnio zabite (dawne zachowanie)
  -- lowiectwo tnij wszystkie  -> to samo, co samo "tnij"
  local reszta = low:match("^tnij%s*(.*)$")
  if reszta then
    reszta = txt.trim(reszta)
    if reszta == "" or reszta == "wszystkie" or reszta == "wszystko" then
      L.tnij(nil, { wszystkie = true })
      return
    end
    local nr = tonumber(reszta)
    if nr and nr >= 1 and nr <= L.MAKS_CIAL then
      L.tnij(nil, { cialo = math.floor(nr) })
      return
    end
    blad("lowiectwo tnij  (wszystkie ciala tutaj)  albo  lowiectwo tnij [1.." .. L.MAKS_CIAL
         .. "]  (jedno; 1 = ostatnio zabite)")
    return
  end
  if low == "stop" then
    if not L.stop("na Twoje zadanie") then info("nic nie oprawiam") end
    return
  end

  local co, jak = low:match("^(auto)%s+(%a+)$")
  if not co then co, jak = low:match("^(przeszukuj)%s+(%a+)$") end
  if co then
    if jak ~= "wl" and jak ~= "wyl" then blad("lowiectwo " .. co .. " wl  albo  lowiectwo " .. co .. " wyl"); return end
    L.ust[co] = (jak == "wl")
    ustaw(co, L.ust[co] and "1" or "0")
    if co == "auto" then
      info("po 'Rytual ten podziala tylko na ciala humanoidow' oprawiam sam: "
           .. (L.ust.auto and (W.kb("dobrze") .. "wlaczone<reset>") or (W.kb("drugoplan") .. "wylaczone<reset>")))
    else
      info("najpierw '" .. L.PRZESZUKAJ .. "' i tne tylko to, co gra wymieni: "
           .. (L.ust.przeszukuj and (W.kb("dobrze") .. "wlaczone<reset>")
               or (W.kb("drugoplan") .. "wylaczone<reset> - probuje czesc po czesci, jak przed 02.10")))
    end
    return
  end

  -- lowiectwo mnoga            -> tabela form
  -- lowiectwo mnoga ucho = uszy -> nauka nowej formy
  local mnCzesc, mnForma = low:match("^mnoga%s+(.-)%s*=%s*(.+)$")
  if mnCzesc then
    mnCzesc, mnForma = txt.trim(mnCzesc), txt.trim(mnForma)
    if mnCzesc == "" or mnForma == "" then
      blad("lowiectwo mnoga [czesc] = [liczba mnoga],  np.  lowiectwo mnoga ucho = uszy")
      return
    end
    L.MNOGA[mnCzesc] = mnForma
    zapiszMnoga()
    info("liczba mnoga: " .. mnCzesc .. " -> " .. W.kb("dobrze") .. mnForma .. "<reset>"
         .. "  (uzyje jej '/om')")
    return
  end
  if low == "mnoga" then
    local brak, pary = {}, {}
    local widziane = {}
    for _, c in ipairs(L.CZESCI) do
      if not widziane[c] then
        widziane[c] = true
        if L.MNOGA[c] then
          pary[#pary + 1] = c .. " -> " .. L.MNOGA[c]
        else
          brak[#brak + 1] = c
        end
      end
    end
    info("liczba mnoga czesci (" .. #pary .. " z " .. #L.CZESCI .. "):")
    for _, w in ipairs(pary) do cicho("   " .. w) end
    if #brak > 0 then
      blad("   bez formy mnogiej: " .. table.concat(brak, ", ")
           .. "   ->  lowiectwo mnoga " .. brak[1] .. " = ...")
    end
    return
  end

  local znak, czesc = arg:match("^czesc%s*([+-])%s*(.+)$")
  if znak then
    czesc = txt.norm(czesc)
    if czesc == "" then blad("lowiectwo czesc +[co]  albo  lowiectwo czesc -[co]"); return end
    if znak == "+" then
      for _, c in ipairs(L.CZESCI) do
        if c == czesc then info("'" .. czesc .. "' juz jest na liscie"); return end
      end
      L.CZESCI[#L.CZESCI + 1] = czesc
      ustaw("czesci", table.concat(L.CZESCI, ","))
      info("dolozone do listy: " .. czesc .. " (" .. #L.CZESCI .. " czesci)")
    else
      for i, c in ipairs(L.CZESCI) do
        if c == czesc then
          table.remove(L.CZESCI, i)
          ustaw("czesci", table.concat(L.CZESCI, ","))
          info("zdjete z listy: " .. czesc .. " (" .. #L.CZESCI .. " czesci)")
          return
        end
      end
      info("'" .. czesc .. "' nie ma na liscie")
    end
    return
  end

  return L.karta(arg)
end

-- ===========================================================================
-- Rejestracja
-- ===========================================================================

-- Lista czesci moze byc zmieniona przez gracza - wczytujemy ja z bazy.
do
  local zapisane = ust("czesci", "")
  if zapisane ~= "" then
    local lista = {}
    for c in zapisane:gmatch("[^,]+") do
      c = txt.norm(c)
      if c ~= "" then lista[#lista + 1] = c end
    end
    if #lista > 0 then L.CZESCI = lista end
  end
end

-- Przejecie po profilu: "lowca" WYSYLA /low (kolizja), "w ciele nie ma"
-- kasuje z ekranu linie, z ktorych sie uczymy. Usypiamy oba na czas sesji;
-- trwale: tools/profil_wylacz_przejete.py przy zamknietym Mudlecie.
L.uspione = {}
do
  local dis = rawget(_G, "disableTrigger")
  if type(dis) == "function" then
    for _, nazwa in ipairs({ "lowca", "w ciele nie ma" }) do
      local ok = pcall(dis, nazwa)
      L.uspione[nazwa] = ok and true or false
    end
  end
end

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Wszystkie ponizsze tylko CZYTAJA linie i ustawiaja stan; komendy wysyla
-- maszyna stanow ze swoich timerow (ten sam uklad, co w laziku).
trigger{
  path = "/nowe/lowiectwo/zaczynam", name = "lowiectwo-zaczynam", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zaczynasz sprawnie wycinac (\\S+) z ciala (.+)\\.$" } },
  sample = "Zaczynasz sprawnie wycinac skore z ciala zwinnej czarnej pumy.",
  code = function() L.przyjete(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/lowiectwo/wyciete", name = "lowiectwo-wyciete", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wycinasz (.+) z ciala (.+)\\.$" } },
  sample = "Wycinasz krwisty kawalek miesa pumy z ciala zwinnej czarnej pumy.",
  code = function() L.udane(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/lowiectwo/nie-ma", name = "lowiectwo-nie-ma", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W ciele (.+) nie ma niczego takiego\\.$" } },
  sample = "W ciele zwinnej czarnej pumy nie ma niczego takiego.",
  code = function() L.brak(matches[2]) end,
}
-- REJESTR CIAL W LOKACJI (29.09.2026). Ile cial lezy pod nogami i jak sie
-- nazywaja - to pozwala pominac cialo, ktore juz obrobilismy, gdy lista
-- przesunie sie pod nami. Wszystkie trzy zrodla NAZYWAJA cialo, wiec niczego
-- nie zgadujemy.
trigger{
  path = "/nowe/lowiectwo/trup", name = "lowiectwo-trup", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*(?:[0-9]+ )?Zabiles ([^.]+)\\." },
    { "regex", "^[> ]*(?:[0-9]+ )?(?:[A-Z][a-z]+) zabil ([^.]+)\\." },
  },
  sample = "9 Zabiles dlugorekiego jednookiego splugawionego goblina.",
  code = function() L.trupPrzybyl(matches[2]) end,
}
-- Pogrzeb zabiera cialo spod reki: alias gracza '/zsk zskpogrzeb cialo' udal
-- sie 622 razy w logach. Zdanie jest dlugie i nazywa cialo w srodku.
trigger{
  path = "/nowe/lowiectwo/pogrzeb", name = "lowiectwo-pogrzeb", active = true, obserwator = true,
  patterns = { { "regex", "Wonnymi olejkami nacierasz cialo (.+?) rownoczesnie prosz" } },
  sample = "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy. Wonnymi olejkami nacierasz cialo "
           .. "silnego wstretnego splugawionego hobgoblina rownoczesnie proszac Graama by ten w swej "
           .. "laskawosci przyjal ducha wydostajacego sie z ciala silnego wstretnego splugawionego "
           .. "hobgoblina i pokazal krainy wiecznej szczesliwosci.",
  code = function() L.trupZniknal(matches[2]) end,
}
trigger{
  path = "/nowe/lowiectwo/rozklad", name = "lowiectwo-rozklad", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Cialo (.+?) rozklada sie" } },
  sample = "Cialo szybkiego wlochatego pajaka rozklada sie, pozostawiajac po sobie tylko smetne resztki.",
  code = function() L.trupZniknal(matches[2]) end,
}
-- Kolejnego ciala nie ma - naturalny koniec pracy w lokacji. "Co chcesz
-- przeszukac?" to ta sama odpowiedz na "przeszukaj" (2 x w logach, oba razy
-- z aliasu /low po walce bez ciala).
trigger{
  path = "/nowe/lowiectwo/nie-ma-ciala", name = "lowiectwo-nie-ma-ciala", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Nie ma tu niczego takiego\\.$" },
    { "regex", "^[> ]*Co chcesz przeszukac\\?$" },
  },
  sample = "Nie ma tu niczego takiego.",
  code = function() L.niemaCiala() end,
}
trigger{
  path = "/nowe/lowiectwo/zajety", name = "lowiectwo-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() L.zajety() end,
}
trigger{
  path = "/nowe/lowiectwo/zly-czasownik", name = "lowiectwo-zly-czasownik", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Nie mozesz tego tak po prostu wyrwac\\. Uzyj noza" } },
  sample = "Nie mozesz tego tak po prostu wyrwac. Uzyj noza, albo czegos w tym stylu...",
  code = function() L.zlyCzasownik() end,
}
trigger{
  path = "/nowe/lowiectwo/przeszukanie", name = "lowiectwo-przeszukanie", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Nie udalo ci sie znalezc niczego interesujacego\\.$" } },
  sample = "Nie udalo ci sie znalezc niczego interesujacego.",
  code = function() L.nicWCiele() end,
}
-- PRZESZUKANIE NA POCZATKU (02.10.2026). Start nazywa cialo (stad gatunek),
-- wynik podaje, co jeszcze w nim jest - 12 list w logach 29.09, zawsze tym
-- zdaniem. Obserwatory: komendy wysyla maszyna stanow.
trigger{
  path = "/nowe/lowiectwo/przeszukuje", name = "lowiectwo-przeszukuje", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zaczynasz przeszukiwac cialo (.+)\.$" } },
  sample = "Zaczynasz przeszukiwac cialo krzywozebego pobliznionego hobgoblina.",
  code = function() L.przeszukujeStart(matches[2]) end,
}
trigger{
  path = "/nowe/lowiectwo/przeszukanie-lista", name = "lowiectwo-przeszukanie-lista", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac " } },
  sample = "Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac lub wyciac czaszke i dwoje uszu oraz upuscic troche krwi.",
  code = function() L.przeszukanieWynik(rawget(_G, "line") or (matches and matches[1])) end,
}
trigger{
  path = "/nowe/lowiectwo/awans", name = "lowiectwo-awans", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie\\.$" } },
  sample = "Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie.",
  code = function() L.awans() end,
}
trigger{
  path = "/nowe/lowiectwo/nie-humanoid", name = "lowiectwo-nie-humanoid", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Rytual ten podziala tylko na ciala humanoidow\\.$" } },
  sample = "Rytual ten podziala tylko na ciala humanoidow.",
  code = function() L.nieHumanoid() end,
}

-- Klawisz: ctrl+L. Wolny - snapshot profilu 2026-09-26#13-05-30 ma pod
-- ctrl+litera tylko C, J, K, M, O, P, S, Z (nasz ctrl+W jest w klawisze.lua).
local klawisz = {
  path = "/nowe/lowiectwo/klawisz", name = "lowiectwo ctrl+L", active = true,
  keyCode = 76, keyModifier = 67108864,
  code = function()
    -- ctrl+L to to samo, co "lowiectwo tnij": WSZYSTKIE ciala w lokacji.
    -- 29.09.2026 klawisz wolal L.tnij(nil) bez opcji i dlatego dalej
    -- oprawial wylacznie ostatnio zabitego - zgloszone przez gracza.
    if L.stan.aktywny then L.stop("na Twoje zadanie (ctrl+L)")
    else L.tnij(nil, { wszystkie = true }) end
  end,
}
if wl.checkConflicts(klawisz) then wl.key(klawisz) end

-- /om - "odloz mieso". Wyklada z siebie WSZYSTKIE czesci ciala, ktore
-- wycielismy - komenda gry "odloz", a nie chowanie do pojemnika. Lista jest
-- liczona z L.CZESCI, wiec rosnie razem z tym, co odkryjemy; wklejony przez
-- gracza alias /sak posluzyl wylacznie za zrodlo NAZW.
wl.komenda{
  komenda = "/om", regex = "^/om$", sample = "/om",
  grupa = "zawody",
  opis = "odloz z siebie wszystkie czesci ciala wyciete z cial",
  code = function() L.odloz() end,
}

wl.komenda{
  komenda = "lowiectwo", regex = "^lowiectwo$", sample = "lowiectwo",
  grupa = "zawody", opis = "co wychodzi z ktorego gatunku: ile cial, ile czesci, ile jeszcze nieznanych",
  code = function() L.komenda("") end,
}
wl.komenda{
  komenda = "lowiectwo [co]", regex = "^lowiectwo (.+)$", sample = "lowiectwo tnij",
  grupa = "zawody", opis = "oprawianie cial jedna komenda na raz i wiedza o gatunkach",
  podkomendy = {
    { "lowiectwo tnij",            "oprawia cialo lezace tutaj - jedna komenda na raz (to samo: ctrl+L)" },
    { "lowiectwo stop",            "przerywa oprawianie" },
    { "lowiectwo [gatunek]",       "karta gatunku: co wychodzi, ile razy, co probuje nastepnym razem" },
    { "lowiectwo auto wl|wyl",     "sam zaczyna po 'Rytual ten podziala tylko na ciala humanoidow'" },
    { "lowiectwo przeszukuj wl|wyl", "najpierw przeszukaj cialo i tnij tylko to, co gra wymieni (domyslnie wl)" },
    { "lowiectwo czesc +[co]",     "dolozyc czesc do listy prob (np. lowiectwo czesc +grzywe)" },
    { "lowiectwo czesc -[co]",     "zdjac czesc z listy prob" },
  },
  code = function() L.komenda(matches[2]) end,
}
wl.komenda{
  komenda = "wl lowiectwo", regex = "^wl lowiectwo$", sample = "wl lowiectwo",
  grupa = "diagnostyka", opis = "stan lowiectwa: epoka umiejetnosci, oprawianie w toku, liczniki sesji",
  code = function()
    L.zasiej()
    local S = L.stan
    wl.info(string.format("lowiectwo: gatunkow %d, par gatunek-czesc %d, epoka umiejetnosci %d, czesci na liscie %d, auto %s, przeszukiwanie %s",
      gatunki:ile(), czesci:ile(), L.epoka, #L.CZESCI,
      L.ust.auto and "wl" or "wyl", L.ust.przeszukuj and "najpierw, ciecie z listy" or "wyl (proby czesc po czesci)"))
    local zaufane = {}
    for c in pairs(L.zaufane) do zaufane[#zaufane + 1] = c end
    table.sort(zaufane)
    cecho(string.format("\n    przeszukania w tej sesji: %d (pustych %d), wyciec z listy %d, czesci, o ktorych przeszukanie milczalo: %d\n",
      L.licznik.przeszukan or 0, L.licznik.pustych or 0, L.licznik.zListy or 0, L.licznik.sprawdzonych or 0))
    cecho("    przeszukanie wymienia (ufam mu): " .. table.concat(zaufane, ", ") .. "\n")
    if S.aktywny then
      cecho(string.format("\n    oprawiam: %s (gatunek %s), czesc %s, faza %s, kolejka %d/%d, wyciete %d\n",
        S.nazwa ~= "" and S.nazwa or "?", S.gatunek ~= "" and S.gatunek or "?",
        S.czesc ~= "" and S.czesc or "-", S.faza ~= "" and S.faza or "-", S.i, #S.kolejka, S.ile))
      cecho(string.format("    cialo %d (%s)%s\n", S.cialo, tostring(L.adresCiala(S.cialo)),
        S.wszystkie and ", potem nastepne" or " - tylko to"))
    elseif L.czeka then
      cecho(string.format("\n    %s (od %d s)%s\n", (L.zajete()), teraz() - L.czeka.od,
        L.wWalce() and " - walka trwa" or ""))
    else
      cecho("\n    nic nie oprawiam (ctrl+L albo 'lowiectwo tnij')\n")
    end
    cecho(string.format("    ta sesja: cial %d, wyciec %d, nowych odkryc %d, pudel %d, awansow umiejetnosci %d, komend do gry %d\n",
      L.licznik.cial, L.licznik.wyciete, L.licznik.nowych, L.licznik.pudel, L.licznik.awansow, L.licznik.komend))
    -- Rejestr cial w lokacji (29.09.2026). Swieze cialo jest PIERWSZE - tak
    -- widzi je gra (zmierzone na logu 2026-09-29#20-20-36).
    local trupy = {}
    for i, t in ipairs(L.trupy) do
      if i > 6 then trupy[#trupy + 1] = "i " .. (#L.trupy - 6) .. " wiecej"; break end
      trupy[#trupy + 1] = i .. ". " .. t
    end
    cecho("    cial w tej lokacji: " .. (#L.trupy > 0 and (#L.trupy .. "  (" .. table.concat(trupy, ", ") .. ")")
                                          or "0 (albo jeszcze nie widzialem zabicia)") .. "\n")
    local uspione = {}
    for nazwa, ok in pairs(L.uspione) do uspione[#uspione + 1] = nazwa .. (ok and "" or " (nie udalo sie)") end
    if #uspione > 0 then
      cecho("    uspione triggery profilu: " .. table.concat(uspione, ", ")
            .. "  (trwale: tools/profil_wylacz_przejete.py)\n")
    end
    if L.zasianych and L.zasianych > 0 then
      cecho("    zasiane z logow przy pierwszym ladowaniu: " .. L.zasianych .. " par gatunek-czesc\n")
    end
  end,
}

-- ===========================================================================
-- Zmiana lokacji zeruje rejestr cial
-- ===========================================================================
-- Zgloszenie 29.09.2026: "potem wejscie na nowa lokacje i liczy tylko dla tej
-- lokacji". Id lokacji bierzemy z GMCP (paczka warlock_scripts) - nie z tekstu,
-- bo gracz gra w trybie krotkim i opisow lokacji w ogole nie widzi.
local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Room.Info", function()
    local g = rawget(_G, "gmcp")
    local id = g and g.Room and g.Room.Info and tostring(g.Room.Info.id or "")
    if id == nil or id == "" then return end
    if id == L.lokacjaId then return end
    L.lokacjaId = id
    L.nowaLokacja()
  end))
end

end
