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
-- CZEGO TU JESZCZE NIE MA:
--   * zrodla z lootu - "Bierzesz X z ciala Y" zapisze dopiero logger lootu.
--     Na razie znalezisko to miejsce, w ktorym przedmiot ZOSTAL OCENIONY.
--   * porzadku dla zbroi. Bron ma wlasna liczbe od gry (Suma), a zbroja
--     tylko slowo ("chroni przyzwoicie/doskonale") i nie znam pelnej skali
--     tych slow. Do czasu, az zbiore ich komplet z logow, zbroje sortuja sie
--     po wartosci, a slowo jest pokazywane jak przyszlo.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.ocen and wl.baza and wl.txt, "zbrojownia wymaga wl.ocen, wl.baza i wl.txt")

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
    stanMax = 0, dopasowanie = "", okresZakres = "",
    -- bron
    reka = "", suma = 0,
    wywazenie = 0, skutecznosc = 0, parowanie = 0, szybkosc = 0, krytyczne = 0,
    statyOpis = "",
    -- zbroja
    typZbroi = "", zakladaNa = "", ochrona = "",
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
    klucz = "", nazwa = "", zrodlo = "", skad = "",
    obszar = "", lokacja = "", idLokacji = "",
    kiedy = wl.baza.CZAS,
  },
  indeks = { "klucz", "obszar" },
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
  for ile = 1, 2 do
    if #q - ile >= 3 then
      if tekst:find(q:sub(1, #q - ile), 1, true) then return true end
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

-- Zapisuje rekord z wl.ocen.przedmiot. Zwraca wiersz i informacje, czy to
-- pierwsze spotkanie tego przedmiotu.
function zb.zapiszPrzedmiot(r)
  if not r or not r.klucz then return nil end

  local byl = przedmioty:jeden{ klucz = r.klucz }
  local gdzie = zb.gdzieJestem()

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
    dopasowanie = r.dopasowanie or "",
    okresZakres = r.okresZakres or "",
    reka = r.reka or "",
    suma = r.suma or 0,
    wywazenie = stat(r, "Wywazenie"),
    skutecznosc = stat(r, "Skutecznosc"),
    parowanie = stat(r, "Parowanie"),
    szybkosc = stat(r, "Szybkosc"),
    krytyczne = stat(r, "Obrazenia krytyczne"),
    statyOpis = statyNaTekst(r),
    typZbroi = r.typZbroi or "",
    zakladaNa = r.zakladaNa or "",
    ochrona = r.ochrona or "",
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
        klucz = r.klucz, nazwa = r.nazwa or "", skad = "ocen",
        obszar = gdzie.obszar or "", lokacja = gdzie.lokacja or "",
        idLokacji = gdzie.idLokacji or "",
      }
    end
  end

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
    local sa, sb = tonumber(a.suma) or 0, tonumber(b.suma) or 0
    if sa ~= sb then return sa > sb end
    return (tonumber(a.wartosc) or 0) > (tonumber(b.wartosc) or 0)
  end)
  return out
end

function zb.gdzieZnaleziono(klucz)
  return znaleziska:znajdz{ klucz = klucz }
end

function zb.podsumowanie()
  local out = { razem = 0, wg = {} }
  for _, w in ipairs(przedmioty:wszystko()) do
    out.razem = out.razem + 1
    out.wg[w.rodzaj] = (out.wg[w.rodzaj] or 0) + 1
  end
  return out
end

end
