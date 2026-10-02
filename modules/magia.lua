-- ---------------------------------------------------------------------------
-- modules/magia.lua - kolory twoich czarow i modlitw.
--
-- CZEGO CHCIALES
--   "kazdy tekst zwiazany z moimi czarami pokolorowany; leczenie - swietlisto
--    niebieskie, czary ofensywne - im mocniejsze uderzenie, tym bardziej
--    czerwony kolor"
--
-- JAK TO DZIALA
-- -------------
-- Gra podaje sile uderzenia lancy SLOWNIE, w jednym miejscu zdania:
--
--   "# Spleciona ze swiatla lanca mknie w kierunku tepego kobolda, by z impetem
--    trafic go w lewe ramie. Ostrze wloczni zanurza sie w nim WYRAZNIE, raniac
--    i palac magiczna energia."
--
-- Ten czlon przed przecinkiem to caly stopien. Zmierzone na 182 trafieniach
-- z dwoch logow (12.09.2026): wystarczy JEDEN wzorzec, a stopien odczytac
-- z tabeli - zamiast osmiu osobnych triggerow.
--
-- KOLEJNOSC STOPNI NIE JEST ZGADNIETA. Wynika z pomiaru: mediana liczby linii
-- od trafienia do zgonu zwyklego moba (bez bossa) spada monotonicznie
--   nieznacznie 29 -> wyraznie 21 -> syk 13 -> gleboko 10 -> w calosci 4
--   -> z pelna szybkoscia 1
-- Dwa najnizsze stopnie ("jedynie czubkiem", "delikatnie") padly WYLACZNIE
-- przeciw bossowi i drugiemu graczowi, wiec ich miejsce na dole drabiny
-- wynika z tresci zdania, a nie z pomiaru - i tak jest tu zapisane.
--
-- OSTATNI STOPIEN TO NIE SILA, TO ZABOJSTWO. "z pelna szybkoscia ... przechodzi
-- na wylot" - w 23 przypadkach na 23 nastepna linia to "osuwa sie na ziemie
-- w agonii", a po niej "Zabiles". Dlatego dostaje tlo, nie samo pismo.
--
-- KOLORUJEMY FRAGMENT, NIE CALA LINIE. Linia lancy ma mediane 196 znakow
-- i sklada sie z 2-3 osobnych zdan; gradient ma sens tylko wtedy, gdy niesie
-- jedno zdanie o sile. Fragment "Ostrze wloczni zanurza sie" wystepuje
-- w linii dokladnie raz (sprawdzone na 14 437 liniach), wiec selectString
-- jest jednoznaczny.
--
-- WARUNEK, BEZ KTOREGO TEGO NIE WIDAC: twoj wlasny trigger "swietlista lanca"
-- przemalowywal CALA linie na jeden roz - nie "bil sie" z gradientem, tylko go
-- zamalowywal. Wylaczony 12.09.2026 przez tools/profil_wylacz.py.
--
-- Modul NICZEGO NIE WYSYLA do gry. Same kolory.
--
-- W grze:  wl magia   - tabela stopni i licznik, ile razy co padlo
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/magia.lua wymaga wl.txt")
assert(wl.kolory, "modules/magia.lua wymaga wl.kolory (wiedza/kolory.lua)")

local M = {}
wl.magia = M

-- ===========================================================================
-- Paleta - JEDNA, WSPOLNA Z CIOSAMI BRONIA (27.09.2026)
-- ===========================================================================
-- Do 27.09.2026 lanca miala tu wlasny gradient pomaranczowo-czerwony. Po
-- unifikacji kolorow walki (modules/wiedza/kolory.lua) ta barwa znaczy
-- "WROG BIJE MNIE", a lanca to przeciez moj cios - wiec bierze te sama rampe,
-- co ciosy bronia: os "jaWrog", lodowaty blekit, jasnosc rosnaca z sila.
--
-- Osiem szczebli drabiny lancy przelicza na wspolna skale 1-9 funkcja
-- wl.kolory.lanca(stopien). Osmy stopien to nie sila, tylko zabojstwo -
-- dostaje tlo, tak samo jak "Zabiles" w module ciosow.
--
-- KOLEJNOSC STOPNI ZOSTAJE bez zmian (patrz naglowek pliku): wynika z pomiaru
-- median liczby linii do zgonu, nie z barw.
local function zLancy(stopien)
  local rgb, tlo = wl.kolory.lanca(stopien)
  return rgb, tlo
