-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/kosztownosci",
  name = "kosztownosci",
  active = true,
  patterns = {
    { "substring", "Zabiles" },
    { "substring", "zabil" },
  },
  command    = "wez kosztownosci z ciala",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/kosztownosci",
  name = "kosztownosci",
  active = true,
  patterns = {
    { "regex",    "Zabiles" },
    { "regex",    "Brumb zabil" },
    { "substring", "Sarcroar zabil" },
    { "substring", "Zolgir zabil" },
    { "substring", "Grombok zabil" },
    { "substring", "Bryzgnik zabil" },
    { "substring", "Xyndra zabila" },
    { "substring", "najemnik zabil" },
    { "regex",    "najemnik zabil" },
    { "substring", "Gimlorn zabil" },
    { "substring", "Elgir zabil" },
    { "substring", "Gromgar zabil" },
    { "substring", "Zarem zabil" },
    { "substring", "Gorzom zabil" },
  },
  command    = "wez kosztownosci z ciala;wloz monety do plecaka;wloz symbole do plecaka;wez kosztownosci;/zsk",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/kosztownosci2",
  name = "kosztownosci2",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "Zabiles" },
    { "regex",    "Brumb zabil" },
    { "substring", "Sarcroar zabil" },
    { "substring", "Zolgir zabil" },
    { "substring", "Grombok zabil" },
    { "substring", "Bryzgnik zabil" },
    { "substring", "Xyndra zabila" },
  },
  command    = "wez kosztownosci z ciala;wloz monety do plecaka;wloz symbole do plecaka;wez kosztownosci;",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/wesparcie",
  name = "wesparcie",
  active = true,
  patterns = {
    { "substring", "Nemeyeth atakuje" },
    { "substring", "Ghaashnaak atakuje" },
  },
  command    = "we",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/pogrzebki",
  name = "pogrzebki",
  active = true,
  patterns = {
    { "regex",    "Z namaszczeniem zaczynasz pradawny rytual pogrzebowy" },
  },
  code = function()
rytual_trigger()
odswiezLicznikRytualow()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/modlitwa gotowa",
  name = "modlitwa gotowa",
  active = true,
  patterns = {
    { "regex",    "Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie lekkich ran" },
  },
  code = function()
selectString("Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie lekkich ran", 1)
setFgColor(204, 102, 255)  -- jasny fiolet
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/sfera czar",
  name = "sfera czar",
  active = true,
  patterns = {
    { "regex",    "Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie lekkich ran" },
  },
  code = function()
selectString("Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie lekkich ran", 1)
setFgColor(204, 102, 255)  -- jasny fiolet
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/niewielkie rana",
  name = "niewielkie rana",
  active = true,
  patterns = {
    { "regex",    "niewielka rane" },
  },
  code = function()
selectCurrentLine()
replace("[1] " .. line)
setFgColor(144, 238, 144)
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/unik",
  name = "unik",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "unika trafienia" },
  },
  code = function()
selectCurrentLine()
replace("[UNIK] " .. line)
setFgColor(144, 238, 144)
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/zauwazalna rana",
  name = "zauwazalna rana",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "substring", "zauwazalna rane" },
  },
  code = function()
selectCurrentLine()
replace("[2] " .. line)
setFgColor(144, 238, 144)
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/spora rane",
  name = "spora rane",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "spora rane" },
  },
  code = function()
selectCurrentLine()
replace("[3] " .. line)
setFgColor(144, 238, 144)
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/masakra / śmierć",
  name = "masakra / śmierć",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "straszliwie zmasakrowane cialo" },
  },
  code = function()
selectCurrentLine()
replace("[4 FINISZ] " .. line)
setFgColor(144, 238, 144)
resetFormat()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/spece",
  name = "spece",
  active = true,
  patterns = {
    { "substring", "Wirujac w zgrabnym piruecie" },
    { "substring", "Wykorzystujac" },
  },
  code = function()
local txt = line

-- wykrycie Zikadka
local isZikadek =
    string.find(txt, "Zikadek")
 or string.find(txt, "Zikadeka")
 or string.find(txt, "Zikadekowi")
 or string.find(txt, "Zikadekiem")
 or string.find(txt, "Ziakadeku")

