-- ---------------------------------------------------------------------------
-- modules/bron.lua - PEKNIETA BRON: odloz ja, wez zapasowy miecz z plecaka,
-- dobadz go.
--
-- PO CO
--   Zgloszenie 05.10.2026: "dodaj opcje ze jak gra wychwyci ze miecz peka, to
--   daje komende 'odloz miecz', 'wez miecz z plecaka', 'dobadz miecza'".
--   W logach 26.09-05.10.2026 pekla Twoja bron PIEC razy, a linia o tym ginie
--   w lawinie ciosow - za kazdym razem walczyles dalej bez niej:
--     30.09  espadon (oburecz)    261 linii ciosow PIESCIAMI i lokciami
--                                 ("Wyprowadzasz uderzenie dwiema piesciami",
--                                 "muskasz ... prawym lokciem") i 13 zabic,
--                                 zanim przyszlo "wez miecz z plecaka"
--     02.10  lodowate ostrze      60 zabic jedna bronia
--     04.10  dlugi lsniacy miecz  98 zabic jedna bronia - zauwazone dopiero
--                                 po "i" ("Trzymasz ... w lewej rece")
--     04.10  lodowate ostrze      zapasu w plecaku juz nie bylo
--   Alarm "pekniecie" (modules/alarmy.lua) tej linii nie lapal: zgadywal
--   forme "Twoj ... peka", a gra pisze sama nazwe broni.
--
-- CO MOWI GRA (doslownie z 68 logow)
--   Dlugi lsniacy miecz otoczony wyrazna czarna poswiata peka!!!         5x  Twoja
--   Czarna ciezka szabla dzierzona przez Gorzoma peka!!!                 3x  najemnika
--   Miecz dzierzony przez goblina peka!!!                                3x  moba
--   Tylko o cudzej broni gra mowi "dzierzon[ay] przez" - to jedyny znacznik.
--   Pekniety przedmiot zostaje przy Tobie z nowym slowem w nazwie
--   ("dlugi lsniacy ZLAMANY miecz"); "dobadz" na nim konczy sie zdaniem
--   "... zlamane ostrze ... jest zlamane i nie nadaje sie juz do niczego."
--
-- CO WYSYLAMY - trzy komendy z prosby, z jedna zmiana w pierwszej:
--   odloz zlamane bronie  ZAMIAST "odloz miecz". "miecz" to w grze nazwa CALEJ
--       klasy broni: "wez miecz z plecaka" dalo "Bierzesz lodowate OSTRZE ..."
--       (log 2026-09-30#07-03-14), a "odloz miecz" odkladalo juz trzymany
--       miecz ("Gwaltowne spazmy ... Odkladasz dlugi widmowy miecz
--       dwureczny", 14.09). Gdy peka ostrze (3 z 5 razy), a w drugiej rece
--       jest miecz, "odloz miecz" polozyloby na ziemi CALY miecz. "odloz
--       zlamane bronie" to Twoja wlasna komenda z 30.09 ("Odkladasz azurowe
--       smolistoczarne zlamane ostrze ...") - bierze tylko zlamane.
--   wez miecz z plecaka   pierwsza bron z klasy "miecz" w plecaku
--   dobadz miecza         wziety przedmiot gra stawia NA POCZATKU ekwipunku,
--       wiec "dobadz miecza" dobywa wlasnie jego - 30.09: "Bierzesz lodowate
--       ostrze ..." i zaraz "Dobywasz lewa reka lodowatego ostrza ...".
--
-- Odpowiedzi gry modul tylko CZYTA (zadnych ponowien) i mowi jednym wierszem,
-- jak poszlo - przede wszystkim glosno, gdy w plecaku nie bylo zapasu.
-- Tarcza ani nic poza bronia wymiany nie uruchamia.
--
-- W grze:  bron           karta: wl/wyl, komendy, co peklo w tej sesji
--          bron wl|wyl    wlacza / wylacza wymiane (domyslnie wl)
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/bron.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/bron.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.widok, "modules/bron.lua wymaga wl.widok (modules/wiedza/widok.lua)")

local B = {}
wl.bron = B

local txt, W = wl.txt, wl.widok
local T = W.tablica

-- ===========================================================================
-- Stale
-- ===========================================================================

-- W tej kolejnosci idzie do gry (naglowek: dlaczego nie "odloz miecz").
B.KOMENDY = { "odloz zlamane bronie", "wez miecz z plecaka", "dobadz miecza" }
-- Tyle czekamy na odpowiedz na "dobadz miecza"; potem podsumowanie z tym, co
-- przyszlo. Gra odpowiada w ulamku sekundy - zapas na lag i lawine walki.
B.CZEKAJ_S = 5
-- Peka, ale to nie bron: tego nie wymieniamy (tylko alarm). Tarcze gra opisuje
-- tak samo ("... tarcza ...") - w logach jeszcze nie pekla, ale moze.
-- Oskard i kilof to narzedzia gornika (modules/gornik.lua, 07.10.2026):
-- pekniety w kopalni nie ma byc zastapiony mieczem z plecaka.
B.NIE_BRON = { "tarcz", "pawez", "puklerz", "oskard", "kilof" }

-- ===========================================================================
-- Ustawienia (trwale)
-- ===========================================================================

local ustawienia = wl.baza.otworz{
  nazwa = "wlbron", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
B.ustawienia = ustawienia

local function ust(klucz, domyslna)
  local w = ustawienia:jeden{ klucz = klucz }
  if w and w.wartosc ~= "" then return w.wartosc end
  return domyslna
end

B.ust = { auto = ust("auto", "1") == "1" }

function B.ustawAuto(tak)
  B.ust.auto = tak and true or false
  ustawienia:zapisz{ klucz = "auto", wartosc = B.ust.auto and "1" or "0" }
end

-- ===========================================================================
-- Stan, wypisy, timer
-- ===========================================================================

B.licznik = { pekniec = 0, moich = 0, cudzych = 0, wymian = 0, bezZapasu = 0, niedobytych = 0 }
B.ostatnie = {}        -- { kiedy, nazwa, wynik } - najwyzej 10, najnowsze na koncu
-- Trwajaca wymiana: { od, nazwa, odlozone, wziete, dobyte, reka, juz, nieDobyl, kolejne }
B.wymiana = nil

function B.teraz() return os.time() end     -- podmieniane w testach

local function prefiks() return "\n" .. W.kb("ozdoba") .. "(bron)<reset> " end
local function info(t) cecho(prefiks() .. t .. "\n") end
local function dobrze(t) cecho(prefiks() .. W.kb("dobrze") .. t .. "<reset>\n") end
local function uwaga(t) cecho(prefiks() .. W.kb("uwaga") .. t .. "<reset>\n") end
local function alarm(t) cecho("\n" .. W.kb("zle") .. "(!) " .. t .. "<reset>\n") end

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda, false)
  return true
end
B.wyslij = wyslij     -- podmieniane w testach

-- Jeden timer (czekanie na odpowiedz); stary nigdy nie odpala.
local timerId = nil
local function skasujTimer()
  if timerId then
    local k = rawget(_G, "killTimer")
    if type(k) == "function" then pcall(k, tostring(timerId)) end
    timerId = nil
  end
end
local function zaplanuj(sekundy, fn)
  skasujTimer()
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return end
  local id
  id = t(sekundy, function()
    if timerId ~= id then return end
    timerId = nil
    fn()
  end)
  timerId = id
  wl.remember("timers", id)
end

local function zapamietaj(nazwa, wynik)
  local o = B.ostatnie
  o[#o + 1] = { kiedy = os.date("%d.%m %H:%M"), nazwa = nazwa, wynik = wynik }
  while #o > 10 do table.remove(o, 1) end
end

-- ===========================================================================
-- Rozbior linii "... peka!!!"
-- ===========================================================================

-- -> { nazwa, moja, czyja } albo nil. "czyja" tylko przy cudzej broni.
function B.rozbierz(linia)
  local t = txt.clean(linia or ""):gsub("^[>%s]+", "")
  local nazwa = t:match("^(.+) peka!+$")
  if not nazwa then return nil end
  local przed, czyja = nazwa:match("^(.-) dzierzon[aeoy] przez (.+)$")
  if przed then return { nazwa = przed, czyja = czyja, moja = false } end
  return { nazwa = nazwa, moja = true }
end

-- Czy to bron (a nie tarcza)? Patrzymy na nazwe bez ogona o poswiacie.
function B.czyBron(nazwa)
  local n = txt.norm(nazwa):gsub(" otoczon%a* .*$", "")
  for slowo in n:gmatch("%S+") do
    for _, r in ipairs(B.NIE_BRON) do
      if slowo:sub(1, #r) == r then return false end
    end
  end
  return true
end

-- Dla modules/alarmy.lua: czy te linie obsluguje ten modul (wtedy alarm nie
-- dokleja swojego "sprawdz, czym teraz walczysz" - wymiana juz idzie).
function B.przejmie(linia)
  if not B.ust.auto then return false end
  local r = B.rozbierz(linia)
  return r ~= nil and r.moja and B.czyBron(r.nazwa)
end

-- ===========================================================================
-- Wymiana
-- ===========================================================================

-- Trigger "bron-peka": jakakolwiek linia "X peka!!!".
function B.pekla(linia)
  local r = B.rozbierz(linia)
  if not r then return false end
  B.licznik.pekniec = B.licznik.pekniec + 1
  if not r.moja then
    B.licznik.cudzych = B.licznik.cudzych + 1
    zapamietaj(r.nazwa .. " (" .. r.czyja .. ")", "cudza - nic nie robie")
    return false
  end
  B.licznik.moich = B.licznik.moich + 1
  if not B.czyBron(r.nazwa) then
    zapamietaj(r.nazwa, "to nie bron - nie wymieniam")
    return false
  end
  if not B.ust.auto then
    -- Glos zostawiamy alarmowi "pekniecie" (B.przejmie = false): bez wymiany
    -- jego "sprawdz, czym teraz walczysz" jest dokladnie na miejscu.
    zapamietaj(r.nazwa, "wymiana wylaczona (bron wl)")
    return false
  end
  -- Druga bron pekla, zanim gra odpowiedziala na pierwsza wymiane: zapisujemy
  -- i robimy druga runde po podsumowaniu pierwszej.
  if B.wymiana then
    B.wymiana.kolejne = B.wymiana.kolejne + 1
    return true
  end
  return B.wymien(r.nazwa)
end

function B.wymien(nazwa)
  B.wymiana = { od = B.teraz(), nazwa = nazwa, kolejne = 0 }
  info("pekl " .. nazwa .. " - wymieniam:  " .. table.concat(B.KOMENDY, ";  "))
  for _, k in ipairs(B.KOMENDY) do wyslij(k) end
  zaplanuj(B.CZEKAJ_S, B.podsumuj)
  return true
end

-- --- odpowiedzi gry (triggery tylko czytaja; poza wymiana nic nie robia) ---

-- "Odkladasz dlugi lsniacy zlamany miecz otoczony wyrazna czarna poswiata."
function B.odlozone(nazwa)
  local w = B.wymiana
  if not w or not txt.norm(nazwa):find("zlaman", 1, true) then return false end
  w.odlozone = txt.clean(nazwa)
  return true
end

-- "Bierzesz dlugi lsniacy miecz otoczony wyrazna czarna poswiata z otwartego
-- skorzanego mocnego plecaka." Sloik albo monety z plecaka to nie nasza sprawa.
function B.wziete(nazwa)
  local w = B.wymiana
  if not w or w.wziete then return false end
  local n = txt.norm(nazwa)
  if n:find("sloik", 1, true) or n:find("monet", 1, true) then return false end
  w.wziete = txt.clean(nazwa)
  return true
end

-- Kazda linia z "dobywasz": zwykle "Dobywasz prawa reka X.", ale bron
-- magiczna mowi po swojemu ("Kiedy dobywasz zielonkawego starozytnego
-- miecza ... widzisz jak jezyk weza ...", "... gdy go dobywasz."). Po
-- rozkazie najemnikowi "Dobywasz swej szabli." to JEGO szabla (bramka).
-- Linie w oknie rozkazu najemnikowi ("Rozkazujesz Gorzomowi: dobadz szabli.")
-- sa JEGO odpowiedziami, choc gra pisze je w drugiej osobie (modules/najemnik.lua).
local function najemnika()
  local N = rawget(wl, "najemnik")
  return N ~= nil and type(N.teraz) == "function" and N.teraz() == true
end

function B.dobyte(linia)
  local w = B.wymiana
  if not w or w.dobyte or najemnika() then return false end
  local t = txt.clean(linia or ""):gsub("^[>%s]+", "")
  local reka, nazwa = t:match("^Dobywasz (%a+) reka (.+)%.$")
  -- Nazwa z "Bierzesz" (biernik = mianownik dla miecza i ostrza) czyta sie
  -- lepiej niz dopelniacz z "Dobywasz ... dlugiego lsniacego miecza".
  w.dobyte = w.wziete or nazwa or "?"
  w.reka = reka
  return B.podsumuj()
end

-- "Juz dzierzysz X." - "dobadz miecza" trafilo w miecz, ktory juz trzymasz.
function B.juzDzierze(nazwa)
  local w = B.wymiana
  if not w or w.dobyte or najemnika() then return false end
  w.juz = txt.clean(nazwa)
  return B.podsumuj()
end

-- "Dobadz czego?" / "Nie masz wolnej reki, w ktora moglbys dobyc X."
function B.nieDobyl(powod)
  local w = B.wymiana
  if not w or w.dobyte or najemnika() then return false end
  w.nieDobyl = powod
  return B.podsumuj()
end

-- Jeden wiersz o tym, jak poszlo. Wolane po odpowiedzi na "dobadz miecza"
-- albo po B.CZEKAJ_S, jesli jej nie bylo.
function B.podsumuj()
  local w = B.wymiana
  if not w then return false end
  B.wymiana = nil
  skasujTimer()
  -- Zlamany zostal przy Tobie ("Odloz co?" albo cisza) - gra go nie dobedzie,
  -- ale warto wiedziec, ze nosisz zlom.
  local ogon = w.odlozone and "" or "; zlamany nie odlozony (odloz zlamane bronie)"
  local wynik
  if w.dobyte then
    B.licznik.wymian = B.licznik.wymian + 1
    local reka = ({ prawa = "w prawej rece", lewa = "w lewej rece" })[w.reka or ""] or "w rece"
    wynik = reka .. ": " .. w.dobyte .. ogon
    dobrze("wymieniony: pekl " .. w.nazwa .. " -> " .. wynik)
  elseif not w.wziete then
    B.licznik.bezZapasu = B.licznik.bezZapasu + 1
    wynik = "BRAK zapasowego miecza w plecaku" .. ogon
    alarm("pekl " .. w.nazwa .. ", a w plecaku nie ma zapasowego miecza - walczysz tym, co zostalo w rekach" .. ogon)
  else
    B.licznik.niedobytych = B.licznik.niedobytych + 1
    local czemu = w.nieDobyl or (w.juz and ("gra: juz dzierzysz " .. w.juz)) or "gra nic nie odpowiedziala"
    wynik = "wziety " .. w.wziete .. ", ale nie dobyty (" .. czemu .. ")" .. ogon
    uwaga(wynik .. " - wpisz /dob")
  end
  zapamietaj(w.nazwa, wynik)
  if w.kolejne > 0 then
    B.wymien("druga bron")
    B.wymiana.kolejne = w.kolejne - 1
  end
  return true
end

-- ===========================================================================
-- Triggery
-- ===========================================================================

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- WYSYLA komendy - nie jest obserwatorem.
trigger{
  path = "/nowe/bron/peka", name = "bron-peka", active = true,
  patterns = { { "regex", "^[> ]*(.+) peka!+$" } },
  sample = "Dlugi lsniacy miecz otoczony wyrazna czarna poswiata peka!!!",
  code = function() B.pekla(rawget(_G, "line")) end,
}
-- Ponizsze tylko CZYTAJA odpowiedzi do podsumowania (i nic, gdy nie ma wymiany).
trigger{
  path = "/nowe/bron/odkladasz", name = "bron-odkladasz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Odkladasz (.+)\\.$" } },
  sample = "Odkladasz dlugi lsniacy zlamany miecz otoczony wyrazna czarna poswiata.",
  code = function() B.odlozone(matches[2]) end,
}
trigger{
  path = "/nowe/bron/bierzesz", name = "bron-bierzesz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Bierzesz (.+) z otwartego (.+ plecaka)\\.$" } },
  sample = "Bierzesz dlugi lsniacy miecz otoczony wyrazna czarna poswiata z otwartego skorzanego mocnego plecaka.",
  code = function() B.wziete(matches[2]) end,
}
trigger{
  path = "/nowe/bron/dobywasz", name = "bron-dobywasz", active = true, obserwator = true,
  -- "dobywasz" jako slowo (nie "wydobywasz"): na poczatku linii albo po spacji.
  patterns = { { "regex", "^[> ]*(?:[Dd]obywasz[ .,]|.* [Dd]obywasz[ .,])" } },
  sample = "Dobywasz prawa reka dlugiego lsniacego miecza otoczonego wyrazna czarna poswiata.",
  code = function() B.dobyte(rawget(_G, "line")) end,
}
trigger{
  path = "/nowe/bron/juz-dzierzysz", name = "bron-juz-dzierzysz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Juz dzierzysz (.+)\\.$" } },
  sample = "Juz dzierzysz lodowate blyszczace ostrze otoczone wyrazna niebieska poswiata.",
  code = function() B.juzDzierze(matches[2]) end,
}
trigger{
  path = "/nowe/bron/nie-dobyl", name = "bron-nie-dobyl", active = true, obserwator = true,
  -- "\\?" w zrodle: pojedynczy "\?" Lua 5.1 po cichu zjada (CLAUDE.md, 29.09).
  patterns = { { "regex", "^[> ]*(?:Dobadz czego\\?|Nie masz wolnej reki, w ktora moglbys dobyc .+\\.)$" } },
  sample = "Nie masz wolnej reki, w ktora moglbys dobyc zielonkawego starozytnego miecza otoczonego nikla brazowa poswiata.",
  code = function() B.nieDobyl((txt.clean(rawget(_G, "line") or ""):gsub("^[>%s]+", ""))) end,
}

