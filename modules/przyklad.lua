-- ---------------------------------------------------------------------------
-- modules/przyklad.lua - szablon NOWEGO modulu. Skopiuj i przerob.
--
-- Zeby go wlaczyc, dopisz "przyklad.lua" do listy w modules/enabled.lua
-- i wpisz w grze:  wlreload
--
-- Dwie zasady, ktore trzeba trzymac:
--   1. KAZDA rejestracja idzie przez wl.remember(...) - inaczej przeladowanie
--      nie posprzata starej wersji i zrobia sie duplikaty.
--   2. KAZDY nowy wzorzec/alias/keybind sprawdzamy przez wl.checkConflicts{...}
--      wzgledem starego zestawu, zanim go zarejestrujemy.
-- ---------------------------------------------------------------------------

return function(wl)

-- --- 1. Alias ---------------------------------------------------------------

-- sample = przykladowa komenda; dzieki niej kontrola kolizji sprawdzi tez,
-- czy nie lapie jej ktorys z aliasow starego zestawu (samo porownanie
-- wzorcow by tego nie wykrylo).
local aliasSpec = { regex = "^/przyklad$", sample = "/przyklad" }

if wl.checkConflicts(aliasSpec) then
  wl.remember("aliases", tempAlias(aliasSpec.regex, function()
    wl.info("przykladowy alias dziala")
  end))
end

-- --- 2. Trigger -------------------------------------------------------------
-- Do rejestracji triggerow uzywaj wl.trigger{...} - dostajesz za darmo
-- obsluge wielu wzorcow, podswietlania, /g, multiline itd., dokladnie
-- w tej samej semantyce co edytor Mudleta.

local triggerSpec = {
  path     = "nowe/przyklad/powitanie",   -- dowolna etykieta, musi byc unikalna
  name     = "powitanie",
  active   = true,
  patterns = {
    -- "^[> ]*" na poczatku KAZDEGO wzorca kotwiczonego z lewej. Serwer przykleja
    -- znak zachety do tresci, gdy komendy ida szybko po sobie - w logu
    -- z 11.09.2026 dotyczylo to 359 linii. Wzorzec bez tej tolerancji lapie
    -- raz, a raz nie, i wyglada to na losowa usterke.
    { "regex", "^[> ]*Witaj w krainie (.+)\\.$" },
  },
  -- highlight = { fg = "#00ff00", bg = "#000000" },
  -- matchAll  = true,
  sample = "Witaj w krainie Warlock.",   -- do kontroli kolizji, nie do dzialania
  code = function()
    wl.info("kraina: " .. tostring(matches[2]))
  end,
}

if wl.checkConflicts(triggerSpec) then
  wl.trigger(triggerSpec)
end

-- --- 3. Keybind -------------------------------------------------------------
-- keyCode/keyModifier to wartosci Qt (takie same jak w edytorze Mudleta).
-- Ctrl = 67108864, Shift = 33554432, Alt = 134217728.

-- Uwaga na zajete klawisze: F1, F2, F5, F6, F8 i F12 sa juz uzywane przez
-- paczke warlock_scripts (F12 = przerwanie speedwalka). Wolne sa m.in.
-- F3, F4, F7, F9, F10, F11 - i tak czy siak sprawdza to wl.checkConflicts.
local keySpec = {
  path = "nowe/przyklad/klawisz", name = "klawisz", active = true,
  keyCode = 0x01000030 + 8,           -- F9
  keyModifier = 0,
  code = function() wl.info("F9") end,
}

if wl.checkConflicts(keySpec) then
  wl.key(keySpec)
end

end
