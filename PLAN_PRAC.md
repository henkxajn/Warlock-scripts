# Plan prac

Dokument roboczy — aktualizowany na bieżąco. Tu jest odpowiedź na pytanie
„gdzie jesteśmy i co dalej".

---

## Kolejność i status

| # | Krok | Status |
|---|---|---|
| **0** | **Porządki: usunięcie duplikatów + drobne błędy** | ▶ **w toku** |
| 1 | Kalendarz — pilot przeprowadzki do plików | zbieram logi |
| 2 | Fundament wiedzy + logger lootu i zbrojownia | zbieram logi |
| 3 | Bestiariusz | czeka |
| 4 | Pomocnik alchemika | czeka |
| 5 | Boty: zielarz, łazik, górnik | czeka na opis |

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

- **`trim` istnieje w 10 kopiach**, `stripAngleTags` w 7, `cleanLine`/`normPL`/
  `stripAnsi` po 3 — i **nie są identyczne**. `trim` w `pojemniki` ma
  zabezpieczenie `s = s or ""`, w `zielnik_nowy`, `lazik` i `jubiler` nie ma.
  To samo wywołanie w jednym skrypcie działa, w trzech innych wywala błąd.
  → wspólny moduł narzędziowy.
- **Trwałość danych na 4 sposoby**: JSON przez `io.open` (Zielnik),
  `table.save` (Górnik), `getVar`/`setVar` (licznik pogrzebów), własna
  implementacja (Kalendarz). → jedna warstwa zapisu.
- **Skrypty nie sprzątają swoich triggerów**: łazik tworzy 15, ubija 2.
  Po kilku przeładowaniach masz kilkanaście triggerów robiących to samo.
  → wszystko przez `wl.remember`.

Baza: **sqlite Mudleta** (`db:create`/`db:add`/`db:fetch`). Paczka
`warlock_scripts` już z niej korzysta — stąd `Database_*.db` w profilu.
Nie wymyślamy nowego mechanizmu.

---

# KROK 0 — porządki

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

## 0b. Drobne usterki — czekam na Twoje decyzje

Pięć rzeczy, które psują coś **teraz**. Trzy wymagają Twojej decyzji.
Każdą poprawkę odzwierciedlam też w repo, żeby nie wróciła przy przeprowadzce.

| # | Co | Decyzja |
|---|---|---|
| B1 | Alias `/wor` istnieje **dwa razy**, identyczny (`wor` i `dob/wor`) — woreczek otwiera się i zamyka dwukrotnie | usunąć ten w `dob/`? |
| B2 | **Ctrl+1** robi dwie rzeczy naraz: `zaslona` → `przejdz za gorzoma` **i** `z1` → `/z 1`. To samo **Ctrl+2** | który zostaje? |
| B3 | Dwa aktywne triggery `kosztownosci` — po każdym zabiciu lecą **obie** sekwencje komend | zostawić ten dłuższy (z `/zsk`)? |
| B4 | `modlitwa gotowa` i `sfera czar` to **identyczny** trigger (ten sam wzorzec, ten sam kod) | usunąć `sfera czar`? |
| B5 | Alias `/resetritual` ma `alias_reset_ritual()` w polu *command* zamiast w skrypcie → wysyła ten tekst do gry jako komendę | przenieść do skryptu? |

Reszta uwag (B6–B9, C1–C4) jest w `MIGRACJA-UWAGI.md` — poprawimy je przy
przeprowadzce gałęzi `user` do plików, żeby nie klikać dwa razy.

---

# KROK 1 — Kalendarz (pilot przeprowadzki)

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

Trzy warstwy, budowane raz i używane przez kroki 2–4:

1. **Narzędzia** — jeden `trim`, `stripAnsi`, `cleanLine`, normalizacja
   polskich znaków. Koniec z 10 kopiami.
2. **Zapis** — warstwa nad `db:` Mudleta: zapisz rekord, znajdź, wypisz.
3. **Przechwytywanie bloków** — wiele komunikatów w Warlocku to kilka linii
   (opis przedmiotu, opis moba, receptura). Potrzebny mechanizm „zbieraj
   od linii X do linii Y, potem przetwórz".

Na tym: logger lootu (co wypadło, gdzie, z czego) i zbrojownia (wynik `ocen`
zapisany jako opisy, nie liczby — tak jak podaje gra).

### Czego potrzebuję (możesz zbierać już teraz)

- **`ocen` dla broni** — kilka sztuk różnej jakości, cały output
- **`ocen` dla zbroi** — j.w.
- **zabicie + loot** — cała sekwencja, od komunikatu o śmierci moba po to,
  co wypada i co podnosisz
- **loot najemnika** — jak wygląda komunikat, gdy to *on* coś podnosi
- **`ob <mob>`** — opis moba: zwykłego i bossa (to już zaliczka na krok 3)

Wklejaj **surowo**, całymi liniami, bez poprawiania — wzorce muszą pasować
co do znaku. Jeśli linia ma kolory, to nie przeszkadza.

---

# KROK 5 — boty (zielarz, łazik, górnik)

Czeka na Twój opis, co konkretnie działa źle. Z tego, co już widzę:
łazik tworzy 15 triggerów/aliasów, a ubija 2 — po kilku przeładowaniach
działa kilkanaście kopii tego samego. To jeden z podejrzanych.
