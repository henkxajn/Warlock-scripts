-- ---------------------------------------------------------------------------
-- modules/klawisze.lua - skroty klawiszowe do WLASNYCH aliasow gracza.
--
-- Jeden klawisz = jeden alias z profilu (rozwijany przez expandAlias, wiec
-- klawisz robi dokladnie to, co wpisanie aliasu z reki - a gdy alias
-- w profilu sie zmieni, klawisz zmienia sie razem z nim). Kazdy wpis
-- przechodzi przez wl.checkConflicts (klawisze starego zestawu i paczki).
--
-- Kody Qt: Ctrl = 67108864, Shift = 33554432, Alt = 134217728; litery
-- to ich kody ASCII wielkich liter (W = 87). Klawisze, ktorych NIE wolno
-- brac, bo sa glownymi skrotami Mudleta 4.19 (wiki: Preferences -> Shortcuts):
-- Alt+E/M/L/P/N/O/I/V/K/C/D/R/W, Ctrl+Alt+T/R/L/S, Ctrl+Tab, Ctrl+1..9.
-- Skrot Mudleta WYGRYWA z klawiszem profilu (QAction zjada nacisniecie,
-- zanim zobaczy je TKeyUnit - Mudlet/Mudlet#10757), wiec taki klawisz
-- zarejestruje sie bez bledu i nigdy nie odpali.
--
-- W grze: ctrl+w, "wl klawisze".
-- ---------------------------------------------------------------------------

return function(wl)

local K = {}
wl.klawisze = K

local CTRL = 67108864

-- klawisz   - jak wpisac na ekranie pomocy
-- keyCode   - Qt::Key_*; keyModifier - suma modyfikatorow Qt
-- command   - alias gracza rozwijany przez expandAlias (wl.key -> withCommand)
-- opis      - co robi (do "wl klawisze" i indra-pomoc)
K.SKROTY = {
  { klawisz = "ctrl+w", keyCode = 87, keyModifier = CTRL, command = "/nw",
    opis = "najemnik wspiera Cie w walce (alias /nw = narozkaz wesprzyj)" },
}

K.zarejestrowane = {}

for _, s in ipairs(K.SKROTY) do
  local spec = {
    path = "/nowe/klawisze/" .. s.klawisz, name = "klawisze " .. s.klawisz, active = true,
    keyCode = s.keyCode, keyModifier = s.keyModifier,
    command = s.command,
    code = function() end,
  }
  if wl.checkConflicts(spec) then
    wl.key(spec)
    K.zarejestrowane[#K.zarejestrowane + 1] = s
  end
end

wl.komenda{
  komenda = "wl klawisze", regex = "^wl klawisze$", sample = "wl klawisze",
  grupa = "diagnostyka",
  opis = "skroty klawiszowe do wlasnych aliasow: ktory klawisz co wpisuje",
  code = function()
    local W = wl.widok
    W.naglowek("KLAWISZE", #K.zarejestrowane .. " z " .. #K.SKROTY .. " skrotow zarejestrowanych")
    W.pusta()
    for _, s in ipairs(K.SKROTY) do
      local jest = false
      for _, z in ipairs(K.zarejestrowane) do if z == s then jest = true end end
      W.wiersz(s.klawisz, s.command .. "  -  " .. s.opis .. (jest and "" or "  [KOLIZJA - nie zarejestrowany]"))
    end
    W.stopka()
  end,
}

end