end

M.stopnie = {
  { fraza = "jedynie czubkiem",                 stopien = 1 },
  { fraza = "delikatnie",                       stopien = 2 },
  { fraza = "nieznacznie",                      stopien = 3 },
  { fraza = "wyraznie",                         stopien = 4 },
  { fraza = "w akompaniamencie glosnego syku",  stopien = 5 },
  { fraza = "gleboko",                          stopien = 6 },
  { fraza = "w calosci",                        stopien = 7 },
  -- Stopien 8 = zabicie. Tlo, zeby nie dalo sie go przeoczyc.
  { fraza = "z pelna szybkoscia",               stopien = 8, zabojstwo = true },
}
-- Barwy dociagane z palety - nie przepisujemy ich tu drugi raz, bo wtedy
-- podkrecenie "wl kolory jasnosc" rozjechaloby magie z reszta walki.
for _, w in ipairs(M.stopnie) do
  w.rgb, w.tlo = zLancy(w.stopien)
end

-- Leczenie: blekit = TY, turkus = GORZOM; jasnosc = sila. Rozroznisz katem oka,
-- bez czytania, kogo wlasnie uleczyles. Leczenie NIE jest ciosem, wiec nie
-- idzie na zadna os - ale mieszka w tej samej palecie.
M.leczenie = wl.kolory.LECZENIE

