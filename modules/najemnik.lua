-- ---------------------------------------------------------------------------
-- modules/najemnik.lua - bramka "to nie ja, to najemnik".
--
-- PO CO TO ISTNIEJE
-- -----------------
-- Serwer Warlocka relacjonuje dzialania najemnika W DRUGIEJ OSOBIE, slowo
-- w slowo tak samo, jak dzialania gracza. W tresci linii NIE MA zadnego
-- markera, po ktorym dalo by sie je odroznic:
--
--   narozkaz inwentarz                                  <- echo Mudleta
--   Rozkazujesz Gorzomowi: inwentarz.                   <- linia SERWERA
--   Trzymasz polyskujaca blekitna szable w prawej rece.     <- to NAJEMNIK
--   Masz na sobie plomienista kunsztowna pawez, ...          <- to NAJEMNIK
--     Nie masz nic przy sobie.                               <- to NAJEMNIK
--   <pusta>                                             <- koniec odpowiedzi
--
-- Bez bramki "Masz na sobie plomienista kunsztowna pawez" trafi do bazy jako
-- NASZE wyposazenie. To samo dotyczy "Dajesz ... Indrze", "Zakladasz ...",
-- "Dobywasz swej szabli", calej tabeli umiejetnosci i calego "stan".
--
-- Zmierzone na logach z 14.09.2026 (trzy sesje, 25 470 linii):
--   68  linii "Rozkazujesz <imie>: <tresc>."  (67 na poczatku linii + 1
--       ukryta w falszywej sklejce rozwin_log.py, patrz nizej)
--   105 linii odpowiedzi - tyle linii serwer napisal o najemniku w drugiej
--       osobie, udajac, ze pisze o nas
--
-- DLACZEGO NIE OTWIERAMY BRAMKI NA WPISANEJ KOMENDZIE "narozkaz ..."
-- ------------------------------------------------------------------
-- Bo to echo lokalne Mudleta, a nie odpowiedz serwera - i w 4 na 68 razy
-- nie znaczylo tego, co widac. Zmierzone przypadki:
--
--   * 3 razy (linie 621, 5526, 21832 pliku ALL.txt) miedzy echo a "Rozkazujesz"
--     wcisnela sie linia walki. Bramka otwarta na echu zaliczylaby cudzy cios
--     jako dzialanie najemnika.
--   * 1 raz (linia 10629) rozkaz w ogole nie doszedl do skutku - po echu
--     przyszlo "Nie widzisz przy sobie nikogo takiego." i tyle. Bramka
--     otwarta na echu zjadlaby nasza wlasna linie.
--
-- Linia serwera "Rozkazujesz ..." pojawia sie tylko wtedy, gdy rozkaz
-- naprawde poszedl, a odpowiedz zaczyna sie ZARAZ PO NIEJ: 67 na 67.
--
-- JAK DLUGO TRWA ODPOWIEDZ (zmierzone, nie zgadniete)
-- ---------------------------------------------------
--   przejdz do tylu      23 x   1 linia
--   napij sie ze studni  17 x   1 linia
--   wesprzyj             15 x   1 linia
--   inwentarz             4 x   3 linie
--   stan                  1 x   6 linii
--   umiejetnosci          1 x  25 linii    <- najdluzsza zaobserwowana
--   zaloz/daj/dobadz      6 x   1-2 linie
--
-- Kazda z 67 odpowiedzi konczy sie PUSTA LINIA - 67 na 67, zadnej pustej
-- linii w srodku. Limit bezpieczenstwa ustawiony na 30 (25 + zapas); w calym
-- logu nie zadzialal ani razu.
--
-- IMIE NIE JEST ZAKODOWANE NA SZTYWNO. Jest grupa we wzorcu - najemnik moze
-- sie zmienic, a gracz bywa w druzynie. W logu pada wylacznie "Gorzomowi"
-- (68 na 68), ale wzorzec tego nie zaklada.
--
-- TEN MODUL NICZEGO NIE WYSYLA DO GRY. Dwa triggery-obserwatory czytaja linie
-- i przestawiaja wlasna flage; jedna komenda "wl najemnik" ja pokazuje.
-- Flaga jest ustawiona JUZ W TRAKCIE zbierania linii (nie dopiero po
-- zamknieciu okna), bo inne triggery odpalaja sie na TEJ SAMEJ linii -
-- dlatego nie da sie tego oprzec na wl.blok.nasluchuj, ktory oddaje material
-- dopiero na koncu bloku.
--
-- W grze:  wl najemnik   - imie, licznik rozkazow, stan okna
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/najemnik.lua wymaga wl.txt - zaladuj wspolne/narzedzia.lua wczesniej")
assert(wl.widok, "modules/najemnik.lua wymaga wl.widok - zaladuj wiedza/widok.lua wczesniej")

