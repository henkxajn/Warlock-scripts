# Uwagi z migracji — do Twojej decyzji

**Niczego tutaj nie poprawiłem.** Kod i wzorce w `modules/legacy/` są przepisane
1:1 z `legacy/stary-setup.xml`. Poniżej lista rzeczy, które wyszły przy okazji —
w formacie: *co / gdzie / dlaczego / propozycja*. Czekam na Twoją decyzję przy
każdym punkcie.

Punkty **A1–A3** są strukturalne i trzeba je rozstrzygnąć przed włączeniem
czegokolwiek w `modules/legacy/manifest.lua`. Reszta to zwykłe usterki.

---

## A. Rzeczy strukturalne

### A1. Cały zestaw jest w profilu Mudleta zduplikowany — wszystko odpala się dwa razy

**Co.** W profilu istnieje folder `2026-02-21#20-32-00` (w triggerach, aliasach,
skryptach i keybindach). Zawiera **kopię bajt-w-bajt** wszystkiego, co leży poza
nim, plus rzeczy, które są tylko tam.

**Gdzie.** 275 zduplikowanych elementów: 170 triggerów, 57 aliasów, 39
keybindów, 9 skryptów. Zdublowane gałęzie: `warlock_scripts`, `echo`,
`run-lua-code`, `deleteOldProfiles`, `enable-accessibility`, `gui-drop`,
`WarlockScriptsInstaller`. Porównanie kanoniczne: identyczne co do bajtu
(sprawdzone `tools/migrate.py`, sekcja wykrywania duplikatów).

**Dlaczego to problem.** Taki folder z datą Mudlet tworzy przy imporcie profilu
(Alt+E → Import). Obie kopie są **aktywne**, a Mudlet nie zatrzymuje się na
pierwszym trafieniu między osobnymi triggerami ani aliasami — odpalają się
wszystkie pasujące. Czyli: każdy trigger z `warlock_scripts` liczy/koloruje
dwa razy, a każdy alias wysyła swoją komendę **dwukrotnie**.

**Co zrobiłem.** W repo każdy element występuje **raz**. Pominięte kopie są
wypisane w `MIGRACJA-RAPORT.md`. Nic nie zginęło — 111 rzeczy, które istnieją
tylko w folderze z datą (Twoje własne triggery, aliasy, keybindy i skrypty),
jest w gałęzi `user`.

**Propozycja.** W Mudlecie (Alt+E) usunąć z folderu `2026-02-21#20-32-00`
te siedem podfolderów-duplikatów, zostawiając w nim resztę. To jedyny punkt
z tej listy, który realnie zmienia zachowanie gry na Twoją korzyść od razu.
Powiedz, czy mam przygotować dokładną listę klików — sam w profilu nic nie ruszam.

---

### A2. `warlock_scripts` to paczka zewnętrzna z własnym auto-updaterem

**Co.** Gałąź `warlock_scripts` (170 triggerów, 49 aliasów, 39 keybindów,
skrypt `init`) to nie Twój kod, tylko paczka **WarlockMud/mudlet-scripts
v2.1.19** z GitHuba.

**Gdzie.** Kod Lua leży na dysku w
`~/.config/mudlet/profiles/Warlock/warlock_scripts/`, a jedyny skrypt w
Mudlecie to `init` o treści `require("warlock_scripts")`. Triggery i aliasy
w tej gałęzi to cienkie bindingi — np. alias `/runy` ma w sobie tylko
`alias_runy_func()`, a cała logika jest w plikach paczki.

**Dlaczego to problem.** Przepisanie tej gałęzi do repo i włączenie jej =
rozwidlenie paczki. Alias `/aktualizuj_skrypty` (i instalator) i tak nadpisze
wersję w Mudlecie przy kolejnej aktualizacji, więc repo zacznie się rozjeżdżać
z upstreamem. Do tego same bindingi bez plików paczki na dysku i tak nic nie robią.

**Propozycja.** Zostawić paczkę zainstalowaną w Mudlecie i trzymać
`warlock_scripts = false` w manifeście. Przepisana wersja 1:1 leży w repo na
wypadek, gdybyś kiedyś chciał się od upstreamu odciąć — wtedy trzeba będzie
odinstalować paczkę z Mudleta, a `require("warlock_scripts")` przenieść do
`init.lua`.

---

### A3. Pięć gałęzi to paczki dostarczane razem z Mudletem

**Co.** `echo`, `run-lua-code`, `deleteOldProfiles`, `enable-accessibility`,
`gui-drop` — 8 aliasów i 7 skryptów.

**Dlaczego.** Mudlet instaluje je sam w każdym profilu (są w
`Mudlet/app-4.19.1/mudlet-lua/lua/`). Rejestrowanie ich drugi raz z repo nie ma sensu.

**Propozycja.** `mudlet_builtin = false` na stałe. Są w repo tylko po to, żeby
migracja była kompletna i żeby nie było wątpliwości, że czegoś nie pominąłem.

---

## B. Usterki w Twoich własnych rzeczach

