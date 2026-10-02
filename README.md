# Warlock — skrypty Mudletowe

Zestaw skryptów do polskiego MUD-a **Warlock**, trzymany w plikach i pod gitem,
ładowany do Mudleta jedną linijką. Zamiast klikać w edytorze Mudleta (Alt+E)
i eksportować XML-e, edytujesz pliki `.lua` i wpisujesz w grze `reload`.

Testowane pod **Mudlet 4.19.1**, profil `Warlock`.

---

## Szybki start

> Pierwszy raz? Weź **`MANUAL.md`** — to samo, ale krok po kroku, z opisem
> każdego kliknięcia i co robić, gdy coś nie zadziała.

1. Mudlet → **Alt+E** → **Ctrl+3** (sekcja Scripts) → **Add Item**, nazwa `wl-bootstrap`.
2. Wklej treść z sekcji [Bootstrap](#bootstrap) na końcu tego pliku, **Ctrl+S**, potem **Ctrl+Shift+S**.
3. W oknie gry wpisz `wl` — powinno wypisać status.

Bootstrap wkleja się **raz**. Potem wszystko robisz w plikach + `reload`.

### Komendy w grze

| komenda | co robi |
|---|---|
| `reload` (albo `wlreload`) | przeładowuje cały zestaw (sprząta stare, ładuje od nowa) |
| `wl` | status: ile czego się załadowało, które gałęzie są włączone |
| `wl konflikty` | wypisuje kolizje wewnątrz starego zestawu (te same skróty klawiszowe, te same aliasy) |
| `wl baza` | które tabele są otwarte, na jakim silniku, ile mają wierszy |
| `wl baza test` | pełny obieg zapis / odczyt / nadpisanie / usunięcie na tabeli roboczej |
| `wl bloki` | co nasłuchuje na wieloliniowe bloki i w jakim jest stanie |
| `zielnik` | zielnik: lista, `zielnik [słowo]`, `zielnik ? [nr]`, `zielnik gdzie [nr]`, `zielnik nazwa [nr] = [X]` (skrót `zielnik [nr] = [X]`), `zielnik auto zawsze/nowe/nie` (`modules/zielnik.lua`) |
| `wl zielnik` | stan zielnika: baza, liczniki, tryb auto, czy stary skrypt z profilu śpi |
| `sloiki` | słoiki na zioła: `sloiki regula [gatunek] = [słoik]`, `sloiki auto wl|wyl` (po znalezisku sam chowa do słoika z reguły), `sloiki przesyp [co] z [nr] do [nr]` (reszta, której docelowy nie przyjął, wraca do źródłowego), licznik zapełnienia (`modules/sloiki.lua`); `wl sloiki` — diagnostyka |
| `kalendarz` | kalendarz Orchii: zegar gry z czasu realnego, księżyc, pełnia z oknami kwiatu paproci (`modules/kalendarz.lua`); `wl kalendarz` — diagnostyka |
| `ob plecak`, `/oslo`, `/owor` | zawartość pojemnika jako rysunek plecaka, kategorie obok siebie (`modules/plecak.lua`); `wl plecak` — diagnostyka |
| `bossowie` | bossowie: spis, `bossowie [imię]` (karta), `bossowie dziennik`; alarm z ramką, gdy boss pojawi się w linii; dziennik zabić (`modules/bossowie.lua`, słownik `wiedza/bossowie.lua`); `wl bossowie` — diagnostyka |
| `lowiectwo`, `ctrl+L` | oprawianie ciał jedną komendą na raz (`wytnij X z ciala`) zamiast serii 25 komend z `/low`; wiedza „co wychodzi z gatunku” z pudłami ważnymi tylko do najbliższego awansu umiejętności (`modules/lowiectwo.lua`); `wl lowiectwo` — diagnostyka |

> **`reload` to nie to samo co `/reload`.** Ten z ukośnikiem należy do paczki
> `warlock_scripts` i woła `load_scripts(true)`, czyli przeładowuje **jej** pliki.
> Nasz alias to gołe `reload`, bez ukośnika — sprawdzone, że żaden ze 164
> wzorców aliasów starego zestawu go nie łapie. To istotne, bo Mudlet odpala
> **wszystkie** pasujące aliasy, a nie tylko pierwszy: gdyby nazwy się pokryły,
> jedno wpisanie robiłoby dwie różne rzeczy naraz.

---

## Układ katalogów

```
init.lua                  punkt wejścia — to jego ładuje bootstrap
modules/
  core.lua                rdzeń: rejestr ID, sprzątanie, mapowanie na API Mudleta,
                          aliasy sterujące, wykrywanie kolizji
  enabled.lua             lista Twoich nowych modułów  <-- tu dopisujesz nowe
  przyklad.lua            szablon nowego modułu (wyłączony)
  legacy/
    manifest.lua          które gałęzie starego zestawu ładować  (ręczny)
    init.lua              loader gałęzi                          (ręczny)
    index.lua             lista plików w kolejności ładowania    (generowany)
    conflicts.lua         spis wzorców legacy do kontroli kolizji(generowany)
    user/ warlock_scripts/ mudlet_builtin/                       (generowane)
legacy/
  warlock-indra.mpackage  oryginalny eksport z Mudleta, nietknięty
  stary-setup.xml         ten sam eksport, wypakowany  <-- źródło migracji
tools/
  migrate.py              generator modułów z XML-a
  tests/unit.lua          testy jednostkowe rdzenia
  tests/smoke.lua         pełne załadowanie na zaślepkach API
MANUAL.md                 instrukcja krok po kroku (dla użytkownika)
CLAUDE.md                 kontekst projektu i zasady pracy
MIGRACJA-UWAGI.md         lista uwag z migracji — do decyzji
MIGRACJA-RAPORT.md        statystyki migracji (generowany)
```

**Plików w `modules/legacy/user/`, `warlock_scripts/`, `mudlet_builtin/`,
`index.lua` i `conflicts.lua` nie edytuj ręcznie** — nadpisze je
`python tools/migrate.py`. Pliki `modules/legacy/init.lua` i `manifest.lua`
są ręczne i generator ich nie rusza.

---

## Jak działa przeładowanie bez duplikatów

Wszystko, co zestaw tworzy w Mudlecie, to obiekty **tymczasowe**
(`tempRegexTrigger`, `tempAlias`, `tempKey`, …). Każde takie wywołanie zwraca ID.

`init.lua` trzyma te ID w `wl.ids` — a `wl` żyje w `_G`, więc przeżywa ponowne
`dofile()`. Kolejność przy każdym załadowaniu:

1. jeśli `wl.cleanup` istnieje (czyli był już wcześniejszy przebieg) — ubija
   **wszystkie** ID z rejestru: `killTrigger`, `killAlias`, `killKey`,
   `killAnonymousEventHandler`,
2. rejestr jest czyszczony, licznik `wl.loadId` rośnie,
3. ładuje się rdzeń, potem gałęzie legacy, potem Twoje moduły,
4. leci podsumowanie.

Dzięki temu `reload` można wciskać ile się chce — liczba zarejestrowanych
rzeczy się nie zmienia. Jest na to test (`tools/tests/smoke.lua` ładuje zestaw
trzy razy i porównuje stany).

**Jedyny warunek:** rejestruj wszystko przez `wl.remember(...)` albo przez
`wl.trigger/alias/key/script`. Co zarejestrujesz z pominięciem rejestru, tego
sprzątanie nie znajdzie.

---

## Mapowanie XML Mudleta → Lua

Migracja jest wierna, nie „mniej więcej". Poniżej co na co się przekłada
i dlaczego akurat tak — sprawdzone w źródłach Mudleta 4.19.1
(`TTrigger.cpp`, `TAlias.cpp`, `TLuaInterpreterMudletObjects.cpp`).

| w Mudlecie | w Lua |
|---|---|
| trigger, 1 wzorzec typu *regex* | `tempRegexTrigger` |
| trigger, 1 wzorzec *substring* | `tempTrigger` |
| trigger, 1 wzorzec *begin of line* | `tempBeginOfLineTrigger` |
| trigger, 1 wzorzec *exact match* | `tempExactMatchTrigger` |
| trigger z >1 wzorcem lub z jakąkolwiek opcją | `tempComplexRegexTrigger` |
| pole *command* (trigger / alias / keybind) | `expandAlias(cmd)` przed kodem |
| alias | `tempAlias` |
| keybind | `tempKey(modyfikator, kod, kod_lua)` |
| skrypt | ciało uruchamiane raz przy ładowaniu |
| lista event handlerów skryptu | `registerAnonymousEventHandler(event, nazwa)` |
| element wyłączony (własny lub przez folder) | nie jest rejestrowany, zostaje w pliku z `active = false` |

### Cztery decyzje, które wymagały zajrzenia w źródła

**1. Wzorce jednego triggera SĄ rozbijane na osobne obiekty — z bramką po
numerze linii.** (Zmiana z 15.09.2026; wcześniejszy opis poniżej okazał się
błędny i kosztował trzy dni podwójnych wpisów `(zb)`.)

`TTrigger::match()` dla triggera nie-multiline robi `break` na **pierwszym**
pasującym wzorcu — trigger odpala się raz na linię. Gdyby rozbić wzorce na
osobne triggery bez zabezpieczenia, trigger „Gagi walki" (21 wzorców, kod
`deleteLine()`) skasowałby kilkanaście linii zamiast jednej. Do 15.09 rdzeń
budował więc jeden trigger przez wielokrotne `tempComplexRegexTrigger` z **tą
samą nazwą** (Mudlet dokłada wtedy wzorzec) i „ubijał poprzednie ID po każdym
kroku". To nie działało, z dwóch powodów widocznych w źródłach 4.19.1
(`TLuaInterpreterMudletObjects.cpp`, `TriggerUnit.cpp`):