local M = {}
wl.najemnik = M

-- Ile linii odpowiedzi wpuszczamy, zanim uznamy, ze cos poszlo nie tak.
-- 25 to najdluzsza zmierzona odpowiedz ("umiejetnosci"), 30 to ona plus zapas.
M.LIMIT = 30

-- Ostatnie znane imie. "" gdy jeszcze zadnego rozkazu nie widzielismy.
M.imie = ""
-- Ta sama rzecz w formie, w jakiej przyszla z serwera ("Gorzomowi").
M.imieOdmiana = ""

-- ===========================================================================
-- Wzorzec linii rozkazu - w JEDNYM miejscu, w dwoch skladniach
-- ===========================================================================
-- Trigger Mudleta potrzebuje PCRE, a maszyna stanow potrzebuje wzorca Lua
-- (do rozpoznania, ze biezaca linia to sama linia rozkazu, a nie odpowiedz
-- na niego). Obie wersje musza opisywac to samo - pilnuje tego test
-- tools/tests/najemnik.lua, ktory przepuszcza przez nie te same linie.
--
-- "^[> ]*" jest obowiazkowe: serwer przykleja znak zachety do poczatku linii,
-- gdy komendy ida szybko po sobie (w ALL.txt dotyczy to 941 linii).
M.WZORZEC_PCRE = "^[> ]*Rozkazujesz ([^:]+): (.+)$"
M.WZORZEC_LUA  = "^[>%s]*Rozkazujesz ([^:]+): (.+)$"

-- ===========================================================================
-- Mianownik imienia
-- ===========================================================================
-- Serwer podaje imie w celowniku ("Rozkazujesz GorzomOWI"), a reszta gry
-- pisze o nim w mianowniku ("Gorzom przechodzi do drugiego szeregu"). Zeby
-- dalo sie te dwie rzeczy zestawic, zdejmujemy koncowke celownika rodzaju
-- meskiego "-owi". To JEDYNA odmiana, ktora tu robimy - dla imienia, ktore
-- odmienia sie inaczej (np. zenskie "Indrze" od "Indra"), zwracamy forme
-- bez zmian, zamiast zgadywac. Lepiej oddac to, co przyszlo, niz wymyslic
-- imie, ktorego w grze nie ma.
function M.mianownik(forma)
  local f = wl.txt.trim(forma or "")
  if f == "" then return "" end
  local rdzen = f:match("^(.-)owi$")
  if rdzen and #rdzen >= 2 then return rdzen end
  return f
end