> **B1–B5 są rozstrzygnięte** (11.09.2026) — decyzje przy każdym punkcie niżej,
> lista klików w `PLAN_PRAC.md`, krok 0b. **B6–B9 nadal czekają.**

### B1. Alias `/wor` zdefiniowany dwa razy, identycznie

**Gdzie.** `modules/legacy/user/aliasy/_glowne.lua:32` (`/2026-02-21#20-32-00/wor`)
oraz `modules/legacy/user/aliasy/dob.lua:14` (`/2026-02-21#20-32-00/dob/wor`).
Oba aktywne, oba `^/wor$`, oba z komendą
`otworz woreczek;wloz ziola do woreczka;zamknij woreczek`.

**Dlaczego.** Mudlet odpala wszystkie pasujące aliasy → woreczek otwiera się
i zamyka dwa razy przy każdym `/wor`.

**Propozycja.** Skasować ten w `dob/` (siedzi jako dziecko aliasu `/dob`, co
wygląda na przypadek przy przeciąganiu w edytorze).

> **DECYZJA (11.09.2026): tak — ten w `dob/` znika.** W profilu wyłączany przez
> Deactivate (patrz `PLAN_PRAC.md`, krok 0b). Przy przeprowadzce gałęzi `user`
> do plików **nie przenosić** wpisu z `modules/legacy/user/aliasy/dob.lua:14`.

### B2. Ctrl+1 i Ctrl+2 mają po dwa różne keybindy

**Gdzie.** `modules/legacy/user/keys/_glowne.lua`:
- Ctrl+1: `/zaslona` → `przejdz za gorzoma` **oraz** `/2026-02-21#20-32-00/z1` → `/z 1`
- Ctrl+2: `/zaslona off` → `przejdz do przodu` **oraz** `/2026-02-21#20-32-00/z2` → `/z 2`

**Dlaczego.** Jedno naciśnięcie wysyła obie komendy naraz.

**Propozycja.** Zdecyduj, który zestaw zostaje. Sama funkcja wykrywania takich
kolizji jest już w rdzeniu — `wl konflikty` wypisze je w grze.

> **DECYZJA (11.09.2026): zostaje `zaslona` / `zaslona off`.** `z1` i `z2`
> wyłączone, `z3`–`z5` bez zmian. Przy przeprowadzce **nie przenosić** `z1`
> i `z2` z `modules/legacy/user/keys/_glowne.lua`.
>
> Warto wiedzieć: `z1`–`z5` to komplet (Ctrl+1…Ctrl+5 → `/z 1`…`/z 5`), więc ta
> decyzja robi w nim dziurę na szeregach 1 i 2. Wariant bez strat — przenieść
> `zasłonę` na Ctrl+6 / Ctrl+7 (sprawdzone: wolne w obu zestawach; numpadowe 6/7
> z paczki mają inny modyfikator).

### B3. Dwa aktywne triggery `kosztownosci` z różnymi komendami

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:14` i `:26`.
- `/kosztownosci` — wzorce `Zabiles`, `zabil`; komenda `wez kosztownosci z ciala`
- `/2026-02-21#20-32-00/kosztownosci` — 13 wzorców; komenda
  `wez kosztownosci z ciala;wloz monety do plecaka;wloz symbole do plecaka;wez kosztownosci;/zsk`

**Dlaczego.** Wzorzec `zabil` (substring) w pierwszym łapie praktycznie każdą
linię o zabiciu, więc po każdym zabiciu lecą **obie** sekwencje komend —
`wez kosztownosci z ciala` idzie dwa razy.

**Propozycja.** Zostawić ten dłuższy, skasować `/kosztownosci`.

> **DECYZJA (11.09.2026): tak.** Zostaje ten z 13 wzorcami i `/zsk`; krótszy
> `/kosztownosci` (ten leżący luzem na górze listy triggerów) wyłączony.
> Przy przeprowadzce **nie przenosić** `_glowne.lua:14`.

### B4. `modlitwa gotowa` i `sfera czar` to ten sam trigger

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:93` i `:107`.
Identyczny wzorzec i identyczny kod (kolorowanie na fiolet). Oba aktywne.

**Dlaczego.** Kolorowanie wykonuje się dwa razy — efekt ten sam, ale to martwy
narzut i mylące przy szukaniu.

**Propozycja.** Skasować jeden (chyba `sfera czar` — nazwa nie pasuje do treści).

> **DECYZJA (11.09.2026): znika `sfera czar`.** Przy przeprowadzce
> **nie przenosić** `_glowne.lua:107`.

### B5. `zsk reset` — wywołanie Lua wpisane w pole *command*

**Gdzie.** `modules/legacy/user/aliasy/_glowne.lua:214` — alias `^/resetritual$`
ma `command = "alias_reset_ritual()"` i **pusty** skrypt.

**Dlaczego.** Pole *command* Mudlet wysyła do gry jako tekst. Czyli `/resetritual`
wysyła do MUD-a dosłownie `alias_reset_ritual()` zamiast wywołać funkcję.
Dla porównania sąsiedni alias `^/ritual$` ma `alias_ritual()` poprawnie w skrypcie.

**Propozycja.** Przenieść `alias_reset_ritual()` z `command` do `code`.

> **DECYZJA (11.09.2026): tak, przenieść.** W profilu: wyciąć tekst z pola
> *command*, wkleić do okna skryptu (tak, jak ma to zrobione sąsiedni
> `^/ritual$`). Przy przeprowadzce wpis w `_glowne.lua:214` ma mieć puste
> `command` i `code = function() alias_reset_ritual() end`.
> Sprawdzone: funkcja faktycznie istnieje —
> `modules/legacy/user/scripts/licznik_pogrzebow.lua:131`.

### B6. `leczenie najma kolory` — błąd składni Lua w oryginale

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:399`, trigger
`/2026-02-21#20-32-00/leczenie najma kolory`. Feralny fragment:

