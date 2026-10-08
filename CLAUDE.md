# CLAUDE.md — kontekst projektu

Skrypty Mudletowe do polskiego MUD-a **Warlock** (warlock.pl).
To miejsce robocze: tu powstają nowe skrypty i automatyzacje.

Instrukcja obsługi dla użytkownika: `MANUAL.md`.
Szczegóły techniczne i mapowanie XML→Lua: `README.md`.
Otwarte decyzje po migracji: `MIGRACJA-UWAGI.md`.
Wiedza o grze spoza logów (zrzuty wiki Warlocka, od użytkownika): `wiedza/` —
`wiedza/sprzet-wiki.md` (sprzęt: warstwy zbroi, sloty, przymiotniki generowane,
poświaty, tabela unikatów, statystyki typów broni); surowe zrzuty w `wiedza/zrodla/`.

---

## Postać i styl gry

Te informacje wpływają na to, które komunikaty gry są istotne i jakie formy
gramatyczne muszą łapać wzorce.

- **Elf** — postać **męska**. To ma realne znaczenie techniczne: Warlock
  odmienia komunikaty przez rodzaj (`Jestes zmeczony`, `ledwo zywy`,
  `Zabiles`, `Poczyniles postepy`). Przy pisaniu wzorców domyślnie celuj
  w formy **męskie**; jeśli wzorzec ma być uniwersalny (bo dotyczy też innych
  postaci w lokacji) — używaj grup typu `zmeczon(y|a)`, tak jak robi to stary
  zestaw w triggerze `moje_cudze_hp`.
  Uwaga przy czytaniu starego zestawu: triggery `KKondycja [n/14]`
  i `Zmeczenie Kobieta[n/10]` to warianty żeńskie — dla tej postaci **nigdy się
  nie odpalą** (to komunikaty w drugiej osobie, więc zawsze o graczu).
  Istotne są `Kondycja [n/14]` i `Zmeczenie [n/10]`.
- **Walka:** dwa miecze (styl dwuręczny/dual wield) + magia. Istotne komunikaty:
  ciosy, uniki, parowania, zastawy tarczą, obrażenia, rozbrojenie, równowaga.