- `tempComplexRegexTrigger` z istniejącą nazwą **kopiuje** wzorce starego
  obiektu, dokleja nowy i tworzy **nowy** `TTrigger`; stary zostaje żywy;
- `killTrigger(x)` szuka **po nazwie** (`TriggerUnit::killTrigger(const
  QString&)` → `mLookupTable`). Zwykłe temp-triggery mają nazwę równą numerowi
  ID, dlatego `killTrigger(tostring(id))` działa. Obiekt złożony nazywa się jak
  pierwszy argument (`wl#1:/nowe/zabicie`), więc `killTrigger("12345")` nie
  znajduje **niczego** i po cichu zwraca `false`.

Skutek: trigger `zabicie` (dwa wzorce) żył jako dwa obiekty — `{Zabiles}`
i `{Zabiles, X zabil}` — i każde „Zabiles" odpalało podpowiedź dwa razy.
`wl.cleanup` przy `reload` też ich nie ubijał (ten sam błąd), więc z każdym
przeładowaniem dochodziły dwa kolejne.

Teraz każdy wzorzec dostaje **własny obiekt z unikalną nazwą**
(`wl#3:/ścieżka#2`), do rejestru `wl.ids` idzie **nazwa** (tego chce
`killTrigger`), a kod jest owinięty w bramkę po `getLineNumber()` **i treści
linii** (`line`): gdy kilka wzorców trafi w tę samą linię, kod wykonuje się
raz — tak jak w Mudlecie. Sam numer nie wystarcza: po `deleteLine()` następna
linia gry dostaje ten sam numer (`TBuffer::translateToPlainText` liczy od
`lineBuffer.size()-1`, a bufor jest po skasowaniu o linię krótszy) i bramka
po numerze pomijała ją — tak plecak gubił „Oprocz tego wewnatrz zauwazasz
pojemniki: …" zaraz po skasowanej „Dodatkowo w srodku widzisz …" (20.09.2026).
Przy rejestracji rdzeń dodatkowo sprząta osierocone obiekty ze starego
nazewnictwa (`wl#k:/ścieżka` dla k ≤ bieżące załadowanie), więc po jednym
`reload` sesja Mudleta jest czysta bez restartu. Triggery `multiline` (AND
między wzorcami) nie dają się tak rozbić — w legacy nie ma żadnego; gdyby
się pojawił, rdzeń ostrzega.

