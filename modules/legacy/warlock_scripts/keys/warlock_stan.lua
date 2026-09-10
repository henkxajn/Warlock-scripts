-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/stan
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.key{
  path = "/warlock_scripts/warlock/stan/kondycja wszystkich",
  name = "kondycja wszystkich",
  active = true,
  keyCode = 16777268,
  keyModifier = 0,
  code = function()
send("!kondycja wszystkich", false)
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/stan/kondycja moja i wroga",
  name = "kondycja moja i wroga",
  active = true,
  keyCode = 16777269,
  keyModifier = 0,
  code = function()
send("!kondycja", false)
send("!kondycja przeciwnika", false)
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/stan/stan",
  name = "stan",
  active = true,
  keyCode = 16777271,
  keyModifier = 0,
  code = function()
send("!stan", false)
  end,
}


end
