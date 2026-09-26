# Plan prac

Dokument roboczy — aktualizowany na bieżąco. Tu jest odpowiedź na pytanie
„gdzie jesteśmy i co dalej".

---

## Kolejność i status

| # | Krok | Status |
|---|---|---|
| **0** | **Porządki: duplikaty + drobne błędy** | ✔ **zrobione i potwierdzone w grze 11.09.2026** |
| 1 | Kalendarz — pilot przeprowadzki do plików | ✔ 17.09 `modules/kalendarz.lua` (zegar z czasu realnego, model księżyca, alarm pełni) |
| **2a** | **Fundament: narzędzia + zapis + bloki** | ✔ **zrobione 11.09.2026**, testy zielone |
| **2b** | **Zbrojownia: baza przedmiotów + szukanie** | ✔ **działa w grze 11.09.2026** — rozbudowa czeka na logi |
| **2c** | **Logger lootu (4 drogi lupu)** | ✔ **działa w grze 11.09.2026** |
| **2d** | **Przerobienie logu z rozgrywki + 7 poprawek** | ✔ **12.09.2026**, testy zielone — patrz sekcja 2d |
| **2e** | **Alarmy: kolorowanie linii, które nie powinny umknąć** | ✔ **12.09.2026**, 14 wpisów, nic nie wysyła do gry |
| **2f** | **Zioła: poza zbrojownię, naprawa zielnika w profilu** | ✔ **12.09.2026**, łatka wprowadzona i zweryfikowana |
| **2g** | **Kolory czarów: gradient siły lancy + błękity leczenia** | ✔ **12.09.2026**, `modules/magia.lua`, trzy kolidujące triggery wyłączone |
| **2h** | **Zbrojownia II: klucz gatunkowy, bramka najemnika, broń mobów z walki, `ocen [mob]` do bazy** | ✔ **14–15.09.2026**, 9 zestawów testów zielonych — patrz sekcja 2h |
| **2i** | **Podręczny klawisz `ctrl+\`: brama / woda / balon / tablica z kontekstu GMCP** | ✔ **15.09.2026**, `modules/podreczny.lua`, 91 asercji — patrz sekcja 2i |
| **2j** | **Zielnik: słownik gatunków, `ocen [pełna nazwa]`, miejsca z GMCP, karta zielnika** | ✔ **15.09.2026**, `modules/zielnik.lua` + `wiedza/ziola.lua`, 219 asercji — patrz sekcja 2j |
| **2k** | **Plecak: zawartość pojemnika jako rysunek, klasyfikacja po rzeczowniku** | ✔ **15.09.2026**, `modules/plecak.lua`, 131 asercji — patrz sekcja 2k |
| **2l** | **Logi 16.09: źródełko (`ze`), reguła dwóch okazów, „ramiona" w pancerzu, ozdobniki obuchowe** | ✔ **16.09.2026 (wieczór)**, 4 usterki z logów naprawione, 13 zestawów testów zielonych — patrz sekcja 2l |
| **2m** | **Bossowie: słownik, dziennik zabić, alarm przed walką, karta na tablicy** | ✔ **16.09.2026 (noc)**, `modules/bossowie.lua` + `wiedza/bossowie.lua`, 147 asercji — patrz sekcja 2m; czeka na listę bossów z gry od użytkownika |
| **2n** | **Zbrojmistrz: wiedza z wiki (runy nazw, poświaty, 66 unikatów, typy broni, warstwy), manekin z `i`, kronika ran, głos po `ocen`, kowal pod `ctrl+\`, dopiski w plecaku** | ✔ **17.09.2026 (noc)**, `wiedza/legendy.lua` + `modules/zbrojmistrz.lua`, 357 nowych asercji, 16 zestawów testów zielonych — patrz sekcja 2n; **NIE sprawdzone w grze** |
| **2o** | **Logi 16.09 (22:24) i 17.09 (08:16): manekin i kronika działają w grze; 6 poprawek** | ✔ **17.09.2026**, 16 zestawów zielonych — patrz sekcja 2o |
| **2p** | **Pełnia 19.09: kwiat paproci (`szukaj paprotki`, okna księżyca), korekta `data` do krawędzi dnia, zielnik (3 formy znaleziska, dwa gatunki pod jedną nazwą, liczba mnoga), SŁOIKI (reguły, auto-chowanie, przesyp, licznik)** | ✔ **19.09.2026**, `modules/sloiki.lua`, 17 zestawów zielonych — patrz sekcja 2p; **NIE sprawdzone w grze** |
| **2q** | **Pojemniki posiadłości: bramka rdzenia po `deleteLine`, wszystkie frazy „Ponadto/Dodatkowo/Oprocz tego … widzisz/zauwazasz/spostrzegasz/dostrzegasz", blat („Na wielkiej hubie leza…"), regał/słój/skrzyneczka** | ✔ **20.09.2026**, `core.lua` + `plecak.lua`, 208 asercji plecaka — patrz sekcja 2q; **NIE sprawdzone w grze** |
| 3 | Bestiariusz | czeka — `wl.ocen.mob` już parsuje, brakuje widoku i `ob <mob>` |
| 4 | Pomocnik alchemika | czeka (fundament gotowy) |
| **5a** | **Łazik zielarski: nowy `modules/lazik.lua` (DFS po id z GMCP, reguła 3 znaleziska / 2 pudła, cofanie do najbliższej niezbadanej lokacji, teren z GMCP, stop na walkę, mapa trwała, `lazik wroc`)** | ✔ **20.09.2026**, 358 asercji — patrz sekcja 2r; **POTWIERDZONE w grze 21.09** (log 08:52) |
| **5b** | **Nowy słoik po pełnym: `sloiki nowy` — `wez sloik z plecaka`, przesunięcie liczników/reguł (wzięty słoik jest 1.), zioła z rąk do nowego; pojemność > 1000 g odrzucana** | ✔ **21.09.2026**, `sloiki.lua` 193 asercji — patrz sekcja 2s; **NIE sprawdzone w grze** |
| **5c** | **Łazik po expowiskach: nowy tryb łazika (`gzabij wszystkich`, zasłona najemnika, biała lista celów na obszar z bazy zabić, kółko po respawnie)** | ✔ **25.09.2026**, `modules/expowisko.lua` + wtyczka trybu w `lazik.lua`, 155 asercji — patrz sekcja 2u; **pierwszy przebieg w grze 26.09 wykryl 2 bledy** (`Data` to delta, region bez podobszarow) — naprawione, patrz sekcja 2v |
| 5 | Boty: górnik | czeka na opis |

### Dlaczego w tej kolejności

**Porządki najpierw**, bo dopóki każdy alias wysyła komendę dwa razy, nie da się
odróżnić „nowy skrypt ma błąd" od „stary zestaw dubluje". Przy botach podwójna
komenda to podwójna akcja w grze.

**Kalendarz jako pilot**, bo jest samodzielny, to czysta logika i zero ryzyka dla
rozgrywki. Przeprowadzamy **jeden** skrypt z profilu do plików zamiast 111 naraz —
sprawdzamy cały obieg na czymś bezpiecznym.

**Loot/zbrojownia przed bestiariuszem i alchemikiem**, bo to ta sama maszyna.
Wszystkie trzy robią: złap wieloliniowy blok tekstu → sparsuj na rekord → zapisz
trwale → daj przeszukiwać. Zbudowane osobno = ta sama hydraulika trzy razy.
Zbudowane raz — kolejne to już tylko parser i widok.

**Boty na koniec**, bo wymagają najwięcej logów, niosą realne ryzyko w grze
i skorzystają na tym, że baza wiedzy już istnieje.

### Co z tego wynika technicznie

Trzy rzeczy znalezione w istniejących skryptach, które kształtują fundament:

- **Te same funkcje pomocnicze, przepisane po wielekroć i nie tak samo.**
  Policzone dokładnie w plikach:

  | funkcja | kopii | rozjazd |
  |---|---|---|
  | `trim` | 9 pod tą nazwą (+2 pod innymi w `efekty_new`) | 8 ma `s = s or ""`, **`jubiler` nie ma** — tam `trim(nil)` wywala błąd |
  | `stripAngleTags` | 7 | identyczne |
  | `stripAnsi` | 2 (+2 warianty w `efekty_new`) | identyczne |
  | `cleanLine` | 3 | **dwa zachowania**: `pojemniki` pomija `stripAnsi`, łaziki nie |
  | `normPL` | 3 | **dwa zachowania**: `pojemniki` skleja spacje, łaziki nie |

  Do tego **wszystkie trzy kopie `normPL` gubią WIELKIE polskie litery**:
  wołają `:lower()` *przed* podmianą `ą`→`a`, a `string.lower` w Lua 5.1
  działa bajtowo i nie rusza UTF-8. „Żmija" wychodzi z `normPL` jako
  „Żmija", nie „zmija" — więc porównanie kluczy cicho nie trafia.
  → wspólny moduł narzędziowy (zrobione: `modules/wspolne/narzedzia.lua`).
- **Trwałość danych na 4 sposoby**: JSON przez `io.open` (Zielnik),
  `table.save` (Górnik), `getVar`/`setVar` (licznik pogrzebów), własna
  implementacja (Kalendarz). → jedna warstwa zapisu
  (zrobione: `modules/wspolne/baza.lua`).
- **Skrypty nie sprzątają swoich triggerów**: łazik tworzy 15, ubija 2.
  Po kilku przeładowaniach masz kilkanaście triggerów robiących to samo.
  → wszystko przez `wl.remember`.

Baza: **sqlite Mudleta** (`db:create`/`db:add`/`db:fetch`). Paczka
`warlock_scripts` już z niej korzysta — stąd `Database_*.db` w profilu.
Nie wymyślamy nowego mechanizmu.

---

# KROK 0 — porządki

> **✔ WYKONANE 11.09.2026, 08:47.** Zmiany wprowadzone bezpośrednio w profilu
> Mudleta skryptem `tools/profil_krok0.py` (Mudlet był zamknięty). Efekt:
> `current/2026-09-11#08-47-45.xml` oraz `autosave.xml`.
> Kopia zapasowa sprzed zmiany:
> `E:\programy\Warlock-profil-backup\2026-09-11_przed-krokiem-0\`.
>
> **15 zmian, zero kasowania:** 12 rzeczy wyłączonych (`isActive="no"`),
> `wl-bootstrap` włączony, plus przeniesienie `alias_reset_ritual()` z pola
> *command* do skryptu. Zweryfikowane porównaniem element po elemencie:
> liczba elementów identyczna (10 625), zmienionych atrybutów 13, zmienionej
> treści 2 pola — i nic poza tym. Osobno sprawdzone, że wszystko, co miało
> zostać włączone (górne `warlock_scripts`, folder z Twoimi rzeczami, dłuższe
> `kosztownosci`, właściwy `wor`, `zaslona`, `z3`–`z5`), nadal jest aktywne.
>
> Opis poniżej zostaje jako dokumentacja tego, co i dlaczego zostało zrobione.
> **Nie musisz już nic klikać** — zostaje sprawdzenie w grze, patrz „Sprawdzian".

## 0a. Wyłączenie zdublowanego zestawu

Folder `2026-02-21#20-32-00` powstał przy imporcie profilu do Mudleta. Zawiera
kopię **bajt w bajt** rzeczy, które już były w profilu — plus Twoje własne
rzeczy, których nie ma nigdzie indziej. Obie kopie są aktywne, więc wszystko
odpala się podwójnie.

### Metoda: wyłączamy, nie kasujemy

**Deactivate zamiast Delete.** Efekt jest identyczny (sprawdzone w źródłach
Mudleta: `TTrigger::match`, `TAlias::match` i `TKey::match` zaczynają się od
`if (isActive())`, a do rzeczy w środku folderu Mudlet w ogóle nie schodzi, gdy
folder jest wyłączony), ale **wszystko da się cofnąć jednym kliknięciem**.
Jeśli wyłączysz nie ten folder co trzeba, od razu to zobaczysz — coś przestanie
działać — i po prostu włączasz z powrotem. Skasowanego nie odzyskasz.

Kasować można później, na spokojnie, jak wszystko będzie chodzić.

### Jak się tam dostać

1. W oknie gry: **Alt+E** — otwiera osobne okno **Editor**.
2. **Dopiero w tym oknie** naciskasz Ctrl+1 / Ctrl+2 / Ctrl+3 / Ctrl+5.
   (`Alt+3` nie robi nic — to musi być `Ctrl`, i to wewnątrz okna Editor.)

### Gdzie dokładnie jest ten folder

Tak wygląda Twoja lista po lewej stronie — sprawdzone w zapisanym profilu.
W Triggerach, Aliasach i Keys szukany folder jest **ostatni na liście**:

```
Ctrl+1  Triggers            Ctrl+2  Aliases
 1. warlock_scripts/         1. run-lua-code/
 2. kosztownosci             2. deleteOldProfiles/
 3. 2026-02-21#20-32-00/ ←   3. enable-accessibility/
                             4. echo/
Ctrl+5  Keys                 5. warlock_scripts/
 1. warlock_scripts/         6. 2026-02-21#20-32-00/ ←
 2. zaslona
 3. zaslona off             Ctrl+3  Scripts
 4. 2026-02-21#20-32-00/ ←   1. deleteOldProfiles/
                             2. gui-drop/
                             3. WarlockScriptsInstaller/
                             4. warlock_scripts/
                             5. 2026-02-21#20-32-00/ ←
                             6. wl-bootstrap
```

Kliknij **trójkącik/strzałkę** obok folderu z datą, żeby go rozwinąć.

### Co wyłączyć — 7 folderów

Wewnątrz rozwiniętego `2026-02-21#20-32-00` klikasz pozycję i naciskasz
**Deactivate** na górnym pasku. Nazwa powinna zszarzeć.

**Ctrl+1 — Triggers** (1 folder, 170 elementów):

- [ ] `warlock_scripts`

**Ctrl+2 — Aliases** (5 folderów, 57 elementów):

- [ ] `echo`
- [ ] `run-lua-code`
- [ ] `enable-accessibility`
- [ ] `deleteOldProfiles`
- [ ] `warlock_scripts`

**Ctrl+5 — Keys** (1 folder, 39 elementów):

- [ ] `warlock_scripts`

Potem **Ctrl+Shift+S** (Save Profile).

### ⚠ Jedyne miejsce, gdzie można się pomylić

W każdej sekcji są **dwa** foldery `warlock_scripts`. Ten **na górze listy
zostaje** — jego nie ruszasz. Ten do wyłączenia jest **wcięty pod folderem
z datą**:

```
Triggers
├── warlock_scripts          ← ZOSTAJE aktywny
├── kosztownosci
└── 2026-02-21#20-32-00      ← ZOSTAJE aktywny (w środku są Twoje rzeczy!)
    └── warlock_scripts      ← TEN wyłączamy (wcięty, pod datą)
```

Nie wyłączaj całego folderu z datą — w środku siedzą Twoje własne skrypty
(Zielnik, Kalendarz, Górnik, 50 aliasów, keybindy z1–z5…).

### Sprawdzian

Wpisz w grze `/pomoc`. **Przed** wyłączeniem pomoc wypisuje się **dwa razy**,
**po** — raz. To samo z każdym innym aliasem paczki.

Uwaga: `exists("zgony", "trigger")` po samym *wyłączeniu* nadal pokaże **2**,
bo liczy zarejestrowane pozycje niezależnie od tego, czy są aktywne. Na 1
zejdzie dopiero po skasowaniu. Do sprawdzenia „czy przestało się dublować"
używaj `/pomoc`.

### Sekcja Scripts — osobna sprawa

W Scripts też są 4 duplikaty (`gui-drop`, `deleteOldProfiles`,
`warlock_scripts`, `WarlockScriptsInstaller`), ale tam **wyłączenie nic nie
da**: Mudlet wykonuje ciało skryptu przy wczytywaniu profilu niezależnie od
tego, czy jest aktywny (flaga rządzi tylko obsługą zdarzeń — sprawdzone
w `XMLimport::readScript` i `TScript::setScript`).

Na szczęście akurat tam duplikacja jest nieszkodliwa: te skrypty tylko
definiują funkcje, więc drugi przebieg nadpisuje to samo. `warlock_scripts/init`
to `require("warlock_scripts")`, a Lua i tak cache'uje moduły. **Zostaw je
na razie w spokoju** — skasujemy przy okazji.

### Przy okazji: `wl-bootstrap` jest oznaczony jako nieaktywny

W zapisanym profilu ma `isActive="no"`. Zestaw i tak się ładuje (ciało skryptu
wykonuje się niezależnie od flagi), ale to myli i zablokowałoby obsługę zdarzeń,
gdybyśmy kiedyś ją dodali.

**Napraw:** Ctrl+3 → kliknij `wl-bootstrap` → **Activate** → Ctrl+Shift+S.

## 0b. Drobne usterki — decyzje podjęte 11.09.2026

Pięć rzeczy, które psują coś **teraz**. Decyzje zapadły:

| # | Co | Decyzja |
|---|---|---|
| B1 | Alias `/wor` istnieje **dwa razy**, identyczny — woreczek otwiera się i zamyka dwukrotnie | wyłączyć ten w `dob/` |
| B2 | **Ctrl+1** i **Ctrl+2** robią po dwie rzeczy naraz (`zaslona` + `z1`) | **zostaje `zasłona`** — `z1` i `z2` wyłączone, `z3`–`z5` bez zmian |
| B3 | Dwa aktywne triggery `kosztownosci` — po każdym zabiciu lecą **obie** sekwencje | zostaje ten dłuższy (z `/zsk`), krótszy wyłączony |
| B4 | `modlitwa gotowa` i `sfera czar` to identyczny trigger | wyłączyć `sfera czar` |
| B5 | `/resetritual` ma `alias_reset_ritual()` w polu *command* → wysyła ten tekst do gry jako komendę | przenieść do pola skryptu |

**Uwaga do B2:** `z1`–`z5` to komplet pięciu (Ctrl+1…Ctrl+5 → `/z 1`…`/z 5`).
Wyłączenie `z1` i `z2` robi w nim dziurę — szeregi 1 i 2 zostają tylko do
wpisania ręcznie. Jeśli zmienisz zdanie, alternatywą bez strat jest przeniesienie
`zasłony` na wolne **Ctrl+6 / Ctrl+7** (sprawdzone: ani Twoje keybindy, ani
paczka `warlock_scripts` ich nie zajmują — numpadowe 6/7 z paczki to inny
modyfikator).

### Gdzie to jest i co kliknąć

Wszędzie **Deactivate**, nie Delete — z tego samego powodu co w 0a: pomyłkę
widać od razu i cofa się ją jednym kliknięciem. Jedyny wyjątek to B5, bo tam
trzeba przenieść tekst między polami.

**Ctrl+1 — Triggers**

