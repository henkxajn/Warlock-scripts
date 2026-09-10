-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Wyjscia
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/warlock/Wyjscia/roomInfo",
  name = "roomInfo",
  active = true,
  regex = "^/roomInfo$",
  code = function()
alias_roominfo_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Wyjscia/clearArea",
  name = "clearArea",
  active = true,
  regex = "^/clearArea$",
  code = function()
alias_cleararea_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Wyjscia/clearMap",
  name = "clearMap",
  active = true,
  regex = "^/clearMap$",
  code = function()
alias_clearmap_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Wyjscia/areas",
  name = "areas",
  active = true,
  regex = "^/areas$",
  code = function()
alias_areas_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/Wyjscia/drzwi/addDoor",
  name = "addDoor",
  active = true,
  regex = "^/drzwi ([a-z]+) (0|1|2|3)",
  code = function()
alias_add_door_func()
  end,
}


end
