-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/Kolorki
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/Kolorki/Kolory wlacz",
  name = "Kolory wlacz",
  active = true,
  regex = "/kolory_wlacz",
  code = function()
enableTrigger("Dodatki Galowe")
cecho("\n +------------------------+ \n")
cecho("\n |     KOLORY WLACZONE    | \n")
cecho("\n +------------------------+ \n")
  end,
}

wl.alias{
  path = "/warlock_scripts/Kolorki/Kolory wylacz",
  name = "Kolory wylacz",
  active = true,
  regex = "/kolory_wylacz",
  code = function()
disableTrigger("Dodatki Galowe")
cecho("\n +------------------------+ \n")
cecho("\n |     KOLORY WYLACZONE   | \n")
cecho("\n +------------------------+ \n")
  end,
}


end
