# Raport migracji (wygenerowany przez tools/migrate.py)

Zrodlo: `legacy/stary-setup.xml`


## Co znaleziono

| galaz | rodzaj | wszystkich | aktywnych |
|---|---|---:|---:|
| mudlet_builtin | alias | 8 | 8 |
| mudlet_builtin | script | 7 | 7 |
| user | alias | 50 | 50 |
| user | key | 19 | 19 |
| user | script | 18 | 11 |
| user | trigger | 24 | 13 |
| warlock_scripts | alias | 49 | 49 |
| warlock_scripts | key | 39 | 39 |
| warlock_scripts | script | 2 | 1 |
| warlock_scripts | trigger | 170 | 91 |


## Pominiete duplikaty

Folder importu profilu Mudleta zawieral kopie bajt-w-bajt identyczne z elementami spoza niego. Kazdy taki element wystepuje w repo **raz**; ponizej lista pominietych kopii (275 szt.).

* alias: 57
* key: 39
* script: 9
* trigger: 170


## Elementy z bledem skladni w oryginale

Kod przepisany 1:1, BEZ poprawek. Runtime zglosi blad przy probie rejestracji (tak samo jak Mudlet).

* `/2026-02-21#20-32-00/leczenie najma kolory`