Zaślepki w `tools/tests/smoke.lua` i `tools/tests/unit.lua` odwzorowują od
15.09 prawdziwy kontrakt (nazwa, nie ID) — wcześniej modelowały „kill po ID"
i przez to przepuszczały ten wyciek. Smoke pilnuje teraz, żeby każda nazwa
triggera żyła dokładnie raz.

**Sieroty po starym kodzie.** Zmierzone na siedmiu przeładowaniach 15.09:
dwa obiekty z załadowań #1 i #2 przeżyły każde sprzątanie. Powód
(`TriggerUnit::removeTriggerRootNode`): dla triggera tymczasowego Mudlet robi
`mLookupTable.remove(nazwa)` — usuwa **wszystkie** wpisy o tej nazwie. Gdy
zginął nowszy z dwu obiektów o wspólnej nazwie, wpis starszego też zniknął;
starszy dalej siedzi w liście triggerów i odpala, ale nie ma już nazwy, pod
którą `killTrigger`/`disableTrigger` mogłyby go znaleźć. Z Lua nie da się go
ubić — znika z restartem Mudleta. Nowy kod (unikalne nazwy) sierot nie tworzy.

**2. `expandAlias`, nie `send`.**
Pole *command* w Mudlecie to `Host::send(cmd, true, false)` — z rozwijaniem
aliasów. Lua-owe `send()` woła `Host::send(cmd, true, true)`, czyli **bez**
rozwijania. Różnica jest realna: trigger `kosztownosci` ma w komendzie `/zsk`,
czyli własny alias. Przez `send()` poszłoby do gry dosłowne `/zsk`.
`expandAlias(cmd)` to bajt w bajt to samo wywołanie co pole *command*.

