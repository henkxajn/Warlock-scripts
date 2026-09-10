-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Skrzynie",
  name = "Skrzynie",
  active = true,
  patterns = {
    { "regex",    "^(.+) zawiera(ja|) nastepujace (bronie|zbroje|jedzenie|przedmioty|ziola|pojemniki|mikstury|kosztownosci): " },
    { "regex",    "^(Ponadto|Dodatkowo w srodku|Oprocz tego wewnatrz|We wnetrzu) (zauwazasz|dostrzegasz|widzisz|spostrzegasz tez) (bronie|zbroje|jedzenie|przedmioty|ziola|pojemniki|mikstury|kosztownosci): " },
    { "regex",    "^(Dodatkowo polozone|Ponadto na (nim|niej)|Oprocz tego na wierzchu) (zauwazasz|dostrzegasz|widzisz|spostrzegasz) (bronie|zbroje|jedzenie|przedmioty|ziola|pojemniki|mikstury|kosztownosci): " },
    { "regex",    "^Na (.+) leza nastepujace (bronie|zbroje|jedzenie|przedmioty|ziola|pojemniki|mikstury|kosztownosci): " },
    { "regex",    "^We wnetrzu spostrzegasz (bronie|zbroje|jedzenie|przedmioty|ziola|pojemniki|mikstury|kosztownosci):" },
  },
  code = function()
trigger_skrzynie_func()
  end,
}


end