-- ===========================================================================
-- Bramka - czysta maszyna stanow (zero Mudleta, wiec testowalna poza gra)
-- ===========================================================================
--
-- wl.najemnik.bramka{ limit = 30 }  ->  obiekt z polami i metodami:
--
--   :rozkaz(imieForma, tresc)  otwiera okno; zwraca mianownik imienia
--   :linia(tekst) -> bool      czy TA linia nalezy do odpowiedzi najemnika
--   .otwarte                   czy okno jest otwarte (to czyta teraz())
--   .zebrane                   ile linii odpowiedzi juz przeszlo
--   .rozkazow                  ile rozkazow zliczono od zaladowania
--   .linii                     ile linii lacznie przypisano najemnikowi
--   .powod                     czym zamknelo sie ostatnie okno
--   .rozkazy                   { ["inwentarz"] = 4, ... }
--
-- KOLEJNOSC DECYZJI W :linia MA ZNACZENIE i jest podyktowana tym, ze nie
-- wiemy, w jakiej kolejnosci Mudlet odpali nasz trigger odliczajacy wzgledem
-- cudzych triggerow na tej samej linii:
--
--   1. linia rozkazu    -> nie liczymy jej, ale okno juz jest otwarte.
--      Gdyby trigger odliczajacy odpalil sie PO otwierajacym, bez tego
--      wyjatku sama linia "Rozkazujesz ..." zjadlaby jedno miejsce z limitu.
--   2. pusta / sam znak zachety -> zamknij. Pusta linia nie niesie lupu,
--      wiec nie ma znaczenia, czy zdazymy zamknac przed cudzym triggerem.
--   3. limit sprawdzamy PRZED zliczeniem, wiec wpuszczamy dokladnie 'limit'
--      linii, a decyzja o zamknieciu zapada na linii limit+1.
local function pustaLubZnakZachety(tekst)
  local t = wl.txt.clean(tekst or "")
  if t == "" then return "pusta" end
  -- Linia zlozona wylacznie ze znaku zachety. W logu z 14.09.2026 nie ma
  -- ani jednej takiej linii (serwer przykleja "> " do tresci, zamiast slac
  -- go osobno) - zostaje tu jako zabezpieczenie, nie jako zmierzony przypadek.
  if t:gsub("[>%s]", "") == "" then return "prompt" end
  return nil
end

function M.bramka(spec)
  spec = spec or {}
  local b = {
    limit        = spec.limit or M.LIMIT,
    otwarte      = false,
    zebrane      = 0,
    rozkazow     = 0,
    linii        = 0,
    powod        = nil,
    imie         = "",
    imieOdmiana  = "",
    ostatniRozkaz = nil,
    rozkazy      = {},
  }

  function b:zamknij(powod)
    self.otwarte = false
    self.powod = powod
  end

  function b:rozkaz(imieForma, tresc)
    local t = wl.txt.trim(tresc or ""):gsub("%.$", "")
    self.imieOdmiana = wl.txt.trim(imieForma or "")
    self.imie = M.mianownik(self.imieOdmiana)
    self.ostatniRozkaz = t
    self.rozkazow = self.rozkazow + 1
    self.rozkazy[t] = (self.rozkazy[t] or 0) + 1
    self.otwarte = true
    self.zebrane = 0
    self.powod = nil
    return self.imie
  end

  function b:linia(tekst)
    if not self.otwarte then return false end
    tekst = tekst or ""

    -- 1. sama linia rozkazu - nie jest odpowiedzia na siebie sama
    if tekst:match(M.WZORZEC_LUA) then return true end

    -- 2. koniec odpowiedzi
    local koniec = pustaLubZnakZachety(tekst)
    if koniec then
      self:zamknij(koniec)
      return false
    end

    -- 3. bezpiecznik
    if self.zebrane >= self.limit then
      self:zamknij("limit")
      return false
    end

    self.zebrane = self.zebrane + 1
    self.linii = self.linii + 1
    return true
  end

  return b
end

-- Bramka uzywana przez triggery. Testy karmia DOKLADNIE te sama droge
-- (M.rozkaz / M.linia), zeby nie sprawdzac czegos innego, niz dziala w grze.
M.aktywna = M.bramka{}

