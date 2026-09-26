-- ---------------------------------------------------------------------------
-- modules/wspolne/baza.lua - jedna warstwa zapisu (wl.baza).
--
-- PO CO TO ISTNIEJE. Stare skrypty zapisuja trwale dane na cztery rozne
-- sposoby: JSON przez io.open (Zielnik), table.save (Gornik), getVar/setVar
-- (licznik pogrzebow) i wlasna implementacja (Kalendarz). Kazdy z nich inaczej
-- reaguje na brak pliku i na blad zapisu.
--
-- Tutaj jest jeden sposob, oparty na sqlite Mudleta (db:create / db:add /
-- db:fetch / db:update / db:delete). To ta sama maszyneria, z ktorej korzysta
-- juz paczka warlock_scripts - stad pliki Database_*.db w profilu. Nie
-- wymyslamy nowego mechanizmu, tylko chowamy istniejacy za mniejszym API.
--
-- DWA SILNIKI, JEDNO API:
--   * "sqlite" - gdy istnieje globalne db (czyli: w Mudlecie). Dane trwale,
--                plik Database_<nazwa>.db w katalogu profilu.
--   * "pamiec" - gdy db nie ma (czyli: w tools/tests/). Te same operacje,
--                dane tylko w pamieci. Dzieki temu moduly zbudowane na tej
--                warstwie daja sie testowac bez Mudleta.
-- Silnik wybiera sie sam; wl.baza.silnik() mowi, ktory jest aktywny.
--
-- CZEGO NIE DA SIE SPRAWDZIC POZA GRA: sciezki sqlite. Testy jednostkowe
-- chodza po silniku pamieciowym. Zeby zweryfikowac te prawdziwa, wpisz w grze
--     wl baza test
-- - zrobi pelny obieg (zapis / odczyt / nadpisanie / usuniecie) na tabeli
-- roboczej i wypisze wynik krok po kroku.
-- ---------------------------------------------------------------------------

return function(wl)

local baza = {}
wl.baza = baza

-- Znacznik pola "czas zapisu". Uzycie w schemacie:  kiedy = wl.baza.CZAS
baza.CZAS = setmetatable({}, { __tostring = function() return "<czas>" end })

-- ===========================================================================
-- Czas w wierszach
-- ===========================================================================
-- Kolumna czasu wraca z sqlite Mudleta NIE jako tekst, tylko jako tablica
-- db:Timestamp { _timestamp = sekundy od epoki } (DB.lua 4.19.1,
-- db:_coerce_sheet). tostring() daje "table: 0x..." - tak manekin pokazywal
-- w grze ": 0e067b78" zamiast daty (log 17.09.2026), a testy tego nie
-- widzialy, bo zaslepka oddawala tekst. Silnik pamieciowy trzyma tekst
-- "YYYY-MM-DD HH:MM:SS". Te dwie funkcje sa jedynym miejscem, ktore wie
-- o obu postaciach:
--
--   wl.baza.czas(w.kiedy)              -> sekundy od epoki albo nil
--   wl.baza.czasTekst(w.kiedy, format) -> os.date(format) albo ""
--   wl.baza.teraz()                    -> wartosc do ZAPISU w kolumnie czasu
--                                         (sqlite: db:Timestamp(os.time());
--                                         db:update z tekstem konczy sie
--                                         bledem w db:_coerce)

function baza.czas(v)
  if type(v) == "number" then return v end
  if type(v) == "table" then
    local t = v._timestamp
    if type(t) == "number" then return t end
    return nil
  end
  local Y, M, D, h, m, s = tostring(v or ""):match("^(%d+)%-(%d+)%-(%d+)%s+(%d+):(%d+):?(%d*)")
  if not Y then return nil end
  return os.time{ year = tonumber(Y), month = tonumber(M), day = tonumber(D),
                  hour = tonumber(h), min = tonumber(m), sec = tonumber(s) or 0 }
end

function baza.czasTekst(v, format)
  local t = baza.czas(v)
  if not t then return "" end
  return os.date(format or "%Y-%m-%d %H:%M:%S", t)
end

function baza.teraz()
  local d = rawget(_G, "db")
  if type(d) == "table" and type(d.Timestamp) == "function" then
    return d:Timestamp(os.time())
  end
  return os.date("%Y-%m-%d %H:%M:%S")
end

-- Magazyn silnika pamieciowego zyje w _G.wl, wiec przezywa przeladowanie
-- zestawu - tak samo, jak plik sqlite przezywa restart Mudleta.
wl._bazaPamiec = wl._bazaPamiec or {}

