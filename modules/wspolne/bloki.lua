-- ---------------------------------------------------------------------------
-- modules/wspolne/bloki.lua - przechwytywanie wieloliniowych blokow (wl.blok).
--
-- PO CO TO ISTNIEJE. Sporo tego, co Warlock wypisuje, to nie jedna linia,
-- tylko kilka: opis przedmiotu po "ocen", opis moba po "ob", receptura,
-- zawartosc pojemnika. Trigger Mudleta widzi linie po linii, wiec kazdy
-- skrypt, ktory chce taki blok, musi sam trzymac stan "teraz zbieram".
-- Stary zestaw robi to trzy razy od nowa (start oceny / koniec oceny /
-- zbieraj linie w triggerach uzytkownika, oraz wlasne warianty w Zielniku
-- i Laziku) - i za kazdym razem inaczej radzi sobie z tym, co ma sie stac,
-- gdy blok sie nie domknie.
--
-- Tutaj jest jedna maszyna. Dzieli sie na dwie czesci:
--
--   wl.blok.zbieracz{...}    czysta maszyna stanow. Karmisz ja linia po linii
--                            przez :linia(tekst). Zero Mudleta, wiec da sie
--                            ja przetestowac poza gra - i tak jest testowana.
--
--   wl.blok.nasluchuj{...}   to samo, podlaczone do Mudleta. WSZYSTKIE
--                            nasluchy dziela JEDEN staly trigger lapiacy
--                            kazda linie; kazdy zbieracz sam decyduje, czy
--                            ta linia go zaczyna, dotyczy, czy konczy.
--
-- ZAWSZE jest wyjscie awaryjne: 'limit' (domyslnie 60 linii). Gdyby wzorzec
-- konca nie trafil, blok zamknie sie sam i zawola obsluge z powodem "limit",
-- zamiast zbierac bez konca.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/wspolne/bloki.lua wymaga wl.txt - zaladuj wspolne/narzedzia.lua wczesniej")

local blok = {}
wl.blok = blok

local LIMIT_DOMYSLNY = 60

-- ===========================================================================
-- Dopasowania
-- ===========================================================================
-- Wzorzec moze byc podany na trzy sposoby:
--   { "regex", "^Oceniasz" }   wzorzec Mudleta (regex / substring / begin / exact)
--   "pusta"                    linia pusta po oczyszczeniu - tak Warlock
--                              najczesciej oddziela sekcje
--   function(linia) -> bool    cokolwiek wlasnego
--
-- Dla typu "regex" bez rex_pcre wl.pasuje zwraca nil ("nie umiem ocenic").
-- Traktujemy to jak "nie pasuje" i mowimy o tym glosno raz - ciche false
-- udawaloby wiedze, ktorej nie mamy. W Mudlecie rex_pcre jest zawsze.

local ostrzezonoOBraku = false

function blok.dopasowanie(wzorzec, opis)
  if type(wzorzec) == "function" then return wzorzec end

  -- koniec = false  ->  zaden wzorzec nie konczy bloku. Blok zamknie sie
  -- wtedy po ciszy (bezczynnoscMs), na kolejnym starcie (restart) albo na
  -- limicie. Tego potrzebuje "ocen": nie ma tam linii, ktora zawsze konczy.
  if wzorzec == false then
    return function() return false end
  end

  if wzorzec == "pusta" or wzorzec == nil then
    return function(linia) return wl.txt.pusta(linia) end
  end

  assert(type(wzorzec) == "table" and type(wzorzec[1]) == "string",
         "wl.blok: nieznany wzorzec w " .. tostring(opis))

  local rodzaj, tresc = wzorzec[1], wzorzec[2]
  return function(linia)
    local w = wl.pasuje(rodzaj, tresc, linia)
    if w == nil then
      if not ostrzezonoOBraku then
        ostrzezonoOBraku = true
        wl.warn("brak rex_pcre - wzorce regex w blokach nie beda dopasowywane ("
                .. tostring(opis) .. ")")
      end
      return false
    end
    return w
  end
end

-- ===========================================================================
-- Zbieracz - czysta maszyna stanow
-- ===========================================================================
--
-- wl.blok.zbieracz{
--   nazwa     = "ocen",                      -- do komunikatow
--   od        = { "begin", "Oceniasz" },     -- linia otwierajaca
--   koniec    = "pusta",                     -- linia zamykajaca (domyslnie pusta)
--   konczNa   = 1,      -- KTORE z kolei trafienie wzorca konca zamyka blok.
--                       -- W Warlocku pusta linia stoi CZESTO W SRODKU bloku:
--                       -- w "ocen" przedmiotu oddziela opis od statystyk,
--                       -- a przy "przygladasz sie" stoi zaraz po pierwszej
--                       -- linii. Dla takich blokow ustaw 2 albo 3.
--   zStartem  = true,   -- czy linia otwierajaca wchodzi do bloku (domyslnie tak)
--   zKoncem   = false,  -- czy linia zamykajaca wchodzi do bloku (domyslnie nie)
--   surowe    = false,  -- true = zapisuj linie bez czyszczenia z kolorow
--   restart   = false,  -- true = ponowne trafienie 'od' w trakcie zaczyna od nowa
--   limit     = 60,     -- bezpiecznik na liczbe linii
--   bezczynnoscMs = 300,-- (tylko nasluchuj) domknij blok po tylu ms ciszy.
--                       -- Dla "ocen" to JEDYNY pewny koniec - liczba pustych
--                       -- linii zalezy od przedmiotu. Powod: "cisza".
--   gotowe    = function(linie, powod) end,  -- powod: "koniec" albo "limit"
-- }
--
-- :linia(tekst) zwraca: nil (nic), "start", "zbieram", "koniec", "limit".