```lua
setFgColor(r,  setFgColor(r, g, b)
resetFormat()
```

Niedomknięty nawias po pierwszym `setFgColor(r,` oraz brak `end` domykającego
`if matched then`.

**Dlaczego.** Ten trigger jest **wyłączony** (`isActive=no`), więc dziś nic nie psuje —
ale gdybyś go włączył, Mudlet odrzuci go przy kompilacji. Kod jest w repo
zachowany 1:1 w polu `brokenCode`; runtime zgłosi błąd przy próbie rejestracji,
dokładnie tak jak Mudlet, i nie wywali całego pliku modułu.

**Propozycja.** Docelowo pewnie: `setFgColor(r, g, b)` + `end` przed
`resetFormat()`. Ale nie zgaduję intencji — powiedz, czy poprawiam.

### B7. `kosztownosci` — ten sam wzorzec dwa razy, drugi martwy

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:37-38` — `najemnik zabil`
raz jako *substring*, zaraz potem jako *regex*.

**Dlaczego.** Mudlet w triggerze nie-multiline przerywa na pierwszym pasującym
wzorcu, więc wersja *regex* nigdy nie zadziała.

**Propozycja.** Skasować drugą. Czysta kosmetyka, zero zmiany zachowania.

### B8. Aliasy bez zakotwiczenia końca

**Gdzie.** `^/wsmzp`, `^/nns`, `^/dosloika`, `^/wbdw`, `^/wrdw`
(`modules/legacy/user/aliasy/_glowne.lua`).

**Dlaczego.** Bez `$` alias łapie też dłuższe komendy — `/nns` zadziała
na `/nnstan`, `/wbdw` na `/wbdwxyz`. Dziś nic się o to nie ociera, ale przy
dokładaniu nowych aliasów łatwo o niespodziankę.

**Propozycja.** Dopisać `$`. Do decyzji — zostawiam jak jest.

### B9. `swietlista lanca` — bardzo ogólny wzorzec

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:260`, pierwszy wzorzec to
substring `lanca`.

**Dlaczego.** Złapie każdą linię ze słowem „lanca" w środku (również w odmianach
typu „lancach"), nie tylko czar. Nie wiem, czy to zamierzone.

**Propozycja.** Zawęzić, jeśli łapie za dużo. Tylko sygnalizuję.

---

## B′. Usterki zobaczone w logu z gry (11.09.2026) — potwierdzone objawem

Poniższe pozycje różnią się od B1–B9 tym, że nie są wnioskiem z czytania kodu,
tylko mają **widoczny skutek w logu z rozgrywki**
(`profiles/Warlock/log/2026-09-11#20-20-56.txt`, 16 123 linie, ok. 2 godziny gry).
Numery linii poniżej to linie **fizyczne** tego pliku.

### B10. Przelicznik srebra w `jubiler.lua` jest dziesięciokrotnie za duży

**Gdzie.** `modules/legacy/user/scripts/jubiler.lua:72` — `COPPER_PER_SILVER = 250`.
Stąd trafił też do naszego `modules/wiedza/ocen.lua:61`.

**Dlaczego to błąd.** Gra mówi, że 1 srebrna = **25** miedziaków. Dwa niezależne
rachunki z logu:

- cennik „Pieczony udziec za jedyne 99 miedziakow", zapłata „3 srebrne
  i 24 miedziane monety" → 3 × 25 + 24 = 99;
- cennik „Rogalik 55 miedziakow", zakup dziesięciu za „22 srebrne monety"
  → 10 × 55 = 550 = 22 × 25.

Dodatkowo w całym logu **żadna reszta miedziana nie sięga 25** (maksimum 24,
przy 17 różnych kwotach) — gdyby podstawą było 250, reszty dochodziłyby do 249.

**Czego NIE ruszyłem i dlaczego.** Dziś system jest wewnętrznie spójny: wyceny
i próg `wl.zbrojownia.progi.wartosc` liczą się **tą samą stałą**. Zmiana samego
przelicznika na 25 uczyniłaby próg dziesięciokrotnie ostrzejszym. Poprawka musi
być **podwójna i wykonana jednym ruchem**: `ocen.lua:61` → 25 **oraz**
`zbrojownia.lua` `progi.wartosc` → 10 000. A ponieważ stała pochodzi z Twojego
skryptu, ta sama pomyłka siedzi w `/naplatyne`, `/nazloto`, `/nasrebro`
i `/namiedz` — czyli w kalkulatorze, którego używasz przy sprzedaży.

