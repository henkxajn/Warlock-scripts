-- ---------------------------------------------------------------------------
-- modules/wiedza/skale.lua - slowa Warlocka przelozone na liczby (wl.skale).
--
-- DLACZEGO TO W OGOLE ISTNIEJE. Gra NIE podaje liczb. Mowi prozą:
--
--     Jest on przyzwoicie wywazony i malo skuteczny, dodatkowo wyjatkowo zle
--     nadaje sie do parowania ciosow, a jej konstrukcja sprawia, ze kiepsko
--     nadaje sie do zadawania trafien krytycznych i wydaje ci sie ze mozna
--     nim w miare szybko wyprowadzac ataki.
--
-- To, co widac na ekranie jako tabelka z "[6/14]" i "Suma: 11", dorabiaja
-- SKRYPTY: paczka warlock_scripts (triggers/ekwipunek.lua, funkcje
-- ocena_broni_func i poziom_zuzycia_func) oraz wlasny skrypt uzytkownika
-- efekty_new.lua. Robia to przez deleteLine() + cecho(), a echo nie przechodzi
-- przez triggery - wiec nasz zestaw widzi WYLACZNIE oryginalna proze.
--
-- Pierwszy log, ktory dostalem, byl wklejka z EKRANU, czyli tekstem juz
-- przerobionym. Stad testy przechodzily, a w grze nic nie dzialalo.
--
-- Skale ponizej sa przepisane 1:1 z tamtych skryptow, celowo: dzieki temu
-- nasze liczby zgadzaja sie z tym, co uzytkownik widzi w swojej tabelce.
-- Zrodla:
--   warlock_scripts/triggers/ekwipunek.lua  - wywazenie, skutecznosc,
--                                             parowanie, kryty, szybkosc,
--                                             zniszczenie, przetrwanie
--   user/scripts/efekty_new.lua             - sila efektow (ITEM_EFFECT_LEVELS)
-- ---------------------------------------------------------------------------

return function(wl)

local s = {}
wl.skale = s

-- ===========================================================================
-- Wywazenie i skutecznosc - po 14 stopni, w dwoch rodzajach gramatycznych
-- ===========================================================================
-- Gra odmienia przez rodzaj przedmiotu: "miecz jest wywazonY", ale
-- "szabla jest wywazonA". Trzymamy oba warianty w jednej tablicy - koncowka
-- i tak jest czescia klucza, wiec nie ma kolizji.

local function drabina(lista, koncowki)
  local out = {}
  for i, slowo in ipairs(lista) do
    for _, k in ipairs(koncowki) do
      out[(slowo .. k):gsub("%s+$", "")] = i
    end
  end
  return out
end

s.wywazenie = drabina({
  "wyjatkowo zle wywazon", "bardzo zle wywazon", "zle wywazon",
  "bardzo kiepsko wywazon", "kiepsko wywazon", "przyzwoicie wywazon",
  "srednio wywazon", "niezle wywazon", "dosc dobrze wywazon",
  "dobrze wywazon", "bardzo dobrze wywazon", "doskonale wywazon",
  "perfekcyjnie wywazon", "genialnie wywazon",
}, { "y", "a", "e" })

s.skutecznosc = drabina({
  "kompletnie nieskuteczn", "strasznie nieskuteczn", "bardzo nieskuteczn",
  "raczej nieskuteczn", "malo skuteczn", "niezbyt skuteczn",
  "raczej skuteczn", "dosyc skuteczn", "calkiem skuteczn",
  "bardzo skuteczn", "niezwykle skuteczn", "wyjatkowo skuteczn",
  "zabojczo skuteczn", "fantastycznie skuteczn",
}, { "y", "a", "e" })

-- ===========================================================================
-- Jedna drabina przyslowkow na 14 stopni
-- ===========================================================================
-- Tej samej uzywa gra dla PAROWANIA, TRAFIEN KRYTYCZNYCH i - co wazne -
-- dla OCHRONY ZBROI ("chroni wyjatkowo zle / przyzwoicie / doskonale").
-- Dzieki temu zbroje da sie wreszcie uszeregowac liczbowo, a nie tylko
-- pokazac slowo tak, jak przyszlo.