**3. Wzorce dosłowne w ścieżce złożonej idą na PCRE.**
`tempComplexRegexTrigger` obsługuje tylko PCRE, więc gdy trigger łączy wzorce
różnych typów, dosłowne są escapowane: `substring "a.b"` → `a\.b`,
*begin* → `^a\.b`, *exact* → `^a\.b$`. Mudlet kompiluje wzorce z
`PCRE_UTF8|PCRE_UCP` i bez `PCRE_MULTILINE`, więc `^`/`$` znaczą początek
i koniec linii, a bajty UTF-8 zostają nieescapowane. Zawartość `matches[1]`
jest identyczna jak w oryginale (odpowiednio: wzorzec / wzorzec / cała linia —
zgodnie z `processSubstringMatch`, `processBeginOfLine`, `processExactMatch`).
Trigger z jednym wzorcem dosłownym i bez opcji idzie natywną funkcją, bez konwersji.

**4. Triggery-dzieci mają strażnika warunku rodzica.**
W Mudlecie zagnieżdżony trigger jest sprawdzany tylko wtedy, gdy rodzic dopasował
się do **tej samej linii** (`TTrigger::match`: `if (conditionMet || mPatterns.empty())
for (auto trigger : *mpMyChildrenList)`). Wzorce w obrębie rodzica łączy OR,
kolejne poziomy zagnieżdżenia AND. Temp-triggery są płaskie, więc rdzeń sprawdza
ten warunek w kodzie (`chainGuard`) — wzorce dosłowne zwykłym `string.find`,
regexy przez `rex_pcre` (Mudlet ładuje ten moduł przy starcie).

---

## Przełączenie z paczki Mudleta na pliki

**W `modules/legacy/manifest.lua` domyślnie wszystko jest wyłączone.** To celowe:
Twój profil nadal ma te triggery i aliasy zainstalowane, a Mudlet odpala każdy
pasujący trigger i każdy pasujący alias — więc włączenie gałęzi bez wcześniejszego
usunięcia jej z profilu oznacza podwójne odpalanie i podwójnie wysyłane komendy.

Kolejność dla gałęzi, którą chcesz przenieść (na przykładzie `user`):

1. Zrób kopię profilu — Mudlet: **Games → Warlock → prawym → Export/Backup**,
   albo po prostu skopiuj katalog `~/.config/mudlet/profiles/Warlock`.
2. Alt+E → usuń z profilu elementy tej gałęzi.
3. W `modules/legacy/manifest.lua` ustaw `user = true`.
4. W grze: `reload`, potem `wl` — sprawdź, czy liczby się zgadzają.

Zanim to zrobisz, przeczytaj `MIGRACJA-UWAGI.md` — punkt **A1** opisuje, że
w profilu **cały zestaw jest dziś zduplikowany** i wszystko odpala się dwa razy.
To warto rozstrzygnąć jako pierwsze.

---

## Dodawanie nowych rzeczy

Nowe moduły idą do `modules/` i **nie mieszają się z legacy** — pliki
w `modules/legacy/` są generowane i zostaną nadpisane.

1. Skopiuj `modules/przyklad.lua` na własną nazwę.
2. Dopisz nazwę pliku do listy w `modules/enabled.lua`.
3. `reload`.

Moduł to plik zwracający funkcję przyjmującą `wl`:

```lua
return function(wl)
  local spec = {
    path = "nowe/moj_modul/cos", name = "cos", active = true,
    patterns = { { "regex", "^Cos sie stalo\\.$" } },
    code = function() wl.info("stalo sie") end,
  }
  if wl.checkConflicts(spec) then
    wl.trigger(spec)
  end
end
```

### Kontrola kolizji ze starym zestawem

`wl.checkConflicts(spec)` porównuje to, co chcesz zarejestrować, ze spisem
całego starego zestawu (`modules/legacy/conflicts.lua`, generowany razem
z modułami) i wypisuje ostrzeżenie, gdy:

- alias ma **identyczny wzorzec** jak alias legacy,
- trigger ma **identyczny wzorzec** (tego samego typu) jak trigger legacy,
- keybind zajmuje **ten sam skrót** (kod klawisza + modyfikator).

Zwraca `true`, gdy czysto. Sprawdzanie działa też dla gałęzi wyłączonych
w manifeście — bo one nadal siedzą w profilu Mudleta i nadal odpalają.

**Podawaj `sample`.** Porównanie samych wzorców nie wykryje, że nowy
`^/z (.+)$` gryzie się ze starym `^/z (.*)` — bo to różne napisy. Gdy dopiszesz
`sample` (przykładowa komenda dla aliasu, przykładowa linia z gry dla triggera),
rdzeń sprawdzi dodatkowo, czy **którykolwiek** wzorzec legacy złapałby ten sam
tekst; regexy idą przez `rex_pcre`, czyli ten sam silnik co w Mudlecie:

