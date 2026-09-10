-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/aliasy
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/eval",
  name = "eval",
  active = true,
  regex = "^/eval (.*)",
  code = function()
alias_eval_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/version",
  name = "version",
  active = true,
  regex = "^/version$",
  code = function()
alias_version_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/help",
  name = "help",
  active = true,
  regex = "^/(help|pomoc)$",
  code = function()
alias_help_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/debug",
  name = "debug",
  active = true,
  regex = "^/debug($| (.*))",
  code = function()
alias_debug_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/del_enemy",
  name = "del_enemy",
  active = true,
  regex = "^/del_enemy (.+)",
  code = function()
alias_del_enemy_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/akcja",
  name = "akcja",
  active = true,
  regex = "^/akcja( (.+)|$)",
  code = function()
alias_akcja_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/kolory",
  name = "kolory",
  active = true,
  regex = "^/kolory$",
  code = function()
alias_kolory_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/statsfix",
  name = "statsfix",
  active = true,
  regex = "^/statsfix$",
  code = function()
alias_statsfix_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/zabici2!",
  name = "zabici2!",
  active = true,
  regex = "^/zabici2!$",
  code = function()
alias_licznik_zabici2_long_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/zabici2_data",
  name = "zabici2_data",
  active = true,
  regex = "^/zabici2 (.*)$",
  code = function()
alias_licznik_zabici2_date_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/zabici2_reset",
  name = "zabici2_reset",
  active = true,
  regex = "^/zabici2_reset$",
  code = function()
alias_zabici2_reset_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/reload",
  name = "reload",
  active = true,
  regex = "^/reload$",
  code = function()
load_scripts(true)
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/fake",
  name = "fake",
  active = true,
  regex = "^/fake (.*)$",
  code = function()
scripts:fake_text(matches[2])
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/team",
  name = "team",
  active = true,
  regex = "^/team$",
  code = function()
alias_repair_team_view()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/zaznaczaj",
  name = "zaznaczaj",
  active = true,
  regex = "^/zaznaczaj$",
  code = function()
mapper_zaznaczaj_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/odznaczaj",
  name = "odznaczaj",
  active = true,
  regex = "^/odznaczaj$",
  code = function()
mapper_odznaczaj_func()
  end,
}

wl.alias{
  path = "/warlock_scripts/warlock/aliasy/stats def",
  name = "stats def",
  active = true,
  regex = "^/stats def$",
  code = function()
alias_stats_def()
  end,
}


end
