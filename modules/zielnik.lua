-- ---------------------------------------------------------------------------
-- modules/zielnik.lua - zielnik (wl.zielnik).
--
-- Nastepca skryptu "Zielnik nowy" z profilu (v2.7a). Co robi:
--
--   1. Po "Znajdujesz <ziolo>." mowi od razu, co znalazles (gatunek z bazy),
--      dolicza znalezisko i miejsce (obszar z GMCP) i - jesli tak ustawiono -
--      wysyla "ocen <ziolo>". PELNA NAZWA, nie "ocen ziolo": tamto ocenialo
--      pierwsze ziolo w ekwipunku, a nie to znalezione, i w 11 na 98
--      przypadkow z logow (11-15.09.2026) opis trafial do ZLEGO wpisu.
--      Stad w starej bazie opis poziomki pod "czerwony maly owoc - Malina".
--   2. Blok "ocen" ziola (dostarcza go nasluch zbrojowni - wl.ocen rozpoznaje
--      ziolo po linii "Wiesz jak rozpoznac...") rozbiera na gatunek, lacine,
--      dzialanie, znajomosc, wage i cene, i zapisuje do bazy. Gatunek
--      rozpoznaje wl.ziola (slownik + lacina) - 47/47 opisow z logow, stary
--      zielnik: 18 z 37 wpisow bez nazwy.
--   3. Komenda "zielnik": lista, karta ziola, gdzie rosnie, nazwanie recznie,
--      notki, tryb auto-oceny. Rysowane na karcie zielnika (wl.widok.karta).
--
-- CZEGO NIE ROBI: nie zbiera ziol sam (od tego jest Lazik), nie chowa ich
-- do sloika, nie sprzedaje. Jedyne, co wysyla do gry, to "ocen <ziolo>" po
-- znalezieniu (wylaczalne: zielnik auto nie) i awaryjne "ocen ziolo", gdy
-- gra odpowie "Co chcesz ocenic?".
--
-- STARY ZIELNIK Z PROFILU. Dopoki skrypt "Zielnik nowy" jest w profilu
-- wlaczony, przy starcie Mudleta zaklada wlasne triggery na "Znajdujesz"
-- i sam wysyla "ocen ziolo" - dwa zielniki naraz to dwie oceny. Dlatego ten
-- modul przy ladowaniu USYPIA go (Herb.disable() - jego wlasna funkcja,
-- ubija jego triggery) i zdejmuje jego alias "/zielnik". Wlasciwe wylaczenie
-- w profilu: tools/profil_wylacz_przejete.py (Mudlet musi byc zamkniety).
-- Stara baza zielnik_db.json jest czytana RAZ, przy pierwszym uruchomieniu
-- na pustej bazie, i nie jest ruszana.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.baza and wl.widok and wl.ziola and wl.ocen,
       "zielnik wymaga wl.txt, wl.baza, wl.widok, wl.ziola i wl.ocen")

local Z = {}
wl.zielnik = Z

local W = wl.widok
local K = W.karta
local txt = wl.txt

-- ===========================================================================
-- Baza
-- ===========================================================================
-- Klucz wpisu: MIANOWNIK nazwy z gry ("dlugi prosty lisc"), znormalizowany.
-- Gra podaje go w zdaniu o wadze; "Znajdujesz" i naglowek "ocen" maja
-- BIERNIK ("dlugiego prostego liscia" - dla grzybow rozni sie od mianownika),
-- wiec trzymamy oba, a szukamy po tym, ktory mamy pod reka.

local ziola = wl.baza.otworz{
  nazwa = "wlzielnik", tabela = "ziola",
  pola = {
    klucz = "", nazwa = "", biernik = "",
    gatunek = "", lacina = "", jak = "",      -- jak: lacina/wstecz/nawias/rdzen/reka/import
    opis = "", tagi = "", notka = "",
    takze = "",                               -- inne gatunki widziane pod TA SAMA nazwa ("Borowik szlachetny 'Boletus edulis'")
    mnoga = "",                               -- liczba mnoga nazwy, jak pisze ja gra ("dwa poduszkowate pekate grzyby")
    waga = 0, objetosc = 0, wartosc = 0,      -- wartosc w miedziakach, za sztuke
    znajomosc = "",                           -- "RZGK" - patrz wl.ziola.znajomosc
    ile = 0, pierwszy = wl.baza.CZAS, ostatni = "",
  },
  klucz = { "klucz" }, indeks = { "klucz" },
}
local miejsca = wl.baza.otworz{
  nazwa = "wlzielnikmiejsca", tabela = "miejsca",
  pola = { klucz = "", obszar = "", lokacja = "", idLokacji = "", ile = 0, ostatni = "" },
  klucz = { "klucz", "idLokacji" }, indeks = { "klucz" },
}
local ustawienia = wl.baza.otworz{
  nazwa = "wlzielnikust", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
Z.ziola, Z.miejsca = ziola, miejsca

local function teraz()
  return os.date("%Y-%m-%d %H:%M")
end

-- Lokacja z GMCP paczki warlock_scripts (jak w zbrojowni).
function Z.gdzieJestem()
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
-- Ustawienia
-- ===========================================================================
-- auto: "zawsze" - ocen po kazdym znalezieniu (jak stary zielnik)
--       "nowe"   - tylko gdy ziola nie ma w bazie albo nie ma gatunku
--       "nie"    - nigdy
local TRYBY = { zawsze = true, nowe = true, nie = true }

function Z.ustaw(klucz, wartosc)
  ustawienia:zapisz{ klucz = klucz, wartosc = tostring(wartosc) }
end

function Z.ustawienie(klucz, domyslne)
  local w = ustawienia:jeden{ klucz = klucz }
  if w and w.wartosc ~= "" then return w.wartosc end
  return domyslne
end

function Z.trybAuto()
  local t = Z.ustawienie("auto", "zawsze")
  if not TRYBY[t] then t = "zawsze" end
  return t
end

-- ===========================================================================
-- Wpisy
-- ===========================================================================

function Z.poKluczu(klucz)
  return ziola:jeden{ klucz = txt.norm(klucz) }
end

-- Szuka po bierniku ("Znajdujesz X", "Starannie oceniasz X"); gdy nie ma,
-- probuje jeszcze klucza - dla wielu ziol biernik = mianownik.
function Z.poBierniku(biernik)
  local b = txt.norm(biernik)
  return ziola:jeden{ biernik = b } or ziola:jeden{ klucz = b }
end

local function czyTrujace(wpis)
  return (wpis.tagi or ""):find("trujace", 1, true) ~= nil
end

-- Cena "za sztuke" krotko: "7s15m", "2z84s", "1m". Do tabeli.
function Z.cenaKrotko(miedz)
  miedz = tonumber(miedz) or 0
  if miedz <= 0 then return "-" end
  local z = math.floor(miedz / 25000); miedz = miedz - z * 25000
  local s = math.floor(miedz / 250);   miedz = miedz - s * 250
  local out = ""
  if z > 0 then out = out .. z .. "z" end
  if s > 0 then out = out .. s .. "s" end
  if miedz > 0 then out = out .. miedz .. "m" end
  return out
end

-- Wpis moze byc "zalazkiem": zalozony po "Znajdujesz X" zanim przyszla ocena
-- (klucz = biernik, brak opisu). Gdy ocena poda mianownik, przenosimy go pod
-- wlasciwy klucz - inaczej ten sam grzyb mialby dwa wpisy.
local function przeniesPodKlucz(wpis, nowyKlucz)
  if wpis.klucz == nowyKlucz then return wpis end
  local juz = ziola:jeden{ klucz = nowyKlucz }
  local ileDodac = wpis.ile or 0
  ziola:usun{ klucz = wpis.klucz }
  for _, m in ipairs(miejsca:znajdz{ klucz = wpis.klucz }) do
    local cel = miejsca:jeden{ klucz = nowyKlucz, idLokacji = m.idLokacji }
    miejsca:zapisz{ klucz = nowyKlucz, obszar = m.obszar, lokacja = m.lokacja,
                    idLokacji = m.idLokacji, ile = (cel and cel.ile or 0) + (m.ile or 0),
                    ostatni = m.ostatni }
  end
  miejsca:usun{ klucz = wpis.klucz }
  if juz then
    juz.ile = (juz.ile or 0) + ileDodac
    if juz.biernik == "" then juz.biernik = wpis.biernik end
    ziola:zapisz(juz)
    return ziola:jeden{ klucz = nowyKlucz }
  end
  wpis.klucz = nowyKlucz
  wpis._row_id = nil
  ziola:zapisz(wpis)
  return ziola:jeden{ klucz = nowyKlucz }
end

-- ===========================================================================
-- "Znajdujesz <ziolo>."
-- ===========================================================================

Z.oczekuje = nil      -- { biernik, kiedy, ponowione } - czekamy na blok "ocen"
Z.licznik = { znalezione = 0, ocenione = 0, nowe = 0, rozpoznane = 0, ponowione = 0 }

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda)
  return true
