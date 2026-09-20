-- ---------------------------------------------------------------------------
-- modules/core.lua - rdzen zestawu.
--
-- Odpowiada za:
--   * centralny rejestr ID (wl.ids) i sprzatanie przy przeladowaniu
--   * wierne mapowanie definicji z Mudleta na temp*-API (patrz README)
--   * alias przeladowania
--   * wykrywanie kolizji nowych modulow ze starym zestawem
--
-- Ten plik jest pisany recznie. Pliki w modules/legacy/<galaz>/ sa generowane
-- przez tools/migrate.py i nie nalezy ich edytowac.
-- ---------------------------------------------------------------------------

return function(wl)

-- ===========================================================================
-- 1. Rejestr ID + sprzatanie
-- ===========================================================================

-- wl.ids zyje w _G.wl, wiec przezywa przeladowanie pliku init.lua.
-- Kazdy temp* zwraca ID; trzymamy je wszystkie, zeby przy nastepnym
-- zaladowaniu zabic dokladnie to, co sami stworzylismy - i nic wiecej.
--
-- UWAGA - killTrigger/killAlias/killKey ubijaja PO NAZWIE, nie po ID
-- (Mudlet 4.19.1, TriggerUnit::killTrigger(const QString& name) szuka
-- w mLookupTable po nazwie). Dziala to z ID tylko dlatego, ze tempRegexTrigger
-- i spolka nadaja obiektowi nazwe rowna numerowi ID
-- (TLuaInterpreter.cpp: pT->setName(QString::number(id))).
-- tempComplexRegexTrigger nazywa obiekt swoim PIERWSZYM ARGUMENTEM - dla
-- niego trzeba zapamietac te nazwe (string), nie ID. Dlatego rejestr
-- przyjmuje liczby (zwykle temp*) albo niepuste stringi (nazwy zlozonych).

function wl.remember(kind, id)
  if (type(id) == "number" and id > 0) or (type(id) == "string" and id ~= "") then
    wl.ids[kind] = wl.ids[kind] or {}
    table.insert(wl.ids[kind], id)
    return id
  end
  wl.warn(string.format("nie udalo sie utworzyc %s (zwrocono %s)", kind, tostring(id)))
  return nil
end

-- Wylacza i kasuje trigger PO NAZWIE. Dwa kroki, bo (TriggerUnit.cpp 4.19.1):
--   * disableTrigger(nazwa) wylacza WSZYSTKIE obiekty o tej nazwie od razu;
--   * killTrigger(nazwa) tylko oznacza JEDEN (najnowszy) do skasowania -
--     kasuje go doCleanup() po zakonczeniu biezacego przebiegu, a kolejne
--     wywolanie w tej samej chwili trafia w ten sam obiekt.
-- Sam killTrigger zostawialby wiec zywe duplikaty nazwy do nastepnej linii
-- z gry. Zwraca true, gdy cokolwiek zostalo oznaczone do skasowania.
function wl.uciszIZabij(nazwa)
  nazwa = tostring(nazwa)
  local dis = rawget(_G, "disableTrigger")
  if type(dis) == "function" then pcall(dis, nazwa) end
  local ok, zabity = pcall(killTrigger, nazwa)
  return ok and zabity == true
end

-- Sprzata obiekty zlozone ze STAREGO nazewnictwa ("wl#<k>:<sciezka>", bez
-- numeru wzorca) z tego i wszystkich poprzednich zaladowan w tej sesji
-- Mudleta. Patrz komentarz w wl.trigger.
function wl.uciszNazwane(sciezka)
  local ile = 0
  for k = 1, wl.loadId do
    if wl.uciszIZabij(string.format("wl#%d:%s", k, sciezka)) then ile = ile + 1 end
  end
  return ile
end

function wl.cleanup()
  local killed = { triggers = 0, aliases = 0, keys = 0, handlers = 0, timers = 0 }
  for _, id in ipairs(wl.ids.triggers or {}) do
    -- id to liczba (zwykly temp*) albo nazwa (trigger zlozony) - killTrigger
    -- i tak szuka po nazwie, a zwykle temp* nazywaja sie numerem ID.
    if wl.uciszIZabij(id) then killed.triggers = killed.triggers + 1 end
  end
  for _, id in ipairs(wl.ids.aliases or {}) do
    if pcall(killAlias, tostring(id)) then killed.aliases = killed.aliases + 1 end
  end
  -- UWAGA: killKey przyjmuje NAZWE, a temp-keye Mudlet nazywa numerem swojego ID.
  for _, id in ipairs(wl.ids.keys or {}) do
    if pcall(killKey, tostring(id)) then killed.keys = killed.keys + 1 end
  end
  for _, id in ipairs(wl.ids.handlers or {}) do
    if pcall(killAnonymousEventHandler, id) then killed.handlers = killed.handlers + 1 end
  end
  -- killTimer, tak samo jak killTrigger i killKey, chce ID jako STRING
  -- ("ID is a string and not a number" - CoreMudlet.lua 4.19.1). Podane
  -- liczba nie ubija niczego i nie zglasza bledu.
  for _, id in ipairs(wl.ids.timers or {}) do
    if pcall(killTimer, tostring(id)) then killed.timers = killed.timers + 1 end
  end
  wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
  return killed
