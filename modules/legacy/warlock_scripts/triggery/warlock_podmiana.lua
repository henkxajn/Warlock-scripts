-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Podmiana
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Podmiana/podmiana_postepow",
  name = "podmiana_postepow",
  active = true,
  patterns = {
    { "regex",    "^Wydaje ci sie ze poczyni(l|lo|la) (znikome|minimalne|nieznaczne|malutkie|male|nieduze|spore|znaczne|pokazne|duze|wielkie|wspaniale|wysmienite|ogromne|gigantyczne|kolosalne|niesamowite|fantastyczne) postepy jako najemnik.$" },
    { "regex",    "^Poczynil(es|as) (znikome|minimalne|nieznaczne|malutkie|male|nieduze|spore|znaczne|pokazne|duze|wielkie|wspaniale|wysmienite|ogromne|gigantyczne|kolosalne|niesamowite|fantastyczne) postepy, odkad pojawiles sie w tym swiecie.$" },
  },
  code = function()
podmiana_postepow_func()
  end,
}


end
