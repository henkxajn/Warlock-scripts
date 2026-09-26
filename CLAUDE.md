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
| `wl magia` | drabina siły lancy i licznik pokolorowanych linii (`modules/magia.lua`) |
| `wl najemnik` | bramka „to nie ja, to najemnik": imię, stan okna, histogram rozkazów; **imiona najemników i towarzyszy** uczone z `Wzywasz X, placac`, `X dolacza do twojej druzyny`, `Za toba przybywa X` i tabeli `nalista`, trwałe (`Database_wlnajemnik.db`) — `walka.lua` nie zapisze ich jako mobów nawet przed pierwszym rozkazem (`modules/najemnik.lua`) |
| `wl walka` | czym bije który mob: rozpoznane pary (mob, broń), odsiew, 10 ostatnich (`modules/walka.lua`) |
| `zielnik` | **zielnik**: `zielnik`, `zielnik [słowo]`, `zielnik ? [nr]`, `zielnik gdzie [nr]`, `zielnik nazwa [nr] = [X]` (skrót `zielnik [nr] = [X]`), `zielnik notka …`, `zielnik auto zawsze/nowe/nie`, `zielnik usun [nr] tak`, `zielnik import` (`modules/zielnik.lua`). Łapie trzy formy znaleziska: `Znajdujesz X.`, `Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc X.` i linię kwiatu paproci (`Po dokladnym przygladnieciu sie … czerwonozloty pozwijany kwiat, o ktorym mowa glownie w legendach.`). Jedna nazwa może mieć **dwa gatunki** (poduszkowaty pękaty grzyb = Borowik szatański albo szlachetny) — kolumna `takze`; liczba mnoga nazwy (`mnoga`) z gry albo z reguły (`Z.formaMnoga`) |
| `sloiki` | **słoiki na zioła** (`modules/sloiki.lua`): `sloiki regula [gatunek] = [słoik]` / `reszta = …` / `usun`, `sloiki auto wl|wyl` — po znalezisku (zaczep w `Z.znaleziono`) sam wysyła `otworz S; wloz X do S; zamknij S` do słoika z reguły, zbierając znaleziska z 0,5 s w jedną wysyłkę; **`sloiki nowy wl|wyl`** (domyślnie wł, 21.09.2026) — po „zbyt ciezki" wysyła `wez sloik z plecaka`, a po `Bierzesz … sloik z … plecaka` (nowy słoik jest **1.** — gra stawia wzięty przedmiot na początku) przesuwa liczniki i numerowane reguły w górę (`S.przesunWGore`: reguła na pełny → 1., inne +1) i wysyła `otworz sloik; wloz ziola do sloika; zamknij sloik`; brak zapasu (`Wez co?`, `Nie ma tu niczego takiego.`, cisza 5 s) → `wl.lazik.brakSloika` (stop); „zajęty" → ponowienie po 6 s ×3; pojemność > `S.LIMIT_G_MAX` 1000 g odrzucana (21.09: 2101 g z nieprzesuniętego licznika); **`sloiki pojemnik sloik|woreczek|plecak`** (= `lazik pojemnik …`, 21.09): `S.POJEMNIKI`, plecak = samo `wloz X do plecaka` (plecak gracza zawsze otwarty: 47× „juz jest otwarty", 575× „Wkladasz … do otwartego skorzanego mocnego plecaka"; zioła w plecaku nie schną — bug gry), woreczek = otworz/wloz/zamknij przez analogię (**nie sprawdzone**, gracz woreczka nie ma); reguły/liczniki/wymiana tylko dla słoików; pełny plecak/woreczek (`S.pelnyInny`, wzorzec `sloiki-pelny` na `sloika|woreczka|plecaka`) → `wl.lazik.pojemnikPelny` (stop); `sloiki przesyp [co] z [nr] do [nr]` (`[co]`: gatunek / `wszystko` / `reszta`; `[nr]` = numer 1–8 albo kolor, **nie** litery — w pomocy nie pisz `[A]`/`[B]`, gracz wpisał je dosłownie) składa całą sekwencję z nazwami w liczbie mnogiej; w trakcie przesypu `Bierzesz` księguje się na źródłowy, `Wkladasz` na docelowy (oba słoiki mają tę samą nazwę), a gdy docelowy przyjął mniej, niż wzięto (`Bierzesz 50` → `Wkladasz 13`, o reszcie gra **milczy**), reszta wraca do źródłowego (`S.rozliczPrzesyp`); **liczby mnogiej uczy się tylko po liczebniku 2–4** — po 5+ gra pisze dopełniacz (`50 … kwiatow`), `Z.zapamietajMnoga(forma, ile)` + `Z.mnogaWyglada`, `Z.naprawMnoga()` przy starcie; licznik zapełnienia z wag zielnika (`Wkladasz … do otwartego … sloika`, `Bierzesz … z …`, `… jest zbyt ciezka i nie wejdzie …` = PEŁNY + nauka pojemności, zmierzone ~680 g), `ob sloik` (plecak) przelicza od zera. Słoik = `1`–`8` (`drugi sloik`) albo kolor (`czerwonawy`) |
| `wl sloiki` | liczniki sesji modułu słoików |
| `wl zielnik` | stan zielnika: baza, liczniki sesji, tryb auto, czy stary skrypt „Zielnik nowy" śpi |
| `ob plecak` / `ctrl+p` | **rysunek plecaka**: kategorie obok siebie, szerokość z okna (`getColumnCount`), gatunki ziół z zielnika, Suma/ochrona ze zbrojowni (`modules/plecak.lua`); `/oslo`, `/owor`. Pojemnik w kilku liniach zbierany do jednego rysunku po 400 ms ciszy (`P.OKNO_MS`, `tempTimer`); `wl plecak dokoncz`. Gra **składa** wstęp kolejnych linii z części (Dodatkowo / Oprocz tego / Ponadto / We wnetrzu × w srodku / wewnatrz / polozone / na wierzchu / na niej × widzisz / zauwazasz / spostrzegasz / dostrzegasz [tez]) — rozpoznaje je `P.rozbierzKontynuacje` po **czasowniku przed `<kategoria>:`**, nie po dosłownej frazie (20.09.2026: „Ponadto dostrzegasz przedmioty:" zostawiało 20 rzeczy pod rysunkiem). Pierwsza linia: `X zawiera A, B i C.` (rzeczownik z `P.POJEMNIKI`) **albo** `X zawiera(ja) nastepujace K: …` (dowolny pojemnik posiadłości/gildii: regał, sejf, kufer, stojak, słój) **albo** blat `Na X leza nastepujace K: …` (huba; rysunek bez pokrywy) |
| `wl plecak` | rysunek pojemnika: szerokość, liczniki, nierozpoznane rzeczy; `wl plecak surowe` zostawia linię gry; `wl plecak test` |
| **`ctrl+\`** | klawisz kontekstowy: brama / woda (ty + najemnik) / balon (po „laduje" **i** gdy stoi w opisie lokacji „Czerwony ogromny balon."; wsiadanie i `/y` po „Dolecielismy") / **kowal** (`wmzp;napraw wszystkie zbroje;naostrz wszystkie bronie;wmdp` — monety z plecaka i z powrotem, kowal kasuje przy oddaniu; drugi raz `odbierz zbroje;odbierz bronie;/dob` — „napraw/naostrz wszystkie" z wiki, niesprawdzone w grze; `/dob` to alias profilu gracza) / tablica / **sklep, karczma, gospoda** (`/tab` — alias profilu gracza: tabliczka + `przejrzyj`; usługa GMCP 3/7 albo słowo w nazwie lokacji, nie „Przed sklepami"; drugie naciśnięcie w tej samej lokacji = wyjście nazwane, `P.stan.tabliczka` gaśnie ze zmianą lokacji) / wyjście nazwane — wg lokacji z GMCP (`modules/podreczny.lua`) |
| `wl podreczny` | co zrobi `ctrl+\` tutaj: lokacja z GMCP (`drzwi`, `usluga`, `wyjscia`), stan bramy/balonu/wody, nauczone miejsca |
| `bossowie` | **bossowie**: spis rozpoznanych (`wiedza/bossowie.lua`: 14 mobów z bazy + **60 przydomków z tabliczek kapitana**, Śródziemie 35 / Orchia 25, 8 połączonych), `bossowie [imię]` — karta (co nosi z oceną, czym bije, zabicia, przydomek), `bossowie dziennik`, `bossowie orchia` / `bossowie srodziemie` — tabliczka z „?" przy nierozpoznanych; **alarm z ramką**, gdy boss pojawi się w linii (raz na 10 min na bossa); **dziennik zabić** po `Zabiles [boss]` (`modules/bossowie.lua`, `Database_wlbossowie.db`) |
| `wl bossowie` | stan: słownik, dziennik, alarmy w tej sesji |
| `manekin` / `manekin najemnik` / `manekin najemnicy` / `manekin [imię]` | **manekin zbrojmistrza**: co masz na sobie (z `i`: `Masz na sobie…`, `Trzymasz…`) slot po slocie i warstwa po warstwie, dziury, propozycje z katalogu, uwagi. **Każdy najemnik ma własny manekin**; bieżący przełącza się po imieniu z gry (`Wzywasz X, placac`, `X dolacza…`, `Za toba przybywa X`, `Rozkazujesz X:`, `ocen najemnika`) — zaczep na odpowiedzi serwera, nie na `nawezwij` (komendy trigger nie widzi, alias by ją zablokował) (`modules/zbrojmistrz.lua`) |
| `kalendarz` / `kalendarz ksiezyc` / `kalendarz sync` / `kalendarz auto [min\|wyl]` / `kalendarz pasek wl\|wyl` | **kalendarz Orchii** (`modules/kalendarz.lua`): zegar gry liczony z czasu realnego (doba = 7200 s, kotwica DOY 81/273 = 16.09.2026 19:20:30 CEST), miesiące 9×40+6, wschód/zachód latem 04:00/20:00; księżyc: 8 faz po okres/8 z **całych dni roku** (faza zależy od DOY: nów DOY 14+k·28 co roku — dwie pełnie ze stycznia 2026 + nów 15.09.2026), model 28 dni jedyny zgodny (`K.modele` trzyma wszystkie zgodne i wskazuje dzień rozstrzygający, gdyby znów było ich kilka); po restarcie serwera zegar gry staje — dwa zgodne wschody/zachody przestawiają kotwicę, `data` poprawia dzień **o najmniej, ile trzeba** (do krawędzi podanego dnia — nie o całe doby: 19.09.2026 kaskada −1/+2 doby przez 5 min różnicy), `kalendarz ustaw HH:MM` ręcznie (**tylko po restarcie**; 21.09 `ustaw 07:00` z rozmytego `czas` przesunął dobry zegar o 1 h gry — moduł ostrzega); **przeskok fazy księżyca** = pomiar północy (`K.poPrzeskokuFazy`: dwa `ob ksiezyc` o różnych fazach ≤ 15 min realnie → północ w środku, kotwica przesuwana, obserwacje z ostatniej godziny przepisane; przy ładowaniu ostatni przeskok z bazy nowszy niż `kotwica_zapis` naprawia kotwicę); obserwacja księżyca < 2 h gry od północy pasuje też do dnia obok (`K.zgodny`, `granicaKsiezycaH`); leśny zachód „Slonce, polyskujac czerwienia, zachodzi." nie ma słowa „horyzont" (`K.rozbiorSlonca`); alarm pełni (ramka pół godziny przed i na starcie okna) z **oknami kwiatu paproci** w czasie realnym (**21:00–02:45 gry** każdej nocy pełni, z 3 nocy 19.09; kwiat poza oknem poszerza granice, „paprotka bez kwiatu" tylko zapisywana — `K.graniceKwiatu`); po `ob ksiezyc` w pełnię podpowiedź „SZUKAJ PAPROTKI" / „kwiat dopiero ok. 21:00" raz na okno; **`kalendarz okna`** (lista: minęło / TERAZ / za ile), alarm okna z tyku (`K.alarmOkna`: ramka 5 min przed i na start, linia przy zamknięciu; noc 0 pomijana — ma ramkę pełni), segment `kwiat: …` w pasku (`K.tekstOkna`); pasek na dole; obserwacje w `Database_wlkalendarz.db`; usypia stary skrypt „Kalendarz najnowszy" (WARLOCK_KAL) |
| `wl kalendarz` / `wl kalendarz reset` | diagnostyka kalendarza: kotwica, pomiary fazy doby z wschodów/zachodów, liczniki, zachód księżyca (z obserwacji); reset kotwicy |
| `ctrl+w` | `/nw` (najemnik wspiera w walce) — `modules/klawisze.lua`, spis: `wl klawisze` |
| `lazik` / `lazik start [kierunek]` / `lazik stop` (**F9**) / `lazik wroc` / `lazik pomin` / `lazik mapa` / `lazik zapomnij` / `lazik szukaj [co]` / `lazik pojemnik sloik\|woreczek\|plecak` / `lazik progi [z] [p]` / `lazik zasieg [n]` / `lazik obszar\|teren\|paprotka wl\|wyl` / `lazik odstep [min]` | **łazik zielarski** (`modules/lazik.lua`, następca „Lazik zielarz 2B" — usypiany przy ładowaniu, MIGRACJA-UWAGI B19): maszyna stanów sterowana odpowiedziami gry — `szukaj ziol` → `Rozgladasz sie…` → wynik (szukanie to **czynność czasowa**: ruch/`ocen`/słoik w jej trakcie → „W tej chwili wykonujesz inna czynnosc", reszta paczki ginie); po znalezisku czeka na ciszę (zielnik `ocen` 0,1 s, słoiki 0,5 s); reguła **3 znaleziska → idź / 2 pudła pod rząd → idź**; lokacja = `gmcp.Room.Info.id`, wyjścia z `Room.Glance` (w terenie gra nie pisze linii wyjść), teren z `Room.Info.rodzaj` (8 las, 12 trakt, 9 równina, 7 wzgórza, 11 bagno, 5/6 góry; 13/14/0/10 = miasto/wioska/budynek/jaskinia → „poza", wraca); tylko kierunki, nigdy nazwane; na rozstajach prosto; ślepa uliczka → BFS do **najbliższej lokacji z niezbadanym wyjściem** (nie stos); mapa trwała `Database_wllazik.db`; stop: `atakuje cie!`, ręczny ruch (nowe id bez komendy), HP z `Char.Vitals`; pauza: zgubiony najemnik, zmęczenie; w oknie kwiatu paproci `szukaj paprotki`. Znaleziska z zaczepu `Z.znaleziono` → `wl.lazik.poZnalezieniu` |
| `wl lazik` | diagnostyka łazika: faza, lokacja z GMCP (**rodzaj** — do potwierdzenia w grze), szukanie, timery, ostatnie zdarzenia |
| `lazik exp` / `lazik exp start [kierunek]` (**F10**) / `lazik exp stop` (**F9**) / `lazik exp tryb sam\|zaslona` / `lazik exp cele [+/-gatunek]` / `lazik exp lecz [n]` / `lazik exp leczmnie [n]` / `lazik exp wsparcie wl\|wyl` / `lazik exp progi [walka] [stop]` / `lazik exp odstep [min]` / `lazik exp zasieg [n]` / `lazik exp obszar\|boss wl\|wyl` / `lazik exp maks [s]` / `lazik exp okazy [n]` / `lazik exp mapa` | **łazik po expowiskach** (`modules/expowisko.lua`): drugi TRYB łazika — chodzenie to ten sam silnik (`L.tryb`, patrz niżej), nowa jest walka. W lokacji **jedna** komenda `gzabij wszystkich` (atakuje wszystkich naraz; po każdym trupie gra SAMA bierze następnego: `Koncentrujesz sie na walce z…` 828× w 7 logach), w trybie `zaslona` jeszcze `przejdz za najemnika` (= ctrl+1 gracza; **działa bez imienia** — 2× w logach, te same odpowiedzi co `przejdz za gorzoma`). Kto stoi w lokacji — z `gmcp.Objects` (patrz „Środowisko"), nie z tekstu (ta linia miesza moby z rzeczami i trupami). **Biała lista celów NA OBSZAR**, zasiana z katalogu znalezisk (`skad` walka/rozklad/cialo, ≥ `okazy` 3 RÓŻNYCH okazów) plus wpisy gracza w `Database_wlexp.db`: stąd „na Orchii nie bijemy orków" wychodzi samo (nigdy ich tam nie zabijał), a `Bagna, MartweBagna` (elf 4, mezczyzn 3) zostają bez celów. Stała lista `E.NIGDY` (elf, czlowiek, krasnolud, straznik, kupiec…) i imiona najemników (`wl.najemnik.czyZnany`) wygrywają zawsze. STOP z ramką: gracz w lokacji, boss (`wl.bossowie.znajdz`), atak kogoś spoza listy, `Wpadasz w panike!`, panika/ucieczka najemnika, HP ≤ próg, walka dłuższa niż `maks`, cisza 45 s przy żywym wrogu. Leczy najemnika `/mlekn` (zna oba cooldowny modlitw z logów). **Łupu NIE zbiera** — robi to aktywny trigger profilu `kosztownosci` (1084× w logach); moduł tylko czeka, aż ucichnie |
| `wl exp` / `wl obiekty` | diagnostyka expowiska (faza walki, cała lista obecnych z GMCP, timery, liczniki) i **surowe `gmcp.Objects`** — to ona pokazała, że `Data` jest paczką zmian, a nie stanem lokacji (26.09.2026) |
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
lua5.1 tools/tests/lup.lua               # 113 asercji na komunikatach o łupie i kluczu gatunkowym
lua5.1 tools/tests/wzorce.lua            # 547 asercji na SAMYCH WZORCACH triggerów
lua5.1 tools/tests/najemnik.lua          # 95 asercji: bramka „to nie ja, to najemnik"
lua5.1 tools/tests/walka.lua             # 161 asercji: broń mobów z linii walki -> baza, sprzatanie katalogu
lua5.1 tools/tests/podreczny.lua         # 167 asercji: klawisz kontekstowy ctrl+\ (brama/woda/balon/zrodelko/kowal/sklep-karczma -> /tab)
lua5.1 tools/tests/zielnik.lua           # 324 asercje: slownik ziol na 51 opisach z gry, trzy formy znaleziska, kwiat paproci, dwa gatunki pod jedna nazwa, liczba mnoga (tylko po liczebniku 2-4, naprawa dopelniaczy), import
lua5.1 tools/tests/plecak.lua            # 208 asercji: klasyfikacja po rzeczowniku, liczebniki, rysunek rowno z oknem, przejecie po paczce, dopiski z wiki, wszystkie frazy kontynuacji (skrzynia 20.09 -> 26 rzeczy), blat (huba), regal/sloj/skrzyneczka
lua5.1 tools/tests/legendy.lua           # 233 asercji: wiedza z wiki - odmiana, runy potwierdzane opisem, 66 unikatow, typy, warstwy, sloty
lua5.1 tools/tests/zbrojmistrz.lua       # 124 asercje: manekin z linii "i", bramka najemnika, kronika ran na zdaniach z logow, glos po ocen
lua5.1 tools/tests/kalendarz.lua         # 277 asercji: zegar na 14 odczytach 'data' i 7 wschodach/zachodach z logow, rozbior linii, modele ksiezyca, korekta 'data' do krawedzi dnia, okna kwiatu paproci, alarm, pelnia 21.09 (tolerancja przy polnocy, przeskok fazy = pomiar polnocy, samonaprawa z bazy, lesny zachod)
lua5.1 tools/tests/sloiki.lua            # 212 asercji: adresowanie sloikow ('b' to nie sloik), reguly, sortowanie w locie, przesyp + odpowiedzi gry (Bierzesz 50 / Wkladasz 13 -> zwrot 37), licznik z linii 19.09.2026, nowy sloik po pelnym (wez sloik z plecaka, przesuniecie liczników i regul, brak zapasu, zajety, reguly w dol przy chowaniu, pojemnik sloik/woreczek/plecak)
lua5.1 tools/tests/bossowie.lua          # 181 asercji: slownik w kazdym przypadku gramatycznym, tabliczki kapitana (60 przydomkow, rozbior doslownego pliku), dziennik zabic, alarm raz na 10 min, karta na tablicy
lua5.1 tools/tests/lazik.lua             # 358 asercji: lazik na symulowanym swiecie (7 lokacji z petla i slepymi uliczkami, GMCP przez handlery z idprev, timery z zegarem, sloiki naprawde zaladowane): regula 3/2, DFS+BFS, odmowy trwale/chwilowe, watchdog + spozniony Room.Info, zajety z rosnacym odstepem, stop/pauza, teren (rodzaj 14 po nazwie, woda), wroc/pomin w drodze, mapa trwala, pelny sloik -> czeka na wymiane sloika
lua5.1 tools/tests/expowisko.lua         # 168 asercji: walka na symulowanym expowisku (GMCP jak w paczce: Nums = obecni, Data = DELTA, sztuczny zegar):
                                         #   regresje z gry 26.09: rejestr obecnych z Nums (mob w Data, ale nie w Nums, sie NIE liczy), region z podobszarow,
                                         #   kto jest mobem/druzyna/graczem/cialem, biala lista na obszar (ORKI NA ORCHII odsiane), tryb sam vs zaslona,
                                         #   szeregi (juz zaslonieta / bez miejsca / cooldown / brak najemnika), leczenie najemnika z dwoma cooldownami,
                                         #   nowy mob w trakcie walki, panika moja i najemnika, prog zdrowia, watchdogi, runda po respawnie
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

Lua 5.1 i `luac5.1` nie są zainstalowane w systemie — w razie potrzeby
pobierz LuaBinaries (`lua-5.1.5_Win64_bin.zip`) do katalogu tymczasowego.
`migrate.py` bierze ścieżkę do `luac` ze zmiennej `LUAC`.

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
  **mianownik** — łączy je `wl.lup.rdzen` + `wl.lup.toSamo`.
- `wl.skale` — słowa Warlocka na liczby (wyważenie, skuteczność, parowanie,
  krytyki, szybkość, stan, okres użytkowania, siła efektów). Ta sama
  14-stopniowa drabina przysłówków obsługuje też ochronę zbroi.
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
  **W `cecho` nie wolno użyć `<-`** — strzałki tylko `->`.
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
  Catch-all `tempRegexTrigger("^")` rejestrowany
  wprost (jak podajnik bloków) — `wzorce.lua` go nie testuje. Wzorce
  odmów ruchu (15 form) i walki z logów: liczby trafień w komentarzach.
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
  leczenie, szereg, progi, watchdogi) → `E.koniecWalki` → `E.poCiszy` →
  `L.dalej`. Timery **własne** (`E.zaplanuj` / `E.skasuj`, jeden na nazwę) —
  łazik trzyma swoje `krok` i `watchdog` na fazy chodzenia i nie wolno mu ich
  podmieniać spod ręki. Ustawienia, biała lista i lokacje w `Database_wlexp.db`.
  **Bez `<` w treści** (`cecho` bierze je za znacznik koloru i zjada wszystko
  do najbliższego `>`): progi pisz jako „7/13 i mniej", nie jako porównanie.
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
