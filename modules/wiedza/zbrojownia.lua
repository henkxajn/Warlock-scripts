-- ---------------------------------------------------------------------------
-- modules/wiedza/zbrojownia.lua - baza przedmiotow (wl.zbrojownia).
--
-- Po co: wiekszosc przedmiotow w grze jest bez wartosci, ale co jakis czas
-- cos dobrego wypada z bossa albo z mocniejszego moba. Ta baza pamieta, CO
-- widziales, JAKIE MA STATYSTYKI i GDZIE to bylo - zeby dalo sie potem
-- zapytac "szukam szabli dla najemnika" i dostac liste z liczbami.
--
-- Dwie tabele, bo to dwie rozne rzeczy:
--   przedmioty  - jeden wiersz na nazwe przedmiotu. Nadpisywany przy kazdej
--                 ponownej ocenie (statystyki sa cecha przedmiotu, nie sztuki).
--   znaleziska  - po jednym wierszu na KAZDE spotkanie: gdzie i z czego.
--                 Ten sam przedmiot moze wypadac w kilku miejscach.
--
-- Lokacje bierzemy z GMCP (gmcp.Room.Info: nazwa, obszar, id), ktore dostarcza
-- paczka warlock_scripts. Nie parsujemy opisow lokacji.
--
-- Znalezisko ma kilka zrodel, i wazne jest, ktore (pole "skad"):
--   "ocen"     miejsce, w ktorym przedmiot zostal oceniony - nie mowi nic
--              o tym, skad pochodzi,
--   "cialo"    gracz wyciagnal to z ciala wlasnorecznie. Sygnal WARTOSCI:
--              wzial to swiadomie,
--   "rozklad"  cialo rozlozylo sie samo i gra wypisala, co w nim bylo.
--              PELNY SPIS wyposazenia moba - nie ranking wartosci,
--   "rytual"   podniesione z ziemi po rytuale pogrzebowym. Gra nie mowi,
--              czyje to bylo - dopinamy po zapamietanym rytuale, wiec taki
--              wpis jest NIEPEWNY (pewne = 0),
--   "ziemia"   podniesione z ziemi, bez mozliwosci ustalenia zrodla.
--
-- Nazwy w lupie sa w DOPELNIACZU, a w katalogu w MIANOWNIKU. Laczy je rdzen
-- liczony przez wl.lup, potwierdzany porownaniem slowo po slowie.
--
-- Zbroje daja sie juz porzadkowac liczbowo: poziom ochrony ("chroni wyjatkowo
-- zle / przyzwoicie / doskonale") uzywa tej samej 14-stopniowej drabiny
-- przyslowkow co parowanie i trafienia krytyczne - patrz wl.skale.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.ocen and wl.baza and wl.txt and wl.lup,
       "zbrojownia wymaga wl.ocen, wl.baza, wl.txt i wl.lup")

local zb = {}
wl.zbrojownia = zb

-- ===========================================================================
-- Tabele
-- ===========================================================================

local przedmioty = wl.baza.otworz{
  nazwa = "wl_przedmioty", tabela = "przedmioty",
  pola = {
    klucz = "", nazwa = "", biernik = "", rodzaj = "", typ = "",
    poswiata = "", splugawiony = 0, unikalny = 0,
    waga = 0, objetosc = 0, wartosc = 0,
    stanMax = 0, stanWartosc = 0, stanOpis = "", dopasowanie = "",
    okresZakres = "", okresWartosc = 0,
    -- bron
    reka = "", suma = 0,
    wywazenie = 0, skutecznosc = 0, parowanie = 0, szybkosc = 0, krytyczne = 0,
    statyOpis = "",
    -- typ broni tak, jak nazywa go gra w zdaniu o chwycie ("ten miecz",
    -- "ta szabla") - patrz wl.ocen; puste dla wpisow sprzed 17.09.2026
    typBroni = "",
    -- ROZRZUT OCEN. Wiki: ocena broni to w 2/3 bieglosc w danym typie,
    -- w 1/3 ocena obiektu, plus element losowy - ta sama bron oceniona dwa
    -- razy daje rozne slowa. Wpis nadpisuje sie ostatnia ocena, ale widelki
    -- min-max zostaja, zeby bylo widac, na ile liczbie mozna ufac.
    sumaMin = 0, sumaMax = 0, ochronaMin = 0, ochronaMax = 0,
    -- zbroja
    typZbroi = "", zakladaNa = "", ochrona = "", ochronaWartosc = 0,
    parowanieZbroi = "", parowanieZbroiWartosc = 0,
    -- bizuteria
    sloty = "",
    efekty = "", opis = "",
    ocen = 0, kiedy = wl.baza.CZAS,
  },
  klucz = { "klucz" },
  indeks = { "rodzaj", "typ" },
}

local znaleziska = wl.baza.otworz{
  nazwa = "wl_znaleziska", tabela = "znaleziska",
  pola = {
    -- klucz jest znany tylko dla wpisow z "ocen". Przy lupie gra podaje nazwe
    -- w dopelniaczu ("rogatego ciezkiego helmu") i dopiero rdzen pozwala
    -- polaczyc ja z katalogiem - patrz wl.lup.
    klucz = "", nazwa = "", rdzen = "", zrodlo = "", skad = "", ile = 0,
    -- pewne = 0 znaczy "dopiete na podstawie rytualu, nie z listy od gry"
    pewne = 1,
    -- gatunek to ostatnie slowo nazwy moba (wl.lup.gatunek). Warlock
    -- indywidualizuje moby przymiotnikami - w sesji z 14.09.2026 na 162 zabicia
    -- przypadlo 98 ROZNYCH pelnych nazw przy dziewieciu gatunkach - wiec
    -- szukanie po pelnej nazwie rozpoznawalo moba w 57% zabic, a po gatunku
    -- rozpoznaje w 97%.
    --
    -- Liczymy je RAZ, przy zapisie, i trzymamy w polu - zamiast liczyc w locie.
    -- Powod: zrodlo bywa zapisane w roznej formie (mianownik przy szkieletach),
    -- a raz uzgodniony klucz nie ma sie zmieniac przy kolejnej poprawce funkcji.
    gatunek = "",
    obszar = "", lokacja = "", idLokacji = "",
    kiedy = wl.baza.CZAS,
  },
  indeks = { "klucz", "rdzen", "zrodlo", "gatunek" },
}

zb.przedmioty = przedmioty
zb.znaleziska = znaleziska