- **Magia:** koncentracja, inkantacje, cooldowny, runy. Stary zestaw ma na to
  gałąź `Magia rzucanie` (koncentracja / dekoncentracja / „mozesz sie ponownie
  skoncentrowac").
- **Zawody:** zielarstwo (główne), alchemia, górnictwo, metalurgia — wszystkie
  w fazie nauki. Istniejące skrypty użytkownika, które ich dotyczą:
  `Zielnik nowy`, `Lazik zielarz 2B`, `Gornik`, `Jubiler`, `Pojemniki`,
  `Kalendarz najnowszy` (w `modules/legacy/user/scripts/`). Zielnik,
  Pojemniki, Kalendarz i Lazik mają już następców w `modules/` (usypiane
  przy ładowaniu; trwałe wyłączenie: `tools/profil_wylacz_przejete.py`).
- Postać ma **najemnika** (komendy `narozkaz ...`, `ocen najemnika`) i bywa
  w drużynie (szeregi, przechodzenie między nimi).

---

## Jak pracujemy

1. **Użytkownik wkleja surowy log z gry** — dokładny tekst, który wypisuje MUD.
   To jest źródło prawdy dla wzorców. Nie zgaduj brzmienia komunikatów;
   jeśli logu brakuje do czegoś, o co jest prośba — poproś o niego.
2. **Proaktywnie szukaj rzeczy do oskryptowania.** Użytkownik tego oczekuje:
   przy okazji analizy logów i istniejących skryptów zgłaszaj konkretne
   propozycje automatyzacji (co, na jakim komunikacie, jaki zysk).
   Propozycję przedstaw zwięźle i czekaj na decyzję, zanim zaczniesz pisać.
3. **Nowy skrypt = nowy plik w `modules/`** + wpis w `modules/enabled.lua`.
   Nigdy nie dopisuj nowych rzeczy do `modules/legacy/` — to jest generowane.
4. **Po zmianie użytkownik wpisuje w grze `reload`.** Powiedz mu to wprost,
   gdy coś zmienisz. Nie każ mu klikać w Alt+E — bootstrap wkleja się raz.
5. **Nie testujesz w Mudlecie.** Weryfikacja to `tools/tests/` na zaślepkach
   + `luac5.1 -p`. Mów wprost, co zostało zweryfikowane, a co nie.

---

## Twarde zasady

- **Profil Mudleta wolno Ci zmieniać samodzielnie** — decyzja użytkownika
  z 11.09.2026 (wcześniej obowiązywał zakaz zapisu w
  `C:\Users\Komputer\.config\mudlet\`). Użytkownik oczekuje, że **sam wykonasz
  zmianę**, a nie że wręczysz mu listę kliknięć do odklikania.
  Obowiązkowa procedura:

  1. **Sprawdź, czy Mudlet jest zamknięty** (`tasklist | grep -i mudlet`).
     Jeśli działa — nadpisze Twoją zmianę własnym zapisem przy wyjściu.
     Wtedy poproś o zamknięcie, zanim cokolwiek ruszysz.
  2. **Kopia zapasowa** katalogu profilu (pomiń zagnieżdżony `Warlock/` —
     ma 1,1 GB i nie zawiera zestawu) do
     `E:\programy\Warlock-profil-backup\<data>_<opis>\`. Potwierdź md5.
  3. **Edytuj chirurgicznie, nie przez przepisanie XML-a.** Nie serializuj
     drzewa od nowa (`ET.write`) — przerobi cały plik i diff zrobi się
     nie do sprawdzenia. Lokalizuj elementy przez `xml.parsers.expat`
     (`CurrentByteIndex` daje offset bajtowy tagu) skorelowany z `ET` po
     kolejności dokumentu, i podmieniaj same bajty atrybutu.
  4. **Najpierw tryb „plan"** — wypisz, co i w której linii by się zmieniło.
     Dopiero potem zapis.
  5. **Zapisz jako nowy plik** `current/RRRR-MM-DD#GG-MM-SS.xml` **oraz**
     nadpisz `current/autosave.xml` tą samą treścią. Mudlet wybiera przy
     starcie najnowszy plik z `current/`; zapisanie obu zdejmuje pytanie,
     czy sortuje po czasie, czy po nazwie. Starych zapisów nie ruszaj —
     to jest historia profilu.
  6. **Zweryfikuj** porównaniem element po elemencie ze starym plikiem: ile
     atrybutów się zmieniło, czy liczba elementów jest ta sama, i osobno —
     czy to, co miało **zostać włączone**, nadal ma `isActive="yes"`.

  Wyłączaj (`isActive="no"`), nie kasuj. Pomyłkę widać od razu i cofa się ją
  jednym przestawieniem flagi; skasowanego nie odzyskasz.
  Gotowy skrypt z tej operacji: `tools/profil_krok0.py`.
- **Zawartość `modules/legacy/` jest generowana** przez `tools/migrate.py`
  z `legacy/stary-setup.xml`. Ręczne są tylko dwa pliki:
  `modules/legacy/init.lua` i `modules/legacy/manifest.lua`.
- **Legacy jest 1:1.** Widzisz błąd w starym kodzie? Nie poprawiaj po cichu —
  dopisz uwagę do `MIGRACJA-UWAGI.md` (co / gdzie / dlaczego / propozycja)
  i poczekaj na decyzję.
- **Każda nowa rejestracja przechodzi przez `wl.remember(...)`** albo przez
  `wl.trigger/alias/key/script`. Inaczej `reload` po tym nie posprząta
  i zrobią się duplikaty.
- **Nową komendę gracza rejestruj przez `wl.komenda{...}`**, nie przez gołe
  `tempAlias`. Jedno wywołanie sprawdza kolizje, zakłada alias i dopisuje go do
  spisu, który wypisuje `indra-pomoc` — dzięki czemu spis nie może się rozjechać
  z rzeczywistością. Opis jest **obowiązkowy**; komenda bez opisu nie zostanie
  zarejestrowana. Argumenty pisz w nawiasach **kwadratowych** (`zb [słowo]`) —
  w `cecho` `<cokolwiek>` to znacznik koloru i zniknęłoby z ekranu bez śladu.
- **Alias nie może zajmować słowa, które gracz wpisuje w grze albo przy
  logowaniu.** Komenda nazwana `indra` (imię postaci) uniemożliwiła zalogowanie
  się do gry — Mudlet przepuszcza przez aliasy także to, co wpisujesz na ekranie
  logowania. `wl.checkConflicts` tego nie wyłapie: porównuje nas wyłącznie
  z innymi skryptami, nie wie nic o serwerze. Bezpieczne są przedrostki
  (`wl ...`) i nazwy z łącznikiem (`indra-pomoc`).
- **Każdy nowy wzorzec/alias/keybind sprawdzaj przez `wl.checkConflicts{...}`**
  — i podawaj `sample`, bo samo porównanie wzorców nie wykryje nakładania się
  (np. nowy `^/z (.+)$` vs stary `^/z (.*)`).
- **Kolizja blokuje tylko wtedy, gdy oba elementy COŚ ROBIĄ.** Dublowanie
  szkodzi tam, gdzie dwa triggery wysyłają komendę do gry albo zmieniają ten sam
  stan — wtedy gra dostaje polecenie dwa razy. Trigger, który tylko **czyta**
  linię i coś wypisuje (jak podpowiedź zbrojowni przy `Zabiles`), może spokojnie
  dzielić linię ze starym zestawem. Deklaruje się to **flagą w specyfikacji**:

  ```lua
  local spec = { path = "...", obserwator = true, patterns = {...} }
  if wl.checkConflicts(spec) then wl.trigger(spec) end   -- zwykły kształt
  ```

  `obserwator = true` nie wycisza sprawdzania — kolizje nadal są liczone, tylko
  trafiają do osobnego spisu (jedna linia w `wl`) zamiast na listę problemów.
  **Nie jest to furtka na „wyłącz ostrzeżenie, bo zawadza".** Jeśli element
  cokolwiek wysyła (`send`, `expandAlias`, zapis do wspólnego stanu) — nie jest
  obserwatorem i kolizja **ma** boleć. Nigdy nie obchodź tego przez ignorowanie
  wyniku `checkConflicts`.
- **Indeks kolizji bywa nieaktualny.** `modules/legacy/conflicts.lua` pochodzi
  z `legacy/stary-setup.xml` — eksportu sprzed migracji. Gdy w profilu coś
  zostanie wyłączone (jak w kroku 0 planu), indeks nadal uważa to za aktywne
  i blokuje nowe triggery bez powodu. Objaw: rejestracja odbita kolizją
  z czymś, co dawno nie działa. Lek: `python tools/odswiez_kolizje.py`
  (podgląd) i `... zapisz`. Liczy **skuteczną** aktywność: element × wszystkie
  foldery nad nim, bo Mudlet nie wchodzi do wnętrza wyłączonego folderu.
- **Testy nie widzą części kolizji.** `zaslepka_rex.lua` nie umie ocenić wielu
  wzorców starego zestawu (np. `|` w grupie przechwytującej) i odpowiada „nie
  umiem” — a `findConflicts` traktuje to jak brak kolizji. Test przechodzi,
  a w Mudlecie (pełne PCRE) trigger **nie-obserwator** zostaje odbity.
  Złapane 06.10.2026 przy `modules/medrzec.lua`: **każdą** linię `X mowi: …`
  łapie aktywny `/warlock_scripts/warlock/Mowienie/mowa/mowienie` (przepisuje
  mowę do okna rozmów), więc na mowie NPC może siedzieć tylko obserwator.
  Akcję (np. stop łazika) przypnij do linii obok, której nikt nie łapie.
  Próbkę każdego nie-obserwatora sprawdź **pythonowym `re`** na
  `modules/legacy/conflicts.lua`, zanim uwierzysz zielonemu testowi.
- **`modules/legacy/manifest.lua` ma domyślnie wszystko wyłączone.** Nie zmieniaj
  tego bez wyraźnej decyzji użytkownika — jego profil Mudleta nadal ma te
  elementy zainstalowane i włączenie ich zdublowałoby wszystko
  (patrz `MIGRACJA-UWAGI.md`, punkt A1).

---

## Środowisko

- **Mudlet 4.19.1**, Windows, profil **`Warlock`**, interfejs angielski.
- Katalog repo: `E:\programy\Warlock-scripts` (w Lua: `e:/programy/Warlock-scripts`).
- **Wszystkie pliki w repo mają zakończenia linii LF**, a `.gitattributes`
  ustawia `* -text`, czyli git niczego nie konwertuje. Edytując plik skryptem
  w Pythonie, zapisuj **binarnie** (`open(p, "wb")`) albo podaj
  `newline=""` — domyślny tryb tekstowy na Windows zamieni LF na CRLF
  i `git diff` pokaże cały plik jako zmieniony, zamiast trzech dopisanych linii.
- W Mudlecie siedzi jeden skrypt `wl-bootstrap`, który robi
  `loadfile(".../init.lua")`. Nic więcej.
- **Pułapki API Mudleta, na które już wpadliśmy** (wszystkie udokumentowane
  w `mudlet-lua/lua/CoreMudlet.lua` i `DB.lua` wersji 4.19.1):
  `killTrigger`, `killKey` i **`killTimer` przyjmują NAZWĘ, nie ID**
  (`TriggerUnit::killTrigger(const QString& name)` szuka w `mLookupTable`).
  Z ID-jako-stringiem działają tylko dlatego, że `tempRegexTrigger` i spółka
  nazywają obiekt numerem ID; podane liczbą nie kasują niczego i **nie
  zgłaszają błędu**. `tempComplexRegexTrigger` nazywa obiekt swoim
  **pierwszym argumentem** — dla niego trzeba pamiętać nazwę, a przy
  powtórzonej nazwie tworzy **nowy** obiekt i zostawia stary żywy (README,
  „Mapowanie", punkt 1 — to był podwójny wpis `(zb)` z 12–15.09.2026).
  **Dwa temp-triggery o tej samej nazwie = sierota nie do ubicia:** usunięcie
  jednego robi `mLookupTable.remove(nazwa)`, czyli wymazuje wpisy **obu**;
  drugi dalej odpala, ale żadna funkcja Lua już go nie znajdzie — znika tylko
  z restartem Mudleta. Nazwy temp-triggerów muszą być unikalne, zawsze.
  `killTrigger` **tylko oznacza** obiekt do skasowania (kasuje `doCleanup()`
  po zakończeniu przebiegu); `disableTrigger(nazwa)` wyłącza od razu wszystkie
  o tej nazwie.
  **Po `deleteLine()` następna linia gry ma TEN SAM numer** (`getLineNumber()`):
  `TBuffer::translateToPlainText` woła `runTriggers(lineBuffer.size()-1)`,
  a po skasowaniu bufor jest o linię krótszy. Bramka „raz na linię" dla
  triggerów wielowzorcowych w `wl.trigger` porównuje dlatego numer **i**
  treść (`line`) — po samym numerze pomijała linię zaraz po skasowanej
  (skrzynia w posiadłości, 18–20.09.2026). Ten sam mechanizm psuje **log**:
  `TBuffer::log` pisze z opóźnieniem jednej linii i deduplikuje po numerach,
  więc po skasowanej linii w `.txt` ginie pierwsza połowa poprzedniej
  zawiniętej linii („szkla z wybitym…" bez „Niezbyt duzy zamykany sloik…",
  samo „pochwa.") — to artefakt logu, nie gry.
  **`getColumnCount()` to NIE szerokość linii.** Mudlet zawija tekst na
  `wrapAt` z ustawień profilu (tu **100**; Preferences → Main display → „Wrap
  lines at") niezależnie od szerokości okna (135 kolumn). Rysunek szerszy niż
  `wrapAt` łamie się na dwie linie i „rozjeżdża" (plecak, 16.09.2026). Szerokość
  = `min(getColumnCount(), getWindowWrap("main")) - 1` — obie funkcje są
  w 4.19.1. Zwój ma 92 właśnie dlatego, że mieści się w 100.
  **Serwer Warlocka przykleja prompt `> ` do początku linii**, gdy komendy
  idą szybko po sobie — wzorce zakotwiczone na początku linii muszą to
  znosić (`^[> ]*...`), inaczej raz łapią, a raz nie.
  **`db:create` WYMAZUJE schemat CAŁEJ bazy** (`DB.lua` 4.19.1, linia 452:
  `db.__schema[db_name] = {}`) i wpisuje tam tylko te arkusze, które dostał
  w tym wywołaniu. Dwa `wl.baza.otworz` na tej samej `nazwa` = pierwsza tabela
  traci schemat, a jej pierwsze użycie **kolumny** (czyli każde `:znajdz{…}`,
  `:jeden{…}`, `:zapisz{…}`) ginie w metatabeli arkusza:
  `DB.lua:1638: attempt to index field '?' (a nil value)`. Odczyt „wszystko"
  jeszcze działa (`db:fetch` bez warunków nie tyka kolumn) — dlatego ładowanie
  przechodzi i błąd nie widać do pierwszego zapytania. Tak umarły `lazik exp
  cele` i `lazik exp start` (trzy tabele w bazie `wlexp`, 26.09.2026),
  a wcześniej **po cichu `L.ustaw` łazika**: baza `wllazik` ma `ustawienia`
  i `mapę`, więc `ustawienia` nie zapisały ani jednego wiersza przy 1586
  lokacjach w mapie. `wl.baza` pamięta od 26.09.2026 schematy wszystkich tabel
  każdej bazy i podaje `db:create` **pełny** zestaw (kopie, bo `db:create`
  mutuje przekazane tablice — przenosi `_index` do opcji i usuwa z arkusza).
  `db:fetch` sprawdza `if query then`, a pusta tablica w Lua jest prawdziwa,
  więc pusta lista warunków daje `WHERE ()`; `db:fetch_sql` na błędzie
  składni zwraca po cichu `nil`. **Kolumna czasu (`db:Timestamp`) wraca
  z `db:fetch` jako TABLICA `{ _timestamp = epoka }`**, nie tekst
  (`db:_coerce_sheet`); `tostring` daje `table: 0x…` — manekin pokazywał
  w grze „: 0e067b78" (17.09.2026). Czytaj przez `wl.baza.czas(v)` /
  `wl.baza.czasTekst(v, fmt)`, do zapisu `wl.baza.teraz()` — `db:update`
  z tekstem w kolumnie czasu wywala błąd w `db:_coerce`. Każdy `db:add`
  / `db:update` to osobny **commit (fsync)** — w walce zapisuj przez bufor,
  nie na każdą linię (kronika ran: `Z.ZRZUT_S`). W `cecho` `<cokolwiek>`
  to znacznik koloru.
  Zaślepki w `tools/tests/` odwzorowują te kontrakty — jeśli dokładasz
  wywołanie API Mudleta, dołóż też kontrakt do zaślepki.
- Dostępne w Mudlecie: `rex_pcre` (PCRE dla Lua), `lfs`, `lsqlite3`, `yajl`,
  `lua-utf8`, `lpeg`. Wzorce triggerów Mudlet kompiluje z `PCRE_UTF8|PCRE_UCP`,
  bez `PCRE_MULTILINE`.
- W profilu jest **paczka zewnętrzna** `warlock_scripts` v2.1.19
  (github.com/WarlockMud/mudlet-scripts) — pliki Lua w
  `profiles/Warlock/warlock_scripts/`, ładowane przez `require`. Ma własny
  auto-updater (`/aktualizuj_skrypty`). **Nie forkuj jej.** Dostarcza m.in.
  GMCP, mapper, liczniki, okienka — warto sprawdzić, czy czegoś już nie robi,
  zanim napiszesz to od nowa.
  **GMCP o lokacji** (odczytane z `mapper.lua` paczki, 15.09.2026):
  `gmcp.Room.Info { id, nazwa, obszar, komenda }` i `gmcp.Room.Glance { id,
  nazwa, wyjscia = {...}, drzwi = {{kierunek, stan}}, usluga = n }` — `stan`
  0 = zamknięte; `usluga`: 1 poczta, 2 kowal, 3 sklep, 4 bank, 5 tablica,
  6 **woda**, 7 karczma, 8 fryzjer (`scripts.mapper.service`). Wyjścia nazwane
  („brama", „kuznia") są w `wyjscia` obok kierunków. Zanim parsujesz opis
  lokacji z tekstu — sprawdź, czy GMCP tego nie daje. Uwaga: gracz gra
  w trybie krótkim, opisów lokacji w logu **nie ma**.
  **Nazwę lokacji czytaj z `Room.Glance.nazwa`, NIE z `Room.Info.nazwa`**
  (07.10.2026): łazik bierze ją z Glance i ma 2806 nazw w mapie, a w
  `Database_wlznaleziska.db` kolumna `lokacja` (z `Info.nazwa`) jest pusta
  w KAŻDYM wierszu. `Info` daje `id`, `obszar`, `idprev`, `rodzaj` i `komenda`
  (tabela: [1] czasownik ruchu, [2] opis, [3] wyjście — mapper łączy ją
  z ostatnią wysłaną komendą, żeby zapisać wyjście specjalne).
  **Komendy, które gracz wysyła, widać przez zdarzenie `sysDataSendRequest`**
  (`registerAnonymousEventHandler("sysDataSendRequest", fn)`, drugi argument
  = komenda, także rozwinięta z aliasu) — tak robi mapper paczki i tak
  `modules/gornik.lua` uczy się komendy wejścia do kopalni. Log komend nie
  pokazuje (zero echa), a `command_history_main` zapisuje się dopiero przy
  zamknięciu Mudleta.
  **GMCP o obecnych w lokacji** (odczytane z `walka/walka.lua`,
  `okienka/okno_kondycji.lua` i `walka/manewry.lua` paczki, 25.09.2026 — NIE ze
  zrzutu z gry): `gmcp.Objects.Nums = { id, … }` w kolejności symboli okienka
  kondycji i `gmcp.Objects.Data = { ["<id>"] = { desc, hp (0..13), enemy, team,
  avatar, player, mercenary, entity_type, attack_num, team_rank } }`. Paczka
  liczy z tego `symbol` (1, 2, 3 / A, B / @) i `hostile`, a `/z 1` wysyła
  **`zabij ob_<id>`** — celowanie po id, bez odmiany nazwy (80× w logach, więc
  ta tabela w tym profilu działa). Dalej: `przejdz przed ob_<id>` (zasłoń),
  `przejdz za ob_<id>` (schowaj się za). `gmcp.Kill { kto = {id, nazwa}, kogo =
  {nazwa, rasa} }` oraz zdarzenia paczki `warlock.someoneDied`,
  `warlock.someoneAttacks`, `warlock.update_objects`, `warlock.hp_changed`.
  Skala kondycji ma **14 stopni** (`scripts.opisy_poziomow.kondycje`:
  0 = „na skraju smierci", 13 = „w pelni zdrow"), zmęczenia 10, many 12.
  **`Data` TO PACZKA ZMIAN, NIE STAN LOKACJI** (zrzut z gry 26.09.2026,
  `wl obiekty` po walce): `Nums = 495274, 495101`, a w `Data` siedzi sam
  Gorzom — Indry, mimo że jest obecna, w `Data` nie ma. Kto jest obecny mówi
  **wyłącznie `Nums`**; pełną tabelę trzyma narastająco paczka
  w `scripts.walka.objects` (jej `process_objects` wyrzuca z niej wszystko,
  czego nie ma w `nums`, i dokłada deltę). Czytanie samego `Data` pokazuje
  losowy podzbiór obecnych: raz pustkę, raz moby, które już wyszły — na tym
  poległ pierwszy przebieg `lazik exp` (26.09.2026). Kolejność źródeł:
  obecność ← `Nums`, dane ← `scripts.walka.objects`, a w razie braku ← `Data`.
  Potwierdzone tym samym zrzutem: `entity_type` to `living` (mob) / `player` /
  `mercenary`, `team_rank` naprawdę pokazuje szereg (po `przejdz za gorzoma`
  gracz ma 2), `symbol` i `hostile` dokłada paczka (mutuje te same tabele, więc
  widać je i w `Data`), a `enemy = 0` u wrogiego moba, który jeszcze nie
  zaatakował — czyli `enemy` NIE znaczy „wrogi z natury" i do rozpoznania
  „walczy ze mną" służy `attack_num`. Zwłok i rzeczy z podłogi w `Objects` nie
  widzieliśmy ani razu, a i tak nie mają znaczenia: liczy się tylko to, co
  jest w `Nums` i ma `entity_type = living`.
  **Aliasy po stronie serwera**: `f` (seria picia), `zz` (otwórz plecak),
  `wmzp`/`wmdp` (monety z/do plecaka), `nawezwij` (wezwij najemnika),
  `gzabij wszystkich` (cała drużyna atakuje wszystkich w lokacji),
  `przejdz za najemnika` / `przejdz do przodu` (szeregi drużyny) to
  komendy rozwijane **przez grę**, nie przez Mudleta — w profilu ich nie ma,
  a w logu widać tylko echo i skutek.

## Komendy w grze

| komenda | działanie |
|---|---|
| `reload` (lub `wlreload`) | przeładowuje zestaw z plików, bez duplikatów |
| `wl` | status: co się załadowało, które gałęzie włączone |
| `wl konflikty` | kolizje wewnątrz starego zestawu |
| `zb` | baza przedmiotów: `zb`, `zb [słowo]`, `zb bronie/zbroje/bizuteria`, `zb ? [słowo]`, `zb z [mob]`, `zb wyczysc` |
| `wl ocen` | podgląd rozbioru `ocen` (zapis do bazy i tak działa) |
| `wl ocen surowe` | wypisuje surowe złapane linie — do zgłaszania błędów |
| `wl baza` / `wl baza test` | stan warstwy zapisu / pełny obieg na tabeli roboczej |
| `indra-pomoc` | **spis wszystkich komend**; `indra-pomoc stare` — Twoje sprzed migracji; `indra-pomoc [słowo]` — szuka |
| `wl bloki` | co nasłuchuje na wieloliniowe bloki |
| `wl alarmy` | kolorowanie linii, które nie powinny umknąć; `wl alarmy <nazwa>` wyłącza pojedynczy |
| `wl magia` | drabina siły lancy i licznik pokolorowanych linii (`modules/magia.lua`); barwy bierze z `wl.kolory`, os `jaWrog` — lanca to **mój** cios |
| `wl kolory` | **kolory walki**: cztery osie (`ja→wróg` lodowaty błękit, `najemnik→wróg` fiolet, `wróg→ja` czerwień z tłem na dziewiątce, `wróg→najemnik` piasek, z założenia przygaszony), po dziesięć szczebli jasności (0 = cios nie wszedł, 9 = trup), żywiołak broni osobną barwą; `wl kolory jasnosc [-3..3]`, `wl kolory znaczniki wl|wyl`, `wl kolory surowe` (`modules/walka_kolory.lua`, paleta w `modules/wiedza/kolory.lua`) |
| `wl najemnik` | bramka „to nie ja, to najemnik": imię, stan okna, histogram rozkazów; **imiona najemników i towarzyszy** uczone z `Wzywasz X, placac`, `X dolacza do twojej druzyny`, `Za toba przybywa X` i tabeli `nalista`, trwałe (`Database_wlnajemnik.db`) — `walka.lua` nie zapisze ich jako mobów nawet przed pierwszym rozkazem (`modules/najemnik.lua`) |
| `wl walka` | czym bije który mob: rozpoznane pary (mob, broń), odsiew, 10 ostatnich (`modules/walka.lua`) |
| `zielnik` | **zielnik**: `zielnik`, `zielnik [słowo]`, `zielnik ? [nr]`, `zielnik gdzie [nr]`, `zielnik nazwa [nr] = [X]` (skrót `zielnik [nr] = [X]`), `zielnik notka …`, `zielnik auto zawsze/nowe/nie`, `zielnik usun [nr] tak`, `zielnik import` (`modules/zielnik.lua`). Łapie trzy formy znaleziska: `Znajdujesz X.`, `Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc X.` i linię kwiatu paproci (`Po dokladnym przygladnieciu sie … czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach.`). Jedna nazwa może mieć **dwa gatunki** (poduszkowaty pękaty grzyb = Borowik szatański albo szlachetny) — kolumna `takze`; liczba mnoga nazwy (`mnoga`) z gry albo z reguły (`Z.formaMnoga`) |
| `sloiki` | **słoiki na zioła** (`modules/sloiki.lua`): `sloiki regula [gatunek] = [słoik]` / `reszta = …` / `usun`, `sloiki auto wl|wyl` — po znalezisku (zaczep w `Z.znaleziono`) sam wysyła `otworz S; wloz X do S; zamknij S` do słoika z reguły, zbierając znaleziska z 0,5 s w jedną wysyłkę; **`sloiki nowy wl|wyl`** (domyślnie wł, 21.09.2026) — po „zbyt ciezki" wysyła `wez sloik z plecaka`, a po `Bierzesz … sloik z … plecaka` (nowy słoik jest **1.** — gra stawia wzięty przedmiot na początku) przesuwa liczniki i numerowane reguły w górę (`S.przesunWGore`: reguła na pełny → 1., inne +1) i wysyła `otworz sloik; wloz ziola do sloika; zamknij sloik`; brak zapasu (`Wez co?`, `Nie ma tu niczego takiego.`, cisza 5 s) → `wl.lazik.brakSloika` (stop); „zajęty" → ponowienie po 6 s ×3; pojemność > `S.LIMIT_G_MAX` 1000 g odrzucana (21.09: 2101 g z nieprzesuniętego licznika); **`sloiki pojemnik sloik|woreczek|plecak`** (= `lazik pojemnik …`, 21.09): `S.POJEMNIKI`, plecak = samo `wloz X do plecaka` (plecak gracza zawsze otwarty: 47× „juz jest otwarty", 575× „Wkladasz … do otwartego skorzanego mocnego plecaka"; zioła w plecaku nie schną — bug gry), woreczek = otworz/wloz/zamknij przez analogię (**nie sprawdzone**, gracz woreczka nie ma); reguły/liczniki/wymiana tylko dla słoików; pełny plecak/woreczek (`S.pelnyInny`, wzorzec `sloiki-pelny` na `sloika|woreczka|plecaka`) → `wl.lazik.pojemnikPelny` (stop); `sloiki przesyp [co] z [nr] do [nr]` (`[co]`: gatunek / `wszystko` / `reszta`; `[nr]` = numer 1–8 albo kolor, **nie** litery — w pomocy nie pisz `[A]`/`[B]`, gracz wpisał je dosłownie) składa całą sekwencję z nazwami w liczbie mnogiej; w trakcie przesypu `Bierzesz` księguje się na źródłowy, `Wkladasz` na docelowy (oba słoiki mają tę samą nazwę), a gdy docelowy przyjął mniej, niż wzięto (`Bierzesz 50` → `Wkladasz 13`, o reszcie gra **milczy**), reszta wraca do źródłowego (`S.rozliczPrzesyp`); **liczby mnogiej uczy się tylko po liczebniku 2–4** — po 5+ gra pisze dopełniacz (`50 … kwiatow`), `Z.zapamietajMnoga(forma, ile)` + `Z.mnogaWyglada`, `Z.naprawMnoga()` przy starcie; licznik zapełnienia z wag zielnika (`Wkladasz … do otwartego … sloika`, `Bierzesz … z …`, `… jest zbyt ciezka i nie wejdzie …` = PEŁNY + nauka pojemności, zmierzone ~680 g), `ob sloik` (plecak) przelicza od zera. Słoik = `1`–`8` (`drugi sloik`) albo kolor (`czerwonawy`) |
| `wl sloiki` | liczniki sesji modułu słoików |
| `wl zielnik` | stan zielnika: baza, liczniki sesji, tryb auto, czy stary skrypt „Zielnik nowy" śpi |
| `ob plecak` / `ctrl+p` | **rysunek plecaka**: kategorie obok siebie, szerokość z okna (`getColumnCount`), gatunki ziół z zielnika, Suma/ochrona ze zbrojowni (`modules/plecak.lua`); `/oslo`, `/owor`. Pojemnik w kilku liniach zbierany do jednego rysunku po 400 ms ciszy (`P.OKNO_MS`, `tempTimer`); `wl plecak dokoncz`. Gra **składa** wstęp kolejnych linii z części (Dodatkowo / Oprocz tego / Ponadto / We wnetrzu × w srodku / wewnatrz / polozone / na wierzchu / na niej × widzisz / zauwazasz / spostrzegasz / dostrzegasz [tez]) — rozpoznaje je `P.rozbierzKontynuacje` po **czasowniku przed `<kategoria>:`**, nie po dosłownej frazie (20.09.2026: „Ponadto dostrzegasz przedmioty:" zostawiało 20 rzeczy pod rysunkiem). Pierwsza linia: `X zawiera A, B i C.` (rzeczownik z `P.POJEMNIKI`) **albo** `X zawiera(ja) nastepujace K: …` (dowolny pojemnik posiadłości/gildii: regał, sejf, kufer, stojak, słój) **albo** blat `Na X leza nastepujace K: …` (huba; rysunek bez pokrywy) |
| `wl plecak` | rysunek pojemnika: szerokość, liczniki, nierozpoznane rzeczy; `wl plecak surowe` zostawia linię gry; `wl plecak test` |
| **`ctrl+\`** | klawisz kontekstowy: brama / woda (ty + najemnik; źródło nieznane w tej lokacji bierze się z innej **o tej samej nazwie**) / balon (po „laduje" **i** gdy stoi w opisie lokacji „Czerwony ogromny balon."; wsiadanie i `/y` po „Dolecielismy") / **statek** („Niewielki statek wplywa do przystani." albo „Niewielki statek." w opisie → `zz;wmzp;kup bilet;wejdz na statek;nawezwij;wmdp`; na pokładzie — lokacja „Poklad." — po „Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg." schodzi `zejdz ze statku`, bo `/y` zna tylko balon) / **kowal** (`wmzp;napraw wszystkie zbroje;naostrz wszystkie bronie;wmdp` — monety z plecaka i z powrotem, kowal kasuje przy oddaniu; drugi raz `odbierz zbroje;odbierz bronie;/dob` — „napraw/naostrz wszystkie" z wiki, niesprawdzone w grze; `/dob` to alias profilu gracza) / tablica / **sklep, karczma, gospoda** (`/tab` — alias profilu gracza: tabliczka + `przejrzyj`; usługa GMCP 3/7 albo słowo w nazwie lokacji, nie „Przed sklepami"; drugie naciśnięcie w tej samej lokacji = wyjście nazwane, `P.stan.tabliczka` gaśnie ze zmianą lokacji) / wyjście nazwane — wg lokacji z GMCP (`modules/podreczny.lua`) |
| `wl podreczny` | co zrobi `ctrl+\` tutaj: lokacja z GMCP (`drzwi`, `usluga`, `wyjscia`), stan bramy/balonu/wody, nauczone miejsca |
| `bossowie` | **bossowie**: spis rozpoznanych (`wiedza/bossowie.lua`: 15 mobów z bazy + **60 przydomków z tabliczek kapitana**, Śródziemie 35 / Orchia 25, 9 połączonych), `bossowie [imię]` — karta (co nosi z oceną, czym bije, zabicia, przydomek), `bossowie dziennik`, `bossowie orchia` / `bossowie srodziemie` — tabliczka z „?" przy nierozpoznanych; **alarm z ramką**, gdy boss pojawi się w linii (raz na 10 min na bossa); **dziennik zabić** po `Zabiles [boss]` (`modules/bossowie.lua`, `Database_wlbossowie.db`) |
| `wl bossowie` | stan: słownik, dziennik, alarmy w tej sesji |
| `manekin` / `manekin najemnik` / `manekin najemnicy` / `manekin [imię]` | **manekin zbrojmistrza**: co masz na sobie (z `i`: `Masz na sobie…`, `Trzymasz…`) slot po slocie i warstwa po warstwie, dziury, propozycje z katalogu, uwagi. **Każdy najemnik ma własny manekin**; bieżący przełącza się po imieniu z gry (`Wzywasz X, placac`, `X dolacza…`, `Za toba przybywa X`, `Rozkazujesz X:`, `ocen najemnika`) — zaczep na odpowiedzi serwera, nie na `nawezwij` (komendy trigger nie widzi, alias by ją zablokował) (`modules/zbrojmistrz.lua`) |
| `kalendarz` / `kalendarz ksiezyc` / `kalendarz sync` / `kalendarz auto [min\|wyl]` / `kalendarz pasek wl\|wyl` | **kalendarz Orchii** (`modules/kalendarz.lua`): zegar gry liczony z czasu realnego (doba = 7200 s, kotwica DOY 81/273 = 16.09.2026 19:20:30 CEST), miesiące 9×40+6, wschód/zachód latem 04:00/20:00; księżyc: 8 faz po okres/8 z **całych dni roku** (faza zależy od DOY: nów DOY 14+k·28 co roku — dwie pełnie ze stycznia 2026 + nów 15.09.2026), model 28 dni jedyny zgodny (`K.modele` trzyma wszystkie zgodne i wskazuje dzień rozstrzygający, gdyby znów było ich kilka); po restarcie serwera zegar gry staje — dwa zgodne wschody/zachody przestawiają kotwicę, `data` poprawia dzień **o najmniej, ile trzeba** (do krawędzi podanego dnia — nie o całe doby: 19.09.2026 kaskada −1/+2 doby przez 5 min różnicy), `kalendarz ustaw HH:MM` ręcznie (**tylko po restarcie**; 21.09 `ustaw 07:00` z rozmytego `czas` przesunął dobry zegar o 1 h gry — moduł ostrzega); **przeskok fazy księżyca** = pomiar północy (`K.poPrzeskokuFazy`: dwa `ob ksiezyc` o różnych fazach ≤ 15 min realnie → północ w środku, kotwica przesuwana, obserwacje z ostatniej godziny przepisane; przy ładowaniu ostatni przeskok z bazy nowszy niż `kotwica_zapis` naprawia kotwicę); obserwacja księżyca < 2 h gry od północy pasuje też do dnia obok (`K.zgodny`, `granicaKsiezycaH`); leśny zachód „Slonce, polyskujac czerwienia, zachodzi." nie ma słowa „horyzont" (`K.rozbiorSlonca`); alarm pełni (ramka pół godziny przed i na starcie okna) z **oknami kwiatu paproci** w czasie realnym (**21:00–02:45 gry** każdej nocy pełni, z 3 nocy 19.09; kwiat poza oknem poszerza granice, „paprotka bez kwiatu" tylko zapisywana — `K.graniceKwiatu`); po `ob ksiezyc` w pełnię podpowiedź „SZUKAJ PAPROTKI" / „kwiat dopiero ok. 21:00" raz na okno; **`kalendarz okna`** (lista: minęło / TERAZ / za ile), alarm okna z tyku (`K.alarmOkna`: ramka 5 min przed i na start, linia przy zamknięciu; noc 0 pomijana — ma ramkę pełni), segment `kwiat: …` w pasku (`K.tekstOkna`); pasek na dole; obserwacje w `Database_wlkalendarz.db`; usypia stary skrypt „Kalendarz najnowszy" (WARLOCK_KAL) |
| `wl kalendarz` / `wl kalendarz reset` | diagnostyka kalendarza: kotwica, pomiary fazy doby z wschodów/zachodów, liczniki, zachód księżyca (z obserwacji); reset kotwicy |
| `ctrl+w` | `/nw` (najemnik wspiera w walce) — `modules/klawisze.lua`, spis: `wl klawisze` |
| `lazik` / `lazik start [kierunek]` / `lazik stop` (**F9**) / `lazik wroc` / `lazik pomin` / `lazik mapa` / `lazik zapomnij` / `lazik szukaj [co]` / `lazik pojemnik sloik\|woreczek\|plecak` / `lazik progi [z] [p]` / `lazik zasieg [n]` / `lazik obszar\|teren\|paprotka wl\|wyl` / **`lazik po-walce wl\|wyl`** / `lazik odstep [min]` | **łazik zielarski** (`modules/lazik.lua`, następca „Lazik zielarz 2B" — usypiany przy ładowaniu, MIGRACJA-UWAGI B19): maszyna stanów sterowana odpowiedziami gry — `szukaj ziol` → `Rozgladasz sie…` → wynik (szukanie to **czynność czasowa**: ruch/`ocen`/słoik w jej trakcie → „W tej chwili wykonujesz inna czynnosc", reszta paczki ginie); po znalezisku czeka na ciszę (zielnik `ocen` 0,1 s, słoiki 0,5 s); reguła **3 znaleziska → idź / 2 pudła pod rząd → idź**; lokacja = `gmcp.Room.Info.id`, wyjścia z `Room.Glance` (w terenie gra nie pisze linii wyjść), teren z `Room.Info.rodzaj` (8 las, 12 trakt, 9 równina, 7 wzgórza, 11 bagno, 5/6 góry; 13/14/0/10 = miasto/wioska/budynek/jaskinia → „poza", wraca); tylko kierunki, nigdy nazwane; na rozstajach prosto; ślepa uliczka → BFS do **najbliższej lokacji z niezbadanym wyjściem** (nie stos); mapa trwała `Database_wllazik.db`; **walka = PAUZA, nie stop** (27.09.2026 — „jak szukanie ziol przerwie walka, lazik sam nie wraca do szukania i chodzenia"): linia walki wstrzymuje maszynę (nic nie idzie do gry — postać bije się sama), a `Zabiles X.` / `<Najemnik> zabil X.` / `Uspokajasz sie.` (505×) / `Uciekles X.` (228×) wracają do szukania po 4 s ciszy; kolejna linia walki odkłada powrót, a `gmcp.Objects` (czyj `attack_num` wskazuje na nas) odkłada go najwyżej 8×; po `Wpadasz w panike!` uprzedza maszynę `L.oczekujRuchu` (gra sama wyrzuca z lokacji) — dawne zachowanie: `lazik po-walce wyl`. **WODA — z TEKSTU, nie z GMCP** (zmierzone na logu `2026-09-27#09-59-24`, trzy wpadnięcia na Martwych Bagnach): `Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu z metna, czarna woda!` → `W czarnej, cuchnacej wodzie.` + `Jedyne widoczne wyjscie to: brzeg.`. **GMCP o wodzie milczy** — to nie osobna lokacja: znalezisko z wody zapisało się w bazie na lokacji bagna, w mapie łazika (1768 lokacji) nie ma **ani jednej** rodzaju 1/2, a `brzeg` nie pojawił się w żadnym `Glance`. Więc trigger `lazik-woda` (**nie** obserwator — to on uruchamia komendę; w starym zestawie nic tych linii nie łapie) na pięciu liniach z wody → `L.woda` → `brzeg` po 0,2 s, ponawiane co 3 s (6 prób, potem stop), `Przeplywasz na brzeg.` (≠ `Przeplywasz na zachod.`) → `L.naBrzegu` → `naMiejscu` i dalsza robota; 8 s ciszy w wodzie = chyba już ląd (linia mogła umknąć). **Dwa pierwsze `brzeg` gra odbija** („W tej chwili wykonujesz inna czynnosc" — wpadamy w trakcie `szukaj ziol`, a szukanie trzeba dokończyć; tak było we wszystkich trzech wpadnięciach): odbita próba **nie liczy się do limitu** (`L.zajety` w fazie `woda`) i ponawia po 1,5 s, więc wyjście zajmuje ~6 s i postać nie zaczyna nawet tonąć. Reakcja musi być natychmiastowa: po kilku turach na powierzchni postać tonie (`Jestes pod woda.` 20×) i się topi (`Dlawisz sie woda…` 11× w jednym wpadnięciu). Droga zapasowa dla wody, która JEST osobną lokacją (jeziora): wyjście nazwane z `L.RATUNEK` w wyjściach z GMCP. **Zmierzone w grze** (log `2026-09-27#13-12-10`, 65 lokacji, 322 znaleziska): 30 walk → 30 powrotów (14 po `Uspokajasz sie.`, 16 po `Zabiles`), 3 wpadnięcia do wody → 3 wyjścia, zero `ruszyles sam`, jeden stop i to zdrowy („przeszukalem wszystko w zasiegu"). Stop: HP z `Char.Vitals`, **śmierć najemnika** (`… zabil Gorzoma.`), ręczny ruch (nowe id bez komendy — decyzja dopiero po `Glance`, bo wyjścia znamy stamtąd), walka dłuższa niż 5 min; pauza: zgubiony najemnik, zmęczenie; w oknie kwiatu paproci `szukaj paprotki`. Znaleziska z zaczepu `Z.znaleziono` → `wl.lazik.poZnalezieniu` |
| `wl lazik` | diagnostyka łazika: faza, lokacja z GMCP (**rodzaj** — do potwierdzenia w grze), szukanie, timery, ostatnie zdarzenia |
| `lazik exp` / `lazik exp start [kierunek]` (**F10**) / `lazik exp stop` (**F9**) / `lazik exp tryb sam\|zaslona` / **`lazik exp magia wl\|wyl\|auto\|nie`** / **`lazik exp czekaj [s]`** / **`lazik exp czekaj tu wl\|wyl`** / `lazik exp cele [+/-gatunek]` / `lazik exp lecz [n]` / `lazik exp leczmnie [n]` / **`lazik exp odwrot wl\|wyl`** / **`lazik exp odwrot [prog] [do]`** / **`lazik exp mana [przod] [tyl]`** / **`lazik exp ztylu wl\|wyl`** / **`lazik exp makscelow [n]`** (limit celow NA OBSZAR; `wszedzie [n]`, `usun`) / **`lazik exp manawalka [n]`** / **`lazik exp odwrotnajm [n]`** / `lazik exp wsparcie wl\|wyl` / **`lazik exp wesprzyj [s]\|wl\|wyl`** / `lazik exp progi [walka] [stop]` / `lazik exp odstep [min]` / `lazik exp zasieg [n]` / `lazik exp obszar\|boss wl\|wyl` / `lazik exp maks [s]` / `lazik exp okazy [n]` / `lazik exp mapa` | **łazik po expowiskach** (`modules/expowisko.lua`): drugi TRYB łazika — chodzenie to ten sam silnik (`L.tryb`, patrz niżej), nowa jest walka. W lokacji **jedna** komenda `gzabij wszystkich` (atakuje wszystkich naraz; po każdym trupie gra SAMA bierze następnego: `Koncentrujesz sie na walce z…` 828× w 7 logach), w trybie `zaslona` jeszcze `przejdz za najemnika` (= ctrl+1 gracza; **działa bez imienia** — 2× w logach, te same odpowiedzi co `przejdz za gorzoma`). Kto stoi w lokacji — z `gmcp.Objects` (patrz „Środowisko"), nie z tekstu (ta linia miesza moby z rzeczami i trupami). **Biała lista celów NA OBSZAR**, zasiana z katalogu znalezisk (`skad` walka/rozklad/cialo, ≥ `okazy` 3 RÓŻNYCH okazów) plus wpisy gracza w `Database_wlexp.db`: stąd „na Orchii nie bijemy orków" wychodzi samo (nigdy ich tam nie zabijał), a `Bagna, MartweBagna` (elf 4, mezczyzn 3) zostają bez celów. Stała lista `E.NIGDY` (elf, czlowiek, krasnolud, straznik, kupiec…) i imiona najemników (`wl.najemnik.czyZnany`) wygrywają zawsze. STOP z ramką: gracz w lokacji, boss (`wl.bossowie.znajdz`), atak kogoś spoza listy, `Wpadasz w panike!`, panika/ucieczka najemnika, HP ≤ próg, walka dłuższa niż `maks`, cisza 45 s przy żywym wrogu. **Leczenie najemnika wg reguły gracza (27.09.2026): „jak gorzomowi HP spadnie o 2 kreski wtedy ja musze go wyleczyc" → próg 11/13, nie 7** (jedno `/mlekn` leczy „kilka ran" i tyle właśnie wraca; rzucone o kreskę za wcześnie daje „jedna z ran" — 59 razy na 305 leczeń Gorzoma, licznik w `wl exp`). **Rzuca tylko z 2. szeregu** — „z pierwszej lini staram sie nie leczyc bo czesto czary wtedy nie wchodza"; gdy leczenie jest potrzebne, a stoimy z przodu, najpierw `przejdz za najemnika`. Siebie w walce **nie** leczy (jeden cooldown, dwóch pacjentów; w logach 583 : 62 na rzecz najemnika) — poobijanego siebie załatwia **odwrót**. **Mana zamiast leczenia**: przy manie ≤ `manaPrzod` (2/11) i rannym najemniku idzie **przed** niego (`przejdz do przodu` + `narozkaz przejdz do tylu`) i zbiera ciosy na siebie — „czasami wybieram wejscie przed niego, jak mam malo many"; z przodu nie czaruje wcale, wraca przy `manaTyl` (5/11) **albo gdy najemnik wyzdrowiał** (29.09.2026 — bez tego drugiego powodu zostawał z przodu na stałe). Od 29.09 przód jest **ostatecznością**: najpierw `mustaw czysc` (patrz niżej). Mana z `gmcp.Char.Vitals.Mana` (**0..11**, okienko paczki pokazuje `Mana+1 /12`). **ODWRÓT zamiast stopu** przy kondycji ≤ `hpOdwrot` (7/13): wychodzi z lokacji kierunkiem (to jest ucieczka — mob może zablokować drogę: `X blokuje ci droge ucieczki na Y`, wtedy próbuje innego wyjścia), szuka cichego miejsca (**nie wraca tam, skąd uciekał**), leczy siebie i najemnika do `hpWrot` (11/13) **bez ruchu** (w ruchu czary nie wchodzą: `Nie mozesz opanowac otaczajacej cie energii i ruchu jednoczesnie`, 46×) i **wraca** tam, skąd uciekł (`L.zaprowadz`). `Wpadasz w panike!` też tu wpada — gra wyrzuca sama, więc moduł tylko uprzedza łazika (`L.oczekujRuchu`) i leczy się po wylądowaniu. Drugi odwrót z tej samej lokacji w 120 s = stop („to expowisko jest na nas za mocne"). **27.09.2026 — ZGINĄŁ GORZOM, cztery błędy naraz** (log `2026-09-27#07-22-55`, linie logiczne 26211–26823). Moduł wszedł w lokację z **dwunastoma** hobgoblinami przy manie **0/11**, mana→przód wysłała `przejdz do przodu`, a zaplanowana przez `E.atak` zasłona (`+1,5 s`) cofnęła nas za najemnika — więc Gorzom stał z przodu, ja schowany i bez many, i po ~600 liniach padł. Naprawione: (1) **`E.zaslon()` nie cofa, gdy `przodZBrakuMany`** — to jedno miejsce, przez które idą wszystkie trzy ścieżki zasłony; (2) **`maksCelow` = 8** — w tym samym logu 7 celów dało się wyczyścić w 4:39, przy 13 gracz uciekał sam, 12 zabiło najemnika; ponad limit → lokacja pomijana (`w.kiedy = 0`, nie udajemy wyczyszczonej), a gdy celów **przybędzie** ponad limit w trakcie walki → odwrót. **Limit jest NA OBSZAR** (zgłoszenie 28.09.2026: „sa expowiska gdzie mozemy bic 8 wrogow i jest OK, a sa takie gdzie 1 czy 2 to max") — tabela `limity` w `Database_wlexp.db`, `E.maksCelow(obszar)` czyta po kolei: wpis obszaru → wpis **regionu** (pierwszy czlon nazwy, jak biała lista) → `E.ust.maksCelow`; `lazik exp makscelow 2` zapisuje obszar, w którym stoję, `... wszedzie 2` ogólny, `... usun` kasuje wpis, bez liczby — karta `E.pokazLimity`. Wynik jest cache'owany (`E.cacheLimit`, kasowany razem z `E.cache`), bo puls pyta o limit co `PULS_S`; (3) **`manaWalka` = 3/11** — wtedy domysł, **cofnięty 29.09.2026 do 0 (wyłączone)**: pomiar na trzech logach pokazał, że mana nie zablokowała ani jednego czaru, a bramka kosztowała 26 pauz i dwa 10-minutowe stopy (szczegóły niżej); (4) **kondycja NAJEMNIKA jest drugim powodem odwrotu** (`E.odwrotDlaNajemnika`, `hpOdwrotNajm` = 6/13, a bez many +`hpOdwrotNajmBezMany` = 8/13) — tego brakowało najbardziej: moduł patrzył **tylko na moje** HP, a ja stałem schowany i nic mi nie było. Drabinka na najemniku: 11/13 → leczę, 10–9/13 bez many → idę przed niego, 8/13 bez many → odwrót, 6/13 zawsze → odwrót. Plus **śmierć najemnika = natychmiastowy STOP** (`exp-najemnik-zginal` na `(.+) zabil ([A-Z][a-z]+)\.` i `exp-najemnik-agonia` na `([A-Z][a-z]+) osuwa sie na ziemie w agonii\.`, ofiara sprawdzana przez `wl.najemnik.czyZnany` + zdjęcie biernikowego „-a"): stary `exp-zabity-druzyna` wymagał **jednowyrazowego** zabójcy (`^([A-Z][a-z]+) zabil`), więc „Jednooki dojrzaly hobgoblin zabil Gorzoma." nie pasowało i moduł nie wiedział nawet, że najemnik padł. **Łupu NIE zbiera** — robi to aktywny trigger profilu `kosztownosci` (1084× w logach); moduł tylko czeka, aż ucichnie. **02.10.2026 (pięć spraw z jednego zgłoszenia):** `magia wyl` = **nic** nie czaruje (ani lancy, ani leczenia; odwrót odpoczywa do `hpWrot` bez czarów, `leczMaks` × 2; najemnik ucieka przy progu „bez many"); **SOLO** wykrywane z GMCP (brak drużyny dwa wejścia pod rząd albo „Alez nie masz zadnej druzyny!") — bez zasłony, w walce bez leczenia, **po walce** `/mlek` przy ≤ `lecz` (decyzja gracza); czekanie na zasadzki **tylko w regionach, gdzie gra je zapowiada** (`E.ZASADZKI_ZNANE` = Moria + tabela `zasadzki` uczona z pięciu brzmień zapowiedzi: 274 w 64 logach, 256 z atakiem); moby w lokacjach, przez które łazik **przechodzi**, są bite (zaczepy `wartoZostac` / `przedRuchem`, log 02.10: „wracam 10 kroki" przez 8 lokacji z hobgoblinami); atak w fazie czekania/ciszy/doleczania/pauzy wraca do walki; HP ≤ `hpOdwrot` poza walką bez atakujących = leczenie na miejscu zamiast stopu. **03.10.2026 — `wesprzyj najemnika`** (zgłoszenie: „często ja nie atakuję wrogów"): gdy **mój** cel ucieka (`X uciekl ci.` / `Twoj cel zniknal z pola widzenia.`), gra nie daje mi następnego, a reszta wrogów bije Gorzoma — stoję (18 logów, 847 walk: 29 z 45 odcinków bez mojego ciosu, 93 % takich linii; 03.10 trzy STOP-y „walka trwa 10 min"). Moduł wysyła wtedy `wesprzyj najemnika` od razu (do 3 prób na ucieczkę) i profilaktycznie po `wesprzyj` (10) s bez mojego ciosu — ciosy liczy malarz walki (`wl.walkaKolory.licznik.osie.jaWrog`); bez niego co 10 s walki. Nie: solo, poza fazą `walka`, gdy nie ma kogo bić. **05.10.2026 — koniec przejścia**: przy `odstep 0` ramka „EXP - KONIEC PRZEJSCIA” z podpowiedzią `lazik exp odstep 8`, a F10 po niej = NOWE przejście (dawniej „wznawiam” i stop w tej samej sekundzie); przy `odstep > 0` czekanie na odrodzenie (faza `odrodzenie`) pilnuje bieżącej lokacji: mob w GMCP, atak albo zapowiedź zasadzki = walka od razu |
| `wl exp` / `wl obiekty` | diagnostyka expowiska (faza walki, cała lista obecnych z GMCP, timery, liczniki) i **surowe `gmcp.Objects`** — to ona pokazała, że `Data` jest paczką zmian, a nie stanem lokacji (26.09.2026) |
| `lowiectwo` / `lowiectwo [gatunek]` / `lowiectwo tnij` (**ctrl+L**, wszystkie ciala) / `lowiectwo tnij [nr]` / `lowiectwo stop` / `lowiectwo auto\|przeszukuj wl\|wyl` / `lowiectwo czesc +[co]\|-[co]` | **oprawianie ciał jedną komendą na raz** (`modules/lowiectwo.lua`): `wytnij [część] z ciala`, po każdym `Wycinasz` **ta sama** część znów (jedna strzyga dała 3 zęby i 2 łopatki), dopiero `W ciele X nie ma niczego takiego.` przenosi do następnej. Zamiast aliasu `/low` (25 komend na jedno cięcie — wycinanie to czynność czasowa) i jego triggera `lowca`, który po każdym `Wycinasz` wysyłał serię od nowa. **Co wychodzi z gatunku zależy od umiejętności**, więc pudło NIE jest wieczne: ma znacznik *epoki* (licznik `Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily sie.` — `umiejetnosci` podaje tylko słowo „poprawnie", które nie drgnęło przy trzech awansach) i wraca do prób po awansie albo po `L.PONOW_CIAL` = 5 ciałach gatunku. Kolejność prób: **pewne → nowe → awans → ponowka**, pomijane tylko świeże pudło z tej epoki. Wiedza z 41 logów zasiana raz (`L.ZNANE`, 33 pary; leniwie — każdy wiersz to commit bazy), klucz gatunku z `wl.lup.gatunek` („jaguara" → `jaguar`, „zombiego" → `zombieg`). Kolumna **`nieznan`** w spisie mówi, gdzie jeszcze można odkrywać — tam rośnie umiejętność. `przeszukaj cialo` domyślnie **wyłączone** (20 przeszukań w logach, 20× nic). Usypia triggery profilu `lowca` i `w ciele nie ma` (`deleteLine` na liniach, z których się uczymy); `wykonujesz inna czynnosc` zostaje — pierwsze wystąpienie zawsze puszcza. **NAJPIERW PRZESZUKANIE** (02.10.2026, `lowiectwo przeszukuj wl` — domyślnie): `przeszukaj cialo` / `przeszukaj drugie cialo` (forma z `ob drugie cialo` w logu), z listy „moglbys sprobowac wyrwac lub wyciac X, Y i Z oraz upuscic troche krwi" **zawsze `wytnij`** (decyzja gracza; `wyrwij` → „Uzyj noza") w pojedynczej (`wytnij kosci` → „nie ma"), tyle razy, ile podała gra; „Nie udalo ci sie znalezc niczego interesujacego" = puste ciało (64× w logach, nigdy potem nic). 12 list w logach 29.09 wymieniało części, które moduł miał za „pudło" — dlatego po przeszukaniu pudeł się nie zapisuje. **W walce nie tnie** (02.10.2026): `auto` w walce (faza expowiska albo `E.wrogowie()` z GMCP) tylko odkłada (`L.czeka`, `L.poKoncuWalki`), walka wybuchła w trakcie → `L.wstrzymaj` i wznowienie po walce z zachowanym `zrobione`; `L.zajete()` mówi łazikowi „oprawiam / czekam z oprawianiem" (wycinanie blokuje leczenie i ruch) |
| `/om` / `lowiectwo mnoga [czesc] = [forma]` | **odkładanie części ciała** (`modules/lowiectwo.lua`): komenda gry `odloz` na każdy rodzaj, **bez chowania do pojemnika** (zgłoszenie 29.09.2026 — pierwsza wersja robiła `wloz … do sakwy` i była błędem; wklejony alias `/sak` był tylko źródłem NAZW). Lista liczona z `L.CZESCI`, więc nowa część wchodzi sama; formy mnogie w `L.MNOGA` — **reguły nie ma**: `ucho→uszy`, `oko→oczy`, `kiel→kly`, `zab→zeby`, potwierdzone własnymi komendami gracza z logów (`odloz czaszki`, `odloz kly`, `odloz miesa`). Brak znanej formy = głośne ostrzeżenie, nie ciche pudło |
| `wl lowiectwo` | stan łowiectwa: epoka umiejętności, oprawianie w toku, liczniki sesji, uśpione triggery profilu |
| `bron` / `bron wl\|wyl` | **pęknięta broń** (`modules/bron.lua`, 05.10.2026): na `<Nazwa broni> peka!!!` **bez** `dzierzon[ay] przez X` (tak gra mówi wyłącznie o TWOJEJ broni: 5× w 68 logach; najemnik 3×, mob 3× mają „dzierzona przez") wysyła `odloz zlamane bronie`, `wez miecz z plecaka`, `dobadz miecza` i po odpowiedziach gry (`Odkladasz …zlaman…`, `Bierzesz … z otwartego … plecaka.`, każda linia z „dobywasz", `Juz dzierzysz`, `Dobadz czego?`, `Nie masz wolnej reki…`; bez odpowiedzi — po `B.CZEKAJ_S` 5 s) mówi jednym wierszem: wymieniony / **BRAK zapasu** / wzięty, ale nie dobyty. Gracz prosił o `odloz miecz` — **celowo NIE**: „miecz" to klasa broni (`wez miecz z plecaka` → „Bierzesz lodowate OSTRZE", 30.09), a `odloz miecz` odkładało miecz trzymany (14.09), więc przy pękniętym ostrzu (3 z 5) położyłoby cały miecz z drugiej ręki; `odloz zlamane bronie` to komenda gracza z 30.09 i bierze tylko złamane. `dobadz miecza` dobywa wziętego, bo wzięty przedmiot jest pierwszy w ekwipunku. Tarcza (`B.NIE_BRON`) nie uruchamia wymiany; „Dobywasz swej szabli." w oknie rozkazu to najemnik (bramka); druga broń pęknięta w trakcie = druga runda po podsumowaniu. Alarm `pekniecie` (`alarmy.lua`) łapie teraz Twoją broń i najemnika, moba **nie** (lookahead), a krzyk milknie, gdy wymianę robi ten moduł (`przejmuje = "bron"` → `B.przejmie(linia)`). Ustawienie w `Database_wlbron.db` |
| `medrzec` / `medrzec test` / `medrzec cisza` | **test antybotowy** (`modules/medrzec.lua`, 06.10.2026): gra przenosi postać do `Posrod mgiel.` z `Tajemniczy surowy medrzec` (3 wizyty w logach: 14.09 i 21.09 zdane, **06.10 02:47:56 oblany** — lazik exp w Morii, gracz spał → kula u nogi `Do twej nogi przyczepiona jest ogromna zelazna kula na lancuchu.`, zmierzone ~1/3 mniej expa za zabicie: 10,4 → 15,9 zabić na postęp). Moduł **nic nie wysyła i nie odpowiada** (to obejście antybota — nie proponować): ramka ze ściągawką (`popros medrca o pytanie`, odpowiedź **tylko** `wypowiedz <odp>`, 3 dobre = zdane), `playSoundFile` (`C:/Windows/Media/Alarm01.wav`, głośność 100) **co 30 s do pierwszego pytania** (`… Pamietaj ze musisz wypowiedziec odpowiedz.`), `showNotification` co 2 min, `alert()` (miga do wejścia w okno), najwyżej 20 min; `lazik` (zwykły i exp) staje przez `L.zatrzymaj`. **Stop łazika tylko na linii `Tajemniczy surowy medrzec.`** — powitanie i każde `… medrzec mowi: …` łapie aktywny trigger paczki `Mowienie/mowa/mowienie`, więc te triggery są obserwatorami (patrz „Testy nie widzą części kolizji”). W teście `Mowisz:` / `Mozesz odpowiedziec tylko wtedy…` → podpowiedź „to się nie liczy — wypowiedz”. Wynik: `Pomyslnie przesz…` / `Nie udalo ci sie zdac tej proby` |
| `kuc` / `kuc zaprzeg` / `kuc prowadz` / `kuc pusc` / `kuc stop` | **kuc i wóz** (`modules/kuc.lua`, 07.10.2026; log `2026-10-07#08-30-24`, stajnia i warsztat powozniczy w Ereborze): seria komend gry, **każda dopiero po odpowiedzi na poprzednią** (cisza `K.CZEKAJ_S` 3 s = dalej): `kuc zaprzeg` = `kzaloz oglowie kucowi` → `kprzyczep wodze kucowi` → `zaprzegnij kuca do wozu` → `wejdz na woz`; na `Ten kon jest przez kogos prowadzony.` wstawia **raz** `kpusc kuca` i zaprzęga znowu; `kuc prowadz` = ogłowie, wodze, `kchwyc kuca`. Odmowa przy ogłowiu/wodzach (`Zaloz co komu?`, `Co takiego chcesz zalozyc?`, `Przyczep co komu?` — zwykle „już są na kucu") NIE przerywa; `Zaprzegnij konia do wozu?` / `Chwyc kogo?` = stop. **Komend nie ma w logu (zero echa)** — brzmienie ze składni, którą podaje gra (`kpomoc`: kzaloz / kprzyczep / kodczep / kzdejmij / kchwyc / kpusc / kdosiadz / kosiodlaj…, `kzaczep <worek> <koniowi>`) i z odpowiedzi na niepełną komendę; dosłownie z gry są ODPOWIEDZI. Pamięta, gdzie stoi wóz (GMCP przy `Zaprzegasz` i `Schodzisz z … wozu`, `Database_wlkuc.db`). **„kuc" to też czasownik gry** — w kopalni `Zaczynasz kuc na zachod.` (komenda `kuj na <kier>`, skrypt Gornik) — dlatego aliasy na DOKŁADNE podkomendy, nie `^kuc (.+)$`. **Pierwszy raz w grze (log `2026-10-07#20-40-24`):** bez wozu w lokacji gra odpowiada na zaprzęganie i na `wejdz na woz` `Erm... Slucham?` — to ODMOWA (`kuc-slucham`, tylko w krokach `K.SLUCHAM_KROKI`), seria staje z „nie ma tu wozu?" (dawniej „już zaprzęgnięty?" i mimo to `wejdz na woz`); gdy krok główny (zaprzęganie, chwytanie) się udał, odmowa przy ogłowiu/wodzach = „już było na kucu" (wynik `juz`, podsumowanie zielone). Nie umie (brak w logach): wyprzęgania, kzdejmij, kodczep, siodła, stajni, wozowni |
| `gornik` / `gornik start [n]` / `gornik stop` (**F9**) / `gornik raz [kierunek]` / `/gs [kierunek]` / `gornik kopalnie` / `gornik nowa [nazwa]` / `gornik wejscie [komenda]` / `gornik kierunek [kierunek]` | **automatyczny górnik** (`modules/gornik.lua`, 07.10.2026; logi `2026-10-07#10-32-27` — kopalnia cyny i miedzi, 10 ścian — i `#11-49-53` — kopalnia węgla; wiki z załącznika gracza): cykl przy wozie `wloz rudy do wozu` → `wez bale z wozu` (3 na podporę; za ciężkie: `	Drewniany bal jest zbyt ciezki…`, po linii na bal) → wejście → w kierunku kucia do lokacji bez tego wyjścia (= ściana) → podpora `ustaw bal` ×2 + `wsun bal` (gwoździe raz z plecaka na `Aby zbic stemple, potrzebujesz jeszcze gwozdzi.`; czynność czasowa do `…konczysz prace nad podpora.`; pomijana w lokacji stałej = wejściu; `Tunel jest juz wystarczajaco dobrze zabezpieczony.` = stoi) → `kuj na X` (jedna komenda kuje do `Sciana peka. Korytarz przedluza sie na X.`, 26–33 uderzenia; **każda komenda w trakcie kucia je przerywa** — `Przestajesz kuc sciane.` — więc nic nie wysyłamy; przerwane albo cisza `G.KUCIE_CISZA_S` = kuj dalej, `G.WZNOWIEN` razy) → `wez rudy` (ruda leży tam, gdzie kujesz) → powrót, **po drodze** `wez rudy` tam, gdzie spis lokacji pokazuje rudę → komenda wyjścia → od nowa. Każda komenda po odpowiedzi gry (timer `czekaj`). Rudy po rdzeniach słów (`G.RUDY` z wiki: matowa szara = cyna, ciemna czerwona = miedź, smolisty węgiel…; piaskowe czarne kamienie = gruz). **Baza kopalń** `Database_wlgornik.db` (`kopalnie`: przed / wejście / chodnik z nazwami z `Room.Glance` i obszarami z `Room.Info`, id, komendy wejścia i wyjścia, kierunek, `zbieraj` / `odkladaj`; `urobek`), dwie zasiane: Erebor cyna/miedź (wejście: komendy nie znamy — **uczy się z ręcznego wejścia** przez `sysDataSendRequest`) i węgiel na „Kamienista polana w cieniu Gor Mirkwoodu” (wejście = wyjście nazwane `kopalnia`, `wez wegle` — `wez rudy` daje tam `Wez co?`). `gornik nowa` + jedno ręczne wejście i jedno kucie = nowa kopalnia. Stop: brak bali / gwoździ / oskarda, walka (wilki na stoku!), kondycja ≤ `G.HP_STOP`, `Nie widzisz zadnego wyjscia prowadzacego na X.`, lokacja spoza kopalni, test antybotowy (`medrzec.lua` woła `wl.gornik.zatrzymaj`), F9 (`lazik.lua`). Usypia stary skrypt „Gornik” (MIGRACJA-UWAGI B20) i przejmuje `/gs`. **Pierwszy dzień w grze (log `2026-10-07#20-40-24`, 6+ ścian na przebieg):** (1) **PO CIEMKU** — chodnik rośnie z każdą ścianą (przodek po 3, 5, 7… 10 lokacjach), a głęboko jest ciemno: `Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie znajdujesz.` + `Zdaje ci sie ze nie ma stad wyjscia.`, GMCP nie podaje wtedy wyjść (choć są — 15.09: „nie ma stad wyjscia" i zaraz `se` do Kuźni); był stop „nie widze drogi powrotnej". Teraz w lokacji niepewnej (`G.wyjsciaPewne`: linia mroku — `gornik-ciemno`, obserwator, paczka tylko koloruje — albo GMCP bez wyjścia, którym właśnie przyszliśmy) idzie NA PAMIĘĆ: z powrotem kierunkiem powrotu, w stronę ściany próbuje kierunku kucia, a `Nie widzisz zadnego wyjscia prowadzacego na <kier. kucia>` znaczy wtedy „tu ściana" (`G.brakWyjscia`), nie stop; `Tam juz przeciez jest wykopane przejscie!` (odpowiedź na `kuj`) = idź dalej. Po ciemku gra gubi drugi przymiotnik rudy (`ciemna skale`, `trzy matowe skaly`) — `G.metal(fraza, rudy)` rozstrzyga po pierwszym, tylko wśród rud tej kopalni i tylko w nazwie z dwóch słów; nierozpoznane `Bierzesz` na nasze `wez rudy` liczy jako `?`. Gracz rzucał potem „sferę blasku" (`Jasna opalizujaca sfera` lata za nim). (2) **Węgiel w rękach** przy kopalni cyny: `wloz rudy do wozu` → `Wloz co do czego?` (węgiel to nie „rudy"), z węglem nie udźwignął bali — przy wozie odkłada teraz wszystko, co niesie, każdy metal swoją komendą (`G.komendyOdkladania`, `G.RUDY[].odkladaj`), a urobek zapisuje kopalni, z której ruda pochodzi. (3) **Ile bali w wozie:** linie `Drewniany bal jest zbyt ciezki…` po `wez bale z wozu` (34, 31, 28…) w trakcie pracy są chowane (`deleteLine`), zamiast nich „w wozie zostalo N bali (starczy na M podpor)" i ostrzeżenie przy ostatniej podporze. (4) `Nie ustawisz wiekszej ilosci bali.` (oba stemple już stoją, opis: `Tunel jest podparty dwoma balami.`) = od razu `wsun bal` (`G.stempleStoja`; był stop „gra nie odpowiedziala na 'ustaw bal'"). Nie umie (brak brzmień): wynoszenia gruzu, odnawiania podpór (`ob podpore`: „…zdola jeszcze wytrzymac okolo czterech dni.”), zawałów |
| `drwal` / `drwal tutaj` / `drwal start [kierunek]` / `drwal stop` (**F9**) / `drwal zasieg [n]` / `drwal odstep [min]` / `drwal obszar wl\|wyl` | **automatyczny drwal** (`modules/drwal.lua`, 07.10.2026; logi `2026-10-07#10-32-27` i `#13-26-02`, „Las sosnowy" pod Samotną Górą; aliasy gracza `/zt` = `zetnij drzewo`, `/oc` = `ociosaj drzewo`, `/wbdw` = `wez bale;wloz bale do wozu`): w lokacji (`zejdz z wozu`) → `ociosaj drzewo` na to, co leży (13:26: zastana `Dorodna sosna.` dała 2 bale bez ścinania; „nic nie leży" = `Nie widzisz takiego drzewa w okolicy.` albo cisza) → `wez bale` / `wloz bale do wozu` do pustej ziemi (`zbyt ciezki` = druga runda, linie schowane) → `zetnij drzewo` (`Ujmujesz mocno swoj … zabierasz sie do pracy.`, 4–6 uderzeń sklejanych z innymi zdaniami, `Drzewo przechyla sie … pada na ziemie.`; w trakcie NIC nie wysyła; cisza `D.SCINANIE_CISZA_S` = zetnij jeszcze raz) → `ociosaj drzewo` do `Nie mozesz juz bardziej obciosac tego drzewa.` (każde `Uzywajac swego … udaje ci sie obciosac <wielka/dorodna/ciezka/lekka> sosne.` = bal na ziemi; drzewo maleje, zostaje „malutka sosna"; 0–6 bali z drzewa) → bale do wozu → następne drzewo; `Nie widzisz takiego drzewa w okolicy.` na ścinanie = lokacja wycięta (zapis w `Database_wldrwal.db`, `lokacje`). **`drwal tutaj`** kończy wtedy; **`drwal start`** = TRYB łazika „drwal" (jak expowisko): `wejdz na woz` → `L.dalej` → łazik jedzie (DFS, odmowy, zasięg `D.ust.zasieg` 6, obszar startu) → `D.juzTu` przepuszcza „nie las" (rodzaj ≠ 8, bez rodzaju — nazwa bez „las") i wycięte niedawniej niż `odstep` (120 min) → w lesie `zejdz z wozu` i robota. Woz jedzie z graczem tylko, gdy ten na nim siedzi — test pilnuje, że żaden ruch nie idzie bez wozu. Zmęczenie (`Jestes zbyt zmeczony by obciosywac drzewa.`): czeka, próba co `D.ZMECZENIE_S` 60 s, GMCP `Fatigue` ≥ 7 wznawia od razu, po 30 min stop. Stop: walka (łazik z `powalce = false`), kondycja ≤ 7, `Musisz miec odpowiednie narzedzie by …` (pęknięty oskard), `Wloz co do czego?` po wzięciu bali (nie ma wozu), `Erm... Slucham?` na `wejdz na woz`, test antybotowy, F9. **Nie wiemy** (brak w logach): co mówi `ociosaj` bez leżącego drzewa, czy da się ciąć z wozu (zawsze schodzi; nieznana odpowiedź na `zetnij` = raz `zejdz z wozu` i jeszcze raz), co mówi pełny wóz, jak szybko las odrasta |
| `kronika` / `kronika sesja` / `kronika wyczysc` | **kronika ran**: per część ciała ile ciosów przeszło, ile stanęło i na czym; parowania wg jakości (przysłówek gry: zgrabnie … niemrawo); rada wg wiki (`Database_wlkronika.db`, zapis buforowany co 30 s) |
| `wl zbrojmistrz` | stan zbrojmistrza: co pamięta z `i`, liczniki kroniki, ile razy odezwał się po `ocen` |
| `lua <kod>` | wykonuje kod Lua (alias Mudleta, np. `lua wl.cleanup()`) |

Zestaw odzywa się też **sam**: po `Zabiles <mob>` sprawdza w bazie, czy z tego
moba wypada coś wartościowego, i wypisuje jedną podpowiedź (`(zb) warto wziąć
z ciała ...`). Gdy nie ma o czym mówić — milczy. Progi: suma ≥ 15, ochrona ≥ 9,
wartość ≥ 100 000 (`wl.zbrojownia.progi`); UNIKAT przechodzi zawsze.
Szuka **dokładnie → po słowie → po gatunku** (ostatnie słowo nazwy,
`wl.lup.gatunek`): Warlock indywidualizuje moby przymiotnikami (98 nazw
na 9 gatunków w jednej sesji), a wyposażenie **noszone** jest gatunkowe
w 100 %. Gatunkowo uogólniane są tylko `skad` z listy `zb.GATUNKOWE`
(`rozklad`, `rozklad-pusty`, `oglad`, `walka`) — rzeczy **przy sobie**
(klejnoty, symbole) chodzą po wielu gatunkach i nie są. I tylko to, co
widziano u **co najmniej dwóch różnych okazów** (`zb.progi.okazy`): boss
„silny wielki gobor" z kirysem w poświacie dawał 50 fałszywych podpowiedzi
na 50 zwykłych goborów w jednej sesji (16.09.2026).

**Uwaga:** `/reload` **z ukośnikiem** to alias paczki `warlock_scripts`
(`load_scripts(true)`) — co innego niż nasz `reload`.

## Testy

```bash
lua5.1 tools/tests/unit.lua              # 49 asercji na rdzeniu (w tym wyciek triggerow zlozonych, bramka po deleteLine)
lua5.1 tools/tests/wspolne.lua           # 126 asercji na warstwach wspólnych (w tym kilka tabel w jednej bazie: db:create wymazuje schemat)
lua5.1 tools/tests/ocen.lua              # 201 asercji na tekscie Z EKRANU (w tym listy czesci ciala w pancerzu)
lua5.1 tools/tests/surowe.lua            # 57 asercji na PRAWDZIWYM strumieniu z gry
lua5.1 tools/tests/zbrojownia.lua        # 129 asercji: log -> baza -> wyszukiwarka (w tym regula dwoch okazow)
lua5.1 tools/tests/lup.lua               # 118 asercji na komunikatach o łupie i kluczu gatunkowym (w tym bale z wlasnego wozu = pojemnik, 'Bierzesz zamach' to nie lup)
lua5.1 tools/tests/wzorce.lua            # 937 asercji na SAMYCH WZORCACH triggerów
lua5.1 tools/tests/najemnik.lua          # 95 asercji: bramka „to nie ja, to najemnik"
lua5.1 tools/tests/walka.lua             # 161 asercji: broń mobów z linii walki -> baza, sprzatanie katalogu
lua5.1 tools/tests/podreczny.lua         # 208 asercji: klawisz kontekstowy ctrl+\ (brama/woda/balon/STATEK/zrodelko/oczko wodne/kowal/sklep-karczma -> /tab)
lua5.1 tools/tests/zielnik.lua           # 324 asercje: slownik ziol na 51 opisach z gry, trzy formy znaleziska, kwiat paproci, dwa gatunki pod jedna nazwa, liczba mnoga (tylko po liczebniku 2-4, naprawa dopelniaczy), import
lua5.1 tools/tests/plecak.lua            # 208 asercji: klasyfikacja po rzeczowniku, liczebniki, rysunek rowno z oknem, przejecie po paczce, dopiski z wiki, wszystkie frazy kontynuacji (skrzynia 20.09 -> 26 rzeczy), blat (huba), regal/sloj/skrzyneczka
lua5.1 tools/tests/legendy.lua           # 233 asercji: wiedza z wiki - odmiana, runy potwierdzane opisem, 66 unikatow, typy, warstwy, sloty
lua5.1 tools/tests/zbrojmistrz.lua       # 124 asercje: manekin z linii "i", bramka najemnika, kronika ran na zdaniach z logow, glos po ocen
lua5.1 tools/tests/kalendarz.lua         # 277 asercji: zegar na 14 odczytach 'data' i 7 wschodach/zachodach z logow, rozbior linii, modele ksiezyca, korekta 'data' do krawedzi dnia, okna kwiatu paproci, alarm, pelnia 21.09 (tolerancja przy polnocy, przeskok fazy = pomiar polnocy, samonaprawa z bazy, lesny zachod)
lua5.1 tools/tests/sloiki.lua            # 232 asercje: adresowanie sloikow ('b' to nie sloik), reguly, sortowanie w locie, przesyp + odpowiedzi gry (Bierzesz 50 / Wkladasz 13 -> zwrot 37), licznik z linii 19.09.2026, nowy sloik po pelnym (wez sloik z plecaka, przesuniecie liczników i regul, brak zapasu, zajety, reguly w dol przy chowaniu, pojemnik sloik/woreczek/plecak, sufit numeracji z 'Masz przy sobie')
lua5.1 tools/tests/bossowie.lua          # 191 asercji: slownik w kazdym przypadku gramatycznym, tabliczki kapitana (60 przydomkow, rozbior doslownego pliku), dziennik zabic, alarm raz na 10 min, karta na tablicy
lua5.1 tools/tests/lazik.lua             # 482 asercje (w tym F9 zatrzymuje gornika): lazik na symulowanym swiecie (7 lokacji z petla i slepymi uliczkami, GMCP przez handlery z idprev, timery z zegarem, sloiki naprawde zaladowane): regula 3/2, DFS+BFS, odmowy trwale/chwilowe, watchdog + spozniony Room.Info, zajety z rosnacym odstepem, stop/pauza, teren (rodzaj 14 po nazwie, woda), wroc/pomin w drodze, mapa trwala, pelny sloik -> czeka na wymiane sloika,
                                         #   WALKA = PAUZA (27.09): 'atakuje cie' nie zatrzymuje, znalezisko w trakcie walki policzone,
                                         #   powrot po 'Zabiles' / 'Gorzom zabil' / 'Uspokajasz sie' / 'Uciekles', nastepny przeciwnik odklada powrot,
                                         #   walka w trakcie ruchu (krawedz zapisana), panika (oczekujRuchu), smierc najemnika = stop,
                                         #   watchdog 5 min, 'po-walce wyl' = dawne zachowanie;
                                         #   WODA PO TEKSCIE (log 27.09, GMCP o wodzie milczy): wpadniecie -> 'brzeg' po 0,2 s,
                                         #   ponowienia co 3 s, znalezisko z wody policzone, cisza 8 s = lad, stop po 6 probach,
                                         #   mob wylaniajacy sie z wody to NIE wpadniecie, 'Przeplywasz na zachod' to nie wyjscie
                                         #   CZYNNOSC W TOKU (02.10): ruch i szukanie czekaja na oprawianie (wl.lowiectwo.zajete)
                                         #   i na modlitwe (linie startu/konca), bezpiecznik 5 min, odbity ruch 3/6/12/24 s, stop po 60 s
                                         #   SKONCZONY PRZEBIEG (05.10): start po 'przeszukalem wszystko' = NOWY przebieg (dawniej
                                         #   'wznawiam' i stop w tej samej sekundzie, 8x w logu 04.10), start z innego obszaru = nowy
lua5.1 tools/tests/lowiectwo.lua         # 334 asercje: oprawianie cial na liniach z gry (strzyga: 3 zeby i 2 lopatki z jednego ciala),
                                         #   kolejnosc prob pewne/nowe/awans/ponowka, awans umiejetnosci otwiera pudla, cisza NIE jest pudlem,
                                         #   "nie ma" po udanym wycieciu nie zatruwa wiedzy, gra przechodzi na inne cialo, uspienie triggerow profilu
                                         #   nauka BIERNA (gracz cial starym /low - i tak sie uczymy z 'Zaczynasz ...')
                                         #   WIELE CIAL (29.09): 'z drugiego ciala' (forma z logu), swieze cialo jest PIERWSZE,
                                         #   rejestr lokacji (zabicie / pogrzeb / rozklad), pominiecie ciala juz obrobionego,
                                         #   'Nie ma tu niczego takiego.' konczy lokacje, tnij [nr] i tnij wszystkie
                                         #   ctrl+L WOLANY JAKO KLAWISZ (nie przez L.komenda) - tak sie wydal blad z 29.09:
                                         #   klawisz szedl przez L.tnij(nil) bez opcji i dalej oprawial tylko ostatnie cialo
                                         #   /om: same 'odloz <czesc>' i NIC poza tym (test pilnuje, ze nie ma wloz/otworz/sakwy),
                                         #   komplet nazw z wpisu gracza, formy nieregularne (ucho/oko/kiel/zab), nauka nowej formy
                                         #   W WALCE NIE TNIE (02.10): auto odklada do konca walki, wstrzymaj + wznow z 'zrobione',
                                         #   'zaraz oprawiam' od pierwszej chwili, stop i nowa lokacja odwoluja odlozone
                                         #   NAJPIERW PRZESZUKANIE (02.10): rozbior 10 list z logow (pojedyncza do 'wytnij',
                                         #   'piec paznokci', 'dwoje uszu'), 'wytnij' tyle razy, ile gra podala, ZERO 'wyrwij',
                                         #   'Nie udalo ci sie...' = puste cialo, 'przeszukaj drugie cialo', sprawdzanie czesci,
                                         #   ktorych przeszukanie nie zglaszalo, brak pudel po przeszukaniu, zapas bez odpowiedzi
lua5.1 tools/tests/kolory.lua            # 101 asercji: kolorowanie walki - cztery osie na 56 liniach Z GRY (kto kogo, jaka sila, jaki zywiolak),
                                         #   piec drabin o roznej dlugosci (8/7/9/6/7) na jednej skali 1-9, granica slowa ("muskularny" to nie "muska"),
                                         #   drabina manewrow rapiera zmierzona medianami do zgonu, lanca i leczenie ODPUSZCZONE (naleza do magia.lua),
                                         #   cyfra sily idzie PO selectString (inaczej przesunelaby kolumny) i PRZEZ decho, nie cecho, liczniki /stats def, wygaszenie starych malarzy
lua5.1 tools/tests/expowisko.lua         # 567 asercji: walka na symulowanym expowisku (GMCP jak w paczce: Nums = obecni, Data = DELTA, sztuczny zegar):
                                         #   regresje z gry 26.09: rejestr obecnych z Nums (mob w Data, ale nie w Nums, sie NIE liczy), region z podobszarow,
                                         #   kto jest mobem/druzyna/graczem/cialem, biala lista na obszar (ORKI NA ORCHII odsiane), tryb sam vs zaslona,
                                         #   szeregi (juz zaslonieta / bez miejsca / cooldown / brak najemnika), leczenie najemnika z dwoma cooldownami,
                                         #   nowy mob w trakcie walki, panika moja i najemnika, prog zdrowia, watchdogi, runda po respawnie
                                         #   REGULA DWOCH KRESEK (prog 11/13), brak leczenia z 1. szeregu, 'jedna z ran' = za wczesnie,
                                         #   mana -> przed najemnika zamiast leczenia, ODWROT: zablokowana ucieczka, nie wracam w walke,
                                         #   leczenie bez ruchu, powrot tam, skad uciekalem, panika bez stopu
                                         #   SMIERC GORZOMA 27.09: limit celow (12 zabilo, 7 sie udalo), bramka many, zaslona nie kasuje
                                         #   swiadomego wyjscia przed najemnika, kondycja NAJEMNIKA jako powod odwrotu, posilki w trakcie walki,
                                         #   smierc najemnika = stop (stary wzorzec nie lapal 'Jednooki dojrzaly hobgoblin zabil Gorzoma.'),
                                         #   LIMIT CELOW NA OBSZAR (28.09): wpis obszaru > wpis regionu > ogolny, 3 cele przy limicie 2 = mijam,
                                         #   'makscelow wszedzie' nie rusza wpisu obszaru, 'makscelow usun' kasuje, karta i skladnia
                                         #   MAGIA I MANA (29.09): lista czarow gry ('mustaw') - nauka listy z wypisu, wl/wyl/auto/nie,
                                         #   ranny najemnik zdejmuje liste nawet przy pelnej manie (wspolny cooldown modlitw), odstep,
                                         #   manaWalka 0 = bije przy manie 0/11 (zgloszenie 29.09), powrot za najemnika gdy wyzdrowial,
                                         #   pierwszy szereg jako OSTATECZNOSC (najpierw 'mustaw czysc', przod dopiero po 30 s),
                                         #   watchdog ciszy: 60 s wymiany ciosow NIE zatrzymuje, prawdziwa cisza dalej zatrzymuje
                                         #   ODMOWY NA 'gzabij wszystkich' (29.09): 'Chcesz zaatakowac <najemnik>' = wszystko juz
                                         #   zaatakowane (faza walka, BEZ ponawiania; trup/nowy cel zdejmuja znacznik),
                                         #   'Spokojnie... walka dopiero sie zaczela' = ponow po 2,5 s i nie licz proby
                                         #   ZGLOSZENIE 02.10 (z zaladowanym lowiectwem): zasadzki tylko w regionach z zapowiedziami
                                         #   (Gobory nie czekaja, Moria tak, Gundabad uczy sie z pierwszej zapowiedzi, 'czekaj tu wyl'
                                         #   wygrywa), piec brzmien zapowiedzi, zapowiedz po walce i tuz przed ruchem; bicie PO DRODZE
                                         #   (trasa przerwana, 9 celow przy limicie 8 = mijam), nowy mob w ciszy po walce, atak w pauzie;
                                         #   SOLO (bez zaslony, bez leczenia w walce, doleczanie po walce, 'Alez nie masz zadnej druzyny!',
                                         #   dwa wejscia = solo, powrot najemnika), leczenie na miejscu zamiast stopu; MAGIA WYL (zero
                                         #   rzucen, odwrot najemnika jak bez many, odpoczynek bez czarow); lowiectwo: lazik czeka na ciecie,
                                         #   cialo w walce czeka do jej konca, atak w trakcie oprawiania wstrzymuje je i wznawia po walce
                                         #   WESPRZYJ NAJEMNIKA (03.10, linie z logu 2026-10-03#08-10-15, z zaladowanym malarzem walki):
                                         #   ucieczka mojego celu -> 'wesprzyj najemnika' w ~1 s, 'Wspierasz Gorzoma ...' zamyka sprawe,
                                         #   bijac co 2 s - zadnej wysylki, nowy cel / moj cios po ucieczce odwoluje, ZALEGLY cios sprzed
                                         #   ucieczki (kolejnosc triggerow w Mudlecie) NIE odwoluje, 'Twoj cel zniknal...', 10 s bez ciosu
                                         #   -> wysylka i nie czesciej niz co 10 s, 3 proby na ucieczke, ostatni uciekl / solo / 0 = nic,
                                         #   bramka najemnika ('Wspierasz Indre' po /nw to nie ja), bez malarza: co 10 s profilaktycznie
                                         #   KONIEC PRZEJSCIA (05.10, zgloszenie 'staje, bo uwaza, ze wybil'): odstep 0 -> ramka
                                         #   'KONIEC PRZEJSCIA' + F10 = nowe przejscie (regresja z logu 04.10); odstep > 0 -> faza
                                         #   'odrodzenie' PILNUJE lokacji: mob w GMCP -> bije od razu, bez zdarzenia GMCP -> puls 10 s,
                                         #   atak (PONOWNIE) w 0,3 s, zapowiedz zasadzki -> 'czekam', komunikat raz na czekanie, nowa runda
lua5.1 tools/tests/bron.lua              # 79 asercji (w tym oskard to nie bron do wymiany): PEKNIETA BRON (05.10) na liniach z logow: Twoja bron -> 'odloz zlamane bronie',
                                         #   'wez miecz z plecaka', 'dobadz miecza' (NIE 'odloz miecz' - ostrze w drugiej rece), podsumowanie
                                         #   wymieniony / BRAK zapasu / niedobyty / po 5 s, bron najemnika i moba = nic (mob nawet bez alarmu),
                                         #   bron magiczna ('Kiedy dobywasz ...'), 'Wydobywasz' to nie dobycie, bramka najemnika, dwie bronie
                                         #   naraz = dwie rundy, tarcza bez wymiany, 'bron wyl' = sam alarm (krzyk wraca), trwalosc, karta
lua5.1 tools/tests/medrzec.lua           # 110 asercji (w tym test zatrzymuje gornika i drwala): TEST ANTYBOTOWY (06.10) na liniach z trzech wizyt (14.09 zdany z pomylkami,
                                         #   21.09 zdany, 06.10 oblany): alarm raz na wizyte (spis obecnych + powitanie), lazik staje
                                         #   (tylko na 'Tajemniczy surowy medrzec.'), dzwiek co 30 s do pierwszego pytania, dymek co 2 min,
                                         #   'Mowisz:' / 'Mozesz odpowiedziec tylko wtedy' -> podpowiedz 'wypowiedz', ZDANE / OBLANE,
                                         #   20 min bez odzewu, cisza, test, karta, kontrakty playSoundFile/showNotification/alert, ZERO send
lua5.1 tools/tests/kuc.lua               # 180 asercji: KUC I WOZ (07.10) na liniach z logow 07.10: 'kuc zaprzeg' w kolejnosci z logu
                                         #   (oglowie, wodze, zaprzegnij, 'prowadzony' -> kpusc RAZ -> zaprzegnij, wejdz na woz), nic na oslep
                                         #   (cisza 3 s = dalej), odmowy oglowia/wodzy nie przerywaja, brak kuca/wozu = STOP, prowadz/pusc/stop,
                                         #   'zajety' (ponowienie, limit, cudze w odstepie), reczne komendy = sam stan, bramka najemnika,
                                         #   miejsce wozu z GMCP trwale, bale/kucie nie pchaja serii, 'kuc na zachod' idzie do gry, karta, spis
                                         #   PIERWSZY RAZ W GRZE (log 20:40): 'Erm... Slucham?' na zaprzeganie/wsiadanie = STOP 'nie ma tu wozu?'
                                         #   (bez 'wejdz na woz'), przy oglowiu nie pcha; prowadz z uprzeza na kucu = 'gotowe' (juz bylo)
lua5.1 tools/tests/gornik.lua            # 228 asercji: AUTOMATYCZNY GORNIK (07.10) na SYMULOWANYM swiecie z logow 07.10
                                         #   (stok + woz, wejscie stale, przodki; serwer odpowiada z opoznieniem liniami z gry; GMCP Info+Glance):
                                         #   rudy po odmianie, 'Masz przy sobie', nauka komendy wejscia (sysDataSendRequest), dwa pelne cykle
                                         #   (bale, podpora z gwozdziami z plecaka, kucie, wez rudy, woz, limit), W TRAKCIE KUCIA ZERO KOMEND,
                                         #   ruda po drodze, kopalnia wegla (wyjscie 'kopalnia', wez wegle), stopy: pusty woz, 2 bale, bez
                                         #   gwozdzi, bez oskarda, walka, zdrowie, odbity ruch, kucie staje; /gs, gornik nowa, stary Gornik uspiony
                                         #   PIERWSZY DZIEN W GRZE (log 20:40): CIEMNY przodek (GMCP bez wyjsc - proba 'w', odmowa = sciana,
                                         #   powrot na pamiec), ciemny chodnik po drodze, GMCP z za mala liczba wyjsc + 'Tam juz przeciez jest
                                         #   wykopane przejscie!', linia mroku PRZED Room.Info (obie kolejnosci), rudy po ciemku ('ciemna skale'),
                                         #   wegiel w rekach przy kopalni cyny (obie komendy odkladania, urobek kopalni wegla), 'w wozie zostalo
                                         #   34 bali' (34 linie schowane), ostatnia podpora, 'Nie ustawisz wiekszej ilosci bali.' -> wsun bal
lua5.1 tools/tests/drwal.lua             # 122 asercje: AUTOMATYCZNY DRWAL (07.10) na SYMULOWANYM lesie z logow 07.10 (z lazikiem, kucem
                                         #   i gornikiem zaladowanymi obok): ociosaj zastane -> zetnij -> 'pada' -> ociosaj do 'Nie mozesz juz
                                         #   bardziej' -> wez/wloz bale -> nastepne drzewo -> 'Nie widzisz takiego drzewa' = koniec; W TRAKCIE
                                         #   SCINANIA ZERO KOMEND; udzwig 4 + 2 (linie schowane), zastana 'Dorodna sosna' i bal na ziemi, zejscie
                                         #   z wozu (wiadome i nie), zmeczenie (czeka, GMCP wypoczety wznawia), stopy: narzedzie, brak wozu,
                                         #   walka, scinanie staje, 'zajety'; DRWAL START: trzy lokacje lasu lazikiem, na woz przed kazdym
                                         #   ruchem (zaden ruch bez wozu), sciezka przejechana, koniec lasu = spokojny koniec, drugi przebieg
                                         #   omija wyciete, odstep 0; F9, karta, gornik nie rusza linii drwala
lua5.1 tools/tests/smoke.lua [katalog]   # pełne załadowanie x3, brak duplikatów
luac5.1 -p <plik.lua>                    # sama składnia
python tools/migrate.py                  # regeneracja modułów z XML-a
python tools/rozwin_log.py <log.txt>     # składa zawinięte linie logu z powrotem

# wzorce na PRAWDZIWYM logu z gry (pełne PCRE, nie podzbiór):
lua5.1 tools/tests/dump_wzorce.lua | python tools/sprawdz_wzorce.py <log.txt>
```

**`wzorce.lua` sprawdza co innego niż reszta.** Wszystkie pozostałe testy wołają
funkcje wprost, z pominięciem wzorca triggera — i dlatego przepuściły usterkę,
przez którą gałąź rytuału pogrzebowego nie odpaliła w grze ani razu przy
dwunastu rytuałach. `wzorce.lua` bierze **zarejestrowane** wzorce (ładowane
z `modules/enabled.lua`, nie z listy przepisanej w teście) i sprawdza je na
prawdziwych liniach z logu.

Dopasowuje je `tools/tests/zaslepka_rex.lua` — tłumacz **wąskiego podzbioru**
PCRE, który na wszystkim spoza podzbioru zwraca „nie umiem ocenić" zamiast
zgadywać. To nie jest cicha luka: test **wypisuje co do jednego** wzorce, których
nie umiał ocenić, i podaje ich liczbę.

Te trudniejsze wzorce (lookaheady, `{n,m}`, leniwe kwantyfikatory, `\b`) sprawdza
druga droga — `tools/sprawdz_wzorce.py`, która przepuszcza je przez `re` Pythona,
czyli silnik rozumiejący całe PCRE. Sprawdza dwie rzeczy: czy **każdy trigger
łapie własną próbkę** (próbki są przepisane dosłownie z gry, więc trigger, który
nie łapie własnej próbki, nie złapie niczego) oraz ile trafień daje na całej
sesji. **Po dołożeniu nowego wzorca uruchom obie drogi.**

Lua 5.1 i `luac5.1` nie są zainstalowane w systemie, a **LuaBinaries
z SourceForge nie da się już pobrać** (27.09.2026: każde z 21 sprawdzonych
lustr oddaje stronę HTML zamiast zipa, także z `?viasf=1`). Droga, która
działa: paczka `lupa` z PyPI ma wbudowany interpreter **Lua 5.1**
(`lupa.lua51`). `pip` nie ma tu zaufanych certyfikatów, więc koło niego:
URL koła z `Invoke-WebRequest https://pypi.org/pypi/lupa/json`, potem
`python -m pip install --no-index --no-deps --target <katalog> <plik.whl>`.
Zastępnik CLI (`python lua51.py plik.lua`, `... -p plik.lua`) trzeba napisać
raz w scratchpadzie; **dwie pułapki**: `locale.setlocale(locale.LC_ALL, "C")`
przed utworzeniem `LuaRuntime` (inaczej osadzony interpreter dziedziczy cp1250
i `string.lower` psuje polskie litery — oblewa asercję o `wl.txt.male`),
oraz `LuaRuntime(encoding=None)` ze ścieżkami jako `bytes`. Cały zestaw
testów na tym przechodzi. `migrate.py` bierze ścieżkę do `luac` ze zmiennej
`LUAC`.

## ⚠ GRA NIE PODAJE LICZB

To jest najważniejsza rzecz o tym projekcie i kosztowała trzy rundy poprawek.

Warlock opisuje przedmioty **prozą**: „Jest on przyzwoicie wywazony i malo
skuteczny, dodatkowo wyjatkowo zle nadaje sie do parowania ciosow…".
Tabelkę `Wywazenie: … [6/14]`, `Suma: 11`, `[9/10]`, `[0-4h]` oraz
`EFEKTY SPLUGAWIENIA: [ +2 ] obrazenia` **dorabiają skrypty**: paczka
`warlock_scripts` (`triggers/ekwipunek.lua`) i własny `efekty_new.lua`
użytkownika. Robią to przez `deleteLine()` + `cecho()`, a **echo nie przechodzi
przez triggery** — nasz zestaw tych linii nie widzi nigdy.

**Wniosek praktyczny:** log wklejony z ekranu to NIE jest to, co dostają
triggery. Jedyne wiarygodne źródło to zrzut z `wl ocen surowe`
(`tools/tests/logi/ocen_surowe_z_gry.txt`). Zanim napiszesz wzorzec na
podstawie wklejki — sprawdź, czy tej linii nie wyprodukował inny skrypt.

## ⚠ DRUGA PUŁAPKA: LOG JEST POŁAMANY NA 100 ZNAKACH

Niezależna od poprzedniej i równie kosztowna. Pliki `profiles/Warlock/log/*.txt`
mają linie zawinięte na 100 znakach — **robi to Mudlet przy wyświetlaniu, nie
serwer**. Trigger dostaje linię **niezawiniętą**.

Dowód jest w repo: `tools/tests/logi/ocen_surowe_z_gry.txt` to zrzut zmiennej
`line` prosto z triggera (`modules/wspolne/bloki.lua` czyta `rawget(_G, "line")`)
— są tam linie po **506, 435 i 247** znaków. Ta sama treść w logu `.txt` jest
pocięta na kawałki po ≤100.

Dotyczy to każdego długiego komunikatu: `Cialo X rozklada sie, … w postaci A, B
i C.` (226–346 znaków), `Zauwazasz przy nim A, B i C.`, całej ceremonii rytuału
pogrzebowego (jedno zdanie, cztery linie na ekranie), opisów przedmiotów.

**Nigdy nie przepisuj wzorca wprost z logu `.txt`** — przepiszesz urwane zdanie.
Najpierw `python tools/rozwin_log.py <log.txt> <wynik.txt>`; w wyniku każda
linia ma prefiks `<nr_fizyczny>|` albo `<nr>+<ile_doklejonych>|`. Rekonstrukcja
jest heurystyczna: ok. 1% sklejek jest fałszywych (dwie osobne wiadomości
bojowe w jednej linii) i poznaje się je po początku innej wiadomości w środku.

Przeliczaniem słów na liczby zajmuje się `wl.skale`, gdzie te same drabiny są
przepisane 1:1 z tamtych skryptów — żeby liczby zgadzały się z tym, co
użytkownik widzi na ekranie.

## ⚠ ZEGAR GRY TO CZAS REALNY (kalendarz, 17.09.2026)

**Doba gry = dokładnie 7200 s**, a jej początek wypada (wrzesień 2026)
o realnej godzinie nieparzystej + 20 min 30 s CEST (01:20:30 UTC mod 2 h).
Zmierzone na 27 logach: 14 odczytów `data` z sześciu dni zgadza się co do
dnia z jednym liniowym zegarem, wschody i zachody powtarzają się co 120 min
± 1 min. Kotwica: DOY 81 roku 273 = 16.09.2026 19:20:30
(`K.KOTWICA_DOMYSLNA`). Odpowiedzi `czas` są **rozmyte** (przy zachodzie
„pomiedzy dwudziesta a dwudziesta pierwsza" pada od ~19:50; „polnoc" pod
drzewami o 01:00) — do strojenia służą wyłącznie wschody/zachody.

**Ale zegar gry STAJE, gdy stoi serwer** (`tools/tests/logi/kalendarz_styczen_2026.txt`,
zapiski użytkownika 24–26.01.2026 z czasem realnym): od stycznia do września
gra naliczyła o ~10 dób (21 h) mniej niż upłynęło realnie, a faza doby była
inna (granica doby o nieparzystej + ~30 min CET); nawet między 24.01 a 26.01
przesunęła się o +14 min. Model jest więc ścisły **między restartami** —
moduł przestawia fazę z dwóch zgodnych wschodów/zachodów (dużych odchyłek),
`data` poprawia dzień, `kalendarz ustaw HH:MM` ręcznie. **Faza księżyca
zależy od dnia roku** (styczeń: nów DOY 182/210 = 70 + k·28; wrzesień: DOY 70)
— przy liczeniu od bezwzględnego dnia z rokiem 366-dniowym styczeń nie
pasowałby (równoważnie: rok 364-dniowy, Kart-ran 4 dni — `data` to kiedyś
rozstrzygnie na przełomie roku). Jesień: wschód ~07:00, zachód ~17:00.

**Logi nie mają znaczników czasu.** Czas realny linii odtwarza się z kotwic:
nagłówek sesji (dokładny), mtime pliku (koniec), i zdarzenia z naszych baz
sqlite dopasowane do linii (`ocen`, znaleziska, bossowie). **Kolumna
`kiedy` w bazach jest w UTC** (sqlite `CURRENT_TIMESTAMP`) — do czasu
polskiego +2 h latem. Wiersze `walka`/`rozklad` są kluczowane (klucz = mob,
rzecz, lokacja) — ich `kiedy` to PIERWSZE wystąpienie w danej lokacji, więc
jako kotwice bywają mylące; pewne są `ocen` (`przedmioty.kiedy` = ostatnia
ocena) i zabicia bossów. Zbiór: `tools/tests/logi/kalendarz_obserwacje.txt`.
**Najlepsza kotwica (06.10.2026): licznik zabić paczki** — `Database_counterlog.db`,
tabela `counter2_log`, **każde** Twoje zabicie z sekundą (`hour` = czas polski,
`changed` = UTC); wiersze idą 1:1 z liniami `Zabiles …` w logu (sesja 05–06.10:
1920/1920, zgodne gatunki). Czas niosą też linie paczki `(skrypty): [dd/mm
hh:mm:ss] Wlasnie wbiles postepy` i jej tabela postępów (`Aktualny czas`).
W Morii, gdy nikt nie ginie: linie `Dum... Dum...` co ~42 s, prawie bez
rozrzutu (21±1 na 15 min). Bazy czytaj `?mode=ro` — Mudlet zwykle chodzi.

Mudlet potrafi zacząć plik logu **później niż połączenie** (14.09: połączenie
08:51, log od 09:08) i dzielić jedną sesję na kilka plików — nagłówek to czas
utworzenia pliku, nie logowania.

**19.09.2026 (pierwsza pełnia z modułem):** granica doby ≈ 09:31–09:34 real
(przesunięta o ~+10 min względem 16.09 — serwer stał). `data` czytane wokół
północy gry musi przesuwać zegar o minuty, nie o doby (patrz `K.poDacie`).
Odpowiedzi `czas` są spóźnione względem słońca: „pomiedzy piata a siodma"
przy słońcu tuż nad horyzontem (wschód 04:00); „pomiedzy dwudziesta
a dwudziesta pierwsza" z „tarczy slonecznej znikajacej" = dokładnie zachód
20:00 (użytkownik ustawił wtedy 21:00 → zegar godzinę z przodu; `czas`
podpowiada teraz `kalendarz ustaw 20:00`). Księżyc w pełni wschodzi co dobę
później: DOY 111 o 20:15 wysoko na południu, DOY 114 o 17:00 „tuz nad
wschodnim", o 21:25 „wysoko nad poludniowym", o ~02:55 „tuz nad zachodnim".
W lesie słońce ma własne zdania: „Slonce, polyskujac czerwienia, zachodzi."
i „Slonce wznosi sie nad horyzontem, jasne promienie…" (dodane do triggera).

## Warstwy wspólne — używaj ich, nie pisz od nowa

W `modules/wspolne/` stoi fundament z kroku 2 planu. **Zanim napiszesz własny
`trim`, własny zapis do pliku albo własne zbieranie linii — sięgnij tutaj.**
Pełny opis: `README.md`, sekcja „Warstwy wspólne".

- `wl.txt` — `trim`, `stripAnsi`, `stripTags`, `nbsp`, `squeeze`, `clean`,
  `ascii`, `male`, `norm`, `pusta`, `split`. Dwie zasady: `clean` do
  **parsowania** (zostawia odstępy w środku linii), `norm` do **porównywania**
  i jako klucz do bazy (ASCII, małe litery, pojedyncze spacje).
- `wl.baza.otworz{...}` — trwały zapis nad `db:` Mudleta. `:dodaj` do logów
  zdarzeń, `:zapisz` do katalogów (nadpisuje wg `klucz`). Poza Mudletem sama
  przechodzi na magazyn w pamięci, więc moduły na niej oparte są testowalne.
  Kilka tabel w jednej bazie jest w porządku (warstwa trzyma schematy
  i podaje `db:create` pełny zestaw), ale **to ona musi je otwierać** — gołe
  `db:create` na tej samej nazwie zabiera schemat poprzednim tabelom.
  **Testuj przeciwko `tools/tests/zaslepka_db.lua`** (kontrakt `db:` z `DB.lua`
  4.19.1, razem z wymazywaniem schematu przez `db:create`), a nie tylko na
  silniku pamięciowym — ten drugi sam definiuje, co
  znaczy „bez kryteriów", i przepuści błąd, który sqlite odrzuci.
- `wl.blok.nasluchuj{...}` — wieloliniowe bloki (opis z `ocen`, `ob`, receptura).
  Pod spodem `wl.blok.zbieracz{...}`: czysta maszyna stanów, bez Mudleta —
  to ją testuj, karmiąc `:linia(tekst)`. Wszystkie nasłuchy dzielą **jeden
  stały trigger** łapiący każdą linię; nic nie jest tworzone ani ubijane
  w trakcie bloku (poprzednia wersja gubiła przez to całe bloki).
  **Pusta linia NIE jest w Warlocku końcem bloku** — w `ocen` stoi w środku,
  a ile ich będzie, zależy od przedmiotu (zmierzone: broń 3, zbroja 2,
  pierścienie 2 i 3). Dlatego `koniec = false` + `bezczynnoscMs = 400`:
  blok zamyka cisza albo start następnego (`restart = true`).
- `wl.zbrojownia` — baza przedmiotów (`Database_wl_przedmioty.db`,
  `Database_wl_znaleziska.db`). Wypełnia się sama, gdy oceniasz; lokacje
  bierze z `gmcp.Room.Info` (nazwa / obszar / id) dostarczanego przez paczkę
  `warlock_scripts` — nie parsujemy opisów lokacji. W grze: komenda `zb`.
- `wl.lup` — rozbiór komunikatów o łupie. **Broń i zbroje pojawiają się, gdy
  CIAŁO SIĘ ROZKŁADA** (`Cialo X rozklada sie, … w postaci A, B i C.`), a nie
  przy `Bierzesz` — to tamten komunikat odpowiada na „gdzie znaleźć". Pułapka:
  zdanie rytuału pogrzebowego też zawiera „z ciala X", więc wzorzec musi być
  zakotwiczony na `Bierzesz`. Nazwy przychodzą w **dopełniaczu**, a katalog ma
  **mianownik** — łączy je `wl.lup.rdzen` + `wl.lup.toSamo`. **Własny wóz to
  pojemnik jak plecak** (`POJEMNIKI`, 07.10.2026): zaprzężony nazywa się
  „…wozu zaprzegnietego w wlochatego krepego kuca", więc `rodzajPojemnika`
  odcina ogon „zaprzegniet… w …" przed sprawdzeniem ostatniego słowa — bez
  tego bale z wozu szły do katalogu jako „ziemia" z wozem i kucem w nazwie bala. Linia z rąbania drzewa `Bierzesz zamach i z calej sily rabiesz w drzewo, …` to nie łup (`lup.linia` → nil; do 07.10 dawała dwie „rzeczy” na lokację, 8 wierszy).
- `wl.skale` — słowa Warlocka na liczby (wyważenie, skuteczność, parowanie,
  krytyki, szybkość, stan, okres użytkowania, siła efektów). Ta sama
  14-stopniowa drabina przysłówków obsługuje też ochronę zbroi.
  **Sekcja WALKA** (27.09.2026): `s.rana(linia)` → siła ciosu z **siedmiu**
  drabin przepisanych 1:1 z paczki (`opisy_rany` × 5, spec szermierza, spec na
  żywiołaki) plus **`specRapier`** — rodzina słów, której paczka nie zna
  (`broczaca krwia dziure`, 1 191 linii bez koloru; kolejność i siła zmierzone
  medianami liczby linii do zgonu, jak drabina lancy w `magia.lua`).
  Każda drabina ma inną długość (8, 7, 9, 6, 7), więc `s.mocRany` przelicza je
  na **jedną skalę 1–9** — 0 jest zajęte i znaczy „cios nie wszedł".
  Dopasowanie po **najdłuższej frazie** i z granicą słowa: bez tego `muska`
  trafiałoby w nazwę moba „muskularny" (2 643 linie). Druga osoba
  (`nacinasz`, `tniesz`) stoi w tabeli **wprost** — dwanaście form
  zmierzonych, reszta przez tę samą, widoczną regułę odmiany; paczka dorabia
  ją sobie, odcinając końcowe „sz", co działa tylko przy jednym słowie na „sz"
  w linii. `s.zywiolak(linia)` → ogon zależny od **żywiołaka broni** (lód /
  ziemia / iskra / ogień / światło / mrok, 2 667 linii — dotąd zupełnie
  bezbarwnych), `s.celnosc` (6 stopni) osobno, bo mocny cios rzucony
  niezdarnie boli tyle samo.
- `wl.kolory` — **jedna paleta na cały zestaw** (`modules/wiedza/kolory.lua`).
  Cztery osie walki × 10 szczebli (`K.rgb(os, moc[, przesuniecie])`), tło tylko
  na dziewiątce (`K.tlo`), żywiołaki (`K.rgbZywiolu`), leczenie i reszta magii
  (`K.LECZENIE`, `K.MAGIA_INNE`, `K.lanca(stopien)`), cyfra siły przed linią
  (`K.znacznik`) i jej legenda słowami (`K.OPIS_MOCY` — bez niej cyfra jest
  tak samo niema, jak było `[SZ 1/9]`).
  **Znacznik idzie przez `decho`, nie `cecho`** — Mudlet rozwija drugi argument
  `prefix()` przez `insertFuncs` (`GUIUtils.lua:2252`), a rodzina „c" rozumie
  tylko **nazwy** kolorów; trójka składowych `<62,107,120>` to składnia rodziny
  „d". Pomyłka nie wywala błędu: znacznik wypisuje się **dosłownie** w treści
  linii (zmierzone w grze 27.09.2026 — na ekranie stało
  `<62,107,120>[CIOS 0/9] Wyprowadzasz ciecie ...`). **Zasada: barwa mówi KTO KOGO, jasność mówi JAK MOCNO.**
  Hierarchia wynika z pomiaru udziału w tekście walki, nie z gustu: `wróg →
  najemnik` to 44 % linii (z tego 11 194 to ciosy, które nie weszły) i dlatego
  jest przygaszony, a `wróg → ja` to 5 % i dlatego dostaje czerwień oraz
  jedyne tło. Jasność **rośnie** z siłą — pierwsza wersja gradientu w
  `magia.lua` ściemniała i dolne stopnie ginęły na tle. Kto dokłada nową
  barwę do zestawu, dokłada ją TUTAJ, a nie obok.
- `wl.walkaKolory` — jeden malarz na linię walki (`modules/walka_kolory.lua`).
  `K.linia(tekst)` → `{ os, rodzaj, moc, cel, rana, zywiol, od, do_ }`, czysta
  funkcja do testów. Rozbiór wychodzi jednoznacznie, bo gra mówi o mnie
  w **drugiej osobie**, o mnie jako celu przez `cie` / `twoj…`, a o najemniku
  **po imieniu** (te zna `wl.najemnik` i GMCP: `team`, `mercenary`, `avatar`).
  **Czego celowo NIE rozbieramy:** granicy między nazwą celu a nazwą broni —
  nie ma tam żadnego znacznika, paczka zgaduje po końcówkach przymiotników,
  a `modules/walka.lua` odrzuciło ten kształt zdania po pomiarze (11 rozbiorów
  na 365 krzywo). Dlatego malujemy **całą linię** barwą osi, a osobno tylko
  frazę rany, ogon żywiołakowy i imię naszego. Prefiks idzie **na koniec** —
  `prefix()` przesuwa kolumny, więc po nim `selectString` liczyłoby od innego
  miejsca. Lanca i leczenie są **odpuszczone** (`K.MAGIA`): ma je
  `modules/magia.lua`, a dwóch malarzy na linii to dokładnie to, co
  naprawialiśmy. Liczniki `/stats def` paczki liczy teraz ten moduł —
  triggery, które je liczyły, są wygaszane.
- `wl.widok` — **iluminowany zwój** (rolki 3D, kolczuga, miecz, klinga;
  od 15.09.2026), paski jakości, akapity, paleta kolorów `W.K` /
  `W.k("etykieta")`. **Szerokość licz przez
  `wl.widok.dlugosc()`, nigdy przez `#`** — paski to po 3 bajty UTF-8.
  Kolumny licz od `W.WNETRZE`, nie `W.SZEROKOSC`. **Treść tylko przez
  `W.linia`** — gołe `cecho` między `naglowek` a `stopka` wyjeżdża poza zwój.
  Nazwy kolorów tylko z `color_table` Mudleta (`dark_red` nie istnieje).
- `wl.ocen.przedmiot(linie)` / `wl.ocen.mob(linie)` — rozbiór wyniku `ocen`.
  Czyste funkcje, zero triggerów i zero zapisu — testowane na `tools/tests/logi/`
  (fragmenty prawdziwego logu). Zapis robi `wl.zbrojownia`, a `wl ocen` tylko
  przełącza, czy widzisz szczegóły rozbioru.
- `wl.ziola` — **słownik gatunków ziół** (`wiedza/ziola.lua`): `rozpoznaj(opis)`
  → gatunek/łacina/jak, `tagi(opis)`, `znajomosc(linia)` → „RZGK". Gra nazywa
  gatunek na **pięć sposobów** (łacina w apostrofach / w nawiasie / goła /
  polska nazwa w dopełniaczu / małą literą), więc wzorce na szyk zdania nie
  wystarczają — rozpoznaje słownik (rdzenie + łacina), 47/47 opisów z logów.
  Nowy gatunek = nowy wpis w `GATUNKI` z cytatem z gry w polu `zrodlo`.
- `wl.widok.karta` — **karta zielnika** (drugi motyw obok zwoju): gałązka
  z liśćmi po bokach, pnącze u góry i u dołu, kwiat na zamknięcie, paleta
  zieleni `W.KZ` / `W.kz("etykieta")`. Ten sam `WNETRZE`, te same funkcje
  treści (`linia`, `wiersz`, `akapit`, `przegroda`, `srodkiem`, `stopka`) —
  zbudowane z jednej „rodziny" co zwój, więc kolumny liczy się identycznie.
- `wl.zielnik` — zielnik (`modules/zielnik.lua`). Blok „ocen" zioła dostaje
  **od nasłuchu zbrojowni** (`zbrojownia_ui.lua` woła `wl.zielnik.zOceny(r)`,
  gdy `wl.ocen` powie `r.ziolo`) — jeden nasłuch, dwa katalogi. Klucz wpisu to
  **mianownik** z linii o wadze; „Znajdujesz X" ma **biernik** — oba są
  w bazie. **Wysyła `ocen [pełna nazwa]`**, nie `ocen ziolo` (tamto oceniało
  pierwsze zioło z ekwipunku: 11/98 opisów pod złą nazwą w starej bazie).
  Stary skrypt „Zielnik nowy" z profilu usypia przy ładowaniu
  (`Herb.disable()`); trwale wyłącza go `tools/profil_wylacz_przejete.py`
  (Mudlet zamknięty) — **do zrobienia**, stan z 15.09.2026.
- `wl.bossowie` — **słownik bossów** (`wiedza/bossowie.lua`: `SPIS`,
  `znajdz(nazwa)` w każdym przypadku gramatycznym przez rdzenie słów
  + końcówkę ≤ 4 liter — nie przez `toSamo`, które „starozytna mumie" brało
  za „stara mumie"; `wLinii`, `wzorzecTriggera()` buduje jeden PCRE `(?i)` na
  wszystkich) **i moduł** (`modules/bossowie.lua`: dziennik zabić
  `Database_wlbossowie.db`, alarm z ramką raz na `progi.alarmS`, karta
  na `wl.widok.tablica`). Wariant „splugawiony" bossa to ten sam boss. Nowy
  boss = wpis w `SPIS` z dowodem w `zrodlo` (skąd wiadomo, że to boss)
  i — gdy da się dopasować — `przydomek` **dokładnie** jak w `PRZYDOMKI`
  (tabliczki kapitana, `tools/tests/logi/bossowie_tabliczki.txt`; test
  sprawdza, że słownik = tabliczki co do znaku). Gra nie wypisuje
  przydomka przy zabiciu — łączenie przydomka z mobem to nasza wiedza,
  `przydomekPewny = false` gdy domysł. Uwaga: „Ugluk, uruk z Isengardu"
  (tabliczka) ≠ „Uguluk" (goblin spod Samotnej Góry).
- `wl.widok.tablica` — **trzeci motyw** (żelazo i krew): tablica na
  łańcuchach między belkami, paleta `W.KB` / `W.kb("etykieta")`, ta sama
  rodzina funkcji treści co zwój i karta; wiersz ma 90 znaków.
- `wl.plecak` — zawartość pojemnika jako rysunek (`modules/plecak.lua`).
  Zastępuje `wyswietlZawartoscPlecaka` z paczki (trigger „plecaki",
  **wyłączany przy ładowaniu** przez `disableTrigger`) i skrypt „Pojemniki".
  Klasyfikacja **po rzeczowniku z priorytetem kategorii** (bronie > tarcze
  > zbroje > bizuteria > magia > klejnoty > zioła > monety > trofea >
  pojemniki): każde słowo nazwy może trafić w listę, wygrywa najwcześniejsza
  kategoria — tak „obsydianowa partyzana" zostaje bronią. Przed listami:
  zielnik (`P.taSamaNazwa` — porównanie po **temacie** słowa, bo
  `wl.lup.toSamo` myliło „zolte" z „zoltawego") i zbrojownia (rodzaj, Suma,
  ochrona). Kasuje oryginalną linię (`deleteLine`) — `wl plecak surowe`.
  Nowe słowo do list: `RDZENIE` (początek słowa) albo `SLOWA` (całe słowo,
  z odmianą — dla krótkich: kij, kosa, pas, but).
- `wl.legendy` — **wiedza z wiki o sprzęcie** (`wiedza/legendy.lua`; źródło:
  `wiedza/sprzet-wiki.md`). `runy(nazwa, opis, rodzaj)` → przymiotnik → cecha,
  **potwierdzana fragmentem długiego opisu** (wiki: stare przedmioty mają
  przymiotnik bez efektu; fragmenty występują w zapisanych opisach 1:1) +
  ukryta trzecia cecha; `poswiata(tekst)` → żywioł i moc; `unikat(nazwa)` →
  wpis z tabeli 66 unikatów (dowolny przypadek, z poświatą, ze „splugawiony",
  kolejność przymiotników dowolna — wiki pisze „solidny matowy kirys", gra
  „matowy solidny kirys"); `typBroni(zGry, nazwa)` → tabela referencyjna
  typów (szybkość jest **względna dla typu**), `MOJE_TYPY` (miecze) do
  „ocena niepewna"; `warstwa(typZbroi)`, `sloty(zakladaNa)`, `slotZCzesci`;
  `kamien`, `mikstura`, `dopasowanie`. Odmiana: `L.temat` (temat słowa
  z ruchomym „e": toporek ≠ topor) + wymiany miejscownika (tunice = tunika,
  kolczudze = kolczuga, kapturze = kaptur). **Wiki to wiedza graczy** — gdzie
  katalog mówi co innego, wygrywa katalog (pole `katalog` + `zrodlo` we wpisie).
- `wl.zbrojmistrz` — manekin + kronika ran + głos po `ocen`
  (`modules/zbrojmistrz.lua`). Stan noszenia z linii `Masz na sobie …`
  / `Trzymasz …` (odpowiedź na `i`; **po `Rozkazujesz Gorzomowi: inwentarz`
  te same linie to najemnik** — bramka `wl.najemnik.teraz()`), trwały
  w `Database_wlzbrojmistrz.db`. Kronika: trigger na `^[> ]*.+ cie .+`
  (1,2 % linii logu) i `przebija sie przez twoja obrone!`; kod tnie linię na
  zdania (jedna linia gry mieści kilka, także Twoje ciosy) i klasyfikuje:
  zatrzymany / wyparowany / niegrozny / trafiony / unik / parowanie /
  przebicie. `poOcenie(r, wiersz, nowy)` wołane z `zbrojownia_ui.lua`.
  **Bez `<` i `>` w treści** (porównania jako „7 vs 9" — cecho zjada `<`).
- `wl.sloiki` — słoiki na zioła (`modules/sloiki.lua`): `S.sloik(spec)` →
  formy `otworz drugi sloik` / `do drugiego sloika` / `z drugiego sloika`
  (dopełniacz przymiotnika: `-y` → `-ego`, `-i` → `-iego`; „ze sloika" tylko
  dla gołego słoika), reguły `gatunek → słoik` w `Database_wlsloiki.db`,
  `poZnalezieniu(biernik, wpis)` (wołane z `Z.znaleziono`; kolejka + jeden
  `tempTimer`, komendy pogrupowane po słoiku), `planPrzesypu(co, A, B)` →
  lista komend (nazwy w liczbie mnogiej z `Z.formaMnoga`), licznik `stan`
  (`wlozono` / `wyjeto` / `pelny` / `zPojemnika` z rysunku plecaka; pole
  `pewny` = licznik od znanego stanu — tylko taki uczy pojemności, i tylko
  ≥ `S.LIMIT_G_MIN` 600 g; `sloikSchowany` przesuwa liczniki numerowane
  po „Wkladasz … sloik do … plecaka").
  **Numeracja ma sufit** (26.09.2026): `przesunWGore` podnosiło numery przy
  każdym `Bierzesz … sloik z … plecaka`, a w dół schodziły tylko po
  „Wkladasz … sloik do … plecaka" — w bazie gracza stała reguła
  `jemiola → 23.` przy **jednym** słoiku w rękach, a `S.sloik("23")` odmawia,
  więc `komendyDlaKolejki` po cichu pomijało całą grupę (zioło zostawało
  w rękach bez słowa). Prawdę mówi linia `Masz przy sobie …` (odpowiedź na
  `i`; bramka `wl.najemnik.teraz()`): `S.policzSloiki` liczy z niej słoiki
  **niesione luzem** — czyli dokładnie te, które gra numeruje — a
  `S.ileSloikow` / `S.przytnijNumery` ściągają wyżej stojące reguły i liczniki
  na ziemię i mówią o tym głośno. Słoiki w plecaku to zapas i do numeracji
  się nie liczą.
  **W `cecho` nie wolno użyć `<-`** — strzałki tylko `->`.
- `wl.lowiectwo` — oprawianie ciał (`modules/lowiectwo.lua`). Czyste wejścia
  do testów: `L.kolejkaDla(gatunek)` → lista `{czesc, powod}` w kolejności
  **pewne → nowe → awans → ponowka** (to ona realizuje „co wyjdzie, zależy od
  umiejętności"), `L.zapiszUdane/zapiszPudlo`, `L.awans()` (epoka + 1),
  `L.nieznane(gatunek)`, `L.zasiej()` (wiedza z 41 logów, leniwie).
  Maszyna: `L.tnij(mob?)` → `L.przyjete` → `L.udane` (ta **sama** część
  jeszcze raz) / `L.brak` (następna) / `L.zajety` (ponów) →
  `L.koniec`. Timery **tylko** przez `L.zaplanuj(nazwa, s, fn)` /
  `L.skasuj(nazwa)` — jeden na nazwę (`odpowiedz`, `ciecie`, `krok`,
  `zajety`). Trzy tabele w `Database_wllowiectwo.db` przez `wl.baza.otworz`.
  **Cisza gry nie jest pudłem** — pudłem jest wyłącznie `W ciele X nie ma
  niczego takiego.`, i tylko gdy ta część nie dała w tym ciele nic
  (inaczej znaczy tylko „więcej tu nie ma").
  **WIELE CIAL W LOKACJI (29.09.2026).** Zgłoszenie: „moge ciac z jednego ciala
  tylko, tego ktore zabilem jako ostatnie". Tak działa gra: gołe `wytnij …
  z ciala` trafia w **ostatnio zabitego** — świeże ciało staje na początku
  stosu, jak świeżo wzięty przedmiot (zmierzone na logu `2026-09-29#20-20-36`:
  przy trzech trupach wszystkie cięcia poszły w zabitego najpóźniej; **49 z 60
  ciał** wyszło z lokacji nietkniętych). Do reszty sięga się liczebnikiem:
  `wez miecz z drugiego ciala` → `Bierzesz wysluzony masywny miecz z ciala
  prostonosego zielonowlosego orka.` (trzy takie pary w logach — forma
  **potwierdzona odpowiedzią gry**; wyższe liczebniki tworzone tą samą regułą
  co w słoikach, `L.PORZADKOWE`). `L.adresCiala(nr)` → `z ciala` /
  `z drugiego ciala` / … ; `L.tnij(mob, { wszystkie = true })` idzie przez
  wszystkie, `{ cialo = n }` przez jedno.
  **Końca NIE liczymy z zabić** — pogrzeb (`/zsk zskpogrzeb cialo`, 622 udane
  rytuały w logach) i rozkład zabierają ciała spod ręki. Koniec mówi gra:
  `Nie ma tu niczego takiego.` (`L.niemaCiala`). Rejestr `L.trupy` (najświeższe
  pierwsze) karmią trzy triggery, z których **każdy nazywa ciało**:
  `lowiectwo-trup` (`Zabiles X` / `X zabil Y`), `lowiectwo-pogrzeb` (`Wonnymi
  olejkami nacierasz cialo X rownoczesnie prosz…`) i `lowiectwo-rozklad`;
  `L.nowaLokacja` zeruje go na `gmcp.Room.Info` ze zmienionym id. Gdy odpowiedź
  nazwie ciało, które już obrobiliśmy (`S.zrobione`), `L.pomincJesliZrobione`
  przeskakuje na następny liczebnik — to jest samonaprawa po pogrzebie.
  **W WALCE NIE TNIE (02.10.2026)** — wycinanie blokuje leczenie i ruch.
  `L.wWalce()` (faza expowiska albo `E.wrogowie()`), `L.poKoncuWalki(powod,
  zrobione, s)` → `L.czeka` + timer `po-walce` → `L.poWalce` → `L.tnij(nil,
  {wszystkie, zrobione})`; `L.wstrzymaj(powod)` (woła je `E.wLokacji`) przerywa
  aktywne cięcie i odkłada je z zachowanym `zrobione`; `L.zajete()` → opis
  + „naprawdę tnę" (dla bramki łazika i `E.doleczKrok`). Start trybu auto poza
  walką też idzie przez `L.czeka` (powód `auto`), żeby łazik od pierwszej
  chwili wiedział „zaraz tnę". `L.stop` i `L.nowaLokacja` odwołują odłożone.
  **Nie mylić `L.poKoncuWalki` z `L.odloz`** — to drugie to `/om`.
  **NAJPIERW PRZESZUKANIE (02.10.2026).** `L.zacznijCialo` → `L.przeszukaj`
  (faza `szukam`, `L.cialoBiernik(nr)` = `cialo` / `drugie cialo`…) →
  `L.przeszukujeStart` (trigger `lowiectwo-przeszukuje`, nazywa ciało → gatunek,
  faza `szukam-trwa`) → `L.przeszukanieWynik(linia)` (`lowiectwo-przeszukanie-
  lista`; `nil` = „Nie udalo ci sie…" przez `L.nicWCiele`) → kolejka z
  `L.kolejkaZPrzeszukania(czesci, gatunek)`: wpisy `powod = "przeszukanie"` z polem
  `ile` (po tylu „Wycinasz" — następna część, bez próby „na pusto") + `powod =
  "sprawdzam"` dla „pewnych" części gatunku spoza `L.zaufane` (zbiór części, które
  przeszukanie już wymieniało: 8 z logów + każda lista, także z ręcznego
  przeszukania; trwale w ustawieniu `zaufane`). Rozbiór: `L.rozbierzPrzeszukanie`
  → `L.czescZFrazy` (pojedyncza z `L.CZESCI`, mnoga z `L.MNOGA`, dopełniacz z
  `L.DOPELNIACZ`, zbiorowe z `L.ZBIOROWE`); nieznana część bez liczebnika idzie
  wprost, z liczebnikiem — komunikat. `S.przeszukane` trzyma kolejkę przy
  `L.nowaTusza(mob, zachowaj)` i wyłącza zapis pudeł. Brak odpowiedzi →
  `L.przeszukanieBezOdpowiedzi` (przy 1. ciele zapas: dawne próby; przy dalszych
  — koniec stosu). Łazik (`lazik-zla-nazwa`) ignoruje „Nie udalo ci sie…", gdy
  szuka łowiectwo — ta sama linia odpowiada na `szukaj <nieznane ziolo>`.
- `wl.kalendarz` — kalendarz Orchii (`modules/kalendarz.lua`): `czasGry(t)`
  → rok/doy/godzina/minuta/abs, `rzeczywisty(rok, doy, h, m)`, `pelnia(t)` →
  okno {od, do} w czasie realnym, `modele()` → wszystkie (okres, nowDoy) zgodne
  z obserwacjami (`K.OKRESY` 26–30, 8 faz po okres/8, wiek = `(doy − nowDoy) mod okres`
  z **całych** dni roku), `rozbiorData/Czas/Slonca/Ksiezyca(linia)`,
  `poSloncu` (strojenie ≤ 90 s / przestawienie po 2 zgodnych dużych odchyłkach),
  `ustawGodzine(h, m)`, `K.stan.potwierdzenie` (kiedy gra ostatnio potwierdziła zegar).
  Obserwacje z logów w `K.ARCHIWUM` (kod), nowe w `Database_wlkalendarz.db`.
  Gra nazywa nów „czarna plama" na niebie. Pełnia to 4 doby gry = 8 h realnych.
  **Kwiat paproci** (3 noce pełni 19.09.2026): `szukaj paprotki` (nie `kwiatu
  paproci`), kwiat przychodzi z paprotką osobną linią; tylko w pełnię i tylko
  **ok. 21:00–02:45 czasu gry** (noc 3: 20:00–20:12 osiem paprotek bez
  kwiatu, 21:25→02:48 kwiaty ~85 %, potem bez kwiatu przy księżycu jeszcze
  nisko nad zachodnim horyzontem). `K.KWIAT_OD/DO_DOMYSLNY` = 21,0 / 2,75;
  `graniceKwiatu()` poszerza je kwiatami z bazy (wieczór ≥ 18, ranek < 6)
  i zbiera `bez-kwiatu`; `oknaKwiatu(t)` → okna per noc pełni (noc 0 =
  poranek pierwszego dnia); `nocPelni(t)`; `poKwiecie(linia)` i
  `poPaprotce(linia)` (timer 1 s → `rozstrzygnijPaprotke`) wołane z zielnika;
  `podpowiedzKwiatu(polozenie)` raz na okno; `rozbiorPolozenia(linia)`
  i `zachodKsiezyca()` zostały informacyjnie. `K.hhmm(h)` do godzin
  ułamkowych (3,1667 → „03:10"; `godzinaTekst` z `minuta = (h%1)*60`
  dawało „03:09"). `poDacie` przesuwa zegar do **krawędzi** podanego dnia.
- `wl.lazik` — łazik zielarski (`modules/lazik.lua`). Czyste wejścia do
  testów: `L.lokacjaInfo(info)` / `L.lokacjaGlance(glance)` (GMCP),
  `L.szukaniePrzyjete`, `L.wynik(znalazl, biernik, wpis, opcje)`,
  `L.poZnalezieniu` (woła zielnik), `L.ruchNieudany`, `L.zajety`, `L.walka`,
  `L.witalne(v)`, `L.najemnikZgubiony/Dobiegl`; decyzje: `L.kandydaciZ(id,
  biezaca)`, `L.najblizszaNiezbadana()` (BFS), `L.sciezka(od, do)`,
  `L.glebokosc()`; timery **tylko** przez `L.zaplanuj(nazwa, s, fn)` /
  `L.skasuj(nazwa)` — jeden na nazwę (`krok`, `watchdog`, `cisza`, `maks`),
  stary timer tej nazwy nigdy nie odpala (sprawdza `timery[nazwa] == id`),
  ID zdejmowane z `wl.ids.timers`. Mapa: `L.mapa[id] = { wyjscia,
  krawedzie[kierunek]=id, zablokowane, poza, szukan, znalezisk, przeszukana }`
  serializowana do `Database_wllazik.db` (`krawedzie` jako `n=ID;e=ID`);
  `zablokowane` (trwałe: gra powiedziała „nie ma przejścia") vs `chwilowe`
  (sesja: brama, mob, lag) vs `drzwi` (zamknięte z Glance); `poza` liczone
  na żywo (`L.pozaMapy`), nie z bazy. Przybycie po stopie / po watchdogu
  przypisywane do wysłanego ruchu tylko, gdy `Room.Info.idprev` się zgadza
  (`L.zTamtad`). Krawędź powrotna zakładana od razu po ruchu (domniemana;
  jednokierunkowe wyjście skasuje odmowa gry). „Zajęty" przy szukaniu =
  cierpliwość (3, 6, 12, 24 s; stop po `L.ZAJETY_MAX_S`), nie licznik.
  `L.stan.odwiedzone` = ten przebieg (ginie z `lazik zapomnij` / nowym
  startem z obcego miejsca).
  **Walka i woda, 27.09.2026** (zgłoszenie użytkownika): `L.pauzaWalki(linia,
  dalej)` — pauza zamiast stopu; wchodzi się w nią z `L.walka` albo z bramki
  `L.wolnoDzialac` (to ona ustawia fazę: `walka` / `pauza`, nie wywołujący).
  `L.koniecWalki(powod)` planuje powrót, `L.poWalce` go wykonuje (albo odkłada,
  gdy `wl.expowisko.wrogowie()` mówi, że ktoś nas jeszcze bije — najwyżej
  `L.PO_WALCE_ODLOZEN` razy). `L.zabilKtos(kto, kogo)` rozdziela „najemnik dobił
  moba" od „mob zabił najemnika" (`L.czyNasz`, też w bierniku), `L.najemnikZginal`
  = stop, ale **tylko bez trybu** — w expowisku ramkę o śmierci najemnika stawia
  `E.najemnikZginal` i nie wolno mu podciąć nóg wcześniejszym stopem. Nowe nazwy
  timerów: `walka` (watchdog `L.WALKA_MAX_S`) i `po-walce`. `L.wynik` w fazie
  `walka` **liczy** znalezisko (gra kończy szukanie zaczęte przed walką), ale
  maszyny nie rusza. Woda **po tekście** (`L.woda` → `L.wyjdzZWody` →
  `L.naBrzegu`, stan w `S.woda`, faza `woda`, timer `woda`); bramka
  `L.wolnoDzialac` przepuszcza wtedy **tylko** `brzeg`. Droga zapasowa po GMCP:
  `L.wyjsciaTutaj()` (wszystkie wyjścia, też nazwane), `L.wyjscieZWody()` →
  nazwa z `L.RATUNEK`, `L.naBrzeg(wyjscie)` → `L.idz` tą nazwą (w mapie ląduje
  krawędź `brzeg=ID`, więc `L.sciezka` potem umie tam wejść) + `S.odwiedzone`,
  żeby DFS nie wracał. Przybycie **bez naszej komendy**
  nie zatrzymuje już od razu: `S.bezKomendy` + decyzja w `naMiejscu`, po Glance
  (wyjścia znamy dopiero stamtąd).
  **Zaczepy trybu dołożone 27.09.2026** (do odwrotu expowiska): `witalne(w)`
  — `{hp, mana, zmeczenie}` z `Char.Vitals` **zanim** łazik zareaguje na próg
  `hp`; `true` = tryb przejął i łazik **nie** staje; `ruchOdrzucony(powod,
  kierunek)` — gra odmówiła ruchu, a trasa po mapie nie pomogła;
  `przybycie(id, m)` — `true` = tryb przejmuje i `naMiejscu` nie robi nic więcej
  (bez tego odwrót do lokacji, którą sami wyczyściliśmy, odbiłby się o `juzTu`);
  `doszlo(cel)` — doszliśmy trasą z `L.zaprowadz(cel)`. Plus `L.oczekujRuchu(powod)`:
  „zaraz zmienimy lokację bez mojej komendy" (panika) — bez tego przybycie
  wygląda na ruch ręczny i łazik staje. `L.stan.witalne` ma teraz też `mana`.
  **Wtyczka trybu** (25.09.2026): `L.tryb` = nil to zielarstwo, tabela = tryb
  zewnętrzny (`modules/expowisko.lua`) z polami `nazwa`, `ust` (nadpisania
  ustawień, czytane przez `L.u(klucz)` — exp wyłącza filtr terenu, bo expowiska
  to obozy, mury i korytarze, czyli dokładnie to, co `L.NIE_TEREN` odrzuca),
  `wLokacji()` (zamiast `L.zacznijSzukanie`), `walka(linia)` (true = obsłużone,
  łazik NIE staje na walkę), `juzTu(id, m)`, `wyczerpane()` (nowa runda po
  respawnie zamiast stopu), `pomin()`, `stop(powod)`. Tryb ustawia **tylko**
  `L.start(kierunek, tryb)`, a jego zmiana zeruje przebieg. `L.dalej(powod)` =
  publiczne „skończyłem tutaj, idź dalej". Nie mylić z `S.zadanie`, które trzyma
  jednorazowe zlecenie „pomin" / „wroc".
  **02.10.2026:** dwa nowe zaczepy trybu — `wartoZostac(id, m)` (pytany w
  `naMiejscu` TYLKO, gdy łazik zamierza przejść: lokacja odwiedzona albo trasa
  trybu; true = trasa do kosza i `wLokacji`) i `przedRuchem()` (w `L.wybierz`,
  PRZED bramką czynności; true = faza `przybycie` i `wLokacji`). Bramka
  **`L.czekajNaCzynnosc(dalej)`** przed ruchem (`L.wybierz`, `L.idzTrasa`)
  i szukaniem (`L.szukaj`) — NIE przed walką: pyta `L.czynnoscWToku()`
  (`wl.lowiectwo.zajete()` + modlitwa z triggerów `lazik-modlitwa-start/-koniec`,
  8139 startów w 64 logach, `L.MODLITWA_S` 12 s jako zapas), faza `czynnosc`,
  ponowienie co `L.CZYNNOSC_S`, po `L.CZYNNOSC_MAX_S` (5 min) idzie mimo to.
  Odbity ruch (`L.zajety` w fazie ruchu) ponawia co 3/6/12/24 s, stop po
  `L.ZAJETY_MAX_S` — dawniej 5 × 3 s, a jedno ciało ogara to ponad 20 s cięcia.
  Catch-all `tempRegexTrigger("^")` rejestrowany
  wprost (jak podajnik bloków) — `wzorce.lua` go nie testuje. Wzorce
  odmów ruchu (15 form) i walki z logów: liczby trafień w komentarzach.
  **05.10.2026 — skończonego przebiegu się NIE wznawia.** `L.wybierz` przed
  stopem „przeszukalem wszystko" stawia `S.skonczony = true`, a `L.start`
  traktuje taki przebieg jak obcy: nowy start, puste `odwiedzone`, linia
  „poprzednie przejscie bylo skonczone". Wcześniej wznowienie (miejsce
  zatrzymania albo lokacja odwiedzona — a po pełnym przejściu odwiedzone jest
  WSZYSTKO) zachowywało `odwiedzone`, więc `L.wybierz` od razu stawał znowu:
  log 2026-10-04#07-14-31, osiem `lazik exp start` pod rząd, każdy „wznawiam"
  + stop w tej samej sekundzie. Drugi wyjątek: przy zamku na obszar
  (`L.u("obszar")`) start w innym obszarze niż `S.start.obszar` też jest
  nowym przebiegiem — wznowiony dałby „tu nie ma czego szukac (inny obszar)"
  (log 2026-10-05#17-48-17). `L.zapomnij` zeruje znacznik; zwykły stop go nie
  stawia.
- `wl.expowisko` — łazik po expowiskach (`modules/expowisko.lua`). Czyste
  wejścia do testów: `E.obiekty()` (lista z `gmcp.Objects`), `E.rola(o)` (ja /
  druzyna / gracz / najemnik / sluga / cialo / mob — po `avatar`, a gdy go nie
  ma, po **imieniu z GMCP**: inaczej widok siebie samego zatrzymywałby bota
  jako „w lokacji jest gracz"), `E.cele()` (biała lista obszaru) kontra
  `E.wrogowie()` (ktokolwiek, kogo `attack_num` wskazuje na mnie albo drużynę —
  **nie** po `enemy`: wrogi mob, który jeszcze nie zaatakował, ma `enemy = 0`),
  `E.bialaLista(obszar)` → lista plus skąd się wzięła, `E.okazyZHistorii(obszar)`,
  `E.zakazany(gatunek)`, `E.dopusc(gatunek, tak)`. Maszyna: `E.wLokacji` →
  `E.atak` → `E.puls` (JEDNO miejsce, w którym padają decyzje: koniec walki,
  leczenie, mana, szereg, progi, watchdogi) → `E.koniecWalki` → `E.poCiszy` →
  `L.dalej`. **Druga maszyna, na ratunek** (27.09.2026): `E.witalne` (zaczep
  łazika) → `E.odwrot` → `E.krokOdwrotu` / `E.ruchOdrzucony` (mob zablokował
  drogę → inne wyjście) → `E.przybycie` → `E.poKrokuOdwrotu` →
  `E.zacznijLeczenie` → `E.leczSie` (jedno rzucenie na obieg; kolejne odpalają
  cooldowny z gry albo `E.leczPuls`) → `E.koniecLeczenia` → `L.zaprowadz` →
  `E.doszlo`. Czyste wejścia: `E.kierunkiOdwrotu()` (kolejność: droga powrotna
  **tylko na pierwszym kroku** → lokacje wyczyszczone przez nas, najświeższe
  pierwsze → cokolwiek; nigdy do lokacji już odwiedzonej w tym odwrocie),
  `E.szereg(lista)` / `E.zTylu(lista)` (nil = nie wiem → zakładamy 2. szereg,
  bo gorzej nie leczyć wcale niż raz rzucić z przodu), `E.pilnujMany(lista)`. Timery **własne** (`E.zaplanuj` / `E.skasuj`, jeden na nazwę) —
  łazik trzyma swoje `krok` i `watchdog` na fazy chodzenia i nie wolno mu ich
  podmieniać spod ręki. Ustawienia, biała lista i lokacje w `Database_wlexp.db`.
  **29.09.2026 — DWIE ODMOWY NA `gzabij wszystkich`** (log `2026-09-29#21-23-42`,
  zgłoszenie: „nie widzi ze wrog atakuje sam, probuje atakowac mojego najemnika
  a potem sie wylacza"). Po naprawie zasadzek moduł zostaje w lokacji, ale mob
  atakuje pierwszy — więc `gzabij wszystkich` leci w **trwającą już walkę**,
  a tam gra odpowiada inaczej. Zmierzone na 35 wysłaniach: walka NIE trwała →
  11× `Atakujesz …` i **zero** odmów; walka już trwała → **12×** `Chcesz
  zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie.` i 2×
  `Spokojnie... walka dopiero sie zaczela…`. Pierwsze zdanie NIE znaczy, że
  celujemy w najemnika — znaczy, że **wszystko wrogie jest już zaatakowane**
  i `wszystkich` nie ma kogo dołożyć procz niego (w logach dwa imiona: Gorzom
  i Brumb, więc wzorzec łapie imię). Moduł tego nie znał, więc widział ciszę,
  ponawiał — i dopiero **ponowienia** robiły serię prób ataku na najemnika,
  a po `E.ATAK_PROB` stawał z alarmem (4 stopy w jednym przebiegu). Teraz:
  `E.atakToNajemnik` traktuje to jak potwierdzenie (faza `walka`) i stawia
  `S.walka.wszyscyZajeci`, przez co `E.atak()` **nie wysyła** komendy ponownie,
  dopóki znacznika nie zdejmie trup (`E.zabity`) albo nowy cel (`E.przybyl`);
  `E.atakZaSzybko` ponawia po `E.ATAK_COFNIETY_S` (2,5 s) i **nie liczy** próby.
  Uwaga na Lua: pojedynczy `\?` w literale ginie (Lua 5.1 po cichu zjada nieznany
  escape), więc wzorzec tracił ucieczki i `?` stawał się kwantyfikatorem —
  w źródle musi być `\\?`. Złapał to dopiero `tools/sprawdz_wzorce.py`
  („nie lapie wlasnej probki"), bo test na zaślepce przepuszczał.

  **29.09.2026 — MORIA ROBI ZASADZKI** (log `2026-09-29#20-20-36`). Zgłoszenie:
  „jak wchodzimy na lokacje, wydaje sie pusta ale wystarczy chwile poczekac
  i pojawiaja sie wrogowie". Zmierzone: ze **123 wejść 104 wyglądały pusto**,
  a mimo to **11 razy** przyszła zasadzka. Mob **nie wchodzi piechotą** — w całym
  logu nie ma ani jednej linii o wejściu potwora do lokacji (`nadchodzi`,
  `przybywa`, `wylania sie` dają razem 0 trafień poza „Za toba przybywa
  Gorzom"), więc jedynym źródłem prawdy jest GMCP, a ono pokazuje moba dopiero,
  gdy już stoi. Stąd `E.ust.czekaj` (**6 s**, `lazik exp czekaj [s]`, 0 = wył.):
  w pozornie pustej lokacji stoimy chwilę i zaglądamy do `Objects` jeszcze raz.
  Gra przy tym **uprzedza**, zawsze tym samym zdaniem: `Z ciemnych korytarzy
  Khazad-Dum dobywa sie ciezki tupot stop.` — 11 wystąpień, **11 razy
  zakończonych atakiem**, zero fałszywych alarmów; druga forma to troll
  (`Z cienia wylania sie wielka, barczysta postac…`). Trigger `exp-zasadzka`
  (**nie obserwator** — przez przedłużone czekanie prowadzi do `gzabij
  wszystkich`) → `E.zasadzka` → liczenie od nowa przez `E.ZASADZKA_S`.
  Czekanie jest **raz na wizytę** (`S.czekanoW` + `S.czekanoKiedy`,
  `E.CZEKANIE_WAZNE_S` 60 s), a `E.start` je zeruje. **Czasu czekania NIE dało
  się zmierzyć** — gracz prawie nie stał w miejscu — więc 6 s to jego decyzja,
  nie wynik pomiaru.

  **29.09.2026 — MAGIA I MANA, trzy logi (28–29.09).** Zgłoszenie: „czasami
  chciałbym aby chodził i bił bez magii a on nie bije bo mam za mało many".
  Gra ma **własną listę czarów rzucanych automatycznie**: `mustaw [czar]`
  dokłada, `mustaw czysc` czyści, `Aktualna liste czarow do automatycznego
  rzucania:` + wiersze ` -- [czar]` to jej wypis, `Juz masz taki czar na
  liscie.` = już jest. Gracz przełączał ją **ręcznie 115 razy** w trzech
  sesjach. Pomiar: lanca poszła z tej listy **988 razy** przy **88** leczeniach,
  **48** ze 136 prób leczenia najemnika odbiło się o **wspólny cooldown
  modlitw** (`W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw,
  ochlon.`), a z braku many nie odbił się **ani jeden** czar (0 wystąpień
  w 7,7 MB). Manie nie brakowało — **lanca kradła leczeniu cooldown**.
  Stąd `E.ust.magia` = `wl` / `wyl` / `auto` / `nie` (domyślnie **auto**:
  mana ≤ `magiaOd` 4/11 albo ranny najemnik → `mustaw czysc`; mana ≥ `magiaDo`
  8/11 i najemnik zdrowy → przywróć). Lista, którą przywracamy, jest **uczona
  z odpowiedzi gry** (`E.ust.magiaCzary`), żeby nasze `czysc` nie skasowało na
  stałe czegoś, co gracz sobie ustawił; wypis zbiera catch-all (`E.liniaGry`),
  a nie osobny trigger — `-- (.+)` jest za pospolite — i dlatego `magiaZbieram`
  ma stan `"naglowek"`: catch-all dostaje **tę samą linię** co trigger nagłówka
  i bez tego zamykałby wypis na nim samym, zawsze pusty.
  Trzy skutki uboczne tego pomiaru:
  (1) **`manaWalka` domyślnie 0** — 26 pauz „czekam, bo bez many", w **25**
  walka i tak trwała (49 trupów padło w czasie „czekania"), 2 razy 10-minutowy
  STOP; jedyne, czego odmowa nie wysyłała, to `gzabij wszystkich`, czyli
  skupienie ognia drużyny — więc bramka robiła walkę **gorszą**, nie
  bezpieczniejszą. Próg 3/11 był zresztą **nieosiągalny**: lanca trzymała manę
  na 2–3/11, a regeneracja ≈ zużycie.
  (2) **Koniec zakleszczenia w 1. szeregu** — powrót wymagał `manaTyl` 5/11,
  więc „idę przed Gorzoma" padło 2 razy, a „wracam za najemnika" **ani razu**;
  moduł tankował bez leczenia. Teraz wraca także, gdy **najemnik wyzdrowiał**
  (nie ma kogo leczyć, więc nie ma po co stać z przodu), a pierwszy szereg jest
  **ostatecznością**: najpierw `mustaw czysc`, przód dopiero gdy to nie pomogło
  przez `E.MANA_PO_ZDJECIU_S` (30 s).
  (3) **Watchdog ciszy nie strzela w środku walki** — `S.walka.ostatniaLinia`
  odświeżały tylko cztery typy linii (`atakuje cie!`, `przebija sie`,
  `Koncentrujesz sie na walce`, panika) plus **delty** `gmcp.Objects.Data`,
  a gdy mob paruje wszystko, obrażeń nie ma → HP się nie zmienia → delty nie
  ma: 2 razy „cisza 45 s, a wrog zyje" przy pełnej wymianie ciosów. Zwykła
  linia walki odświeża teraz licznik (`E.liniaGry` + lista `SLOWA_WALKI`).
  To jest **test żywotności, nie rozbiór** — po „kto kogo i jak mocno" sięgaj
  do `wl.walkaKolory.linia`.
  **Bez `<` w treści** (`cecho` bierze je za znacznik koloru i zjada wszystko
  do najbliższego `>`): progi pisz jako „7/13 i mniej", nie jako porównanie.

  **02.10.2026 — pięć spraw z jednego zgłoszenia.** (1) `E.magiaWolno()` =
  `magia ~= "wyl"`; przy `wyl` `E.lecz` odmawia każdego rzucenia, `E.leczSie`
  tylko czeka na regenerację, `E.pilnujMany` wraca za najemnika, a
  `E.odwrotDlaNajemnika` liczy próg jak bez many. `E.bezpiecznikSkupienia()`:
  skupienie, na które gra nie odpowiedziała (rzucenie odbite przez inną
  czynność), odblokowane po `E.SKUPIENIE_MAKS_S`. (2) SOLO: `E.solo(lista)`,
  `E.ustalSolo` (dwa wejścia bez drużyny albo „Alez nie masz zadnej druzyny!"
  w `exp-brak-najemnika`), `S.solo` blokuje zasłonę, po walce `E.dolecz` →
  `E.doleczKrok` → `E.poDoleczeniu` (faza `dolecz`, `/mlek` przy ≤ `lecz`,
  czeka na NAPRAWDĘ trwające cięcie, nie na odłożone — inaczej zakleszczenie
  z łowiectwem). (3) Zasadzki: `E.ZASADZKI_ZNANE` (Moria) + tabela `zasadzki`
  (`E.uczZasadzke` zakłada wiersz RAZ — commit bazy, `E.zasadzkiSesji` liczy
  w pamięci), `E.czekajTu(obszar)`, `lazik exp czekaj tu wl|wyl`
  (`E.ustawZasadzkiTu`, wpis gracza wygrywa), karta `E.pokazZasadzki`;
  `S.zasadzka = {id, od, odczekana}` + `E.zasadzkaTutaj()` (ważne
  `E.ZASADZKA_WAZNA_S`). (4) `E.coTuDoRoboty(lista)` — jedno źródło „czy tu
  bić" dla `wartoZostac`, `przedRuchem`, `juzTu` i `E.poCiszy`
  (bezpiecznik `E.ZOSTAN_MAKS` na lokację); fazy `PONOWNIE` (czekam,
  po-walce, dolecz, pauza): atak → `E.wLokacji`; atakowany pomija bramki many
  i zdrowia; tłum ponad limit, który już bije → odwrót zamiast „idę dalej";
  `E.zaksiegujWalke()` przed każdym wyjściem z `po-walce`. (5) Po „pusto"
  i „za dużo celów" faza **`spoczynek`** przed `L.dalej` — wcześniej
  zostawała `rozpoznanie` przez całą drogę (zaczepy by jej nie rozpoznały,
  a `E.witalne` brał drogę za walkę). Podkomendy w `indra-pomoc`:
  `E.PODKOMENDY` dopisywane pod wpisem „lazik" (`E.dopiszDoSpisu`).

  **03.10.2026 — WESPRZYJ NAJEMNIKA** (zgłoszenie: „często ja nie atakuję
  wrogów — łazik powinien profilaktycznie raz na jakiś czas wysyłać podczas
  walki `wesprzyj najemnika`"). Pomiar (18 logów z łazikiem exp, 847 walk,
  każda linia przez `wl.walkaKolory.linia`): moje ciosy idą co 2,3 s (mediana,
  p99 8 s); odcinków 15+ linii walki bez mojego ciosu jest 45, a 29 z nich
  (**93 % takich linii**) zaczyna się od `X uciekl ci.` — po **trupie** gra
  daje następny cel sama (`Koncentrujesz sie…`, raz na 2000 zabić nie dała),
  po **ucieczce** nie (4 na 58), a reszta wrogów bije Gorzoma, więc stoję;
  `gzabij wszystkich` nie pomoże („Chcesz zaatakowac Gorzoma"). Odpowiedzi na
  `wesprzyj` znamy z `/nw`, które serwer relacjonuje z punktu widzenia
  najemnika: `Juz walczysz z X.` 222, `Spokojnie…` 200, `Wspierasz Indre
  w walce z X.` 71 — triggery `exp-wspieram` / `exp-juz-walcze` (+ `exp-cel-
  zniknal`) odsiewają je bramką najemnika. Decyzja w pulsie (`E.pilnujWsparcia`):
  (1) `S.walka.celUciekl` (z `E.uciekl(kogo, true)` i `E.celUciekl`) → wysyłka
  przy najbliższym pulsie (`pobudka` 0,7 s), najwyżej `E.WESPRZYJ_PILNE_MAX`
  (3) na ucieczkę; (2) `E.ust.wesprzyj` (10, min. `E.WESPRZYJ_MIN_S` 5) s bez
  mojego ciosu i tyle od ostatniej wysyłki. Ciosy: `E.licznikCiosow()` czyta
  **leniwie** `wl.walkaKolory.licznik.osie.jaWrog` (malarz ładuje się PO nas;
  jego wzorce łapią 48 203 z 48 240 moich ciosów w logach), `E.odswiezCiosy()`
  z każdej linii (`E.liniaGry`) i z pulsu → `E.zaangazowany()`; to samo robią
  `Atakujesz` / `Koncentrujesz sie` / `Wspierasz` / `Juz walczysz`. **Pułapka
  kolejności:** nasz catch-all stoi przed triggerem malarza, więc cios z linii L
  widać przy L+1 — `E.celUciekl` najpierw wchłania zaległy przyrost, inaczej
  ostatni cios w uciekającego odwoływałby wsparcie. Bez malarza (nil) idzie
  co 10 s walki. `exp-uciekl` zostaje obserwatorem: dzieli linię z paczkowym
  `gonienie`, które tylko rysuje strzałkę, a wysyłkę robi maszyna (puls),
  jak przy `exp-przybyl`.

  **05.10.2026 — KONIEC PRZEJŚCIA** (zgłoszenie: „chodzi długo po Morii i
  wszystko działa idealnie, a potem staje, bo wszystko uważa, że wybił; nowe
  npc się pojawiają, a on stoi i nie rusza się już"). Logi 3–5.10: gracz miał
  `odstep 0` (jedno przejście — zostało z rady „pierwszy przebieg" w MANUAL.md,
  pierwszy wpis w `ustawienia` w `Database_wlexp.db`), więc po 184–207
  lokacjach Morii (~4 h) łazik stawał, a restart „wznawiał" skończone
  przejście (poprawka w `L.start`, patrz `wl.lazik`). W module: przy
  `odstep 0` `E.wyczerpane` stawia ramkę **„EXP - KONIEC PRZEJSCIA"** (ile
  lokacji, ile zabić, `lazik exp odstep 8`, F10) i oddaje stop łazikowi.
  Przy `odstep > 0` i braku gotowych lokacji faza **`odrodzenie`** zamiast
  minuty bezczynności: jest w `PONOWNIE` (atak → `E.wLokacji` po 0,3 s), w
  `POZA_WALKA` (`E.witalne` leczy na miejscu) i na liście faz `E.zasadzka`
  (zapowiedź → `czekam`); zdarzenie `gmcp.Objects.Data` w tej fazie →
  `E.pilnujOdrodzenia` po 0,6 s, a zapasowo puls co `E.ODRODZENIE_S` (10 s):
  `E.coTuDoRoboty()` → bije. Timer `runda` (60 s) wraca do `L.wybierz` przez
  fazę `spoczynek` (tej pyta `E.przedRuchem`); komunikat „czekam na
  odrodzenie" raz na czekanie (`S.odrodzenieOglaszane`, zerowane na starcie
  walki i nowej rundzie). `E.RUNDY_PUSTE` liczy się po staremu.
- `wl.bron` — pęknięta broń (`modules/bron.lua`, 05.10.2026). Czyste wejścia:
  `B.rozbierz(linia)` → `{ nazwa, moja, czyja }` („dzierzon[aeoy] przez X" =
  cudza), `B.czyBron(nazwa)` (tarcza nie), `B.przejmie(linia)` (dla alarmu),
  `B.pekla(linia)` → `B.wymien(nazwa)` (trzy komendy z `B.KOMENDY`, jeden timer
  `B.CZEKAJ_S`), odpowiedzi `B.odlozone/wziete/dobyte/juzDzierze/nieDobyl` —
  poza trwającą wymianą (`B.wymiana`) nic nie robią — i `B.podsumuj()`.
  Triggery odpowiedzi to obserwatorzy; `bron-peka` wysyła, więc nie.
  `alarmy.lua` zyskało pole wpisu **`przejmuje = "<modul>"`**: krzyk milknie,
  gdy `wl.<modul>.przejmie(line)` zwróci true (pytane w chwili zapalenia —
  kolejność ładowania bez znaczenia).
- `wl.kuc` — kuc i wóz (`modules/kuc.lua`, 07.10.2026). Serie to listy kroków
  (`K.SERIE`), krok → komenda (`K.komenda`), odpowiedź → `K.odpowiedz(krok,
  wynik, tekst, dane)` (`ok` / `nie` / `prowadzony`); linia, na którą nie czeka
  bieżący krok, zmienia tylko `K.stan`. `K.PRZERYWA` mówi, które odmowy kończą
  serię. Timery `K.zaplanuj` / `K.skasuj` (`odpowiedz`, `krok`). Formy zwierzęcia
  i wozu w `K.ZWIERZE` / `K.WOZ` — wzorce triggerów biorą je stamtąd (inny
  wierzchowiec = jedna zmiana). Triggery pchające serię NIE są obserwatorami;
  `zajety`, `schodzisz`, `za-toba`, `woz-(nie)zaprzegniety`, `siedzisz` — tak.
  Odmowy to pięć osobnych triggerów (`K.ODMOWY`), nie jedna alternatywa —
  zaślepka PCRE nie umie `|` w grupie, a każda ma wtedy własną próbkę.
  `Erm... Slucham?` (`K.niezrozumiane`) jest odmową tylko w krokach
  `K.SLUCHAM_KROKI` (zaprzeg, woz, chwyc, pusc); `K.koniec` zamienia odmowę
  ogłowia/wodzy (`K.UPRZAZ`) na `juz`, gdy udał się krok z `K.GLOWNE`.
- `wl.gornik` — automatyczny górnik (`modules/gornik.lua`, 07.10.2026). Maszyna: `G.start{raz, kierunek, limit}` → `i` (`G.przySobie` / `G.trzymasz`: bale, gwoździe, oskard) → `G.dalej` (wg `G.ktoraKopalnia()` → `przed` / `wejscie` / `chodnik`) → `G.przyWozie` (kolejka komend) → `G.wejdz` → `G.doPrzodka` → `G.podpora` → `G.kuj` → `G.scianaPeka` → `G.zbierz("sciana")` → `G.doWyjscia` (ruda po drodze: `G.przedmiotyWLokacji` stawia `S.rudaTu`) → `G.przyWozie`. Czekanie na odpowiedź: `G.wyslijCzekaj(komenda, czekam)` + `odebrane(czekam, dalej)`; cisza → `G.bezOdpowiedzi` (przy wozie i zbieraniu = dalej, gdzie indziej = stop z powodem z `CISZA`). Ruch: `G.ruch` + przybycie z GMCP (`G.lokacjaInfo` → `G.lokacjaGlance` → po `G.PO_PRZYBYCIU_S` `G.przybyl` = nauka + `G.poPrzybyciu`). Nauka (`G.uczSie`, `G.uczSieChodnika`, `G.kucieStart`) działa też, gdy górnik stoi. `zajety` w trakcie kucia i zbijania podpory jest ignorowane (to cudza komenda; ponowne `kuj` przerwałoby własne). Timery `G.zaplanuj/G.skasuj` (`czekaj`, `krok`, `kucie`, `przybycie`). Bale z wozu i rudę z ziemi rozpoznaje przez `wl.lup.linia` (wóz = pojemnik).
  Od 07.10 wieczorem (log `#20-40-24`): `G.wyjsciaPewne(T)` (fałsz przy `T.ciemno` z `G.ciemno` albo gdy GMCP nie ma wyjścia `T.wejscieZ`, którym przyszliśmy) decyduje, czy `G.doPrzodka` ufa wyjściom, czy próbuje kierunku kucia (`S.sonda` = id lokacji próby; `G.brakWyjscia` zamienia odmowę w podporę), a `G.doWyjscia` — czy wolno iść na pamięć. Znacznik mroku z linii tuż PRZED `Room.Info` przechodzi na nową lokację (`G.ciemnoKiedy`, okno `G.CIEMNO_OKNO_S` 0,3 s, zegar `G.zegar()` = `getEpoch`). `G.juzWykopane` (przejście jest) → ruch; `G.stempleStoja` → `wsun bal`. Przy wozie `G.komendyOdkladania(kopalnia, S.niesione)`; `G.zbytCiezki` chowa linie tylko w czekaniu `bale`, `G.ileWWozie` mówi, ile zostało. `G.metal(fraza, rudy)` — drugi argument to rudy kopalni (`G.rudyKopalni(k)` z pola `rudy`).
- `wl.drwal` — automatyczny drwal (`modules/drwal.lua`, 07.10.2026). Maszyna jak w górniku (`D.wyslijCzekaj` + `odebrane`, cisza → `D.bezOdpowiedzi`: zejście / ociosywanie / branie bali = dalej, reszta stop z `CISZA`): `D.wLokacji` → (`zejdz z wozu`) → `D.ociosuj` → `D.obciosane` (bal +1, `S.doZebrania`) / `D.ociosane` → `D.poOciosaniu` → `D.zbieraj` → `D.wziete` → `wloz` → `D.wlozone` (zostały za ciężkie → `D.zbieraj`) → `D.poZbieraniu` → `D.zetnij` → `D.scinanieStart` → `D.uderzenie` (odświeża `D.SCINANIE_CISZA_S`) → `D.drzewoPada` → `D.ociosuj` … → `D.brakDrzewa` → `D.lokacjaWycieta` (baza `lokacje`) → tutaj: stop; las: `D.wsiadl` → `D.jedzDalej` = `L.dalej`. `D.trybLazika` (nazwa „drwal", `ust` z `D.odswiezTryb`: teren, obszar, zasięg, odstęp łazika 0, `hp`, `powalce = false`), zaczepy `wLokacji`, `juzTu`, `stop` (`D.poStopieLazika`: „przeszukałem" = spokojny koniec), `pomin`; `walka` zwraca false — staje łazik, jego stop zatrzymuje drwala. `D.zatrzymaj` w trybie las zatrzymuje też łazika. `D.zmeczony` / `D.poOdpoczynku` / `D.witalne` (GMCP `Fatigue` ≥ `D.ODPOCZETY`). Linie wspólne z górnikiem („Bierzesz … bale", „Wkladasz … do wozu", „Wez co?") każdy moduł czyta sam i działa tylko ten, który na nie czeka; `drwal-bierzesz` łapie WYŁĄCZNIE bale z ziemi (linia kończy się na balach — z wozu ma ogon „ z … wozu …"). F9 (`lazik.lua`) i `medrzec.lua` zatrzymują drwala.
- `wl.pasuje(typ, wzorzec, tekst)` w rdzeniu — jedno miejsce, które wie, jak
  dopasowuje się `regex` / `substring` / `begin` / `exact`. Dla `regex` bez
  `rex_pcre` zwraca `nil` („nie umiem ocenić"), nie `false`.

## Szkielet nowego modułu

```lua
return function(wl)
  local spec = {
    path = "nowe/zielarstwo/zbieranie", name = "zbieranie", active = true,
    patterns = { { "regex", "^[> ]*Zrywasz (.+)\\.$" } },
    sample = "Zrywasz wlosiasty lisc.",
    code = function()
      wl.info("zebrano: " .. tostring(matches[2]))
    end,
  }
  if wl.checkConflicts(spec) then
    wl.trigger(spec)
  end
end
```

Wzór do skopiowania: `modules/przyklad.lua`. Pełny opis pól i mapowania
na API Mudleta: `README.md`, sekcja „Mapowanie XML Mudleta → Lua".
