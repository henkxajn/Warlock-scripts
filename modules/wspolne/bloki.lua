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
--   wl.blok.nasluchuj{...}   to samo, podlaczone do Mudleta: rejestruje
--                            trigger na linii startowej, a na czas zbierania
--                            dokłada tymczasowy trigger lapiacy kazda linie.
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
--   zStartem  = true,   -- czy linia otwierajaca wchodzi do bloku (domyslnie tak)
--   zKoncem   = false,  -- czy linia zamykajaca wchodzi do bloku (domyslnie nie)
--   surowe    = false,  -- true = zapisuj linie bez czyszczenia z kolorow
--   restart   = false,  -- true = ponowne trafienie 'od' w trakcie zaczyna od nowa
--   limit     = 60,     -- bezpiecznik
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
    gotowe    = spec.gotowe,
    stan      = "czeka",
    linie     = {},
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

-- Przerywa zbieranie BEZ wolania obslugi. Do sprzatania.
function Zbieracz:przerwij()
  self.stan = "czeka"
  self.linie = {}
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
    if self.zKoncem then self:_dopisz(tekst) end
    return self:_zakoncz("koniec")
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

local nasluchy = {}

-- Usuwa ID z rejestru sprzatania, gdy ubilismy trigger sami. Bez tego lista
-- wl.ids.triggers rosnie o jeden wpis na kazdy przechwycony blok.
local function zapomnij(id)
  local lista = wl.ids and wl.ids.triggers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

local function nrLinii()
  if type(getLineNumber) == "function" then
    local ok, n = pcall(getLineNumber)
    if ok then return n end
  end
  return nil
end

-- wl.blok.nasluchuj{ ... }  - pola jak w zbieraczu, plus:
--   od      MUSI byc wzorcem Mudleta ({ "regex", ... }), bo staje sie triggerem
--   probka  przykladowa linia startowa - do wykrywania kolizji (podawaj zawsze)
function blok.nasluchuj(spec)
  assert(type(spec) == "table", "wl.blok.nasluchuj: oczekuje tablicy")
  assert(type(spec.od) == "table" and type(spec.od[1]) == "string",
         "wl.blok.nasluchuj: 'od' musi byc wzorcem Mudleta, np. { \"regex\", \"^Oceniasz\" }")

  local nazwa = spec.nazwa or "blok"
  local idZbierania = nil

  local function przestanZbierac()
    if idZbierania then
      pcall(killTrigger, tostring(idZbierania))
      zapomnij(idZbierania)
      idZbierania = nil
    end
  end

  -- Kopia spec z podmieniona obsluga: najpierw ubijamy trigger zbierajacy,
  -- dopiero potem wolamy kod uzytkownika (zeby jego blad nie zostawil
  -- wiszacego triggera lapiacego kazda linie).
  local wewn = {}
  for k, v in pairs(spec) do wewn[k] = v end
  wewn.gotowe = function(linie, powod)
    przestanZbierac()
    if spec.gotowe then
      local ok, err = pcall(spec.gotowe, linie, powod)
      if not ok then
        wl.warn("blok " .. nazwa .. ": blad w obsludze bloku: " .. tostring(err))
      end
    end
  end

  local z = blok.zbieracz(wewn)

  local startSpec = {
    path = "/nowe/blok/" .. nazwa,
    name = nazwa,
    active = true,
    patterns = { spec.od },
    sample = spec.probka,
    code = function()
      local linia = rawget(_G, "line") or ""
      local nrStartu = nrLinii()
      z:linia(linia)
      if not z:aktywny() then return end

      przestanZbierac()
      -- "^" w PCRE bez MULTILINE dopasowuje sie na poczatku kazdej linii
      -- bufora, czyli ten trigger lapie wszystko. Zyje tylko na czas bloku.
      idZbierania = wl.remember("triggers", tempRegexTrigger("^", function()
        -- Linii, na ktorej blok wystartowal, nie liczymy drugi raz -
        -- nie polegamy na tym, w jakiej kolejnosci Mudlet obsluzy trigger
        -- dolozony w trakcie przetwarzania tej samej linii.
        local nr = nrLinii()
        if nrStartu and nr and nr == nrStartu then return end
        z:linia(rawget(_G, "line") or "")
      end))
    end,
  }

  if not spec.probka then
    wl.warn("blok " .. nazwa .. ": brak pola 'probka' - kontrola kolizji bedzie plytka")
  end
  if not wl.checkConflicts(startSpec) then
    wl.warn("blok " .. nazwa .. ": NIE rejestruje - patrz kolizje wyzej")
    return nil
  end

  wl.trigger(startSpec)
  nasluchy[#nasluchy + 1] = { nazwa = nazwa, zbieracz = z }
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

if wl.checkConflicts{ regex = "^wl bloki$", sample = "wl bloki" } then
  wl.remember("aliases", tempAlias("^wl bloki$", function()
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
  end))
end

end
