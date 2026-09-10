-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/kierunki_numpad
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/north",
  name = "north",
  active = true,
  keyCode = 56,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("north")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/south",
  name = "south",
  active = true,
  keyCode = 50,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("south")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/east",
  name = "east",
  active = true,
  keyCode = 54,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("east")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/west",
  name = "west",
  active = true,
  keyCode = 52,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("west")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/nw",
  name = "nw",
  active = true,
  keyCode = 55,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("northwest")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/ne",
  name = "ne",
  active = true,
  keyCode = 57,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("northeast")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sw",
  name = "sw",
  active = true,
  keyCode = 49,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("southwest")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/se",
  name = "se",
  active = true,
  keyCode = 51,
  keyModifier = 536870912,
  code = function()
scripts.dir_binds.send_mapped_direction("southeast")
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/up",
  name = "up",
  active = true,
  keyCode = 53,
  keyModifier = 536870912,
  command = "u",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/down",
  name = "down",
  active = true,
  keyCode = 48,
  keyModifier = 536870912,
  command = "d",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/exit",
  name = "exit",
  active = true,
  keyCode = 45,
  keyModifier = 536870912,
  command = "wyjscie",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/pierwsze_specjalne",
  name = "pierwsze_specjalne",
  active = true,
  keyCode = 43,
  keyModifier = 536870912,
  code = function()
scripts.speedwalk:wyjdzSpecjalnym()
  end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_n",
  name = "sneak_n",
  active = true,
  keyCode = 56,
  keyModifier = 603979776,
  command = "przemknij sie na n",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_s",
  name = "sneak_s",
  active = true,
  keyCode = 50,
  keyModifier = 603979776,
  command = "przemknij sie na s",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_w",
  name = "sneak_w",
  active = true,
  keyCode = 52,
  keyModifier = 603979776,
  command = "przemknij sie na w",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_e",
  name = "sneak_e",
  active = true,
  keyCode = 54,
  keyModifier = 603979776,
  command = "przemknij sie na e",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_nw",
  name = "sneak_nw",
  active = true,
  keyCode = 55,
  keyModifier = 603979776,
  command = "przemknij sie na nw",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_ne",
  name = "sneak_ne",
  active = true,
  keyCode = 57,
  keyModifier = 603979776,
  command = "przemknij sie na ne",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_sw",
  name = "sneak_sw",
  active = true,
  keyCode = 49,
  keyModifier = 603979776,
  command = "przemknij sie na sw",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_se",
  name = "sneak_se",
  active = true,
  keyCode = 51,
  keyModifier = 603979776,
  command = "przemknij sie na se",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_u",
  name = "sneak_u",
  active = true,
  keyCode = 53,
  keyModifier = 603979776,
  command = "przemknij sie na u",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_d",
  name = "sneak_d",
  active = true,
  keyCode = 48,
  keyModifier = 603979776,
  command = "przemknij sie na d",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_n",
  name = "sneak_team_n",
  active = true,
  keyCode = 56,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na polnoc",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_s",
  name = "sneak_team_s",
  active = true,
  keyCode = 50,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na s",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_e",
  name = "sneak_team_e",
  active = true,
  keyCode = 54,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na e",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_nw",
  name = "sneak_team_nw",
  active = true,
  keyCode = 55,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na nw",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_ne",
  name = "sneak_team_ne",
  active = true,
  keyCode = 57,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na ne",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_sw",
  name = "sneak_team_sw",
  active = true,
  keyCode = 49,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na sw",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_se",
  name = "sneak_team_se",
  active = true,
  keyCode = 51,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na se",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_u",
  name = "sneak_team_u",
  active = true,
  keyCode = 53,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na u",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_d",
  name = "sneak_team_d",
  active = true,
  keyCode = 48,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na d",
  code = function() end,
}

wl.key{
  path = "/warlock_scripts/warlock/kierunki_numpad/sneak_team_w",
  name = "sneak_team_w",
  active = true,
  keyCode = 52,
  keyModifier = 738197504,
  command = "przemknij sie z druzyna na w",
  code = function() end,
}


end