-- ikona
local prefix = "†"
local r,g,b

if string.find(txt, "unika trafienia") then
    prefix = "⟲"
elseif string.find(txt, "niewielka rane") then
    prefix = "†"
elseif string.find(txt, "zauwazalna rane") then
    prefix = "⚔"
elseif string.find(txt, "spora rane") then
    prefix = "✹"
elseif string.find(txt, "straszliwie zmasakrowane cialo")
    or string.find(txt, "pada na ziemie") then
    prefix = "☠"
end

-- kolory
if isZikadek then
    r,g,b = 139,69,19       -- brąz
else
    if prefix == "⟲" then
        r,g,b = 180,180,180
    elseif prefix == "†" then
        r,g,b = 144,238,144
    elseif prefix == "⚔" then
        r,g,b = 0,200,0
    elseif prefix == "✹" then
        r,g,b = 180,220,0
    elseif prefix == "☠" then
        r,g,b = 255,215,0
    end
end

-- PODMIANA (KLUCZOWE)
selectCurrentLine()
replace(prefix .. " " .. txt)
setFgColor(r,g,b)
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/swietlista lanca",
  name = "swietlista lanca",
  active = true,
  patterns = {
    { "substring", "lanca" },
    { "substring", "stan naboznego skupienia" },
    { "substring", "kula pulsujacego" },
    { "substring", "Otwierasz dlonie" },
    { "substring", "Wyciagasz reke nad zranionym miejscem" },
    { "substring", "Czujesz, ze mozesz ponownie oddac sie" },
    { "substring", "W naboznym skupieniu wyszeptujesz" },
  },
  code = function()

-- ===========================
-- Kompleksowy trigger (ASCII-safe)
-- Magia ofensywna + leczenie najemnika (dwuliniowe)
-- ===========================

-- Flagi stanu między liniami
mercHealActive = mercHealActive or false
lanceCastActive = lanceCastActive or false

local orig = line             -- oryginalna linia do wyświetlenia
local s = string.lower(line)  -- pracujemy na małych literach dla łatwiejszych dopasowań

-- Domyślne formatowanie
local prefix = "."
local r,g,b = 255,180,255
local matched = false

-- Proste dopasowania (plain = true)
local function has(p) return s:find(p, 1, true) ~= nil end

-- Najemnik (odmiany)
local isMerc =
  has("najemnik") or has("najemnika") or has("najemnikowi") or
  has("najemnikiem") or has("najemniku") or has("najemnicy")

-- Leczenie: wyniki (druga linia)
local healSuccess = has("zasklepia i leczy kilka ran") or has("zasklepia i leczy jedna z ran")
local healNoEffect = has("nie niosac zadnej poprawy") or has("rozprasza sie jednak szybko")

-- Unik (ofensywa)
local isDodge =
  has("unika") or has("uskakuje") or has("uchyla") or has("refleksem") or has("rozprasza sie")

-- Najmocniejsza lanca: start + pozytywne frazy wyniku
local lanceStart = has("spleciona ze swiatla lanca")
local lancePositive =
  has("trafic") or has("w korpus") or has("raniac") or
  has("palac magiczna energia") or has("magiczna energia") or
  has("zanurza sie w nim wyraznie")

-- ===========================
-- Sekwencja warunków
-- ===========================

-- COOLDOWN / odpoczynek / modlitwa
if has("czujesz, ze mozesz ponownie oddac sie")
or has("czujesz, ze graam zezwoli ci ponownie odwolac sie do modlitwy")
or has("czujesz sie wystarczajaco wypoczety") then
  prefix = "*"; r,g,b = 210,190,220; matched = true

-- LECZENIE: start (ogólne + „ręka nad zranione miejsce”)
elseif has("otwierasz dlonie i slowami zaklecia")
or has("wyciagasz reke nad zranione miejsce") then
  prefix = "+"; r,g,b = 255,235,170; matched = true
  if isMerc then mercHealActive = true end

-- LECZENIE: sukces (pojedyncza linia, nie dotyczy najemnika)
elseif healSuccess and not mercHealActive and not isMerc then
  prefix = "+"; r,g,b = 150,220,255; matched = true

