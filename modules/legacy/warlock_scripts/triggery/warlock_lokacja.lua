-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Lokacja/Opis
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Lokacja/Opis/ciemno_nie_widac",
  name = "ciemno_nie_widac",
  active = true,
  patterns = {
    { "substring", "Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz." },
  },
  code = function()
trigger_ciemno_nie_widac_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Lokacja/Wyjscia/widoczne_wyjscia",
  name = "widoczne_wyjscia",
  active = true,
  patterns = {
    { "regex",    "^Sa tutaj (.+) widoczne wyjscia: (.+)\\.$" },
    { "regex",    "^Jest tutaj (.+) widoczne wyjscie: (.+)\\.$" },
    { "regex",    "^Jest tutaj (.+) widocznych wyjsc: (.+)\\.$" },
    { "regex",    "^(Jedyne) widoczne wyjscie to: (.+)\\.$" },
    { "regex",    "^(Zdaje ci sie) ze mozna by stad wyjsc gdzies na (.+)\\.$" },
    { "regex",    "^Zdaje ci sie ze (jedyne) wyjscie stad to (.+)\\.$" },
    { "regex",    "^Wedrujac po gorach zauwazasz, ze (jedyne widoczne wyjscia) stad prowadza na (.+)\\.$" },
  },
  code = function()
trigger_widoczne_wyjscia_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Lokacja/Wyjscia/ciemno_brak_wyjsc",
  name = "ciemno_brak_wyjsc",
  active = true,
  patterns = {
    { "exact",    "Wyjsc chyba bedziesz musial szukac po omacku." },
    { "exact",    "Zdaje ci sie ze nie ma stad wyjscia." },
  },
  code = function()
trigger_ciemno_brak_wyjsc_func()
  end,
}


end