- [ ] **B3:** `kosztownosci` — pozycja **2 na samej górze listy** (nie ta
      w folderze z datą!) → Deactivate
- [ ] **B4:** rozwiń `2026-02-21#20-32-00` → `sfera czar` (21. pozycja,
      tuż pod `modlitwa gotowa`) → Deactivate

**Ctrl+2 — Aliases**

- [ ] **B1:** rozwiń `2026-02-21#20-32-00` → rozwiń alias `dob` (15. pozycja)
      → w środku siedzi `wor` → Deactivate.
      Ten drugi `wor`, leżący luzem w folderze z datą, **zostaje**.
- [ ] **B5:** w tym samym folderze znajdź alias `zsk reset`
      (regex `^/resetritual$`). W polu **command** stoi `alias_reset_ritual()`
      — **wytnij ten tekst**, pole zostaw puste, a tekst **wklej do dużego
      okna skryptu poniżej**. Sąsiedni alias `zsk` (`^/ritual$`) jest już
      zrobiony dokładnie tak — możesz na niego zerknąć dla pewności.

**Ctrl+5 — Keys**

- [ ] **B2:** rozwiń `2026-02-21#20-32-00` → `z1` i `z2` (pierwsze dwa klawisze
      pod folderem `warlock_scripts`) → Deactivate oba.
      `z3`, `z4`, `z5` **zostawiasz włączone**.

Na koniec **Ctrl+Shift+S**.

### Sprawdzian 0b

| co wpisujesz | przed | po |
|---|---|---|
| `/wor` | woreczek otwiera się i zamyka **dwa razy** | raz |
| `/resetritual` | gra odpowiada, że nie zna komendy `alias_reset_ritual()` | licznik się resetuje, bez komunikatu o błędzie |
| Ctrl+1 | idzie `przejdz za gorzoma` **i** `/z 1` | tylko `przejdz za gorzoma` |
| zabicie moba | `wez kosztownosci z ciala` leci **dwa razy** | raz, plus reszta sekwencji z `/zsk` |

### Co z tym w repo

Poprawek **nie wpisuję ręcznie w `modules/legacy/`** — ten katalog jest
generowany przez `tools/migrate.py` i kolejna regeneracja by je skasowała.
Decyzje są odnotowane w `MIGRACJA-UWAGI.md` przy punktach B1–B5, żeby nie
wróciły przy przeprowadzce gałęzi `user` do plików. Dziś i tak liczy się tylko
żywy profil: cała gałąź `legacy` jest w manifeście wyłączona.

Reszta uwag (B6–B9, C1–C4) czeka w `MIGRACJA-UWAGI.md` — poprawimy je przy
przeprowadzce, żeby nie klikać dwa razy.

---

# KROK 1 — Kalendarz (pilot przeprowadzki)

## ✔ Zrobione 17.09.2026 — `modules/kalendarz.lua`