-- LECZENIE: brak efektu (pojedyncza linia, nie dotyczy najemnika)
elseif healNoEffect and not mercHealActive and not isMerc then
  prefix = "x"; r,g,b = 180,180,200; matched = true

-- LECZENIE NAJEMNIKA: sukces (druga linia opisu)
elseif mercHealActive and healSuccess then
  prefix = "+"; r,g,b = 170,140,90; matched = true
  mercHealActive = false

-- LECZENIE NAJEMNIKA: brak efektu (druga linia opisu)
elseif mercHealActive and healNoEffect then
  prefix = "x"; r,g,b = 150,130,110; matched = true
  mercHealActive = false

-- INICJACJA MAGII (skrótowa)
elseif has("w naboznym skupieniu wyszeptujesz") then
  prefix = "^"; r,g,b = 255,220,240; matched = true

-- PRZYGOTOWANIE ŚWIETLISTEJ LANCI
elseif has("stan naboznego skupienia")
or has("kula pulsujacego")
or has("przeksztalca sie w gorejaca")
or has("delikatnym gestem rak posylasz") then
  prefix = "^"; r,g,b = 255,210,230; matched = true

-- NAJMOCNIEJSZA LANCA: jedna linia (start + pozytyw), bez uniku
elseif lanceStart and lancePositive and not isDodge then
  prefix = "#"; r,g,b = 255,100,180; matched = true
  lanceCastActive = false

-- NAJMOCNIEJSZA LANCA: start sekwencji (linia 1)
elseif lanceStart then
  prefix = "^"; r,g,b = 255,210,230; matched = true
  lanceCastActive = true

-- NAJMOCNIEJSZA LANCA: wynik — UNIK (linia 2)
elseif lanceCastActive and isDodge then
  prefix = "~"; r,g,b = 190,170,200; matched = true
  lanceCastActive = false

-- NAJMOCNIEJSZA LANCA: wynik — TRAF (linia 2)
elseif lanceCastActive and lancePositive then
  prefix = "#"; r,g,b = 255,100,180; matched = true
  lanceCastActive = false

-- UNIK (poza sekwencją lancy)
elseif isDodge then
  prefix = "~"; r,g,b = 190,170,200; matched = true

-- MOCNE TRAFIENIE (standard)
elseif has("potez") or has("straszliw") or has("rozryw") or has("eksplod") then
  prefix = "!"; r,g,b = 230,120,255; matched = true
end

-- ===========================
-- Podmiana linii + kolor
-- ===========================
if matched then
  selectCurrentLine()
  replace(prefix .. " " .. orig)
  setFgColor(r, g, b)
end
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/leczenie najma kolory",
  name = "leczenie najma kolory",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "substring", "Wyciagasz reke" },
  },
  -- !!! ORYGINAL MA BLAD SKLADNI LUA - zachowany 1:1, bez poprawek.
  -- Szczegoly w MIGRACJA-UWAGI.md. Runtime zglosi blad przy rejestracji.
  brokenCode = [[

-- Trigger: Leczenie najemnika (dwuliniowe, kolorowanie od początku linii)

-- Flaga stanu: czy poprzednia linia była startem leczenia najemnika
mercHealActive = mercHealActive or false

-- Oryginał linii i wersja do dopasowań (małe litery)
local orig = line
local s = string.lower(line)

-- Domyślne formatowanie
local matched = false
local prefix = "."
local r = 255
local g = 180
local b = 255

-- --- Dopasowania (plain = true) ---

-- Start leczenia (linia 1)
local has_start = false
if s:find("otwierasz dlonie i slowami zaklecia", 1, true) then
  has_start = true
elseif s:find("wyciagasz reke nad zranione miejsce", 1, true) then
  has_start = true
end

-- Czy dotyczy najemnika (odmiany)
local is_merc = false
if s:find("najemnik", 1, true) then
  is_merc = true
elseif s:find("najemnika", 1, true) then
  is_merc = true
elseif s:find("najemnikowi", 1, true) then
  is_merc = true
elseif s:find("najemnikiem", 1, true) then
  is_merc = true
elseif s:find("najemniku", 1, true) then
  is_merc = true
end

-- Wynik leczenia (linia 2)
local has_success = false
if s:find("zasklepia i leczy kilka ran", 1, true) then
  has_success = true
elseif s:find("zasklepia i leczy jedna z ran", 1, true) then
  has_success = true
end

local has_fail = false
if s:find("nie niosac zadnej poprawy", 1, true) then
  has_fail = true
elseif s:find("rozprasza sie jednak szybko", 1, true) then
  has_fail = true
end

-- --- Logika ---

-- Linia 1: start leczenia
if has_start then
  prefix = "+"
  r = 255
  g = 235
  b = 170
  matched = true

  -- Jeśli w tej samej linii jest 'najemnik' (odmiany), zaznacz że czekamy na wynik
  if is_merc then
    mercHealActive = true
  end

-- Linia 2: wynik leczenia NAJEMNIKA (sukces)
elseif mercHealActive and has_success then
  prefix = "+"
  r = 170
  g = 140
  b = 90
  matched = true
  mercHealActive = false

-- Linia 2: wynik leczenia NAJEMNIKA (brak efektu)
elseif mercHealActive and has_fail then
  prefix = "x"
  r = 150
  g = 130
  b = 110
  matched = true
  mercHealActive = false
end

-- --- Rysowanie (od początku linii) ---
if matched then
  selectCurrentLine()
  replace(prefix .. " " .. orig)
  setFgColor(r,  setFgColor(r, g, b)
  resetFormat()  -- nie przenoś koloru na kolejne linie
]],
}

