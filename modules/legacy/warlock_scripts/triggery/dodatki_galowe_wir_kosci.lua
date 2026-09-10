-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/Dodatki Galowe/Wir Kosci
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Wir 1/5",
  name = "Wir 1/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Wir kosci delikatnie rani (.+?) w (.+?)." },
  },
  code = function()
fg'ansiLightBlack'
replaceLine(("[WIR 1/5] =====> " ..matches[2]))
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Wir 2/5",
  name = "Wir 2/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Wir kosci lekko rani (.+?) w (.+?)." },
  },
  code = function()
fg'ansiLightBlack'
replaceLine(("[WIR 2/5] =====> " ..matches[2]))
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Wir 3/5",
  name = "Wir 3/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Wir kosci rani (.+?) w (.+?)." },
  },
  code = function()
fg'ansiLightBlack'
replaceLine(("[WIR 3/5] =====> " ..matches[2]))
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Wir 4/5",
  name = "Wir 4/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Wir kosci powaznie rani (.+?) w (.+?)." },
  },
  code = function()
fg'ansiLightBlack'
replaceLine(("[WIR 4/5] =====> " ..matches[2]))
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Wir 5/5",
  name = "Wir 5/5",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Wir kosci ciezko rani (.+?) w (.+)." },
  },
  code = function()
fg'ansiLightBlack'
replaceLine(("[WIR 5/5] =====> " ..matches[2]))
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Wir Kosci/Koniec Wiru",
  name = "Koniec Wiru",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^Czaszki przeplatajace sie w otaczajacym cie wirze wydaja z siebie okropny wrzask i gina bez sladu, rozplywajac sie w powietrzu." },
  },
  code = function()
prefix("<white>[KONIEC WIRU] ", cecho)
  end,
}


end