Zamiast przepisywać stary skrypt, zmierzono zegar gry na 27 logach
(11–17.09; czas realny linii z kotwic w bazach sqlite, patrz CLAUDE.md
„ZEGAR GRY TO CZAS REALNY"): doba = 7200 s, początek doby o nieparzystej
godzinie + 20:30 CEST, wschód/zachód latem 04:00/20:00, księżyc zmienia fazę
raz na dobę o północy; nów DOY 70, I kwadra 80, przed pełnią 81, po pełni 89,
III kwadra 93 → cykl 28 dni. **Zapiski użytkownika ze stycznia 2026**
(`tools/tests/logi/kalendarz_styczen_2026.txt`, dwie pełnie DOY 199 i 224
roku 265) potwierdziły 28 i pokazały, że faza zależy od **dnia roku** (nów
DOY 14 + k·28 co roku) oraz że **zegar gry staje w czasie przestojów serwera**
(styczeń→wrzesień: −21 h; 24→26.01: +14 min) — stąd przestawianie z dwóch
zgodnych wschodów/zachodów i `kalendarz ustaw HH:MM`. Poprzednia pełnia:
17.09 01:20–09:20 (użytkownik: „jakieś 10 h temu" o 21:18 ✓). Następna:
sob 19.09 09:20–17:20 (zegar potwierdzony `data` 17.09 22:24).
Testy: `tools/tests/kalendarz.lua` (166). Stary skrypt „Kalendarz najnowszy"
usypiany przy ładowaniu; trwale wyłączy go `tools/profil_wylacz_przejete.py`
(Mudlet zamknięty).

Do sprawdzenia w grze: pasek na dole (createMiniConsole — nietestowalny
poza Mudletem), `kalendarz` po `reload`, linia „(kalendarz) ksiezyc: …" po
`ob ksiezyc`, dostrojenie „zegar dostrojony o ±N s" po trzecim
wschodzie/zachodzie, ramka pełni w sobotę.

### 19.09.2026 — pierwsza pełnia z modułem: co poszło nie tak i co poprawiono

Logi `2026-09-19#09-13-37` i `#09-56-36` (rozwinięte: 4460 + 505 linii).
Użytkownik zebrał **48 kwiatów paproci** — ale nie tak, jak podpowiadał moduł.

- **`szukaj kwiatu paproci` nie działa** („Nie udalo ci sie znalezc niczego
  interesujacego", 3×). Działa **`szukaj paprotki`**: „Znajdujesz dluga
  lisciasta rosline." + „Po dokladnym przygladnieciu sie dlugiej lisciastej
  roslinie ktora znalazles zauwazasz cos dziwnego - czerwonozloty pozwijany
  kwiat, o ktorym mowa glownie w legendach." — 48/58 paprotek w oknie.
  Warunek: księżyc **w pełni** (od północy gry DOY 112 ≈ 09:31–09:34 real)
  **i nad horyzontem** (kwiaty do ~02:10 gry; potem 7 paprotek bez kwiatu
  i „W tej chwili ksiezyc jest gdzies schowany za horyzontem").
- **Korekta po `data` psuła zegar**: model 5 min gry za północą, gra jeszcze
  ze starym dniem → „poprawiam o −1 dobe", chwilę później „+2 dob", trzy
  ręczne `kalendarz ustaw`. Teraz `K.poDacie` przesuwa do **krawędzi**
  podanego dnia (o minuty); dwa `data` po obu stronach północy dają kotwicę
  z dokładnością do odstępu między nimi.
- Ramka pełni i zwój pokazują **okna kwiatu**; po `ob ksiezyc` w pełnię
  podpowiedź raz na okno. Użytkownik poprosił o „kiedy mam kolejne okno
  w tej sesji" → `kalendarz okna`, segment `kwiat: …` w pasku, `K.alarmOkna`
  z tyku (ramka 5 min przed i na start, linia przy zamknięciu).
- **Noce 2 i 3 (logi 11:29, 14:52, 15:11) obaliły „od zachodu słońca do
  zachodu księżyca"**: noc 3 o 20:00–20:12 osiem paprotek bez kwiatu (księżyc
  wzeszedł ~17:00), kwiaty 21:25→02:48, potem 9 bez kwiatu przy księżycu
  „tuz nad zachodnim" (jeszcze widocznym); noc 2 kwiaty od ~22:30 do ≥02:45.
  Okno = **21:00–02:45 gry** (`K.KWIAT_OD/DO_DOMYSLNY`), kwiaty poza nim
  poszerzają, `poPaprotce` zapisuje „bez-kwiatu" (timer 1 s po paprotce).
  Użytkownik: „jak księżyc jest nisko nad horyzontem, już nie da się
  znaleźć". Przy okazji: `zachodKsiezyca` kurczył okno po kwiecie
  (widoczny + 15 min) — teraz tylko podnosi; klucze alarmów per noc pełni
  (przesunięcie zegara o 3 min dawało drugie „pierwszy kwiat tej nocy");
  `K.hhmm` zamiast `godzinaTekst` na ułamkach (03:09 zamiast 03:10);
  komunikaty słońca z lasu; podpowiedź `kalendarz ustaw 20:00` przy
  „tarczy slonecznej znikajacej".
- **Słoiki po dwóch sesjach**: licznik zaczęty na napoczętym słoiku „nauczył"
  441 g, potem 1879 g → pole `pewny` (po `ob sloik` / `wyzeruj`), minimum
  600 g, `Wkladasz … sloik do … plecaka` przesuwa liczniki numerowane
  (dawny 2. → 1.), `Bierzesz … sloiki z plecaka` tylko ostrzega.
- Zielnik nie łapał „Nie znajdujesz tego co chciales, lecz udaje ci sie
  znalezc X." (~40 znalezisk bez oceny; użytkownik dołożył `ocen ziolo` do
  makra → 30× „Co chcesz ocenic?"). Słownik: **wanilia płaskolistna**
  (wpadała w Storczyk kukawka przez „z rodziny storczykowatych"), **Kwiat
  paproci** (`Osmunda regalis`), **Borowik szlachetny** `Boletus edulis` —
  ten sam wygląd co szatański, wpis przełączał się przy każdej ocenie →
  kolumna `takze` + „?" w rysunku słoika. „nie umiesz znalezc" było czytane
  jako „umiesz". Skrót `zielnik [nr] = X` (użytkownik tak wpisał).
- Słoik mieści ~66 ziół / ~680 g („X jest zbyt ciezka i nie wejdzie do …
  sloika" — limit wagowy). W sklepie z ekwipunkiem: słoiki niebieskawy /
  czerwonawy / zielonkawy po ~8 sr; użytkownik ma 6 identycznych
  niebieskawych (kupione 19.09), 2 pełne z kwiatami wymieszanymi z paprotką.

## ✔ 2p. Słoiki — `modules/sloiki.lua` (19.09.2026)

Użytkownik: „chciałbym mieć tylko 1 słoik z kwiatami paproci a resztę ziół
osobno … dużo pisania". Rozwiązanie w trzech częściach (opis w nagłówku
modułu i w MANUAL.md „Słoiki"):

1. **Reguły `gatunek → słoik`** (`Database_wlsloiki.db`) i **auto-chowanie**
   (`sloiki auto wl`): zaczep na końcu `Z.znaleziono` → `S.poZnalezieniu`;
   kolejka opróżniana po 0,5 s (`tempTimer` przez `wl.remember`), komendy
   pogrupowane po słoiku (paprotka + kwiat = dwie grupy, każdy słoik otwarty
   raz). Szukanie zostaje ręczne.
2. **`sloiki przesyp [co] z [nr] do [nr]`** — `planPrzesypu` składa
   `otworz A; wez <mnoga> z A; zamknij A; otworz B; wloz <mnoga> do B;
   zamknij B`; `[co]` = gatunek / nazwa / `wszystko` / `reszta`. Liczba
   mnoga: `Z.formaMnoga` (forma z gry, jeśli ją widzieliśmy — „dwa poduszkowate
   pekate grzyby", rysunek słoika — inaczej reguła: przymiotnik `-y/-a → -e`,
   `-ki/-gi → -kie/-gie`, rzeczownik z tabeli `MNOGA_RZECZ`). 17 nazw z logów
   sprawdzonych w teście, 6 z nich potwierdzonych formą z gry.
3. **Licznik zapełnienia** (`Database_wlsloikistan.db`): triggery-obserwatory
   `Wkladasz … do otwartego … sloika` / `Bierzesz … z …` / `… jest zbyt
   ciezka i nie wejdzie …` (tabulator po prompcie!), wagi z zielnika, progi
   80/90 %, nauka pojemności przy „PEŁNY" (gdy licznik ≥ 60 % domyślnych
   680 g), `P.dokoncz` w plecak.lua woła `S.zPojemnika(r)` — rysunek słoika
   przelicza od zera.

Adresowanie: `1`–`8` (`drugi sloik` / `drugiego sloika`), `sloik` = 1,
przymiotnik koloru (≥ 3 litery, na `-y`/`-i`; **nie** litery `a`/`b` —
gracz wpisał `z B do A` jak w pomocy i do gry poszło `otworz b sloik`).
**Pułapka:** `<-` w `cecho` to znacznik koloru — opis wysyłki zjadał połowę
linii; strzałki tylko `->`.

**Pierwszy przesyp w grze (log 19.09 21:49–22:03) — trzy usterki, naprawione
tej samej nocy:**

1. `Bierzesz 50 czerwonozlotych pozwijanych kwiatow` → `Z.zapamietajMnoga`
   zapisało **dopełniacz** jako liczbę mnogą (gra odmienia po liczebniku jak
   polszczyzna: 2–4 mianownik, 5+ dopełniacz) i drugi przesyp wysłał `wez
   czerwonozlotych pozwijanych kwiatow`. Teraz: nauka tylko po liczebniku
   2–4 (`Z.liczebnikMianownik`), forma musi wyglądać na mianownik
   (`Z.mnogaWyglada`: bez `-ych/-ich`, rzeczownik na samogłoskę),
   `Z.naprawMnoga()` przy starcie wykreśla zepsute wpisy (w bazie były dwa:
   kwiat paproci i paprotka).
2. `sloiki przesyp kwiat paproci z B do A` — litery z pomocy (`[A]`/`[B]`)
   przeszły jako „kolor" → `otworz b sloik` → „Co chcesz otworzyc?". Teraz
   `S.sloik` odrzuca to z podpowiedzią, pomoc mówi `[nr]`.
3. `wloz … do drugiego sloika` → `Wkladasz 13 …` — drugi słoik był pełny,
   gra włożyła 13 z 50 i **o reszcie nie powiedziała nic** (37 zostało w
   rękach; gracz ratował się `/slo`). Teraz przesyp ma **kontekst**
   (`S.wTrakcie`, `S.rozpocznijPrzesyp`): `Bierzesz` księguje się na słoik
   źródłowy, `Wkladasz`/„zbyt ciezka" na docelowy (kolejne `wloz` z planu —
   oba słoiki nazywają się tak samo), po ostatniej odpowiedzi (albo po 8 s)
   `S.rozliczPrzesyp` odsyła różnicę do źródłowego (`otworz A; wloz <mnoga>
   do A; zamknij A`), docelowy dostaje PELNY + naukę pojemności; gdy nic nie
   weszło i nie było „zbyt ciezka" — `wloz ziola` i podpowiedź, że gra nie
   zrozumiała nazwy. Nowy trigger-obserwator `sloiki-niezrozumiane` („Wez
   co?", „Wloz co do czego?", „Co chcesz otworzyc?", „Zamknij co?") ostrzega
   tylko w trakcie przesypu. Dodatkowo `sloiki regula kwiat paproci 2` (bez
   `=`) przechodzi, gdy ostatnie słowo to numer / znany kolor.
   Potwierdzone w grze: `wez <mnoga> ze sloika` bierze wszystko naraz,
   `otworz drugi sloik` działa; kolor nadal nie sprawdzony (oba niebieskawe).

**Do sprawdzenia w grze** (log po `reload`): „(sloiki) X -> 2. sloik" po
znalezisku przy `sloiki auto wl`; czy gra przyjmuje `wez czerwonozlote
pozwijane kwiaty ze sloika` (wszystkie naraz) i `otworz czerwonawy sloik`;
„(sloiki) … PELNY" przy odmowie; `sloiki` po `ob sloik`; w kalendarzu: „data
z gry … cofam o N min (do konca dnia …)" zamiast „o −1 dobe", ramka pełni
z oknami, „(kalendarz) ksiezyc w pelni nad horyzontem … SZUKAJ PAPROTKI" po
`ob ksiezyc`, „pierwszy kwiat paproci tej nocy o HH:MM"; w zielniku:
„(zielnik) KWIAT PAPROCI!", linia po „Nie znajdujesz tego co chciales…",
„ta sama nazwa bywa tez: Borowik …". Sugestia dla użytkownika: `zielnik auto
nowe` (61× `ocen` paprotki = ~430 linii szumu) i jeden słoik innego koloru.

## ✔ 2q. Pojemniki posiadłości (20.09.2026)

**Zgłoszenie:** „mam swoja posiadlosc mala w grze, ale kufry, skrzynie itd
zle pokazuja swoja zawartosc" + log `2026-09-20#08-04-35`. W logu: `ob druga
skrzynie` → rysunek „prosta skrzynia . 4 rzeczy", pod nim resztka „pochwa."
i surowa linia „Ponadto dostrzegasz przedmioty: 54 metalowe gwozdzie, …"
(20 rzeczy). To samo w logach 18.09 i 19.09 22:03 (4×); `ob regal` 19.09
został w całości surowy. Trzy przyczyny, każda osobno sprawdzona:

1. **Bramka rdzenia „raz na linię" gubiła linię po `deleteLine()`.**
   `wl.trigger` z kilkoma wzorcami zakłada osobne obiekty i dedupluje kod po
   `getLineNumber()`. Ze źródeł 4.19.1 (`TBuffer::translateToPlainText`):
   po skasowaniu linii bufor jest o jedną krótszy, więc **następna linia gry
   dostaje ten sam numer** — i bramka ją pomijała. Sekwencja skrzyni:
   „zawiera…" (skasowana) → „Dodatkowo…" (skasowana) → „Oprocz tego…
   pochwa." **pominięta** (ten sam numer co „Dodatkowo") → „We wnetrzu…"
   (nowy numer, skasowana). Stąd 2 pojemniki brakowało i „pochwa." na
   ekranie — a w logu widać tylko końcówkę, bo Mudlet loguje z opóźnieniem
   jednej linii i deduplikuje po numerach (`TBuffer::log`, ten sam
   mechanizm zjada pierwszą połowę opisu słoika po `ob sloik`). Teraz
   bramka porównuje **numer + treść** (`line`). Test w `unit.lua`.
2. **Piąta fraza gry.** Gra składa wstęp z części: przysłówek (Dodatkowo /
   Oprocz tego / Ponadto / We wnetrzu) × miejsce (w srodku / wewnatrz / nic;
   blat: polozone / na wierzchu / na niej / na nim) × czasownik (widzisz /
   zauwazasz / spostrzegasz / dostrzegasz, bywa „spostrzegasz tez").
   Moduł znał trzy zestawienia. Słownik potwierdzony triggerem „Skrzynie"
   paczki `warlock_scripts` (`warlock_scripts.xml`, koloruje wstęp na
   niebiesko — nieszkodliwy, linia i tak kasowana). Teraz jeden wzorzec
   po czasowniku przed `<kategoria>:` i rozbiór `P.rozbierzKontynuacje`
   (wstęp 1–4 słowa, czasownik z listy, „tez", kategoria, dwukropek);
   linia jest konsumowana **tylko, gdy czeka rysunek** (400 ms po
   „zawiera"), więc szeroki wzorzec nic nie ryzykuje.
3. **Brakujące rzeczowniki i blat.** `regal`, `sloj`, `skrzyneczka`,
   `pochwa` dopisane do `P.POJEMNIKI`; osobny wzorzec po samym
   `zawiera(ja) nastepujace <kategoria>:` łapie **dowolny** pojemnik
   posiadłości/gildii (ksiąg „zawiera osiem stron" i tablicy ogłoszeń nie
   — brak „nastepujace"). Huba w gildii to **blat**: „Na wielkiej hubie leza
   nastepujace jedzenie: …" → `plecak-lezy`, rysunek bez pokrywy (sama
   krawędź), na klapie „na wielkiej hubie" (miejscownik z gry — odmiany
   na mianownik nie robimy).

Testy: sekcja 6b w `plecak.lua` (pełna sekwencja 5 linii z 20.09 → 26 rzeczy;
huba z 4 kontynuacjami → 53 rzeczy, blat przy 92; 10 fraz + 5 nie-fraz),
`unit.lua` (bramka: ten sam numer, inna treść). `sprawdz_wzorce.py` na logach
14/18/19/20.09: każdy trigger łapie próbkę; kontynuacje 3–4 trafień na log.

**Do sprawdzenia w grze po `reload`:** `ob druga skrzynie` → jeden rysunek
z ~28 rzeczami (POJEMNIKI: plecak, pochwa), **nic** pod rysunkiem; `ob regal`,
`ob kufer`, `ob sejf`, `ob stojak`, `ob skrzynie` (tajemnicza — pusta) →
rysunek; w gildii `ob hube` → blat. Gdyby „pochwa."-podobna resztka nadal
się pojawiała — `wl plecak surowe` i log.

### Pierwotny plan (dla porządku)

Skrypt ma 1110 linii, śledzi czas i fazy księżyca, ma alias `/kal`
z podkomendami (`moon`, `date set`, `time set`, `set`, `scale`, `debug`).

**Ustalone:** rozgrywka trwa długo, pełnia wypada co kilka realnych dni,
a gra ma **dużo** różnych opisów księżyca. Bez kompletu opisów nie da się
poprawnie odwzorować cyklu — więc to jest zadanie na zbieranie logów
rozłożone w czasie.

### Czego potrzebuję

1. **Opisy księżyca — każdy, jaki zobaczysz.** Surowa linia z gry, najlepiej
   razem z datą/godziną w grze z tego samego momentu. Zbieraj do jednego pliku
   tekstowego, wklejaj partiami — nie musisz mieć wszystkich naraz.
2. **Co Kalendarz pokazuje teraz, a co powinien.** Wystarczy: wpisujesz `/kal`,
   wklejasz mi wynik, i piszesz czym się to różni od prawdy.
3. **Jak gra podaje datę i czas** — dokładny format linii.

Do czasu zebrania opisów Kalendarz stoi. Jeśli chcesz w międzyczasie ruszyć
z czymś innym, naturalnym kandydatem jest krok 2 — jest niezależny.

---

# KROK 2 — fundament wiedzy + loot i zbrojownia

## 2a. Fundament — ✔ zrobione 11.09.2026

Trzy warstwy, budowane raz i używane przez kroki 2–4. Wszystkie w
`modules/wspolne/`, wpisane w `modules/enabled.lua`, w grze nie widać po nich
nic poza trzema komendami diagnostycznymi.

| plik | daje | do czego |
|---|---|---|
| `wspolne/narzedzia.lua` | `wl.txt` — `trim`, `stripAnsi`, `stripTags`, `nbsp`, `squeeze`, `clean`, `ascii`, `male`, `norm`, `pusta`, `split` | jedna wersja zamiast dziewięciu, odporna na `nil`, z poprawnym traktowaniem wielkich polskich liter |
| `wspolne/baza.lua` | `wl.baza.otworz{...}` → `:dodaj`, `:zapisz`, `:znajdz`, `:jeden`, `:wszystko`, `:ile`, `:usun` | trwały zapis nad `db:` Mudleta (pliki `Database_*.db` w profilu) |
| `wspolne/bloki.lua` | `wl.blok.zbieracz{...}` i `wl.blok.nasluchuj{...}` | „zbieraj od linii X do linii Y, potem przetwórz" — z bezpiecznikiem na blok, który się nie domknie |

Dwie rzeczy warte zapamiętania:

- **`wl.baza` ma dwa silniki.** W Mudlecie chodzi na sqlite. Poza grą
  (`tools/tests/`) automatycznie przechodzi na magazyn w pamięci — dzięki temu
  moduły zbudowane na tej warstwie dają się testować bez Mudleta. Jedno API.
- **`wl.blok` dzieli się na maszynę stanów i podłączenie do Mudleta.** Cała
  logika decyzyjna siedzi w maszynie, którą karmi się linia po linii — i to ją
  sprawdzają testy. `nasluchuj` tylko rejestruje trigger i dokłada jej linie.

Komendy w grze: `wl baza` (co otwarte), `wl baza test` (pełny obieg zapis /
odczyt / nadpisanie / usunięcie na tabeli roboczej), `wl bloki` (co nasłuchuje).

**Co zweryfikowane:** `lua5.1 tools/tests/wspolne.lua` — 107 asercji, zielone;
`unit.lua` i `smoke.lua` bez regresji (przeładowanie x3, zero duplikatów);
`luac5.1 -p` na wszystkich plikach. Podłączenie bloków do Mudleta chodzi przez
mini-symulator w testach — sprawdza cykl życia triggera zbierającego (żeby nic
nie wisiało po bloku, także gdy obsługa rzuci błędem) i to, że linia startowa
trafia do bufora raz, mimo że trigger zbierający dostaje ją ponownie.

**Czego NIE zweryfikowałem:** czy trigger zbierający łapie w Warlocku także
linie puste — od tego zależy domyślny wzorzec końca bloku. Wyjdzie na pierwszym
prawdziwym bloku na `ocen`.

### Poprawka po pierwszym uruchomieniu w grze (11.09.2026)

`wl baza test` na żywym sqlite od razu pokazał trzy błędy — i o to w nim
chodziło. Przyczyna była jedna, w `DB.lua` Mudleta 4.19.1:

```lua
function db:fetch(sheet, query, ...)
  ...
  if query then sql = sql .. " WHERE " .. db:AND(unpack(query)) end
```

**Pusta tablica w Lua jest prawdziwa.** Przekazanie pustej listy warunków
(czyli „bez kryteriów") dawało `SELECT * FROM t WHERE ()` — błąd składni SQL.
A `db:fetch_sql` na błędzie zwraca po prostu `nil`, bez wyjątku, więc zepsute
zapytanie wyglądało jak „zero wyników". Stąd: odczyt po kluczu działał,
a wszystko bez kryteriów (`ile`, `wszystko`, `usun({})`) cicho zwracało pustkę.

Poprawka: brak kryteriów = **brak drugiego argumentu**, nie pusta tablica.
Przy okazji `usun({})` idzie teraz przez `db:delete(arkusz, true)`, czyli
jedno `DELETE` zamiast kasowania wiersz po wierszu.

**Dwie rzeczy z tego wyniknęły, ważniejsze niż sama poprawka:**

1. **Test kłamał.** Kroki „czyszczenie tabeli" i „sprzątanie" sprawdzały tylko
   `ile() == 0` — a skoro `ile()` zawsze zwracało zero, meldowały „ok",
   nie skasowawszy niczego. Teraz każdy stan potwierdzają **dwie niezależne
   ścieżki**: licznik i odczyt po kluczu. Krok, który przechodzi dlatego,
   że coś nie działa, jest gorszy niż brak kroku.
2. **Testy sprawdzały naszą warstwę zamiast kontraktu Mudleta.** Silnik
   pamięciowy przechodził wszystko, bo sam definiował, co znaczy „bez
   kryteriów". Doszła więc `tools/tests/zaslepka_db.lua` — odwzorowanie
   *kontraktu* `db:` przepisane z `DB.lua` 4.19.1, razem z jego pułapkami
   (`if query then`, `db:AND()` → `"()"`, ciche `nil` z `fetch_sql`, wymóg
   `_row_id` w `update`/`delete`). Cały `samosprawdzenie` chodzi teraz
   **dwa razy**: na pamięci i na tej zaślepce. Sprawdzone, że po cofnięciu
   poprawki zaślepka wywala 8 asercji — czyli naprawdę łapie ten błąd.

## 2b + 2c. Zbrojownia i logger lootu — ✔ działa w grze (11.09.2026)

Zbudowane i potwierdzone na żywym połączeniu:

- **katalog przedmiotów** — zapisuje się sam przy każdym `ocen`; statystyki
  broni, ochrona zbroi, wartość, stan, efekty magiczne, lokalizacja z GMCP
- **`zb`** — przeglądanie, szukanie po słowie, po kategorii (`bronie`, `zbroje`,
  `bizuteria`), `zb ? <słowo>` (szczegóły), `zb z <mob>` (co z kogo wypada)
- **logger lootu** — rozpoznaje **wszystkie cztery** drogi, którymi użytkownik
  wchodzi w posiadanie rzeczy: `cialo` (wyciągnięte ręcznie), `rozklad`
  (ciało rozpadło się samo — **pełny spis**, co mób nosił), `rytual`
  (po rytuale pogrzebowym, atrybucja z pokoju i czasu, oznaczona `(?)`),
  `ziemia` (podniesione, źródła nie da się ustalić)
- **podpowiedź przy zabiciu** — po `Zabiles <mob>` zestaw mówi, co warto
  wyciągnąć z ciała, zanim się rozloży. Milczy, gdy nie ma o czym mówić.

## 2d. Co pokazał log z 11.09.2026 (wieczór) — ✔ przerobiony 12.09.2026

Pierwszy log z prawdziwej, długiej rozgrywki: 16 123 linie fizyczne
(10 442 logiczne), ok. 2 godziny, **73 zabicia** (58 Twoich, 15 Gorzoma),
15 ocenionych przedmiotów, 480 zmian lokacji.

### Rzecz najważniejsza: log z Mudleta jest połamany na 100 znakach

To robi **Mudlet przy wyświetlaniu**, nie serwer — trigger dostaje linię
**całą**. Dowód: `tools/tests/logi/ocen_surowe_z_gry.txt` (zrzut zmiennej
`line` prosto z triggera) ma linie po 506 znaków. Szczegóły i procedura są
w `CLAUDE.md` („DRUGA PUŁAPKA"); narzędzie: `tools/rozwin_log.py`.

Bez tego ustalenia każdy wzorzec pisany z tego logu byłby urwany w połowie.

### Co zadziałało

- **Rozbiór `ocen` — 15 bloków na 15.** Ani razu blok nie zamknął się za
  wcześnie, również ten lecący w środku gęstej walki.
- **Liczby zgadzają się z ekranem 4/4** (włócznia 8, szabla 17, korbacz 2,
  młot 12) — mimo że my czytamy prozę serwera, a tabelkę rysuje paczka.
- **Łup z rozkładu ciała — 11 komunikatów na 11**, każdy 226–346 znaków.
- **Krok 0 potwierdzony na żywym materiale:** na żadnym z 73 zabić sekwencja
  komend nie poszła dwa razy.

### Co było zepsute — ✔ poprawione 12.09.2026

| # | Co | Objaw w logu | Stan |
|---|---|---|---|
| 1 | Gałąź **rytuału pogrzebowego** była martwa — trigger łapał tylko linie od `Cialo `/`Bierzesz `, a rytuał zaczyna się od `Z namaszczeniem` | 12 rytuałów, 0 reakcji; 5 przedmiotów w bazie bez źródła — w tym **obie rzeczy przekraczające progi** | ✔ osobny trigger `/nowe/lup-rytual` |
| 2 | Podpowiedź po zabiciu nie widziała **zabić najemnika** | 15 z 73 zabić (20%) przechodziło obok | ✔ drugi wzorzec |
| 3 | Licznik „nosi też N rzeczy, których nie oceniałem" stał **za** `return` — nie miał prawa się pokazać | 3 zabicia, przy których miał co powiedzieć | ✔ warunek przeniesiony, próg `progi.nieocenione` |
| 4 | Chwyt broni łapany tylko **po męsku** (`przystosowany`) | 3 bronie na 4 są żeńskie — pole `reka` zostawało puste po cichu | ✔ `przystosowan[ay]` |
| 5 | Echo `(zb) nowy` nie pokazywało **ochrony** zbroi | 10 z 14 linii kończyło się gołym „zbroja" | ✔ `ochrona N/14` |
| 6 | `czyMonety` uznawało za walutę wszystko ze słowem „monet" | „stara mithrylowa moneta" (przedmiot ze skrzyni) wypadała z katalogu | ✔ tylko cztery nominały |
| 7 | Wzór do kopiowania (`modules/przyklad.lua`, szkielet w `CLAUDE.md`) uczył wzorca **bez tolerancji na prompt** | prompt `> ` doklejony do 359 linii | ✔ `^[> ]*` |

**Dlaczego testy tego nie złapały:** wszystkie wołały funkcje wprost,
z pominięciem wzorca triggera. Stąd nowy `tools/tests/wzorce.lua` — bierze
**zarejestrowane** wzorce i sprawdza je na prawdziwych liniach z logu.
Sprawdzone, że po cofnięciu poprawek 1 i 2 pada dokładnie na nich.

### Kalibracja progów — ✔ sprawdzona, bez zmian

Każdy z trzech progów leży w **pustej przerwie** między śmieciem a rzeczą wartą
uwagi, więc nie ma czego ruszać:

- **suma 15** — sumy broni w sesji: 2, 8, 12, **17**. Próg stoi w luce 13–17.
- **ochrona 9** — odczyty: sześć razy 1, po razie 4 i 5, trzy razy 8.
  Zejście do 8 wpuściłoby koszulę i tunikę, **które nosi każdy hobgoblin** —
  czyli podpowiedź przy każdym zabiciu. To definicja spamu.
- **wartość 100 000** — najdroższy śmieć 51 000, jedyna rzecz warta wzmianki
  420 000. (Uwaga: ta liczba jest w jednostce z błędnym przelicznikiem srebra —
  patrz `MIGRACJA-UWAGI.md` B10. Poprawka musi ruszyć obie naraz.)

**Cisza przy 58 zabiciach była więc poprawna** — ale i tak byśmy nie odezwali
się przy czymś wartościowym, z powodu punktów 1 i 2 wyżej oraz klucza bazy
(patrz niżej).

## 2e. Alarmy — ✔ zrobione 12.09.2026

`modules/alarmy.lua`. Czternaście wpisów, trzy poziomy (czerwony / pomarańczowy
/ zielony). Moduł **niczego nie wysyła do gry** — czyta linię i zmienia jej
kolor, więc każdy wpis jest obserwatorem i może dzielić linię ze starym
zestawem. W grze: `wl alarmy` (lista + licznik), `wl alarmy <nazwa>` (wyłącz).

Dobór był robiony na liczbach, nie na przeczuciu: przy każdym wpisie stoi
zmierzona liczba zapaleń w sesji z 11.09, bo **wzorzec zapalający się przy
każdym ciosie jest tak samo bezużyteczny jak taki, który nie zapala się nigdy**.
Świadomie odrzucone: bloki pawężą najemnika (1028 linii), „Za toba przybywa
Gorzom" (478), buchalteria modlitw (1158 — już kolorowana), górne szczeble ran
(35 — łapią je dwa aktywne triggery paczki).

| poziom | wpisy | zapaleń w sesji |
|---|---|---|
| 🔴 krytyczne | `pekniecie`, `piesci`, `agro`, `nowy-wrog`, `modlitwa-stracona` | 1, 1, 66, 18, 25 |
| 🟠 ważne | `komenda-w-prozne`, `posilki`, `zlamane`, `sprzet-hamuje` | 35, 72, 9, 8 |
| 🟢 okazja | `rytual-gotowy`, `modlitwa-gotowa`, `cenny-lup`, `skrzynia`, `monokl` | 12, 39, 23, 10, 1 |

**Nowa warstwa weryfikacji.** Wzorce alarmów używają konstrukcji PCRE
(lookaheady, `{n,m}`, leniwe kwantyfikatory, `\b`), których zaślepka w testach
celowo nie udaje. Zamiast rozmydlać zaślepkę doszła druga droga:

```
lua5.1 tools/tests/dump_wzorce.lua | python tools/sprawdz_wzorce.py <log.txt>
```

Zrzuca **zarejestrowane** wzorce i przepuszcza je przez `re` Pythona. Sprawdza,
czy każdy trigger łapie własną próbkę, i liczy trafienia na całej sesji.
Wynik: 21 wzorców, wszystkie łapią swoje próbki. `wzorce.lua` po stronie Lua
wypisuje co do jednego te 11, których nie umiał ocenić — żeby luka nie była cicha.

### Co dalej — do Twojej decyzji

Kolejność od największego zysku. Nic z tego nie zaczynam bez Twojego „tak".

1. **„Zauwazasz przy nim A, B i C."** — 9 wystąpień, **pełny i aktualny spis
   zawartości ciała**, podany od razu po zabiciu, a nie po ~8 minutach.
   Stoi zawsze bezpośrednio po `Jest to cialo X.` Sprawdzone: biernik daje
   ten sam rdzeń co dopełniacz i mianownik (7/7), więc warstwa odmiany jest
   już gotowa. **Najtańszy duży zysk.** Nic nie wysyła do gry.
2. **Klucz gatunkowy w bazie łupu.** Warlock indywidualizuje moby
   przymiotnikami: 58 zabić to **43 różne nazwy, ale tylko 5 gatunków**.
   Szukamy po pełnej nazwie, więc baza rozpoznała moba **5 razy na 58**;
   po ostatnim słowie rozpoznałaby **51 na 58**. Wyposażenie jest ewidentnie
   gatunkowe — wszystkie 5 rozkładów karłów dało identyczną listę.
   Trafienie gatunkowe nie może przebijać dokładnego (splugawione warianty
   i bossowie noszą co innego).
3. **Brama rytuału pogrzebowego** — 61 z 73 komend poszło w próżnię (84%).
   Wysyła komendę, więc **wymaga wcześniejszego odjęcia `/zsk`** ze starego
   triggera `kosztownosci`, inaczej pogrzeb poleci dwa razy.
   Patrz `MIGRACJA-UWAGI.md` B14.
4. **Flaga „to mówi najemnik, nie Ty"** — serwer relacjonuje działania Gorzoma
   **w drugiej osobie**, słowo w słowo jak Twoje. Bez tego `narozkaz inwentarz`
   zapisze jego pawęż jako Twoje wyposażenie. 101 wystąpień `Rozkazujesz …`,
   odpowiedź zawsze w następnej linii.
5. **Alarm „najemnik stracił broń"** — szabla Gorzoma pękła w linii 7125,
   `narozkaz dobadz miecza` poszło dopiero w 7150. Dwadzieścia pięć linii
   walki z bossem gołymi pięściami.
6. **Darmowa pogoda dla Kalendarza** — 27 komunikatów o niebie plus jeden
   zachód słońca, za zero komend. Dziś Kalendarz dowiaduje się czegoś o niebie
   tylko po ręcznym `/kal sync`, który padł w całej sesji **raz**.

## 2h. Zbrojownia II — ✔ zrobione 14–15.09.2026

Trzy logi z 14.09 (25 469 linii logicznych) przeszły przez analizę ultracode
(35 agentów, 26 wniosków potwierdzonych przez sceptyków, 2 obalone), a potem
budowę. Sesja 14.09 urwała się na limicie tokenów w chwili, gdy dochodził
ostatni moduł — dokończone 15.09 z transkryptu.

**Co doszło** (wszystko czyta, nic nie wysyła do gry):

- **Klucz gatunkowy** (`modules/wiedza/zbrojownia.lua`, pole `gatunek`
  w znaleziskach, `wl.lup.gatunek`). 98 nazw mobów → 9 gatunków. Wyszukiwanie
  idzie dokładne → szukane → gatunkowe, z trzema bezpiecznikami (tylko
  `skad` z listy `GATUNKOWE`, tylko `pewne = 1`, licznik „nie oceniałem" tylko
  z trafień dokładnych). Zmierzone na prawdziwej bazie: **rozpoznanie moba po
  zabiciu 58 % → 96 %**, licznik „nie oceniałem" bez zmian. 521 starych wierszy
  uzupełnia się samo przy pierwszym `reload`.
  Pułapki, które trzeba było ominąć: `lup.rdzen` skraca do 3 znaków, więc
  `hobgoblin`/`hobgobor` zlewały się (90 ze 162 zabić); `gobor` skrócone do
  `gob` łapało `goblina`; przy zapytaniu wielowyrazowym pojedyncze słowo było
  prefiksem całej frazy.
- **Trzy usterki łupu** (`lup.lua`): urna wklejała nazwę pojemnika do nazwy
  przedmiotu; skrzynia (rodzaj żeński) spadała do gałęzi „ziemia" i mogła
  zostać przypisana pochowanemu mobowi; „pozostawiajac po sobie **tylko**
  smetne resztki" (mob nic nie nosił, 9 zdarzeń) nie było rozpoznawane.
- **`ocen [mob]` przestaje lecieć do kosza** (`ocen.lua`, `zbrojownia_ui.lua`):
  broń i pancerz żywego przeciwnika trafiają do znalezisk jako `skad = "oglad"`.
  Do tego `oburacz` jako trzecia wartość pola `reka` (7 z 9 bloków moba
  z bronią) i pole slotów biżuterii urwane na kropce zdania (było: 400–2000
  znaków ze śmieciem).
- **`modules/najemnik.lua`** — bramka „to nie ja, to Gorzom". Serwer opisuje
  najemnika **w drugiej osobie**, słowo w słowo jak Ciebie; jedyny marker to
  poprzedzająca linia `Rozkazujesz <imie>: <rozkaz>.` Moduł otwiera okno na tej
  linii i zamyka na pustej (67/67 odpowiedzi w logu, zero pustych w środku).
  Wystawia `wl.najemnik.teraz()` i `wl.najemnik.imie`. W grze: `wl najemnik`.
- **`modules/walka.lua`** — czym bije który mob. Czyta jedno zdanie
  („`<Mob> wyprowadza ciecie <bronia>`" — 2865 linii, 103 moby na logach
  z 14.09; 255 mobów, 75 broni na wszystkich 13 logach) i odkłada parę
  (mob, broń) do znalezisk jako `skad = "walka"`. Zapis tylko przy pierwszym
  spotkaniu pary (1864 linie → 167 zapisów). Odsiewa najemnika (po imieniu
  **i** przez bramkę), Ciebie (druga osoba) i części ciała (łapa, paszcza,
  pięść). Trzynaście ozdobników stylu („krecac mlynka drzewcem", „z szybkiego
  wypadu") odcinane ze spisu; nieznany imiesłów na „-ac" odcina siatka
  i zgłasza raz przez `wl.warn`. W grze: `wl walka`.
  Mianownik podmiotu vs biernik reszty zestawu: `wl.lup.gatunek` dostał
  reguły ruchomego „e" (`-rzel/-rzec`, `-iec`, `-ec`), zmierzone na parach
  `karzel/karla` (31 zabić) i `ozywieniec/ozywienca` (11).
- **Alarm `piesci`** naprawiony wąsko (Ty i najemnik): 0 → 2 trafienia na
  70 190 liniach, zero fałszywych. Trzeci człon z pierwszej wersji (cios
  najemnika okiem moba) **usunięty** po kontroli: forma niezaobserwowana,
  a łapałaby obcych graczy (Mastah, Eoman).

**Testy:** `tools/tests/najemnik.lua` (95 asercji), `tools/tests/walka.lua`
(124), rozszerzone `lup` (113), `ocen` (182), `zbrojownia` (116). Wzorce
z `?`/`{n,m}` sprawdza druga droga (`sprawdz_wzorce.py` na surowym logu):
wszystkie łapią swoje próbki.

**Uwaga o `zb z [mob]` i podpowiedzi po zabiciu:** wiersze z walki mają nazwę
broni **w narzędniku** („bije zakrzywionym stalowym mieczem") — tak stoi
w zdaniu. Z katalogiem `ocen` (mianownik) łączy je `lup.rdzen` + `lup.toSamo`,
sprawdzone na wszystkich 75 broniach z logów. Podpowiedź „nie oceniałem"
o **tej samej rzeczy** pada raz na pół godziny (`zb.progi.przypomnienieS`,
`zb.doPrzypomnienia`) — bez tego log 15.09 13:30–15:10 miał 146 zabić i 146
takich linii o jednym toporze hobgoblinów; gaśnie na dobre po jednym `ocen`.

**Czego dalej brak w materiale:** `ob cialo` / `Zauwazasz przy nim` — zero
w logach z 14.09 (punkt 1 z listy poniżej). Zielarstwo i górnictwo — zero.

## 2i. Podręczny klawisz `ctrl+\` — ✔ zrobione 15.09.2026

Zamówienie: „tymczasowy bind, który aktywuje się, gdy dojdę w jakieś miejsce:
na bramie otwiera bramę, przy studni piję ja i najemnik, przy balonie kupuje
bilet i wchodzi". Trzy logi (14–15.09, 32 808 linii) pokazały, skąd brać
kontekst i ile dziś idzie w próżnię.

**Skąd kontekst.** Paczka `warlock_scripts` dostaje z serwera `gmcp.Room.Glance`
z polami `drzwi` (kierunek + zamknięte/otwarte), `usluga` (6 = woda,
5 = tablica, 7 = karczma) i `wyjscia` (także nazwane). Do tego linie gry:
„Brama prowadzaca na X jest zamknieta.", „…balon laduje nieopodal.",
„Pijesz wode z misy.". Gracz gra w trybie krótkim — opisów lokacji w logu
nie ma, więc tekstu poza tymi liniami nie ma z czego czytać.

**Co pokazały logi.**
- Każda brama ma **inny czasownik**: zwykła `otworz brame` (3×), Erebor
  `przyloz dlon do bramy` (4×), Impur-kir `zastukaj w brame` (3×, otwiera się
  po chwili: „Brama zostala otwarta."), twierdza `uderz w brame` (2×). Alias
  `/brama` strzela siedmioma — 5 z nich dostaje „Erm... Slucham?".
- `/t` (balon) też strzela: `wejdz na zeppelin` przy balonie daje „Wejdz gdzie ?".
- Picie: `f` (seria serwerowa gracza) → „Pijesz wode z misy/jeziorka",
  „…wyciagasz ze studni wiadro"; potem osobno `narozkaz napij sie z …`
  (raz z literówką „zjezioka").
- W próżnię: `przejrzyj` 19/22 (brak tablicy), `trenuj` 62/104 (brak trenera),
  `przejdz za gorzoma` 29/89 („Alez Gorzom stoi przed toba") — ten ostatni
  użytkownik kazał zostawić.

**Moduł `podreczny.lua`.** Klawisz wybiera pierwszą pasującą akcję:
wysiadka (`/y` po „krzyczy: Dolecielismy", tylko na pokładzie — wsiadanie
klawiszem albo lokacja „Kosz.") → brama (uczy się czasownika per lokacja po
komunikacie sukcesu; bez wiedzy — seria) → przejście przez otwartą bramę →
balon/zeppelin (właściwa maszyna z linii lądowania) → woda (`f`; po „Pijesz
wode z X" rozkaz `narozkaz napij sie X` i zapamiętanie X per lokacja) →
tablica (`przejrzyj`) → wyjście nazwane.
Pamięć per lokacja w `Database_wlpodreczny.db` (klucz: id lokacji z GMCP).
Podpowiedź `[ctrl+\] …` przy zmianie kontekstu, cicha dla wyjść nazwanych.

**Bezpieczniki.** Jedyne wysyłanie bez klawisza to rozkaz picia dla najemnika:
okno 8 s po naciśnięciu, raz na naciśnięcie, i **nie** z linii należącej do
najemnika (bramka `wl.najemnik.teraz()` — bez niej „Pijesz wode z misy"
o Gorzomie wywołałoby kolejny rozkaz, i tak w kółko). Drzwi z GMCP po sukcesie
oznaczane jako otwarte (inaczej klawisz otwierałby bez końca). Zmiana lokacji
(id z GMCP) gasi bramę/balon/picie; bez GMCP — po czasie.

**Czego nie zweryfikowałem:** samych pól GMCP w grze (struktura odczytana
z kodu paczki, nie z podsłuchu). Pierwsze `wl podreczny` w lokacji z wodą
i przy bramie pokaże, czy `usluga` i `drzwi` przychodzą tak, jak zakłada
moduł. Test: `tools/tests/podreczny.lua` (111 asercji, wszystkie linie gry
z logów); `sprawdz_wzorce.py` na 16 sesjach: 10 wzorców łapie swoje próbki,
liczby trafień zgodne z analizą.

### Co sprawdzić w następnych logach (stan na koniec 15.09, HEAD `c2b1d65`)

1. **Restart Mudleta.** Po `Zabiles X` ma być **dokładnie jedna** linia
   `(zb)`. Trzy kopie to sieroty temp-triggerów po kodzie z 12.09 — Mudlet
   przy usuwaniu triggera tymczasowego robi `mLookupTable.remove(nazwa)`
   i wymazuje wpisy **wszystkich** obiektów o tej nazwie; takiej sieroty nie
   da się ubić z Lua (README, „Mapowanie", punkt 1). Restart poznasz w logu
   po `(wl): zaladowanie #1` bez „sprzatniete po poprzednim".
2. **Pola GMCP** — wypis `wl podreczny` przy wodzie i przy bramie: czy
   `usluga` (6 = woda) i `drzwi` przychodzą. Bez tego woda działa z nazwy
   lokacji („Przy studni") i z nauki po „Pijesz wode z X".
3. **Użycie klawisza** — echo `f`, seria do bramy / pojedynczy czasownik,
   `zz;wmzp;kup bilet;…`, `/y`, `przejrzyj` tuż po linii `[ctrl+\] …`.
   W logu 13:30–15:10 (Moria) nie było żadnej okazji.
4. **Podpowiedź „nie oceniałem"** — ma być rzadka (raz na 30 min na rzecz).
5. Kontrola jakości `najemnik.lua` i `ocen.lua` (agenty z 14.09 padły) —
   przy okazji logów sprawdzić, czy bramka najemnika nie gubi linii.

Materiał, którego nadal brak: `ob cialo` / „Zauwazasz przy nim", zielarstwo,
górnictwo, przylot **zeppelinem** (znamy tylko balon: „Kosz.", „Kapitan
opuszcza worki z piaskiem").

### Czego w logu NIE MA — i co zrobić w grze, żeby powstało

- **Zawody: zero śladu.** Sprawdzone: `zrywasz`, `zielarst`, `susz`, `alchemi`,
  `kociolek`, `mikstur`, `receptur`, `gornic`, `kopiesz`, `kilof`, `ruda`,
  `wytop`, `sztab` — wszystko zero. („Stara Kopalnia" to tylko nazwa lokacji.)
  → Wyjdź na łąkę i przez kwadrans rób samo zielarstwo: kilkanaście
  `zbieraj ziola` aż do wyczerpania (chcę też komunikat „nie ma tu czego
  zbierać"), potem `ocen ziolo` na **trzech–czterech różnych** ziołach,
  na koniec `wl ocen surowe`. Osobno to samo w kopalni.
- **Boss był, ale łańcuch się urwał** — ciało spalił automatyczny `/zsk`,
  a szabla spadła osobnym komunikatem `Dumny wladczy hobgoblin opuszcza swoja
  szable.`, którego nie łapiemy.
  → Przed następnym bossem **nie odpalaj sekwencji z `/zsk`**, zabij go,
  **nie chowaj ciała**, zrób `ob cialo` i poczekaj na rozkład.
- **`ob <mób>` na żywym przeciwniku: zero.** Są tylko opisy ciał i 3 oceny
  najemnika. → `ob <mob>` i `ocen <mob>` na 3–4 różnych gatunkach.
- **Księżyc: jedna faza.** „W tej chwili ksiezyc jest gdzies schowany za
  horyzontem, wiec jest niewidoczny." — dwa razy, identycznie.
  → `ob niebo` o różnych porach nocy, przez kilka sesji, plus `czas` i `data`
  z tych samych momentów. Osobno: `czas` **wewnątrz budynku** o poranku,
  w południe i w nocy — gra ma tam drugą, zgrubną formę odpowiedzi
  („na zewnatrz jest teraz wieczor"), której Kalendarz nie zna.
- **Łup najemnika: zero.** Sprawdzone 18 konstrukcji, plus każde słowo stojące
  po „Gorzom/Gorzoma/Gorzomowi" (53 unikalne) — ani jednego czasownika brania.
  → Pozwól Gorzomowi zabić moba samemu, potem po kolei:
  `narozkaz wez wszystko z ciala` → `narozkaz inwentarz` → `narozkaz daj <rzecz> indrze`.
- **Twoja kondycja bojowa: zero materiału.** Przez dwie godziny nie zszedłeś
  poniżej „lekko ranny" i nie zmęczyłeś się ani razu. → Log z sesji, w której
  naprawdę obrywasz, z `stan` i `kondycja` kilka razy przy różnym poziomie ran.

Wklejaj **surowo**. Dwie pułapki naraz, obie opisane w `CLAUDE.md`: log
z ekranu jest już przerobiony przez Twoje skrypty **i** połamany na 100 znakach.

---

# KROK 5 — boty (zielarz, łazik, górnik)

Łazik zielarski zrobiony 20.09.2026 (sekcja 2r). Górnik i „łazik po
expowiskach, który sam bije potwory" czekają na opis — do expowisk fundament
już jest: `gmcp.Objects.Nums/Data` (lista mobów w lokacji, `hostile`,
`hp`, `attack_num` — z kodu paczki, `walka/walka.lua`), `wl.walka`,
`wl.bossowie`, kronika ran zbrojmistrza i mapa łazika.

## 2r. Łazik zielarski (20.09.2026)

**Zgłoszone:** „popracuj nad moim łazikiem: wyeliminuj błędy i upgradeuj:
lasy z więcej niż 1–2 wyjściami, pamięć wyjść, ignorowanie skąd przyszedł,
powrót ze ślepej uliczki, na każdej lokacji: znalazł → szuka dalej do 3;
nic → jeszcze raz; nic drugi raz → idzie".

**Audyt starego** (`Lazik zielarz 2B`, dwie sesje 12 i 15.09; szczegóły
MIGRACJA-UWAGI B19): w grze działała **wyłączona** kopia v2.9 (obie piszą do
jednej globalnej tabeli), `otworz woreczek` bez woreczka (84 błędy), stop na
skrzyżowaniach i w ślepych uliczkach, alias `^(n|s|e|w|…)$` na każdy ruch
gracza, wyjścia z tekstu (w terenie gra ich nie pisze — 428/11 808 ruchów),
zero pamięci, zero stopu na walkę.

**Zrobione:** `modules/lazik.lua` (~1700 linii) + `tools/tests/lazik.lua`
(345 asercji: pełny przebieg po 7 lokacjach z pętlą i ślepymi uliczkami,
odmowy ruchu, watchdog, „zajęty", stop na walkę/ruch ręczny/HP, pauza na
zmęczenie i zgubionego najemnika, teren/usługa/obszar/nazwane/drzwi, progi,
zasięg, odstęp, pomin, wroc, trwałość mapy, paprotka z kalendarza, wzorce na
liniach z logów) + zaczep w `Z.znaleziono` + wpis w `enabled.lua`.
Fakty z logów, na których stoi projekt: szukanie to czynność czasowa
(w trakcie ruch/ocen/słoik → „W tej chwili wykonujesz inna czynnosc",
reszta paczki ginie); `ocen` i słoik nie blokują; 0/987 szukań bez wyniku;
`Room.Info` przychodzi przed tekstem i tylko przy udanym ruchu; po 3
znaleziskach nigdy 4.; po 2 pudłach 3. szukanie 0/23. Wzorce sprawdzone na
41 logach (27 wzorców, każdy łapie prawdziwą linię; dwa najdłuższe — Python
`re` na sklejonym zdaniu).

**Decyzje projektowe:** cofanie **nie po stosie**, lecz BFS do najbliższej
lokacji z niezbadanym wyjściem (w lesie z pętlami stos wracał przez B→E→G→C→B→A,
BFS oszczędza kroki; spełnia to samo „wróci i wybierze inne wyjścia"); na
rozstajach **prosto**; `obszar` domyślnie wył (trakt i las to osobne obszary
GMCP: „Trakt_Krolewski, hobgobliny" vs „Lokacje, Las"); `teren` domyślnie wł
(rodzaj z GMCP + czarna lista nazw jako zapas); F9 = stop.

**Przegląd adwersaryjny (5 recenzentów, 46 znalezisk, 16 zweryfikowanych —
reszta weryfikacji padła na limicie sesji):** naprawione: lokacja pominięta
przez `odstep` nie trafiała do odwiedzonych (pętla A↔B), ping-pong między
lokacjami z zamkniętymi drzwiami (drzwi w mapie), watchdog ruchu blokował
kierunek **na stałe** przy lagu (teraz: chwilowe + spóźniony `Room.Info` po
`idprev`), odmowy chwilowe (brama, mob) vs trwałe, `usluga 6` (woda) = miasto
(136 lokacji w terenie!), `poza` utrwalane w bazie, `pomin`/`wroc` w drodze
wysyłały drugą komendę (teraz: zadanie po przybyciu), stop z ruchem w locie
gubił krawędź i przebieg, „zajęty" przy szukaniu liczył do stopu (teraz
rosnący odstęp), drugie `szukaj` po spóźnionym „Rozgladasz", krawędź
powrotna dopiero po Glance (teraz od razu; spóźniony Glance uzupełnia mapę),
`rodzaj 14` = wioska odrzucał „Lesne zrodelko", najemnik: nie czekać w sklepie,
„Za toba przybywa" zdejmuje pauzę, atak na najemnika → stop,
„Nie mozesz wyjsc siedzac" → stop, minimum ciszy po znalezisku naprawdę
obowiązuje. Odrzucone (sceptyk): „zagubiles" w trakcie szukania (72/72
w bloku ruchu). Nie zrobione (świadomie): wyjścia jednokierunkowe bez drogi
powrotnej (`wroc` mówi „nie znam drogi"), odmowa ruchu ze zmęczenia (wzorzec
paczki zepsuty, 0 w logach), pełny słoik = tylko ostrzeżenie.

**POTWIERDZONE W GRZE 21.09.2026** (log `2026-09-21#08-52-36`, ~10 900
linii, użytkownik: „lazik dziala dobrze"): pełne cykle na trakcie, w lesie,
na bagnach i w górach (`szukaj jemioly` z regułą jemioła → 2), reguła 3/2,
cofanie „nic tu wiecej - wracam 1 krok do: …", stop na „Wielka oslizgla
osmiornica atakuje cie!", stop na ruch ręczny, wznowienie `lazik start s`,
sekwencja po znalezisku bez ani jednej odmowy „zajęty" od łazika. Jedyny
brak zgłoszony: **nowy słoik po pełnym** — zrobione tego samego dnia
w `sloiki.lua` (`sloiki nowy`, patrz 2s). Nadal do sprawdzenia: (1) `wl lazik`
— czy `rodzaj` przychodzi (w logu nie widać, ale łazik nie wszedł do
wioski); (3) Glance przy każdym ruchu; (4) skala HP/zmęczenia; (5) `szukaj
ziol` w mieście; (6) `lazik wroc`.

## 2s. Nowy słoik po pełnym (21.09.2026)

**Zgłoszone:** „jedyne czego mi brakuje to aby sam wyciagal nowy sloik jak
obecny bedzie w 100% zapelniony". W logu 21.09 ręczna zmiana: `wez sloik
z plecaka` → „Bierzesz zamkniety szklany niebieskawy sloik z otwartego
skorzanego mocnego plecaka." → `/slo` → „Wkladasz maly fioletowy owoc
i malego zoltego grzyba do otwartego … sloika." (nowy słoik jest **1.**);
dwa razy z trzech pierwsza próba trafiła w szukanie („W tej chwili wykonujesz
inna czynnosc"). Licznik słoików po zmianie **nie przesunął się** → „1. sloik
PELNY (143 ziol, ~1396 g) - pojemnosc zapamietana: 1396 g", potem 2101 g
(w bazie `limit = 2101`).

**Zrobione (`modules/sloiki.lua`):** `S.wezNowy` po „zbyt ciezki" (poza
przesypem): 0,3 s → `wez sloik z plecaka`; „Bierzesz … sloik z …" →
`S.przesunWGore(ile, pelnyId)` (liczniki: dawny n → n+ile, nowe puste
niepewne; reguły numerowane: na pełny → 1., inne +ile; `biezacy`) → `otworz
sloik; wloz ziola do sloika; zamknij sloik`; brak zapasu: `Wez co?` / `Nie ma
tu niczego takiego.` / 5 s ciszy → komunikat + `wl.lazik.brakSloika` (stop);
„zajęty" → ponowienie po 6 s ×3; `sloiki nowy wl|wyl`; `S.LIMIT_G_MAX` 1000 g
(nauka i odrzucenie z bazy przy ładowaniu). Łazik: po „zbyt ciezki" czeka na
`S.wymiana` (do 20 s), `L.brakSloika` → stop. Testy: sloiki 193, lazik 358.
**Sprawdzone w grze 21.09 (log 10:05):** 4 wymiany („nowy sloik jest 1."),
brak zapasu = „Wez co?". Reguły dryfowały przy chowaniu (naprawione, 2t).

**Pojemnik do wyboru (21.09.2026, użytkownik: „3 wybory: sloik, woreczek,
plecak — bug gry: zioła chowane do plecaka nie wysuszają się i nie znikają"):**
`sloiki pojemnik sloik|woreczek|plecak` = `lazik pojemnik …`. Plecak: samo
`wloz X do plecaka` (plecak gracza zawsze otwarty — 47× „juz jest otwarty",
575× „Wkladasz … do otwartego skorzanego mocnego plecaka"); woreczek:
otworz/wloz/zamknij przez analogię (gracz woreczka nie ma — **nie
sprawdzone**); reguły, liczniki i wymiana tylko dla słoików; pełny
plecak/woreczek („zbyt ciezki i nie wejdzie do … plecaka" — brzmienie przez
analogię, brak w logach) → łazik staje. Testy: sloiki 212. **NIE sprawdzone
w grze** (plecak: komenda i odpowiedź z logów, więc pewne; brak wiedzy, jak
gra mówi o pełnym plecaku).
**Do zrobienia przy zamkniętym Mudlecie:** wyłączyć oba „Lazik zielarz"
w profilu (`tools/profil_wylacz_przejete.py` — lista już zmieniona).

## Koniec sesji 21.09.2026 (HEAD 4423a01)

Użytkownik: „lazik dziala fajnie". W tej sesji: łazik (nowy moduł, przegląd
adwersaryjny, **potwierdzony w grze**), `ctrl+\` → `/tab` w sklepach,
nowy słoik po pełnym (**potwierdzony w grze**, „Wez co?" = brak zapasu),
kalendarz po pełni 21.09 (model dobry; tolerancja przy północy, przeskok
fazy = pomiar północy, samonaprawa z bazy, leśny zachód), reguły słoików
w dół przy chowaniu, pojemnik do wyboru (słoik / woreczek / plecak).

**Pierwsze kroki następnej sesji:** (1) `git status` / `git log`; (2) log po
`reload` — `kalendarz` (północ gry ma być o 17:30 — samonaprawa z bazy),
`lazik pojemnik plecak` w akcji (`wloz X do plecaka`, co gra mówi przy
pełnym plecaku); (3) reguła `jemiola` w bazie stoi na 6. po dryfie — user
ma ją ustawić na nowo; (4) następna pełnia wg modelu 24.09 01:30–09:30;
(5) przy zamkniętym Mudlecie `python tools/profil_wylacz_przejete.py zapisz`
(oba stare łaziki); (6) w kolejce: łazik po expowiskach (walka) — fundament:
`gmcp.Objects` z paczki, `wl.walka`, `wl.bossowie`, mapa łazika.

## 2t. Pełnia 21.09: „coś poszło nie tak w obliczeniach" (21.09.2026)

**Zgłoszone:** log `2026-09-21#10-05-53` — „nowe logi zielnikowe i księżyc,
coś poszło nie tak w obliczeniach kolejnej pełni".

**Co się stało (z `Database_wlkalendarz.db`, czasy realne):** model 28 dni
przewidział pełnię DOY 140 na 17:30 CEST; o 16:00 użytkownik wpisał
`kalendarz ustaw 07:00` po odpowiedzi „między piątą a siódmą" tuż po
wschodzie (było ~06:00, moduł miał 06:06 — miał rację) → zegar +1 h gry
(+4,5 min realnie), północ modułu 17:25:30; o 17:25 ramka „PEŁNIA TERAZ";
`ob ksiezyc` o 17:27 i 17:29 „przed pełnią" zapisane jako DOY 140 → „ZADEN
model nie pasuje"; o 17:31:13 „w pełni", kwiaty paproci od 17:31:39. Czyli
**przewidywanie było dobre co do 5 min**, zepsuł je ręczny `ustaw`.
Dodatkowo leśny zachód (linia 21588) nie został zapisany — `K.rozbiorSlonca`
wymagał słowa „horyzont", którego leśne zdanie nie ma (4 zachody w logach).

**Zrobione (`modules/kalendarz.lua`):** (1) `K.zgodny`: obserwacja księżyca
< `granicaKsiezycaH` = 2 h gry od północy pasuje też do dnia obok;
(2) `K.poPrzeskokuFazy`: dwa `ob ksiezyc` o różnych fazach ≤ 15 min realnie
= pomiar północy (środek przedziału), gdy model przewiduje tę zmianę na
najbliższej północy — kotwica przesuwana (≤ 30 min), obserwacje z ostatniej
godziny przepisane; (3) przy ładowaniu ostatni przeskok z bazy nowszy niż
`kotwica_zapis` naprawia kotwicę (samonaprawa po `reload`); (4) `rozbiorSlonca`
zna leśny zachód bez „horyzontu"; (5) podpowiedź „w pełni nad horyzontem —
SZUKAJ PAPROTKI" milczy, gdy gra przed chwilą powiedziała „przed pełnią";
(6) `kalendarz ustaw` ostrzega o rozmytym `czas`. Testy: kalendarz 277.
Słoiki: reguły numerowane idą w dół przy chowaniu (`jemiola 6 → …`), 197.
**Do sprawdzenia:** po `reload` `kalendarz` powinien pokazać północ gry
o 17:30 (samonaprawa z bazy), pełnię do 22.09 01:30; następna pełnia DOY 168–171 = **24.09 01:30 – 09:30**
(28 dób gry × 2 h = 56 h po tej; o ile serwer nie stanie — `kalendarz` pokaże).

## 2u. Łazik po expowiskach — walka (25.09.2026)

**Zgłoszone:** „przeanalizuj logi i teraz zróbmy dodatkowy moduł w łaziku, aby
łaził po expowiskach i expił, zabijając NPC. Może powinien mieć 2 opcje:
pierwsza ot tak, gdzie nie używamy Gorzoma jako walczącego w pierwszej linii
i zasłaniającego, a druga gdzie od razu na wejście na lokację wykonujemy
komendę, która każe Gorzomowi mnie zasłonić, tj. ctrl+1. Jak zabijemy
wszystkich wrogów na lokacji to idziemy dalej." Plus decyzja o celach:
„podzielmy to na domeny gry — na Orchii nie biję orków, bo to inne orki, są
dobre; orki biję w Śródziemiu, tj. w Ardzie".

**Co dały logi** (7 sesji, 19 000–35 000 linii logicznych, 1074 zabicia):

1. **Rutyna gracza to dwie komendy na lokację** (`2026-09-17#11-46-46`,
   linie 4425–5029): `gzabij wszystkich` (321×) → `Atakujesz A, B, C.` (470×)
   → `przejdz za gorzoma` (300×, ctrl+1). Po każdym trupie gra **sama** bierze
   następnego celu: `Koncentrujesz sie na walce z X.` (828×). Zabicia:
   `Zabiles X.` 825, `<Imie> zabil X.` 250.
2. **GMCP zna obecnych.** `gmcp.Objects.Nums/Data` z paczki (`walka/walka.lua`)
   daje `desc`, `hp` 0–13, `enemy`, `team`, `avatar`, `player`, `mercenary`,
   `entity_type`, `attack_num`, `team_rank`. Dowód, że działa w tym profilu:
   `/z 1` wysyła `zabij ob_922990` — 80× w logach. Linia tekstowa o obecnych
   jest bezużyteczna: miesza moby z przedmiotami i trupami („Kosc piekielnego
   ogara i dluga ostra halabarda.") i liczy słownie („dwa wytatuowane chude
   hobgobliny").
3. **`przejdz za najemnika` działa bez imienia** (2× w logach, te same
   odpowiedzi co `przejdz za gorzoma`) — żadnej odmiany Gorzom/Grunlu/Brumb.
4. **Łup już jest zautomatyzowany** — aktywny trigger profilu `kosztownosci`
   na `Zabiles`/`<Imie> zabil` wysyła `wez kosztownosci z ciala;wloz monety do
   plecaka;wloz symbole do plecaka;wez kosztownosci;/zsk` — **1084×** w logach.
   Moduł nie może tego dublować; musi tylko poczekać, bo rytuał pogrzebowy
   (179 udanych, 869 razy „zbyt wyczerpany") jest czynnością czasową.
5. **Expowiska to osobne obszary GMCP**, a baza znalezisk już wie, kto w nich
   mieszka: `Gobory` → gobor 214 / hobgobor 89; `Trakt_Krolewski, hobgobliny`
   → hobgoblin 253; `Dol-Guldur, Wieza` → ork 132; `Moria, Kopalnia03` →
   hobgoblin 103; `Gory, Jaskinie_Goblinow` → goblin 103; `Gory_archonie-
   Ranhar_gar, Las_Gnolli` → gnoll 73, ogr 18; `Impur_kir-Dargor_kir,
   Jaskinie_Karlow` → karl 14. **Żaden obszar Orchii nie ma orków** — podział
   na domeny wychodzi z tej bazy sam, bez tabeli światów.
6. **Tempo:** 23–140 s na moba (znaczniki licznika postępów), 5 mobów
   w lokacji = 2–10 minut. Watchdogi muszą być cierpliwe.
7. **Odpowiedzi szeregów, z liczbami:** `Przechodzisz do drugiego szeregu
   druzyny, chowajac sie za Gorzoma.` 221 (OK), `Alez Gorzom stoi przed
   toba...` 70 (już OK), `Przechodzisz do pierwszego szeregu druzyny, bo z tylu
   nie ma miejsca.` 20 (nie wyszło), `Musisz sie skupic po ostatniej zmianie
   szeregow!` 12 (cooldown), `Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed
   kogo?` 8 (**najemnika nie ma**), `Gorzom staje na drodze atakow X.` 467
   (zasłona działa). Mob ucieka: `X uciekl ci.` 134, `X w panice wybiega na Y.`
   87. Nowy mob w trakcie: `X przybywa z polnocy.` 35. `Wpadasz w panike!` 7 —
   za każdym razem gra **wyrzuca** gracza do losowej lokacji (`Uciekles X.`,
   `Udalo ci sie gdzies uciec!`).
8. **Leczenie najemnika to 259 ręcznych `/mlekn`** — bez niego Gorzom
   w trybie zasłony wpada w panikę i ucieka. Dwa niezależne cooldowny:
   skupienie („W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw,
   ochlon" → „Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu",
   1838×) i modlitwa („Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy" →
   „Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie
   ciezkich ran", 1753×).

**Zrobione:**

- **`modules/lazik.lua` — wtyczka trybu** (~40 linii, chirurgicznie; 358
  asercji lazika bez zmian). `L.tryb` = nil to zielarstwo, tabela = tryb
  zewnętrzny: `ust` (nadpisania czytane przez `L.u(klucz)`), `wLokacji()`,
  `walka(linia)`, `juzTu(id, m)`, `wyczerpane()`, `pomin()`, `stop(powod)`.
  Nowe: `L.dalej(powod)` („skończyłem tutaj"), `L.start(kierunek, tryb)`,
  `lazik exp …` w parserze (jak `lazik pojemnik` → słoiki).
- **`modules/expowisko.lua`** (nowy, 155 asercji w `tools/tests/expowisko.lua`):
  maszyna `wLokacji → atak → puls → koniecWalki → poCiszy → L.dalej`.
  Wszystkie decyzje w **jednym** miejscu (`E.puls`, co 3 s + przyspieszany
  zdarzeniami), triggery tylko notują. Timery własne, jeden na nazwę.
  Dwa tryby: `sam` i `zaslona` (druga komenda 1,5 s po ataku — zmiana szeregu
  to czynność czasowa, a w logach gracz robi to w tej kolejności).
- **Biała lista celów na obszar**: wpis gracza > historia obszaru (≥ 3 różne
  okazy) > historia regionu (pierwszy człon obszaru). Nad wszystkim stała
  lista `E.NIGDY` (elf, człowiek, krasnolud, strażnik, kupiec…) i imiona
  najemników. Nowy obszar bez historii = nie atakuje, wypisuje kto stoi
  i podpowiada `lazik exp cele +gatunek`. `Database_wlexp.db`.
- **Bezpieczniki**: zamek na obszar (domyślnie wł), gracz w lokacji → stop,
  boss (`wl.bossowie.znajdz`) → stop, atak kogoś spoza listy → stop
  z podpowiedzią, panika moja i najemnika → stop, progi zdrowia (walki nie
  zaczyna przy ≤ 10/13, stop przy ≤ 5/13), walka > 10 min → stop, cisza 45 s
  przy żywym wrogu → stop, 30 pustych obrotów rundy → stop. Wszystko z ramką.
- **Kółko po odrodzeniu**: po obejściu expowiska wraca do lokacji
  wyczyszczonych ponad `odstep` (8) minut temu.
- **`wl obiekty`** — surowy zrzut `gmcp.Objects` plus mój odsiew. Krok zerowy
  przed pierwszym przebiegiem.
- **`wl.widok.tablica.stopka`**: `>-x-<` → `-=x=-`. Końcowe `<` zlewało się
  z `<reset>` i `cecho` zjadało oba — na ekranie od 16.09 było `>-x-`.

**Czego NIE robi (świadomie):** nie zbiera łupu (trigger gracza), nie rzuca
czarów, nie oskórowuje (`/zsk` i tak rozpuszcza ciało), nie ucieka przy niskim
zdrowiu (alarm i stop), nie wzywa najemnika (30 zł), nie celuje pojedynczo
(`zabij ob_<id>`) — lokacja z mieszanką „wolno/nie wolno" jest pomijana.

**NIE SPRAWDZONE W GRZE.** Dwa założenia wyczytane z kodu paczki, nie ze
zrzutu: (a) czy w `gmcp.Objects` są **tylko żywe istoty**, czy także zwłoki
i rzeczy z podłogi — od tego zależy cały test „lokacja czysta"; (b) co znaczy
`enemy = 1` (wrogi z natury czy właśnie walczy). Oba rozstrzyga `wl obiekty`
wpisane w trzech miejscach: przy mobach, przy trupach i rzeczach, z najemnikiem
obok. Niesprawdzone jest też `narozkaz przejdz do przodu` (w logach jest tylko
`... do tylu`) — modułu nie używa, ale to droga naprawy, gdy najemnik sam
przejdzie do drugiego szeregu (34× w logach).

**Do sprawdzenia w grze (kolejność):**

1. `wl obiekty` × 3 (wyżej) → wklej.
2. `lazik exp` — czy karta pokazuje obszar, cele i kondycję najemnika.
3. `lazik exp cele` w obozie goborów — czy na liście są gobor i hobgobor.
4. Krótki przebieg: `lazik exp odstep 0`, `lazik exp zasieg 3`, F10, przy
   klawiaturze. Potem `wl exp` i log.
5. Czy `hpWalka = 10/13` nie jest zbyt ostrożne (jak szybko regeneruje się
   kondycja) — do zmiany przez `lazik exp progi`.

## 2v. Pierwszy przebieg expowiska w grze: dwa bledy (26.09.2026)

**Zgloszone:** log z jaskini goblinow + "lazik exp start ; cos nie dziala poki
co". Bot nie zaatakowal ani razu; uzytkownik zabil szesciu goblinow recznie
(`gzabij wszystkich` + `przejdz za gorzoma` z reki).

**Co rozstrzygnal `wl obiekty`** (komenda napisana wlasnie na taka okazje):

1. **`gmcp.Objects.Data` to PACZKA ZMIAN, nie stan lokacji.** Zrzut z Wysokiej
   jaskini po walce: `Nums = 495274, 495101` (Gorzom i Indra obecni), a w `Data`
   siedzi sam Gorzom — Indry nie ma, choc jest w lokacji. Kod paczki to
   potwierdza (`walka/walka.lua`, `process_objects`): pelna tabela narasta
   w `scripts.walka.objects`, z ktorej paczka wyrzuca wszystko, czego nie ma
   w `nums`, i doklada delte. Czytalem samo `Data`, czyli losowy podzbior
   obecnych — raz pustke, raz moby, ktore wyszly z lokacji.
   → `E.obiekty()`: obecnosc z `Nums`, dane z `scripts.walka.objects`, a w razie
   braku z `Data`. Regresja w tescie: mob, ktory jest w `Data`, ale wypadl
   z `Nums`, NIE moze byc liczony.
2. **Dziedziczenie bialej listy po regionie nigdy nie dzialalo.**
   `E.okazyZHistorii(region)` pytalo baze o `obszar = "Gory"`, a w bazie sa
   wylacznie pelne sciezki (`Gory, Jaskinie_Goblinow`). Zapytanie o rownosc nie
   znajdowalo nic, wiec w siostrzanym podobszarze lista celow wychodzila pusta,
   choc baza ma tam **62 okazy goblina**. → `E.okazyZHistorii(gdzie, region)`
   porownuje pierwszy czlon obszaru. Regresja: `okazyZHistorii("Moria")` = nic,
   `okazyZHistorii("Moria", true)` = trolle z podobszarow.

**Dodatkowo z tego samego zrzutu — wiedza potwierdzona w grze:**
`entity_type` to `living` (mob) / `player` / `mercenary` — mob rozpoznajemy
teraz POZYTYWNIE po `living`, a nie przez odsiew; `team_rank` naprawde pokazuje
szereg (po `przejdz za gorzoma` gracz ma 2 — pilnowanie zaslony z GMCP dziala);
`enemy = 0` u wrogiego moba, ktory jeszcze nie zaatakowal, czyli `enemy` NIE
znaczy "wrogi z natury" (dobrze, ze `E.wrogowie` liczy po `attack_num`);
`symbol` i `hostile` dokleja paczka, mutujac te same tabele.

**Cisza po komendzie.** Uzytkownik: "nic, cisza jak w logu" — ani linii
`(exp)`, ani bledu. Kazda sciezka wyjscia z `E.start` cos wypisuje, wiec albo
`E.komenda` wywalilo sie bledem Lua (ten idzie do konsoli bledow Mudleta, nie
do okna gry), albo wypis nie trafil do wklejenia. Zabezpieczenie: galaz `exp`
w `L.komenda` wola modul przez **pcall** i wypisuje blad W GRZE
("expowisko sie wywrocilo: ..."). Plus `L.start` w trybie zewnetrznym nie
mowi juz o ziolach ("[tryb exp]" zamiast "[szukaj ziol, 3 znalezisk / 2 pudla]").

**Trzeci blad — ten, ktory naprawde zabijal modul (26.09, drugi log).**
`pcall` w galezi `exp` pokazal wreszcie przyczyne ciszy:
`DB.lua:1638: attempt to index field '?' (a nil value)`.

`db:create(nazwa, arkusze)` robi `db.__schema[nazwa] = {}` i wpisuje tam TYLKO
przekazane arkusze (DB.lua 4.19.1, linia 452). Otworzylem w bazie `wlexp` trzy
tabele trzema wywolaniami — kazde nastepne wymazalo schemat poprzednich,
zostala `lokacje`. Odczyt "wszystko" jeszcze dzialal (db:fetch bez warunkow nie
tyka kolumn), wiec ladowanie przechodzilo; pierwsze uzycie KOLUMNY tabeli
`cele` (`:znajdz{ obszar = ... }`) leciało w metatabele arkusza. Stad `lazik exp
cele` i `lazik exp start` bez slowa — i stad **F10 tez nic nie robil**, bo obie
drogi koncza sie na bialej liscie.

**To samo po cichu psulo LAZIKA ZIELARSKIEGO**: baza `wllazik` ma `ustawienia`
i `mape`, wiec `ustawienia` **nie zapisaly ani jednego wiersza** (0 rekordow
w pliku przy 1586 lokacjach w mapie). Czyli `lazik szukaj ...`, `lazik progi
...`, `lazik zasieg ...`, `lazik teren wyl` nigdy nie przetrwaly `reload`.

**Lek w warstwie wspolnej** (`modules/wspolne/baza.lua`): pamietamy schematy
wszystkich tabel kazdej bazy i podajemy `db:create` pelny zestaw, w kopiach
(db:create mutuje przekazane tablice — przenosi `_index` do opcji). Kontrakt
dopisany do `tools/tests/zaslepka_db.lua`: `db:create` wymazuje schemat bazy,
a dostep do kolumny arkusza bez schematu **rzuca bledem z numerem 1638** —
zaslepka od teraz lapie ta pulapke. Regresja w `wspolne.lua`: trzy tabele
w jednej bazie, zapis i odczyt po kolumnie w kazdej, plus dowod, ze recznie
wywolany `db:create` z jednym arkuszem nadal psuje pierwsza tabele.

**Do sprawdzenia w grze:** po `reload` `lazik exp cele` w jaskini goblinow —
goblin ma byc na liscie z adnotacja "region Gory: N okazow"; potem F10.
Testy: wspolne 126, expowisko 168.

## 2j. Zielnik (15.09.2026)

**Problem zgłoszony:** „rzadko wyłapuje nazwy ziół i muszę ręcznie
uzupełniać". Zmierzone na wszystkich logach 11–15.09 i historii
`zielnik_db.json`: **47 unikalnych opisów, 37 gatunków**, stary zielnik
(`Zielnik nowy` v2.7a w profilu) rozpoznawał jedną formę — `X, czyli 'Łacina'`
— i miał **18 z 37 wpisów jako `???`**. Gra nazywa gatunek na pięć sposobów
(łacina w apostrofach / w nawiasie / goła / polska nazwa w dopełniaczu / małą
literą w zdaniu). Do tego `ocen ziolo` oceniało **pierwsze zioło w ekwipunku**,
nie znalezione: 11/98 opisów trafiło pod złą nazwę (opis poziomki pod maliną).

**Zrobione:**

- `modules/wiedza/ziola.lua` — słownik 37 gatunków (rdzenie + łacina jak pisze
  gra, z jej literówkami) + `rozpoznaj(opis)`: łacina w apostrofach → słownik
  albo nazwa czytana wstecz; łacina w nawiasie; łacina goła ze słownika; rdzeń
  polski (najwcześniejszy w zdaniu). **47/47** na korpusie
  (`tools/tests/logi/ziola_opisy.txt`). Tagi działania, znajomość „RZGK".
- `modules/zielnik.lua` — `Znajdujesz X` → jedna linia (gatunek z bazy, tagi,
  licznik, miejsce) + `ocen X` **pełną nazwą** (awaryjnie `ocen ziolo` po „Co
  chcesz ocenic?"). Blok `ocen` z nasłuchu zbrojowni → wpis pod mianownikiem
  (biernik z „Znajdujesz" też w bazie). Miejsca z `gmcp.Room.Info`
  (`zielnik gdzie`). Tryby auto: zawsze / nowe / nie. Ręczna nazwa wygrywa
  z automatem. Import starej bazy (opisy pod nazwą z nagłówka oceny — stare
  pomyłki naprawione same; 37/37 nazwanych po imporcie).
- `wl.widok.karta` — nowa ramka: gałązka, pnącze, kwiat; paleta zieleni.
  Wspólna „rodzina" funkcji treści ze zwojem (refaktor bez zmiany wyglądu
  zwoju — 9 zestawów testów bez zmian).
- `wl.ocen`: cena zioła „jest to 1 sztuka warta …" (`r.wartosc`, `r.sztuk`).
- `tools/profil_wylacz_przejete.py` — wyłączenie starego skryptu w profilu.

**Do zrobienia (Mudlet musi być zamknięty):**
`python tools/profil_wylacz_przejete.py zapisz`, potem
`python tools/odswiez_kolizje.py zapisz`. Do tego czasu moduł usypia stary
skrypt przy każdym ładowaniu (`Herb.disable()`), więc podwójnej oceny nie ma.

## 2k. Plecak — rysunek pojemnika (15.09.2026)

**Problem zgłoszony:** „zle wychwytuje przedmioty, czasami bronie trafiaja do
innych kategorii… brzydkie… chce ASCII pokazujace plecak… kategorie obok
siebie w poziomie". Ramka „P O J E M N I K" pochodzi z **paczki**
`warlock_scripts` (`triggers/ekwipunek.lua`, `klasyfikujPrzedmiot`), której
nie forkujemy. Jej klasyfikator dopasowuje wzorzec do CAŁEJ nazwy w stałej
kolejności zbroje > tarcze > magia > klejnoty > bronie — stąd (z logów):
„starozytna obsydianowa partyzane" → klejnoty, „kukri"/„kolczuga"/„buty
kolcze" → inne.

**Zrobione:** `modules/plecak.lua` — trigger na `<pojemnik> zawiera …`
(obserwator), klasyfikacja po rzeczowniku z priorytetem kategorii, przed
listami zielnik (gatunki w słoiku, porównanie po temacie słowa) i zbrojownia
(rodzaj, `S<suma>`, `O<ochrona>`), liczebniki (słowne, cyfry, „wiele",
„ogromny stos"), poświata jako `~` w jej kolorze, `!` splugawione,
wskazówka gry „nastepujace zbroje:". Rysunek plecaka (szelki, klapa
z klamrami) / pokrywa dla słoika i kufra, szerokość z `getColumnCount`
(80–160), kolumny dobierane do najkrótszej. Kasuje oryginalną linię
(`deleteLine`), `wl plecak surowe` to wyłącza. Przy ładowaniu:
`disableTrigger("plecaki")`, zdjęcie aliasów `Poj._aliases`, własne `/oslo`
i `/owor`. Trwale: `tools/profil_wylacz_przejete.py` (rozszerzony
o „Pojemniki" i obie kopie „plecaki").

**16.09.2026, pierwszy test w grze:** rysunek „rozjeżdżał się" — `getColumnCount()`
dało 135 (okno), a Mudlet zawija na `wrapAt = 100` z ustawień profilu. Teraz
szerokość = `min(getColumnCount, getWindowWrap("main")) - 1` (= 99, dwie
kolumny) + `wl plecak szerokosc [N|auto]` zapamiętywane w bazie. Trzy kolumny
wymagają podniesienia „Wrap lines at" w Preferences Mudleta do ≥ 118.

**Do sprawdzenia w następnych logach:** czy `wl plecak` pokazuje „zawijanie na
100" (czyli `getWindowWrap` działa); czy `deleteLine` nie zjada niczego
poza linią „zawiera"; rzeczy w „INNE" bez rozpoznania (`wl plecak` je
wypisuje) → dopisać do `RDZENIE`/`SLOWA`; czy paczka po aktualizacji nie
włączyła triggera z powrotem (rysunek dwa razy).

**Do sprawdzenia w następnych logach:**
- czy gra przyjmuje `ocen <trzy słowa>` dla każdego zioła (w logach: `ocen
  lsniacy miecz`, `ocen mithrylowa monete` — działa; przy „Co chcesz ocenic?"
  zestaw sam cofa się do `ocen ziolo`; `wl zielnik` pokazuje licznik
  „ponowione" — ma być 0);
- czy `gmcp.Room.Info.obszar` daje sensowne nazwy obszarów w lesie
  (`zielnik gdzie`);
- nowe gatunki: linia „gatunek nieznany" po ocenie → dopisać do `GATUNKI`
  z cytatem.

## 2l. Co pokazały logi z 16.09.2026 — ✔ poprawione tego samego dnia

Trzy logi (07:30–16:42, 19:02–20:14, 20:15–20:19): 232 zabicia, 79 linii
`(zb)`, 12 naciśnięć `ctrl+\`. Symulacja podpowiedzi po zabiciu na **prawdziwej
bazie** użytkownika (kopia `Database_wlznaleziska.db`, 1777 wierszy, skrypt
w scratchpadzie) odtworzyła to, co widać w logu, co do jednej linii.

### Cztery usterki — naprawione

1. **Źródełko.** „Lesne zrodelko" przychodzi z GMCP jako `usluga = 6` (woda —
   **pierwsze potwierdzenie pola `usluga` w grze**, panel `wl podreczny` z 20:14),
   klawisz wysyłał `f`, gra odpowiadała **„Pijesz wode ze zrodelka."** —
   a wzorzec `(z .+)` zna tylko „z misy". Skutek: 3 razy w logu, zero nauki,
   najemnik bez rozkazu, „zrodlo nieznane" w panelu. Wszystkie formy picia
   z 21 logów: z misy (10), ze zrodelka (3), z jeziorka (3), z buklaka (3,
   odsiew). Dwa osobne wzorce na „ze" (`modules/podreczny.lua`), bo zaślepka
   rex nie zna `?`. **Potwierdzone w grze** (log 20:15–22:24, po `reload`
   o ~21:00): przy „Trakt niedaleko skrzyzowania" `f` → „Pijesz wode ze
   zrodelka." → automatyczny `narozkaz napij sie ze zrodelka` → „Rozkazujesz
   Gorzomowi…" → Gorzom pije; podpowiedź zmienia się na „pijecie oboje ze
   zrodelka". Ten sam log dał **trzecie brzmienie studni**: „Czerpiesz troche
   wody ze studni i zaspokajasz swoje pragnienie." (plac w Impur-kir,
   `usluga = 6`) — dopisane (`ad187eb`). Balon: jeden klawisz od „laduje
   nieopodal" przez bilet do „Kosz." i `/y` po „Dolecielismy" — cały obieg
   przeszedł w grze. Sprzątanie katalogu wypisało „usunieto 4 wierszy",
   a po `reload` zniknęły podpowiedzi „^ u innego" (przed: „Monstrualny
   tepooki ogr" rozlany na zwykłe ogry, 3×).
2. **Boss rozlany na gatunek.** „silny wielki gobor" (boss) był oceniony na
   żywo (`ocen <mob>` → `skad = oglad`, `pewne = 1` — oba dotychczasowe
   bezpieczniki przeszedł) z „matowym solidnym kirysem otoczonym delikatną
   szarą poświatą" (470 000 > próg). Efekt: po **każdym z 50 zwykłych goborów**
   linia „warto wziąć z ciała: matowy solidny kirys … ^ u innego gobor: silny
   wielki gobor". Żaden z 20 rozkładów gobora w tej sesji kirysu nie miał. To
   samo „Wielki potezny minotaur" (buzdygan + płaszcz w poświacie) na zwykłych
   minotaurach (12 linii). **Czwarty bezpiecznik** (`zb.progi.okazy = 2`,
   `zb.odsiejJednookazowe`): rzecz przechodzi na gatunek dopiero, gdy widziano ją
   u dwóch **różnych** okazów; ten sam mob w mianowniku (walka), małą literą
   (oglad) i dopełniaczu (rozkład) to jeden okaz (`wl.lup.toSamo`).
   Symulacja na 232 zabiciach: 59 podpowiedzi „warto wziąć" → **3**, wszystkie
   trzy to trafienia dokładne (bossy same w sobie), żadna prawdziwa nie
   przepadła. Rozważony i odrzucony wariant „rzeczy z poświatą nie uogólniają
   się": dawał ten sam wynik na tych logach, ale przepuściłby bossowski
   „ozdobny starozytny buzdygan" (suma 17, bez poświaty) na wszystkie
   minotaury, gdy tylko boss zostanie raz obejrzany.
3. **„ramiona" jako przedmiot.** Zdanie o pancerzu wylicza części ciała
   przecinkami: „Glowe ochrania mu rogaty ciezki helm, **ramiona, tulow oraz
   przedramiona** - dluga ciezka kolczuga, stopy - …" — `pancerzZOgona` cięło na
   przecinku i „ramiona" szły do katalogu jako sztuka pancerza (3 wiersze w bazie:
   dwa orki, hobgoblin) → „nie ocenialem jeszcze: ramiona (okrutnego chudego
   hobgoblina)" 5 razy w logu. Kawałki bez myślnika po pierwszym sklejają się
   teraz z miejscem następnego przedmiotu (`modules/wiedza/ocen.lua`).
4. **Walka.** „rozmyta lewa konczyna" (zjawa) weszła do katalogu jako broń —
   rdzenie `konczyn` i `ramion` w `W.czesciCiala`. Pięć ozdobników obuchowych
   „Dumnego wladczego splugawionego hobgoblina" (log 15.09) dopisane do
   `W.ozdoby`; „z przerazliwym swistem obucha" nie ma imiesłowu, więc siatka
   „-ac" go nie widziała i mob wszedł do katalogu z ozdobnikiem w nazwie.
   **Sprzątanie przy ładowaniu** (`W.sprzatnijKatalog`, jak
   `zb.uzupelnijGatunki`): kasuje wiersze walka/oglad z częścią ciała zamiast
   broni, odkleja ozdobniki **ze spisu** (nie z siatki) od nazw mobów, bez
   dubli (łączy liczniki). Na kopii bazy: −4 wiersze, 1 odklejony, 1777 → 1772.
   `wl walka` pokazuje, ile posprzątał.

### Co z listy „do sprawdzenia" (sekcja 2i) — potwierdzone

- Restart Mudleta (log 19:02, `zaladowanie #1` bez „sprzatniete"): 232 zabicia,
  **zero** podwójnych `(zb)`. Sieroty temp-triggerów zniknęły.
- GMCP: `usluga = 6` przy wodzie — tak. `drzwi` — w tych logach ani jednej
  bramy, nadal niezweryfikowane. Balon, tablica — też nie było okazji.
- Klawisz przy studni: `f;narozkaz napij sie ze studni` w jednym, 3 razy,
  za każdym razem oba piją. Nauczone dotąd: 2 bramy (Erebor, Samotna Góra),
  2 źródła (misa, studnia) — panel `wl podreczny`.
- Plecak: rysunek dokładnie raz na `ob plecak` (4/4); paczka nie odżyła.
  W logu `.txt` linia „Napisz <odbezpiecz plecak>…" stoi **dwa razy** — to
  logger Mudleta po `deleteLine()` (przed plecak.lua: 1 na `ob plecak`,
  od 15.09 21:07: 2). Na ekranie jest raz; w logu nie ma linii „zawiera".
- Zielnik: zero „Znajdujesz <ziolo>" w tych logach (dwa „Znajdujesz sie
  wewnatrz kurhanu" — opis lokacji, wzorzec `(?!sie\b)` je odsiał). Nadal
  nic do sprawdzenia.

### Znalezione, ale NIE ruszane — do decyzji

- **Ocena przez ślepca.** W „Schowku w podziemiach" `ocen <rzecz>` nie zaczyna
  się od „Starannie oceniasz", tylko od „Zgarbiony slepy czlowiek bierze … /
  chrypi: Oto sekrety <rzeczy w dopełniaczu>." — dalej ten sam opis. Nasłuch
  `ocen-przedmiot` startuje tylko na „Starannie oceniasz", więc **takie oceny
  nie trafiają do zbrojowni** (4 w 21 logach: kirys lodowy, kirys czerniony,
  książka morska, ostrze — wszystkie i tak ocenione też zwykłą drogą).
  Poprawka to drugi wzorzec startu + nazwa z linii „Oceniasz, ze X wazy"
  (mianownik) zamiast z pierwszej. Czekam na decyzję, czy to w ogóle potrzebne.
- **„Wez co?"** po podpowiedzi przy widmowym rycerzu (07:30, ok. 8960) —
  wpisałeś `wez` bez nazwy? Jeśli podpowiedź ma od razu dawać komendę
  `wez [rzecz] z ciala` do przeklejenia — powiedz.
- `przecisnij sie przez korzenie` po pustym `ctrl+\` w „Zniszczonych ruinach"
  — przejście spoza `wyjscia` GMCP. Klawisz mógłby się uczyć takich przejść per
  lokacja, ale to wysyłanie komend bez wzorca z gry — nie bez Twojej decyzji.

## 2m. Bossowie (16.09.2026, noc) — ✔ zrobione, nie sprawdzone w grze

Użytkownik: „zróbmy nową rzecz: Bossowie; i tutaj będziemy zapisywać z logów
co bossy dropują, co noszą itd." — i „tak twórz Bossowie" na propozycję
czterech części. Lista bossów doszła osobno (`Desktop/bossowie.txt`,
23:07): to **tabliczki kapitana balonu** — rejestr gry po **przydomkach**,
Śródziemie 35 i Orchia 25 (60), przepisane dosłownie do
`tools/tests/logi/bossowie_tabliczki.txt` i do `B.PRZYDOMKI` (test: słownik
= tabliczki co do znaku). Gra nie wypisuje przydomka przy zabiciu
(sprawdzone na 21 logach) — 8 przydomków dopasowanych do mobów z bazy
(Mastah; Uguluk; okrutny kobold; mumia z Kurhanu; gobor; troll z Jaskini2;
ożywieniec z Nekropolis; hobgoblin „władczy" jako domysł), 52 „do
odkrycia" (`bossowie orchia` / `bossowie srodziemie` z „?"). Świat domen
odczytany z lotów balonem w logach (po „Dolecielismy do Orchii": Ban-Ugar,
Myshan-kir, Trakt Królewski — Orchia; Kurhan/Ruiny/Gobory/hobgobliny/
Impur-kir/Las Gnolli zwiedzane bez przesiadki — Orchia). Minotaur i rycerz
z Ruin, Eoman, hobgobor, uruk i ogr na tabliczkach **nie figurują** — karta
mówi „brak na tabliczce (może nie być oficjalnym bossem)".

**Co jest:**
- `wiedza/bossowie.lua` — słownik: 14 wpisów wyczytanych z bazy użytkownika
  (rytuały/oglądy z rzeczami w poświacie, imiona własne), każdy z dowodem
  w `zrodlo`; `dumny wladczy hobgoblin` jako niepewny. Dopasowanie w każdym
  przypadku gramatycznym przez **rdzenie słów + końcówkę ≤ 4 liter**
  (`wielk`, `potezn`, `minotaur`), nie przez `toSamo` — tamto uznawało
  „starozytna mumie" za „stara mumie". Wariant „splugawiony" = ten sam boss.
  Jeden wzorzec PCRE `(?i)` na wszystkich bossów do triggera alarmu.
- `modules/bossowie.lua` — **dziennik zabić** (`Database_wlbossowie.db`:
  boss, nazwa z linii, kto, domena/obszar/lokacja z GMCP, czas) po „Zabiles
  X" / „Gorzom zabil X"; **alarm**: boss w dowolnej linii (opis lokacji,
  „przybywa", cios) → kolor linii + ramka (kto, gdzie, zabity ile razy
  i kiedy, nosi z oceną, czym bije, notka) raz na 10 min na bossa, nie na
  liniach zabicia/rozkładu/brania z ciała; **karta** `bossowie [imię]`
  i **spis** `bossowie`, `bossowie dziennik`, `wl bossowie`.
- `widok.lua` — trzeci motyw `W.tablica` (łańcuchy `()`/`)(` między
  belkami, tytuł w kolcach, paleta `W.KB`); wiersz tytułu i miecza
  wydzielone jako wspólne (`trescTytulu`, `trescMiecza`) — zwój bez zmiany
  wyglądu (testy zbrojowni/zielnika/plecaka zielone).

**Pomiar wzorca alarmu na 4 surowych logach** (`sprawdz_wzorce.py` + skrypt
w scratchpadzie): 1233 / 408 / 680 / 1632 linii z bossem, **wszystkie
o prawdziwych bossach** (minotaur, rycerz, mumia, gobor, ogr, Mastah, uruk,
troll, hobgoblin) — zero fałszywych; „Jaskinia Mastaha." (tytuł lokacji) też
łapie, co uznaję za poprawne (to jego legowisko). Ramek byłoby ~1 na walkę.

**Czego nie zweryfikowałem:** samego triggera w Mudlecie (wzorzec z `(?i)`
i `\w{0,4}` — zaślepka rex go nie ocenia, Python tak), koloru linii,
i tego, czy `matches[3]` przychodzi dla drugiego wzorca „zabil" tak, jak
zakładam (Mudlet numeruje grupy per wzorzec).

**Do sprawdzenia w następnych logach:** linia `(boss) … zapisany
w dzienniku` po zabiciu bossa; ramka `(boss) …` przy wejściu do lokacji
z bossem — dokładnie jedna na walkę; `bossowie` po pierwszym `reload`
(14 wierszy, wszystkie „-" w kolumnie zab); żadnej ramki przy zwykłych
mobach. Gdy przyjdzie lista z gry — dopisać do `SPIS` z `zrodlo = "lista
uzytkownika, domena X"`.

## 2n. Zbrojmistrz — wiedza z wiki wbudowana w zestaw (17.09.2026, noc)

Zamówienie: użytkownik dał zrzut czterech stron wiki Warlocka o sprzęcie
(`wiedza/sprzet-wiki.md`, surowy w `wiedza/zrodla/`) — „zapisz, przemyśl,
jak ulepszyć zbrojownię i wszystko w grze, z wielu perspektyw, kompleksowo,
w klimacie fantasy" → propozycja sześciu punktów → „chcę wszystkie, zrób
za jednym razem".

**Zanim cokolwiek powstało — wiki sprawdzona na kopii bazy użytkownika**
(111 przedmiotów, 1955 znalezisk, 16.09): 68/111 przedmiotów ma przymiotnik
z tabel; fragmenty długiego opisu z wiki występują w zapisanych opisach
słowo w słowo; 9 unikatów z tabeli już w katalogu, 8 źródeł zgodnych z bazą
(szabla z Eomana, kirys z „silnego wielkiego gobora", maska i topór z uruka,
ostrze mumii „tylko do lewej ręki" — katalog: `reka = lewej`). Rozbieżność:
wiki „matowy smukły **młot**" (Potężny minotaur), gra mówi „**buzdygan**"
u tego samego moba — wpis ma pole `katalog` z dowodem. Z logów: postać walczy
teraz **oburącz** (widmowy miecz, 67×), na sobie kaptur, koszula, pancerz,
tunika, płaszcz, rękawiczki — **bez butów i nóg**; `Masz na sobie` 122×,
`zatrzymuje sie na` 143×, `przebija sie przez twoja obrone` 283×.

**Co doszło** (wszystko czyta; jedyne, co wysyła, to klawisz u kowala):

- `modules/wiedza/legendy.lua` — `wl.legendy`: RUNY (przymiotnik → cecha,
  osobno broń/zbroja, każda z fragmentem długiego opisu do potwierdzenia;
  ukryta trzecia cecha), POŚWIATY (kolor → żywioł; moc nikła/delikatna/
  wyraźna z obserwacji), UNIKATY (66 wierszy wygenerowanych ze zrzutu +
  pola `katalog`/`zrodlo`), TYPY (tabela referencyjna; typ z linii o chwycie
  „ten miecz" — nowe pole `r.typBroni` w `wl.ocen`), WARSTWY i SLOTY,
  KAMIENIE (11 stopni), MIKSTURY, DOPASOWANIE. Odmiana: `L.temat` z ruchomym
  „e" (toporek ≠ topor) i wymiany miejscownika (tunice/tunika, kolczudze/
  kolczuga, kapturze/kaptur) — bo kronika dostaje przedmiot w miejscowniku.
- `modules/zbrojmistrz.lua` — `wl.zbrojmistrz`: stan noszenia z `Masz na
  sobie`/`Trzymasz` (trwały, `Database_wlzbrojmistrz.db`; po `Rozkazujesz
  Gorzomowi: inwentarz` → manekin najemnika, bramka `wl.najemnik.teraz`),
  **manekin** (rysunek stojaka, 11 slotów × warstwy, dziury wg reguły wiki
  „warstwa wyżej wymaga warstw pod spodem", propozycje z katalogu z miejscem,
  uwagi: dogorywa / naprawa / dopasuj), **kronika ran** (trigger `^[> ]*.+
  cie .+` — 1,2 % linii; linia cięta na zdania, 7 wyników; `Database_
  wlkronika.db` + sesja; RADA wg wiki), **`poOcenie`** (runy, poświata,
  legenda, typ + „ocena niepewna" dla typów spoza `MOJE_TYPY`, porównanie
  z dzierżoną bronią „7 vs 9" i z noszoną zbroją na tej samej warstwie
  i slocie, „zapełniłaby pusty slot", ostrzeżenia, rozrzut ocen).
- `zbrojownia.lua`: pola `typBroni`, `sumaMin/Max`, `ochronaMin/Max`
  (wiki: ocena = 2/3 biegłość + los → widełki); `warteUwagi` → „LEGENDA";
  `wartoZabrac` promuje nieocenioną legendę do „warte" z opisem z wiki.
- `zbrojownia_ui.lua`: karta `zb ?` — wiersz „typ" (+ niepewna), poświata
  = żywioł, sekcje RUNY NAZWY i LEGENDA, rozrzut przy „ocenione N x";
  po `ocen` wołany `zbrojmistrz.poOcenie`; po zabiciu linia „* wiki: …".
- `podreczny.lua`: usługa 2 (kowal) → `wmzp;napraw wszystkie zbroje;naostrz
  wszystkie bronie;wmdp` (17.09, prośba użytkownika: monety z plecaka przed
  i do plecaka po — jego własny obieg z logów; kowal kasuje przy oddaniu,
  „Placisz…" w tej samej odpowiedzi), drugie naciśnięcie w tej samej kuźni
  (15 min) → `odbierz zbroje;odbierz bronie;/dob` (`/dob` = alias profilu
  „dobadz broni;dobadz drugiej broni"; dla najemnika na razie nie —
  decyzja użytkownika 17.09). **„napraw/naostrz wszystkie"
  z wiki, w logach tylko `naostrz szable` — do sprawdzenia w grze.**
- `plecak.lua`: `*` przy legendzie (trzeci znacznik obok `~` i `!`),
  dopisek wielkości kamienia „8/11", dopisek działania mikstury po kolorze.

**Pułapka, która ugryzła:** porównanie „7<9" w `cecho` — `<` zaczyna
znacznik koloru i zjada resztę linii. Stąd „7 vs 9" i test „bez nawiasów
ostrych" w `zbrojmistrz.lua`.

**Testy:** `legendy.lua` 233, `zbrojmistrz.lua` 124 (zdania o ciosach
przepisane z logów, w tym linia z trzema zdaniami — Twój cios, unik Mastaha
i cios w Ciebie — z której liczy się tylko ostatnie), `plecak.lua` +10,
`podreczny.lua` +13; `wzorce.lua` 324 (nowe wzorce w podzbiorze zaślepki);
`sprawdz_wzorce.py` na logu 16.09 20:15: kronika 241 + 30 trafień, noszone 8,
trzymane 11. `smoke.lua`: 3× ładowanie stabilne.

**Do sprawdzenia w następnych logach (po `reload`):**

1. Po `ocen` broni: linie `(zbrojmistrz) runy: …`, `typ: …`, `vs dlugi
   widmowy miecz dwureczny (oburacz): wyw 7 vs 9 …` — czy „vs" pokazuje
   właściwą broń (z ostatniego `Trzymasz`) i czy liczby zgadzają się
   z kartą `zb ?`.
2. `manekin` po `i`: 6 rzeczy, stopy „- pusto -", pancerz w „nie oceniane"
   (nie był oceniany) — po `ocen pancerz` ma stanąć na tułowiu.
3. `kronika` po walce: czy „zatrzymuje najczesciej" nazywa warstwę
   (`[ubr]`, `[przesz]`) — wymaga, żeby przedmiot był w katalogu; jeśli
   „koszula" bez `[…]` → `ocen koszule`.
4. `narozkaz inwentarz` → `manekin najemnik` pokazuje pawęż i zbroję
   płytową, a Twój manekin się nie zmienia.
5. Kowal: czy gra przyjmuje `napraw wszystkie zbroje` / `naostrz wszystkie
   bronie` / `odbierz zbroje` — jeśli nie, zmienić `P.KOWAL_ODDANIE`
   w `podreczny.lua` na brzmienie z logu.
6. Plecak: `*` przy szabli Eomana / masce / kirysie; `8/11` przy kamieniu
   z wielkością w nazwie.

## 2o. Co pokazały logi z 16.09 (22:24–23:20) i 17.09 (08:16–09:16) — ✔ poprawione 17.09.2026

Użytkownik: „nowe logi zobacz co można z tego wyciągnąć aby poprawić
działanie naszych skryptów". Log 1 ma `reload` z Bossami (23:00) — sprzed
Zbrojmistrza; log 2 startuje z całym zestawem (56 triggerów), ma dwa
`reload`, `manekin`, `manekin najemnik`, `kronika` ×2, `bossowie`, `ocen
najemnika` ×3, zero `ocen` przedmiotu (głos zbrojmistrza po `ocen`
niesprawdzony).

**Co działa w grze (potwierdzone):** `manekin` — 5 rzeczy z `i`, warstwy,
dziury (stopy `- pusto -`), propozycje z katalogu z miejscem („dluga ciezka
kolczuga lekka 7/14 odpychajacy chudy ork"), UWAGI o dopasowaniu ×4;
`kronika` — 104, potem 264 ciosów, `zatrzymuje najczesciej: kapturze
kolczym [lekka] 7`; `bossowie` na tablicy; `[ctrl+\]` podpowiedzi.

**Sześć poprawek:**

1. **Nagłówek manekina „5 rzeczy  : 0e067b78"** — kolumna czasu wraca
   z sqlite Mudleta jako TABLICA `db:Timestamp { _timestamp = epoka }`
   (`db:_coerce_sheet`), nie tekst; zaślepka `zaslepka_db.lua` oddawała
   tekst, więc testy przechodziły. Zaślepka odwzorowuje teraz kontrakt
   (tablica z fetch, `db:update` tylko z tablicą), `wl.baza.czas` /
   `czasTekst` / `teraz` w `baza.lua`; naprawione użycia w `zbrojmistrz.lua`
   **i w `bossowie.lua`** (dziennik sortował się po `tostring(tabela)`,
   `ileTemu` dostawał tablicę — ujawniłoby się przy pierwszym zabitym bossie).
2. **Kronika: „0 parowan" przy 172 liniach „parujesz"** — zdanie parowania
   („<Mob> wyprowadza ciecie …, lecz szczesliwie parujesz je …") nie ma
   „ cie ", a rozbiór tego wymagał; trigger dostał trzeci wzorzec, rozbiór
   liczy parowania **z jakością** (przysłówek: zgrabnie / pewnie /
   szczesliwie / z trudem / z wysilkiem / z mozolem / niemrawo — 710 linii
   we wszystkich logach).
3. **Kronika: zapis na każdy cios** = commit (fsync) sqlite na każdą linię
   walki (jeden `ocen` z dwoma commitami zajął 311 ms w logu 1). Teraz bufor
   w pamięci, zrzut do bazy co 30 s (`tempTimer`) i przy `kronika`.
4. **RADA wskazywała „ramiona 100% (37 z 37)" zamiast „tulow 100% (117
   z 117)"** — remis rozstrzygała kolejność `pairs()`; teraz przy remisie
   wygrywa więcej ciosów.
5. **Manekin najemnika pusty** — użytkownik robi `ocen najemnika` (3×),
   nie `narozkaz inwentarz` (0×). `ocen najemnika` (blok `ocen-mob`,
   `r.najemnik`) zasila manekin: pancerz z MIEJSCEM od gry („Jego lewe
   ramie, tulow, lewe przedramie, lewa dlon, uda i golenie oslania …
   pawez"), broń w ręku; rzecz spoza katalogu stoi na właściwych slotach
   jako „pawez ?". `legendy.slotZCzesci` zna liczbę mnogą (uda, golenie,
   stopy, dlonie, ramiona, przedramiona).
6. **Nowy najemnik Brumb (mag powietrza, mizerykordia, pawęż)** — 222 linie
   walki; po `reload` imię z „Rozkazujesz" znika do następnego rozkazu,
   a Brumb atakował wcześniej → trafił do katalogu jako mob. `najemnik.lua`
   uczy się imion z `Wzywasz Brumba, placac …` / `Brumb dolacza do twojej
   druzyny.` / `Za toba przybywa Brumb.` / tabeli `nalista` (6 imion naraz),
   trwale (`Database_wlnajemnik.db`, `wl.najemnik.znani`, `czyZnany`);
   `walka.lua` odsiewa po nich i przy ładowaniu usuwa stare wiersze
   najemnika/towarzysza z katalogu.

**Szum po zabiciu (log 1: po KAŻDYM z 22 orków „warto wziac: ciezkie czarne
spodnie ochrona 9/14"; log 2: „nie ocenialem jeszcze: splugawiony symbol /
przezroczysty teczowy krysztal"):** „warto wziąć" raz na pół godziny na
rzecz (`zb.przypomnianeWarte`), rzecz noszona przez Ciebie/najemnika
(`zb.noszone`, z manekina) nie wraca, chyba że przeszła przez wartość /
UNIKAT / LEGENDĘ; kosztowności (`zb.czyKosztownosc` przez klasyfikację
plecaka: klejnoty, monety, magia, zioła, trofea, pojemniki) nie liczą się
jako „nie oceniałem".

**Testy:** zbrojmistrz 150, zbrojownia 144, najemnik 112, walka +4,
bossowie +2 (kontrakt czasu); `sprawdz_wzorce.py` na logu 17.09: kronika
321 + 172 (parowania), imiona 1+1+204+7.

**Wielu najemników (17.09, użytkownik: „mogę mieć różnych najemników,
trzeba by to jakoś rozgraniczyć — może niech skrypt wyłapie `nawezwij imię`
i zmienia ekran manekina"):** każdy najemnik ma własny stan
(`Z.stan.najemnicy[norm(imie)]`, wiersze `najemnik:<imie>/noszone|trzymane|
sloty`, `najemnik/biezacy`), `Z.stan.najemnik` wskazuje bieżącego.
Przełączanie przez `wl.najemnik.naImie(fn)` — najemnik.lua powiadamia przy
każdym imieniu z gry (wezwanie / drużyna / towarzysz / rozkaz), zbrojmistrz
przełącza i mówi o tym raz na zmianę; `ocen najemnika` przełącza po
„Oceniasz, ze Brumb wazy". `nawezwij` to komenda gracza — trigger jej nie
widzi, a alias na tym słowie by ją zablokował (CLAUDE.md), stąd zaczep na
odpowiedzi serwera. Komendy: `manekin najemnicy`, `manekin [imię]`. Zapis
sprzed 17.09 (`najemnik/noszone`, bez imienia) pomijany. Log 17.09 09:16
potwierdził: głos zbrojmistrza po `ocen plaszcz` (runy zdobiony + lodowy,
poświata, „troche obszerny"), RADA „tulow: 100% (221 z 221)", czyszczenie
„usunieto 12 wierszy najemnika/towarzysza", `(wl): najemnik/towarzysz
zapamietany: Brumb (towarzysz)`.

**Log 17.09 10:57 (użytkownik: „zawartość urny nie jest pokazywana
poprawnie", „miejsce pod Ereborem, gdzie ląduje balon, nie wyzwala
`ctrl+\`"):**

- **Urna (skrzynia gildii, 28 zbroi + 30 broni)** — gra dzieli zawartość na
  kategorie w osobnych liniach: `… zawiera nastepujace zbroje: …`,
  `Dodatkowo w srodku widzisz bronie: …`, `Oprocz tego wewnatrz zauwazasz
  pojemniki: …`, `We wnetrzu spostrzegasz przedmioty: …` (formy z logów
  12.09 i 17.09). Rysunek powstawał z pierwszej linii, reszta zostawała
  surowa. Teraz pierwsza linia otwiera oczekiwanie, kontynuacje dokładają
  rzeczy (z własną wskazówką kategorii) i są kasowane z ekranu, rysunek po
  400 ms ciszy (`tempTimer`, `P.dokoncz`, `wl plecak dokoncz`); nowe
  wskazówki: pojemniki, mikstury, bizuteria, trofea, kamienie, monety,
  tarcze, przedmioty → inne. `plecak.lua` 155 asercji.
- **Balon stojący w lokacji** („Czerwony ogromny balon." w opisie „Droga
  nieopodal gory") — klawisz znał balon tylko z „laduje nieopodal".
  Nowy trigger `podreczny-balon-stoi` (1–2 słowa + balon/zeppelin + kropka;
  „karzel wsiada na balon." odsiany), ta sama akcja. Kolejność GMCP/opis
  nie jest pewna → balon z opisu przeżywa zmianę lokacji do 2 s
  (`P.BALON_LASKA_S`, tylko `zOpisu`). `podreczny.lua` 140 asercji.

**Do sprawdzenia w następnych logach:** `ob urne` → jeden rysunek ze
ZBROJE i BRONIE (i dalszymi), zero surowych linii „Dodatkowo…"; pod Ereborem
po wejściu `[ctrl+\] bilet i na balon` i klawisz wsiada; `(zbrojmistrz) manekin najemnika:
Brumb (…)` dokładnie raz po wezwaniu/pierwszym „Za toba przybywa"; `manekin
najemnicy` z listą; `manekin Brumb`; nagłówek manekina z datą
(„5 rzeczy  17.09 08:40"); `kronika` z wierszem „parowania: … szczesliwie N,
z trudem N"; `manekin najemnik` po `ocen najemnika` z pawężą na 6 slotach;
`(wl): najemnik/towarzysz zapamietany: Brumb (towarzysz)` raz; przy
ładowaniu „usunieto N wierszy najemnika/towarzysza"; po zabiciu orka
podpowiedź o spodniach najwyżej raz na pół godziny; głos zbrojmistrza po
`ocen` przedmiotu — wciąż niesprawdzony.

### Koniec sesji 19.09.2026 (pełnia, kwiat paproci, słoiki) — stan i pierwsze kroki następnej

Wszystko skomitowane (HEAD `020ef34`), 17 zestawów testów + smoke zielone
(88 triggerów, 51 aliasów, 2 keybindy). Repo nadal **bez zdalnego**.
Sesja szła równolegle z grą: użytkownik grał i podsyłał logi z kolejnych
nocy pełni, więc część rzeczy jest **potwierdzona w grze** tego samego dnia.
Po kolei:

1. `4c9250a` — analiza logów porannych (09:13, 09:56): kwiat paproci to
   `szukaj paprotki` (nie `szukaj kwiatu paproci`), kwiat przychodzi
   z paprotką osobną linią; korekta `data` do **krawędzi dnia** (stara
   wersja cofnęła zegar o dobę przez 5 min różnicy); zielnik łapie „Nie
   znajdujesz tego co chciales, lecz…" i linię kwiatu, słownik +Wanilia
   płaskolistna, +Kwiat paproci (`Osmunda regalis`), +Borowik szlachetny
   (ten sam wygląd co szatański → kolumna `takze`), liczba mnoga nazw
   (`mnoga`, `Z.formaMnoga`), skrót `zielnik [nr] = X`; **nowy moduł
   `modules/sloiki.lua`** (reguły gatunek → słoik, `sloiki auto wl`,
   `sloiki przesyp [co] z [A] do [B]`, licznik zapełnienia).
2. `4afc184` — „kiedy mam kolejne okno": `kalendarz okna`, segment
   `kwiat: …` w pasku, alarm 5 min przed / na start / przy zamknięciu.
3. `22bb90b` — **trzy noce pełni obaliły „od zachodu słońca do zachodu
   księżyca"**: noc 3 o 20:00–20:12 osiem paprotek bez kwiatu, kwiaty
   21:25→02:48, potem bez kwiatu przy księżycu jeszcze nisko nad zachodnim
   horyzontem. Okno = **21:00–02:45 czasu gry** (kwiat poza oknem poszerza,
   „paprotka bez kwiatu" zapisywana); klucze alarmów per noc; `K.hhmm`;
   leśne komunikaty słońca; `czas` podpowiada `kalendarz ustaw 20:00`;
   słoiki: `pewny`, minimum 600 g, przesunięcie liczników po schowaniu.

**Potwierdzone w grze (logi 11:29, 14:52, 15:11):** „data z gry … cofam
o 3 min (do konca dnia 112)"; „(zielnik) KWIAT PAPROCI!" ×~150; ręczna
nazwa „Kwiat Paproci" przejęła pisownię słownika po ocenie; „(kalendarz)
KWIAT PAPROCI: okno za 4min" i „OKNO TERAZ"; „pierwszy kwiat paproci tej
nocy o HH:MM"; „(sloiki) 1. sloik PELNY" (z błędną nauką pojemności —
naprawione). **Nie sprawdzone:** `sloiki auto wl` (użytkownik grał dalej
makrem `/slo;szukaj paprotki`), `sloiki przesyp`, `kalendarz okna`, segment
paska, `bez-kwiatu`, `sloikSchowany`, nowe zdania słońca.

**Fakty o grze z tej sesji:** kwiat paproci 10 g / 3 ml, 22 zł, ~85 %
paprotek w oknie; skup w Aer-morkir nie ma go w cenniku (prawdziwek 2 zł
44 s, borowik 81 s, paprotka 16 s); słoik ~66 ziół / ~680 g, limit wagowy;
sklep z ekwipunkiem: słoiki niebieskawy / czerwonawy / zielonkawy ~8 sr;
użytkownik ma 6 identycznych niebieskawych, ~150+ kwiatów wymieszanych
z paprotką w kilku słoikach; księżyc w pełni wschodzi co dobę później
(DOY 114: ~17:00); w lesie nocą ciemno („Panujacy mrok…", `/msfera`);
`ob ksiezyc` w gęstym lesie widzi tylko „korony drzew". Granica doby
19.09 ≈ 09:31–09:34 real. Następna pełnia: pon 21.09 ~17:30 – wt 01:30
(okna ~19:15–19:44, 21:15–21:44, 23:15–23:44, 01:15–01:30).

Pierwsze kroki następnej sesji:

1. **Logi z 20–21.09** — szukać: `(sloiki)` po `sloiki auto wl` (jeśli
   użytkownik włączył), wynik `sloiki przesyp …` **po poprawkach z nocy
   19/20.09** (sekcja 2p: czy „… PELNY - przyjal tylko N z M; K szt. wraca
   do 1. sloik" i zwrot zadziałał; czy `otworz czerwonawy sloik` przyjęte,
   jeśli kupił kolorowy), `bez-kwiatu` w `wl kalendarz`, „liczniki
   przesuniete", zdania słońca z lasu w `wl kalendarz` (licznik slonce),
   ramka pełni 21.09 z oknami 19:15…; `kalendarz okna` — czy linie mieszczą
   się w oknie. `wl zielnik` powinno pokazać „wykreslilem 2 dopelniaczy".
2. **Sortowanie kwiatów z 6 słoików** — użytkownik nie zrobił tego jeszcze
   (`sloiki przesyp kwiat paproci z 1 do 2` itd.); zaproponować słoik innego
   koloru i `zielnik auto nowe`.
3. Bez odpowiedzi (starsze): ocena przez ślepca, „Wez co?", korzenie (2l);
   przychód ze sprzedaży ziół, mapa wydajności szukania (2j); lista bossów
   z gry (2m); profil przy zamkniętym Mudlecie (`profil_wylacz_przejete.py`);
   push (repo bez zdalnego).

### Koniec sesji 16/17.09.2026 (Zbrojmistrz) — stan i pierwsze kroki następnej

Wszystko skomitowane (HEAD `6d46efa`), 15 zestawów testów + smoke zielone
(`unit, wspolne, ocen, surowe, zbrojownia, lup, wzorce, najemnik, walka,
podreczny, zielnik, plecak, bossowie, legendy, zbrojmistrz`). Repo nadal
**bez zdalnego** (push czeka na URL od użytkownika — patrz sekcja sesji
16.09 noc). Ta sesja, po kolei:

1. `b53e6e9` — **Zbrojmistrz** (2n): wiki o sprzęcie w repo (`wiedza/`),
   `wiedza/legendy.lua` (runy nazw, poświaty, 66 unikatów, typy broni,
   warstwy/sloty), `modules/zbrojmistrz.lua` (manekin z `i`, kronika ran,
   głos po `ocen`), karta `zb ?` z wiedzą, kowal pod `ctrl+\`, plecak
   z legendami. Potem `a5798ba`/`90cb409`: kowal z `wmzp`/`wmdp` i `/dob`.
2. `0f8fd0d` — logi 16/17.09 (2o): czas z sqlite to tablica (`wl.baza.czas`,
   naprawione też w Bossach), parowania z jakością, bufor zapisu kroniki,
   rada z remisem, manekin najemnika z `ocen najemnika`, imiona najemników
   trwałe (Brumb), mniej szumu po zabiciu. **Potwierdzone w grze** (log
   09:16): głos po `ocen plaszcz`, RADA tułów, czyszczenie 12 wierszy
   najemnika, „zapamietany: Brumb".
3. `c9e7f15` — **wielu najemników**: każdy z własnym manekinem, bieżący po
   imieniu z gry; `manekin najemnicy`, `manekin [imię]`.
4. `6d46efa` — urna/skrzynia gildii w kilku liniach → jeden rysunek; balon
   stojący w opisie lokacji uzbraja `ctrl+\` (Erebor).

**Fakty o grze z tej sesji:** postać walczy **oburącz** (długi widmowy miecz
dwuręczny), nie dwoma mieczami; na sobie: kaptur kolczy, tunika, lodowy
płaszcz, skórzany zdobiony pancerz (nieoceniony), grafitowe rękawiczki,
lśniące nowe buty — tułów bez przeszywki/lekkiej: **221 z 221 ciosów
przechodzi**. Nowy najemnik **Brumb** (mag powietrza, grawerowana ozdobna
mizerykordia, płomienista czarna pawęż); Gorzom wcześniej. `nalista` = Grunlu,
Elgir, Brumb, Krynnn, Rundar, Gorzom. Skrzynia gildii = „ofiarna potezna
urna" (28 zbroi, 30 broni, w tym legendy z wiki).

Pierwsze kroki następnej sesji:

1. **Logi po `reload` z HEAD `6d46efa`** — lista „Do sprawdzenia" w sekcji
   2o (urna jednym rysunkiem; `[ctrl+\] bilet i na balon` pod Ereborem;
   `(zbrojmistrz) manekin najemnika: Brumb (…)` raz; `kronika` z parowaniami;
   nagłówek manekina z datą; `manekin najemnicy`; kowal: czy gra przyjmuje
   `napraw wszystkie zbroje` / `naostrz wszystkie bronie` / `odbierz zbroje`).
2. **Rada dla gracza z kroniki:** tułów bez fizycznej warstwy — w katalogu
   są: błękitny lodowy aketon (przeszywka 6/14), długa ciężka kolczuga
   (lekka 7/14, z orka). Manekin to podpowiada; warto sprawdzić, czy
   użytkownik z tego skorzystał (kronika: % przechodzących na tułowiu).
3. Bez odpowiedzi (starsze): ocena przez ślepca, „Wez co?", korzenie (2l);
   przychód ze sprzedaży ziół, mapa wydajności szukania (2j); lista bossów
   z gry (2m); profil przy zamkniętym Mudlecie (`profil_wylacz_przejete.py`).

### Koniec sesji 16.09.2026 (wieczór–noc) — stan i pierwsze kroki następnej

Skomitowane (HEAD `8108510`), 14 zestawów testów zielonych (`unit, wspolne,
ocen, surowe, zbrojownia, lup, wzorce, najemnik, walka, podreczny, zielnik,
plecak, bossowie, smoke`). W tej sesji, po kolei:

1. `70ac69c` — cztery usterki z logów 16.09 (2l): źródełko „ze", reguła
   dwóch okazów, „ramiona" w pancerzu, ozdobniki obuchowe + sprzątanie
   katalogu. **Potwierdzone w grze** w logu 20:15–22:24 po `reload`.
2. `ad187eb` — trzecie brzmienie studni („Czerpiesz troche wody ze studni",
   plac w Impur-kir). Nie sprawdzone w grze.
3. `9e14728` — **Bossowie** (2m): słownik, dziennik zabić, alarm, karta na
   nowym motywie `W.tablica`. Nie sprawdzone w grze.
4. `8108510` — tabliczki kapitana: 60 przydomków, 8 dopasowanych, komendy
   `bossowie orchia` / `bossowie srodziemie`. Nie sprawdzone w grze.

**Równolegle w tym samym repo pracuje ktoś jeszcze** (druga sesja): na koniec
tej sesji w drzewie roboczym są **niezakomitowane** zmiany nie moje —
`modules/wiedza/ocen.lua` (`typBroni` z linii o chwycie), `modules/wiedza/
zbrojownia.lua` (`typBroni`, `sumaMin/Max`, `ochronaMin/Max` — rozrzut ocen
wg wiki), nowy `modules/wiedza/legendy.lua` (`wl.legendy` — wiedza o sprzęcie
z wiki) i katalog `wiedza/` (zrzut wiki). Nie ruszałem ich i nie commitowałem;
commity tej sesji dodają tylko własne pliki. **Następna sesja: najpierw
`git status` i `git log`** — sprawdzić, czy tamta praca została skomitowana,
i nie nadpisać jej.

**Push:** repo nie ma skonfigurowanego zdalnego (`git remote` puste, brak
`gh`) — patrz koniec tej sekcji, co z tym zrobiono.

Pierwsze kroki następnej sesji:

1. **Logi po `reload`** z 16.09 nocy / 17.09: `(boss) … zapisany w dzienniku`
   po zabiciu bossa ze słownika; ramka `(boss) …` przy wejściu do lokacji
   z bossem — jedna na walkę, żadnej przy zwykłych mobach; `bossowie` = 14
   wierszy; „Czerpiesz troche wody" → `narozkaz napij sie ze studni`.
2. **Nowi bossowie**: gdy użytkownik poda nazwę z walki i przydomek — wpis
   w `SPIS` (`przydomek` dokładnie jak w `PRZYDOMKI`, `przydomekPewny`).
   Sprawdzić też moje dopasowanie „Wladca Hobgoblinow z Zamku".
3. Profil przy zamkniętym Mudlecie (`profil_wylacz_przejete.py`) — nadal
   nie zrobione (Mudlet działał przez całą sesję).
4. Bez odpowiedzi: ocena przez ślepca, „Wez co?", przejście przez korzenie
   (2l), przychód ze sprzedaży ziół, mapa wydajności szukania (2j).

### Koniec sesji 15/16.09.2026 — stan i pierwsze kroki następnej

Wszystko skomitowane (HEAD `b54923c`), 13 zestawów testów zielonych
(`unit, wspolne, ocen, surowe, zbrojownia, lup, wzorce, najemnik, walka,
podreczny, zielnik, plecak, smoke`). Użytkownik po `reload` potwierdził plecak
(„wygląda super"); zielnik w grze załadowany (są `Database_wlzielnik*.db`),
oceny w logach jeszcze nie sprawdzone.

1. **Profil przy zamkniętym Mudlecie:** `python tools/profil_wylacz_przejete.py
   plan` → `zapisz` → `python tools/odswiez_kolizje.py zapisz`.
2. **Nowe logi** — listy „Do sprawdzenia" w sekcjach 2j i 2k.
3. **Propozycje bez decyzji:** przychód ze sprzedaży ziół; mapa wydajności
   szukania.