-- ===========================================================================
-- Znane imiona: najemnicy i towarzysze (to NIE sa moby)
-- ===========================================================================
-- Log 17.09.2026: nowy najemnik Brumb (mag powietrza), 222 linie "Brumb
-- wyprowadza pchniecie grawerowana ozdobna mizerykordia". Imie z "Rozkazujesz
-- Brumbowi" pada dopiero, gdy gracz wyda rozkaz - do tego czasu (i po kazdym
-- restarcie Mudleta) walka.lua zna tylko koleine "gorzom" i wpisalaby Brumba
-- do katalogu jako moba z mizerykordia. Gra nazywa najemnika wczesniej:
--
--   "Wzywasz Brumba, placac 6 zlotych i 86 srebrnych monet."   (biernik)
--   "Brumb dolacza do twojej druzyny."                          (mianownik)
--   "Za toba przybywa Brumb."                                   (mianownik,
--        kazdy, kto za Toba idzie - najemnik albo towarzysz; tez nie mob)
--   tabela "nalista":  "| Brumb  |  pryszczaty dlugobrody niziolek | ..."
--        (wszyscy najemnicy do wynajecia - poznajemy ich, zanim ktorys
--        cokolwiek zrobi)
--
-- Imiona trwale w Database_wlnajemnik.db, zeby restart Mudleta ich nie zapominal.
-- M.imie (najemnik, ktoremu rozkazujesz) zostaje jak bylo - bramka drugiej
-- osoby dziala tylko po "Rozkazujesz"; tutaj tylko zbior "kto nie jest mobem".

-- Bez wl.baza (test samej bramki) imiona zyja tylko do przeladowania.
local znaniDb = wl.baza and wl.baza.otworz{
  nazwa = "wl_najemnik", tabela = "znani",
  pola = { imie = "", skad = "", kiedy = wl.baza.CZAS },
  klucz = { "imie" },
} or nil
M.znani = {}         -- norm(imie) -> { imie = "Brumb", skad = "wezwanie" }