```lua
wl.checkConflicts{ regex = "^/zbierz$", sample = "/zbierz" }
wl.checkConflicts{ patterns = { { "regex", "^Zabiles (.+)\\.$" } },
                   sample = "Zabiles kobolda." }
```

Ten drugi przykład od razu pokaże, że linię łapią już triggery `kosztownosci`.

Zajęte skróty warto znać z góry: **F1, F2, F5, F6, F8, F12** oraz większość
kombinacji z **Ctrl/Alt + cyfra** należy do `warlock_scripts` i do Twoich
keybindów. `wl konflikty` pokazuje aktualny stan.

---

## Warstwy wspólne (`modules/wspolne/`)

Trzy moduły, na których stoją kolejne skrypty. Ładują się jako pierwsze
(`modules/enabled.lua`) i same nie robią w grze nic poza trzema komendami
diagnostycznymi z tabeli wyżej.

### `wl.txt` — tekst (`wspolne/narzedzia.lua`)

| funkcja | co robi |
|---|---|
| `trim(s)` | obcina białe znaki; `trim(nil)` zwraca `""`, nie wywala się |
| `stripAnsi(s)` | zdejmuje kody kolorów ANSI (sekwencje SGR) |
| `stripTags(s)` | zdejmuje znaczniki Mudleta (`<red>`) |
| `nbsp(s)` | twarda spacja (U+00A0) → zwykła |
| `squeeze(s)` | ciągi białych znaków → pojedyncza spacja |
| `clean(s)` | do **parsowania**: tagi + ANSI + NBSP + obcięte brzegi. Odstępy w środku zostają — kolumny z `ocen` mogą być potrzebne |
| `ascii(s)` | polskie znaki → ASCII, **obie** wielkości liter |
| `male(s)` | małe litery z zachowaniem ogonków (do wyświetlania) |
| `norm(s)` | do **porównywania**: `clean` + ASCII + małe + pojedyncze spacje. To jest klucz do bazy, nie tekst do pokazania |
| `pusta(s)` | czy linia jest pusta po oczyszczeniu |
| `split(s, sep)` | dzieli po dosłownym separatorze, każdy kawałek przez `trim`, puste pomija |

Uwaga na `norm`: stare kopie `normPL` wołały `:lower()` **przed** podmianą
`ą`→`a`, a `string.lower` w Lua 5.1 działa bajtowo i nie rusza UTF-8 — przez co
wielkie polskie litery przechodziły przez całą normalizację nietknięte. Tutaj
kolejność jest odwrotna.

### `wl.baza` — trwały zapis (`wspolne/baza.lua`)

```lua
local zbroje = wl.baza.otworz{
  nazwa  = "zbrojownia",                  -- plik Database_zbrojownia.db w profilu
  tabela = "sztuki",
  pola   = { nazwa = "", rodzaj = "", opis = "", kiedy = wl.baza.CZAS },
  klucz  = { "nazwa" },                   -- po czym nadpisywać
  indeks = { "rodzaj" },
}

zbroje:zapisz{ nazwa = "miecz dlugi", rodzaj = "bron", opis = "ostry" }
local m = zbroje:jeden{ nazwa = "miecz dlugi" }
for _, x in ipairs(zbroje:znajdz{ rodzaj = "bron" }) do ... end
```

Typ kolumny bierze się z wartości domyślnej: `""` to tekst, `0` to liczba,
`wl.baza.CZAS` to znacznik czasu wypełniany przez bazę.

- `:dodaj(rek)` — zawsze nowy wiersz (logi zdarzeń),
- `:zapisz(rek)` — wstaw albo nadpisz wg `klucz` (katalogi),
- `:znajdz(kryt)`, `:jeden(kryt)`, `:wszystko()`, `:ile(kryt)`, `:usun(kryt)` —
  kryteria to zwykła tablica `{ kolumna = wartość }` łączona przez AND,
- `h.arkusz` — furtka do pełnego API `db:` (np. `db:fetch_sql` do raportów).

**Dwa silniki, jedno API.** W Mudlecie warstwa chodzi na sqlite. Gdy globalnego
`db` nie ma (czyli w `tools/tests/`), sama przechodzi na magazyn w pamięci —
dzięki temu moduły zbudowane na niej dają się testować bez Mudleta.
`wl.baza.silnik()` mówi, który jest aktywny.

### `wl.blok` — wieloliniowe bloki (`wspolne/bloki.lua`)