**Propozycja.** Poprawić w obu miejscach naraz. Czekam na Twoją decyzję.

### B11. Trigger `Znalazles` strzela `ocen ziolo` w opisy lokacji

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua`, trigger `Znalazles`,
wzorzec `^Znajdujesz (.+)\.$`.

**Objaw w logu.** Wzorzec łapie także zdanie `Znajdujesz **się** w ciasnym
korytarzu…`, więc po każdym takim opisie lokacji trigger wysyła `ocen` z bezsensownym
argumentem, a gra odpowiada `Co chcesz ocenic?`. Korelacja 5 na 5 (linie fizyczne
2253, 4322, 9547, 9639, 9652).

**Dlaczego to boli.** Ten trigger **wysyła komendę**, więc marnuje takt i dokłada
kolejny doklejony prompt `> ` do następnej linii — a to psuje kotwiczenie wzorców
wszystkim pozostałym skryptom.

**Propozycja.** Zawęzić do `^[> ]*Znajdujesz (?!sie\b)(.+)\.$`.

### B12. `swietlista lanca` — wzorzec i kod sprawdzają dwie różne formy

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua`, trigger `swietlista lanca`
(uzupełnienie B9).

**Objaw w logu.** We wzorcach stoi „Wyciagasz reke nad zranion**ym miejscem**",
a kod sprawdza „wyciagasz reke nad zranion**e miejsce**" — dwie formy, które
nigdy nie stoją w jednej linii. Skutek widać: wszystkie 9 uleczeń gracza dostało
prefiks `+`, a wszystkie **31 uleczeń Gorzoma — żadnego**.