s.stopnie = {
  ["wyjatkowo zle"] = 1, ["bardzo zle"] = 2, ["zle"] = 3,
  ["bardzo kiepsko"] = 4, ["kiepsko"] = 5, ["przyzwoicie"] = 6,
  ["srednio"] = 7, ["niezle"] = 8, ["dosc dobrze"] = 9,
  ["dobrze"] = 10, ["bardzo dobrze"] = 11, ["doskonale"] = 12,
  ["perfekcyjnie"] = 13, ["genialnie"] = 14,
}
s.parowanie = s.stopnie
s.kryty = s.stopnie
s.ochrona = s.stopnie

s.szybkosc = {
  ["bardzo powoli"] = 1, ["powoli"] = 2, ["dosc wolno"] = 3,
  ["w miare szybko"] = 4, ["szybko"] = 5, ["bardzo szybko"] = 6,
  ["blyskawicznie"] = 7,
}

-- ===========================================================================
-- Stan zachowania - 10 stopni
-- ===========================================================================
-- Klucz to fragment zdania "Wyglada na to, ze <...>", bez konczacej kropki.

s.zniszczenie = {
  ["moze peknac w kazdej chwili"] = 1,
  ["wymaga natychmiastowej konserwacji"] = 2,
  ["jest w bardzo zlym stanie"] = 3,
  ["jest w zlym stanie"] = 4,
  ["jest poszczerbiony"] = 5, ["jest poszczerbiona"] = 5, ["jest poszczerbione"] = 5,
  ["jest lekko poszczerbiony"] = 6, ["jest lekko poszczerbiona"] = 6,
  ["jest lekko poszczerbione"] = 6,
  ["widac na nim liczne slady walk"] = 7, ["widac na niej liczne slady walk"] = 7,
  ["widac na nim slady walk"] = 8, ["widac na niej slady walk"] = 8,
  ["jest w dobrym stanie"] = 9,
  ["jest w znakomitym stanie"] = 10,
}

-- ===========================================================================
-- Pozostaly okres uzytkowania - 8 stopni, kazdy z widelkami czasu
-- ===========================================================================
-- Klucz to fragment po "moglby/moglaby ci ".

s.przetrwanie = {
  ["jeszcze chwile sluzyc"] = { 1, "0-4h" },
  ["jeszcze krotko sluzyc"] = { 2, "4-12h" },
  ["jeszcze troche sluzyc"] = { 3, "12-18h" },
  ["jeszcze przecietnie dlugo sluzyc"] = { 4, "18-24h" },
  ["jeszcze dlugo sluzyc"] = { 5, "1-3 dni" },
  ["jeszcze bardzo dlugo sluzyc"] = { 6, "3-7 dni" },
  ["jeszcze nieprawdopodobnie dlugo sluzyc"] = { 7, "7+ dni" },
  ["jeszcze nieskonczenie dlugo sluzyc"] = { 8, "PERM" },
  ["wiecznie sluzyc"] = { 8, "PERM" },
}

-- ===========================================================================
-- Sila efektu przedmiotu - 9 stopni
-- ===========================================================================
-- "podnosi nieznacznie obrazenia" -> +2

s.efekt = {
  ["minimalnie"] = 1, ["nieznacznie"] = 2, ["nieco"] = 3,
  ["troche"] = 4, ["zauwazalnie"] = 5, ["sporo"] = 6,
  ["znacznie"] = 7, ["bardzo"] = 8, ["ogromnie"] = 9,
}

-- ===========================================================================
-- Odczyt
-- ===========================================================================

-- Zwraca liczbe albo nil. Nie zgaduje: nieznane slowo to nil, a nie zero -
-- inaczej brak w skali wygladalby jak najgorsza mozliwa ocena.
function s.wartosc(skala, slowo)
  if not slowo then return nil end
  local k = wl.txt.trim(slowo):lower():gsub("%.%s*$", "")
  return skala[k]
end

