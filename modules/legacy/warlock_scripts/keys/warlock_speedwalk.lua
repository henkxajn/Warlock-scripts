-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/speedwalk
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.key{
  path = "/warlock_scripts/warlock/speedwalk/abort",
  name = "abort",
  active = true,
  keyCode = 16777275,
  keyModifier = 0,
  code = function()
scripts.speedwalk:abortSpeedWalk()
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/speedwalk/lazik",
  name = "lazik",
  active = true,
  keyCode = 42,
  keyModifier = 536870912,
  code = function()
scripts.speedwalk:lazikWalkStep()
  end,
}


end