Druga niezgodność: rozpoznanie „to dotyczy najemnika" szuka słowa `najemnik`,
a gra pisze imię („Gorzoma"). Słowo `najemnik` pada w całym logu 3 razy i zawsze
w linii o postępach — samo poprawienie wzorca nie wystarczy.

Osobno: prefiks `~` nie pojawia się w logu **ani razu**, bo gałęzie uniku lancy
stoją w łańcuchu `elseif` **za** gałęzią startu, a Warlock wysyła start i wynik
lancy w jednej linii.

**Propozycja.** Poprawić przy przeprowadzce gałęzi `user` do plików — to trzy
zmiany w jednym triggerze i lepiej zrobić je razem.

### B13. Trigger `wesparcie` jest aktywny, wysyła komendę, a jego wzorce są martwe

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:66-76`, `command = "we"`,
wzorce substring `Nemeyeth atakuje` i `Ghaashnaak atakuje`.

**Objaw.** `grep -c 'Nemeyeth\|Ghaashnaak'` na logu: **0**. Trigger wysyła komendę
do gry, więc nie jest obserwatorem, a odnosi się do postaci, których w tej sesji
nie ma. Kandydat do wyłączenia razem z B11.

### B14. `kosztownosci` dokleja `/zsk` i pali ciała, zanim się rozłożą

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua`, trigger `kosztownosci`
(ten, który został po B3).

**Objaw.** Sekwencja po zabiciu kończy się rytuałem pogrzebowym. Gdy rytuał się
uda, ciało znika — a komunikat `Cialo X rozklada sie, … w postaci …`, z którego
zbrojownia bierze **pełny spis wyposażenia moba**, nie pada nigdy. W logu:
73 zabicia, tylko **11 rozkładów**.

Do tego 61 z 73 prób rytuału odbiło się o `Jestes zbyt wyczerpany by tak szybko
przeprowadzic kolejny rytual pogrzebowy.` (84% komend w próżnię) — wraz z 115×
`Wez co?` i 113× `Wloz co do czego?` to główne źródło szumu i doklejanych
promptów w całej sesji.

**Propozycja.** Nie ruszam, bo to Twoja decyzja rozgrywkowa (pogrzeby dają
postępy). Ale gdy będziesz chciał złapać ekwipunek bossa — przed walką odłącz
`/zsk` z tej sekwencji, inaczej ciało spłonie przed rozkładem.

### B15. Nazwy dwóch keybindów są zamienione względem komend

**Objaw.** `Ctrl+,` nazywa się „przejdź przed Indrę", a wysyła „przejdź za
najemnika". Kosmetyka, ale myli przy każdej edycji w Mudlecie.

### B16. `modlitwa gotowa` i `sfera czar` czekają na komunikat, którego nie ma

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:94` i `:108`.

**Objaw.** Oba triggery są aktywne, mają **ten sam** regex, ten sam
`selectString` i ten sam `setFgColor(204, 102, 255)`. Oba czekają na frazę
„…do modlitwy leczenie **lekkich** ran".

Zmierzone w logu z 11.09.2026:

| fraza | wystąpień |
|---|---|
| `leczenie lekkich ran` | **0** |
| `leczenie ciezkich ran` | **40** |
| `swietlista lanca` | 162 |
| `aura zycia` | 1 |

Czyli: nie zapomniałeś o cooldownie leczenia — napisałeś na niego dwa triggery
i chybiłeś o jedno słowo. Osobno: jeden z tych dwóch jest zbędny niezależnie od
poprawki, a nazwa `sfera czar` sugeruje, że miał robić coś zupełnie innego
i został nadpisany przez kopiuj-wklej.

**Propozycja.** Poprawić przymiotnik w jednym z nich, drugi wyłączyć.
Najtańsza poprawka z całej tej listy.

**Co już działa mimo tego:** nasz `modules/alarmy.lua` koloruje gotowość
wszystkich modlitw **poza lancą** (39 zapaleń w tamtej sesji) na zielono. Gdy
poprawisz te triggery, obie rzeczy zaczną dotykać tej samej linii — wtedy warto
wyłączyć nasz alarm `modlitwa-gotowa` komendą `wl alarmy modlitwa-gotowa`
albo odpuścić poprawkę tutaj.

### B17. `swietlista lanca` — trzecia, największa martwa gałąź

**Gdzie.** `modules/legacy/user/triggery/_glowne.lua:356` — warunek
`or has("delikatnym gestem rak posylasz") then`, nadający prefiks `^`.

**Objaw.** Zdanie `Delikatnym gestem rak posylasz go w strone <mob>.` to ostatnia
linia **każdego** rzutu świetlistą lancą. W logu z 11.09.2026 pada **170 razy**
i **ani razu** nie dostaje prefiksu — bo w liście wzorców tego triggera nie ma
żadnego substringu, który by ją złapał (słowo „lanca" w niej nie występuje,
zdanie kończy się nazwą moba). Kod na tę linię czeka, a linia do niego nie
dociera.

To uzupełnienie B12: gałęzi martwych jest **trzy**, a ta jedna jest większa niż
dwie pozostałe razem (170 linii przeciw 12 + 38).

**Propozycja.** Dopisać substring `Delikatnym gestem rak posylasz` do wzorców
tego triggera — razem z poprawkami z B12, żeby nie ruszać go dwa razy.

### B18. Bicie gołymi pięśćmi wygląda jak zwykłe spudłowanie

**Gdzie.** Paczka `warlock_scripts`, trigger `walka/bez_obrazen/pudlo` (aktywny,
`modules/legacy/warlock_scripts/triggery/warlock_walka.lua:227`); implementacja
w `profiles/Warlock/warlock_scripts/triggers/walka.lua:224`.

**Objaw.** Funkcja rozgałęzia się na `if matches[3] == "ciebie"`. Gdy celem
jesteś Ty — fraza „nie udaje sie trafic" dostaje **PaleGreen**. W każdym innym
przypadku — a więc i wtedy, gdy pudłuje **Twój najemnik** — dostaje **gold**.

Tą samą frazą gra opisuje bicie **gołymi pięśćmi**, czyli jedyny powtarzalny
sygnał, że komuś pękła broń i walczy bez niej. W logu z 11.09.2026 obie takie
linie (7141, 7155) padły w oknie 30 linii po pęknięciu szabli Gorzoma
i wyglądały dokładnie jak setki zwykłych spudłowań w tej samej sesji.

**Sprostowanie.** Wcześniej zapisałem tu, że te linie są malowane na PaleGreen.
To nieprawda: PaleGreen dostają wyłącznie pudła wymierzone w Ciebie. Linie
o najemniku idą gałęzią `else`, czyli na złoto. Wniosek się nie zmienia — alarm
o rozbrojeniu nie ma własnego koloru — ale mechanizm jest inny.

**Co już zrobione:** nasz `modules/alarmy.lua` (wpis `piesci`) koloruje **całą
linię** na czerwono przez `selectCurrentLine`. Paczka koloruje tylko dwa
fragmenty w jej środku, więc po obu triggerach linia będzie czerwona z dwoma
złotymi wtrętami — czytelna niezależnie od kolejności odpalenia.

**Propozycja.** Nic nie robić po naszej stronie. Gdybyś chciał to zgłosić
upstreamowi, to razem z punktami C1–C4 — paczka ma auto-updater, więc lokalna
zmiana i tak zostałaby nadpisana.

---

### B19. „Lazik zielarz 2B": w grze działa jego WYŁĄCZONA kopia, woreczek, alias na każdy kierunek

**Gdzie.** `modules/legacy/user/scripts/lazik_zielarz_2b.lua` (v2.9a,
`isActive="yes"`) i `lazik_zielarz_2.lua` (v2.9, `isActive="no"`) — oba
w folderze `2026-02-21#20-32-00`.

**Objaw.** W **każdej** z 19 sesji od 12.09 log zaczyna się dwoma liniami:
`[LAZIK] v2.9a zaladowany.` i zaraz `[LAZIK] v2.9 zaladowany.` — Mudlet
wykonuje kod skryptu przy ładowaniu profilu niezależnie od `isActive`
(flaga wyłącza tylko event handlery; patrz PLAN_PRAC 205–211). Oba skrypty
piszą do **jednej** globalnej tabeli `Lazik = Lazik or {}`; v2.9 ładuje się
drugi, nadpisuje funkcje i ubija aliasy 2B swoim `killInstalled()`. Skutek:
w grze działał v2.9, w którym „FIX" z 2B (osobne komendy słoika) nie istnieje,
a `Lazik.cmdBagOpen = Lazik.cmdBagOpen or "otworz sloik"` nigdy nie nadpisze
wcześniejszej wartości `"otworz woreczek"`. Dowód: 28 × `zamknij woreczek`
w logach, wszystkie z odpowiedzią `Zamknij co?`; `otworz sloik` od łazika
— 0 razy.

Do tego, niezależnie od wersji:

- alias `^(n|s|e|w|ne|nw|se|sw|u|d)$` przechwytuje **każdy** kierunek
  wpisany przez gracza, także gdy łazik nie działa, i robi `send(dir)`
  (podwójne echo `e` / `e` w 22 logach, ~110 razy);
- trigger `wyj` (substring bez kotwicy) odpala na 13 736 liniach
  (`Wyjmujesz…`, `Nie widzisz zadnego wyjscia…`), a wyjścia bierze tylko
  z linii z dwukropkiem — form „Wedrujac po gorach…", „Zdaje ci sie…"
  nie zna; w dzikim terenie gra w ogóle nie pisze linii wyjść (428 z 11 808
  ruchów) i łazik szukał z pustą listą;
- na >2 wyjściach i na 1 wyjściu staje („Czekam na Twój kierunek"), bez
  pamięci mapy, bez cofania;
- brak reakcji na walkę, pełny słoik, zmęczenie; `killTimer` z liczbą.

**Co już zrobione.** `modules/lazik.lua` (20.09.2026) to następca: przy
ładowaniu usypia starą tabelę `Lazik` (`_stopInternal`, ubija `_trigs`
i `_aliases` po nazwie = ID jako string) — tak jak zielnik usypia `Herb`.

**Propozycja.** Wyłączyć **oba** skrypty w profilu przez
`tools/profil_wylacz_przejete.py`: usunąć `("Script", "Lazik zielarz 2B")`
z `MAJA_ZOSTAC` i dopisać oba do listy wyłączanych (Mudlet zamknięty,
kopia zapasowa, procedura z CLAUDE.md), potem `python tools/odswiez_kolizje.py
zapisz`. Do czasu tego kroku usypianie przy ładowaniu wystarcza: `wl-bootstrap`
jest ostatnim skryptem profilu (snapshot 2026-09-20#11-02-36: linia 22901,
oba łaziki 17125 i 17742), więc nasz zestaw ładuje się po nich także przy
starcie Mudleta.

### B20. „Gornik" (`/gs`): jedna runda, jedno `kuj`, a gwoździe po starej linii

**Gdzie.** `modules/legacy/user/scripts/gornik.lua` (`isActive="yes"`,
folder `2026-02-21#20-32-00`).

**Co robi.** `/gs <kierunek>` wysyła naraz `ustaw bal;ustaw bal` i `wsun bal`,
czeka na „konczysz prace nad podpora", wysyła **jedno** `kuj na <kierunek>`,
czeka na „korytarz" + „przedluza" w buforze 12 linii, potem `wez rudy`
i `wez wegle`, zbiera linie łupu przez 2,5 s ciszy i staje. Przez cały czas
trzyma trigger `^.*$` na każdej linii.

**Usterki** (zmierzone na logu `2026-10-07#10-32-27`):
- kucie przerwane przed przebiciem (`Przestajesz kuc sciane.` — każda inna
  komenda w trakcie kucia je przerywa, 1× w tym logu) zostawia skrypt
  czekającego w nieskończoność: drugiego `kuj` nie wyśle;
- brak gwoździ w rękach gra opisuje dziś zdaniem `Aby zbic stemple,
  potrzebujesz jeszcze gwozdzi.`, a skrypt szuka „Masz zbyt malo gwozdzi"
  + „aby zbic cala konstrukcje" — i znowu czeka na podporę, która nie powstanie;
- `wez wegle` idzie zawsze, także w kopalni cyny i miedzi (`Wloz co do
  czego?` 8× przy `/wrdw` w tym samym logu — to samo przy wozie);
- woz, bale i droga do ściany są poza nim — cały cykl robiłeś ręcznie.

**Co już zrobione (07.10.2026).** `modules/gornik.lua` to następca: przy
ładowaniu woła `Gornik:stop(true)` i ubija jego alias `/gs` (`killAlias`
z ID jako tekstem), a własne `/gs` robi to samo co `gornik raz`. Zna obie
linie o gwoździach (starą zostawił jako drugi wzorzec).

**Propozycja.** Wyłączyć skrypt w profilu: dopisany do
`tools/profil_wylacz_przejete.py` (Mudlet zamknięty, procedura z CLAUDE.md).
Do tego czasu usypianie przy ładowaniu wystarcza — `wl-bootstrap` ładuje się
po skryptach profilu (B19), a Mudlet i tak wykonuje kod wyłączonego skryptu.

---

## C. Usterki w paczce zewnętrznej (`warlock_scripts`) — do zgłoszenia upstreamowi

Tego bym u siebie nie ruszał, bo aktualizacja paczki i tak nadpisze zmiany.

### C1. Alternatywa bez nawiasu w `Nie_przeszlismy`

**Gdzie.** `modules/legacy/warlock_scripts/triggery/warlock_chodzenie.lua:31`

```
^Jestes tak zmeczony|a, ze nie mozesz isc (w tym kierunku).$
```

W PCRE `|` rozdziela **cały** wzorzec, więc to znaczy: „linia zaczyna się od
`Jestes tak zmeczony`" **albo** „linia kończy się na `a, ze nie mozesz isc
(w tym kierunku).`". Prawie na pewno chodziło o `zmeczon(y|a)`.

**To dotyczy Ciebie bezpośrednio** (postać męska): linia
`Jestes tak zmeczony, ze nie mozesz isc w tym kierunku.` wpada w pierwszą
gałąź alternatywy, która **nie ma żadnej grupy przechwytującej** — więc
trigger owszem odpala `trigger_nie_przeszlismy_func()`, ale `matches[2]`
jest puste i funkcja nie wie, w którym kierunku nie udało się przejść.
(Paradoksalnie dla postaci żeńskiej wzorzec działa „poprawnie", bo wpada
w drugą gałąź — tę z grupą.)

Poprawka po stronie paczki: `^Jestes tak zmeczon(?:y|a), ze nie mozesz isc (w tym kierunku)\.$`

### C2. Ścieżka do dźwięku z komputera autora paczki

**Gdzie.** `modules/legacy/warlock_scripts/triggery/warlock_dzwieki.lua:33`

```
C:/Users/mateu/.config/mudlet/profiles/Warlock Dev/warlock_scripts/media/pop.wav
```

Na Twoim komputerze tej ścieżki nie ma — plik leży pod
`C:/Users/Komputer/.config/mudlet/profiles/Warlock/warlock_scripts/media/pop.wav`.
Czyli dźwięk osiągnięć nigdy nie zagrał. Powinno używać `getMudletHomeDir()`.

### C3. Literówka `jeg` w `zbroja_czyjas`

**Gdzie.** `modules/legacy/warlock_scripts/triggery/warlock_walka.lua:196` —
`(twoj|jeg|jego)`. `jeg` nie jest polskim słowem; wygląda na ucięte `jego`.
Nieszkodliwe (alternatywa `jego` i tak łapie), ale to martwy wariant.

### C4. Polskie znaki w nazwie triggera

**Gdzie.** `modules/legacy/warlock_scripts/triggery/warlock_postac.lua:32` —
trigger nazywa się `umiejętności`. Kosmetyka; w repo nazwa jest zachowana
poprawnie w UTF-8.

### C5. `tarcza_ja_kogos` — alternatywa bez nawiasu, 10 % linii walki malowane dwa razy

**Gdzie.** `warlock_scripts/warlock_scripts.xml`, trigger
`/warlock/walka/bez_obrazen/tarcza/tarcza_ja_kogos`:

```
(Uderzasz|Tniesz|Pchasz|Wyprowadzasz ciecie|pchniecie|uderzenie) (.+), lecz (.+) (zastawia sie) (.+).
```

**Co jest nie tak.** Brakuje nawiasu wokół `ciecie|pchniecie|uderzenie`, więc
alternatywa rozpada się na: `Uderzasz` | `Tniesz` | `Pchasz` |
`Wyprowadzasz ciecie` | **`pchniecie`** | **`uderzenie`**. Samo słowo
„pchniecie" albo „uderzenie" gdziekolwiek w linii wystarcza, żeby trigger
uznał ją za swoją — a takich linii jest pełno w zdaniach o **cudzych** ciosach
(„Hobgoblin wyprowadza **pchniecie** krotka bojowa wlocznia, lecz Gorzom
zastawia sie…").

**Objaw (zmierzony).** Na losowej próbce 2 500 linii walki z czterech logów
(27.09.2026) **257 linii** — czyli 10 % — dostawało dwóch malarzy: najpierw
`tarcza_czyjas` (poprawnie), potem `tarcza_ja_kogos` z **przesuniętymi grupami
przechwytującymi**, bo wzorzec był pisany dla innego kształtu zdania. Złoto
i biel lądowały na przypadkowych słowach.

**Nasza reakcja.** Cały folder `bez_obrazen` jest od 27.09.2026 wygaszany —
kolorowanie walki przejęło `modules/walka_kolory.lua`. Do zgłoszenia
upstreamowi: wystarczy dodać nawias.

### C6. `[CIOS n/8]` i `[CIOS n/7]` — pięć drabin dzielonych przez własną długość

**Gdzie.** `warlock_scripts/statystyka/opisy_poziomow.lua`, tabela
`opisy_rany` — to **pięć** osobnych drabin, po jednej na rodzaj obrażeń:
sieczne (8 szczebli), kłute (7), obuchowe (9), gołe czasowniki (6)
i ogólne (7). `jakiPoziomOpisu` zwraca `i, #tabelka`, a
`triggers/walka.lua:trigger_ciosy_moje_func` wypisuje to jako
`prefix("[CIOS "..ipoz.."/"..max.."] ")`.

**Co jest nie tak.** Każda drabina dzieli się przez własną długość, więc ten
sam cios pokazuje się raz jako `4/8`, raz jako `4/7`, a ułamki są
nieporównywalne. Zmierzone w czterech logach: **2 546** linii z „/8" i **627**
z „/7" na ekranie jednocześnie.

**Nasza reakcja.** `wl.skale.mocRany` przelicza każdy szczebel na wspólną
skalę 1–9 (0 zarezerwowane dla ciosu, który nie wszedł), a
`modules/walka_kolory.lua` wypisuje `[CIOS n/9]` z jednym mianownikiem.
Kolejność szczebli została przepisana **1:1** — dzięki temu liczby zgadzają
się z tym, co gracz widział dotąd.

### C7. Brak wariantu „ktoś paruje cios kogoś trzeciego" — 2 277 linii bez koloru

**Gdzie.** `/warlock/walka/bez_obrazen/parowanie` ma dokładnie dwa triggery:
`parowania_moje` (wymaga `parujesz`, czyli mnie) i `parowania_czyjes` (wymaga
`^Wyprowadzasz`, czyli mojego ciosu). Trzeciego wariantu — „mob wyprowadza
cios, a **najemnik** go paruje" — nie ma.

**Objaw (zmierzony).** 2 277 sparowań Gorzoma w czterech logach bez żadnego
koloru. Ta sama dziura dotyczy zbroi osoby trzeciej: zdanie
`X tnie <bronią> Gorzoma w korpus, trafiajac go nieszkodliwie w <zbroja>`
(2 620 linii) nie pasuje do żadnego wzorca paczki, bo `zbroja_czyjas` czeka na
`lecz twoj cios zatrzymuje sie na jego <zbroja>`.

Razem z „osuwa sie na ziemie w agonii" (707 linii) i rodziną ran manewrów
rapiera (1 191 linii, patrz C8) dawało to **30 % linii walki bez koloru**.

### C8. Manewry rapiera opisują ranę słowami, których paczka nie zna

**Gdzie.** `triggers/spece.lua`, `trigger_szermierze_spec_obrazenia_func`
rozpoznaje tylko osiem fraz z `szermierz_sila_speca` („nikla ranke" …
„przedziurawione na wylot cialo") i osiem z `..._zywiolaki`.

**Co jest nie tak.** Manewry rapiera kończą zdanie inną rodziną słów:
`zostawia po sobie broczaca krwia dziure` / `… krwawiaca szrame` /
`… mocno krwawiaca ryse` / `… lekko krwawiaca rane`. Żadna z nich nie jest
w tabeli, więc 1 191 linii w czterech logach nie dostawało ani koloru, ani
prefiksu `[SZ n/8]`.

**Nasza reakcja.** `wl.skale.RANY.specRapier` — nowa drabina, **kolejność
i siła zmierzone** metodą z `modules/magia.lua` (mediana liczby linii od ciosu
do zgonu przeciwnika): „lekko krwawiac" 44,5 → „plytk" 30,5 → „mocno
krwawiac" 23,0 → „krwawiac" 19,0 → „broczaca krwia" 16,0 → „paskudn" 6,0 →
„glebok" 4,0.

**Uwaga na marginesie.** Ten sam pomiar mówi, że `gleboka rane` (mediana 4,0
przy 164 ciosach) jest **mocniejsza** niż `paskudna rane` (6,0 przy 173) —
odwrotnie niż w drabinie paczki, gdzie głęboka stoi na 5, a paskudna na 6.
Kolejności paczki **nie zmieniamy**: przepisanie jej 1:1 jest tym, co
gwarantuje, że nasze liczby zgadzają się z tym, co gracz widzi. Do decyzji,
gdyby kiedyś przeszkadzało.

---

## D. Rzeczy, które sprawdziłem i są OK (żeby nie było wątpliwości)

- **„Gagi walki"** (21 luźnych wzorców, kod `deleteLine()`) działa poprawnie
  dokładnie dlatego, że Mudlet przerywa na pierwszym pasującym wzorcu.
  Migracja to zachowuje — wzorce **nie** są rozbijane na osobne triggery.
  Gdyby były, ten trigger kasowałby po kilkanaście linii naraz.
- **Trigger `kosztownosci`** ma w komendzie `/zsk`, czyli wywołuje własny alias.
  Dlatego pole *command* jest odwzorowane przez `expandAlias()`, a nie `send()` —
  `send()` wysłałby `/zsk` dosłownie do gry.
- **Triggery-dzieci** (9 sztuk w `warlock_scripts`) są odpalane tylko wtedy, gdy
  ta sama linia spełnia warunek rodzica — tak samo jak w Mudlecie.
- **Podświetlanie, `/g`, multiline, `lineDelta`, dźwięk** idą przez
  `tempComplexRegexTrigger`, czyli ten sam kod C++, który obsługuje oryginały.