local Zbieracz = {}
Zbieracz.__index = Zbieracz

function blok.zbieracz(spec)
  assert(type(spec) == "table", "wl.blok.zbieracz: oczekuje tablicy")
  local z = setmetatable({
    nazwa     = spec.nazwa or "blok",
    pasujeOd  = blok.dopasowanie(spec.od, (spec.nazwa or "blok") .. "/od"),
    pasujeDo  = blok.dopasowanie(spec.koniec, (spec.nazwa or "blok") .. "/koniec"),
    zStartem  = spec.zStartem ~= false,
    zKoncem   = spec.zKoncem == true,
    surowe    = spec.surowe == true,
    restart   = spec.restart == true,
    limit     = spec.limit or LIMIT_DOMYSLNY,
    konczNa   = spec.konczNa or 1,
    gotowe    = spec.gotowe,
    stan      = "czeka",
    linie     = {},
    trafienKonca = 0,
  }, Zbieracz)
  return z
end

function Zbieracz:aktywny()
  return self.stan == "zbiera"
end

function Zbieracz:_dopisz(tekst)
  self.linie[#self.linie + 1] = self.surowe and tekst or wl.txt.clean(tekst)
end

function Zbieracz:_zacznij(tekst)
  self.stan = "zbiera"
  self.linie = {}
  self.trafienKonca = 0
  if self.zStartem then self:_dopisz(tekst) end
  return "start"
end

function Zbieracz:_zakoncz(powod)
  local linie = self.linie
  self.stan = "czeka"
  self.linie = {}
  if self.gotowe then self.gotowe(linie, powod) end
  return powod
end

-- Domyka blok TERAZ i wola obsluge - o ile cokolwiek zebrano.
-- Uzywane przez zamkniecie po ciszy (patrz bezczynnoscMs nizej).
function Zbieracz:zakonczTeraz(powod)
  if self.stan ~= "zbiera" then return nil end
  return self:_zakoncz(powod or "cisza")
end

-- Przerywa zbieranie BEZ wolania obslugi. Do sprzatania.
function Zbieracz:przerwij()
  self.stan = "czeka"
  self.linie = {}
  self.trafienKonca = 0
end

function Zbieracz:linia(tekst)
  tekst = tekst or ""

  if self.stan ~= "zbiera" then
    -- Uwaga: linii startowej nie sprawdzamy wzorcem konca. Gdyby oba pasowaly
    -- do tej samej linii, blok zamykalby sie natychmiast po otwarciu.
    if self.pasujeOd(tekst) then return self:_zacznij(tekst) end
    return nil
  end

  if self.restart and self.pasujeOd(tekst) then
    return self:_zacznij(tekst)
  end

  if self.pasujeDo(tekst) then
    self.trafienKonca = self.trafienKonca + 1
    if self.trafienKonca >= self.konczNa then
      if self.zKoncem then self:_dopisz(tekst) end
      return self:_zakoncz("koniec")
    end
    -- To dopiero N-te z kolei trafienie, blok trwa dalej. Linie ZAPISUJEMY:
    -- przy pustej linii to ona wyznacza granice sekcji w srodku bloku
    -- (w "ocen" oddziela opis od statystyk) i parser ma z tego pozytek.
    self:_dopisz(tekst)
    return "zbieram"
  end

  self:_dopisz(tekst)
  if #self.linie >= self.limit then
    return self:_zakoncz("limit")
  end
  return "zbieram"
end

-- ===========================================================================
-- Podlaczenie do Mudleta
-- ===========================================================================
-- JEDEN staly trigger na wszystkie linie, a nie trigger startowy plus
-- doklejany na czas bloku trigger zbierajacy.
--
-- Poprzednia wersja tworzyla i ubijala trigger zbierajacy przy kazdym bloku,
-- a do tego pilnowala numeru linii startowej, zeby nie policzyc jej dwa razy.
-- Za duzo ruchomych czesci: w grze zdarzylo sie, ze blok "ocen" zlapal JEDNA
-- linie i sie zamknal, mimo ze gra wypisala caly. Tutaj nie ma czego zgubic -
-- zbieracz dostaje po prostu wszystkie linie po kolei i sam decyduje, kiedy
-- zaczyna i konczy.
--
-- Koszt: jeden trigger dopasowujacy sie do kazdej linii gry, wolajacy kilka
-- maszyn stanow. Kazda z nich to jedno dopasowanie wzorca - mniej niz robi
-- dowolny trigger kolorujacy ze starego zestawu.

local nasluchy = {}
local idPodajnika = nil

-- Usuwa ID z rejestru sprzatania, gdy ubilismy cos sami. Bez tego lista
-- wl.ids.timers rosnie o jeden wpis na kazda linie bloku.
local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

local function podajLinie()
  local linia = rawget(_G, "line") or ""
  for _, n in ipairs(nasluchy) do
    local ok, err = pcall(n.karm, linia)
    if not ok then
      wl.warn("blok " .. n.nazwa .. ": blad przy obsludze linii: " .. tostring(err))
    end
  end
end

local function zapewnijPodajnik()
  if idPodajnika then return end
  -- "^" w PCRE bez MULTILINE dopasowuje sie na poczatku kazdej linii bufora,
  -- czyli lapie wszystko - lacznie z pustymi, a te wyznaczaja sekcje w srodku
  -- bloku "ocen".
  idPodajnika = wl.remember("triggers", tempRegexTrigger("^", podajLinie))
end

-- wl.blok.nasluchuj{ ... }  - pola jak w zbieraczu, plus:
--   probka  przykladowa linia startowa - do wykrywania kolizji (podawaj zawsze)
--
-- 'od' moze byc dowolnym wzorcem zbieracza (takze funkcja), bo nie staje sie
-- juz triggerem Mudleta - sprawdza go maszyna stanow.
function blok.nasluchuj(spec)
  assert(type(spec) == "table", "wl.blok.nasluchuj: oczekuje tablicy")

  local nazwa = spec.nazwa or "blok"
  local idTimera = nil
  local z

  -- UWAGA, ta sama pulapka co przy killKey: killTimer przyjmuje ID jako
  -- STRING, nie liczbe ("Use the Timer ID returned by tempTimer() as name
  -- parameter. ID is a string and not a number." - CoreMudlet.lua 4.19.1).
  -- Podany liczba nic nie ubija i NIE zglasza bledu.
  local function skasujTimer()
    if idTimera then
      pcall(killTimer, tostring(idTimera))
      zapomnijTimer(idTimera)
      idTimera = nil
    end
  end

  -- Blok domyka sie sam po 'bezczynnoscMs' od ostatniej linii.
  --
  -- PO CO. Dla "ocen" nie ma wzorca konca, ktory dzialalby zawsze: liczba
  -- pustych linii w bloku ZALEZY OD PRZEDMIOTU (zmierzone na logu z gry -
  -- bron 3, zbroja 2, a dwa pierscienie po 2 i 3). Za to cala odpowiedz
  -- przychodzi jedna porcja, wiec chwila ciszy jest wiarygodnym koncem.
  local function odswiezTimer()
    if not spec.bezczynnoscMs then return end
    skasujTimer()
    idTimera = wl.remember("timers", tempTimer(spec.bezczynnoscMs / 1000, function()
      idTimera = nil
      z:zakonczTeraz("cisza")
    end))
  end

  local wewn = {}
  for k, v in pairs(spec) do wewn[k] = v end
  wewn.gotowe = function(linie, powod)
    skasujTimer()
    if spec.gotowe then
      local ok, err = pcall(spec.gotowe, linie, powod)
      if not ok then
        wl.warn("blok " .. nazwa .. ": blad w obsludze bloku: " .. tostring(err))
      end
    end
  end

  z = blok.zbieracz(wewn)

  -- Kontrola kolizji jest teraz INFORMACYJNA: nie rejestrujemy juz wlasnego
  -- triggera na wzorzec startowy, wiec nie da sie nic zdublowac. Nadal warto
  -- wiedziec, ze na tej samej linii siedzi aktywny trigger starego zestawu.
  if type(spec.od) == "table" and type(spec.od[1]) == "string" then
    if not spec.probka then
      wl.warn("blok " .. nazwa .. ": brak pola 'probka' - kontrola kolizji bedzie plytka")
    end
    wl.checkConflicts{ patterns = { spec.od }, sample = spec.probka,
                       path = "/nowe/blok/" .. nazwa }
  end

  nasluchy[#nasluchy + 1] = {
    nazwa = nazwa,
    zbieracz = z,
    karm = function(linia)
      z:linia(linia)
      if z:aktywny() then odswiezTimer() end
    end,
  }
  zapewnijPodajnik()
  return z
end

function blok.stan()
  local out = {}
  for _, n in ipairs(nasluchy) do
    out[#out + 1] = {
      nazwa = n.nazwa,
      stan = n.zbieracz.stan,
      linie = #n.zbieracz.linie,
    }
  end
  return out
end

wl.komenda{
  komenda = "wl bloki", regex = "^wl bloki$", sample = "wl bloki",
  grupa = "diagnostyka", opis = "co nasluchuje na wieloliniowe bloki tekstu",
  code = function()
    local lista = blok.stan()
    if #lista == 0 then
      wl.info("bloki: nic nie nasluchuje")
      return
    end
    wl.info("bloki (" .. #lista .. "):")
    for _, x in ipairs(lista) do
      cecho(string.format("\n    %-20s %-8s %d linii w buforze", x.nazwa, x.stan, x.linie))
    end
    cecho("\n")
  end,
}

end
