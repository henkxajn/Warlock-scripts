-- ---------------------------------------------------------------------------
-- modules/legacy/manifest.lua - co ze starego zestawu ma sie ladowac.
--
-- Ten plik jest PISANY RECZNIE (tools/migrate.py go nie nadpisuje).
--
-- DOMYSLNIE WSZYSTKO JEST WYLACZONE - i to jest celowe.
-- Twoj profil Mudleta nadal ma zainstalowane wszystkie te triggery, aliasy
-- i keybindy. Gdyby ten zestaw zarejestrowal je po raz drugi, kazda linia
-- odpalalaby oba komplety naraz (a aliasy wysylalyby komendy podwojnie).
--
-- Kolejnosc przelaczania jest opisana w README.md, sekcja "Przelaczenie
-- z paczki Mudleta na pliki". W skrocie: najpierw usun dana galaz z profilu
-- Mudleta (Alt+E), dopiero potem ustaw ponizej true i wpisz  wlreload.
-- ---------------------------------------------------------------------------

return {

  -- Twoje wlasne rzeczy: 24 triggery, 50 aliasow, 19 keybindow, 18 skryptow
  -- (Zielnik, Kalendarz, Gornik, Jubiler, Pojemniki, Lazik zielarz,
  --  TabletPanel, efekty, licznik pogrzebow, Geyser...).
  -- W profilu siedza w folderze "2026-02-21#20-32-00" oraz luzem.
  user = false,

  -- Paczka zewnetrzna warlock_scripts v2.1.19 (github.com/WarlockMud/mudlet-scripts):
  -- 170 triggerow, 49 aliasow, 39 keybindow. Ma wlasny auto-updater
  -- (/aktualizuj_skrypty), wiec wlaczenie tego = rozwidlenie paczki.
  -- Szczegoly i rekomendacja: MIGRACJA-UWAGI.md, uwaga nr 2.
  warlock_scripts = false,

  -- Paczki dostarczane razem z Mudletem (echo, run-lua-code,
  -- deleteOldProfiles, enable-accessibility, gui-drop). Mudlet instaluje je
  -- sam w kazdym profilu - wlaczenie tego prawie na pewno nie ma sensu,
  -- lezy tu tylko po to, zeby migracja byla kompletna.
  mudlet_builtin = false,

}
