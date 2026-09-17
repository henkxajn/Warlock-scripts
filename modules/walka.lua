-- ---------------------------------------------------------------------------
-- modules/walka.lua - CZYM BIJE KTORY MOB.
--
-- CZEGO TO DOTYCZY
--   Linia walki mowi wprost, jaka bronia macha przeciwnik:
--
--     Wielki potezny minotaur wyprowadza uderzenie ozdobnym starozytnym
--     buzdyganem, lecz Gorzom zastawia sie ...
--
--   Ta wiedza odpowiada na pytanie "co z niego wypadnie" ZANIM mob zginie -
--   i to w kazdej walce, a nie tylko wtedy, gdy cialo zdazy sie rozlozyc.
--   Dzis nie czyta tego nic. Zmierzone na logu z 14.09.2026 (trzy sesje,
--   25 469 linii): 2865 takich linii, 103 rozne moby, 167 par (mob, bron).
--
-- CO ROBIMY Z TYM DALEJ
--   Kazda rozpoznana para idzie do katalogu znalezisk przez
--   wl.zbrojownia.zapiszLup{ rodzaj = "walka", ... }. Dzieki temu "zb z <mob>"
--   pokazuje bron moba tak samo jak to, co z niego kiedys wypadlo.
--
-- OSZCZEDNOSC ZAPISU. 1864 linie po odsianiu najemnika i zwierzat to 167
--   RCZNYCH par - jeden mob macha ta sama bronia caly bj. Piszemy do bazy
--   tylko przy PIERWSZYM spotkaniu danej pary w tym przeladowaniu; reszta to
--   jeden odczyt z tablicy w pamieci. 1864 -> 167 zapisow (11 razy mniej).
--
-- MODUL NICZEGO NIE WYSYLA DO GRY. Czyta linie, odklada wiedze do wlasnego
--   katalogu i milczy. Nic nie wypisuje przy kazdej linii - od pokazywania
--   wynikow jest komenda "wl walka".
--
-- ---------------------------------------------------------------------------
-- TRZY PULAPKI, KTORE TRZEBA BYLO ZMIERZYC
-- ---------------------------------------------------------------------------
--
-- 1. NAJEMNIK I TY. Najemnik bije tym samym zdaniem, wiec "Gorzom wyprowadza
--    ciecie polyskujaca blekitna szabla" wygladalo by jak mob o imieniu Gorzom.
--    To 954 z 2865 linii (33%). Odsiewamy po imieniu (wl.najemnik) - i na
--    wszelki wypadek jeszcze przez wl.najemnik.teraz() w kodzie triggera.
--    Ty sam jestes w drugiej osobie ("Wyprowadzasz ciecie ..."), wiec wzorzec
--    nie ma szansy Cie zlapac - ale probka na to jest w testach.
--
-- 2. OZDOBNIKI PRZED CZASOWNIKIEM. Czesc atakow ma dopisany opis stylu:
--
--      Gorzom machajac na odlew ostrzem wyprowadza ciecie ...
--      Dumny wladczy hobgoblin krecac mlynka drzewcem wyprowadza pchniecie ...
--
--    Bez odciecia ozdobnika jeden mob rozpada sie na piec "roznych mobow".
--    Na wszystkich 13 logach w profilu (79 116 linii logicznych, 15.09.2026)
--    bylo DOKLADNIE trzynascie takich zwrotow - jedenascie konczy sie
--    imieslowem na "-ac", dwa ("oszczednym ruchem nadgarstka", "z szybkiego
--    wypadu") nie maja imieslowu wcale. 16.09 doszlo piec obuchowych (spis
--    ponizej, razem osiemnascie), w tym trzeci bez imieslowu. Dlatego spis
--    jest wypisany z nazwy, a regula "-ac" sluzy tylko jako siatka na to,
--    czego jeszcze nie widzielismy - i wtedy modul mowi o tym glosno, zamiast
--    po cichu zapisac smiec. Piec zwrotow szablowych ma tylko jednego
--    przeciwnika: Eoman, "Wedrowny Mistrz Szabli" z logu 12.09 (wczesniej
--    widziany jako "Lysy brodaty czlowiek") - i wlasnie "z szybkiego wypadu"
--    bez spisu dawalo w katalogu moba "Eoman z szybkiego wypadu". Ten sam
--    ksztalt bledu powtorzyl sie 15.09 z "z przerazliwym swistem obucha".
--
--    MIANOWNIK A KLUCZ GATUNKOWY. Podmiot zdania przychodzi w mianowniku,
--    a reszta zbrojowni zna moby z biernika ("Zabiles X") i dopelniacza
--    ("z ciala X"). wl.lup.gatunek zdejmuje koncowa samogloske, wiec dla
--    "minotaur"/"minotaura", "hobgoblin"/"hobgoblina", "szkielet"/"szkieletu"
--    klucz wychodzi ten sam. Zmierzone na wszystkich 13 logach: 28 gatunkow
--    z biernika, klucz zgodny dla wszystkich poza dwoma z ruchomym "e" -
--    "karzel"/"karla" i "ozywieniec"/"ozywienca". Oba obsluguja reguly
--    mianownika w wl.lup.gatunek (-rzel/-rzec, -iec, -ec); komentarz tam.
--
-- 3. ZWIERZETA NIE MAJA BRONI. "wyprowadza uderzenie lewa lapa" to nie jest
--    przedmiot i nie ma czego szukac w katalogu. Zmierzone w tym logu piec
--    form: najezona zebami paszcza (24), lewa lapa (8), prawa lapa (8),
--    koscista piescia (6), koscista stopa (1) - razem 47 linii.
--
-- ---------------------------------------------------------------------------
-- CZEGO CELOWO NIE LAPIEMY (i dlaczego - zeby nikt nie dopisywal tego na nowo)
-- ---------------------------------------------------------------------------
--   Bron pada w logu jeszcze w trzech innych ksztaltach zdania. Wszystkie
--   trzy odrzucone po POMIARZE, nie z lenistwa:
--
--   * "<Mob> tnie/pcha/uderza <bron> <cel> w <miejsce>, ..." (365 linii)
--     i "<Mob> tnie cie <bron> w <miejsce>, ..." (58). Kolejnosc bron/cel
--     NIE jest stala - "Gorzom tnie wielkiego poteznego minotaura polyskujaca
--     blekitna szabla w lewa golen" ma odwrotna. Zmierzone: 11 z 365 rozbiorow
--     wychodzi krzywo, a caly zysk to 5 nowych par i JEDEN nowy mob ze 103.
--   * "<Mob> <przyslowek> <przyslowek> nacina/obija <cel> <bron> trafiajac ..."
--     (637 linii). Miedzy nazwa moba a czasownikiem stoi przyslowek o zmiennej
--     dlugosci ("gladko", "z trudem", "bez problemu", "prosto powierzchownie"),
--     wiec granica nazwy jest nie do ustalenia bez pelnego spisu przyslowkow.
--     W pomiarze dawalo to urwane nazwy w rodzaju "wrzeszczacy nieprzyjemny".
--   * "..., lecz <mob> z trudem paruje je <bron>." (423 linie) - ta sama
--     przeszkoda z przyslowkiem, a zysk to 2 nowe pary i zero nowych mobow.
--
--   Wniosek: jedno zdanie ("wyprowadza") daje 103 ze 104 mobow. Reszta to
--   ryzyko wpisania do katalogu nazwy, ktorej nie da sie potem odszukac.
--
-- W grze:  wl walka
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/walka.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")