-- Rozjasnione 12.09.2026 na prosbe uzytkownika ("kolory magii sa troche
-- niewidoczne"). Przygotowanie modlitwy zostaje najciemniejsze z calej palety,
-- bo to najczestsza rodzina linii (428 w dwoch logach) - ale i ono poszlo
-- w gore na tyle, zeby dalo sie je przeczytac.
M.inne = wl.kolory.MAGIA_INNE

M.licznik = {}

-- ===========================================================================
-- Malowanie
-- ===========================================================================

local function zlicz(co)
  M.licznik[co] = (M.licznik[co] or 0) + 1
end

-- Maluje FRAGMENT biezacej linii. Zwraca false, gdy fragmentu nie ma -
-- np. gdy inny trigger zdazyl przepisac linie przez replace().
local function malujFragment(fragment, rgb, tlo)
  local wybierz = rawget(_G, "selectString")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  local gdzie = wybierz(fragment, 1)
  -- selectString oddaje pozycje albo -1. Bez tego sprawdzenia pomalowalibysmy
  -- to, co akurat bylo zaznaczone wczesniej.
  if type(gdzie) == "number" and gdzie < 0 then return false end
  ustaw(rgb[1], rgb[2], rgb[3])
  local ustawTlo = rawget(_G, "setBgColor")
  if tlo and type(ustawTlo) == "function" then ustawTlo(tlo[1], tlo[2], tlo[3]) end
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

local function malujLinie(rgb)
  local wybierz = rawget(_G, "selectCurrentLine")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  wybierz()
  ustaw(rgb[1], rgb[2], rgb[3])
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

-- Stopien po frazie. Zwraca wpis z M.stopnie albo nil.
function M.stopienZFrazy(fraza)
  fraza = wl.txt.trim(fraza or "")
  for _, s in ipairs(M.stopnie) do
    if s.fraza == fraza then return s end
  end
  return nil
end

-- Nieznany stopien nie moze przejsc bez sladu - inaczej nowy wariant gry
-- wtopilby sie w tlo i nikt by sie nie dowiedzial, ze cos wypadlo z tabeli.
-- Ale tez nie moze krzyczec przy kazdej linii: raz na fraze na sesje.
M.nieznane = {}
local function zglosNieznany(fraza)
  if M.nieznane[fraza] then return end
  M.nieznane[fraza] = true
  wl.warn("magia: nieznany stopien lancy " .. string.format("%q", fraza)
          .. " - przyslij log, dopisze go do drabiny")
end

-- ===========================================================================
-- Triggery - wszystkie sa OBSERWATORAMI (czytaja linie i zmieniaja kolor)
-- ===========================================================================

local function obserwator(nazwa, wzorzec, probka, kod)
  local spec = {
    path = "/nowe/magia/" .. nazwa,
    name = "magia-" .. nazwa,
    active = true,
    obserwator = true,
    patterns = { { "regex", wzorzec } },
    sample = probka,
    code = kod,
  }
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- --- ofensywa: trafienie lancy -------------------------------------------
-- 182 trafienia na 182 mozliwe. Bez kotwicy z lewej: zdanie stoi w srodku
-- linii, ktora bywa poprzedzona prefiksem dorysowanym przez inny skrypt.
obserwator("lanca-trafienie",
  "Ostrze wloczni zanurza sie w nim ([^,.]+)[,.]",
  "Ostrze wloczni zanurza sie w nim wyraznie, raniac i palac magiczna energia.",
  function()
    local fraza = matches and matches[2]
    if not fraza then return end
    local s = M.stopienZFrazy(fraza)
    if not s then
      zglosNieznany(wl.txt.trim(fraza))
      malujFragment("Ostrze wloczni zanurza sie", M.inne.nieznany)
      zlicz("nieznany")
      return
    end
    zlicz("stopien" .. s.stopien)
    -- Przy zabojstwie malujemy od poczatku zdania o locie, zeby caly opis
    -- smiertelnego trafienia byl jednym blokiem, a nie polowa linii.
    if s.zabojstwo then
      malujFragment("Ostrze wloczni zanurza sie", s.rgb, s.tlo)
    else
      malujFragment("Ostrze wloczni zanurza sie", s.rgb)
    end
  end)

-- --- ofensywa: lot, wystrzal, unik, utrata celu ---------------------------
obserwator("lanca-lot",
  "Spleciona ze swiatla lanca mknie w kierunku (.+?), by z impetem trafic go w (.+?)\\.",
  "Spleciona ze swiatla lanca mknie w kierunku tepego sredniego kobolda, by z impetem trafic go w lewe ramie.",
  function()
    zlicz("lot")
    malujFragment("Spleciona ze swiatla lanca mknie", M.inne.lot)
  end)

-- 205 wystapien, dzis ZUPELNIE bezbarwne: twoj trigger ma na to galaz, ale
-- nie ma wzorca, ktory by ja uruchomil (patrz MIGRACJA-UWAGI.md B17).
obserwator("lanca-wystrzal",
  "^[> ]*(?:[\\^*#+~?] )?Delikatnym gestem rak posylasz go w strone (.+)\\.$",
  "Delikatnym gestem rak posylasz go w strone tepego sredniego kobolda.",
  function() zlicz("wystrzal") malujLinie(M.inne.wystrzal) end)

obserwator("lanca-unik",
  "uskakuje przed pedzacym pociskiem",
  "on jednak wykazuje sie nadzwyczajnym refleksem i uskakuje przed pedzacym pociskiem.",
  function() zlicz("unik") malujFragment("uskakuje przed pedzacym pociskiem", M.inne.unik) end)

obserwator("lanca-cel-zniknal",
  "^[> ]*(?:[\\^*#+~?] )?Cel twojego zaklecia gwaltownie i niespodziewanie zniknal\\.$",
  "Cel twojego zaklecia gwaltownie i niespodziewanie zniknal.",
  function() zlicz("celZniknal") malujLinie(M.inne.celZniknal) end)

-- --- leczenie -------------------------------------------------------------
-- 46 trafien na 46. Zdanie ma dwie formy: "nad zranione miejsce Gorzoma"
-- (leczysz najemnika) i "nad zranionym miejscem" (leczysz siebie).
obserwator("leczenie",
  -- ".*?" a nie ".-": to jest PCRE Mudleta, nie wzorzec Lua. Pomylka tych
  -- dwoch skladni daje wzorzec, ktory sie kompiluje i nigdy nie trafia -
  -- zlapal to tools/sprawdz_wzorce.py na probce.
  "Wyciagasz reke nad (?:zranione miejsce (.+?)|zranionym miejscem), szepczac slowa zaklecia\\..*?zasklepia i leczy ([^.]+)\\.",
  "Wyciagasz reke nad zranione miejsce Gorzoma, szepczac slowa zaklecia. Chwile pozniej pojawia sie pulsujace, blekitne swiatlo, ktore wnikajac w cialo, zasklepia i leczy kilka ran.",
  function()
    local kogo = matches and matches[2]          -- nil = leczysz siebie
    local ile = matches and matches[3]
    local tabela = (kogo and kogo ~= "") and M.leczenie.gorzom or M.leczenie.ja
    local rgb = tabela[wl.txt.trim(ile or "")]
    if not rgb then
      -- Postac zna 18 czarow, w tym szesc leczniczych. Nieznana sila to nie
      -- blad, tylko czar, ktorego jeszcze nie widzielismy.
      rgb = M.inne.nieznany
      zlicz("leczenie-nieznane")
    else
      zlicz((kogo and kogo ~= "") and "leczenie-gorzom" or "leczenie-ja")
    end
    malujFragment("Wyciagasz reke nad", rgb)
  end)

-- --- przygotowanie modlitwy (przygaszone) ---------------------------------
-- To najczestsza rodzina linii magicznych (428 w dwoch logach). Nie chcemy
-- jej podswietlac - chcemy ja PRZYGASIC, zeby nie zaslaniala reszty.
obserwator("skupienie",
  "^[> ]*(?:[\\^*#+~?] )?(?:W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy"
  .. "|Osiagasz stan naboznego skupienia niezbedny do odprawienia modlitwy"
  .. "|Wokol twej dloni pojawia sie kula pulsujacego zoltego swiatla)",
  "W naboznym skupieniu wyszeptujesz pierwsze slowa swej modlitwy do Graama.",
  function() zlicz("skupienie") malujLinie(M.inne.skupienie) end)

-- ===========================================================================
-- Komenda "wl magia"
-- ===========================================================================

local W = wl.widok

wl.komenda{
  komenda = "wl magia", regex = "^wl magia$", sample = "wl magia",
  grupa = "magia", opis = "drabina sily lancy i licznik, co ile razy padlo",
  code = function()
    local razem = 0
    for _, v in pairs(M.licznik) do razem = razem + v end
    W.naglowek("MAGIA", razem .. " pokolorowanych linii")
    W.pusta()
    -- Wszystko wewnatrz zwoju: W.linia z dlugoscia widoczna liczona ze
    -- skladnikow (w tresci sa znaczniki koloru, takze <r,g,b>).
    local szary, akcent = W.k("drugoplan"), W.k("akcent")
    local function sekcja(tytul, dopisek)
      local t = W.rozstrzel(tytul)
      W.linia(akcent .. t .. "<reset>" .. (dopisek and ("   " .. szary .. dopisek .. "<reset>") or ""),
              W.dlugosc(t) + (dopisek and (3 + W.dlugosc(dopisek)) or 0))
    end
    sekcja("OFENSYWA", "(im mocniej, tym czerwieniej)")
    for _, s in ipairs(M.stopnie) do
      local ile = M.licznik["stopien" .. s.stopien] or 0
      local lewa = string.format("%d. %s", s.stopien, s.fraza)
      local prawa = string.format("%s%d x", s.zabojstwo and "ZABICIE   " or "          ", ile)
      W.linia(string.format("  <%d,%d,%d>%s<reset> %s%s<reset>",
                s.rgb[1], s.rgb[2], s.rgb[3], W.pole(lewa, 36), szary, prawa),
              2 + 36 + 1 + W.dlugosc(prawa))
    end
    W.pusta()
    sekcja("LECZENIE", "(blekit = ty, turkus = Gorzom)")
    local ja = string.format("%d x", M.licznik["leczenie-ja"] or 0)
    local on = string.format("%d x", M.licznik["leczenie-gorzom"] or 0)
    W.linia("  <205,245,255>" .. W.pole("siebie", 36) .. "<reset> " .. szary .. ja .. "<reset>", 2 + 36 + 1 + #ja)
    W.linia("  <80,200,200>" .. W.pole("Gorzoma", 36) .. "<reset> " .. szary .. on .. "<reset>", 2 + 36 + 1 + #on)
    W.pusta()
    sekcja("RESZTA")
    for _, x in ipairs({ { "wystrzal", "wystrzal lancy" }, { "lot", "lanca leci" },
                         { "unik", "mob uskoczyl" }, { "celZniknal", "cel zniknal" },
                         { "skupienie", "przygotowanie (przygaszone)" },
                         { "nieznany", "stopien spoza drabiny" } }) do
      local n = string.format("%d x", M.licznik[x[1]] or 0)
      W.linia("  " .. szary .. W.pole(x[2], 36) .. " " .. n .. "<reset>", 2 + 36 + 1 + #n)
    end
    W.stopka()
  end,
}

end
