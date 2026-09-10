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

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/runy/runy",
  name = "runy",
  active = true,
  regex = "^/runy$",
  code = function()
alias_runy_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/runy/pokaz_runy",
  name = "pokaz_runy",
  active = true,
  regex = "^/pokazruny$",
  code = function()
alias_pokaz_runy_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/runy/resetuj_runy",
  name = "resetuj_runy",
  active = true,
  regex = "^/resetujruny$",
  code = function()
alias_resetuj_runy_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/counter/zabici",
  name = "zabici",
  active = true,
  regex = "^/zabici$",
  code = function()
alias_zabici_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/counter/reset_zabici",
  name = "reset_zabici",
  active = true,
  regex = "^/zabici_reset$",
  code = function()
alias_reset_zabici_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/counter/zabici2",
  name = "zabici2",
  active = true,
  regex = "^/zabici2$",
  code = function()
alias_licznik_zabici2_short_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy",
  name = "postepy",
  active = true,
  regex = "^/postepy$",
  code = function()
alias_postepy_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy_reset",
  name = "postepy_reset",
  active = true,
  regex = "^/postepy_reset$",
  code = function()
alias_postepy_reset_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2",
  name = "postepy2",
  active = true,
  regex = "^/postepy2$",
  code = function()
alias_postepy2_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy3",
  name = "postepy3",
  active = true,
  regex = "^/postepy3$",
  code = function()
alias_postepy3_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2_reset",
  name = "postepy2_reset",
  active = true,
  regex = "^/postepy2_reset$",
  code = function()
alias_postepy2_reset_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2+",
  name = "postepy2+",
  active = true,
  regex = "^/postepy2\\+$",
  code = function()
alias_postepy2_plus_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2+_val",
  name = "postepy2+_val",
  active = true,
  regex = "^/postepy2\\+ ([0-9]+)(?: ([\\d+]))?$",
  code = function()
alias_postepy2_plus_val_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2-",
  name = "postepy2-",
  active = true,
  regex = "^/postepy2- (\\d+)$",
  code = function()
alias_postepy2_minus_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2- val",
  name = "postepy2- val",
  active = true,
  regex = "^/postepy2- (\\d+) (\\d+)$",
  code = function()
alias_postepy2_minus_val_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2_off",
  name = "postepy2_off",
  active = true,
  regex = "^/postepy2_off$",
  code = function()
alias_postepy2_off_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/statystyka/postepy/postepy2_on",
  name = "postepy2_on",
  active = true,
  regex = "^/postepy2_on$",
  code = function()
alias_postepy2_on_func()
  end,
}


end