```lua
wl.blok.nasluchuj{
  nazwa  = "ocen",
  od     = { "begin", "Oceniasz" },     -- musi być wzorcem Mudleta: to staje się triggerem
  probka = "Oceniasz miecz dlugi.",     -- do kontroli kolizji — podawaj zawsze
  koniec = "pusta",                     -- domyślnie: pusta linia
  limit  = 60,                          -- bezpiecznik
  gotowe = function(linie, powod)       -- powod: "koniec" albo "limit"
    ...
  end,
}
```

Pozostałe pola: `zStartem` (czy linia otwierająca wchodzi do bloku, domyślnie
tak), `zKoncem` (czy zamykająca, domyślnie nie), `surowe` (nie czyścić linii),
`restart` (ponowne trafienie wzorca startu zaczyna blok od nowa).

Wzorzec `od`/`koniec` może być wzorcem Mudleta (`{ "regex", ... }`), napisem
`"pusta"`, albo zwykłą funkcją `function(linia) return ... end`.

Moduł dzieli się na dwie części: `wl.blok.zbieracz{...}` to **czysta maszyna
stanów** — karmi się ją linia po linii przez `:linia(tekst)`, nie dotyka
Mudleta i to ona jest testowana. `wl.blok.nasluchuj{...}` tylko rejestruje
trigger startowy i na czas bloku dokłada tymczasowy trigger łapiący każdą linię.
Blok, który się nie domknie, zamyka się sam po `limit` liniach z powodem
`"limit"` — zamiast zbierać bez końca.

### `wl.widok` — zwój (`wiedza/widok.lua`)

Wszystko, co zestaw rysuje w oknie gry (karta przedmiotu, listy `zb`,
`indra-pomoc`, `wl alarmy`, `wl magia`, `wl najemnik`, `wl walka`), przechodzi
przez te klocki. Od 15.09.2026 ramka to **iluminowany zwój**: pergamin
z rolkami rysowanymi przestrzennie, tytuł w kolczudze `><><`, miecz
`o==[]::::>` pod nagłówkiem (jego sztych wskazuje podpis), suma jako klinga
`--==<  >==--`, romb na zamknięcie. Wszystko w czystym ASCII poza paskami:

```
   .--.__________________________________________________________.--.
  (    \                                                        /    )
   `--'|       ><><><><   Z B R O J O W N I A   ><><><><        |`--'
       | o==[]:::::::::::::::::::::::::::::::::::>  6 przedmiotow |
       |                                                         |
       |   Wywazenie        przyzwoicie wywazony   6/14   ██████░ |
       |                  --==<  suma 10  >==--                  |
       |   . . . . . . . . . . . . . . . . . . . . . . . . . .   |
       |                            ◆                            |
   .--.|_________________________________________________________|.--.
  (    /                                                        \    )
   `--'                                                          `--'
```

```lua
local W = wl.widok
W.naglowek("TYTUL", "podpis")             -- rolki, tytuł w kolczudze, miecz
W.wiersz("etykieta", "wartosc", kolor)    -- 16 znaków etykiety + wartość
W.wierszOceny("stan", "dobry", 7, 10)     -- słowo gry, liczba, pasek
W.ozdobnik("suma 11")                     -- klinga  --==<  suma 11  >==--
W.srodkiem(tresc, dl, kolor)              -- wyśrodkowana linia
W.przegroda()  W.pusta()  W.akapit(tekst)
W.linia(trescZKolorami, dlugoscWidoczna)  -- gdy składasz wiersz sam
W.stopka()                                -- romb i dolne rolki
```

Dlaczego kolczuga i klinga nie psują kolorów: parser `cecho` (GUIUtils.lua,
`_Echos.Patterns.Color`) uznaje za znacznik tylko `<` + `[a-zA-Z0-9_,:]+` +
`>` — **bez spacji**. `<   Z B R O J O W N I A   >` ani `<  suma 11  >` nim
nie są, a `<>` z `><><` też nie. Ornament, który miałby w środku samo słowo
bez spacji (`<suma>`), już by przeszedł — dlatego klinga ma podwójne spacje.

Zasady, których trzeba się trzymać:

- **Treść zawsze przez `W.linia`**, nie gołym `cecho` między nagłówkiem
  a stopką — inaczej wyjeżdża poza boki zwoju.
- **Szerokość kolumn licz od `W.WNETRZE`** (treść), nie od `W.SZEROKOSC`
  (cały rysunek z rolkami). Długości mierz `W.dlugosc()`, nie `#`.
- **Kolory z palety `W.K`** (`W.k("etykieta")` daje `"<dark_khaki>"`):
  `rama`, `atrament`, `tytul`, `ozdoba`, `podpis`, `etykieta`, `wartosc`,
  `drugoplan`, `akcent`, `komenda`, `dobrze`, `zle`, `uwaga`. Zmiana klimatu
  to zmiana tej tabeli. Kolory **oceny** (czerwień→zieleń) są poza paletą,
  bo niosą znaczenie. Nazwy kolorów muszą istnieć w `color_table` Mudleta
  (`GUIUtils.lua`) — `dark_red` tam nie ma, krwista czerwień to `firebrick`.
