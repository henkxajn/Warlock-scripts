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

## 0a. Usunięcie zdublowanego zestawu

Folder `2026-02-21#20-32-00` powstał przy imporcie profilu do Mudleta. Zawiera
kopię **bajt w bajt** rzeczy, które już były w profilu — plus Twoje własne
rzeczy, których nie ma nigdzie indziej. Obie kopie są aktywne, więc wszystko
odpala się podwójnie.

Usuwamy **11 podfolderów** (275 elementów). Wszystko, co unikalne, zostaje.

### Sprawdzian PRZED (żeby zobaczyć różnicę)

Wpisz w grze:

```
lua echo(exists("zgony", "trigger"))
```

Powinno pokazać **2**. Po sprzątaniu ma pokazać **1**.

To samo dla aliasów:

```
lua echo(exists("help", "alias"))
```

Też **2** → potem **1**.

### Kopia bezpieczeństwa

Zamknij Mudleta i skopiuj katalog
`C:\Users\Komputer\.config\mudlet\profiles\Warlock` np. jako `Warlock-kopia`.
Potem uruchom Mudleta z powrotem.

### ⚠ Jedna rzecz, na którą musisz uważać

W każdej sekcji jest folder `warlock_scripts` **na górze listy** (ten zostaje!)
i drugi **wewnątrz** `2026-02-21#20-32-00` (ten usuwamy). Nazywają się tak samo.

```
Triggers
├── warlock_scripts          ← ZOSTAJE (nie ruszaj!)
├── kosztownosci
└── 2026-02-21#20-32-00      ← ZOSTAJE (nie ruszaj całego!)
    ├── warlock_scripts      ← TO USUWAMY (jest wcięte, pod folderem z datą)
    ├── kosztownosci
    ├── wesparcie
    └── ... (reszta zostaje)
```

Rozpoznasz właściwy po tym, że jest **wcięty pod folderem z datą**.
Folder z datą musi być rozwinięty (kliknij strzałkę/trójkącik obok niego).

### Co usunąć — sekcja po sekcji

Otwórz **Alt+E**. Dla każdego punktu: kliknij pozycję na liście po lewej,
potem przycisk **Delete Item** na górnym pasku.

**Ctrl+1 — Triggers** — rozwiń `2026-02-21#20-32-00`, usuń w środku:

- [ ] `warlock_scripts` (170 elementów)

**Ctrl+2 — Aliases** — rozwiń `2026-02-21#20-32-00`, usuń w środku:

- [ ] `echo` (4)
- [ ] `run-lua-code` (1)
- [ ] `enable-accessibility` (2)
- [ ] `deleteOldProfiles` (1)
- [ ] `warlock_scripts` (49)

**Ctrl+3 — Scripts** — rozwiń `2026-02-21#20-32-00`, usuń w środku:

- [ ] `gui-drop` (6)
- [ ] `deleteOldProfiles` (1)
- [ ] `warlock_scripts` (1)
- [ ] `WarlockScriptsInstaller` (1)

**Ctrl+5 — Keys** — rozwiń `2026-02-21#20-32-00`, usuń w środku:

- [ ] `warlock_scripts` (39)

### Zapisz i sprawdź

1. **Ctrl+Shift+S** (Save Profile).
2. W grze: `lua echo(exists("zgony", "trigger"))` → ma być **1**.
3. W grze: `lua echo(exists("help", "alias"))` → ma być **1**.
4. Wpisz `/pomoc` — pomoc ma się wypisać **raz**, nie dwa razy.

### Czego NIE usuwać

Te rzeczy istnieją **tylko** w folderze z datą — to Twoje własne skrypty:

- **Triggers:** kosztownosci, kosztownosci2, wesparcie, pogrzebki,
  modlitwa gotowa, sfera czar, niewielkie rana, unik, zauwazalna rana,
  spora rane, masakra / śmierć, spece, swietlista lanca,
  leczenie najma kolory, spodnie, lowca, ziola,
  wykonujesz inna czynnosc, w ciele nie ma, Znalazles, start oceny,
  koniec oceny, zbieraj linie
- **Aliases:** 50 pozycji (balon, sloik, wor, dob, tab, lowiectwo,
  skladniki do sakwy, czas, kosci, wez rudy…)
- **Scripts:** licznik pogrzebow, efekty/, Geyser, TabletPanel v13/v14/v15,
  Zielnik (4 wersje), Lazik zielarz (2 wersje), Pojemniki, Zielnik nowy,
  Jubiler, Kalendarz najnowszy, Gornik
- **Keys:** z1–z5, mieso i skory do/z plecaka, gzabij wszystkich, kowal,
  symbole, oceniaj, plecak, medytuj, jedzenie i picie, zlecenia,
  narozkaz przejdz przed indre, przejdz przed najemnika

---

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
