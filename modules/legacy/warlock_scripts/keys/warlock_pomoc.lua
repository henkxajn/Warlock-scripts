-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/pomoc
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.key{
  path = "/warlock_scripts/warlock/pomoc/ogolne",
  name = "ogolne",
  active = true,
  keyCode = 16777265,
  keyModifier = 0,
  code = function()
send("?ogolne")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/pomoc/klient",
  name = "klient",
  active = true,
  keyCode = 16777264,
  keyModifier = 0,
  code = function()
scripts.help:displayHelp()
  end,
}


end