-- ===========================================================================
-- Karta i komendy
-- ===========================================================================

function B.pokaz()
  local k = W.kb
  T.naglowek("BRON", B.ust.auto and "wymiana WL" or "wymiana WYL")
  T.pusta()
  T.wiersz("gdy peknie", B.ust.auto and "odkladam ja, biore zapasowy miecz z plecaka i dobywam"
                                     or "tylko alarm - nic nie wysylam")
  T.wiersz("komendy", table.concat(B.KOMENDY, ";  "))
  T.wiersz("ta sesja", "peklo " .. B.licznik.pekniec .. " (Twojej " .. B.licznik.moich
                       .. ", cudzej " .. B.licznik.cudzych .. "); wymienione " .. B.licznik.wymian
                       .. ", bez zapasu " .. B.licznik.bezZapasu .. ", niedobyte " .. B.licznik.niedobytych)
  if #B.ostatnie > 0 then
    T.przegroda()
    for i = #B.ostatnie, 1, -1 do
      local o = B.ostatnie[i]
      T.wiersz(o.kiedy, o.nazwa .. " - " .. o.wynik)
    end
  end
  T.przegroda()
  T.akapit("Trzymaj w plecaku zapasowy miecz - bez niego wymiana tylko odklada "
           .. "zlamany. 'Miecz' to w grze cala klasa broni: lodowate ostrze i espadon "
           .. "tez sie licza.", 2)
  T.pusta()
  local pomoc = "bron wl|wyl - wlacza/wylacza wymiane"
  T.linia(k("komenda") .. pomoc .. "<reset>", #pomoc)
  T.stopka()
end

wl.komenda{
  komenda = "bron", regex = "^bron$", sample = "bron", grupa = "walka",
  opis = "pekla Ci bron: co wtedy robie (odloz zlamane, wez miecz z plecaka, dobadz), co peklo w tej sesji",
  podkomendy = {
    { "bron wl|wyl", "wymiana peknietej broni na zapasowy miecz z plecaka: wlacz / wylacz (domyslnie wl)" },
  },
  code = function() B.pokaz() end,
}
wl.komenda{
  komenda = "bron wl|wyl", regex = "^bron (wl|wyl)$", sample = "bron wyl", grupa = "walka", ukryta = true,
  opis = "drugi alias tej samej komendy (podkomenda w spisie pod 'bron')",
  code = function()
    B.ustawAuto(matches[2] == "wl")
    info("wymiana peknietej broni: " .. (B.ust.auto and "WL - " .. table.concat(B.KOMENDY, ";  ")
                                                    or "WYL - tylko alarm"))
  end,
}

end