-- NAJDLUZSZY pasujacy klucz skali na poczatku tekstu.
--
-- Musi byc najdluzszy, bo stopnie na siebie zachodza: "zle" jest poczatkiem
-- "bardzo zle", a "dobrze" poczatkiem "bardzo dobrze". Krotszy klucz trafilby
-- pierwszy i dalby zla ocene - "bardzo dobrze wywazony" wyszedlby jako 10
-- zamiast 11.
--
-- Zwraca: wartosc, dopasowane slowo, reszte tekstu.
function s.zPoczatku(skala, tekst)
  tekst = wl.txt.trim(tekst or ""):lower()
  local najlepszy, ile = nil, 0
  for slowo, wartosc in pairs(skala) do
    if #slowo > ile and tekst:sub(1, #slowo) == slowo then
      local nastepny = tekst:sub(#slowo + 1, #slowo + 1)
      if nastepny == "" or nastepny == " " then
        najlepszy, ile = wartosc, #slowo
      end
    end
  end
  if not najlepszy then return nil end
  return najlepszy, tekst:sub(1, ile), wl.txt.trim(tekst:sub(ile + 1))
end

function s.stopienZPoczatku(tekst)
  return s.zPoczatku(s.stopnie, tekst)
end

s.MAX = {
  wywazenie = 14, skutecznosc = 14, parowanie = 14, kryty = 14,
  ochrona = 14, szybkosc = 7, zniszczenie = 10, przetrwanie = 8, efekt = 9,
}

-- ===========================================================================
-- WALKA: sila ciosu, celnosc, zywiolaki
-- ===========================================================================
-- Zrodlo: warlock_scripts/statystyka/opisy_poziomow.lua (tabele opisy_rany,
-- opisy_latwosci, opisy_mrany, szermierz_sila_speca, ..._zywiolaki) oraz
-- trigger_bractwo_spec_obrazenia_func z triggers/spece.lua. Slowa i KOLEJNOSC
-- przepisane 1:1 - dzieki temu nasz numer szczebla zgadza sie z tym, co
-- pokazywal prefiks [CIOS n/m] paczki.
--
-- DLACZEGO TO TU, A NIE W MODULE KOLOROW. Bo to jest wiedza o grze ("gra nie
-- podaje liczb"), a nie o wygladzie. Tego samego numeru potrzebuje kronika ran
-- zbrojmistrza i kazdy przyszly licznik obrazen.
--
-- ---------------------------------------------------------------------------
-- PIEC DRABIN O ROZNEJ DLUGOSCI - I DLACZEGO TO BYL BLAD
-- ---------------------------------------------------------------------------
-- Opisy ran to piec osobnych drabin, po jednej na rodzaj obrazen: sieczne (8
-- szczebli), klute (7), obuchowe (9), "gole czasowniki" (6) i ogolne (7).
-- Paczka dzieli kazda przez WLASNA dlugosc, wiec ten sam cios pokazywala raz
-- jako [CIOS 4/8], raz jako [CIOS 4/7] - ulamki nieporownywalne. Zmierzone
-- w czterech logach: 2546 linii z "/8" i 627 z "/7" na ekranie jednoczesnie.
--
-- Dlatego kazdy szczebel dostaje tu DRUGI numer: 1-9 na wspolnej skali
-- (s.mocRany), po to, zeby dwa dowolne ciosy dalo sie porownac. Zero jest
-- zajete: znaczy "cios nie wszedl" (unik, parowanie, tarcza, zbroja).
--
-- ---------------------------------------------------------------------------
-- DRUGA OSOBA JEST ZMIERZONA, NIE ODMIENIONA
-- ---------------------------------------------------------------------------
-- Paczka zna tylko trzecia osobe ("nacina") i dorabia sobie druga, odcinajac
-- koncowe "sz" z tego, co zlapal wzorzec. To dziala, dopoki w linii jest
-- dokladnie jedno slowo na "sz".
--
-- Tutaj obie formy stoja wprost w tabeli. Dwanascie z nich jest ZMIERZONYCH
-- na czterech logach (liczba wystapien w komentarzu); pozostale dolozone
-- przez te sama, widoczna w tych dwunastu regule odmiany - i sa oznaczone
-- slowem "przez analogie". Fraza, ktorej nie ma w tabeli, nie znika po cichu:
-- modul kolorow zglasza ja przez wl.warn raz na sesje.
--
-- UWAGA: rozpoznanie idzie po CALEJ FRAZIE, nie po czasowniku. Szczebel nosi
-- przyslowek: "rozcinasz" to 3, "paskudnie rozcinasz" to 6, "w pol rozcinasz"
-- to 8 - ten sam czasownik, trzy rozne sily. Dlatego s.rana dopasowuje
-- NAJDLUZSZA fraze, tak samo jak s.zPoczatku dla ocen przedmiotow.

-- Kazdy wpis: { trzecia osoba, druga osoba, szczebel w swojej drabinie }
s.RANY = {
  -- sieczne (opisy_rany[1], 8 szczebli)
  sieczne = {
    { "powierzchownie nacina", "powierzchownie nacinasz", 1 },  -- 465 / 24
    { "plytko nacina",         "plytko nacinasz",         2 },  -- 242 / 63
    { "rozcina",               "rozcinasz",               3 },  -- 101 / 364
    { "szeroko kroi",          "szeroko kroisz",          4 },  --   0 / 561
    { "gleboko tnie",          "gleboko tniesz",          5 },  --   2 / 501
    { "paskudnie rozcina",     "paskudnie rozcinasz",     6 },  --   0 / 254
    { "rozplatuje",            "rozplatujesz",            7 },  --   1 / 125
    { "w pol rozcina",         "w pol rozcinasz",         8 },  --   0 / 122
  },
  -- klute (opisy_rany[2], 7 szczebli)
  klute = {
    { "plytko nakluwa",   "plytko nakluwasz",   1 },   -- 419 /   1
    { "bolesnie kluje",   "bolesnie klujesz",   2 },   -- 109 /  22
    { "plytko dzga",      "plytko dzgasz",      3 },   --  46 / 179
    { "gleboko pcha",     "gleboko pchasz",     4 },   --   4 / 232
    { "dziurawi",         "dziurawisz",         5 },   --   0 / 111
    { "nabija",           "nabijasz",           6 },   --   0 /  42
    { "na wylot przebija","na wylot przebijasz",7 },   --   1 /  41
  },
  -- obuchowe (opisy_rany[3], 9 szczebli)
  obuchowe = {
    { "muska",                 "muskasz",                 1 },  -- 239 / 0  przez analogie (2. osoba)
    { "obija",                 "obijasz",                 2 },  -- 155 / 0  przez analogie
    { "uderza",                "uderzasz",                3 },  --  51 / 0  przez analogie
    { "tlucze",                "tluczesz",                4 },  --  24 / 0  przez analogie
    { "gruchocze",             "gruchoczesz",             5 },  --   3 / 0  przez analogie
    { "kruszy",                "kruszysz",                6 },  --   0 / 0  przez analogie
    { "rozgniata",             "rozgniatasz",             7 },  --   1 / 0  przez analogie
    { "miazdzy",               "miazdzysz",               8 },  --   0 / 0  przez analogie
    { "doszczetnie rozgniata", "doszczetnie rozgniatasz", 9 },  --   0 / 0  przez analogie
  },
  -- gole czasowniki (opisy_rany[4], 6 szczebli). W paczce z wielka litera
  -- w nawiasie ([Nn]acina) - tutaj malymi, bo porownujemy po wl.txt.male.
  gole = {
    { "nacina",  "nacinasz",  1 },   -- przez analogie (2. osoba)
    { "rozcina", "rozcinasz", 2 },
    { "tnie",    "tniesz",    3 },
    { "siecze",  "sieczesz",  4 },
    { "rabie",   "rabiesz",   5 },
    { "rznie",   "rzniesz",   6 },
  },
  -- ogolne (opisy_rany[5], 7 szczebli) - uzywane, gdy gra nie wchodzi
  -- w rodzaj obrazen
  ogolne = {
    { "ledwo muska",        "ledwo muskasz",        1 },   -- przez analogie
    { "lekko rani",         "lekko ranisz",         2 },
    { "rani",               "ranisz",               3 },
    { "powaznie rani",      "powaznie ranisz",      4 },
    { "bardzo ciezko rani", "bardzo ciezko ranisz", 5 },
    { "potwornie rani",     "potwornie ranisz",     6 },
    { "masakruje",          "masakrujesz",          7 },
  },
  -- spec szermierza (szermierz_sila_speca, 8 szczebli). Rzeczownik, nie
  -- czasownik: "zostawiajac nikla ranke" - ta sama forma dla mnie i dla
  -- najemnika, wiec druga osoba jest tu tym samym slowem.
  spec = {
    { "nikla ranke",       "nikla ranke",       1 },
    { "niewielka rane",    "niewielka rane",    2 },
    { "zauwazalna rane",   "zauwazalna rane",   3 },
    { "spora rane",        "spora rane",        4 },
    { "gleboka rane",      "gleboka rane",      5 },
    { "paskudna rane",     "paskudna rane",     6 },
    { "prawie smiertelna rane, tnac miesnie i pryskajac krwia",
      "prawie smiertelna rane, tnac miesnie i pryskajac krwia", 7 },
    { "przedziurawione na wylot cialo, ktore pada na ziemie",
      "przedziurawione na wylot cialo, ktore pada na ziemie", 8 },
    -- Bractwo Switu konczy ten sam szczebel innym zdaniem (bs_rany[8]
    -- z trigger_bractwo_spec_obrazenia_func).
    { "straszliwie zmasakrowane cialo", "straszliwie zmasakrowane cialo", 8 },
  },
  -- ---------------------------------------------------------------------
  -- spec RAPIERA - drabina, ktorej paczka NIE ZNA
  -- ---------------------------------------------------------------------
  -- Manewry rapiera ("Z wypadu wyprowadzasz szybkie pchniecie fible klingi
  -- swego dlugiego zdobionego rapiera ..., ktore trafiajac X w korpus
  -- zostawia po sobie broczaca krwia dziure.") opisuja rane INNA rodzina slow
  -- niz szermierz_sila_speca: rysa / szrama / dziura z przymiotnikiem
  -- o krwawieniu. W czterech logach 1191 takich linii i ANI JEDNA nie miala
  -- koloru - wzorzec obrazenia z triggers/spece.lua wylicza tylko osiem fraz
  -- "... rane", wiec "broczaca krwia dziure" nie pasowalo do niczego.
  --
  -- KOLEJNOSC I SILA SA ZMIERZONE, nie zgadniete - ta sama metoda, ktora
  -- ustawila drabine lancy w modules/magia.lua: mediana liczby linii od ciosu
  -- do zgonu przeciwnika. Im mocniejszy cios, tym blizej trupa.
  --
  --   lekko krwawiac    44,5 linii   (12 ciosow)
  --   plytk             30,5         ( 7)
  --   mocno krwawiac    23,0         (23)
  --   krwawiac          19,0         (26)
  --   broczaca krwia    16,0         (1154)   <- najczestszy
  --   paskudn            6,0         (184)
  --   glebok             4,0         (170)
  --
  -- "mocno krwawiac" wychodzi w pomiarze SLABIEJ niz "krwawiac" (23 vs 19),
  -- ale przy 23 i 26 ciosach to szum; zostaje kolejnosc z tresci slow.
  -- Dwa ciosy "bardzo plytk" to za malo na jakikolwiek pomiar - stoi
  -- najnizej, bo tak mowi zdanie.
  --
  -- SILA JEST PODANA WPROST (czwarta liczba), nie przeliczana z dlugosci
  -- drabiny. Kotwice: "spora rane" ma mediane 12 i sile 5, "zauwazalna rane"
  -- mediane 22 i sile 3 - wiec "broczaca krwia" z mediana 16 musi wyjsc na 4.
  -- Przeliczenie z dlugosci (szczebel 6 z 8) dalo by 7, czyli trzy odcienie
  -- za jasno dla 1154 najczestszych linii walki.
  specRapier = {
    { "bardzo plytka",    "bardzo plytka",    1, 1 },
    { "plytka",           "plytka",           2, 1 },
    { "lekko krwawiaca",  "lekko krwawiaca",  3, 1 },
    { "krwawiaca",        "krwawiaca",        4, 3 },
    { "mocno krwawiaca",  "mocno krwawiaca",  5, 3 },
    { "broczaca krwia",   "broczaca krwia",   6, 4 },
    { "gleboka",          "gleboka",          7, 6 },
    { "paskudna",         "paskudna",         8, 7 },
  },
  -- spec na zywiolaki (szermierz_sila_speca_zywiolaki, 8 szczebli) - te same
  -- osiem stopni, ale gra opisuje je jako uszczerbek w materii, nie rane
  specZywiolak = {
    { "nieznaczny uszczerbek",  "nieznaczny uszczerbek",  1 },
    { "niewielki uszczerbek",   "niewielki uszczerbek",   2 },
    { "zauwazalny uszczerbek",  "zauwazalny uszczerbek",  3 },
    { "spory uszczerbek",       "spory uszczerbek",       4 },
    { "gleboka dziure",         "gleboka dziure",         5 },
    { "paskudny uszczerbek",    "paskudny uszczerbek",    6 },
    { "prawie smiertelny w skutkach brak", "prawie smiertelny w skutkach brak", 7 },
    { "zmasakrowane szczatki",  "zmasakrowane szczatki",  8 },
  },
}

-- Ile szczebli ma ktora drabina (do przeliczenia na wspolna skale).
s.RANY_DLUGOSC = {
  sieczne = 8, klute = 7, obuchowe = 9, gole = 6, ogolne = 7,
  spec = 8, specZywiolak = 8, specRapier = 8,
}

-- Jeden slownik na wszystkie drabiny: fraza -> { drabina, szczebel, osoba }.
-- Budowany raz przy ladowaniu, bo szukanie po frazie robi sie przy KAZDEJ
-- linii walki (40% linii z gry).
-- Rzeczowniki, ktorymi gra konczy opis rany speca rapiera. Przymiotnik niesie
-- sile, rzeczownik zalezy od manewru - wiec do slownika ida wszystkie pary.
-- Sam przymiotnik do slownika NIE wchodzi: "gleboka" bez rzeczownika trafiloby
-- w opis broni ("gleboka rysa na klindze").
s.RZECZOWNIKI_RAN = { "ranke", "rane", "szrame", "ryse", "dziure" }

s.RANY_SLOWNIK = {}
do
  local function wpisz(fraza, drabina, szczebel, osoba, moc)
    local stary = s.RANY_SLOWNIK[fraza]
    -- Pierwszy wpis wygrywa, ale druga osoba ma pierwszenstwo nad trzecia:
    -- to ona rozstrzyga, ze cios byl moj.
    if stary and not (osoba == 2 and stary.osoba == 3) then return end
    s.RANY_SLOWNIK[fraza] = { drabina = drabina, szczebel = szczebel,
                              osoba = osoba, moc = moc }
  end
  for drabina, lista in pairs(s.RANY) do
    for _, w in ipairs(lista) do
      local trzecia, druga, szczebel, moc = w[1], w[2], w[3], w[4]
      if drabina == "specRapier" then
        -- Krzyz przymiotnik x rzeczownik. "3" jako osoba, bo rzeczownik nie
        -- mowi, kto ciosnal - decyduje reszta linii.
        for _, rz in ipairs(s.RZECZOWNIKI_RAN) do
          wpisz(trzecia .. " " .. rz, drabina, szczebel, 3, moc)
        end
      else
        -- "3" tam, gdzie forma jest wspolna dla obu osob (rzeczowniki speca):
        -- osoby nie da sie z niej odczytac, decyduje reszta linii.
        wpisz(trzecia, drabina, szczebel, 3, moc)
        if druga ~= trzecia then wpisz(druga, drabina, szczebel, 2, moc) end
      end
    end
  end
end

-- Szczebel drabiny na wspolna skale 1-9. Zero jest zarezerwowane dla ciosu,
-- ktory nie wszedl, wiec najslabsze trafienie to 1, a najmocniejsze 9.
function s.mocRany(drabina, szczebel)
  local n = s.RANY_DLUGOSC[drabina]
  if not n or not szczebel then return nil end
  local m = math.floor(szczebel / n * 9 + 0.5)
  if m < 1 then m = 1 elseif m > 9 then m = 9 end
  return m
end

-- Znajduje w tekscie NAJDLUZSZA znana fraze rany.
-- Zwraca: { fraza, drabina, szczebel, moc, osoba, od, do } albo nil.
--
-- Najdluzsza, bo frazy na siebie zachodza: "rozcina" jest w "paskudnie
-- rozcina", a "muska" w "ledwo muska". Krotsza trafilaby pierwsza i dalaby
-- za niska sile. (Paczka rozwiazuje to tak samo - jakaPozycjaOpisu bierze
-- najdluzsze dopasowanie.)
-- ZWRACANA FRAZA MA ORYGINALNA WIELKOSC LITER. Szukamy po kopii zapisanej
-- malymi (bo gra pisze "Nacinasz" na poczatku zdania i "nacinasz" w srodku),
-- ale wycinamy z oryginalu - inaczej selectString w Mudlecie nie znalazlby
-- tego fragmentu w linii i pomalowalibysmy to, co bylo zaznaczone wczesniej.
-- wl.txt.male nie zmienia dlugosci (dwubajtowe polskie litery mapuje na
-- dwubajtowe, a :lower() dziala bajt w bajt), wiec pozycje sa te same.
function s.rana(tekst)
  local orig = wl.txt.clean(tekst or "")
  local t = wl.txt.male(orig)
  if t == "" then return nil end
  local najlepsza, dlugosc, od, do_ = nil, 0, nil, nil
  for fraza, wpis in pairs(s.RANY_SLOWNIK) do
    if #fraza > dlugosc then
      local a, b = t:find(fraza, 1, true)
      if a then
        -- Granica slowa z obu stron: bez tego "rani" trafiloby w "zraniony",
        -- a "muska" w "muskularny" (nazwa moba! 2643 linie w logach).
        local przed = (a == 1) and " " or t:sub(a - 1, a - 1)
        local po = t:sub(b + 1, b + 1)
        if przed:match("^[%s,.:;!%-]$") and (po == "" or po:match("^[%s,.:;!%-]$")) then
          najlepsza, dlugosc, od, do_ = wpis, #fraza, a, b
        end
      end
    end
  end
  if not najlepsza then return nil end
  return {
    fraza = orig:sub(od, do_),
    drabina = najlepsza.drabina,
    szczebel = najlepsza.szczebel,
    -- Sila podana wprost w drabinie (specRapier) wygrywa nad przeliczeniem
    -- z dlugosci - patrz komentarz przy tej drabinie.
    moc = najlepsza.moc or s.mocRany(najlepsza.drabina, najlepsza.szczebel),
    osoba = najlepsza.osoba,
    od = od, do_ = do_,
  }
end

-- Celnosc ciosu (opisy_latwosci, 6 szczebli). To NIE jest sila - mocny cios
-- rzucony niezdarnie boli tyle samo. Przydaje sie tam, gdzie nic nie weszlo:
-- wtedy jest jedyna gradacja, jaka gra podaje.
s.celnosc = {
  ["szczesliwie"] = 1, ["ledwo"] = 1, ["niezdarnie"] = 1,
  ["z trudem"] = 2, ["z wysilkiem"] = 2,
  ["udanie"] = 3, ["wprawnie"] = 3, ["prosto"] = 3,
  ["gladko"] = 4, ["umiejetnie"] = 4,
  ["z latwoscia"] = 5, ["bez trudu"] = 5, ["bez problemu"] = 5,
  ["dokladnie"] = 6, ["perfekcyjnie"] = 6,
}
s.MAX.celnosc = 6

-- Jakosc uniku i parowania (przyslowki z wzorcow paczki - uniki_moje
-- i parowania_moje). Obie listy sa krotsze niz celnosc i maja inne slowa,
-- wiec to osobne drabiny, a nie ta sama.
s.jakoscUniku = {
  ["powolnie"] = 1, ["niezgrabnie"] = 2, ["nieporadnie"] = 3,
  ["szczesliwie"] = 4, ["niezrecznie"] = 5, ["niemrawo"] = 6,
  ["wprawnie"] = 7, ["pewnie"] = 8, ["plynnie"] = 9, ["prosto"] = 10,
  ["zwinnie"] = 11, ["zrecznie"] = 12, ["dynamicznie"] = 13,
  ["zgrabnie"] = 14, ["blyskawicznie"] = 15, ["mistrzowsko"] = 16,
  ["perfekcyjnie"] = 17,
}
s.jakoscParowania = {
  ["szczesliwie"] = 1, ["niemrawo"] = 2, ["z trudem"] = 3,
  ["z wysilkiem"] = 4, ["z mozolem"] = 5, ["pewnie"] = 6,
  ["zgrabnie"] = 7, ["umiejetnie"] = 8, ["wprawnie"] = 9,
  ["zrecznie"] = 10, ["zwinnie"] = 11, ["szybko"] = 12,
  ["perfekcyjnie"] = 13,
}

-- Zywiolak broni (opisy_mrany). To CECHA BRONI, nie ciosu: ten sam cios tym
-- samym mieczem zawsze dopisuje ogon z tej samej rodziny. Kolejnosc rodzin
-- jak w paczce; nazwy zywiolow nasze, bo paczka ich nie nazywa.
--
-- Zmierzone w czterech logach: 2667 linii z takim ogonem - i ANI JEDNA nie
-- byla dotad kolorowana. lod 1396, ziemia 653, iskra 607, mrok 11;
-- ogien i swiatlo zero razy (gracz nie ma takiej broni).
s.ZYWIOLAKI = {
  iskra = {
    "drobne iskierki wyladowan trzeszcza w ranie",
    "niebieskie iskry wyladowan skacza po ranie",
    "spore blekitne iskry przypalaja cialo",
    "niewielkie blyskawice wnikaja w cialo wokol, wstrzasajac nim spazmatycznie",
    "mocne wyladowanie skwierczy i wije sie niebieska blyskawica w ranie",
    "potezne wyladowanie rozswietla rane, rozchodzi sie zapach spalenizny i ozonu",
  },
  ziemia = {
    "cialo lekko sztywnieje wokol rany",
    "drobiny ziemi wnikaja w cialo",
    "cialo wokol rany kamienieje",
    "od rany rozchodzi sie siatka pekniec w kamieniejacym ciele",
    "fragmenty skamienialego ciala wykruszaja sie i wypadaja",
    "cialo przemienia sie w kamien",
  },
  ogien = {
    "slaby rozblysk ognia nieznacznie przypieka cialo",
    "niewielki wybuch ognia lekko przypala rane",
    "wybuch ognia okrywa rane, mocno ja przypalajac",
    "jezory szkarlatnego ognia liza rane, palac ja znacznie",
    "gwaltowna eksplozja ognia calkowicie zwegla rane",
  },
  lod = {
    "cialo wokol pokrywa sie cienka warstwa szronu",
    "niewielkie krysztaly lodu tworza sie w ranie",
    "zmrozone cialo peka",
    "zlodowaciale cialo kruszy sie i odpada",
    "wokol pryskaja zlodowaciale fragmenty wyrwanego ciala",
  },
  swiatlo = {
    "blekitna poswiata oswieca rane",
  },
  mrok = {
    "ciemna platanina mroku otula rane",
    "mroczna chmura cienia wnika w rane",
    "mroczne i splatane wzory mroku i smierci wpijaja sie w rane",
    "klab mrocznej eksplozji wije sie wokol rany rozkladajac cialo i kosci",
  },
}

s.ZYWIOLAKI_SLOWNIK = {}
do
  for zywiol, lista in pairs(s.ZYWIOLAKI) do
    for i, fraza in ipairs(lista) do
      s.ZYWIOLAKI_SLOWNIK[fraza] = { zywiol = zywiol, stopien = i, ile = #lista }
    end
  end
end

-- Ogon zywiolakowy w linii. Zwraca { fraza, zywiol, stopien, ile } albo nil.
-- Fraza wracana z oryginalna wielkoscia liter - tak samo, jak w s.rana.
function s.zywiolak(tekst)
  local orig = wl.txt.clean(tekst or "")
  local t = wl.txt.male(orig)
  if t == "" then return nil end
  local najlepszy, dlugosc, od, do_ = nil, 0, nil, nil
  for fraza, wpis in pairs(s.ZYWIOLAKI_SLOWNIK) do
    if #fraza > dlugosc then
      local a, b = t:find(fraza, 1, true)
      if a then najlepszy, dlugosc, od, do_ = wpis, #fraza, a, b end
    end
  end
  if not najlepszy then return nil end
  return { fraza = orig:sub(od, do_), zywiol = najlepszy.zywiol,
           stopien = najlepszy.stopien, ile = najlepszy.ile }
end

end