end

-- ===========================================================================
-- 2. Komunikaty
-- ===========================================================================

function wl.info(msg)
  cecho("\n<DeepSkyBlue>(wl)<reset>: " .. msg)
end

function wl.warn(msg)
  cecho("\n<DeepSkyBlue>(wl)<orange>: " .. msg .. "<reset>")
  wl.problems = wl.problems or {}
  table.insert(wl.problems, msg)
end

-- ===========================================================================
-- 3. Konwersja wzorcow
-- ===========================================================================

-- Wzorzec doslowny -> rownowazny PCRE. Escapujemy wylacznie ASCII spoza
-- [A-Za-z0-9_]; bajty UTF-8 zostaja nietkniete (Mudlet kompiluje wzorce
-- z PCRE_UTF8|PCRE_UCP, wiec backslash przed bajtem ciagu dalszego psulby je).
local function escapeLiteral(text)
  return (text:gsub("[^%w_]", function(c)
    if c:byte() < 128 then return "\\" .. c end
    return c
  end))
end

-- Mudlet trzyma typ wzorca osobno. tempComplexRegexTrigger obsluguje tylko
-- PCRE, wiec wzorce doslowne zamieniamy na rownowazne PCRE:
--   substring "abc"  -> abc            (dopasowanie w dowolnym miejscu linii)
--   begin     "abc"  -> ^abc           (PCRE bez MULTILINE = poczatek linii)
--   exact     "abc"  -> ^abc$          (Mudlet obcina konczace \n, $ tez)
-- Zestaw grup przechwytujacych sie nie zmienia: matches[1] jest identyczne
-- jak w oryginale (odpowiednio: wzorzec / wzorzec / cala linia).
local function toRegex(kind, pattern)
  if kind == "regex" then return pattern end
  if kind == "substring" then return escapeLiteral(pattern) end
  if kind == "begin" then return "^" .. escapeLiteral(pattern) end
  if kind == "exact" then return "^" .. escapeLiteral(pattern) .. "$" end
  error("nieobslugiwany typ wzorca: " .. tostring(kind))
end

