-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Ekwipunek
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Ekwipunek/ocena_broni",
  name = "ocena_broni",
  active = true,
  patterns = {
    { "regex",    "^Jest (on|ona) (.*) i (.*), dodatkowo (.*) nadaje sie do parowania ciosow, a jej konstrukcja sprawia, ze (.*) nadaje sie do zadawania trafien krytycznych i wydaje ci sie ze mozna (nim|nia) (.*) wyprowadzac ataki." },
  },
  highlight  = { fg = "#ff0000", bg = "#ffff00" },
  code = function()
ocena_broni_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Ekwipunek/poziomy_zuzycia",
  name = "poziomy_zuzycia",
  active = true,
  patterns = {
    { "regex",    "^Wyglada na to, ze (.* ci (.*)|(.*))$" },
  },
  code = function()
poziom_zuzycia_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Ekwipunek/ekwipunek",
  name = "ekwipunek",
  active = true,
  patterns = {
    { "begin",    "Masz na sobie" },
    { "begin",    "Masz przy sobie" },
    { "regex",    "^Trzyma(sz|) (oburacz|)" },
  },
  code = function()
trigger_ekwipunek_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Ekwipunek/plecaki",
  name = "plecaki",
  active = true,
  patterns = {
    { "regex",    "plecak zawiera(.+)" },
    { "regex",    "sakwa zawiera(.+)" },
    { "regex",    "torba zawiera(.+)" },
    { "regex",    "szkatulka zawiera(.+)" },
  },
  code = function()
wyswietlZawartoscPlecaka(matches[2])
  end,
}


end
