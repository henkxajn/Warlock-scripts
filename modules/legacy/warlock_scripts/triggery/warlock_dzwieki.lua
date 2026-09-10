-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/dzwieki
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/dzwieki/event: swieta",
  name = "event: swieta",
  active = true,
  patterns = {
    { "regex",    "^Nie wiedziec skad w twojej dloni znajduje sie malutka migoczaca gwiazdka.$" },
  },
  code = function()
swieta_event_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/dzwieki/achievements",
  name = "achievements",
  active = true,
  patterns = {
    { "regex",    "^(Zdobyles osiagniecie|Zdobylas osiagniecie)" },
    { "regex",    "^(Zdobyles unikalne przechodnie osiagniecie|Zdobylas unikalne przechodnie osiagniecie)" },
  },
  sound      = "C:/Users/mateu/.config/mudlet/profiles/Warlock Dev/warlock_scripts/media/pop.wav",
  code = function()
achievements_sound_func()
  end,
}


end