local W = {}
wl.walka = W

-- ===========================================================================
-- Slowniki - wszystkie ZMIERZONE na logu z 14.09.2026
-- ===========================================================================

-- Rzeczowniki, ktore gra stawia po "wyprowadza". Zmierzone wystapienia:
-- ciecie 1798, pchniecie 581, uderzenie 568, cios 5.
local ATAKI = { ciecie = true, pchniecie = true, uderzenie = true, cios = true }

-- Ozdobniki stylu walki, wpisane miedzy nazwe a czasownik. Zapisane malymi
-- literami bez ogonkow, bo porownujemy przez wl.txt.norm. Liczby to
-- wystapienia w logach z 14.09 (pierwsze osiem; razem 784 linie, czyli 27%
-- wszystkich trafien) i z 12.09 (piec ostatnich - wylacznie Eoman).
W.ozdoby = {
  "machajac na odlew ostrzem",            -- 144
  "wykonujac zmyslny zwod",               -- 149
  "blyskawicznie skracajac dystans",      -- 148
  "kreslac skomplikowana figure ostrzem", -- 126
  "oszczednym ruchem nadgarstka",         -- 120  (BEZ imieslowu)
  "kreslac skomplikowana figure grotem",  --   9
  "krecac mlynka drzewcem",               --   8
  "prowadzac grot wezowym ruchem",        --   8
  -- Eoman, szabla (log 2026-09-12#21-32-56):
  "machajac na odlew bronia",             --   4
  "wykonujac oszczedny ruch nadgarstkiem",--   1
  "krecac mlynka ostrzem",                --   1
  "prowadzac bron ukosnie",               --   2
  "z szybkiego wypadu",                   --   2  (BEZ imieslowu)
  -- Obuch: "Dumny wladczy splugawiony hobgoblin" z buzdyganem
  -- (log 2026-09-15#21-07-10, fiz. 1935-2289). Cztery pierwsze zlapala
  -- siatka na "-ac" (zgloszone przez wl.warn), piaty NIE MA imieslowu
  -- i wszedl do katalogu jako czesc nazwy moba: "Dumny wladczy splugawiony
  -- hobgoblin z przerazliwym swistem obucha".
  "kreslac szeroki luk obuchem",          --   3
  "kreslac wysoki luk obuchem",           --   2
  "wywijajac obuchem",                    --   2
  "drac ze swistem powietrze obuchem",    --   2
  "z przerazliwym swistem obucha",        --   2  (BEZ imieslowu)
}

-- Czesci ciala udajace bron. Porownujemy poczatek slowa, bo gra odmienia
-- ("lapa", "lapy", "lapami"). Sprawdzone na PELNYM slowniku nazw z logu
-- (176 roznych nazw przedmiotow i broni): odsiewa dokladnie te piec form,
-- ktore mialo odsiac, i ani jednej nazwy przedmiotu.
--
-- Pierwsze cztery rdzenie sa ZMIERZONE - takie ataki sa w logu. Pozostale
-- dolozone przez analogie; nie trafily jeszcze w nic, ani dobrze, ani zle.
-- "konczyn": "Rozmazana mglista zjawa wyprowadza uderzenie rozmyta lewa
-- konczyna" (log 2026-09-16#07-30-48, fiz. 1664) - do 16.09 "rozmyta lewa
-- konczyna" siedziala w katalogu jako bron i wracala w podpowiedzi
-- "nie ocenialem jeszcze". "ramion": tak samo "ramiona" z rozbioru "ocen"
-- (patrz W.sprzatnijKatalog).
W.czesciCiala = {
  "lap", "piesc", "paszcz", "stop", "konczyn", "ramion",      -- zmierzone
  "zeb", "pazur", "kiel", "ogon", "kopyt", "szpon", "dziob",   -- z analogii
}
local LUZ_ODMIANY = 4   -- ile liter moze doklein odmiana ("lap" + "ami")

-- Imiona, ktore NIE sa mobem. Wypelnia sie samo z wl.najemnik.imie; wpis
-- ponizej to tylko koleina awaryjna na wypadek, gdyby modul najemnika nie byl
-- zaladowany (imie zmierzone w logu: 954 linie).
W.najemnicy = { gorzom = true }

-- ===========================================================================
-- Liczniki i pamiec
-- ===========================================================================

W.licznik = {
  linii = 0,        -- ile linii zlapal wzorzec
  najemnik = 0,     -- odsiane: to bil najemnik (albo Ty)
  zwierze = 0,      -- odsiane: lapa/paszcza zamiast broni
  nierozpoznane = 0,-- wzorzec zlapal, a rozbior nie dal rady
  zapisow = 0,      -- ile poszlo do katalogu
  powtorek = 0,     -- ile razy para byla juz znana
  bezBazy = 0,      -- ile przepadlo, bo nie ma wl.zbrojownia
}

W.znane = {}        -- klucz pary -> true; kasuje sie przy przeladowaniu
W.pary = {}         -- historia rozpoznanych par, do "wl walka"
W.nieznaneOzdoby = {}

local MAX_HISTORII = 40

-- ===========================================================================
-- Rozbior - czyste funkcje, zero triggerow i zero zapisu
-- ===========================================================================

local function naSlowa(s)
  local t = {}
  for w in tostring(s or ""):gmatch("%S+") do t[#t + 1] = w end
  return t
end

-- Nieznany ozdobnik nie moze przejsc bez sladu (inaczej nowy wariant gry
-- wpisze do katalogu moba o nazwie "Dumny wladczy hobgoblin wirujac"), ale tez
-- nie moze krzyczec przy kazdej linii: raz na zwrot na przeladowanie.
local function zglosOzdobe(ogon)
  if W.nieznaneOzdoby[ogon] then return end
  W.nieznaneOzdoby[ogon] = true
  wl.warn("walka: nieznany ozdobnik " .. string.format("%q", ogon)
          .. " - przyslij log, dopisze go do spisu")
end

-- "Dumny wladczy hobgoblin krecac mlynka drzewcem" -> "Dumny wladczy hobgoblin"
-- Zwraca nazwe bez ozdobnika oraz sam ozdobnik (albo nil, gdy go nie bylo).
function W.bezOzdoby(nazwa)
  local ws = naSlowa(nazwa)
  if #ws == 0 then return "", nil end

  for _, ozdoba in ipairs(W.ozdoby) do
    local os = naSlowa(ozdoba)
    if #ws > #os then
      local zgodne = true
      for i = 1, #os do
        if wl.txt.norm(ws[#ws - #os + i]) ~= os[i] then zgodne = false break end
      end
      if zgodne then
        return table.concat(ws, " ", 1, #ws - #os), ozdoba
      end
    end
  end

  -- Siatka na ozdobnik, ktorego jeszcze nie widzielismy: imieslow wspolczesny
  -- konczy sie na "-ac" (machajac, kreslac, krecac). Przymiotniki w nazwach
  -- mobow koncza sie na "-acy" / "-aca" ("klekoczacy szkielet",
  -- "wrzeszczacy hobgobor"), wiec samo "ac" ich nie rusza - sprawdzone na
  -- wszystkich 127 podmiotach z logu.
  for i = 2, #ws do
    local s = wl.txt.norm(ws[i])
    if #s >= 4 and s:sub(-2) == "ac" then
      local od = i
      -- przyslowek stojacy tuz przed imieslowem ("blyskawicznie skracajac")
      if od > 2 and wl.txt.norm(ws[od - 1]):sub(-3) == "nie" then od = od - 1 end
      local ogon = table.concat(ws, " ", od)
      zglosOzdobe(ogon)
      return table.concat(ws, " ", 1, od - 1), ogon
    end
  end

  return table.concat(ws, " "), nil
end

-- Czy "bron" to w rzeczywistosci czesc ciala? Zwraca rdzen albo nil.
function W.czescCiala(bron)
  for w in wl.txt.norm(bron):gmatch("%S+") do
    for _, rdzen in ipairs(W.czesciCiala) do
      if #w >= #rdzen and w:sub(1, #rdzen) == rdzen
         and (#w - #rdzen) <= LUZ_ODMIANY then
        return rdzen
      end
    end
  end
  return nil
end

-- Czy ta nazwa to najemnik (albo ktos inny, kogo nie chcemy w katalogu)?
function W.czyNajemnik(nazwa)
  -- Imie bierzemy z modulu najemnika, gdy juz jest - wtedy nie trzeba go
  -- wpisywac w dwoch miejscach.
  local n = rawget(wl, "najemnik")
  if type(n) == "table" and type(n.imie) == "string" and n.imie ~= "" then
    W.najemnicy[wl.txt.norm(n.imie)] = true
  end

  local klucz = wl.txt.norm(nazwa)
  if klucz == "" then return false end
  if W.najemnicy[klucz] then return true end
  -- imiona z "Wzywasz ...", "... dolacza do twojej druzyny", "Za toba
  -- przybywa ..." i tabeli "nalista" - trwale, znane przed pierwszym rozkazem
  -- (Brumb, log 17.09.2026: 222 linie walki przed pierwszym "Rozkazujesz")
  if type(n) == "table" and type(n.czyZnany) == "function" and n.czyZnany(klucz) then return true end
  -- Zapasowo po pierwszym slowie: gdyby ozdobnik byl nieznany i zostal
  -- doklejony do imienia, sama nazwa i tak zaczyna sie od imienia.
  local pierwsze = klucz:match("^(%S+)")
  return pierwsze ~= nil and W.najemnicy[pierwsze] == true
end

-- Zdejmuje z linii to, czego nie wypisal serwer:
--   "> "              znak zachety przyklejony przy szybkich komendach
--   "^ ", "? ", ...   znaczek przed linia
--   "[1] ", "[CIOS 4/8] ", "[SZ 0/8] "
--                     liczniki dorysowane przez paczke warlock_scripts
--                     (triggers/walka.lua wola prefix()); w logu 197 takich
--                     linii walki. Zdejmujemy je na wszelki wypadek - jesli
--                     trigger dostaje linie przed dorysowaniem, ta petla
--                     po prostu nic nie robi.
local function zdejmijPrefiksy(l)
  l = l:gsub("^[>%s]+", "")
  l = l:gsub("^[%^%*#%+~%?]%s+", "")
  while true do
    local reszta = l:match("^%[[^%]]*%]%s+(.*)$")
    if not reszta then break end
    l = reszta
  end
  return l
end

-- Rozbior JEDNEJ linii. Czysta funkcja: zadnego triggera, zadnego zapisu,
-- zadnego wl.zbrojownia - dzieki temu test moze ja karmic prawdziwymi liniami
-- z logu poza Mudletem.
--
-- Zwraca rekord { mob, bron, atak, ozdoba, surowy } albo nil + powod:
--   "brak"      linia nie jest atakiem bronia
--   "najemnik"  bil najemnik (albo Ty)
--   "zwierze"   "bron" to lapa / paszcza / piesc
function W.linia(tekst)
  local l = zdejmijPrefiksy(wl.txt.clean(tekst))
  if l == "" then return nil, "brak" end

  -- Nazwa moba jest podmiotem zdania, wiec przychodzi w MIANOWNIKU i z wielkiej
  -- litery. "[^,.]" pilnuje, zeby rozbior nie przeskoczyl przez granice zdania,
  -- gdy dwie wiadomosci trafia do jednej linii.
  local surowy, atak, bron = l:match("^(%u[^,.]-) wyprowadza (%a+) ([^,.]+)")
  if not surowy or not ATAKI[atak] then return nil, "brak" end
  -- Ten sam zakres dlugosci co we wzorcu triggera.
  if #surowy < 3 or #surowy > 81 then return nil, "brak" end

  local mob, ozdoba = W.bezOzdoby(wl.txt.trim(surowy))
  if mob == "" then return nil, "brak" end
  if W.czyNajemnik(mob) then return nil, "najemnik" end

  bron = wl.txt.trim(bron)
  if bron == "" then return nil, "brak" end
  if W.czescCiala(bron) then return nil, "zwierze" end

  return { mob = mob, bron = bron, atak = atak, ozdoba = ozdoba, surowy = surowy }
end

-- ===========================================================================
-- Zapis - tylko tutaj cokolwiek sie dzieje poza pamiecia modulu
-- ===========================================================================

function W.klucz(mob, bron)
  return wl.txt.norm(mob) .. " | " .. wl.txt.norm(bron)
end

-- Zwraca true, gdy para poszla do katalogu. false = juz ja znamy albo nie ma
-- gdzie zapisac.
function W.zapisz(rek)
  local klucz = W.klucz(rek.mob, rek.bron)
  if W.znane[klucz] then
    W.licznik.powtorek = W.licznik.powtorek + 1
    return false
  end
  W.znane[klucz] = true
  W.pary[#W.pary + 1] = { mob = rek.mob, bron = rek.bron }
  while #W.pary > MAX_HISTORII do table.remove(W.pary, 1) end

  local zb = rawget(wl, "zbrojownia")
  if type(zb) ~= "table" or type(zb.zapiszLup) ~= "function" then
    -- Katalogu nie ma (modul niezaladowany albo starsza wersja). Pare i tak
    -- pamietamy, zeby "wl walka" pokazalo, czego zestaw sie nauczyl.
    W.licznik.bezBazy = W.licznik.bezBazy + 1
    return false
  end

  local ok, err = pcall(zb.zapiszLup, {
    rodzaj = "walka", zrodlo = rek.mob, rzeczy = { rek.bron },
  })
  if not ok then
    -- Zdjecie klucza daje jeszcze jedno podejscie przy nastepnej linii -
    -- inaczej jeden potkniety zapis kasowalby te pare do konca sesji.
    W.znane[klucz] = nil
    wl.warn("walka: nie udalo sie zapisac pary (" .. tostring(err) .. ")")
    return false
  end
  W.licznik.zapisow = W.licznik.zapisow + 1
  return true
end

-- Sprzatanie po dawnych przeciekach w katalogu znalezisk. Dwa rodzaje:
--
--   * wiersze, w ktorych "przedmiotem" jest czesc ciala. Do 16.09.2026 weszly
--     tam "ramiona" (trzy razy, z rozbioru "ocen <mob>" - lista miejsc
--     "ramiona, tulow oraz przedramiona - kolczuga" ciela sie na przecinku)
--     i "rozmyta lewa konczyna" (z walki, zanim "konczyn" trafil do
--     W.czesciCiala). Kazdy taki wiersz wracal w podpowiedzi po zabiciu jako
--     "nie ocenialem jeszcze: ramiona". Te kasujemy.
--   * wiersze z walki, w ktorych do nazwy moba przykleil sie ozdobnik bez
--     imieslowu ("Dumny wladczy splugawiony hobgoblin z przerazliwym swistem
--     obucha"), zanim trafil do spisu W.ozdoby. Tym poprawiamy zrodlo - ale
--     TYLKO po spisie, nie po siatce "-ac": siatka to domysl, a tu nie ma
--     kto go sprawdzic.
--
-- Przebieg jest leniwy jak zb.uzupelnijGatunki: po pierwszym razie nie ma juz
-- czego robic. Dotyka tylko wierszy z rodzajow, ktore te dwa moduly pisza
-- (walka, oglad) - reszty katalogu nie ocenia.
function W.sprzatnijKatalog()
  local wynik = { czesci = 0, ozdobniki = 0, najemnicy = 0 }
  local zb = rawget(wl, "zbrojownia")
  local tabela = type(zb) == "table" and zb.znaleziska or nil
  if type(tabela) ~= "table" or type(tabela.wszystko) ~= "function" then return wynik end

  local function bezZnanegoOzdobnika(nazwa)
    local n = wl.txt.norm(nazwa)
    for _, ozdoba in ipairs(W.ozdoby) do
      local ogon = " " .. ozdoba
      if #n > #ogon and n:sub(-#ogon) == ogon then
        -- Nazwy z gry sa ASCII z pojedynczymi spacjami, wiec norm nie zmienia
        -- dlugosci i mozna ciac oryginal (zostaje wielka litera). Gdyby
        -- jednak zmienil - tniemy znormalizowana, byle nie zgadywac.
        local zrodlo = (#n == #nazwa) and nazwa or n
        return wl.txt.trim(zrodlo:sub(1, #zrodlo - #ogon))
      end
    end
    return nil
  end

  for _, z in ipairs(tabela:wszystko()) do
    if (z.skad == "walka" or z.skad == "oglad") and W.czescCiala(z.nazwa or "") then
      wynik.czesci = wynik.czesci + tabela:usun{ skad = z.skad, zrodlo = z.zrodlo, nazwa = z.nazwa }
    elseif (z.skad == "walka" or z.skad == "oglad") and W.czyNajemnik(z.zrodlo or "") then
      -- Najemnik / towarzysz zapisany jako mob: po "reload" imie z "Rozkazujesz"
      -- znika do nastepnego rozkazu, a walka trwa (log 17.09.2026: Brumb
      -- z mizerykordia trafil do katalogu miedzy reload a pierwszym rozkazem).
      -- Teraz imiona sa trwale (wl.najemnik.znani), a stare wiersze wychodza tu.
      wynik.najemnicy = wynik.najemnicy + tabela:usun{ skad = z.skad, zrodlo = z.zrodlo, nazwa = z.nazwa }
    elseif z.skad == "walka" then
      local czyste = bezZnanegoOzdobnika(z.zrodlo or "")
      if czyste and czyste ~= "" and type(tabela.silnik) == "table" then
        -- Gdy ten sam mob z ta sama bronia juz jest pod czysta nazwa (bo inne
        -- jego ciosy nie mialy ozdobnika), nie robimy dubla: dolaczamy licznik
        -- do istniejacego wiersza i kasujemy przyklejony.
        local juz = tabela:jeden{ skad = "walka", zrodlo = czyste, rdzen = z.rdzen }
        if juz then
          juz.ile = (tonumber(juz.ile) or 0) + (tonumber(z.ile) or 1)
          tabela.silnik:aktualizuj(juz)
          tabela:usun{ skad = z.skad, zrodlo = z.zrodlo, nazwa = z.nazwa }
        else
          z.zrodlo = czyste
          z.gatunek = wl.lup.gatunek(czyste)
          tabela.silnik:aktualizuj(z)
        end
        wynik.ozdobniki = wynik.ozdobniki + 1
      end
    end
  end
  return wynik
end

-- ===========================================================================
-- Trigger
-- ===========================================================================
-- Wzorzec musi zniesc to, co przykleja sie do linii z lewej: znak zachety
-- "> " (serwer, przy szybkich komendach), znaczek wiadomosci i liczniki
-- "[1] " / "[CIOS 4/8] " dorysowane przez paczke warlock_scripts.
--
-- Zmierzone na ALL.txt (25 469 linii): 2865 trafien, 127 roznych podmiotow,
-- 46 roznych broni, ZERO rozbiorow, w ktorych bron wyszlaby poza slownik.

local spec = {
  path = "/nowe/walka/bron-moba",
  name = "walka-bron-moba",
  active = true,
  -- OBSERWATOR. Na tej linii siedza juz dwa AKTYWNE triggery paczki
  -- warlock_scripts (walka/bez_obrazen/tarcza/tarcza_czyjas i tarcza_ja_kogos).
  -- Sprawdzone w kodzie paczki (triggers/walka.lua, trigger_tarcza_czyjas_func):
  -- robia wylacznie selectCaptureGroup + fg, czyli koloruja. Nie wysylaja
  -- niczego do gry i nie dotykaja wl.zbrojownia, wiec nie ma czego zdublowac -
  -- my tez nic nie wysylamy. Patrz wl.checkConflicts.
  obserwator = true,
  patterns = {
    { "regex", "^[> ]*(?:[\\^*#+~?] )?(?:\\[[^\\]]{1,12}\\] )*"
               .. "([A-Z][^,.]{2,80}?) wyprowadza (?:ciecie|pchniecie|uderzenie|cios) ([^,.]+)" },
  },
  -- Probka przepisana doslownie z logu z 14.09.2026 (sesja A, linia fiz. 9).
  sample = "Wielki potezny minotaur wyprowadza uderzenie ozdobnym starozytnym buzdyganem, lecz Gorzom zastawia sie plomienista kunsztowna paweza otoczona delikatna szara poswiata.",
  code = function()
    local rek, powod = W.linia(rawget(_G, "line") or "")
    W.licznik.linii = W.licznik.linii + 1
    if not rek then
      if powod == "najemnik" then W.licznik.najemnik = W.licznik.najemnik + 1
      elseif powod == "zwierze" then W.licznik.zwierze = W.licznik.zwierze + 1
      else W.licznik.nierozpoznane = W.licznik.nierozpoznane + 1 end
      return
    end
    -- Druga siatka na najemnika: modul najemnika patrzy na CALA linie, wiec
    -- wie wiecej niz sama nazwa podmiotu.
    local n = rawget(wl, "najemnik")
    if type(n) == "table" and type(n.teraz) == "function" then
      local ok, czy = pcall(n.teraz)
      if ok and czy then
        W.licznik.najemnik = W.licznik.najemnik + 1
        return
      end
    end
    W.zapisz(rek)
  end,
}

if wl.checkConflicts(spec) then
  wl.trigger(spec)
end

-- ===========================================================================
-- Komenda "wl walka"
-- ===========================================================================

local function naglowek(tytul, podpis)
  if wl.widok then wl.widok.naglowek(tytul, podpis)
  else wl.info(tytul .. " - " .. tostring(podpis)) end
end

local function stopka()
  if wl.widok then wl.widok.stopka() else cecho("\n") end
end

local function skroc(tekst, n)
  if wl.widok then return wl.widok.skroc(tekst, n) end
  tekst = tostring(tekst or "")
  if #tekst <= n then return tekst end
  return tekst:sub(1, n - 1) .. "~"
end

wl.komenda{
  komenda = "wl walka", regex = "^wl walka$", sample = "wl walka",
  grupa = "walka",
  opis = "czym bije ktory mob: ile par rozpoznano, ile odsiano, 10 ostatnich",
  code = function()
    local L = W.licznik
    local ile = 0
    for _ in pairs(W.znane) do ile = ile + 1 end

    naglowek("WALKA", ile .. " par (mob + bron)")
    -- Tresc wewnatrz zwoju. Poza Mudletem/bez wl.widok - gole cecho.
    local V = wl.widok
    local function linia(tresc, dl)
      if V then V.linia(tresc, dl) else cecho("\n  " .. tresc) end
    end
    local function sekcja(tytul, dopisek)
      if V then V.pusta() end
      local t = V and V.rozstrzel(tytul) or tytul
      local kolor = V and V.k("akcent") or "<yellow>"
      local szary = V and V.k("drugoplan") or "<grey>"
      linia(kolor .. t .. "<reset>" .. (dopisek and ("   " .. szary .. dopisek .. "<reset>") or ""),
            #t + (dopisek and (3 + #dopisek) or 0))
    end
    local function licznik(etykieta, n, kolor)
      local szary = V and V.k("drugoplan") or "<grey>"
      local pole = V and V.pole(etykieta, 32) or string.format("%-32s", etykieta)
      linia("  " .. (kolor or szary) .. pole .. " " .. tostring(n) .. "<reset>", 2 + 32 + 1 + #tostring(n))
    end
    sekcja("LINIE", "zlapane wzorcem: " .. L.linii)
    licznik("to najemnik albo Ty", L.najemnik)
    licznik("lapa/paszcza zamiast broni", L.zwierze)
    licznik("wzorzec zlapal, rozbior nie", L.nierozpoznane)
    sekcja("KATALOG")
    licznik("zapisanych par", L.zapisow)
    licznik("powtorek (bez zapisu)", L.powtorek)
    if L.bezBazy > 0 then
      licznik("przepadlo (brak zbrojowni)", L.bezBazy, V and V.k("zle") or "<orange>")
    end
    if W.sprzatnieto and W.sprzatnieto.czesci > 0 then
      licznik("usuniete czesci ciala (przy ladowaniu)", W.sprzatnieto.czesci)
    end
    if W.sprzatnieto and W.sprzatnieto.najemnicy > 0 then
      licznik("usuniete wiersze najemnika (przy ladowaniu)", W.sprzatnieto.najemnicy)
    end
    if W.sprzatnieto and W.sprzatnieto.ozdobniki > 0 then
      licznik("odklejone ozdobniki (przy ladowaniu)", W.sprzatnieto.ozdobniki)
    end

    if #W.pary == 0 then
      if V then V.pusta() end
      local t = "Jeszcze nikt niczym nie machnal."
      linia((V and V.k("drugoplan") or "<grey>") .. t .. "<reset>", #t)
      stopka()
      return
    end

    sekcja("OSTATNIE PARY")
    local od = math.max(1, #W.pary - 9)
    for i = od, #W.pary do
      local mob, bron = skroc(W.pary[i].mob, 34), skroc(W.pary[i].bron, 42)
      local pole = V and V.pole(mob, 34) or string.format("%-34s", mob)
      linia("  " .. (V and V.k("wartosc") or "<white>") .. pole .. "<reset> "
            .. (V and V.k("akcent") or "<cyan>") .. bron .. "<reset>",
            2 + 34 + 1 + (V and V.dlugosc(bron) or #bron))
    end

    if next(W.nieznaneOzdoby) then
      sekcja("NIEZNANE OZDOBNIKI", "(dopisz je do W.ozdoby)")
      for ogon in pairs(W.nieznaneOzdoby) do
        local t = skroc(ogon, 70)
        linia("  " .. (V and V.k("drugoplan") or "<grey>") .. t .. "<reset>", 2 + (V and V.dlugosc(t) or #t))
      end
    end
    stopka()
  end,
}

-- Sprzatanie katalogu po dawnych przeciekach (patrz W.sprzatnijKatalog).
-- Raz przy ladowaniu; gdy nie ma czego, milczy.
W.sprzatnieto = W.sprzatnijKatalog()
if W.sprzatnieto.czesci > 0 or W.sprzatnieto.ozdobniki > 0 or W.sprzatnieto.najemnicy > 0 then
  wl.info("walka: katalog znalezisk - usunieto " .. W.sprzatnieto.czesci
          .. " wierszy z czescia ciala zamiast broni, odklejono ozdobnik od "
          .. W.sprzatnieto.ozdobniki .. " nazw mobow, usunieto " .. W.sprzatnieto.najemnicy
          .. " wierszy najemnika/towarzysza zapisanego jako mob")
end

end