end
Z.wyslij = wyslij     -- podmieniane w testach

local function poCzasie(sekundy, fn)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then fn(); return end
  wl.remember("timers", t(sekundy, fn))
end

local function tagiKolorem(tagi)
  if not tagi or tagi == "" then return "", 0 end
  local out = {}
  for t in tagi:gmatch("[^,%s]+") do
    out[#out + 1] = (t == "trujace" and W.kz("zle") or W.kz("drugoplan")) .. t .. "<reset>"
  end
  return "[" .. table.concat(out, W.kz("drugoplan") .. ", <reset>") .. "]", W.dlugosc(tagi) + 2
end

local function prefiks()
  return "\n" .. W.kz("ozdoba") .. "(zielnik)<reset> "
end

local function lup_toSamo(a, b)
  local L = rawget(wl, "lup")
  if L and L.toSamo then return L.toSamo(a, b) end
  return txt.norm(a) == txt.norm(b)
end

-- opcje.kwiat = true: linia "Po dokladnym przygladnieciu sie ... zauwazasz cos
-- dziwnego - czerwonozloty pozwijany kwiat" (kwiat paproci; przychodzi RAZEM
-- z paprotka w pelnie ksiezyca, gra nie pisze dla niego "Znajdujesz").
function Z.znaleziono(biernik, opcje)
  opcje = opcje or {}
  biernik = txt.clean(biernik)
  if biernik == "" or biernik:match("^sie%f[%A]") then return end
  Z.licznik.znalezione = Z.licznik.znalezione + 1
  if opcje.kwiat then
    Z.licznik.kwiaty = (Z.licznik.kwiaty or 0) + 1
    local Kal = rawget(wl, "kalendarz")
    if Kal and Kal.poKwiecie then pcall(Kal.poKwiecie, opcje.linia) end
  end

  local wpis = Z.poBierniku(biernik)
  if wpis then
    wpis.ile = (wpis.ile or 0) + 1
    wpis.ostatni = teraz()
    if wpis.biernik == "" then wpis.biernik = txt.norm(biernik) end
    ziola:zapisz(wpis)
  else
    ziola:zapisz{ klucz = txt.norm(biernik), nazwa = biernik, biernik = txt.norm(biernik),
                  ile = 1, ostatni = teraz() }
    wpis = Z.poBierniku(biernik)
  end

  -- Miejsce: obszar i lokacja z GMCP. Bez GMCP (brak paczki) - nic.
  local tu = Z.gdzieJestem()
  local tuIle = 0
  if tu.idLokacji and tu.idLokacji ~= "" then
    local m = miejsca:jeden{ klucz = wpis.klucz, idLokacji = tu.idLokacji }
    tuIle = (m and m.ile or 0) + 1
    miejsca:zapisz{ klucz = wpis.klucz, obszar = tu.obszar, lokacja = tu.lokacja,
                    idLokacji = tu.idLokacji, ile = tuIle, ostatni = teraz() }
  end

  -- Jedna linia: co to jest, ile razy juz bylo.
  local co
  if wpis.gatunek ~= "" then
    co = W.kz("gatunek") .. wpis.gatunek .. "<reset>"
  else
    co = W.kz("nieznane") .. "gatunek nieznany<reset>"
  end
  local tagi = tagiKolorem(wpis.tagi)
  local licz = W.kz("drugoplan") .. "x" .. wpis.ile
               .. (tuIle > 1 and (", tu " .. tuIle) or "") .. "<reset>"
  local wykrzyknik = opcje.kwiat and (W.kz("dobrze") .. "KWIAT PAPROCI! <reset>") or ""
  cecho(prefiks() .. wykrzyknik .. W.kz("wartosc") .. biernik .. "<reset>  ->  " .. co
        .. (tagi ~= "" and ("  " .. tagi) or "") .. "  " .. licz .. "\n")

  -- Auto-ocena.
  local tryb = Z.trybAuto()
  local oceniac = tryb == "zawsze" or (tryb == "nowe" and (wpis.gatunek == "" or wpis.opis == ""))
  if oceniac then
    Z.oczekuje = { biernik = biernik, kiedy = os.time(), ponowione = false }
    poCzasie(0.1, function()
      if Z.oczekuje and Z.oczekuje.biernik == biernik then wyslij("ocen " .. biernik) end
    end)
  end

  -- Paprotka w pelnie: kalendarz zapisze, czy przyszla z kwiatem (dowod
  -- negatywny na okno kwiatu paproci).
  if not opcje.kwiat and txt.norm(wpis.gatunek or ""):find("paprotk", 1, true) then
    local Kal = rawget(wl, "kalendarz")
    if Kal and Kal.poPaprotce then pcall(Kal.poPaprotce, opcje.linia or ("Znajdujesz " .. biernik .. ".")) end
  end

  -- Sloiki (modules/sloiki.lua): schowaj znalezisko do wlasciwego sloika.
  local S = rawget(wl, "sloiki")
  if S and S.poZnalezieniu then pcall(S.poZnalezieniu, biernik, wpis) end
  -- Lazik (modules/lazik.lua): to jego wynik szukania (liczy znaleziska
  -- w lokacji; kwiat paproci = to samo znalezisko co paprotka).
  local Lz = rawget(wl, "lazik")
  if Lz and Lz.poZnalezieniu then pcall(Lz.poZnalezieniu, biernik, wpis, opcje) end
  return wpis