-- ===========================================================================
-- Lokacja z GMCP
-- ===========================================================================

function zb.gdzieJestem()
  local g = rawget(_G, "gmcp")
  local info = g and g.Room and g.Room.Info
  if type(info) ~= "table" then return {} end
  return {
    obszar = tostring(info.obszar or ""),
    lokacja = tostring(info.nazwa or ""),
    idLokacji = tostring(info.id or ""),
  }
end

-- ===========================================================================
-- Typ przedmiotu (rzeczownik) - do szukania "szukam szabli"
-- ===========================================================================
-- Nazwy maja ksztalt "<przymiotniki> <rzeczownik> [otoczony <X> poswiata]".
-- Odcinamy ogon o poswiacie i bierzemy ostatnie slowo; dla "para butow"
-- i "para rekawiczek" zostawiamy oba, bo samo "butow" nic nie mowi.

function zb.typZNazwy(nazwa)
  local n = wl.txt.norm(nazwa)
  n = n:gsub("%s+otoczon%a*%s+.*$", "")
  local przedostatnie, ostatnie = n:match("(%S+)%s+(%S+)$")
  if przedostatnie == "para" then return przedostatnie .. " " .. ostatnie end
  return ostatnie or n
end

-- Dopasowanie zapytania do tekstu, odporne na polska odmiane. Uzytkownik
-- wpisze "szabli" albo "szable", a w bazie jest "szabla" - wiec probujemy
-- takze rdzenia, czyli zapytania skroconego o koncowke.
local function pasuje(tekst, zapytanie)
  tekst = wl.txt.norm(tekst)
  local q = wl.txt.norm(zapytanie)
  if q == "" then return true end
  if tekst:find(q, 1, true) then return true end

  -- Rdzen, czyli zapytanie skrocone o koncowke ("szabli" -> "szabl",
  -- "buty" -> "but"). Kluczowe zabezpieczenie to NIE dlugosc rdzenia, tylko
  -- to, ze musi on zaczynac SLOWO. Bez tego "miecz" skracalo sie do "mie"
  -- i znajdowalo "skorzane sMIErdzace spodnie"; z samym limitem dlugosci
  -- z kolei "buty" przestawalo znajdowac "para BUTow".
  for ile = 1, 2 do
    local rdzen = q:sub(1, #q - ile)
    if #rdzen >= 3 then
      if tekst:sub(1, #rdzen) == rdzen then return true end
      if tekst:find("%s" .. rdzen:gsub("(%W)", "%%%1"), 1) then return true end
    end
  end
  return false
end
zb.pasuje = pasuje

-- ===========================================================================
-- Zapis
-- ===========================================================================

local function efektyNaTekst(lista, rodzaj)
  if not lista or #lista == 0 then return "" end
  local czesci = {}
  for _, e in ipairs(lista) do
    czesci[#czesci + 1] = e.znak .. " " .. e.co
  end
  return (rodzaj and (rodzaj .. ": ") or "") .. table.concat(czesci, " | ")
end

local function stat(r, nazwa)
  local s = r.statystyki and r.statystyki[nazwa]
  return s and s.wartosc or 0
end

local function statyNaTekst(r)
  if not r.statystyki then return "" end
  local czesci = {}
  for _, n in ipairs({ "Wywazenie", "Skutecznosc", "Parowanie", "Szybkosc", "Obrazenia krytyczne" }) do
    local s = r.statystyki[n]
    if s then czesci[#czesci + 1] = n .. " " .. s.opis end
  end
  return table.concat(czesci, " | ")
end

-- ===========================================================================
-- Statystyki broni przychodzace OSOBNO
-- ===========================================================================
-- Gra potrafi przyslac tabelke statystyk z opoznieniem wzgledem reszty
-- "ocen" - wtedy nie miesci sie w tym samym bloku i przedmiot zapisalby sie
-- z zerami. Lapiemy ja wiec osobnym nasluchem i zszywamy tutaj, w obie
-- strony: statystyki moga przyjsc przed zapisem przedmiotu albo po nim.

local OKNO_ZSZYWANIA = 15      -- sekund

local function terazSek()
  if type(getEpoch) == "function" then
    local ok, t = pcall(getEpoch)
    if ok and tonumber(t) then return tonumber(t) end
  end
  return os.time()
end

zb.ostatni = nil          -- { klucz, czas } - ostatnio zapisany przedmiot
zb.oczekujaceStaty = nil  -- { dane, czas }  - statystyki bez przedmiotu

local function wpiszStatystyki(klucz, dane)
  local w = przedmioty:jeden{ klucz = klucz }
  if not w then return false end
  przedmioty:zapisz{
    klucz = klucz,
    suma = dane.suma or 0,
    wywazenie = dane.statystyki["Wywazenie"] and dane.statystyki["Wywazenie"].wartosc or 0,
    skutecznosc = dane.statystyki["Skutecznosc"] and dane.statystyki["Skutecznosc"].wartosc or 0,
    parowanie = dane.statystyki["Parowanie"] and dane.statystyki["Parowanie"].wartosc or 0,
    szybkosc = dane.statystyki["Szybkosc"] and dane.statystyki["Szybkosc"].wartosc or 0,
    krytyczne = dane.statystyki["Obrazenia krytyczne"] and dane.statystyki["Obrazenia krytyczne"].wartosc or 0,
    statyOpis = (function()
      local czesci = {}
      for _, n in ipairs({ "Wywazenie", "Skutecznosc", "Parowanie", "Szybkosc", "Obrazenia krytyczne" }) do
        local s = dane.statystyki[n]
        if s then czesci[#czesci + 1] = n .. " " .. s.opis end
      end
      return table.concat(czesci, " | ")
    end)(),
    rodzaj = "bron",
  }
  return true
end

-- Wolane, gdy zlapiemy sama tabelke statystyk. Jesli przed chwila zapisalismy
-- przedmiot bez statystyk - dopinamy je do niego. Jesli nie - odkladamy,
-- bo przedmiot moze dopiero nadejsc.
function zb.uzupelnijStatystyki(dane)
  if not dane then return false end
  local o = zb.ostatni
  if o and (terazSek() - o.czas) <= OKNO_ZSZYWANIA then
    local w = przedmioty:jeden{ klucz = o.klucz }
    if w and (tonumber(w.suma) or 0) == 0 then
      zb.oczekujaceStaty = nil
      return wpiszStatystyki(o.klucz, dane) and "dopiete" or false
    end
  end
  zb.oczekujaceStaty = { dane = dane, czas = terazSek() }
  return "odlozone"
end

-- Zapisuje rekord z wl.ocen.przedmiot. Zwraca wiersz i informacje, czy to
-- pierwsze spotkanie tego przedmiotu.
function zb.zapiszPrzedmiot(r)
  if not r or not r.klucz then return nil end

  -- ZIOLA NIE WCHODZA DO KATALOGU. Maja wlasny zielnik i nic po nich w bazie
  -- broni i zbroi: nie maja ani statystyk, ani ochrony, a wpadaly tu jako
  -- "inne" i zasmiecaly liste (12.09.2026 uzytkownik znalazl u siebie trzy).
  -- Rozpoznanie robi wl.ocen (pole r.ziolo); tutaj stoi druga bramka, bo to
  -- ten modul odpowiada za to, co trafia do katalogu.
  if r.ziolo then return nil, false end

  -- Statystyki, ktore przyszly PRZED przedmiotem.
  if not r.suma and zb.oczekujaceStaty
     and (terazSek() - zb.oczekujaceStaty.czas) <= OKNO_ZSZYWANIA then
    local d = zb.oczekujaceStaty.dane
    r.suma = d.suma
    r.statystyki = d.statystyki
    zb.oczekujaceStaty = nil
  end

  local byl = przedmioty:jeden{ klucz = r.klucz }
  local gdzie = zb.gdzieJestem()

  -- widelki ocen (patrz schemat): 0 znaczy "brak oceny", nie "ocena zero"
  local function widelki(nowa, staryMin, staryMax)
    nowa = tonumber(nowa) or 0
    staryMin, staryMax = tonumber(staryMin) or 0, tonumber(staryMax) or 0
    if nowa == 0 then return staryMin, staryMax end
    if staryMin == 0 then return nowa, math.max(nowa, staryMax) end
    return math.min(nowa, staryMin), math.max(nowa, staryMax)
  end
  local sumaMin, sumaMax = widelki(r.suma, byl and byl.sumaMin, byl and byl.sumaMax)
  local ochrMin, ochrMax = widelki(r.ochronaWartosc, byl and byl.ochronaMin, byl and byl.ochronaMax)

  przedmioty:zapisz{
    klucz = r.klucz,
    nazwa = r.nazwa or "",
    biernik = r.nazwaBiernik or "",
    rodzaj = r.rodzaj or "inne",
    typ = zb.typZNazwy(r.nazwa or ""),
    poswiata = r.poswiata or "",
    splugawiony = r.splugawiony and 1 or 0,
    unikalny = r.unikalny and 1 or 0,
    waga = r.waga or 0,
    objetosc = r.objetosc or 0,
    wartosc = r.wartosc or 0,
    stanMax = r.stanMax or 0,
    stanWartosc = r.stanWartosc or 0,
    -- Gdy gra podala liczbe gotowa (bo tekst przeszedl przez paczke),
    -- stanOpis jest pusty - wtedy wpisujemy slowny opis z "jest w X stanie".
    stanOpis = r.stanOpis or (r.stan and ("jest w " .. r.stan .. " stanie")) or "",
    dopasowanie = r.dopasowanie or "",
    okresZakres = r.okresZakres or "",
    okresWartosc = r.okresWartosc or 0,
    reka = r.reka or "",
    suma = r.suma or 0,
    wywazenie = stat(r, "Wywazenie"),
    skutecznosc = stat(r, "Skutecznosc"),
    parowanie = stat(r, "Parowanie"),
    szybkosc = stat(r, "Szybkosc"),
    krytyczne = stat(r, "Obrazenia krytyczne"),
    statyOpis = statyNaTekst(r),
    typBroni = r.typBroni or (byl and byl.typBroni) or "",
    sumaMin = sumaMin, sumaMax = sumaMax, ochronaMin = ochrMin, ochronaMax = ochrMax,
    typZbroi = r.typZbroi or "",
    zakladaNa = r.zakladaNa or "",
    ochrona = r.ochrona or "",
    ochronaWartosc = r.ochronaWartosc or 0,
    parowanieZbroi = r.parowanieZbroi or "",
    parowanieZbroiWartosc = r.parowanieZbroiWartosc or 0,
    sloty = r.slotyBizuterii or "",
    efekty = efektyNaTekst(r.efekty, r.efektyRodzaj),
    opis = r.opis or "",
    ocen = (byl and tonumber(byl.ocen) or 0) + 1,
  }

  -- Znalezisko odnotowujemy raz na lokacje, zeby powtorne ocenianie tego
  -- samego przedmiotu w tym samym miejscu nie zasmiecalo listy.
  if gdzie.idLokacji and gdzie.idLokacji ~= "" then
    local juz = znaleziska:jeden{ klucz = r.klucz, idLokacji = gdzie.idLokacji, skad = "ocen" }
    if not juz then
      znaleziska:dodaj{
        klucz = r.klucz, nazwa = r.nazwa or "",
        rdzen = wl.lup.rdzen(r.nazwa or ""), skad = "ocen", ile = 1, pewne = 1,
        gatunek = "",   -- wpis z "ocen" nie ma zrodla, wiec i gatunku
        obszar = gdzie.obszar or "", lokacja = gdzie.lokacja or "",
        idLokacji = gdzie.idLokacji or "",
      }
    end
  end

  zb.ostatni = { klucz = r.klucz, czas = terazSek() }
  return przedmioty:jeden{ klucz = r.klucz }, (byl == nil)
end

-- ===========================================================================
-- Szukanie
-- ===========================================================================

local KOLEJNOSC_RODZAJOW = { bron = 1, zbroja = 2, bizuteria = 3, inne = 4 }

-- Zwraca liste wierszy pasujacych do zapytania, posortowana tak, zeby
-- najlepsze byly na gorze: bronie po Sumie (to liczba od gry), reszta po
-- wartosci.
function zb.szukaj(zapytanie, rodzaj)
  local out = {}
  for _, w in ipairs(przedmioty:wszystko()) do
    local pasujeRodzaj = (rodzaj == nil or rodzaj == "" or w.rodzaj == rodzaj)
    if pasujeRodzaj and (pasuje(w.nazwa, zapytanie) or pasuje(w.typ, zapytanie)) then
      out[#out + 1] = w
    end
  end
  table.sort(out, function(a, b)
    local ra = KOLEJNOSC_RODZAJOW[a.rodzaj] or 9
    local rb = KOLEJNOSC_RODZAJOW[b.rodzaj] or 9
    if ra ~= rb then return ra < rb end
    -- Bronie porzadkuje Suma (liczba, ktora podaje sama gra), zbroje -
    -- poziom ochrony przelozony na liczbe przez wl.skale. Przy remisie
    -- decyduje wartosc w miedziakach.
    local sa = tonumber(a.suma) or 0
    local sb = tonumber(b.suma) or 0
    if a.rodzaj == "zbroja" then
      sa = tonumber(a.ochronaWartosc) or 0
      sb = tonumber(b.ochronaWartosc) or 0
    end
    if sa ~= sb then return sa > sb end
    return (tonumber(a.wartosc) or 0) > (tonumber(b.wartosc) or 0)
  end)
  return out
end

-- Gdzie ten przedmiot widziano.
--
-- Laczymy dwa swiaty: wpisy z "ocen" maja klucz (mianownik), a wpisy z lupu
-- tylko nazwe w dopelniaczu. Szukamy wiec po RDZENIU i potwierdzamy
-- porownaniem slowo po slowie, zeby rdzen, ktory komus sie przypadkiem zgadza,
-- nie wciagnal obcego przedmiotu.
function zb.gdzieZnaleziono(klucz, nazwa)
  nazwa = nazwa or klucz
  local rdzen = wl.lup.rdzen(nazwa)
  local out = {}
  for _, z in ipairs(znaleziska:znajdz{ rdzen = rdzen }) do
    if z.klucz == klucz or wl.lup.toSamo(z.nazwa, nazwa) then
      out[#out + 1] = z
    end
  end
  -- Wpisy sprzed wprowadzenia rdzenia (albo o pustej nazwie) dobieramy
  -- po kluczu, zeby nic nie zniknelo ze starej bazy.
  for _, z in ipairs(znaleziska:znajdz{ klucz = klucz }) do
    local juz = false
    for _, m in ipairs(out) do if m._row_id == z._row_id then juz = true break end end
    if not juz then out[#out + 1] = z end
  end
  return out
end

-- ===========================================================================
-- Lup
-- ===========================================================================
-- Zapisuje to, co wypadlo. Jeden wiersz na trojke (przedmiot, zrodlo, lokacja)
-- - kolejne takie same wypadniecia tylko podbijaja licznik, zeby lista miejsc
-- nie rosla przy kazdym zabitym goblinie.

-- ===========================================================================
-- Rzeczy podniesione z ziemi
-- ===========================================================================
-- Po RYTUALE cialo znika, a rzeczy leza na ziemi - i gra nie mowi, czyje one
-- byly. Jedynym sladem jest "Bierzesz <cos>." bez zrodla. Zapamietujemy wiec,
-- czyje cialo ostatnio zniknelo w TYM pokoju, i probujemy dopiac do niego to,
-- co gracz podnosi.
--
-- Nie zgadujemy jednak na sile. W jednym pokoju leza zwykle rzeczy z wielu
-- rozlozonych cial naraz. Przypisujemy tylko wtedy, gdy przedmiotu NIE ZNAMY
-- jeszcze z zadnego rozkladu w tym pokoju - bo rozklad podaje liste wprost,
-- wiec jesli cos stamtad pochodzi, juz to wiemy. Zostaje to, czego nie
-- wytlumaczyl zaden rozklad - czyli najczesciej ekwipunek po rytuale.
--
-- Takie dopiecie jest oznaczone jako NIEPEWNE (pewne = 0) i tak tez pokazywane.

local OKNO_RYTUALU = 180      -- sekund

zb.ostatniRytual = nil        -- { zrodlo, idLokacji, czas }

function zb.zapamietajRytual(zrodlo)
  local gdzie = zb.gdzieJestem()
  zb.ostatniRytual = {
    zrodlo = zrodlo,
    idLokacji = gdzie.idLokacji or "",
    czas = terazSek(),
  }
end

-- Czy ten przedmiot tlumaczy juz jakis rozklad ciala w tym pokoju?
local function znanyZRozkladu(rdzen, idLokacji)
  for _, z in ipairs(znaleziska:znajdz{ rdzen = rdzen, idLokacji = idLokacji }) do
    if z.skad == "rozklad" or z.skad == "cialo" then return true end
  end
  return false
end

-- Ktore zrodla mowia o WYPOSAZENIU GATUNKU, a nie o jednym okazie.
--
-- Zmierzone na prawdziwej bazie (609 wierszy, 49 roznych przedmiotow
-- z rozkladu): ZERO przedmiotow z rozkladu wystepuje u wiecej niz jednego
-- gatunku. Hobgoblin ma te same trzy czesci stroju u 25 na 25 cial.
-- Dla rzeczy branych Z CIALA jest odwrotnie - klejnoty i splugawione symbole
-- chodza po 4-8 gatunkach naraz (18 przeciekow na 49). Dlatego tylko te
-- rodzaje wolno uogolniac na gatunek.
local GATUNKOWE = {
  ["rozklad"] = true,        -- pelny spis tego, co mob NOSIL
  ["rozklad-pusty"] = true,  -- ten gatunek nie nosi nic
  ["oglad"] = true,          -- "ob cialo" / "ocen <mob>" - spis przed rozkladem
  ["walka"] = true,          -- bron widziana w reku podczas walki
}
zb.GATUNKOWE = GATUNKOWE

function zb.zapiszLup(rekord)
  if not rekord or not rekord.rzeczy then return 0 end
  if rekord.rodzaj == "pojemnik" then return 0 end       -- przekladanie, nie lup
  if rekord.rodzaj == "rytual" then
    zb.zapamietajRytual(rekord.zrodlo)
    return 0
  end

  local gdzie = zb.gdzieJestem()

  -- Rozklad ciala, przy ktorym mob nie zostawil NICZEGO. To tez jest wiedza:
  -- nastepnym razem nie ma na co czekac. Dziewiec zdarzen na 84 w profilu.
  -- Zapisujemy jeden wiersz-znacznik, bez nazwy przedmiotu.
  if rekord.rodzaj == "rozklad-pusty" then
    local zrodlo = rekord.zrodlo or ""
    if zrodlo == "" then return 0 end
    local kryteria = {
      rdzen = "", zrodlo = zrodlo,
      idLokacji = gdzie.idLokacji or "", skad = "rozklad-pusty",
    }
    local byl = znaleziska:jeden(kryteria)
    if byl then
      byl.ile = (tonumber(byl.ile) or 0) + 1
      znaleziska.silnik:aktualizuj(byl)
    else
      znaleziska:dodaj{
        klucz = "", nazwa = "", rdzen = "",
        zrodlo = zrodlo, skad = "rozklad-pusty", ile = 1, pewne = 1,
        gatunek = wl.lup.gatunek(zrodlo),
        obszar = gdzie.obszar or "", lokacja = gdzie.lokacja or "",
        idLokacji = gdzie.idLokacji or "",
      }
    end
    return 0
  end
  local ile = 0
  for _, surowa in ipairs(rekord.rzeczy) do
    local _, nazwa = wl.lup.ilosc(surowa)
    if nazwa ~= "" and not wl.lup.czyMonety(nazwa) then
      local rdzen = wl.lup.rdzen(nazwa)
      local zrodlo, skad, pewne = rekord.zrodlo or "", rekord.rodzaj, 1

      -- UWAGA: tylko "ziemia" wchodzi w okno rytualu. Rzeczy ze skrzyni albo
      -- urny maja ZNANE zrodlo, ktorym nie jest mob - dopiecie ich do swiezo
      -- pochowanego trupa byloby zmysleniem.
      if rekord.rodzaj == "ziemia" then
        local r = zb.ostatniRytual
        local swieze = r and (terazSek() - r.czas) <= OKNO_RYTUALU
                         and r.idLokacji == (gdzie.idLokacji or "")
        if swieze and not znanyZRozkladu(rdzen, gdzie.idLokacji or "") then
          zrodlo, skad, pewne = r.zrodlo, "rytual", 0
        end
      end

      local kryteria = {
        rdzen = rdzen,
        zrodlo = zrodlo,
        idLokacji = gdzie.idLokacji or "",
        skad = skad,
      }
      local byl = znaleziska:jeden(kryteria)
      if byl then
        byl.ile = (tonumber(byl.ile) or 0) + 1
        znaleziska.silnik:aktualizuj(byl)
      else
        znaleziska:dodaj{
          klucz = "", nazwa = nazwa, rdzen = rdzen,
          zrodlo = zrodlo, skad = skad, ile = 1, pewne = pewne,
          gatunek = wl.lup.gatunek(zrodlo),
          obszar = gdzie.obszar or "", lokacja = gdzie.lokacja or "",
          idLokacji = gdzie.idLokacji or "",
        }
      end
      ile = ile + 1
    end
  end
  return ile
end

-- ===========================================================================
-- Co warto wziac z tego moba
-- ===========================================================================
-- Odpowiedz na "nie wiedzialem, ze jest tam cos wartosciowego, i nie wzialem".
-- Po zabiciu sprawdzamy w bazie, co ten mob nosil, i mowimy, co z tego warto
-- wyciagnac z ciala - ZANIM sie rozlozy.
--
-- Trzymam je w jednym miejscu, zeby dalo sie je zmienic jedna linijka.
--
-- Sprawdzone na logu z 11.09.2026 (73 zabicia, 15 ocenionych przedmiotow):
-- kazdy z trzech progow lezy w PUSTEJ PRZERWIE miedzy smieciem a rzecza warta
-- uwagi, wiec zostaja bez zmian.
--   suma     - sumy broni w tamtej sesji: 2, 8, 12 i 17. Prog stoi w luce 13-17.
--   ochrona  - odczyty: szesc razy 1, po razie 4 i 5, trzy razy 8. Zejscie do 8
--              wpuscilo by koszule i tunike, KTORE NOSI KAZDY hobgoblin - czyli
--              podpowiedz przy kazdym zabiciu.
--   wartosc  - najdrozszy smiec 51 000, jedyna rzecz warta wzmianki 420 000.
--              Uwaga: ta liczba jest w jednostce z blednym przelicznikiem
--              srebra (MIGRACJA-UWAGI.md B10) - poprawka musi ruszyc obie naraz.
zb.progi = {
  suma = 15,          -- bron: wywazenie + skutecznosc, skala do 28
  ochrona = 9,        -- zbroja: poziom ochrony, skala do 14
  wartosc = 100000,   -- 4 zlote monety
  nieocenione = 1,    -- od ilu nieznanych rzeczy warto powiedziec "nie wiem"
  przypomnienieS = 30 * 60,  -- o tej samej nieocenionej rzeczy - raz na pol godziny
  okazy = 2,          -- u ilu ROZNYCH okazow gatunku trzeba widziec rzecz, zeby
                      -- przypisac ja calemu gatunkowi (patrz zb.coWypadaZ)
}

-- ===========================================================================
-- Przypomnienia o nieocenionych - z wygaszaniem
-- ===========================================================================
-- Log z 15.09.2026 (13:30-15:10): 146 zabic, 146 podpowiedzi "nie ocenialem
-- jeszcze: zakrzywionym ciezkim toporem" - hobgobliny w Morii macha ta sama
-- bronia, a modul walka.lua uczy sie jej z KAZDEJ walki. Podpowiedz po kazdym
-- zabiciu o tej samej rzeczy to szum, ktory zaslania te jedna, ktora ma
-- znaczenie. Dlatego o danej rzeczy przypominamy raz na progi.przypomnienieS;
-- gdy po odsianiu nic nie zostaje, milczymy.
--
-- Klucz to wl.txt.norm(nazwa) - "zakrzywionym ciezkim toporem" i "zakrzywiony
-- ciezki topor" to dla przypomnien wciaz dwie rozne rzeczy (narzednik z walki,
-- dopelniacz z rozkladu); to swiadome, bo laczenie ich przez rdzen skleilo by
-- tez "topor" z "toporkiem". Zapamietane tylko na czas sesji.

zb.przypomniane = {}

-- Zwraca te nazwy z listy, o ktorych dawno nie przypominalismy, i od razu
-- oznacza je jako przypomniane teraz. 'pamiec' to tablica licznikow - osobna
-- dla "nie ocenialem" (zb.przypomniane) i dla "warto wziac" (zb.przypomnianeWarte).
function zb.doPrzypomnienia(nazwy, terazS, pamiec)
  terazS = terazS or terazSek()
  pamiec = pamiec or zb.przypomniane
  local prog = tonumber(zb.progi.przypomnienieS) or 0
  local out = {}
  for _, n in ipairs(nazwy or {}) do
    local k = wl.txt.norm(n)
    if k ~= "" then
      local ostatnio = pamiec[k]
      if ostatnio == nil or (terazS - ostatnio) >= prog then
        pamiec[k] = terazS
        out[#out + 1] = n
      end
    end
  end
  return out
end

-- "warto wziac" tez raz na pol godziny na rzecz. Log 16.09.2026 22:24-23:20:
-- po KAZDYM z 22 orkow stala linia "warto wziac z ciala: ciezkie czarne
-- spodnie ochrona 9/14" - gatunek nosi je wszystkie, gracz juz je wzial
-- (i dal najemnikowi). Druga podpowiedz o tym samym nic nie wnosi.
zb.przypomnianeWarte = {}

-- Rzeczy, ktorych NIE MA sensu oceniac ani brac jako sprzet: klejnoty,
-- symbole, krysztaly, monety, ziola, trofea, pojemniki. Gracz i tak zbiera je
-- przez "wez kosztownosci z ciala", a "nie ocenialem jeszcze: splugawiony
-- symbol / przezroczysty teczowy krysztal" (log 17.09.2026) to szum.
-- Klasyfikacje robi plecak (modules/plecak.lua) - szukany w chwili wywolania,
-- bo laduje sie po zbrojowni; bez niego nic nie odsiewamy.
local NIE_SPRZET = { klejnoty = true, monety = true, magia = true, ziola = true, trofea = true, pojemniki = true }
function zb.czyKosztownosc(nazwa)
  local P = rawget(wl, "plecak")
  if not P or not P.rzeczBezWiedzy then return false end
  local ok, r = pcall(P.rzeczBezWiedzy, nazwa)
  return ok and r and NIE_SPRZET[r.kategoria] == true or false
end

-- Czy Ty albo najemnik macie to juz na sobie / w rekach (manekin zbrojmistrza)?
function zb.noszone(nazwa)
  local Z = rawget(wl, "zbrojmistrz")
  if not Z or not Z.stan then return false end
  local L = rawget(wl, "legendy")
  for _, kto in ipairs({ "ja", "najemnik" }) do
    local S = Z.stan[kto]
    for _, n in ipairs(S and S.noszone or {}) do
      if wl.txt.norm(n) == wl.txt.norm(nazwa) or (L and L.taSamaNazwa(n, nazwa, true)) then return true end
    end
    for _, b in ipairs(S and S.trzymane or {}) do
      local n = type(b) == "table" and b.nazwa or b
      if wl.txt.norm(n) == wl.txt.norm(nazwa) or (L and L.taSamaNazwa(n, nazwa, true)) then return true end
    end
  end
  return false
end

-- Czy ten wpis z katalogu zasluguje na uwage?
--
-- LEGENDA: rzecz z tabeli unikatow wiki (wl.legendy) przechodzi zawsze, tak
-- jak UNIKAT od gry - gra nie mowi w "ocen" o "zwieksza odwage" ani "poprawia
-- widzenie w ciemnosci", a wiki tak. Sprawdzane po nazwie, wiec dziala tez
-- dla rzeczy, ktorych jeszcze nie ocenilismy (patrz wartoZabrac).
function zb.warteUwagi(w)
  if not w then return false end
  if tonumber(w.unikalny) == 1 then return true, "UNIKAT" end
  local legendy = rawget(wl, "legendy")
  if legendy and legendy.unikat(w.nazwa) then return true, "LEGENDA" end
  if (tonumber(w.suma) or 0) >= zb.progi.suma then return true, "suma " .. w.suma end
  if (tonumber(w.ochronaWartosc) or 0) >= zb.progi.ochrona then
    return true, "ochrona " .. w.ochronaWartosc .. "/14"
  end
  if (tonumber(w.wartosc) or 0) >= zb.progi.wartosc then return true, "wartosc" end
  return false
end

-- Zwraca { warte = {...}, znane = n, nieocenione = n, nazwy = {...}, gatunkowe = n }.
--
-- "warte" to wpisy z katalogu, ktore przeszly prog. "nieocenione" to rzeczy,
-- ktore widzielismy u tego moba, ale nie mamy ich jeszcze w katalogu.
-- "nazwy" to ich nazwy - zeby dalo sie powiedziec CZEGO nie wiemy, a nie tylko
-- ile tego jest; sam licznik nie dawal sie na nic zamienic.
--
-- TRZECI BEZPIECZNIK klucza gatunkowego siedzi tutaj: licznik nieocenionych
-- podbijaja WYLACZNIE trafienia dokladne. Bez tego komunikat "nic wartego
-- uwagi; N rzeczy jeszcze nie ocenialem" wyskakiwalby przy 210 z 218 zabic,
-- czyli po kazdym zabitym goblinie - a wlasnie temu mialy zapobiec progi.
function zb.wartoZabrac(mob)
  local widziane, warte, nazwy = {}, {}, {}
  local znane, nieocenione, gatunkowe = 0, 0, 0

  -- Katalog czytamy RAZ, nie raz na przedmiot: to odczyt calej tabeli z bazy.
  local katalog = przedmioty:wszystko()

  for _, z in ipairs(zb.coWypadaZ(mob)) do
    -- wiersz-znacznik "ten mob nic nie nosil" nie jest przedmiotem
    if z.skad ~= "rozklad-pusty" and not widziane[z.rdzen] then
      widziane[z.rdzen] = true
      znane = znane + 1

      -- Znajdz ten przedmiot w katalogu. Lup podaje dopelniacz, katalog
      -- mianownik - laczy je rdzen, potwierdza porownanie slowo po slowie.
      local wpis = nil
      for _, p in ipairs(katalog) do
        if wl.lup.rdzen(p.nazwa) == z.rdzen and wl.lup.toSamo(p.nazwa, z.nazwa) then
          wpis = p
          break
        end
      end

      local zGatunku = (z.trafienie == "gatunkowe")
      if zGatunku then gatunkowe = gatunkowe + 1 end

      if wpis then
        local tak, powod = zb.warteUwagi(wpis)
        if tak then
          warte[#warte + 1] = {
            wpis = wpis, powod = powod, skad = z.skad,
            trafienie = z.trafienie or "dokladne",
            -- u ktorego okazu to widziano; przy trafieniu gatunkowym gracz
            -- ma widziec, ze to byl INNY mob tego samego gatunku
            uMoba = z.zrodlo or "",
          }
        end
      elseif not zGatunku then
        -- Rzecz nieoceniona, ale z tabeli unikatow wiki: mowimy o niej jak
        -- o wartej uwagi, z tym, co wie wiki, zamiast "nie ocenialem".
        -- Wpis jest zastepczy (bez liczb), bo w katalogu go nie ma.
        local legendy = rawget(wl, "legendy")
        local legenda = legendy and legendy.unikat(z.nazwa or "")
        if legenda then
          warte[#warte + 1] = {
            wpis = { nazwa = z.nazwa or "", wartosc = 0, klucz = "" },
            powod = "LEGENDA", skad = z.skad, trafienie = z.trafienie or "dokladne",
            uMoba = z.zrodlo or "", legenda = legenda,
          }
        elseif not zb.czyKosztownosc(z.nazwa or "") then
          nieocenione = nieocenione + 1
          nazwy[#nazwy + 1] = z.nazwa or ""
        end
      end
    end
  end

  -- To, co ktos z was juz nosi, przeszlo TYLKO przez prog sumy/ochrony
  -- (nie przez wartosc, UNIKAT ani LEGENDE) - nie ma po co brac drugiego.
  local przesiane = {}
  for _, x in ipairs(warte) do
    local powodLiczbowy = x.powod ~= "UNIKAT" and x.powod ~= "LEGENDA" and x.powod ~= "wartosc"
    if powodLiczbowy and zb.noszone(x.wpis.nazwa) then
      x.noszone = true
    else
      przesiane[#przesiane + 1] = x
    end
  end
  warte = przesiane

  table.sort(warte, function(a, b)
    -- legendy z wiki na gorze, reszta po wartosci
    local la, lb = a.powod == "LEGENDA", b.powod == "LEGENDA"
    if la ~= lb then return la end
    return (tonumber(a.wpis.wartosc) or 0) > (tonumber(b.wpis.wartosc) or 0)
  end)
  return {
    warte = warte, znane = znane, nieocenione = nieocenione,
    nazwy = nazwy, gatunkowe = gatunkowe,
  }
end

-- Co wypada z danego moba.
--
-- Dwa sposoby dopasowania, bo pytanie moze miec dwa ksztalty:
--   "ork"                     - jedno slowo, czesc nazwy -> pasuje()
--   "cuchnacy dlugoreki ork"  - cala nazwa w MIANOWNIKU, a w bazie siedzi
--                               dopelniacz z komunikatu gry -> wl.lup.toSamo()
-- pasuje() radzi sobie z odmiana jednego slowa, ale nie calej frazy naraz.
-- Czy zapytanie trafia w NAZWE moba na granicy slowa?
--
-- Nie uzywamy tu pasuje(), bo ono szuka zwyklym podciagiem - a "gobor" jest
-- podciagiem "hobgobora". W tej sesji gobor ma 56 zabic, a hobgobor 28, i sa
-- to gatunki o ZUPELNIE innym wyposazeniu, wiec mieszanie ich psuje odpowiedz.
-- Tutaj zapytanie musi zaczynac slowo. Koncowke odmiany scinamy tak samo jak
-- pasuje() - o jeden albo dwa znaki, nie ponizej trzech.
local function trafiaWZrodlo(zrodlo, zapytanie)
  local q = wl.txt.norm(zapytanie)
  if q == "" then return false end
  local z = wl.txt.norm(zrodlo)

  -- Zapytanie WIELOWYRAZOWE to cala nazwa moba - tu porownanie slowo po slowie
  -- nie ma sensu i jest wrecz szkodliwe: "cuchnacego" jest przedrostkiem frazy
  -- "cuchnacego dlugorekiego orka", wiec KAZDY mob zaczynajacy sie tym slowem
  -- trafialby w kazde zapytanie zaczynajace sie tak samo. Dla fraz zostaje
  -- zwykly podciag; przypadek "ta sama nazwa, inny przypadek" i tak obsluguje
  -- wczesniej wl.lup.toSamo.
  if q:find(" ", 1, true) then return z:find(q, 1, true) ~= nil end

  for slowo in z:gmatch("%S+") do
    -- Wspolny przedrostek musi siegac niemal konca krotszego z dwoch slow:
    -- dopuszczamy roznice JEDNEGO znaku, czyli tyle, ile robi odmiana
    -- ("gobor"/"gobora", "szkielet"/"szkieletu").
    --
    -- Skracanie zapytania o dwa-trzy znaki, jak robi pasuje(), jest tu za
    -- luzne: "gobor" skrocone do "gob" lapie "goblina" - a to inny gatunek
    -- o innym wyposazeniu. Ten sam ksztalt bledu co kolizja rdzenia
    -- hobgoblin/hobgobor, tylko o jedno pietro wyzej.
    local wspolne = 0
    for i = 1, math.min(#q, #slowo) do
      if q:sub(i, i) ~= slowo:sub(i, i) then break end
      wspolne = i
    end
    local prog = math.max(3, math.min(#q, #slowo) - 1)
    if wspolne >= prog then return true end
  end
  return false
end

-- Zostawia z trafien gatunkowych tylko te rzeczy, ktore widziano u co
-- najmniej zb.progi.okazy ROZNYCH okazow gatunku. Trafienia dokladne
-- i szukane przechodza bez zmian.
--
-- Okaz = zrodlo wiersza z dokladnoscia do przypadka: "Wielki potezny
-- minotaur" (walka), "wielki potezny minotaur" (oglad) i "wielkiego poteznego
-- minotaura" (rozklad) to ten sam mob - laczy je wl.lup.toSamo, tak jak
-- wszedzie indziej w tym module. Bez tego jeden boss ogladniety i pochowany
-- liczylby sie za dwoch.
function zb.odsiejJednookazowe(wiersze)
  local prog = tonumber(zb.progi.okazy) or 1
  if prog <= 1 then return wiersze end

  -- rdzen przedmiotu -> { ile = rozne okazy, kubelki = { rdzen okazu -> zrodla } }
  --
  -- toSamo porownuje slowo po slowie i jest drogie, a hobgoblin ma w bazie
  -- ~330 okazow z walki: wprost "kazdy z kazdym" dawalo 90 ms na zabicie.
  -- Dlatego okazy najpierw wpadaja do kubelkow po wl.lup.rdzen (toSamo wymaga
  -- wspolnego poczatku >= 3 znakow w kazdym slowie, wiec dwa okazy uznane za
  -- ten sam MUSZA miec ten sam rdzen - kubelek niczego nie gubi), a liczenie
  -- konczy sie, gdy prog jest osiagniety.
  local okazy = {}
  for _, z in ipairs(wiersze) do
    if z.trafienie == "gatunkowe" then
      local o = okazy[z.rdzen]
      if not o then
        o = { ile = 0, kubelki = {} }
        okazy[z.rdzen] = o
      end
      if o.ile < prog then
        local k = wl.lup.rdzen(z.zrodlo)
        local kubelek = o.kubelki[k]
        if not kubelek then
          kubelek = {}
          o.kubelki[k] = kubelek
        end
        local nowy = true
        for _, inny in ipairs(kubelek) do
          if wl.lup.toSamo(inny, z.zrodlo) then
            nowy = false
            break
          end
        end
        if nowy then
          kubelek[#kubelek + 1] = z.zrodlo
          o.ile = o.ile + 1
        end
      end
    end
  end

  local out = {}
  for _, z in ipairs(wiersze) do
    if z.trafienie ~= "gatunkowe" or (okazy[z.rdzen] and okazy[z.rdzen].ile >= prog) then
      out[#out + 1] = z
    end
  end
  return out
end

-- Co wypada z danego moba.
--
-- Kazdy wiersz dostaje pole `trafienie`:
--   "dokladne"  - ten sam okaz (cala nazwa, z dokladnoscia do przypadka)
--   "szukane"   - zapytanie jest slowem z nazwy ("zb z gobor")
--   "gatunkowe" - inny okaz TEGO SAMEGO gatunku
--
-- Gatunkowe idzie WYLACZNIE z rodzajow opisujacych wyposazenie gatunku
-- (GATUNKOWE wyzej) i nigdy z wpisow niepewnych. To nie jest ostroznosc na
-- zapas: bez tych dwoch warunkow podpowiedz po zabiciu wyskakiwala w symulacji
-- 118 razy na 218 zabic, z czego 110 to byly dwa jednorazowe przedmioty
-- jednego moba-wariantu, rozlane na caly gatunek.
--
-- CZWARTY BEZPIECZNIK (16.09.2026): rzecz widziana u JEDNEGO okazu nie jest
-- wyposazeniem gatunku. Boss "silny wielki gobor" ("ocen" na zywo, wiec
-- pewne = 1 i skad = oglad - oba poprzednie bezpieczniki przeszedl) nosi
-- "matowy solidny kirys otoczony delikatna szara poswiata" - i przez to po
-- KAZDYM z 50 zwyklych goborow w sesji stala linia "warto wziac z ciala:
-- matowy solidny kirys ... ^ u innego gobor: silny wielki gobor". Zaden z 20
-- rozkladow gobora w tej sesji kirysu nie mial. To samo z "Wielki potezny
-- minotaur" (buzdygan i plaszcz z poswiata) na zwyklych minotaurach.
-- Symulacja na bazie uzytkownika i 232 zabiciach z logow 16.09: 59 podpowiedzi
-- "warto wziac" -> 3, i wszystkie 3 to trafienia dokladne (bossy same w sobie);
-- zadna prawdziwa podpowiedz nie przepadla. Okazy liczymy z dokladnoscia do
-- przypadka gramatycznego (walka daje mianownik "Wielki potezny minotaur",
-- rozklad dopelniacz "wielkiego poteznego minotaura" - to JEDEN okaz).
function zb.coWypadaZ(zapytanie)
  local out = {}
  local gatunekQ = wl.lup.gatunek(zapytanie)
  for _, z in ipairs(znaleziska:wszystko()) do
    if z.zrodlo ~= "" then
      local trafienie = nil
      if wl.lup.toSamo(z.zrodlo, zapytanie) then
        trafienie = "dokladne"
      elseif trafiaWZrodlo(z.zrodlo, zapytanie) then
        trafienie = "szukane"
      elseif gatunekQ ~= "" and GATUNKOWE[z.skad]
             and (tonumber(z.pewne) or 1) == 1
             and (z.gatunek or "") == gatunekQ then
        trafienie = "gatunkowe"
      end
      if trafienie then
        z.trafienie = trafienie
        out[#out + 1] = z
      end
    end
  end
  out = zb.odsiejJednookazowe(out)
  -- Dokladne przed szukanym, szukane przed gatunkowym - a dopiero w obrebie
  -- jednej klasy jak dotad: po zrodle, potem po czestosci.
  local waga = { dokladne = 1, szukane = 2, gatunkowe = 3 }
  table.sort(out, function(a, b)
    local wa, wb = waga[a.trafienie] or 9, waga[b.trafienie] or 9
    if wa ~= wb then return wa < wb end
    if a.zrodlo ~= b.zrodlo then return a.zrodlo < b.zrodlo end
    return (tonumber(a.ile) or 0) > (tonumber(b.ile) or 0)
  end)
  return out
end

-- ===========================================================================
-- Uzupelnienie gatunku w wierszach sprzed tej zmiany
-- ===========================================================================
-- db:create dolozy kolumne do istniejacej tabeli, ale jej NIE wypelni - stare
-- wiersze maja tam pustke albo NULL (co dokladnie, zalezy od sqlite; dlatego
-- sprawdzamy oba). W prawdziwej bazie uzytkownika to 521 wierszy z niepustym
-- zrodlem. Bez tego przebiegu klucz gatunkowy dzialalby wylacznie dla rzeczy
-- znalezionych PO wdrozeniu, a cala dotychczasowa wiedza zostalaby niewidoczna.
--
-- Przebieg jest leniwy i samoczynnie cichnie: po pierwszym razie nie ma juz
-- czego uzupelniac, wiec kolejne przeladowania tylko przegladaja tabele.

function zb.uzupelnijGatunki()
  local ile = 0
  for _, z in ipairs(znaleziska:wszystko()) do
    local ma = z.gatunek
    if (ma == nil or ma == "") and (z.zrodlo or "") ~= "" then
      z.gatunek = wl.lup.gatunek(z.zrodlo)
      if z.gatunek ~= "" then
        znaleziska.silnik:aktualizuj(z)
        ile = ile + 1
      end
    end
  end
  return ile
end

zb.gatunkiUzupelnione = zb.uzupelnijGatunki()

function zb.podsumowanie()
  local out = { razem = 0, wg = {} }
  for _, w in ipairs(przedmioty:wszystko()) do
    out.razem = out.razem + 1
    out.wg[w.rodzaj] = (out.wg[w.rodzaj] or 0) + 1
  end
  return out
end

end