local uchwyty = {}      -- cache uchwytow w obrebie jednego zaladowania
-- nazwa bazy -> { tabela = schemat }. Potrzebne, bo db:create wymazuje
-- schemat calej bazy przy kazdym wywolaniu (patrz baza.otworz).
local schematy = {}

local function maDb()
  local d = rawget(_G, "db")
  return type(d) == "table" and type(d.create) == "function"
end

local function terazTekst()
  if type(getTime) == "function" then
    local ok, t = pcall(getTime, true, "yyyy-MM-dd hh:mm:ss")
    if ok and t then return t end
  end
  return os.date("%Y-%m-%d %H:%M:%S")
end

-- ===========================================================================
-- Silnik: pamiec
-- ===========================================================================

local Pamiec = {}
Pamiec.__index = Pamiec

local function pasujeRekord(wiersz, kryteria)
  for k, v in pairs(kryteria or {}) do
    if wiersz[k] ~= v then return false end
  end
  return true
end

function Pamiec:_magazyn()
  local klucz = self.nazwa .. "/" .. self.tabela
  wl._bazaPamiec[klucz] = wl._bazaPamiec[klucz] or { nast = 1, dane = {} }
  return wl._bazaPamiec[klucz]
end

function Pamiec:dodaj(rekord)
  local m = self:_magazyn()
  local wiersz = { _row_id = m.nast }
  for kol, dom in pairs(self.pola) do
    local v = rekord[kol]
    if v == nil then
      if dom == baza.CZAS then v = terazTekst() else v = dom end
    end
    wiersz[kol] = v
  end
  m.nast = m.nast + 1
  m.dane[#m.dane + 1] = wiersz
  return true
end

function Pamiec:znajdz(kryteria)
  local out = {}
  for _, w in ipairs(self:_magazyn().dane) do
    if pasujeRekord(w, kryteria) then
      local kopia = {}
      for k, v in pairs(w) do kopia[k] = v end
      out[#out + 1] = kopia
    end
  end
  return out
end

function Pamiec:aktualizuj(wiersz)
  for _, w in ipairs(self:_magazyn().dane) do
    if w._row_id == wiersz._row_id then
      for k, v in pairs(wiersz) do w[k] = v end
      return true
    end
  end
  return false
end

function Pamiec:usun(kryteria)
  local m = self:_magazyn()
  local zostaje, ubyte = {}, 0
  for _, w in ipairs(m.dane) do
    if pasujeRekord(w, kryteria) then
      ubyte = ubyte + 1
    else
      zostaje[#zostaje + 1] = w
    end
  end
  m.dane = zostaje
  return ubyte
end

-- ===========================================================================
-- Silnik: sqlite (db: Mudleta)
-- ===========================================================================

local Sqlite = {}
Sqlite.__index = Sqlite

function Sqlite:dodaj(rekord)
  local wpis = {}
  for kol, dom in pairs(self.pola) do
    local v = rekord[kol]
    -- Pole CZAS zostawiamy puste, gdy nie podano wartosci - wypelni je sam
    -- sqlite (kolumna ma DEFAULT CURRENT_TIMESTAMP).
    if v == nil and dom ~= baza.CZAS then v = dom end
    if v ~= nil then wpis[kol] = v end
  end
  return db:add(self.arkusz, wpis) and true or false
end

-- db:fetch przyjmuje TABLICE warunkow i laczy je przez AND - dokladnie tak
-- robi counter2.lua w paczce warlock_scripts, czyli kod, ktory dziala na tym
-- profilu.
function Sqlite:_warunki(kryteria)
  local w = {}
  for k, v in pairs(kryteria or {}) do
    w[#w + 1] = db:eq(self.arkusz[k], v)
  end
  return w
end

-- PULAPKA, na ktora wszedlem za pierwszym razem (sprawdzone w zrodle Mudleta
-- 4.19.1, mudlet-lua/lua/DB.lua):
--
--   function db:fetch(sheet, query, ...)
--     ...
--     if query then sql = sql .. " WHERE " .. db:AND(unpack(query)) end
--
-- PUSTA TABLICA W LUA JEST PRAWDZIWA, a db:AND() bez argumentow zwraca "()".
-- Wiec przekazanie pustej listy warunkow dawalo "SELECT * FROM t WHERE ()" -
-- blad skladni SQL. I nie bylo tego widac, bo db:fetch_sql na bledzie zwraca
-- po prostu nil ("if we had a syntax error in our SQL, cur will be nil"),
-- czyli zero wierszy zamiast wyjatku.
--
-- Dlatego brak kryteriow musi oznaczac BRAK DRUGIEGO ARGUMENTU, a nie pusta
-- tablice.
function Sqlite:znajdz(kryteria)
  local w = self:_warunki(kryteria)
  local r
  if #w == 0 then
    r = db:fetch(self.arkusz)
  else
    r = db:fetch(self.arkusz, w)
  end
  return r or {}
end

function Sqlite:aktualizuj(wiersz)
  -- db:update wymaga _row_id (assert w zrodle) - stad zawsze podajemy rekord
  -- POBRANY z bazy, nigdy skladany recznie. Nic nie zwraca: przy bledzie SQL
  -- rzuca assertem.
  db:update(self.arkusz, wiersz)
  return true
end

function Sqlite:usun(kryteria)
  local w = self:_warunki(kryteria)

  if #w == 0 then
    -- db:delete traktuje query == true jako "kasuj wszystko" (pomija WHERE).
    local ile = #self:znajdz(nil)
    if ile > 0 then db:delete(self.arkusz, true) end
    return ile
  end

  -- Z kryteriami kasujemy wiersz po wierszu, przekazujac POBRANY rekord:
  -- db:delete dla tablicy wymaga pola _row_id i po nim buduje WHERE.
  -- Wolniej niz jedno DELETE, za to liczba skasowanych jest pewna.
  local ile = 0
  for _, wiersz in ipairs(self:znajdz(kryteria)) do
    db:delete(self.arkusz, wiersz)
    ile = ile + 1
  end
  return ile
end

-- ===========================================================================
-- Wspolne metody uchwytu
-- ===========================================================================

local Uchwyt = {}

-- Wstawia NOWY wiersz, zawsze. Do logow (loot, zabicia) - tam kazde zdarzenie
-- ma byc osobnym wpisem.
function Uchwyt:dodaj(rekord)
  return self.silnik:dodaj(rekord or {})
end

-- Wstawia albo nadpisuje, wg pol wypisanych w spec.klucz. Do katalogow
-- (bestiariusz, zbrojownia) - tam drugi opis tego samego moba ma poprawic
-- istniejacy wpis, a nie dolozyc kolejny.
-- Bez spec.klucz zachowuje sie jak :dodaj.
function Uchwyt:zapisz(rekord)
  rekord = rekord or {}
  if not self.klucz or #self.klucz == 0 then return self:dodaj(rekord) end

  local kryteria = {}
  for _, kol in ipairs(self.klucz) do
    if rekord[kol] == nil then
      wl.warn("baza " .. self.opis .. ": brak pola klucza " .. kol
              .. " - zapisuje jako nowy wiersz")
      return self:dodaj(rekord)
    end
    kryteria[kol] = rekord[kol]
  end

  local sa = self.silnik:znajdz(kryteria)
  if #sa == 0 then return self:dodaj(rekord) end
  if #sa > 1 then
    wl.warn("baza " .. self.opis .. ": klucz nie jest unikalny (" .. #sa
            .. " wierszy) - nadpisuje pierwszy")
  end

  local wiersz = sa[1]
  for kol in pairs(self.pola) do
    if rekord[kol] ~= nil then wiersz[kol] = rekord[kol] end
  end
  return self.silnik:aktualizuj(wiersz)
end

-- Kryteria to zwykla tablica { kolumna = wartosc }, laczona przez AND.
-- Brak albo pusta = wszystko.
function Uchwyt:znajdz(kryteria)
  return self.silnik:znajdz(kryteria)
end

function Uchwyt:jeden(kryteria)
  return self.silnik:znajdz(kryteria)[1]
end

function Uchwyt:wszystko()
  return self.silnik:znajdz(nil)
end

function Uchwyt:ile(kryteria)
  return #self.silnik:znajdz(kryteria)
end

function Uchwyt:usun(kryteria)
  return self.silnik:usun(kryteria)
end

-- ===========================================================================
-- Otwieranie
-- ===========================================================================

-- wl.baza.otworz{
--   nazwa  = "loot",                      -- plik Database_loot.db w profilu
--   tabela = "wpisy",                     -- domyslnie = nazwa
--   pola   = { co = "", gdzie = "", ile = 0, kiedy = wl.baza.CZAS },
--   klucz  = { "co", "gdzie" },           -- opcjonalne: po czym nadpisywac
--   indeks = { "co" },                    -- opcjonalne: przyspiesza szukanie
-- }
-- Typ kolumny bierze sie z wartosci domyslnej: "" to tekst, 0 to liczba,
-- wl.baza.CZAS to znacznik czasu.
function baza.otworz(spec)
  assert(type(spec) == "table", "wl.baza.otworz: oczekuje tablicy")
  assert(type(spec.nazwa) == "string" and spec.nazwa ~= "", "wl.baza.otworz: brak nazwy")
  assert(type(spec.pola) == "table" and next(spec.pola), "wl.baza.otworz: brak pol")

  local tabela = spec.tabela or spec.nazwa
  local id = spec.nazwa .. "/" .. tabela
  if uchwyty[id] then return uchwyty[id] end

  local h = setmetatable({
    opis = id, nazwa = spec.nazwa, tabela = tabela,
    pola = spec.pola, klucz = spec.klucz,
  }, { __index = Uchwyt })

  if maDb() then
    -- Schemat budujemy przy kazdym zaladowaniu - db:create jest idempotentne
    -- i samo dorabia brakujace kolumny w istniejacym pliku.
    local schemat = {}
    for kol, dom in pairs(spec.pola) do
      if dom == baza.CZAS then
        schemat[kol] = db:Timestamp("CURRENT_TIMESTAMP")
      else
        schemat[kol] = dom
      end
    end
    if spec.indeks and #spec.indeks > 0 then schemat._index = spec.indeks end

    -- PULAPKA MUDLETA (DB.lua 4.19.1, linia 452): db:create(nazwa, arkusze)
    -- robi `db.__schema[nazwa] = {}` i wpisuje tam TYLKO te arkusze, ktore
    -- dostal w tym wywolaniu. Drugie otworz() na tej samej bazie wymazuje wiec
    -- schemat pierwszej tabeli. Odczyt "wszystko" jeszcze dziala (db:fetch bez
    -- warunkow nie tyka kolumn), ale pierwsze uzycie KOLUMNY - czyli kazde
    -- :znajdz{...}, :jeden{...}, :zapisz{...} - wywala sie w metatabeli arkusza:
    --     DB.lua:1638: attempt to index field '?' (a nil value)
    -- Tak polegly "lazik exp cele" i "lazik exp start" (26.09.2026, trzy tabele
    -- w bazie wlexp), a wczesniej, po cichu, `L.ustaw` lazika: baza wllazik ma
    -- `ustawienia` i `mape`, wiec `ustawienia` nie zapisaly ani jednego wiersza
    -- (zero rekordow w pliku przy 1586 lokacjach w mapie).
    --
    -- Lek: pamietamy schematy WSZYSTKICH tabel kazdej bazy i za kazdym razem
    -- podajemy db:create pelny zestaw. Kopiujemy je przy podawaniu, bo
    -- db:create MUTUJE przekazane tablice (przenosi klucze "_index" do opcji
    -- i usuwa je z arkusza) - bez kopii drugie wywolanie zgubiloby indeksy.
    schematy[spec.nazwa] = schematy[spec.nazwa] or {}
    schematy[spec.nazwa][tabela] = schemat

    local ok, obiekt = pcall(function()
      local arkusze = {}
      for nazwaT, sch in pairs(schematy[spec.nazwa]) do
        local kopia = {}
        for k, v in pairs(sch) do kopia[k] = v end
        arkusze[nazwaT] = kopia
      end
      return db:create(spec.nazwa, arkusze)
    end)
    if ok and type(obiekt) == "table" and obiekt[tabela] then
      h.silnik = setmetatable({ arkusz = obiekt[tabela], pola = spec.pola }, Sqlite)
      h.rodzaj = "sqlite"
      -- Furtka: pelne API db: dla modulu, ktoremu to male nie wystarczy
      -- (np. db:fetch_sql do raportow).
      h.arkusz = obiekt[tabela]
    else
      wl.warn("baza " .. id .. ": db:create nie powiodlo sie (" .. tostring(obiekt)
              .. ") - przechodze na pamiec, dane NIE beda trwale")
    end
  end

  if not h.silnik then
    h.silnik = setmetatable({ nazwa = spec.nazwa, tabela = tabela, pola = spec.pola }, Pamiec)
    h.rodzaj = "pamiec"
  end

  uchwyty[id] = h
  return h
end

function baza.silnik()
  return maDb() and "sqlite" or "pamiec"
end

function baza.otwarte()
  local out = {}
  for id, h in pairs(uchwyty) do
    out[#out + 1] = { id = id, rodzaj = h.rodzaj, ile = h:ile() }
  end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

-- ===========================================================================
-- Samosprawdzenie - pelny obieg na tabeli roboczej
-- ===========================================================================
-- To jest ta czesc, ktorej testy poza gra nie dosiegna. Zwraca liste
-- { opis = ..., ok = true/false }, po jednym wpisie na krok.

-- Kazdy krok sprawdza JEDNA rzecz i nie moze przejsc "przy okazji".
--
-- Pierwsza wersja tego testu miala ten blad: kroki "czyszczenie" i "sprzatanie"
-- sprawdzaly tylko  ile() == 0  - a gdy odczyt bez kryteriow byl zepsuty
-- i zawsze zwracal zero wierszy, oba meldowaly "ok", nie kasujac niczego.
-- Dlatego teraz kazdy stan potwierdzamy DWOMA niezaleznymi sciezkami:
-- licznikiem (odczyt bez kryteriow) i odczytem po kluczu.
function baza.samosprawdzenie()
  local kroki = {}
  local function krok(opis, wynik)
    kroki[#kroki + 1] = { opis = opis, ok = wynik and true or false }
  end

  local ok, err = pcall(function()
    local t = baza.otworz{
      nazwa = "wl_test", tabela = "proba",
      pola = { klucz = "", wartosc = 0, kiedy = baza.CZAS },
      klucz = { "klucz" },
    }

    t:usun({})
    krok("czyszczenie tabeli (licznik)", t:ile() == 0)
    krok("czyszczenie tabeli (odczyt po kluczu, niezaleznie od licznika)",
         t:jeden{ klucz = "a" } == nil and t:jeden{ klucz = "b" } == nil)

    t:zapisz{ klucz = "a", wartosc = 1 }
    t:zapisz{ klucz = "b", wartosc = 2 }
    krok("zapis dwoch wierszy (licznik)", t:ile() == 2)
    krok("odczyt wszystkiego bez kryteriow", #t:wszystko() == 2)

    local a = t:jeden{ klucz = "a" }
    krok("odczyt po kluczu", a ~= nil and tonumber(a.wartosc) == 1)
    krok("pole czasu wypelnilo sie samo", a ~= nil and tostring(a.kiedy or "") ~= "")

    t:zapisz{ klucz = "a", wartosc = 42 }
    local a2 = t:jeden{ klucz = "a" }
    krok("nadpisanie zmienilo wartosc", a2 ~= nil and tonumber(a2.wartosc) == 42)
    krok("nadpisanie NIE dolozylo wiersza", t:ile() == 2)
    krok("nadpisanie nie ruszylo drugiego wiersza",
         (function() local b = t:jeden{ klucz = "b" }
            return b ~= nil and tonumber(b.wartosc) == 2 end)())

    krok("usuwanie po kryteriach zwraca liczbe skasowanych", t:usun{ klucz = "b" } == 1)
    krok("po usunieciu zostal jeden wiersz", t:ile() == 1)
    krok("usuniety wiersz jest nie do odczytania", t:jeden{ klucz = "b" } == nil)
    krok("nieusuniety wiersz dalej jest", t:jeden{ klucz = "a" } ~= nil)

    t:usun({})
    krok("sprzatanie (licznik)", t:ile() == 0)
    krok("sprzatanie (odczyt po kluczu, niezaleznie od licznika)",
         t:jeden{ klucz = "a" } == nil)
  end)

  if not ok then krok("wyjatek: " .. tostring(err), false) end
  return kroki
end

-- ===========================================================================
-- Aliasy diagnostyczne
-- ===========================================================================

wl.komenda{
  komenda = "wl baza", regex = "^wl baza$", sample = "wl baza",
  grupa = "diagnostyka", opis = "co jest otwarte w bazie i ile ma wierszy",
  code = function()
  wl.info("baza - silnik: " .. baza.silnik())
  local lista = baza.otwarte()
  if #lista == 0 then
    cecho("\n    brak otwartych tabel w tym zaladowaniu")
  end
  for _, x in ipairs(lista) do
    cecho(string.format("\n    %-28s %-7s %d wierszy", x.id, x.rodzaj, x.ile))
  end
  cecho("\n    sprawdzenie pelnego obiegu: <cyan>wl baza test<reset>\n")
  end,
}

wl.komenda{
  komenda = "wl baza test", regex = "^wl baza test$", sample = "wl baza test",
  grupa = "diagnostyka", opis = "pelny obieg zapis/odczyt/usuniecie na tabeli roboczej",
  code = function()
  wl.info("samosprawdzenie bazy (silnik: " .. baza.silnik() .. ")")
  local zle = 0
  for _, k in ipairs(baza.samosprawdzenie()) do
    if k.ok then
      cecho("\n    <green>ok  <reset> " .. k.opis)
    else
      zle = zle + 1
      cecho("\n    <red>BLAD<reset> " .. k.opis)
    end
  end
  if zle == 0 then
    cecho("\n    <green>caly obieg dziala<reset>\n")
  else
    cecho("\n    <red>niezaliczonych krokow: " .. zle .. "<reset>\n")
  end
  end,
}

end