end

-- "Co chcesz ocenic?" tuz po naszym "ocen <ziolo>" - gra nie przyjela pelnej
-- nazwy. Raz probujemy po staremu: "ocen ziolo" (pierwsze ziolo w ekwipunku).
function Z.niePotrafiOcenic()
  local o = Z.oczekuje
  if not o or o.ponowione or os.time() - o.kiedy > 6 then return false end
  o.ponowione = true
  Z.licznik.ponowione = Z.licznik.ponowione + 1
  cecho(prefiks() .. W.kz("drugoplan") .. "gra nie przyjela 'ocen " .. o.biernik
        .. "' - probuje 'ocen ziolo'<reset>\n")
  wyslij("ocen ziolo")
  return true
end

-- ===========================================================================
-- Blok "ocen" ziola
-- ===========================================================================
-- Wola to nasluch zbrojowni (zbrojownia_ui.lua), gdy wl.ocen powie r.ziolo.
-- 'r' to rekord z wl.ocen.przedmiot: nazwa (mianownik), nazwaBiernik, opis,
-- waga, objetosc, wartosc, znajomoscZiola.
-- Zwraca wpis oraz co sie stalo: "nowe" / "rozpoznane" / "bez zmian" / "zmiana opisu".

function Z.zOceny(r)
  if not r or not r.ziolo then return nil end
  Z.licznik.ocenione = Z.licznik.ocenione + 1
  local klucz = txt.norm(r.nazwa or r.nazwaBiernik)
  local biernikN = txt.norm(r.nazwaBiernik or r.nazwa)
  if klucz == "" then return nil end

  local wpis = ziola:jeden{ klucz = klucz }
  local nowy = false
  if not wpis then
    -- zalazek po "Znajdujesz"? (klucz = biernik)
    local zalazek = ziola:jeden{ biernik = biernikN } or ziola:jeden{ klucz = biernikN }
    if zalazek then
      wpis = przeniesPodKlucz(zalazek, klucz)
    else
      nowy = true
      ziola:zapisz{ klucz = klucz, nazwa = r.nazwa or r.nazwaBiernik, biernik = biernikN,
                    ile = 0, ostatni = teraz() }
      wpis = ziola:jeden{ klucz = klucz }
    end
  end
  wpis.nazwa = r.nazwa or wpis.nazwa
  if wpis.biernik == "" then wpis.biernik = biernikN end

  local opis = txt.trim(r.opis or "")
  local opisZmieniony = wpis.opis ~= "" and opis ~= "" and wpis.opis ~= opis
  if opis ~= "" then wpis.opis = opis end

  -- Gatunek: to, co nazwales recznie, zostaje - chyba ze slownik mowi to
  -- samo (wtedy bierzemy jego pisownie i lacine). Reszte poprawia gra.
  local roz = wl.ziola.rozpoznaj(opis)
  local rozpoznaneTeraz = false
  if wpis.jak == "reka" and roz and txt.norm(wpis.gatunek) == txt.norm(roz.gatunek) then
    wpis.jak = ""
  end
  if wpis.jak ~= "reka" and roz then
    if wpis.gatunek == "" or wpis.gatunek ~= roz.gatunek then rozpoznaneTeraz = true end
    -- Ta sama nazwa, inny gatunek niz ostatnio (poduszkowaty pekaty grzyb =
    -- Borowik szatanski ALBO szlachetny, 19.09.2026): pamietamy oba, biezacy
    -- z ostatniej oceny. Zmiana samej pisowni (import, "wstecz" -> slownik)
    -- to nie jest inny gatunek - poznac po tej samej lacinie.
    if wpis.gatunek ~= "" and txt.norm(wpis.gatunek) ~= txt.norm(roz.gatunek)
       and not (wpis.lacina ~= "" and roz.lacina and txt.norm(wpis.lacina) == txt.norm(roz.lacina)) then
      Z.dopiszTakze(wpis, wpis.gatunek, wpis.lacina)
    end
    wpis.gatunek, wpis.lacina, wpis.jak = roz.gatunek, roz.lacina or "", roz.jak
    wpis.takze = Z.bezTakze(wpis.takze, roz.gatunek)
  elseif roz and roz.lacina and wpis.lacina == "" then
    wpis.lacina = roz.lacina
  end

  local tagi = wl.ziola.tagi(opis, roz and roz.wpis)
  if #tagi > 0 then wpis.tagi = table.concat(tagi, ", ") end
  local zn = wl.ziola.znajomosc(r.znajomoscZiola)
  if zn then wpis.znajomosc = zn.skrot end
  if r.waga then wpis.waga = r.waga end
  if r.objetosc then wpis.objetosc = r.objetosc end
  if r.wartosc then wpis.wartosc = r.wartosc end
  wpis.ostatni = teraz()
  ziola:zapisz(wpis)

  -- Ocena, na ktora czekalismy po "Znajdujesz"?
  if Z.oczekuje and txt.norm(Z.oczekuje.biernik) == biernikN then Z.oczekuje = nil end

  local co
  if nowy then
    co = "nowe"; Z.licznik.nowe = Z.licznik.nowe + 1
  elseif rozpoznaneTeraz then
    co = "rozpoznane"; Z.licznik.rozpoznane = Z.licznik.rozpoznane + 1
  elseif opisZmieniony then
    co = "zmiana opisu"
  else
    co = "bez zmian"
  end
  Z.melduj(wpis, co)
  return wpis, co
end