-- Kto chce wiedziec, ze imie padlo w grze (zbrojmistrz przelacza po tym
-- manekin najemnika). fn(imie, skad); skad: "wezwanie" / "druzyna" /
-- "towarzysz" / "nalista" / "rozkaz". Wolane przy KAZDYM wystapieniu, nie
-- tylko przy nowym imieniu - "Za toba przybywa Brumb" mowi, kto jest teraz
-- z Toba, a to jest wlasnie ta informacja.
M.obserwatorzy = {}
function M.naImie(fn)
  M.obserwatorzy[#M.obserwatorzy + 1] = fn
end
local function powiadom(imie, skad)
  for _, fn in ipairs(M.obserwatorzy) do
    local ok, err = pcall(fn, imie, skad)
    if not ok then wl.warn("najemnik: obserwator imienia: " .. tostring(err)) end
  end
end

local function zapamietajZnanego(imie, skad)
  imie = wl.txt.trim(imie or "")
  local k = wl.txt.norm(imie)
  if k == "" or #k < 3 then return false end
  local nowy = M.znani[k] == nil
  M.znani[k] = { imie = imie, skad = skad }
  if nowy and znaniDb then znaniDb:zapisz{ imie = imie, skad = skad or "" } end
  -- tabela "nalista" wymienia WSZYSTKICH do wynajecia - to nie jest "ten, ktory
  -- jest z Toba", wiec o niej nie powiadamiamy
  if skad ~= "nalista" then powiadom(imie, skad) end
  return nowy
end
M.zapamietajZnanego = zapamietajZnanego

for _, w in ipairs(znaniDb and znaniDb:wszystko() or {}) do
  local k = wl.txt.norm(w.imie)
  if k ~= "" then M.znani[k] = { imie = w.imie, skad = w.skad } end
end

function M.czyZnany(nazwa)
  local k = wl.txt.norm(nazwa)
  if k == "" then return false end
  if M.znani[k] then return true end
  if M.imie ~= "" and wl.txt.norm(M.imie) == k then return true end
  return false
end

-- Linia z gry -> czy nauczylismy sie nowego imienia. Czyste, do testow.
-- "Wzywasz Brumba, placac ..." - biernik, zdejmujemy koncowe "a" (Brumba ->
-- Brumb, Gorzoma -> Gorzom); imie konczace sie w mianowniku na "a" (jak
-- zenskie) w bierniku mialoby "e" - takiego nie ruszamy, zostawiamy jak jest.
function M.imieZLinii(tekst)
  local t = wl.txt.clean(tekst or ""):gsub("^[>%s]+", "")
  local m = t:match("^Wzywasz (%u%a+), placac ")
  if m then
    local rdzen = m:match("^(.-)a$")
    return (rdzen and #rdzen >= 3) and rdzen or m, "wezwanie"
  end
  m = t:match("^(%u%a+) dolacza do twojej druzyny%.$")
  if m then return m, "druzyna" end
  m = t:match("^Za toba przybywa (%u%a+)%.$")
  if m then return m, "towarzysz" end
  -- wiersz tabeli "nalista": "| Brumb  |  pryszczaty dlugobrody niziolek | ..."
  m = t:match("^|%s*(%u%a+)%s*|%s*%l[%l ]+|")
  if m and m ~= "Imie" then return m, "nalista" end
  return nil
end

function M.rozkaz(imieForma, tresc)
  local imie = M.aktywna:rozkaz(imieForma, tresc)
  M.imie = M.aktywna.imie
  if M.imie ~= "" then powiadom(M.imie, "rozkaz") end
  M.imieOdmiana = M.aktywna.imieOdmiana
  return imie
end

function M.linia(tekst)
  return M.aktywna:linia(tekst)
end

-- KONTRAKT DLA INNYCH MODULOW.
-- true = biezaca linia opisuje dzialania NAJEMNIKA, nie gracza.
function M.teraz()
  return M.aktywna.otwarte
end

function M.stan()
  local a = M.aktywna
  return {
    imie = M.imie, imieOdmiana = M.imieOdmiana,
    otwarte = a.otwarte, zebrane = a.zebrane, limit = a.limit,
    rozkazow = a.rozkazow, linii = a.linii, powod = a.powod,
    ostatniRozkaz = a.ostatniRozkaz, rozkazy = a.rozkazy,
  }
end

-- ===========================================================================
-- Triggery - oba sa OBSERWATORAMI
-- ===========================================================================
-- obserwator = true jest tu uczciwe, mimo ze modul trzyma stan: NIC nie idzie
-- do gry, a flage zapisuja wylacznie te dwa triggery. Kolizja z legacy nie ma
-- wiec czego zdublowac - stary trigger na tej samej linii nie przestawi naszej
-- flagi drugi raz. Gdyby ten modul kiedykolwiek zaczal cos wysylac (send,
-- expandAlias), flage 'obserwator' trzeba zdjac.

local otwierajaca = {
  path     = "/nowe/najemnik/rozkaz",
  name     = "najemnik-rozkaz",
  active   = true,
  obserwator = true,
  patterns = { { "regex", M.WZORZEC_PCRE } },
  -- Probka przepisana doslownie z ALL.txt, linia 5723.
  sample   = "Rozkazujesz Gorzomowi: inwentarz.",
  code = function()
    local m = rawget(_G, "matches")
    if not m or not m[2] then return end
    M.rozkaz(m[2], m[3])
  end,
}

if wl.checkConflicts(otwierajaca) then wl.trigger(otwierajaca) end

-- "^" w PCRE bez MULTILINE dopasowuje sie na poczatku kazdej linii bufora,
-- czyli lapie WSZYSTKO - lacznie z liniami pustymi, a to wlasnie one koncza
-- odpowiedz najemnika. Tak samo robi podajnik w modules/wspolne/bloki.lua.
local odliczajaca = {
  path     = "/nowe/najemnik/odliczanie",
  name     = "najemnik-odliczanie",
  active   = true,
  obserwator = true,
  -- "^[> ]*" jest tak samo pojemne jak samo "^" (gwiazdka dopuszcza zero
  -- znakow), a przy okazji spelnia regule projektu: kazdy wzorzec kotwiczony
  -- z lewej ma znosic doklejony prompt. Inaczej tools/tests/wzorce.lua slusznie
  -- to zglasza i regula robi sie negocjowalna.
  patterns = { { "regex", "^[> ]*" } },
  -- Probka przepisana doslownie z ALL.txt, linia 5724 - pierwsza linia
  -- odpowiedzi na "narozkaz inwentarz".
  sample   = "Trzymasz polyskujaca blekitna szable w prawej rece.",
  code = function()
    M.linia(rawget(_G, "line") or "")
  end,
}

if wl.checkConflicts(odliczajaca) then wl.trigger(odliczajaca) end

-- Uczenie imion (obserwator: czyta, zapisuje do wlasnej bazy, nic nie wysyla).
local uczaca = {
  path     = "/nowe/najemnik/imiona",
  name     = "najemnik-imiona",
  active   = true,
  obserwator = true,
  patterns = {
    { "regex", "^[> ]*Wzywasz [A-Z][a-z]+, placac " },
    { "regex", "^[> ]*[A-Z][a-z]+ dolacza do twojej druzyny\\.$" },
    { "regex", "^[> ]*Za toba przybywa [A-Z][a-z]+\\.$" },
    { "regex", "^[> ]*[|] [A-Z][a-z]+ +[|] " },
  },
  sample   = "Wzywasz Brumba, placac 6 zlotych i 86 srebrnych monet.",
  code = function()
    local imie, skad = M.imieZLinii(rawget(_G, "line") or "")
    if imie and zapamietajZnanego(imie, skad) then
      wl.info("najemnik/towarzysz zapamietany: " .. imie .. " (" .. skad .. ")")
    end
  end,
}

if wl.checkConflicts(uczaca) then wl.trigger(uczaca) end

-- ===========================================================================
-- Komenda "wl najemnik"
-- ===========================================================================
-- Nazwa z przedrostkiem "wl ", a nie samo "najemnik": Mudlet przepuszcza przez
-- aliasy takze to, co gracz wpisuje na ekranie logowania i w grze, a "najemnik"
-- to slowo, ktore w Warlocku moze padnac jako czesc komendy.

local W = wl.widok

wl.komenda{
  komenda = "wl najemnik", regex = "^wl najemnik$", sample = "wl najemnik",
  grupa = "diagnostyka",
  opis = "stan bramki najemnika: imie, ile rozkazow, czy okno otwarte",
  code = function()
    local s = M.stan()
    W.naglowek("NAJEMNIK", s.rozkazow .. " rozkazow, " .. s.linii .. " linii przejetych")
    W.pusta()
    W.wiersz("imie", s.imie ~= "" and s.imie or "(jeszcze nieznane)")
    if s.imieOdmiana ~= "" and s.imieOdmiana ~= s.imie then
      W.wiersz("jak pisze serwer", s.imieOdmiana)
    end
    if s.otwarte then
      W.wiersz("okno", "OTWARTE - " .. s.zebrane .. "/" .. s.limit .. " linii", "yellow")
    else
      W.wiersz("okno", "zamkniete" .. (s.powod and (" (" .. s.powod .. ")") or ""), "grey")
    end
    W.wiersz("ostatni rozkaz", s.ostatniRozkaz or "-")
    local ile = 0
    for _ in pairs(s.rozkazy) do ile = ile + 1 end
    if ile > 0 then
      W.pusta()
      cecho("\n  <yellow>ROZKAZY<reset>")
      local klucze = {}
      for k in pairs(s.rozkazy) do klucze[#klucze + 1] = k end
      table.sort(klucze, function(a, b)
        if s.rozkazy[a] ~= s.rozkazy[b] then return s.rozkazy[a] > s.rozkazy[b] end
        return a < b
      end)
      for _, k in ipairs(klucze) do
        cecho(string.format("\n    <grey>%-34s %d x<reset>", k, s.rozkazy[k]))
      end
      cecho("\n")
    end
    W.stopka()
  end,
}

end