wl.trigger{
  path = "/2026-02-21#20-32-00/spodnie",
  name = "spodnie",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "substring", "Zabiles" },
    { "substring", "Lejar zabil" },
    { "substring", "Zolgir zabil" },
    { "substring", "Grombok zabil" },
    { "substring", "Bryzgnik zabil" },
    { "substring", "Xyndra zabila" },
  },
  command    = "wez spodnie z ciala;wez spodnie;wloz niezalozone spodnie do plecaka",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/lowca",
  name = "lowca",
  active = true,
  patterns = {
    { "substring", "Wycinasz" },
  },
  command    = "/low",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/ziola",
  name = "ziola",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "exact",    "Nie udalo ci sie znalezc niczego interesujacego." },
  },
  command    = "z",
  code = function() end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/wykonujesz inna czynnosc",
  name = "wykonujesz inna czynnosc",
  active = true,
  patterns = {
    { "regex",    "W tej chwili wykonujesz inna czynnosc" },
  },
  code = function()
-- jeśli już był pokazany, to zagłusz kolejne
if tempFeedbackShown then
  deleteLine()
  return
end

-- pierwsze wystąpienie
tempFeedbackShown = true

-- reset po chwili (np. 1.5 sekundy)
tempTimer(1.5, function()
  tempFeedbackShown = false
end)
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/w ciele nie ma",
  name = "w ciele nie ma",
  active = true,
  patterns = {
    { "regex",    "^>?\\s*W ciele.*nie ma niczego takiego\\.\\s*$" },
  },
  code = function()
-- pokaż tylko raz w krótkim oknie czasowym
if noSuchThingShown then
  deleteLine()
  return
end

noSuchThingShown = true

-- reset po chwili (dopasuj jak chcesz)
tempTimer(2.0, function()
  noSuchThingShown = false
end)
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/Znalazles",
  name = "Znalazles",
  active = true,
  patterns = {
    { "regex",    "^Znajdujesz (.+)\\.$" },
  },
  code = function()
send("ocen ziolo")
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/start oceny",
  name = "start oceny",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "^Starannie oceniasz (.+)\\.$" },
  },
  code = function()
Herb.captureStart(matches[2])
Herb.captureAdd(line)
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/koniec oceny",
  name = "koniec oceny",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "^(Nie )?[Ww]iesz jak rozpoznac, .* to ziolo\\.$" },
  },
  code = function()
Herb.captureAdd(line)
Herb.captureFinish()
  end,
}

wl.trigger{
  path = "/2026-02-21#20-32-00/zbieraj linie",
  name = "zbieraj linie",
  active = false,
  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)
  patterns = {
    { "regex",    "^.*$" },
  },
  code = function()
if Herb.capture.active then
  Herb.captureAdd(line)
end
  end,
}


end