-- "takze": "Gatunek 'lacina'; Gatunek2" - gatunki widziane pod ta sama nazwa
-- poza biezacym.
function Z.listaTakze(takze)
  local out = {}
  for t in tostring(takze or ""):gmatch("[^;]+") do
    t = txt.trim(t)
    if t ~= "" then out[#out + 1] = t end
  end
  return out
end

function Z.dopiszTakze(wpis, gatunek, lacina)
  local nowy = gatunek .. ((lacina and lacina ~= "") and (" '" .. lacina .. "'") or "")
  local lista = Z.listaTakze(wpis.takze)
  for _, t in ipairs(lista) do
    if txt.norm(t):find(txt.norm(gatunek), 1, true) then return t end
  end
  lista[#lista + 1] = nowy
  wpis.takze = table.concat(lista, "; ")
  return nowy
end

function Z.bezTakze(takze, gatunek)
  local out = {}
  for _, t in ipairs(Z.listaTakze(takze)) do
    if not txt.norm(t):find(txt.norm(gatunek), 1, true) then out[#out + 1] = t end
  end
  return table.concat(out, "; ")
end

-- Liczba mnoga nazwy (dla ziol mianownik = biernik): najpierw to, co napisala
-- gra ("dwa poduszkowate pekate grzyby" w sloiku), inaczej odmiana regulowa.
-- Potrzebne do "wez czerwonozlote pozwijane kwiaty ze sloika" - jedna komenda
-- bierze wszystkie sztuki (stary alias /dosloika: "wez wlosiaste liscie").
local MNOGA_RZECZ = {
  kwiat = "kwiaty", grzyb = "grzyby", korzen = "korzenie", lisc = "liscie", owoc = "owoce",
  kwiatek = "kwiatki", grzybek = "grzybki", listek = "listki", platek = "platki",
  mech = "mchy", pnacze = "pnacza", klacze = "klacza", ziele = "ziela",
  galazka = "galazki", roslina = "rosliny", lodyga = "lodygi", bulwa = "bulwy",
  jagoda = "jagody", szyszka = "szyszki", kora = "kory", nasiono = "nasiona",
  kwiatostan = "kwiatostany", kepka = "kepki", galaz = "galezie", kolec = "kolce",
  ziolo = "ziola", pak = "paki", owocnik = "owocniki", strak = "straki",
}
function Z.mnogaSlowa(slowo, rzeczownik)
  local n = txt.norm(slowo)
  if rzeczownik then
    if MNOGA_RZECZ[n] then return MNOGA_RZECZ[n] end
    if n:sub(-2) == "ek" then return n:sub(1, -3) .. "ki" end
    if n:sub(-2) == "ka" or n:sub(-2) == "ga" then return n:sub(1, -2) .. "i" end
    if n:sub(-1) == "a" then return n:sub(1, -2) .. "y" end
    if n:sub(-1) == "e" then return n:sub(1, -2) .. "a" end
    if n:sub(-1) == "k" or n:sub(-1) == "g" then return n .. "i" end
    return n .. "y"
  end
  -- przymiotnik: -ki/-gi/-ka/-ga -> -kie/-gie; -y/-a/-i -> -e; -e zostaje
  local k2 = n:sub(-2)
  if k2 == "ki" or k2 == "gi" or k2 == "ka" or k2 == "ga" then return n:sub(1, -2) .. "ie" end
  local k1 = n:sub(-1)
  if k1 == "y" or k1 == "a" or k1 == "i" then return n:sub(1, -2) .. "e" end
  return n
end

-- Zwraca forme i skad: "gra" (zapamietana) albo "regula".
function Z.formaMnoga(wpis)
  if type(wpis) == "table" and wpis.mnoga and wpis.mnoga ~= "" then return wpis.mnoga, "gra" end
  local nazwa = type(wpis) == "table" and wpis.nazwa or tostring(wpis or "")
  local slowa = {}
  for w in txt.norm(nazwa):gmatch("%S+") do slowa[#slowa + 1] = w end
  for i, w in ipairs(slowa) do slowa[i] = Z.mnogaSlowa(w, i == #slowa) end
  return table.concat(slowa, " "), "regula"
end

-- Po liczebniku gra odmienia nazwe jak polszczyzna: 2-4 (22-24, 32-34...)
-- daja mianownik ("34 czerwonozlote pozwijane kwiaty"), reszta dopelniacz
-- ("50 czerwonozlotych pozwijanych kwiatow"). Tylko mianownik nadaje sie do
-- "wez X ze sloika" - 19.09.2026 wieczorem zielnik zapamietal dopelniacz
-- z "Bierzesz 50 ..." i przesyp wysylal "wez czerwonozlotych pozwijanych
-- kwiatow" (Kwiat paproci) oraz "dlugich lisciastych roslin" (Paprotka).
function Z.liczebnikMianownik(n)
  n = tonumber(n)
  if not n or n < 2 then return false end
  local j, d = n % 10, n % 100
  return j >= 2 and j <= 4 and not (d >= 12 and d <= 14)
end

-- Czy forma WYGLADA na mianownik liczby mnogiej: przymiotniki niemeskoosobowe
-- koncza sie na -e (nigdy -ych/-ich = dopelniacz), a rzeczownik na
-- samogloske (kwiaty, liscie, rosliny, nasiona; dopelniacz: kwiatow, roslin).
function Z.mnogaWyglada(forma)
  local slowa = {}
  for w in txt.norm(forma or ""):gmatch("%S+") do slowa[#slowa + 1] = w end
  if #slowa == 0 then return false end
  for _, w in ipairs(slowa) do
    if w:sub(-3) == "ych" or w:sub(-3) == "ich" then return false end
  end
  return slowa[#slowa]:sub(-1):match("[aeiouy]") ~= nil
end

-- Gra napisala liczbe mnoga ("dwa rozowe miesiste kwiaty") - zapamietaj przy
-- wpisie, do ktorego pasuje (po temacie slow). Zwraca wpis albo nil.
-- ile = liczebnik sprzed nazwy; przy 5+ gra pisze dopelniacz - nie uczymy.
function Z.zapamietajMnoga(mnoga, ile)
  mnoga = txt.clean(mnoga or "")
  if mnoga == "" then return nil end
  if ile ~= nil and not Z.liczebnikMianownik(ile) then return nil end
  if not Z.mnogaWyglada(mnoga) then return nil end
  local P = rawget(wl, "plecak")
  local pasuje = (P and P.taSamaNazwa) or lup_toSamo
  for _, w in ipairs(ziola:wszystko()) do
    if w.mnoga == mnoga then return w end
  end
  for _, w in ipairs(ziola:wszystko()) do
    if (w.nazwa ~= "" and pasuje(mnoga, w.nazwa)) or (w.biernik ~= "" and pasuje(mnoga, w.biernik)) then
      w.mnoga = mnoga
      ziola:zapisz(w)
      return w
    end
  end
  return nil
end

-- Zapisane wczesniej dopelniacze (sprzed tej poprawki) wracaja do odmiany
-- regulowej. Zwraca liczbe naprawionych wpisow. Wolane przy ladowaniu.
function Z.naprawMnoga()
  local n = 0
  for _, w in ipairs(ziola:wszystko()) do
    if (w.mnoga or "") ~= "" and not Z.mnogaWyglada(w.mnoga) then
      w.mnoga = ""
      ziola:zapisz(w)
      n = n + 1
    end
  end
  Z.naprawionoMnoga = n
  return n
end

-- Jedna linia po ocenie. Cisza, gdy nic nowego - przy zbieraniu ziol "ocen"
-- leci kilkadziesiat razy pod rzad.
function Z.melduj(wpis, co)
  if co == "bez zmian" then return end
  local gat, podpowiedz
  if wpis.gatunek ~= "" then
    gat = W.kz("gatunek") .. wpis.gatunek .. "<reset>"
    if wpis.lacina ~= "" then gat = gat .. " " .. W.kz("lacina") .. "'" .. wpis.lacina .. "'<reset>" end
  else
    gat = W.kz("nieznane") .. "gatunek nieznany<reset>"
    -- osobna, krotka linia: pelna nazwa w nawiasie przekraczala 100 znakow
    -- i lamala sie na ekranie (kwiat paproci, 19.09.2026)
    podpowiedz = "          " .. W.kz("drugoplan") .. "nazwij: " .. W.kz("komenda") .. "zielnik "
                 .. wpis.nazwa .. " = Gatunek<reset>"
  end
  local tagi = tagiKolorem(wpis.tagi)
  local cena = (wpis.wartosc or 0) > 0 and (W.kz("drugoplan") .. "  " .. Z.cenaKrotko(wpis.wartosc) .. "<reset>") or ""
  local etykieta = (co == "nowe" and (W.kz("dobrze") .. "nowe w zielniku<reset>"))
                or (co == "zmiana opisu" and (W.kz("uwaga") .. "opis sie zmienil<reset>"))
                or (W.kz("dobrze") .. "rozpoznane<reset>")
  local takze = ""
  if wpis.takze and wpis.takze ~= "" then
    takze = "\n          " .. W.kz("uwaga") .. "ta sama nazwa bywa tez: " .. wpis.takze .. "<reset>"
  end
  cecho(prefiks() .. etykieta .. ": " .. W.kz("wartosc") .. wpis.nazwa .. "<reset> - " .. gat
        .. (tagi ~= "" and ("  " .. tagi) or "") .. cena .. takze
        .. (podpowiedz and ("\n" .. podpowiedz) or "") .. "\n")
end

-- ===========================================================================
-- Import ze starej bazy (zielnik_db.json)
-- ===========================================================================
-- Stara baza trzyma pod kazdym wpisem PELNY tekst oceny ("versions[].text":
-- od "Starannie oceniasz X." po "Wiesz jak rozpoznac..."). Przepuszczamy
-- kazdy taki tekst przez ten sam rozbior, co blok z gry - wtedy opis trafia
-- pod nazwe Z NAGLOWKA OCENY, a nie pod stary klucz. To naprawia stare
-- pomylki (opis poziomki pod "czerwony maly owoc"). Recznie nadane nazwy
-- (trueName) wchodza tylko tam, gdzie gra nie podaje gatunku; gdy sie roznia
-- od rozpoznanego, stara nazwa laduje w notce, zeby nic nie przepadlo.

function Z.importuj(dane)
  local wynik = { wpisow = 0, blokow = 0, nazwOdrecznych = 0, doNotki = 0 }
  if type(dane) ~= "table" then return wynik end
  local wpisy = {}
  for k, e in pairs(dane) do
    if type(e) == "table" then wpisy[#wpisy + 1] = { klucz = k, e = e } end
  end
  table.sort(wpisy, function(a, b) return a.klucz < b.klucz end)

  for _, para in ipairs(wpisy) do
    local e = para.e
    wynik.wpisow = wynik.wpisow + 1
    local foundName = txt.clean(e.foundName or para.klucz:match("^(.-)%s%-%s") or "")
    local trueName = txt.clean(e.trueName or "")
    if trueName == "???" then trueName = "" end

    -- kazdy zapisany tekst oceny -> rozbior jak z gry
    local ostatniWpis = nil
    for _, v in ipairs(e.versions or {}) do
      if type(v) == "table" and type(v.text) == "string" then
        local linie = {}
        for l in (v.text .. "\n"):gmatch("(.-)\n") do linie[#linie + 1] = wl.ocen.bezPromptu(l) end
        local r = wl.ocen.przedmiot(linie)
        if r and r.ziolo then
          wynik.blokow = wynik.blokow + 1
          local cisza = Z.melduj
          Z.melduj = function() end
          ostatniWpis = Z.zOceny(r)
          Z.melduj = cisza
        end
      end
    end

    -- wpis pod nazwa znaleziska (biernik) - liczniki, notka, reczna nazwa
    local wpis = Z.poBierniku(foundName)
    if not wpis and foundName ~= "" then
      ziola:zapisz{ klucz = txt.norm(foundName), nazwa = foundName, biernik = txt.norm(foundName), ile = 0 }
      wpis = Z.poBierniku(foundName)
    end
    if wpis then
      wpis.ile = math.max(wpis.ile or 0, tonumber(e.seenCount) or 0)
      if tonumber(e.lastSeen) then wpis.ostatni = os.date("%Y-%m-%d %H:%M", tonumber(e.lastSeen)) end
      local notka = txt.clean(e.note or "")
      if trueName ~= "" then
        if wpis.gatunek == "" then
          wpis.gatunek, wpis.jak = trueName, "import"
          wynik.nazwOdrecznych = wynik.nazwOdrecznych + 1
        elseif txt.norm(trueName) ~= txt.norm(wpis.gatunek) then
          notka = (notka ~= "" and (notka .. "; ") or "") .. "dawniej: " .. trueName
          wynik.doNotki = wynik.doNotki + 1
        end
      end
      if notka ~= "" and wpis.notka == "" then wpis.notka = notka end
      ziola:zapisz(wpis)
    end
  end
  return wynik
end

function Z.importujPlik(sciezka)
  local f = io.open(sciezka, "r")
  if not f then return nil, "brak pliku" end
  local tresc = f:read("*a") or ""
  f:close()
  local y = rawget(_G, "yajl")
  if not y then
    local ok, mod = pcall(require, "yajl")
    if ok then y = mod end
  end
  if not y then return nil, "brak yajl (dekodera JSON)" end
  local ok, dane = pcall(y.to_value, tresc)
  if not ok or type(dane) ~= "table" then return nil, "nie umiem odczytac JSON" end
  return Z.importuj(dane)
end

-- ===========================================================================
-- Widok
-- ===========================================================================

Z.ostatniaLista = {}     -- klucze z ostatnio wypisanej listy - do "zielnik ? 3"

-- Sklada tresc z kawalkow { kolor, tekst } i zwraca ja RAZEM z dlugoscia
-- widoczna - zeby nie liczyc jej recznie przy kazdej linii.
local function kolorowo(...)
  local out, dl = {}, 0
  for _, k in ipairs({ ... }) do
    out[#out + 1] = W.kz(k[1]) .. k[2] .. "<reset>"
    dl = dl + W.dlugosc(k[2])
  end
  return table.concat(out), dl
end

local function posortowane(lista)
  table.sort(lista, function(a, b)
    local ga, gb = a.gatunek ~= "", b.gatunek ~= ""
    if ga ~= gb then return ga end                    -- znane najpierw
    if ga and a.gatunek ~= b.gatunek then return a.gatunek < b.gatunek end
    return a.nazwa < b.nazwa
  end)
  return lista
end

local function statystyka(lista)
  local znane, trujace = 0, 0
  for _, w in ipairs(lista) do
    if w.gatunek ~= "" then znane = znane + 1 end
    if czyTrujace(w) then trujace = trujace + 1 end
  end
  return znane, trujace
end

-- Lista: numer, nazwa z gry, gatunek, cena za sztuke, ile razy.
function Z.pokazListe(lista, tytul, podpis)
  lista = posortowane(lista)
  Z.ostatniaLista = {}
  local znane = statystyka(lista)
  K.naglowek(tytul or "ZIELNIK", podpis or (#lista .. " ziol, " .. znane .. " nazwanych"))
  if #lista == 0 then
    K.pusta()
    K.srodkiem("pusto - zbieraj ziola, a zielnik zapelni sie sam", nil, W.KZ.drugoplan)
    K.pusta()
    K.stopka()
    return
  end
  K.pusta()
  K.linia(W.kz("etykieta") .. W.pole("##", 4) .. W.pole("znalezione jako", 31) .. " "
          .. W.pole("gatunek", 24) .. " " .. W.pole("cena", 8) .. " " .. W.pole("ile", 5) .. "<reset>", 75)
  K.przegroda()
  for i, w in ipairs(lista) do
    Z.ostatniaLista[i] = w.klucz
    local gat, kolorG = w.gatunek, W.KZ.gatunek
    if gat == "" then gat, kolorG = "???", W.KZ.nieznane end
    if czyTrujace(w) then kolorG = W.KZ.zle end
    K.linia(W.kz("drugoplan") .. W.pole(string.format("%2d", i), 4) .. "<reset>"
            .. W.kz("wartosc") .. W.pole(w.nazwa, 31) .. "<reset> "
            .. "<" .. kolorG .. ">" .. W.pole(gat, 24) .. "<reset> "
            .. W.kz("drugoplan") .. W.pole(Z.cenaKrotko(w.wartosc), 8) .. " "
            .. W.pole("x" .. (w.ile or 0), 5) .. "<reset>", 75)
    if i >= 80 then
      K.srodkiem("... i jeszcze " .. (#lista - i) .. " - zawez: zielnik [slowo]", nil, W.KZ.drugoplan)
      break
    end
  end
  K.pusta()
  K.linia(kolorowo({ "drugoplan", "karta: " }, { "komenda", "zielnik ? [nr]" },
                   { "drugoplan", "    nazwij: " }, { "komenda", "zielnik nazwa [nr] = [Gatunek]" }))
  K.stopka()
end

local function miejscaZiola(klucz)
  local lista = miejsca:znajdz{ klucz = klucz }
  table.sort(lista, function(a, b)
    if (a.ile or 0) ~= (b.ile or 0) then return (a.ile or 0) > (b.ile or 0) end
    return (a.obszar or "") < (b.obszar or "")
  end)
  return lista
end

-- Karta jednego ziola.
function Z.pokazKarte(wpis)
  K.naglowek("ZIELNIK", wpis.nazwa)
  K.pusta()
  K.wiersz("znalezione jako", wpis.nazwa)
  if wpis.gatunek ~= "" then
    K.wiersz("gatunek", wpis.gatunek, czyTrujace(wpis) and W.KZ.zle or W.KZ.gatunek)
  else
    K.wiersz("gatunek", "??? - nazwij: zielnik nazwa " .. wpis.nazwa .. " = [Gatunek]", W.KZ.nieznane)
  end
  if wpis.lacina ~= "" then K.wiersz("po lacinie", "'" .. wpis.lacina .. "'", W.KZ.lacina) end
  if (wpis.takze or "") ~= "" then
    K.wiersz("albo", wpis.takze .. "  (ta sama nazwa - rozstrzyga dopiero 'ocen')", W.KZ.uwaga)
  end
  if (wpis.mnoga or "") ~= "" then K.wiersz("liczba mnoga", wpis.mnoga .. "  (jak pisze gra)") end
  if wpis.tagi ~= "" then K.wiersz("dzialanie", wpis.tagi, czyTrujace(wpis) and W.KZ.zle or nil) end
  if wpis.znajomosc ~= "" then
    K.wiersz("znasz", wl.ziola.znajomoscSlowami(wpis.znajomosc) .. "  (" .. wpis.znajomosc .. ")")
  end
  if (wpis.waga or 0) > 0 then
    K.wiersz("waga", string.format("%d g / %d ml", wpis.waga, wpis.objetosc or 0))
  end
  if (wpis.wartosc or 0) > 0 then
    -- Cena z OSTATNIEJ oceny: gra wycenia to samo ziolo raz na 5, raz na 7
    -- srebrnych (paprotka w logach z 14 i 15.09.2026), wiec to szacunek.
    K.wiersz("cena", wl.ocen.miedzNaTekst(wpis.wartosc) .. " za sztuke (z ostatniej oceny)")
  end
  K.wiersz("znalezione", (wpis.ile or 0) .. " razy" .. (wpis.ostatni ~= "" and (", ostatnio " .. wpis.ostatni) or ""))
  local gdzie = miejscaZiola(wpis.klucz)
  if #gdzie > 0 then
    local czesci = {}
    for i = 1, math.min(#gdzie, 3) do
      local m = gdzie[i]
      czesci[#czesci + 1] = (m.obszar ~= "" and m.obszar or m.lokacja) .. " (" .. m.ile .. ")"
    end
    if #gdzie > 3 then czesci[#czesci + 1] = "... zielnik gdzie " .. wpis.nazwa end
    K.wiersz("gdzie", table.concat(czesci, ", "))
  end
  if wpis.notka ~= "" then K.wiersz("notka", wpis.notka, W.KZ.komenda) end
  if wpis.opis ~= "" then
    K.przegroda()
    K.akapit(wpis.opis, 2, W.KZ.wartosc)
  end
  K.pusta()
  K.stopka()
end

-- Gdzie rosnie jedno ziolo - wszystkie miejsca.
function Z.pokazGdzie(wpis)
  local lista = miejscaZiola(wpis.klucz)
  K.naglowek("GDZIE ROSNIE", wpis.gatunek ~= "" and wpis.gatunek or wpis.nazwa)
  K.pusta()
  if #lista == 0 then
    K.srodkiem("jeszcze nie zapisalem miejsca - potrzebuje GMCP z paczki warlock_scripts", nil, W.KZ.drugoplan)
  else
    K.linia(W.kz("etykieta") .. W.pole("obszar", 28) .. " " .. W.pole("lokacja", 31) .. " "
            .. W.pole("razy", 5) .. " " .. W.pole("ostatnio", 8) .. "<reset>", 75)
    K.przegroda()
    for _, m in ipairs(lista) do
      K.linia(W.kz("wartosc") .. W.pole(m.obszar ~= "" and m.obszar or "?", 28) .. "<reset> "
              .. W.kz("drugoplan") .. W.pole(m.lokacja, 31) .. " " .. W.pole("x" .. m.ile, 5) .. " "
              .. W.pole((m.ostatni or ""):sub(6, 10), 8) .. "<reset>", 75)
    end
  end
  K.pusta()
  K.stopka()
end

-- Obszary: ile roznych ziol i ile znalezisk w kazdym.
function Z.pokazObszary()
  local wgObszaru = {}
  for _, m in ipairs(miejsca:wszystko()) do
    local o = m.obszar ~= "" and m.obszar or "?"
    wgObszaru[o] = wgObszaru[o] or { obszar = o, ziola = {}, ile = 0 }
    wgObszaru[o].ziola[m.klucz] = true
    wgObszaru[o].ile = wgObszaru[o].ile + (m.ile or 0)
  end
  local lista = {}
  for _, x in pairs(wgObszaru) do
    local n = 0
    for _ in pairs(x.ziola) do n = n + 1 end
    x.gatunkow = n
    lista[#lista + 1] = x
  end
  table.sort(lista, function(a, b) return a.ile > b.ile end)
  K.naglowek("GDZIE ROSNA ZIOLA", #lista .. " obszarow")
  K.pusta()
  if #lista == 0 then
    K.srodkiem("jeszcze nic - miejsca zapisuja sie przy kazdym 'Znajdujesz'", nil, W.KZ.drugoplan)
  else
    K.linia(W.kz("etykieta") .. W.pole("obszar", 40) .. " " .. W.pole("roznych ziol", 14) .. " "
            .. W.pole("znalezisk", 10) .. "<reset>", 75)
    K.przegroda()
    for _, x in ipairs(lista) do
      K.linia(W.kz("wartosc") .. W.pole(x.obszar, 40) .. "<reset> " .. W.kz("drugoplan")
              .. W.pole(tostring(x.gatunkow), 14) .. " " .. W.pole(tostring(x.ile), 10) .. "<reset>", 75)
    end
  end
  K.pusta()
  K.stopka()
end

-- ===========================================================================
-- Komenda "zielnik"
-- ===========================================================================

-- "3" -> trzeci z ostatniej listy; "wlosiasty lisc" -> po kluczu; "lisc" ->
-- jedyny wpis, ktory ma to slowo w nazwie albo gatunku. Zwraca wpis albo
-- nil + powod.
function Z.znajdzWpis(co)
  co = txt.clean(co or "")
  if co == "" then return nil, "podaj numer z listy albo nazwe" end
  local n = tonumber(co)
  if n then
    local klucz = Z.ostatniaLista[n]
    if not klucz then return nil, "nie ma numeru " .. n .. " na ostatniej liscie (wpisz: zielnik)" end
    local w = ziola:jeden{ klucz = klucz }
    if not w then return nil, "wpis nr " .. n .. " juz nie istnieje" end
    return w
  end
  local w = Z.poBierniku(co)
  if w then return w end
  local trafienia = Z.szukaj(co)
  if #trafienia == 1 then return trafienia[1] end
  if #trafienia == 0 then return nil, "nie znam ziola '" .. co .. "'" end
  return nil, #trafienia .. " ziol pasuje do '" .. co .. "' - wpisz: zielnik " .. co .. " i podaj numer"
end

function Z.szukaj(slowo)
  local s = txt.norm(slowo)
  local out = {}
  for _, w in ipairs(ziola:wszystko()) do
    local pola = txt.norm(w.nazwa) .. " | " .. txt.norm(w.gatunek) .. " | " .. txt.norm(w.lacina)
                 .. " | " .. txt.norm(w.tagi) .. " | " .. txt.norm(w.notka)
    if pola:find(s, 1, true) then out[#out + 1] = w end
  end
  return out
end

local function blad(tekst)
  cecho(prefiks() .. W.kz("zle") .. tekst .. "<reset>\n")
end

local function info(tekst)
  cecho(prefiks() .. tekst .. "\n")
end

function Z.komenda(arg)
  arg = txt.clean(arg or "")
  if arg == "" then
    Z.pokazListe(ziola:wszystko())
    return
  end
  local low = arg:lower()

  -- zielnik ? [nr|nazwa]
  local cel = arg:match("^%?%s*(.+)$")
  if cel then
    local w, err = Z.znajdzWpis(cel)
    if not w then blad(err) return end
    Z.pokazKarte(w)
    return
  end

  -- zielnik nazwa [nr|nazwa] = [Gatunek]     (pusty gatunek = wroc do automatu)
  -- skrot: zielnik 40 = Kwiat paproci  (bez slowa "nazwa" - 19.09.2026 tak wpisal gracz)
  local kogo, jak = arg:match("^nazwa%s+(.-)%s*=%s*(.*)$")
  if not kogo and not arg:match("^notka%s") then kogo, jak = arg:match("^(.-)%s*=%s*(.*)$") end
  if kogo then
    local w, err = Z.znajdzWpis(kogo)
    if not w then blad(err) return end
    jak = txt.clean(jak)
    if jak == "" then
      w.jak = ""
      local roz = wl.ziola.rozpoznaj(w.opis)
      w.gatunek = roz and roz.gatunek or ""
      w.lacina = roz and roz.lacina or w.lacina
      ziola:zapisz(w)
      info(W.kz("wartosc") .. w.nazwa .. "<reset> - nazwa reczna zdjeta, teraz: "
           .. (w.gatunek ~= "" and (W.kz("gatunek") .. w.gatunek) or (W.kz("nieznane") .. "???")) .. "<reset>")
      return
    end
    w.gatunek, w.jak = jak, "reka"
    ziola:zapisz(w)
    info(W.kz("wartosc") .. w.nazwa .. "<reset> = " .. W.kz("gatunek") .. jak .. "<reset>  (zapamietane)")
    return
  end

  -- zielnik notka [nr|nazwa] = [tekst]
  kogo, jak = arg:match("^notka%s+(.-)%s*=%s*(.*)$")
  if kogo then
    local w, err = Z.znajdzWpis(kogo)
    if not w then blad(err) return end
    w.notka = txt.clean(jak)
    ziola:zapisz(w)
    info(W.kz("wartosc") .. w.nazwa .. "<reset>: notka " .. (w.notka ~= "" and "zapisana" or "usunieta"))
    return
  end

  -- zielnik gdzie [nr|nazwa]   /   zielnik gdzie
  if low == "gdzie" then Z.pokazObszary() return end
  cel = arg:match("^gdzie%s+(.+)$")
  if cel then
    local w, err = Z.znajdzWpis(cel)
    if not w then blad(err) return end
    Z.pokazGdzie(w)
    return
  end

  -- zielnik auto [zawsze|nowe|nie]
  if low == "auto" then
    info("auto-ocena: " .. W.kz("komenda") .. Z.trybAuto() .. "<reset>  (zawsze / nowe / nie)")
    return
  end
  local tryb = low:match("^auto%s+(%a+)$")
  if tryb then
    if not TRYBY[tryb] then blad("tryb auto to: zawsze, nowe albo nie") return end
    Z.ustaw("auto", tryb)
    info("auto-ocena: " .. W.kz("komenda") .. tryb .. "<reset>")
    return
  end

  -- zielnik usun [nr|nazwa] tak
  cel = arg:match("^usun%s+(.-)%s+tak$")
  if cel then
    local w, err = Z.znajdzWpis(cel)
    if not w then blad(err) return end
    ziola:usun{ klucz = w.klucz }
    miejsca:usun{ klucz = w.klucz }
    info("usuniete: " .. W.kz("wartosc") .. w.nazwa .. "<reset>")
    return
  end
  cel = arg:match("^usun%s+(.+)$")
  if cel then
    local w, err = Z.znajdzWpis(cel)
    if not w then blad(err) return end
    info("usunac " .. W.kz("wartosc") .. w.nazwa .. "<reset>? Wpisz: " .. W.kz("komenda") .. "zielnik usun " .. cel .. " tak<reset>")
    return
  end

  -- zielnik import
  if low == "import" then
    local sciezka = (rawget(_G, "getMudletHomeDir") and getMudletHomeDir() or ".") .. "/zielnik_db.json"
    local wynik, err = Z.importujPlik(sciezka)
    if not wynik then blad("import: " .. tostring(err) .. " (" .. sciezka .. ")") return end
    info(string.format("import ze starej bazy: %d wpisow, %d opisow, %d nazw recznych, %d starych nazw do notki",
                       wynik.wpisow, wynik.blokow, wynik.nazwOdrecznych, wynik.doNotki))
    return
  end

  -- zielnik [slowo] - szukanie
  local trafienia = Z.szukaj(arg)
  if #trafienia == 0 then
    blad("nic nie pasuje do '" .. arg .. "'")
    return
  end
  Z.pokazListe(trafienia, "ZIELNIK", "'" .. arg .. "': " .. #trafienia)
end

-- ===========================================================================
-- Rejestracja
-- ===========================================================================

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- WYSYLA "ocen <ziolo>" - nie jest obserwatorem. Lookahead odsiewa
-- "Znajdujesz sie w ..." (opisy lokacji), kod sprawdza to jeszcze raz.
trigger{
  path = "/nowe/zielnik/znajdujesz", name = "zielnik-znajdujesz", active = true,
  patterns = { { "regex", "^[> ]*Znajdujesz (?!sie\\b)(.+)\\.$" } },
  sample = "Znajdujesz dluga lisciasta rosline.",
  code = function() Z.znaleziono(matches[2]) end,
}

-- "szukaj X", gdy X tu nie rosnie: gra daje cos innego. Zielnik tej formy
-- nie znal - 19.09.2026 ~40 znalezisk bez linii "(zielnik)" i bez oceny.
trigger{
  path = "/nowe/zielnik/nie-znajdujesz", name = "zielnik-nie-znajdujesz", active = true,
  patterns = { { "regex", "^[> ]*Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc (.+)\\.$" } },
  sample = "Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc jasnoszary rozgaleziony korzen.",
  code = function() Z.znaleziono(matches[2]) end,
}

-- Kwiat paproci: przychodzi z paprotka w pelnie ksiezyca; osobna linia,
-- bez "Znajdujesz". 48 takich linii w logu 19.09.2026.
trigger{
  path = "/nowe/zielnik/kwiat-paproci", name = "zielnik-kwiat-paproci", active = true,
  patterns = { { "regex", "^[> ]*Po dokladnym przygladnieciu sie .+ zauwazasz cos dziwnego - (.+), o ktor[a-z]+ mowa glownie w legendach\\.$" } },
  sample = "Po dokladnym przygladnieciu sie dlugiej lisciastej roslinie ktora znalazles zauwazasz cos dziwnego - czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach.",
  code = function() Z.znaleziono(matches[2], { kwiat = true, linia = rawget(_G, "line") }) end,
}

trigger{
  path = "/nowe/zielnik/co-ocenic", name = "zielnik-co-ocenic", active = true,
  patterns = { { "regex", "^[> ]*Co chcesz ocenic\\?$" } },
  sample = "Co chcesz ocenic?",
  code = function() Z.niePotrafiOcenic() end,
}

wl.komenda{
  komenda = "zielnik", regex = "^zielnik$", sample = "zielnik",
  grupa = "zielarstwo", opis = "zielnik: wszystkie ziola, ktore oceniales",
  code = function() Z.komenda("") end,
}
wl.komenda{
  komenda = "zielnik [slowo]", regex = "^zielnik (.+)$", sample = "zielnik grzyb",
  grupa = "zielarstwo", opis = "szuka w zielniku: po nazwie, gatunku, lacinie, dzialaniu (np. trujace)",
  podkomendy = {
    { "zielnik ? [nr|nazwa]",             "karta ziola: gatunek, dzialanie, cena, gdzie rosnie, opis" },
    { "zielnik nazwa [nr|nazwa] = [X]",   "nazwij gatunek recznie (pusty X = wroc do automatu); skrot: zielnik [nr] = [X]" },
    { "zielnik notka [nr|nazwa] = [tekst]", "wlasna notka przy ziole" },
    { "zielnik gdzie [nr|nazwa]",         "gdzie znajdowales to ziolo (obszary z GMCP)" },
    { "zielnik gdzie",                    "obszary: ile roznych ziol i znalezisk w kazdym" },
    { "zielnik auto [zawsze|nowe|nie]",   "kiedy wysylac 'ocen' po znalezieniu" },
    { "zielnik usun [nr|nazwa] tak",      "wyjmuje wpis z zielnika" },
    { "zielnik import",                   "wczytuje raz jeszcze stara baze zielnik_db.json" },
  },
  code = function() Z.komenda(matches[2]) end,
}

wl.komenda{
  komenda = "wl zielnik", regex = "^wl zielnik$", sample = "wl zielnik",
  grupa = "diagnostyka", opis = "stan zielnika: baza, liczniki, auto-ocena, stary skrypt",
  code = function()
    local wszystkie = ziola:wszystko()
    local znane, trujace = statystyka(wszystkie)
    wl.info(string.format("zielnik: %d ziol (%d nazwanych, %d trujacych), %d miejsc, baza: %s",
                          #wszystkie, znane, trujace, miejsca:ile(), ziola.rodzaj))
    cecho(string.format("\n    auto-ocena: %s | ta sesja: znalezione %d (kwiatow paproci %d), ocenione %d, nowe %d, rozpoznane %d, ponowione %d",
                        Z.trybAuto(), Z.licznik.znalezione, Z.licznik.kwiaty or 0, Z.licznik.ocenione, Z.licznik.nowe,
                        Z.licznik.rozpoznane, Z.licznik.ponowione))
    if Z.oczekuje then
      cecho("\n    czekam na ocene: " .. Z.oczekuje.biernik .. " (od " .. (os.time() - Z.oczekuje.kiedy) .. " s)")
    end
    if (Z.naprawionoMnoga or 0) > 0 then
      cecho("\n    liczba mnoga: przy ladowaniu wykreslilem " .. Z.naprawionoMnoga .. " dopelniaczy zapamietanych jako mnoga (np. 'kwiatow')")
    end
    local Herb = rawget(_G, "Herb")
    if type(Herb) == "table" then
      cecho("\n    stary 'Zielnik nowy' w profilu: " .. (Herb.enabled and "WLACZONY (dubluje ocene!)" or "uspiony")
            .. " - wylacz go w profilu: python tools/profil_wylacz_przejete.py")
    else
      cecho("\n    stary 'Zielnik nowy': nie ma go w tej sesji")
    end
    cecho("\n")
  end,
}

-- ===========================================================================
-- Start: uspienie starego zielnika, jednorazowy import
-- ===========================================================================

do
  local Herb = rawget(_G, "Herb")
  if type(Herb) == "table" then
    if Herb.enabled and type(Herb.disable) == "function" then
      local ok = pcall(Herb.disable)
      Z.uspionoStary = ok
    end
    if Herb.alias then
      pcall(killAlias, tostring(Herb.alias))
      Herb.alias = nil
    end
  end
end

Z.naprawMnoga()

if ziola:ile() == 0 and rawget(_G, "getMudletHomeDir") then
  local sciezka = getMudletHomeDir() .. "/zielnik_db.json"
  local wynik = Z.importujPlik(sciezka)
  if wynik and wynik.wpisow > 0 then
    Z.zaimportowano = wynik
    cecho(prefiks() .. W.kz("dobrze") .. "wczytalem stara baze<reset> " .. W.kz("drugoplan")
          .. string.format("(%d wpisow, %d opisow) - wpisz: zielnik<reset>\n", wynik.wpisow, wynik.blokow))
  end
end

end
