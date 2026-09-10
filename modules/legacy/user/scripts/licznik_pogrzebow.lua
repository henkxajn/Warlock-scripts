-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/licznik pogrzebow",
  name = "licznik pogrzebow",
  active = true,
  code = function()
-- ======= UODPORNIONY SYSTEM LICZNIKA RYTUAŁÓW =======
-- Wersja odporna na brak getVar/getVariable — używa pliku jako fallback.

local KEY_NAME = "pogrzeb_licznik"
local FILENAME = "pogrzeb_licznik.dat"  -- plik fallbackowy

-- ---------- 1) Helper: wykrywanie katalogu zapisu ----------
local function determineWritableDir()
    -- preferuj funkcję Mudleta getMudletHomeDir (jeśli istnieje)
    if type(getMudletHomeDir) == "function" then
        local ok, dir = pcall(getMudletHomeDir)
        if ok and type(dir)=="string" and #dir>0 then
            return dir
        end
    end
    -- windows temp
    local tmp = os.getenv("TMP") or os.getenv("TEMP")
    if tmp and #tmp>0 then return tmp end
    -- unix home
    local home = os.getenv("HOME") or os.getenv("USERPROFILE")
    if home and #home>0 then return home end
    -- fallback do aktualnego katalogu
    return "."
end

local writableDir = determineWritableDir()
local filePath = writableDir .. package.config:sub(1,1) .. FILENAME  -- separator

-- ---------- 2) Fallback: zapisz/odczyt plikowy ----------
local function file_write(key, value)
    local f, err = io.open(filePath, "w")
    if not f then
        echo("\n<red>Nie mogę zapisać pliku: " .. tostring(err) .. "\n")
        return false
    end
    f:write(tostring(value))
    f:close()
    return true
end

local function file_read(key)
    local f = io.open(filePath, "r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    if content == "" then return nil end
    return content
end

-- ---------- 3) Warstwa abstrakcyjna: get/set persistent ----------
local storage = {
    method = nil  -- opis użytej metody do debugu
}

-- metoda próbna: getVar/setVar
if type(getVar) == "function" and type(setVar) == "function" then
    storage.get = function(k) return getVar(k) end
    storage.set = function(k,v) setVar(k, v) end
    storage.method = "getVar/setVar"
-- metoda alternatywna: getVariable/setVariable
elseif type(getVariable) == "function" and type(setVariable) == "function" then
    storage.get = function(k) return getVariable(k) end
    storage.set = function(k,v) setVariable(k, v) end
    storage.method = "getVariable/setVariable"
else
    -- fallback plikowy
    storage.get = function(k) return file_read(k) end
    storage.set = function(k,v) return file_write(k, v) end
    storage.method = "file:" .. filePath
end

-- pokaż, jaką metodę wybrano (jednorazowo)
echo("\n<green>[licznik_rytualu] metoda przechowywania: " .. tostring(storage.method) .. "\n")

-- ---------- 4) Funkcje operacyjne ----------
local function pobierzLicznikRytualu()
    local raw = nil
    local ok, res = pcall(storage.get, KEY_NAME)
    if ok then raw = res end
    if raw == nil then
        -- jeśli nic nie ma, inicjuj 0
        return 0
    end
    local n = tonumber(raw)
    return n or 0
end

local function zapiszLicznikRytualu(val)
    local ok, err = pcall(storage.set, KEY_NAME, tostring(val))
    if not ok then
        echo("\n<red>[licznik_rytualu] Błąd zapisu: " .. tostring(err) .. "\n")
    end
    return ok
end

local function pokazRytualLicznik()
    local count = pobierzLicznikRytualu()
    cecho("\n<cyan>🔮 Rytuał pogrzebowy wykonany: <yellow>" .. count .. "<cyan> razy.\n")
end

-- ---------- 5) Funkcja triggera (wywoływana z triggera) ----------
function rytual_trigger()
    local count = pobierzLicznikRytualu()
    count = count + 1
    zapiszLicznikRytualu(count)
    cecho("\n<green>🕯️ Rytuał pogrzebowy +1. To już <yellow>" .. count .. "<green> raz.\n")
end

-- ---------- 6) Alias helpers (możesz wywoływać z aliasów) ----------
function alias_ritual()
    pokazRytualLicznik()
end

function alias_reset_ritual()
    zapiszLicznikRytualu(0)
    cecho("<red>🔄 Licznik rytuałów został wyzerowany!\n")
end

-- Opcjonalnie: automatyczna inicjalizacja, jeśli brak wartości
if pobierzLicznikRytualu() == 0 then
    -- spróbuj zapisać "0" tylko jeśli nic nie było
    zapiszLicznikRytualu(0)
end

-- ======= KONIEC SKRIPTU =======
  end,
}


end
