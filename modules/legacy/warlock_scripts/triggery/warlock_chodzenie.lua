-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Chodzenie
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Chodzenie/brak_przejscia",
  name = "brak_przejscia",
  active = true,
  patterns = {
    { "regex",    "^Nie widzisz zadnego wyjscia prowadzacego na (.+)\\.$" },
    { "regex",    "^Schodzisz z traktu na (.+), lecz zawracasz nie znalazlszy sciezki.$" },
  },
  code = function()
trigger_brak_przejscia_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Chodzenie/Nie_przeszlismy",
  name = "Nie_przeszlismy",
  active = true,
  patterns = {
    { "regex",    "^Jestes tak zmeczony|a, ze nie mozesz isc (w tym kierunku).$" },
  },
  code = function()
trigger_nie_przeszlismy_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Chodzenie/drzwi_zamkniete",
  name = "drzwi_zamkniete",
  active = true,
  patterns = {
    { "regex",    "^(.+ (drzwi|wrota|brama)) (sa|jest) (zamkniete|zamknieta|zamkniety).$" },
  },
  code = function()
trigger_drzwi_zamkniete_func()
  end,
}


end