- `W.rozstrzel("WALKA")` → `W A L K A` tylko dla krótkich tytułów
  WERSALIKAMI; nazwy przedmiotów i mobów zostają jak są.

#### Drugi motyw: karta zielnika (`W.karta`)

Zielnik (15.09.2026) rysuje się na **karcie z zielnika**, nie na zwoju:
gałązka z liśćmi po obu stronach (liście co dwa wiersze, na przemian),
pnącze u góry i u dołu, kwiat `\|/ --*-- /|\` na zamknięcie, paleta zieleni.
Treść ma tę samą szerokość (`W.WNETRZE`) i te same funkcje, tylko pod
`W.karta.*` i z paletą `W.KZ` / `W.kz("gatunek")`:

```
    __      __      __      __      __      __      __      __      __      __      __
  _/  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \_
       \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/
   \|              .~*~.   Z I E L N I K   .~*~.              37 ziol, 37 nazwanych   |/
    |                                                                                 |
    |/  ##  znalezione jako                 gatunek                  cena     ile    \|
    |     . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . . .       |
   \|    1  rozowo-czerwony grzbiecisty kw… Amarylis                 38s      x1      |/
    |    2  brazowoszary wloknisty korzen   Aralia wysoka            7s15m    x3      |
    |/                                      \|/                                      \|
    |                                      --*--                                      |
   \|                                       /|\                                       |/
    __      __      __      __      __      __      __      __      __      __      __
  _/  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \__  /  \_
       \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/    \__/
