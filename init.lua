-- ---------------------------------------------------------------------------
-- init.lua - punkt wejscia calego zestawu.
--
-- Ladowany jednym wierszem ze skryptu-bootstrapa w Mudlecie:
--     dofile("e:/programy/Warlock-scripts/init.lua")
--
-- Przy kazdym zaladowaniu:
--   1. sprzata WSZYSTKO, co zarejestrowalo poprzednie zaladowanie
--      (centralna lista ID w wl.ids) - stad brak duplikatow,
--   2. laduje rdzen (modules/core.lua),
--   3. laduje stary zestaw z modules/legacy/ wg modules/legacy/manifest.lua,
--   4. laduje nowe moduly wypisane w modules/enabled.lua,
--   5. wypisuje podsumowanie.
--
-- Przeladowanie w trakcie gry: alias  wlreload
-- ---------------------------------------------------------------------------

-- Katalog repozytorium ustalamy z wlasnej sciezki, zeby dalo sie go przeniesc.
local function selfDir()
  local src = debug.getinfo(1, "S").source or ""
  local path = src:match("^@(.*)$")
  if path then
    path = path:gsub("\\", "/")
    local dir = path:match("^(.*)/[^/]*$")
    if dir and dir ~= "" then return dir end
  end
  return "e:/programy/Warlock-scripts"
end

local BASE = selfDir()

-- ---------------------------------------------------------------------------
-- 1. Sprzatanie po poprzednim zaladowaniu
-- ---------------------------------------------------------------------------
-- wl zyje w _G, wiec przy ponownym dofile() mamy dostep do rejestru ID
-- z poprzedniego przebiegu. Sprzatamy PRZED zresetowaniem rejestru.

_G.wl = _G.wl or {}
local wl = _G.wl

local cleaned
if type(wl.cleanup) == "function" then
  local ok, res = pcall(wl.cleanup)
  cleaned = ok and res or nil
  if not ok then
    cecho("\n<DeepSkyBlue>(wl)<red>: sprzatanie nie powiodlo sie: " .. tostring(res) .. "<reset>")
  end
end

wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = { triggers = 0, aliases = 0, keys = 0, scripts = 0, skipped = 0, skipReasons = {} }
wl.problems = {}
wl.kolizjeWylaczone = {}   -- inaczej rosloby przy kazdym przeladowaniu
wl.kolizjeObserwatora = {} -- j.w.: spis swiadomie wspoldzielonych linii
wl.komendy = {}            -- j.w.: spis komend gracza, wypisuje go "indra"
wl.manifestSummary = {}
wl.loadId = (wl.loadId or 0) + 1
wl._conflicts = nil     -- wymusza ponowne wczytanie indeksu kolizji

-- ---------------------------------------------------------------------------
-- 2. Rdzen
-- ---------------------------------------------------------------------------

local function loadModule(relPath, ...)
  local full = BASE .. "/" .. relPath
  local chunk, err = loadfile(full)
  if not chunk then
    cecho("\n<DeepSkyBlue>(wl)<red>: nie moge wczytac " .. relPath .. ":\n" .. tostring(err) .. "<reset>")
    return nil
  end
  local ok, res = pcall(chunk, ...)
  if not ok then
    cecho("\n<DeepSkyBlue>(wl)<red>: blad w " .. relPath .. ":\n" .. tostring(res) .. "<reset>")
    return nil
  end
  return res
end

local core = loadModule("modules/core.lua")
if type(core) ~= "function" then
  cecho("\n<DeepSkyBlue>(wl)<red>: modules/core.lua nie zwrocil funkcji - przerywam.<reset>\n")
  return
end
core(wl)

wl.loadModule = loadModule

if cleaned then
  wl.info(string.format("sprzatniete po poprzednim zaladowaniu: %d triggerow, %d aliasow, %d keybindow, %d handlerow",
    cleaned.triggers, cleaned.aliases, cleaned.keys, cleaned.handlers))
end

-- ---------------------------------------------------------------------------
-- 3. Stary zestaw
-- ---------------------------------------------------------------------------

local legacy = loadModule("modules/legacy/init.lua")
if type(legacy) == "function" then legacy(wl) end

-- ---------------------------------------------------------------------------
-- 4. Nowe moduly
-- ---------------------------------------------------------------------------
-- modules/enabled.lua zwraca liste plikow do zaladowania. Kazdy z nich
-- zwraca funkcje przyjmujaca wl (tak samo jak moduly legacy).

local enabled = loadModule("modules/enabled.lua") or {}
for _, rel in ipairs(enabled) do
  local m = loadModule("modules/" .. rel)
  if type(m) == "function" then
    local ok, err = pcall(m, wl)
    if not ok then
      wl.warn("modul " .. rel .. " zglosil blad: " .. tostring(err))
    end
  elseif m ~= nil then
    wl.warn("modul " .. rel .. " nie zwrocil funkcji - pomijam")
  end
end

-- ---------------------------------------------------------------------------
-- 5. Aliasy sterujace + podsumowanie
-- ---------------------------------------------------------------------------

wl.registerControlAliases()
wl.status()