-- ===========================================================================
-- 4. Emulacja lancucha trigger-rodzic -> trigger-dziecko
-- ===========================================================================
-- W Mudlecie trigger zagniezdzony jest sprawdzany TYLKO wtedy, gdy rodzic
-- dopasowal sie do TEJ SAMEJ linii (TTrigger::match: "if (conditionMet ...)
-- for (auto trigger : *mpMyChildrenList)"). Wzorce w obrebie jednego rodzica
-- lacza sie przez OR, kolejne poziomy zagniezdzenia przez AND.
-- temp*-triggery sa zawsze plaskie, wiec ten warunek sprawdzamy w kodzie.

local rexCache = {}

local function rexMatches(pattern, subject)
  local engine = rawget(_G, "rex_pcre") or rawget(_G, "rex")
  if not engine then return nil end          -- nil = nie umiem ocenic
  local re = rexCache[pattern]
  if re == nil then
    local ok, compiled = pcall(engine.new, pattern)
    re = ok and compiled or false
    rexCache[pattern] = re
  end
  if re == false then return nil end
  local ok, from = pcall(function() return re:find(subject) end)
  if not ok then return nil end
  return from ~= nil
end

-- Publiczny matcher: czy 'text' zostalby zlapany przez wzorzec danego typu
-- Mudleta. Uzywa go wykrywanie kolizji (sekcja 6) i warstwa blokow
-- (modules/wspolne/bloki.lua) - zeby ta sama logika nie byla przepisana
-- w trzech miejscach.
--
-- Zwraca true / false, albo NIL dla typu "regex", gdy nie ma rex_pcre -
-- czyli "nie umiem tego ocenic". Wolajacy ma to obsluzyc sam; ciche
-- zwrocenie false udawaloby wiedze, ktorej nie mamy.
function wl.pasuje(kind, pattern, text)
  text = text or ""
  if kind == "substring" then return string.find(text, pattern, 1, true) ~= nil end
  if kind == "begin" then return string.sub(text, 1, #pattern) == pattern end
  if kind == "exact" then return text == pattern end
  if kind == "regex" then return rexMatches(pattern, text) end
  return nil
end

local function ancestorMatches(anc, currentLine)
  for _, p in ipairs(anc.patterns) do
    local kind, pat = p[1], p[2]
    if kind == "substring" then
      if string.find(currentLine, pat, 1, true) then return true end
    elseif kind == "begin" then
      if string.sub(currentLine, 1, #pat) == pat then return true end
    elseif kind == "exact" then
      if currentLine == pat then return true end
    elseif kind == "regex" then
      local m = rexMatches(pat, currentLine)
      if m == nil then
        -- Brak rex_pcre: nie potrafimy odtworzyc warunku rodzica. Zachowujemy
        -- sie zachowawczo (nie odpalamy), bo falszywe odpalenie triggera
        -- lancuchowego jest grozniejsze niz jego brak.
        wl.warn("brak rex_pcre - trigger lancuchowy '" .. tostring(anc.name)
                .. "' nie zostanie odpalony")
        return false
      end
      if m then return true end
    end
  end
  return false
end

local function chainGuard(parents, fn)
  return function()
    local currentLine = line or ""
    for i = 1, #parents do
      if not ancestorMatches(parents[i], currentLine) then return end
    end
    return fn()
  end
end

-- ===========================================================================
-- 5. Rejestracja elementow
-- ===========================================================================

wl.stats = wl.stats or {}

local function skip(spec, why)
  wl.stats.skipped = (wl.stats.skipped or 0) + 1
  wl.stats.skipReasons = wl.stats.skipReasons or {}
  wl.stats.skipReasons[why] = (wl.stats.skipReasons[why] or 0) + 1
end

-- Pole "command" w triggerze/aliasie/keybindzie: Mudlet najpierw WYSYLA
-- komende (Host::send(cmd) - z rozwijaniem aliasow), a dopiero potem
-- uruchamia skrypt. expandAlias(cmd) to dokladnie to samo wywolanie.
local function withCommand(spec, fn)
  local cmd = spec.command
  if not cmd or cmd == "" then return fn end
  return function()
    expandAlias(cmd)
    return fn()
  end
end

-- Elementy, ktorych oryginal ma blad skladni Lua, generator zapisuje jako
-- brokenCode (tekst 1:1, bez poprawek). Probujemy je skompilowac tak, jak
-- robi to Mudlet - i tak samo glosno zglaszamy blad.
local function resolveCode(spec)
  if spec.brokenCode then
    local f, err = loadstring(spec.brokenCode, "@" .. tostring(spec.path))
    if not f then
      wl.warn("blad skladni w oryginalnym kodzie " .. tostring(spec.path)
              .. ": " .. tostring(err))
      return nil
    end
    return f
  end
  return spec.code
end

local function needsComplex(spec)
  return #spec.patterns > 1
      or spec.multiline or spec.matchAll or spec.filter
      or spec.highlight ~= nil or spec.sound ~= nil
      or (spec.fireLength or 0) ~= 0
      or (spec.lineDelta or 0) ~= 0
end

function wl.trigger(spec)
  if not spec.active then return skip(spec, "nieaktywne") end
  if #spec.patterns == 0 then return skip(spec, "brak wzorcow") end
  local code = resolveCode(spec)
  if not code then return skip(spec, "blad skladni w oryginale") end

  local fn = withCommand(spec, code)
  if spec.parents and #spec.parents > 0 then
    fn = chainGuard(spec.parents, fn)
  end

  if not needsComplex(spec) then
    -- Jeden wzorzec, zero opcji: uzywamy natywnej funkcji dla danego typu.
    -- To najwierniejsza i najszybsza sciezka (bez konwersji na PCRE).
    local kind, pat = spec.patterns[1][1], spec.patterns[1][2]
    local id
    if kind == "regex" then id = tempRegexTrigger(pat, fn)
    elseif kind == "substring" then id = tempTrigger(pat, fn)
    elseif kind == "begin" then id = tempBeginOfLineTrigger(pat, fn)
    elseif kind == "exact" then id = tempExactMatchTrigger(pat, fn)
    elseif kind == "prompt" then id = tempPromptTrigger(fn)
    else
      return wl.warn("nieobslugiwany typ wzorca '" .. tostring(kind)
                     .. "' w " .. spec.path)
    end
    wl.remember("triggers", id)
    wl.stats.triggers = (wl.stats.triggers or 0) + 1
    return id
  end

  -- Sciezka pelna: tempComplexRegexTrigger odwzorowuje wszystkie opcje
  -- (multiline, /g, podswietlanie, dzwiek, fireLength, lineDelta) tym samym
  -- kodem C++, ktory obsluguje oryginalne triggery.
  --
  -- KAZDY WZORZEC DOSTAJE WLASNY OBIEKT Z WLASNA, UNIKALNA NAZWA. Do 15.09.2026
  -- bylo inaczej - wszystkie wzorce szly pod jedna nazwa, bo Mudlet przy
  -- powtorzonej nazwie "dokleja" wzorzec - i to wlasnie robilo podwojny wpis
  -- "(zb)" po kazdym "Zabiles" od 12.09. Dwa fakty ze zrodel 4.19.1
  -- (TLuaInterpreterMudletObjects.cpp, TriggerUnit.cpp), oba sprawdzone:
  --   1. tempComplexRegexTrigger z istniejaca nazwa KOPIUJE wzorce starego
  --      obiektu, dokleja nowy i tworzy NOWY TTrigger. Stary zostaje zywy
  --      i dalej odpala na swoim wzorcu.
  --   2. killTrigger(x) szuka po NAZWIE. Obiekt zlozony nazywa sie jak arg 1
  --      ("wl#1:/nowe/zabicie"), wiec killTrigger(tostring(id)) nie znajduje
  --      NICZEGO i po cichu zwraca false. Stary obiekt nie ginal nigdy -
  --      ani tutaj, ani w wl.cleanup przy przeladowaniu.
  -- Rozwiazanie: nazwa "wl#<zaladowanie>:<sciezka>#<nr wzorca>", zero
  -- akumulacji, a do rejestru idzie NAZWA, bo tego chce killTrigger.
  --
  -- Mudlet odpala trigger wielowzorcowy RAZ na linie, nawet gdy pasuje kilka
  -- wzorcow. Osobne obiekty odpalilyby kod tyle razy, ile wzorcow trafi -
  -- dlatego kod jest owiniety w bramke po numerze linii (getLineNumber())
  -- I TRESCI linii (globalne "line"). Sam numer nie wystarcza: gdy trigger
  -- (albo ktokolwiek inny) skasuje linie przez deleteLine(), NASTEPNA linia
  -- gry dostaje ten sam numer - TBuffer::translateToPlainText (4.19.1) wola
  -- runTriggers(lineBuffer.size()-1), a po skasowaniu bufor ma o jedna linie
  -- mniej. Bramka po samym numerze pomijala wtedy druga linie z rzedu:
  -- plecak.lua kasowal "Dodatkowo w srodku widzisz mikstury: ..." i zaraz
  -- po niej "Oprocz tego wewnatrz zauwazasz pojemniki: ..." przelatywala
  -- obok rysunku (skrzynia w posiadlosci, logi 18-20.09.2026). Dwie
  -- IDENTYCZNE linie pod rzad, z ktorych pierwsza zostala skasowana, nadal
  -- zlaly by sie w jedna - gra tak nie pisze, a to jedyna luka.
  -- Poza Mudletem getLineNumber nie istnieje i bramka przepuszcza wszystko.
  local hlFg, hlBg = 0, 0
  if spec.highlight then
    hlFg = spec.highlight.fg
    hlBg = spec.highlight.bg
    -- Mudlet wlacza podswietlanie tylko gdy OBA argumenty sa stringami.
    if not hlFg or hlFg == "" or not hlBg or hlBg == "" then
      wl.warn("niepelne kolory podswietlenia w " .. spec.path .. " - pomijam podswietlanie")
      hlFg, hlBg = 0, 0
    end
  end

  -- Sprzatanie po wersjach sprzed tej poprawki: obiekty nazwane bez "#<nr>"
  -- z tego i poprzednich zaladowan tej sesji Mudleta (po restarcie Mudleta
  -- nie ma czego sprzatac). Kolejnosc jest istotna i wynika ze zrodel:
  --
  -- UWAGA - to siega tylko obiektow, ktore WCIAZ sa w tablicy nazw. Zmierzone
  -- 15.09 na siedmiu przeladowaniach: dwa stare obiekty (po jednym z zaladowan
  -- #1 i #2) przezyly WSZYSTKO. Powod (TriggerUnit::removeTriggerRootNode):
  -- dla triggera tymczasowego Mudlet robi mLookupTable.remove(nazwa) - usuwa
  -- WSZYSTKIE wpisy o tej nazwie. Gdy zginal nowszy z dwu obiektow o wspolnej
  -- nazwie, wpis starszego tez znikl; starszy dalej siedzi w liscie triggerow
  -- i odpala, ale nie ma juz nazwy, pod ktora killTrigger/disableTrigger mogly
  -- by go znalezc. Takiej sieroty nie da sie ubic z Lua - znika dopiero
  -- z restartem Mudleta. Dlatego nazwy MUSZA byc unikalne (Mudlet: "there can
  -- only be a single tempTrigger by this name") i dlatego tego bledu nie da
  -- sie juz popelnic nowym kodem - a stare sieroty sprzata tylko restart.
  --   * killTrigger tylko OZNACZA obiekt do skasowania (TriggerUnit::
  --     markCleanup); kasuje dopiero doCleanup() po zakonczeniu biezacego
  --     przebiegu. Drugie wywolanie w tej samej chwili trafia w ten sam, juz
  --     oznaczony obiekt i zwraca true - petla "poki cos ginie" ubijala wiec
  --     JEDEN obiekt na nazwe (zmierzone 15.09: po reload zostaly 3 kopie
  --     zamiast 1).
  --   * disableTrigger przechodzi po WSZYSTKICH obiektach o tej nazwie
  --     i wylacza je od razu.
  -- Wiec: najpierw wylaczyc wszystkie (milkna natychmiast), potem skasowac,
  -- co sie da; reszta jest niema i zniknie przy kolejnych przeladowaniach.
  wl.uciszNazwane(spec.path)

  -- Trigger multiline to koniunkcja wzorcow w oknie lineDelta linii - osobne
  -- obiekty daja alternatywe, czyli co innego. W legacy nie ma ani jednego
  -- (sprawdzone 15.09.2026), ale gdyby sie pojawil, ma to byc widoczne.
  if spec.multiline and #spec.patterns > 1 then
    wl.warn("trigger multiline z " .. #spec.patterns .. " wzorcami w " .. spec.path
            .. " - wzorce zostana rozbite na osobne triggery (alternatywa, nie koniunkcja)")
  end

  local bramka = fn
  if #spec.patterns > 1 then
    local ostatniaLinia, ostatniaTresc = nil, nil
    bramka = function(...)
      local gl = rawget(_G, "getLineNumber")
      if type(gl) == "function" then
        local ok, nr = pcall(gl)
        if ok and nr ~= nil then
          local tresc = rawget(_G, "line")
          if nr == ostatniaLinia and tresc == ostatniaTresc then return end
          ostatniaLinia, ostatniaTresc = nr, tresc
        end
      end
      return fn(...)
    end
  end

  local id = nil
  for i, p in ipairs(spec.patterns) do
    local name = string.format("wl#%d:%s#%d", wl.loadId, spec.path, i)
    id = tempComplexRegexTrigger(
      name,                              --  1 nazwa - UNIKALNA, zero akumulacji
      toRegex(p[1], p[2]),               --  2 wzorzec PCRE
      bramka,                            --  3 kod (z bramka po numerze linii)
      spec.multiline and 1 or 0,         --  4 multiline (AND miedzy liniami)
      0, 0,                              --  5,6 color-trigger: liczba = wylaczony
      spec.filter and 1 or 0,            --  7 filter
      spec.matchAll and 1 or 0,          --  8 /g
      hlFg, hlBg,                        --  9,10 podswietlanie: string = wlaczone
      spec.sound or 0,                   -- 11 plik dzwiekowy: string = wlaczony
      spec.fireLength or 0,              -- 12 fireLength (mStayOpen)
      spec.lineDelta or 0)               -- 13 lineDelta
    if type(id) == "number" and id > 0 then
      wl.remember("triggers", name)      -- NAZWA, nie ID - patrz komentarz wyzej
    else
      wl.remember("triggers", id)        -- zglosi blad tworzenia
    end
  end
  wl.stats.triggers = (wl.stats.triggers or 0) + 1
  return id
end

function wl.alias(spec)
  if not spec.active then return skip(spec, "nieaktywne") end
  local code = resolveCode(spec)
  if not code then return skip(spec, "blad skladni w oryginale") end
  local id = tempAlias(spec.regex, withCommand(spec, code))
  wl.remember("aliases", id)
  wl.stats.aliases = (wl.stats.aliases or 0) + 1
  return id
end

-- ---------------------------------------------------------------------------
-- Komendy gracza
-- ---------------------------------------------------------------------------
-- Jedno wywolanie robi trzy rzeczy naraz: sprawdza kolizje, rejestruje alias
-- i dopisuje go do spisu, ktory wypisuje komenda "indra".
--
-- Celowo naraz, a nie osobno. Spis komend pisany recznie obok kodu rozjedzie
-- sie z nim przy pierwszej zmianie i nikt tego nie zauwazy - a spis komend,
-- ktory klamie, jest gorszy niz jego brak, bo gracz wpisuje cos, co nie
-- istnieje, i mysli, ze zestaw jest zepsuty. Tutaj nie da sie zarejestrowac
-- komendy bez opisu: brak opisu jest bledem zglaszanym glosno.
--
-- spec:
--   komenda      postac, ktora gracz WPISUJE ("zb <slowo>") - do spisu
--   regex        wzorzec aliasu Mudleta
--   sample       przykladowa komenda do kontroli kolizji (bez nawiasow ostrych)
--   opis         co robi W GRZE, po polsku, krotko
--   grupa        nazwa grupy tematycznej w spisie
--   code         funkcja
--   podkomendy   opcjonalna lista { {"zb bronie", "opis"}, ... } - warianty
--                obslugiwane wewnatrz tej samej funkcji, ktore maja sie
--                pokazac w spisie osobno
--   ukryta       true = zarejestruj, ale NIE pokazuj w spisie. Dla drugiego
--                aliasu tej samej komendy (np. "indra" i "indra (.+)"), ktory
--                dla gracza jest jedna rzecza, a technicznie dwoma wpisami.
--                Opis nadal wymagany - po to, zeby powod ukrycia byl zapisany.
--
-- Zwraca true, gdy alias zostal zarejestrowany.
function wl.komenda(spec)
  if type(spec.opis) ~= "string" or spec.opis == "" then
    wl.warn("komenda " .. tostring(spec.komenda or spec.regex) .. " nie ma opisu - pomijam")
    return false
  end

  local wpis = {
    komenda = spec.komenda or spec.sample or spec.regex,
    opis = spec.opis,
    grupa = spec.grupa or "inne",
    podkomendy = spec.podkomendy or {},
  }

  if not wl.checkConflicts{ regex = spec.regex, sample = spec.sample,
                            path = "/nowe/komenda/" .. tostring(wpis.komenda),
                            obserwator = spec.obserwator } then
    -- Kolizja z czyms aktywnym: aliasu nie ma, wiec do spisu tez nie trafia.
    -- Inaczej spis obiecywalby komende, ktorej nie da sie wywolac.
    return false
  end

  wl.remember("aliases", tempAlias(spec.regex, spec.code))
  if not spec.ukryta then
    wl.komendy = wl.komendy or {}
    wl.komendy[#wl.komendy + 1] = wpis
  end
  return true
end

function wl.key(spec)
  if not spec.active then return skip(spec, "nieaktywne") end
  -- tempKey(modyfikator, kod, kod_lua) - trzy argumenty, inaczej Mudlet
  -- potraktuje pierwszy argument jako kod klawisza.
  local code = resolveCode(spec)
  if not code then return skip(spec, "blad skladni w oryginale") end
  local id = tempKey(spec.keyModifier or 0, spec.keyCode, withCommand(spec, code))
  wl.remember("keys", id)
  wl.stats.keys = (wl.stats.keys or 0) + 1
  return id
end

function wl.script(spec)
  if not spec.active then return skip(spec, "nieaktywne") end
  -- Skrypt Mudleta wykonuje sie raz, w momencie kompilacji (TLuaInterpreter::
  -- compile robi luaL_loadbuffer + lua_pcall). Tutaj tak samo: uruchamiamy
  -- cialo od razu, zeby zdefiniowalo swoje globalne funkcje.
  local code = resolveCode(spec)
  if not code then return skip(spec, "blad skladni w oryginale") end
  local ok, err = pcall(code)
  if not ok then
    wl.warn("blad w skrypcie " .. spec.path .. ": " .. tostring(err))
    return
  end
  -- eventHandlerList: Mudlet wola globalna funkcje o nazwie skryptu.
  for _, ev in ipairs(spec.events or {}) do
    local hid = registerAnonymousEventHandler(ev, spec.name)
    wl.remember("handlers", hid)
  end
  wl.stats.scripts = (wl.stats.scripts or 0) + 1
end

-- ===========================================================================
-- 6. Kontrola kolizji nowych modulow ze starym zestawem
-- ===========================================================================
-- Wymog: kazda NOWA funkcja ma byc sprawdzona pod katem konfliktu wzorcow
-- triggerow i nazw aliasow ze starym zestawem. wl.checkConflicts() robi to
-- mechanicznie; wywolaj ja w swoim module przed rejestracja.

local function loadLegacyIndex()
  if wl._conflicts ~= nil then return wl._conflicts end
  local f = loadfile(wl.base .. "/modules/legacy/conflicts.lua")
  wl._conflicts = f and f() or { aliases = {}, triggers = {}, keys = {} }
  return wl._conflicts
end

-- Ten sam indeks przydaje sie poza kontrola kolizji - komenda "indra stare"
-- (modules/pomoc.lua) wypisuje z niego wlaczone aliasy starego zestawu.
-- Zwraca tabele { aliases, triggers, keys }, kazdy wpis z polem active.
function wl.legacyIndex()
  return loadLegacyIndex()
end

-- Sprawdza, czy tekst 'sample' zostalby zlapany przez wzorzec legacy danego typu.
-- Brak rex_pcre (wl.pasuje zwraca nil) traktujemy tu jak "nie lapie" - o samym
-- braku silnika wolajacy zostal juz ostrzezony w wl.findConflicts.
local function sampleHits(kind, pattern, sample)
  return wl.pasuje(kind, pattern, sample) == true
end

-- Zwraca liste kolizji. Sprawdza:
--   * alias: identyczny regex; a jesli podasz spec.sample (przykladowa komenda)
--     - takze to, czy ktorykolwiek alias legacy ja lapie,
--   * trigger: identyczny wzorzec; z spec.sample - czy ktorys wzorzec legacy
--     zlapalby te sama linie,
--   * key: ten sam kod klawisza + modyfikator.
-- spec.sample warto podawac: sama rownosc wzorcow nie wykryje np. tego, ze
-- nowy '^/z (.+)$' gryzie sie ze starym '^/z (.*)'.
-- Zwraca liste trafien: { opis = tekst, aktywny = true/false }.
--
-- Pole 'aktywny' bierze sie z eksportu XML, z ktorego wygenerowano
-- conflicts.lua - czyli ze stanu profilu na moment migracji. Element
-- WYLACZONY w Mudlecie nie odpali sie nigdy, wiec kolizja z nim jest tylko
-- informacja, nie przeszkoda. Uwaga na kierunek bledu: gdyby uzytkownik
-- wlaczyl potem cos, co w eksporcie bylo wylaczone, tej kolizji tu nie
-- zobaczymy. Po wiekszych zmianach w profilu warto przegenerowac migracje.
function wl.findConflicts(spec)
  local legacy = loadLegacyIndex()
  local hits = {}
  local function dodaj(aktywny, tresc)
    hits[#hits + 1] = { opis = tresc, aktywny = aktywny and true or false }
  end
  -- Bez rex_pcre nie umiemy sprawdzic wzorcow regex wzgledem probki. Lepiej
  -- powiedziec to glosno, niz cicho zwrocic "brak kolizji".
  if spec.sample and rexMatches("a", "a") == nil then
    wl.warn("brak rex_pcre - sprawdzenie kolizji po probce jest niepelne ("
            .. tostring(spec.path or spec.regex) .. ")")
  end
  if spec.regex then
    for _, a in ipairs(legacy.aliases) do
      if a.regex == spec.regex then
        dodaj(a.active, string.format("alias '%s' ma identyczny wzorzec jak %s", spec.regex, a.path))
      elseif spec.sample and rexMatches(a.regex, spec.sample) == true then
        dodaj(a.active, string.format("komende %q lapie tez alias legacy %s (%s)",
                                      spec.sample, a.path, a.regex))
      end
    end
  end
  for _, p in ipairs(spec.patterns or {}) do
    for _, t in ipairs(legacy.triggers) do
      if t.pattern == p[2] and t.type == p[1] then
        dodaj(t.active, string.format("wzorzec %q wystepuje juz w %s", p[2], t.path))
      elseif spec.sample and sampleHits(t.type, t.pattern, spec.sample) then
        dodaj(t.active, string.format("linie %q lapie tez trigger legacy %s (%s)",
                                     spec.sample, t.path, t.pattern))
      end
    end
  end
  if spec.keyCode then
    for _, k in ipairs(legacy.keys) do
      if k.keyCode == spec.keyCode and k.keyModifier == (spec.keyModifier or 0) then
        dodaj(k.active, string.format("keybind (kod %d, mod %d) jest juz zajety przez %s",
                                    spec.keyCode, spec.keyModifier or 0, k.path))
      end
    end
  end
  return hits
end

-- Wypisuje ostrzezenie, jesli cos koliduje.
--
-- Zwraca true, gdy nie ma kolizji z elementem AKTYWNYM. Kolizja z elementem
-- wylaczonym w profilu jest zglaszana, ale nie blokuje rejestracji - taki
-- element nigdy sie nie odpali, wiec nie ma czego dublowac. Bez tego rozroznienia
-- nie dalo by sie napisac np. przechwytywania "ocen": uzytkownik ma tam
-- wylaczony wlasny trigger z dokladnie tym samym wzorcem.
-- spec.obserwator = true oznacza: ten element tylko CZYTA linie i cos wypisuje,
-- nie wysyla do gry zadnej komendy i nie zmienia stanu, na ktorym opiera sie
-- cokolwiek innego.
--
-- Dublowanie szkodzi tam, gdzie akcja wykona sie dwa razy - gra dostanie
-- polecenie dwukrotnie. Obserwator nie ma czego zdublowac, wiec wspoldzielenie
-- linii ze starym zestawem jest dla niego normalne (podpowiedz zbrojowni przy
-- "Zabiles" siedzi na tej samej linii co stary trigger kosztownosci - i tak ma
-- byc). Takie kolizje zbieramy do osobnego spisu i pokazujemy jedna linia
-- w podsumowaniu, zamiast straszyc nimi przy kazdym przeladowaniu.
--
-- To NIE jest furtka na "wylacz ostrzezenie, bo zawadza". Jesli element
-- cokolwiek wysyla (send, expandAlias, wpis do wspolnego stanu) - nie jest
-- obserwatorem i kolizja musi bolec.
function wl.checkConflicts(spec)
  local hits = wl.findConflicts(spec)
  local aktywnych = 0
  wl.kolizjeWylaczone = wl.kolizjeWylaczone or {}
  wl.kolizjeObserwatora = wl.kolizjeObserwatora or {}
  for _, h in ipairs(hits) do
    if h.aktywny and spec.obserwator then
      table.insert(wl.kolizjeObserwatora, h.opis)
    elseif h.aktywny then
      aktywnych = aktywnych + 1
      wl.warn("KOLIZJA z legacy: " .. h.opis)
    else
      -- Kolizja z elementem WYLACZONYM w profilu nie moze niczego zdublowac,
      -- wiec nie zawracamy nia glowy przy kazdym przeladowaniu. Zbieramy je
      -- i pokazujemy jedna linia w podsumowaniu; caly spis: "wl konflikty".
      table.insert(wl.kolizjeWylaczone, h.opis)
    end
  end
  return aktywnych == 0
end

-- Kolizje wewnatrz calego starego zestawu (do raportu / aliasu /wl konflikty).
function wl.legacyInternalConflicts()
  local legacy = loadLegacyIndex()
  local out = {}
  local byKey, byAlias = {}, {}
  for _, k in ipairs(legacy.keys) do
    if k.active then
      local id = k.keyCode .. "/" .. k.keyModifier
      byKey[id] = byKey[id] or {}
      table.insert(byKey[id], k.path)
    end
  end
  for id, paths in pairs(byKey) do
    if #paths > 1 then
      table.insert(out, "keybind " .. id .. ": " .. table.concat(paths, "  +  "))
    end
  end
  for _, a in ipairs(legacy.aliases) do
    if a.active then
      byAlias[a.regex] = byAlias[a.regex] or {}
      table.insert(byAlias[a.regex], a.path)
    end
  end
  for rx, paths in pairs(byAlias) do
    if #paths > 1 then
      table.insert(out, "alias " .. string.format("%q", rx) .. ": " .. table.concat(paths, "  +  "))
    end
  end
  table.sort(out)
  return out
end

-- ===========================================================================
-- 7. Aliasy sterujace
-- ===========================================================================

function wl.reload()
  local entry = wl.base .. "/init.lua"
  local f, err = loadfile(entry)
  if not f then
    cecho("\n<DeepSkyBlue>(wl)<red>: blad skladni w " .. entry .. ":\n" .. tostring(err) .. "<reset>\n")
    return false
  end
  local ok, err2 = pcall(f)
  if not ok then
    cecho("\n<DeepSkyBlue>(wl)<red>: blad wykonania: " .. tostring(err2) .. "<reset>\n")
    return false
  end
  return true
end

function wl.registerControlAliases()
  -- UWAGA: stary zestaw ma alias '^/reload$' (paczka warlock_scripts, wola
  -- load_scripts(true)) - to CO INNEGO niz przeladowanie tego zestawu.
  -- Nasz alias to gole 'reload', bez ukosnika: sprawdzone, ze zaden z 164
  -- wzorcow aliasow legacy go nie lapie. To istotne, bo Mudlet odpala
  -- WSZYSTKIE pasujace aliasy, a nie tylko pierwszy.
  -- 'wlreload' zostaje jako jednoznaczny synonim.
  wl.komenda{
    komenda = "reload", regex = "^reload$", sample = "reload",
    grupa = "podstawy", opis = "przeladowuje zestaw z plikow, bez duplikatow",
    code = function() wl.reload() end,
  }
  wl.komenda{
    komenda = "wlreload", regex = "^wlreload$", sample = "wlreload",
    grupa = "podstawy", opis = "to samo co 'reload' - jednoznaczny synonim",
    code = function() wl.reload() end,
  }
  wl.komenda{
    komenda = "wl", regex = "^wl$", sample = "wl",
    grupa = "podstawy", opis = "status: co sie zaladowalo i czy byly problemy",
    code = function() wl.status() end,
  }
  wl.komenda{
    komenda = "wl konflikty", regex = "^wl konflikty$", sample = "wl konflikty",
    grupa = "diagnostyka", opis = "kolizje wewnatrz starego zestawu",
    code = function()
    local c = wl.legacyInternalConflicts()
    if #c == 0 then
      wl.info("brak kolizji wewnatrz starego zestawu")
    else
      wl.info("kolizje wewnatrz starego zestawu (" .. #c .. "):")
      for _, x in ipairs(c) do cecho("\n    <orange>" .. x .. "<reset>") end
    end

    -- Drugi rodzaj: wzorce NOWYCH modulow kontra stary zestaw. Te, ktore
    -- trafiaja w element wylaczony w profilu, sa nieszkodliwe - nie pokazujemy
    -- ich przy kazdym przeladowaniu, tylko tutaj, na zadanie.
    local w = wl.kolizjeWylaczone or {}
    if #w > 0 then
      wl.info("wzorce nowych modulow kontra WYLACZONE elementy starego zestawu ("
              .. #w .. ") - nieszkodliwe, bo wylaczone sie nie odpala:")
      for _, x in ipairs(w) do cecho("\n    <grey>" .. x .. "<reset>") end
      cecho("\n")
    end
    end,
  }
end

function wl.status()
  local s = wl.stats
  -- Liczymy z rejestru ID, nie ze statystyk modulow - dzieki temu widac tez
  -- aliasy sterujace i wszystko, co zarejestrowaly Twoje wlasne moduly.
  wl.info(string.format("zaladowanie #%d: triggery %d, aliasy %d, keybindy %d, skrypty %d (pominieto nieaktywnych: %d)",
    wl.loadId, #wl.ids.triggers, #wl.ids.aliases, #wl.ids.keys,
    s.scripts or 0, s.skipped or 0))
  for _, m in ipairs(wl.manifestSummary or {}) do
    cecho("\n    " .. m)
  end
  if wl.problems and #wl.problems > 0 then
    cecho("\n    <orange>problemy przy ladowaniu: " .. #wl.problems .. " (zobacz wyzej)<reset>")
  end
  if wl.kolizjeObserwatora and #wl.kolizjeObserwatora > 0 then
    cecho("\n    <grey>wspoldzielone linie (elementy, ktore tylko czytaja i nic nie wysylaja): "
          .. #wl.kolizjeObserwatora .. " - tak ma byc<reset>")
  end
  if wl.kolizjeWylaczone and #wl.kolizjeWylaczone > 0 then
    cecho("\n    <grey>kolizje wzorcow tylko z WYLACZONYMI elementami starego zestawu: "
          .. #wl.kolizjeWylaczone .. " (nieszkodliwe, spis: <cyan>wl konflikty<grey>)<reset>")
  end
  -- Nie wyliczamy tu komend - od tego jest "indra-pomoc", ktore czyta spis
  -- z wl.komendy i nie da sie rozjechac z rzeczywistoscia. Ta linia wymienia
  -- tylko to, czego potrzebujesz, zanim dojdziesz do spisu.
  cecho("\n    <cyan>reload<reset> przeladowuje zestaw   <cyan>indra-pomoc<reset> pokazuje wszystkie komendy ("
        .. #(wl.komendy or {}) .. ")\n")
end

end