```

Obie ramki są zbudowane z jednej **rodziny** funkcji treści (`rodzina(linia,
paleta)` w `widok.lua`): `pusta`, `srodkiem`, `przegroda`, `ozdobnik`,
`wiersz`, `wierszOceny`, `akapit` różnią się tylko tym, której funkcji
`linia` oddają złożony wiersz i z której palety biorą kolory. Zwój dostaje
je pod `W.*` jak dotąd, karta pod `W.karta.*`. Trzeci motyw to kolejne
wywołanie `rodzina(...)` plus własny `naglowek` i `stopka` — nic więcej.

#### Trzeci motyw: tablica bossów (`W.tablica`)

Bossowie (16.09.2026) rysują się na **tablicy zawieszonej na łańcuchach**
między dwiema żelaznymi belkami: ogniwa `()` / `)(` zmieniają się co wiersz,
tytuł stoi w kolcach `/\/\/\` zamiast w kolczudze, miecz pod nagłówkiem jak
w zwoju, zamknięcie `>-x-<`. Paleta `W.KB` / `W.kb("tytul")`: żelazo
(`dim_grey`, `slate_grey`) i krew (`indian_red`, `firebrick`, `maroon`).
Wiersz ma 90 znaków (belki od kol. 4 do 90, ogniwa pod ich końcami), treść
tę samą szerokość `W.WNETRZE`. Wiersz tytułu i wiersz miecza są od tej
zmiany wspólne dla zwoju i tablicy (`trescTytulu(K, tytul, ogniwo)`,
`trescMiecza(K, podpis)` w `widok.lua`) — zwój dostał je bez zmiany wyglądu.

```
   ._____________________________________________________________________________________.
   |_____________________________________________________________________________________|
     ()                  /\/\/\/\/\/\   B O S S O W I E   /\/\/\/\/\/\                  ()
     )(   o==[]::::::::::::::::::::::::::::::::::::::::::::::::::::::>  14 w slowniku   )(
     ()                                                                                 ()
     )(   boss                                domena / obszar               zab kiedy   )(
     ()   Wielki potezny minotaur             Aer_morkir / Ruiny            2x  16.09   ()
     )(                                      >-x-<                                      )(
   ._____________________________________________________________________________________.
   |_____________________________________________________________________________________|
```

---

## Regeneracja modułów z XML-a

Gdyby trzeba było powtórzyć migrację (np. po nowym eksporcie z Mudleta):

```
python tools/migrate.py
```

Czyta `legacy/stary-setup.xml`, nadpisuje `modules/legacy/{user,warlock_scripts,
mudlet_builtin}/`, `index.lua`, `conflicts.lua` oraz `MIGRACJA-RAPORT.md`.

Jeśli w `PATH` (albo w zmiennej `LUAC`) jest `luac5.1`, generator sprawdza
składnię każdego ciała funkcji. Elementy z błędem składni w oryginale **nie są
poprawiane** — trafiają do pola `brokenCode` jako tekst, żeby jeden zepsuty
element nie wywalił całego pliku modułu; runtime zgłosi błąd przy rejestracji,
tak samo jak zrobiłby Mudlet.

## Testy

```
lua5.1 tools/tests/unit.lua              # rdzen
lua5.1 tools/tests/wspolne.lua           # warstwy wspolne
lua5.1 tools/tests/ocen.lua              # rozbior "ocen" na tekscie z ekranu
lua5.1 tools/tests/zbrojownia.lua        # log -> baza -> wyszukiwarka
lua5.1 tools/tests/zielnik.lua           # slownik ziol (51 opisow z gry), obieg znaleziska
lua5.1 tools/tests/kalendarz.lua         # zegar gry, ksiezyc, okna kwiatu paproci
lua5.1 tools/tests/sloiki.lua            # sloiki: reguly, auto-chowanie, przesyp, licznik
lua5.1 tools/tests/lowiectwo.lua         # lowiectwo: kolejnosc prob wg umiejetnosci, obieg na liniach z gry
lua5.1 tools/tests/kolory.lua            # kolory walki: cztery osie, jedna skala sily, zywiolaki broni
lua5.1 tools/tests/wzorce.lua            # same wzorce triggerow na liniach z gry
lua5.1 tools/tests/smoke.lua [katalog]   # pelne zaladowanie x3
luac5.1 -p init.lua modules/**/*.lua     # sama skladnia
# pelna lista (22 zestawy) i aktualne liczby asercji: CLAUDE.md, sekcja "Testy"
```

Testy używają zaślepek API Mudleta odwzorowujących kontrakt z wersji 4.19.1
(m.in. to, że `killKey` bierze **nazwę**, a temp-keye Mudlet nazywa numerem ID,
oraz że `tempComplexRegexTrigger` włącza podświetlanie tylko gdy **oba**
argumenty kolorów są stringami).

`tools/tests/zaslepka_db.lua` odwzorowuje **kontrakt** warstwy `db:`, przepisany
z `mudlet-lua/lua/DB.lua` wersji 4.19.1 — razem z pułapkami, na które da się
rozbić: `db:fetch` robi `if query then` (a pusta tablica w Lua jest prawdziwa),
`db:AND()` bez argumentów zwraca `"()"`, `db:fetch_sql` na błędzie składni
zwraca **`nil` po cichu**, `db:update` i `db:delete` wymagają `_row_id`,
a wiersze z `fetch` to kopie. Dzięki temu `wl.baza.samosprawdzenie()` chodzi
w testach dwa razy: na silniku pamięciowym i na tej zaślepce.

Powstała po tym, jak `wl.baza` przeszła komplet testów na pamięci i wywróciła
się w grze na sqlite. Morał: zaślepka ma odwzorowywać cudzy kontrakt, nie
wygodę własnego kodu.

Czego zaślepki **nie** odwzorowują: `rex_pcre` (wzorce regex działają dopiero
w Mudlecie) ani prawdziwego sqlite. Tę ostatnią ścieżkę weryfikuje `wl baza test`
w grze — ten sam zestaw kroków, trzeci silnik.

---

## Bootstrap

Do wklejenia **raz** w Mudlecie: **Alt+E → Scripts → Add Item**, nazwa
`wl-bootstrap`, treść poniżej, potem **Save**.

```lua
-- Bootstrap zestawu Warlock-scripts.
-- Jedyne zadanie: wskazać katalog repozytorium i załadować init.lua.
-- Wszystko inne dzieje się w plikach na dysku.

local WL_ROOT = "e:/programy/Warlock-scripts"

function wl_bootstrap()
  local entry = WL_ROOT .. "/init.lua"

  local f = io.open(entry, "r")
  if not f then
    cecho("\n<red>[wl] nie znalazlem " .. entry ..
          " - sprawdz sciezke WL_ROOT w skrypcie wl-bootstrap.<reset>\n")
    return
  end
  f:close()

  local chunk, err = loadfile(entry)
  if not chunk then
    cecho("\n<red>[wl] blad skladni w init.lua:<reset>\n" .. tostring(err) .. "\n")
    return
  end

  local ok, err2 = pcall(chunk)
  if not ok then
    cecho("\n<red>[wl] blad przy ladowaniu:<reset>\n" .. tostring(err2) .. "\n")
  end
end

wl_bootstrap()
```

Skrypt Mudleta wykonuje się przy zapisie i przy starcie profilu, więc zestaw
ładuje się sam po każdym uruchomieniu Mudleta. W trakcie gry przeładowujesz
go aliasem `reload` — bootstrapa nie trzeba już dotykać.
