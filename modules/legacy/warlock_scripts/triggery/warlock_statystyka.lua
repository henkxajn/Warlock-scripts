-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/statystyka/runy
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/statystyka/runy/runy_ilosc",
  name = "runy_ilosc",
  active = true,
  patterns = {
    { "regex",    "^Oceniasz, ze.*(run|runy|runa) (.*) waz.*$" },
    { "regex",    "^Wydaje ci sie, (ze jest to|ze sa to) (\\d+).*$" },
  },
  multiline  = true,
  lineDelta  = 1,
  highlight  = { fg = "#ff0000", bg = "#ffff00" },
  code = function()
trigger_runy_ilosc_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/statystyka/runy/zdobyto_rune",
  name = "zdobyto_rune",
  active = true,
  patterns = {
    { "regex",    "W twoim reku materializuje sie runa (.*)\\." },
  },
  highlight  = { fg = "#ff0000", bg = "#ffff00" },
  code = function()
trigger_zdobyto_rune_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/statystyka/runy/zdobyto_runy",
  name = "zdobyto_runy",
  active = true,
  patterns = {
    { "regex",    "^W twoim reku materializuja sie runa (.*) i runa (.*).$" },
  },
  code = function()
trigger_zdobyto_runy_func()
  end,
}


end
