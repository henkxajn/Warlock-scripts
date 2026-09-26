# Instrukcja obsługi — krok po kroku

Ta instrukcja zakłada, że nie robiłeś wcześniej nic w edytorze Mudleta.
Nie musisz nic umieć z Lua ani z gita. Przejdź punkty po kolei.

Napisana pod **Mudlet 4.19.1** z angielskim interfejsem (taki masz ustawiony)
i profil **Warlock**.

---

## Spis treści

1. [O co w tym chodzi](#1-o-co-w-tym-chodzi)
2. [Zanim zaczniesz](#2-zanim-zaczniesz)
3. [Instalacja bootstrapa — raz, 8 kliknięć](#3-instalacja-bootstrapa)
4. [Sprawdzenie, czy działa](#4-sprawdzenie-czy-działa)
5. [Codzienne używanie](#5-codzienne-używanie)
6. [Kiedy coś nie działa](#6-kiedy-coś-nie-działa)
7. [Jak to wyłączyć albo usunąć](#7-jak-to-wyłączyć-albo-usunąć)
8. [Słowniczek](#8-słowniczek)

---

## 1. O co w tym chodzi

Do tej pory Twoje triggery i aliasy siedziały **w środku Mudleta** — klikałeś je
w edytorze, a żeby zrobić kopię, eksportowałeś XML-a. Problemy: nie widać
historii zmian, trudno cokolwiek porównać, łatwo o duplikaty.

Teraz będzie tak: skrypty leżą jako **zwykłe pliki tekstowe** w
`E:\programy\Warlock-scripts\`. Mudlet dostaje **jedną** malutką rzecz —
tzw. **bootstrap** — którego jedynym zadaniem jest powiedzenie
„wczytaj sobie pliki z tego katalogu".

```
   Mudlet                          Dysk
   ┌──────────────────┐            ┌──────────────────────────────┐
   │  skrypt          │            │ E:\programy\Warlock-scripts\ │
   │  "wl-bootstrap"  │ ──czyta──► │   init.lua                   │
   │  (10 linijek,    │            │   modules\...                │
   │   wklejasz RAZ)  │            │   (tu pracujemy)             │
   └──────────────────┘            └──────────────────────────────┘
```

Bootstrap wklejasz **jeden raz w życiu**. Potem każda zmiana to edycja pliku
na dysku i wpisanie `reload` w oknie gry. Do edytora Mudleta już nie wracasz.

---

## 2. Zanim zaczniesz

Sprawdź trzy rzeczy:

- [ ] **Katalog istnieje.** Otwórz Eksplorator i wejdź w `E:\programy\Warlock-scripts`.
      Powinieneś zobaczyć m.in. `init.lua`, folder `modules` i ten plik.
      Jeśli katalogu nie ma albo jest gdzie indziej — zapamiętaj właściwą ścieżkę,
      będzie potrzebna w kroku 3.6.
- [ ] **Mudlet jest uruchomiony** i masz otwarty profil **Warlock**
      (ten, którym normalnie grasz — nie „Chimera" ani „ArkadiA").
- [ ] **Kopia bezpieczeństwa profilu.** Nie jest wymagana, bo bootstrap niczego
      w profilu nie zmienia, ale skoro pierwszy raz — zrób.
      Najprostszy i najpewniejszy sposób: **zamknij Mudleta** i skopiuj cały
      katalog `C:\Users\Komputer\.config\mudlet\profiles\Warlock`
      gdzieś obok (np. jako `Warlock-kopia`). Tyle wystarczy — tam siedzi
      wszystko: triggery, aliasy, mapa i bazy.

> **Ważne, żeby nie było niespodzianki:** po instalacji bootstrapa **nic Ci się
> nie zmieni w grze**. Wszystkie gałęzie starego zestawu są na razie wyłączone
> (celowo — inaczej wszystko odpalałoby się podwójnie). Zobaczysz tylko
> komunikat startowy. To jest poprawne zachowanie, nie błąd.

---

## 3. Instalacja bootstrapa

### 3.1. Otwórz edytor skryptów

W oknie Mudleta naciśnij **Alt+E**.

Alternatywnie: górne menu **Toolbox** → **Script editor**.

Otworzy się osobne okno „Editor". Na górze ma rząd zakładek:
**Triggers / Aliases / Scripts / Timers / Keys / Buttons / Variables**.

### 3.2. Przejdź do sekcji **Scripts**

Naciśnij **Ctrl+3**. To najpewniejszy sposób — Mudlet ma stałe skróty na
sekcje edytora: Triggers = Ctrl+1, Aliases = Ctrl+2, **Scripts = Ctrl+3**,
Timers = Ctrl+4, Keys = Ctrl+5.

(Można też kliknąć przycisk **Scripts** na górnym pasku okna Editor.)

Po lewej stronie zobaczysz listę istniejących skryptów (`gui-drop`,
`deleteOldProfiles`, `warlock_scripts` i inne). **Niczego z tej listy nie ruszaj.**

### 3.3. Kliknij pustą przestrzeń pod listą

To ważne: chodzi o to, żeby nowy skrypt powstał na **samej górze** drzewa,
a nie w środku istniejącego folderu.

Kliknij na **pustym miejscu poniżej ostatniej pozycji** na liście po lewej.
Nic nie powinno być podświetlone.

### 3.4. Kliknij **Add Item**

Przycisk **Add Item** jest na pasku narzędzi u góry okna Editor
(ikonka z zieloną kropką / plusem — najedź myszką, pokaże się podpowiedź
„Add Item").

Na liście pojawi się nowa pozycja o nazwie `New script`.

### 3.5. Wpisz nazwę

Po prawej stronie, w polu **Name:** (u samej góry), wpisz:

```
wl-bootstrap
```

### 3.6. Wklej kod

Poniżej pola z nazwą jest duże białe pole na kod (pod sekcją
„Event Handler" — tej sekcji **nie dotykaj**, zostaw pustą).

Kliknij w to duże pole i wklej **całość** poniższego kodu:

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

> **Uwaga na ścieżkę.** W linijce `local WL_ROOT = ...` są **ukośniki w prawo**
> (`/`), nie w lewo (`\`), i **mała litera** `e:`. Tak ma być — Mudlet tak lubi.
> Jeśli Twój katalog jest gdzie indziej, zmień **tylko tę jedną linijkę**,
> np. na `local WL_ROOT = "d:/gry/Warlock-scripts"`.

### 3.7. Zapisz skrypt

Kliknij **Save Script** na pasku narzędzi (ikonka dyskietki),
albo naciśnij **Ctrl+S**.

**W tym momencie skrypt się wykonuje.** Jeśli wszystko poszło dobrze, w oknie
gry (tym z tyłu) pojawi się komunikat — sprawdzisz go w kroku 4.

### 3.8. Zapisz profil

Naciśnij **Ctrl+Shift+S** (albo przycisk **Save Profile**).

Dzięki temu bootstrap przetrwa restart Mudleta. **To jedyny raz, kiedy musisz
o tym pamiętać.**

Zamknij okno Editor (Alt+E albo krzyżyk).

---

## 4. Sprawdzenie, czy działa

Wróć do okna gry, kliknij w linijkę do wpisywania komend i wpisz:

```
wl
```

Powinieneś zobaczyć mniej więcej to:

```
(wl): zaladowanie #1: triggery 0, aliasy 4, keybindy 0, skrypty 0 (pominieto nieaktywnych: 0)
    [  ]  legacy/mudlet_builtin  wylaczone (8 plikow, 15 elementow) - modules/legacy/manifest.lua
    [  ]  legacy/warlock_scripts wylaczone (34 plikow, 260 elementow) - modules/legacy/manifest.lua
    [  ]  legacy/user            wylaczone (22 plikow, 111 elementow) - modules/legacy/manifest.lua
    reload przeladowuje zestaw   indra-pomoc pokazuje wszystkie komendy (14)
```

Jak to czytać:

| fragment | znaczenie |
|---|---|
| `zaladowanie #1` | licznik przeładowań w tej sesji Mudleta |
| `aliasy 4` | aliasy sterujące: `reload`, `wlreload`, `wl`, `wl konflikty` (pełny spis: `indra-pomoc`) |
| `triggery 0` | nic ze starego zestawu nie jest jeszcze włączone — **tak ma być** |
| `[  ]` na początku wiersza | gałąź **wyłączona** (włączona ma `[wl]` i jest zielona) |
| `pominieto nieaktywnych` | elementy, które w Mudlecie i tak były wyłączone |

**Jeśli to widzisz — gotowe.** Bootstrap działa i nigdy więcej go nie dotkniesz.

Sprawdź jeszcze dwie komendy:

- `reload` → powinno napisać `sprzatniete po poprzednim zaladowaniu: ...`
  i znowu wypisać status. Możesz to wciskać ile chcesz — liczby się nie zmienią,
  duplikatów nie będzie.
- `wl konflikty` → wypisze miejsca, gdzie stary zestaw sam ze sobą koliduje
  (np. `Ctrl+1` przypisany do dwóch różnych rzeczy).

---

## 5. Codzienne używanie

Od teraz cykl pracy wygląda tak:

```
   1. plik na dysku się zmienia          2. w grze wpisujesz
      (ja go edytuję albo Ty)      ────►    reload
                                                 │
                                                 ▼
                                    3. zmiana działa od razu
```

**Nie musisz** restartować Mudleta. **Nie musisz** wchodzić w Alt+E.
**Nie musisz** nic zapisywać w Mudlecie.

Po restarcie Mudleta zestaw ładuje się sam (bootstrap odpala się przy starcie
profilu).

### Trzy komendy, które warto pamiętać

| komenda | kiedy |
|---|---|
| `indra-pomoc` | **gdy nie pamiętasz komendy** — wypisuje wszystkie |
| `reload` | po każdej zmianie w plikach |
| `wl` | gdy chcesz sprawdzić, co jest załadowane |
| `wl konflikty` | gdy coś odpala się podwójnie albo dziwnie |

`indra-pomoc` pokazuje komendy pogrupowane, razem z **podkomendami** — a te
zapomina się najczęściej (`zb` pamięta każdy, `zb z [mob]` już nie).
Do tego:

- `indra-pomoc [słowo]` — szuka po nazwie i po opisie, np. `indra-pomoc baza`
- `indra-pomoc stare` — Twoje **własne** komendy sprzed migracji (tylko te
  włączone), np. `/kal`, `/zsk`, `/wor`
- `/pomoc` — komendy paczki `warlock_scripts` (to jej własna pomoc)

> Komenda nazywa się `indra-pomoc`, a **nie** `indra` — z ukośnikiem przez
> łącznik. Gołe `indra` zajmowałoby imię postaci i nie dałoby się zalogować
> do gry.

> **`reload` to nie to samo co `/reload`.** Ten drugi, z ukośnikiem, należy do
> paczki `warlock_scripts` i przeładowuje **jej** pliki — zostaw go w spokoju.

### Alarmy — kolorowanie tego, co nie powinno Ci umknąć

Zestaw sam podkolorowuje linie, które łatwo przegapić w przewijającej się
walce. Nic nie wysyła do gry — tylko zmienia kolor tekstu.

| kolor | znaczenie | przykład |
|---|---|---|
| 🔴 **czerwony** | zareaguj teraz | broń pękła, mob zszedł z najemnika na Ciebie |
| 🟠 **pomarańczowy** | warto wiedzieć | komenda nie doszła, mob woła posiłki |
| 🟢 **zielony** | okazja | podniosłeś klejnot, rytuał znów gotowy |

Dwie rzeczy — **pęknięcie broni** i **odezwanie się monokla** — dodatkowo
dopisują jedną linijkę tekstu, bo w całej dwugodzinnej sesji padły raz.

| komenda | co robi |
|---|---|
| `wl alarmy` | lista wszystkich alarmów i licznik, ile razy się zapaliły |
| `wl magia` | drabina siły lancy: który stopień jakim kolorem, i ile razy padł |
| `wl alarmy <nazwa>` | wyłącza albo włącza pojedynczy alarm |

Jeśli któryś zapala się za często i zaczyna przeszkadzać — wyłącz go jedną
komendą, np. `wl alarmy agro`. Najczęstszy jest właśnie `agro` (66 razy
w sesji z 11.09); reszta odzywa się od raz do kilkudziesięciu razy.
Wyłączenie obowiązuje do najbliższego `reload`.

### Zbrojownia — co z kogo wypada, zanim to wypadnie

Zestaw uczy się sam, gdy grasz. Do bazy trafia:

- to, co **wypadło z ciała** przy rozkładzie („Cialo … rozklada sie, … w postaci
  A, B i C") — pełna lista tego, co mob nosił;
- to, co zobaczysz przez **`ocen [mob]`** na żywym przeciwniku — broń i pancerz;
- to, **czym mob bije** w walce („Wielki potezny minotaur wyprowadza uderzenie
  ozdobnym starozytnym buzdyganem") — czyli jego broń, w każdej walce, bez
  czekania na rozkład.

Baza rozpoznaje moba **po gatunku** (ostatnie słowo nazwy): „Okrutny chudy
hobgoblin" i „Dumny wladczy hobgoblin" noszą to samo, więc wiedza o jednym
działa dla drugiego. Splugawione i bossowskie warianty są pokazywane osobno,
bo noszą co innego — i żeby rzecz uznać za wyposażenie gatunku, zestaw musi
ją zobaczyć u **co najmniej dwóch różnych** osobników. Jeden boss z kirysem
w poświacie nie znaczy, że każdy gobor taki nosi (tak było do 16.09: po każdym
zwykłym goborze wyskakiwała podpowiedź o kirysie „silnego wielkiego gobora").

| komenda | co robi |
|---|---|
| `zb z [mob]` | co wypada z tego moba — także od innych okazów tego gatunku (oznaczone „ten sam gatunek") |
| `wl walka` | czym biją moby, które dziś spotkałeś: ile par rozpoznano, ile odsiano, 10 ostatnich |
| `wl najemnik` | czy zestaw rozpoznaje Twojego najemnika i ile jego rozkazów widział |

Po zabiciu moba zestaw sam wypisze jedną linijkę, jeśli w bazie jest coś
wartościowego — albo jeśli mob nosił broń, której **nigdy nie oceniłeś**.
Ta druga podpowiedź gaśnie po jednym `ocen` tej broni. Obie padają o tej
samej rzeczy **raz na pół godziny** (16.09 po każdym z 22 orków stała ta
sama linia o ciężkich czarnych spodniach), a rzecz, którą Ty albo najemnik
już nosicie, nie wraca wcale — chyba że przeszła przez wartość, UNIKAT
albo LEGENDĘ. Kosztowności (symbole, kryształy, klejnoty) nie liczą się
jako „nie oceniałem" — i tak zbierasz je przez `wez kosztownosci`.

> **Nowy najemnik.** Zestaw uczy się imion z `Wzywasz Brumba, placac…`,
> `Brumb dolacza do twojej druzyny.`, `Za toba przybywa Brumb.` i z tabeli
> `nalista` — i pamięta je po restarcie. Dzięki temu Brumb z mizerykordią
> nie trafi do bazy jako mob, nawet zanim wydasz mu pierwszy rozkaz
> (17.09 trafił: 222 linie walki, w tym po `reload` przed rozkazem).
> Stare takie wiersze zestaw sam usuwa przy ładowaniu.

> **Najemnik.** Serwer opisuje to, co robi Gorzom, dokładnie tymi samymi
> słowami co Twoje działania („Masz na sobie…", „Dobywasz…"). Zestaw wie,
> że po `narozkaz …` kolejne linie do pustej dotyczą jego, a nie Ciebie —
> dzięki temu jego pawęż nie trafi do bazy jako Twoja.

### Zielnik — co znalazłeś, co to jest, gdzie rośnie

Zielnik zapełnia się sam, gdy szukasz ziół. Po każdym `Znajdujesz …` (a także
po „Nie znajdujesz tego co chciales, lecz udaje ci sie znalezc …" — tak gra
odpowiada na `szukaj X` tam, gdzie X nie rośnie) dostajesz jedną linijkę:
co to za zioło (jeśli już je znasz), czy trujące, który to raz i ile razy
właśnie w tym miejscu. **Kwiat paproci** ma osobną linię w grze („Po dokladnym
przygladnieciu sie … czerwonozloty pozwijany kwiat, o ktorym mowa glownie
w legendach") — zielnik ją łapie, liczy i pisze **KWIAT PAPROCI!**. Zaraz potem zestaw sam wysyła
**`ocen [pełna nazwa zioła]`** — nie `ocen ziolo`, bo to oceniało pierwsze
zioło z ekwipunku, a nie to znalezione (w starej bazie 11 na 98 opisów siedziało
pod złą nazwą). Z opisu zestaw czyta gatunek, łacinę, działanie, cenę i to,
ile o ziole wiesz („Wiesz jak rozpoznac, … wiesz gdzie i kiedy rosnie").

Gatunek rozpoznaje **słownik** (40 ziół, które dotąd widziałeś), bo gra podaje
go na pięć różnych sposobów — raz w apostrofach, raz w nawiasie, raz wcale
(„Jest to mieta, ktora…"). Stary zielnik znał jeden z nich i połowa wpisów
kończyła jako `???`. Gdy trafisz na zioło, którego słownik nie zna, a gra nie
podaje łaciny, zestaw powie to wprost i podpowie, jak je nazwać
(`zielnik [nazwa] = [Gatunek]` — słowo `nazwa` można pominąć).

> **Jedna nazwa, dwa gatunki.** „Poduszkowaty pekaty grzyb" to raz Borowik
> szatański (trujący, 40 s), a raz Borowik szlachetny — prawdziwek (1 zł 4 s;
> skup płaci za niego trzy razy więcej). Wygląd jest ten sam, rozstrzyga
> dopiero `ocen`. Zielnik pamięta oba: bieżący gatunek to ten z ostatniej
> oceny, drugi stoi na karcie w wierszu „albo", a na rysunku słoika taki grzyb
> ma `?` przy gatunku.

| komenda | co robi |
|---|---|
| `zielnik` | wszystkie zioła: nazwa z gry, gatunek, cena za sztukę, ile razy znalezione. Nienazwane na końcu |
| `zielnik [słowo]` | szuka — po nazwie, gatunku, łacinie, działaniu (`zielnik trujace`, `zielnik grzyb`, `zielnik leczy`) |
| `zielnik ? [nr]` | karta zioła: gatunek, łacina, działanie, co o nim wiesz, waga, cena, gdzie rosło, pełny opis z gry |
| `zielnik gdzie [nr]` | w których obszarach je znajdowałeś i ile razy (obszar bierze z GMCP paczki) |
| `zielnik gdzie` | obszary: ile różnych ziół i znalezisk w każdym |
| `zielnik nazwa [nr] = [Gatunek]` | nazwij zioło ręcznie — ta nazwa wygrywa z automatem, dopóki jej nie zdejmiesz (`zielnik nazwa [nr] =`); skrót: `zielnik [nr] = [Gatunek]`. Gdy słownik zna ten gatunek pod tą samą nazwą, przy następnej ocenie przejmuje jego pisownię i łacinę |
| `zielnik notka [nr] = [tekst]` | własna notka przy ziole |
| `zielnik auto nowe` | `ocen` tylko przy ziołach, których jeszcze nie znasz. `zielnik auto zawsze` (domyślnie) / `zielnik auto nie` |
| `zielnik usun [nr] tak` | wyjmuje wpis |
| `wl zielnik` | stan: ile ziół, tryb auto, liczniki z tej sesji, czy stary skrypt śpi |

Numer `[nr]` to numer z **ostatnio wypisanej listy**; zamiast numeru możesz
podać pełną nazwę z gry (`zielnik ? wlosiasty lisc`) albo słowo, które pasuje
do jednego zioła.

> **Stara baza.** Twój dotychczasowy `zielnik_db.json` został wczytany przy
> pierwszym uruchomieniu: 37 ziół, wszystkie 37 z gatunkiem (przedtem 19).
> Opisy, które w starej bazie siedziały pod złą nazwą, trafiły pod właściwą.
> Tam, gdzie Twoja ręczna nazwa różniła się od tego, co mówi gra (np. „Mak
> Pospolity" vs „maku polnego"), stara nazwa jest w notce. Sam plik nie został
> ruszony. `/zielnik` (z ukośnikiem) to stary skrypt — nowa komenda jest bez
> ukośnika.

### Słoiki — który gatunek do którego słoika

Zbierając zioła, po każdym znalezisku wpisujesz `otworz sloik; wloz ziola do
sloika; zamknij sloik` (alias `/slo`) i wszystko ląduje w jednym słoiku.
19.09.2026 dwa pełne słoiki miały ok. 48 kwiatów paproci (22 zł sztuka)
wymieszanych z ok. 80 paprotkami (7 s) i resztą. Moduł `sloiki` robi trzy
rzeczy:

1. **Chowa znaleziska do właściwego słoika sam.** Ustawiasz reguły „gatunek →
   słoik", włączasz `sloiki auto wl` i od tej pory po każdym `Znajdujesz …`
   zestaw wysyła `otworz S; wloz [to zioło] do S; zamknij S` do słoika
   z reguły. Paprotka i kwiat paproci, które przychodzą razem, idą do dwóch
   różnych słoików — każdy otwierany raz. **Z makra `/slo;szukaj paprotki`
   zostaw wtedy samo `szukaj paprotki`** (inaczej chowanie pójdzie dwa razy —
   nieszkodliwie, ale gra odpowie „Wloz co do czego?"). Szukanie zostaje
   Twoje: jeden klawisz, jedno `szukaj`; zestaw tylko reaguje na odpowiedź gry.
2. **Przesypuje jedną komendą.** `sloiki przesyp kwiat paproci z 1 do 2`
   wysyła całą sekwencję: `otworz sloik; wez czerwonozlote pozwijane kwiaty ze
   sloika; zamknij sloik; otworz drugi sloik; wloz czerwonozlote pozwijane
   kwiaty do drugiego sloika; zamknij drugi sloik`. Nazwę bierze z zielnika
   i odmienia w liczbie mnogiej — jedna komenda `wez` bierze wszystkie sztuki
   (tak jak Twój stary alias `/dosloika`: „wez wlosiaste liscie z drugiego
   woreczka" — **sprawdzone 19.09 wieczorem**: `Bierzesz 50 czerwonozlotych
   pozwijanych kwiatow`). Gdy gra sama napisze liczbę mnogą („dwa rozowe
   miesiste kwiaty", rysunek słoika), zielnik ją zapamiętuje i od tej pory
   używa jej zamiast odmiany z reguły — ale tylko po liczebniku **2–4**
   (22–24, 32–34…): po 5 i więcej gra pisze dopełniacz („50 … kwiatow"),
   który do `wez` się nie nadaje (19.09 tak właśnie zepsuł się przesyp
   kwiatów i paprotek; przy starcie zestaw wykreśla takie wpisy sam).
   **Gdy słoik docelowy nie ma miejsca**, gra wkłada tyle, ile wejdzie
   (`Wkladasz 13 …`), a o reszcie **milczy** — zostaje Ci w rękach. Zestaw
   to widzi (wziął 50, weszło 13), oznacza docelowy jako PEŁNY i sam odkłada
   resztę do słoika, z którego brał: `(sloiki) 2. sloik PELNY - przyjal
   tylko 13 z 50 …; 37 szt. wraca do 1. sloik`. Odpowiedzi gry „Wez co?" /
   „Wloz co do czego?" w trakcie przesypu dostają ostrzeżenie — to znak, że
   gra nie zrozumiała nazwy zioła albo numeru słoika.
3. **Liczy zapełnienie.** Każde „Wkladasz … do otwartego … sloika" dodaje wagi
   z zielnika; przy 80 % i 90 % dostajesz ostrzeżenie, a „X jest zbyt ciezka
   i nie wejdzie do sloika" oznacza słoik jako **PEŁNY**. Pojemności uczy się
   tylko z licznika, który zaczął od znanego stanu — po `ob sloik` (rysunek
   przelicza od zera) albo `sloiki wyzeruj` — bo licznik zaczęty w połowie
   słoika dawał 19.09 „441 g" (zmierzone naprawdę: ok. 66 ziół, ok. 680 g).
   Słoik schowany do plecaka (`wloz sloik do plecaka`) przesuwa numerację:
   liczniki przesuwają się razem z nim (dawny drugi jest teraz pierwszy).
   Przy chowaniu przesuwają się też reguły numerowane (`jemiola = 3` →
   `2`; reguła na 1. zostaje) — bez tego po czterech wymianach słoika reguła
   wskazywała 6., a słoik był już 2. (log 21.09).
   Słoik **wyjęty** z plecaka staje się **pierwszy** (tak działa gra —
   21.09 po `wez sloik z plecaka` komenda `otworz sloik` otwierała nowy),
   więc liczniki i numerowane reguły przesuwają się w górę (dawny 1. jest
   2.; reguła na pełny słoik przechodzi na nowy 1., inne +1 — moduł wypisuje,
   co zmienił). Licznik nowego jest „niepewny" (nie wiem, czy słoik z plecaka
   był pusty) — `ob sloik` przelicza.
4. **Nowy słoik po pełnym** (od 21.09). Gdy gra odpowie „X jest zbyt
   ciezki i nie wejdzie do sloika", moduł sam wysyła `wez sloik z plecaka`
   (tak jak Ty), a po „Bierzesz zamkniety … sloik z … plecaka" —
   `otworz sloik; wloz ziola do sloika; zamknij sloik` (wszystko, co masz
   w rękach, do nowego). Gdy w plecaku nie ma zapasowego słoika („Wez co?",
   „Nie ma tu niczego takiego." albo cisza 5 s), mówi o tym, a łazik staje.
   Gdy gra jest zajęta (Twoje `/slo;szukaj` — szukanie już trwa), ponawia
   po 6 s, do trzech razy. Wyłączanie: `sloiki nowy wyl`. **Pojemność**
   z bazy większa niż 1000 g jest odrzucana przy ładowaniu — 21.09 ręczne
   zmiany słoika bez przesunięcia licznika „nauczyły" 2101 g.

**Jak nazywać słoiki.** Gra rozróżnia je po kolorze albo kolejności. W sklepie
z ekwipunkiem w Aer-morkir są słoiki **niebieskawe, czerwonawe i zielonkawe**
po ok. 8 sr — jeden słoik innego koloru załatwia sprawę na zawsze
(`sloiki regula kwiat paproci = czerwonawy`). Bez tego zostaje kolejność:
`1` = `sloik`, `2` = `drugi sloik`, `3` = `trzeci sloik`… — działa, ale
kolejność zmienia się, gdy schowasz słoik do plecaka.

| komenda | co robi |
|---|---|
| `sloiki` | karta: reguły, stan liczników (ile ziół, ile gramów, który pełny) |
| `sloiki regula [gatunek] = [słoik]` | ten gatunek chowaj do tego słoika; słoik to `1`–`8` albo kolor (`czerwonawy`); bez `=` też przejdzie (`sloiki regula kwiat paproci 2`), jeśli ostatnie słowo to numer |
| `sloiki regula reszta = [słoik]` | wszystko bez własnej reguły — do tego słoika (bez tej reguły: do pierwszego) |
| `sloiki regula usun [gatunek]` | zdejmij regułę |
| `sloiki auto wl` / `wyl` | chowanie po znalezisku (domyślnie wyłączone) |
| `sloiki nowy wl` / `wyl` | po pełnym słoiku sam bierze następny z plecaka i wkłada zioła z rąk (domyślnie **włączone**) |
| `sloiki pojemnik sloik` / `woreczek` / `plecak` | **gdzie chować znaleziska** (to samo co `lazik pojemnik …`). `plecak`: samo `wloz X do plecaka` — plecak masz zawsze otwarty (47× „juz jest otwarty" w logach), a zioła w plecaku **nie schną i nie znikają** (bug gry, który chcesz wykorzystać); reguły gatunek→słoik, liczniki i wymiana po pełnym wtedy nie działają. `woreczek`: `otworz woreczek; wloz X do woreczka; zamknij woreczek` — przez analogię do słoika, w logach woreczka nie masz (stary łazik dostawał „Wloz co do czego?"), więc **nie sprawdzone**. Pełny plecak/woreczek (gdyby gra tak powiedziała) zatrzymuje łazika |
| `sloiki przesyp [co] z [nr] do [nr]` | `[co]`: gatunek (`kwiat paproci`), nazwa z gry, `wszystko` albo `reszta` (= wszystko poza gatunkami, które mają regułę na słoik źródłowy); `[nr]` to **numer 1–8** (jak w `ob drugi sloik`) albo kolor — **nie litery** `A`/`B` (wpisane dosłownie szły do gry jako `otworz b sloik`; teraz zestaw je odrzuca) |
| `sloiki wyzeruj [nr]` | wyzeruj licznik (np. po sprzedaży) |
| `sloiki biezacy [nr]` | do którego słoika liczyć, gdy gra pisze tylko „sloik" (moduł sam ustawia go po każdym chowaniu) |
| `wl sloiki` | liczniki sesji |

**Na dziś (6 identycznych niebieskawych słoików):** `sloiki regula kwiat
paproci = 2`, `sloiki regula reszta = 1`, potem `sloiki przesyp kwiat paproci
z 1 do 2` (i to samo z 3 do 2, jeśli drugi pełny słoik jest trzeci w kolejności
— sprawdź `policz sloiki` i `ob sloik`). Do skupu: `sloiki przesyp wszystko
z 1 do …` nie jest potrzebne — `/sloo` bierze z pierwszego słoika; **upewnij
się, że kwiaty nie są w tym, z którego sprzedajesz** (`sprzedaj ziola` sprzeda
wszystko, co masz w rękach).

> **Sprawdzone w grze 19.09.2026 wieczorem:** `wez czerwonozlote pozwijane
> kwiaty ze sloika` bierze wszystkie naraz (`Bierzesz 50 …`), `otworz drugi
> sloik` / `z drugiego sloika` działają. Oba Twoje słoiki są **niebieskawe**
> — rozróżnia je tylko numer (`ob drugi sloik`). **Nadal nie sprawdzone:**
> czy gra przyjmuje `otworz czerwonawy sloik` (kolor jest częścią nazwy,
> więc powinna) — okaże się po kupieniu słoika w innym kolorze.

### Plecak — zawartość pojemników jako rysunek

`ob plecak` (albo `ctrl+p`), `ob sloik`, `ob kufer`, `/oslo`, `/owor` — każdy
pojemnik rysuje się teraz jako **plecak**: szelki, klapa z klamrami i nazwą,
w środku kategorie **obok siebie** w kolumnach (tyle, ile mieści się w linii
— zestaw sam sprawdza szerokość okna **i** to, na ilu znakach Mudlet zawija
tekst; w Twoim profilu to 100, więc rysunek ma 99 znaków i dwie kolumny.
Chcesz trzy kolumny? W Mudlecie: **Settings → Main display → „Wrap lines at"**
podnieś do szerokości okna, np. 135 — rysunek dostosuje się sam). Słoik i kufer dostają pokrywę
zamiast szelek. Oryginalna ściana tekstu „plecak zawiera …" znika z ekranu
(`wl plecak surowe` ją przywraca).

Rzeczy są rozpoznawane **po rzeczowniku**, a nie po dowolnym słowie
w nazwie — dlatego „starozytna obsydianowa partyzana" jest bronią, a nie
klejnotem, „kukri" i „kolczuga" nie lądują w „inne", a „kosc trolla" nie jest
kosą. Zanim zestaw sięgnie po listy słów, pyta tych, którzy wiedzą lepiej:
**zielnik** (zioła w słoiku dostają gatunek: „Opienka miodowa (malego
zoltawego grzyba)", trujące na czerwono) i **zbrojownię** (oceniona broń ma
przy sobie Sumę `S10`, zbroja ochronę `O7`). Przy każdej rzeczy: `~` w kolorze
poświaty, `!` gdy splugawiona, liczba (`x3`, `wiele`, `stos`).

| komenda | co robi |
|---|---|
| `ob plecak` / `ctrl+p` | rysuje plecak (to Twój dotychczasowy skrót) |
| `/oslo`, `/owor` | `ob sloik`, `ob woreczek` — jak dotąd, tylko rysunek jest nowy |
| `wl plecak` | szerokość, liczniki, lista rzeczy, których nie rozpoznał (dopiszę je do słownika, gdy podasz) |
| `wl plecak surowe` | zostawia oryginalną linię gry nad rysunkiem |
| `wl plecak test` | rysuje ostatni pojemnik jeszcze raz |
| `wl plecak szerokosc [N]` | wymusza szerokość rysunku (80–160), zapamiętywana; `wl plecak szerokosc auto` wraca do liczenia z okna |

> Rysunek z paczki `warlock_scripts` („P O J E M N I K") i stary skrypt
> „Pojemniki" są **uśpione** przy każdym ładowaniu zestawu — inaczej każdy
> pojemnik rysowałby się dwa razy. Trwałe wyłączenie w profilu wymaga
> zamkniętego Mudleta (`tools/profil_wylacz_przejete.py`).

Pojemnik z **wieloma kategoriami** (skrzynia gildii, urna, kufry i skrzynie
w posiadłości: „…zawiera nastepujace zbroje: …", potem „Dodatkowo w srodku
widzisz bronie: …", „Oprocz tego wewnatrz zauwazasz pojemniki: …", „We
wnetrzu spostrzegasz przedmioty: …", „Ponadto dostrzegasz przedmioty: …" —
gra układa te wstępy z kilku słów na zmianę, zestaw poznaje je po
czasowniku) trafia do **jednego** rysunku — zestaw czeka pół sekundy na
kolejne linie i dopiero rysuje. Gdyby coś nie doszło: `wl plecak dokoncz`.
Regał, sejf, kufer, stojak, słój, skrzyneczka — każdy pojemnik, który mówi
„zawiera nastepujace …", dostaje rysunek; huba w gildii („Na wielkiej hubie
leza nastepujace jedzenie: …") rysuje się jako blat, bez pokrywy.

### Podręczny klawisz — `ctrl+\`

Jeden klawisz, który robi to, co pasuje do miejsca, w którym stoisz.
Gdy wejdziesz gdzieś, gdzie ma coś do roboty, dostaniesz jedną cichą
linijkę `[ctrl+\] …` mówiącą, co zrobi. Kolejność, gdy pasuje kilka rzeczy:

| sytuacja | co robi `ctrl+\` |
|---|---|
| gra mówi „Brama prowadzaca na … jest zamknieta" (albo GMCP widzi zamknięte drzwi) | otwiera bramę. Za pierwszym razem w danym miejscu **serią** jak Twój `/brama`; gdy któryś sposób zadziała, **zapamiętuje go dla tej lokacji** — potem jedna komenda (Erebor: `przyloz dlon do bramy`, Impur-kir: `zastukaj w brame`) |
| brama właśnie się otworzyła, kierunek znany | idzie przez nią |
| „…balon laduje" / „…zeppelin nadlatuje" **albo balon już stoi, gdy wchodzisz** („Czerwony ogromny balon." w opisie lokacji — jak pod Ereborem) | `zz;wmzp;kup bilet;wejdz na [to, co tam jest];nawezwij;wmdp` — bez strzelania w nie tę maszynę |
| na pokładzie, kapitan krzyczy „Dolecielismy…" | `/y` (Twój alias wysiadania). Na ziemi ten sam krzyk nic nie robi — kapitan krzyczy tak samo, gdy balon przylatuje do Ciebie |
| woda (GMCP, nazwa „Przy studni" albo miejsce już znane) | Ty: `f` (Twoja seria picia). Gdy gra odpowie „Pijesz wode z misy" (albo „ze zrodelka", „z jeziorka"), najemnik dostaje `narozkaz napij sie z misy`, a źródło zostaje zapamiętane dla tego miejsca — następnym razem oba pijecie od razu |
| kowal / płatnerz (GMCP) | `wmzp;napraw wszystkie zbroje;naostrz wszystkie bronie;wmdp` — monety z plecaka, oddanie hurtowo (tak jak radzi wiki), monety z powrotem. Kowal każe płacić od razu przy oddaniu („Placisz…" w tej samej odpowiedzi), więc całość idzie jednym naciśnięciem. **Drugie** naciśnięcie w tej samej kuźni (do 15 minut): `odbierz zbroje;odbierz bronie;/dob` — odbiór i od razu Twój alias dobycia broni (kowal bierze ją z ręki; najemnikowi na razie nie rozkazuje). Forma „wszystkie" pochodzi z wiki, w Twoich logach jest tylko `naostrz szable` — jeśli gra jej nie przyjmie, napisz |
| tablica ogłoszeń w lokacji | `przejrzyj` |
| sklep, karczma, gospoda (GMCP: usługa sklep/karczma; bez GMCP — słowo „sklep", „skup", „karczma", „gospoda", „tawerna", „oberża", „zajazd" w nazwie lokacji, ale nie „Przed sklepami") | `/tab` — Twój alias (`ob tablice;ob tabliczke;przeczytaj tablice;przeczytaj tabliczke;przejrzyj`): tabliczka z cennikiem lub wskazówkami i towar. **Drugie** naciśnięcie w tym samym miejscu wychodzi wyjściem nazwanym (w sklepach zwykle `wyjscie`); gdy go nie ma — nic. Po powrocie do sklepu znów `/tab` |
| wyjście nazwane („brama", „schody", „pomost", „kuznia") | wchodzi w nie (o tym klawisz **nie** przypomina — w miastach byłoby to w co drugiej lokacji) |

Klawisz **nic nie robi sam**. Jedyny wyjątek: rozkaz picia dla najemnika
kilka sekund po Twoim `f` — i tylko raz na naciśnięcie.

`wl podreczny` pokazuje, co klawisz zrobi tutaj, co serwer podał o lokacji
i czego zestaw się już nauczył. Gdy klawisz zrobi coś dziwnego — wklej to,
co wypisał `wl podreczny`, razem z linią gry.

### Zbrojmistrz — manekin, kronika ran i głos po `ocen`

Wiedza z wiki Warlocka o sprzęcie (dostarczona 16.09.2026, w repo:
`wiedza/sprzet-wiki.md`) została wbudowana w zestaw. Trzy rzeczy:

**1. Po każdym `ocen` przedmiotu** zbrojmistrz dopowiada jedną–cztery linie:

- **runy nazwy** — co znaczy przymiotnik: „poreczna = zwiekszone wywazenie",
  „ostry = zwiekszona skutecznosc", „lodowy = magia wody". Wiki ostrzega, że
  stare przedmioty mają przymiotnik bez efektu — dlatego zestaw sprawdza, czy
  w długim opisie stoi zdanie, którym gra oznacza przedmioty generowane
  („potwierdzona" / „nie potwierdzona opisem"). Cecha, której **nie ma
  w nazwie**, a jest w opisie (wiki: max 3 cechy, w nazwie tylko 2), jest
  wypisywana jako **UKRYTA**;
- **poświata → żywioł** (błękitna = powietrze, czarna = śmierć, szara/tęczowa
  = inna magia) i jej moc (nikła / delikatna / wyraźna);
- **LEGENDA** — jeśli rzecz jest w tabeli unikatów wiki: skąd i co daje
  („Mumia w kurhanie Aer Morkir; magia wody, +miecze, tylko do lewej reki").
  Dziewięć takich rzeczy już masz w katalogu;
- **typ broni** wg gry („ten miecz", „ta szabla") i **porównanie z tym, co
  dzierżysz** — pięć statystyk obok siebie, kolor mówi, co lepsze, słowo na
  końcu podsumowuje. Dla typu, którego nie znasz (młoty, maczugi), dostajesz
  „ocena niepewna" — wiki: 2/3 oceny to biegłość w danej broni;
- zbroja: porównanie z tym, co nosisz **na tej samej warstwie i w tym samym
  miejscu**, albo „zapełniłaby pusty slot: stopy";
- ostrzeżenia: **dogorywa** (0–4h), **do naprawy**, **troche obszerny —
  u kowala: dopasuj**, **rozrzut ocen** (ta sama broń oceniona kilka razy
  daje różne słowa — zestaw pamięta widełki).

To samo, tylko w pełnej postaci, jest w karcie `zb ? [słowo]` (sekcje RUNY
NAZWY i LEGENDA, wiersz „typ").

**2. `manekin`** — rysunek manekina zbrojmistrza: 11 miejsc na ciele, a przy
każdym warstwy od ciała (ubranie > przeszywka > lekka > ciężka > tunika >
płaszcz > tarcza) z ochroną z katalogu. Skąd zestaw wie, co masz na sobie?
Z odpowiedzi na **`i`** („Masz na sobie …", „Trzymasz …") — **wpisz `i`**, a
manekin się zaktualizuje; stan zostaje po restarcie. Pod rysunkiem:

- **DZIURY W PANCERZU** — miejsca puste, miejsca z samą tuniką/płaszczem
  i warstwy założone „bez podłogi" (wiki: warstwa wyżej wymaga wypełnienia
  warstw pod spodem). Do każdej dziury propozycja **z katalogu**: najlepsza
  rzecz, którą już widziałeś, i skąd wypadła;
- rzeczy **nie oceniane** (zestaw nie wie, gdzie się zakładają) — `ocen` je;
- **UWAGI**: co dogorywa, co do naprawy, co nie pasuje.

`manekin najemnik` — to samo dla **bieżącego** najemnika: po `narozkaz
inwentarz` **albo** po `ocen najemnika` (wtedy miejsca na ciele bierze wprost
od gry, a rzeczy, których nie oceniałeś, stoją na manekinie bez ochrony —
jako „pawez ?"). Każdy najemnik ma **własny** manekin: zestaw przełącza
bieżącego sam, gdy gra wymieni imię — po `Wzywasz Brumba, placac…`, `Brumb
dolacza do twojej druzyny.`, `Za toba przybywa Brumb.`, `Rozkazujesz
Brumbowi:` i po `ocen najemnika` — i mówi o tym jedną cichą linią
`(zbrojmistrz) manekin najemnika: Brumb (wezwanie)`. (Na samo `nawezwij`
nie da się zaczepić: to, co wpisujesz, nie przechodzi przez triggery,
a alias na tym słowie zablokowałby komendę.) `manekin najemnicy` — lista
najemników, których manekiny znam, z zaznaczeniem bieżącego; `manekin Brumb`
— manekin konkretnego, także gdy akurat nie jest z Tobą.

**3. `kronika`** — kronika ran: gdzie trafiają ciosy i na której warstwie
stają. Zestaw czyta zdania „…lecz jego bron przebijajac plaszcz i tunike,
zatrzymuje sie na koszuli", „…wyparowany zostaje przez plaszcz", „…trafiajac
w korpus" — per część ciała: ile ciosów, ile przeszło, ile stanęło i co je
zatrzymuje. Liczy też **parowania** — z jakością, którą gra podaje
przysłówkiem („zgrabnie", „szczesliwie", „z trudem", „niemrawo") — i uniki.
Na dole **RADA** wg wiki: gdy w jakieś miejsce przechodzi większość ciosów,
a ostatnią warstwą jest koszula — dołóż warstwę (przy remisie wygrywa
miejsce z większą liczbą ciosów, zwykle tułów).
`kronika sesja` — tylko od ostatniego `reload`; `kronika wyczysc` — zeruje.
Zapis do bazy idzie co pół minuty, nie przy każdym ciosie — po `reload`
przepada najwyżej pół minuty walki.

Wszystko to **czyta**, nic nie wysyła. `wl zbrojmistrz` pokazuje, co pamięta.

### Bossowie — kto jest bossem, co nosi, kiedy ostatnio padł

Zbrojownia zbiera, co nosi i zostawia każdy mob — bossowie też. Ten moduł
dokłada to, czego tam nie było: **słownik** (który mob jest bossem),
**dziennik zabić** (kiedy i gdzie padł) i **alarm** przed walką.

Słownik (`modules/wiedza/bossowie.lua`) ma dwie warstwy:

- **Tabliczki kapitana balonu** (`zapytaj karla o bossow`): rejestr bossów
  gry po **przydomkach** — Śródziemie 35, Orchia 25 („Krol Minotaurow",
  „Mastah, Szef Karlow"). Gra nigdy nie wypisuje przydomka przy zabiciu,
  więc sam przydomek nie mówi, jak mob nazywa się w walce.
- **Rozpoznane moby** — 14 wyczytanych z Twojej bazy (rytuały i oceny,
  rzeczy w poświacie, imiona własne). Osiem z nich ma dopasowany przydomek
  (Mastah, Uguluk = Przywódca Goblinów spod Samotnej Góry, okrutny kobold =
  Herszt Koboldów, stara mumia = Mumia w kurhanie, gobor = Przywódca Goborów,
  troll z Jaskini2 = Ogromny Troll z Jaskini za Wodospadem, ożywieniec
  = Ożywieniec na pustyni, dumny władczy hobgoblin = Władca Hobgoblinów
  z Zamku — ten ostatni to domysł, „(?)"). Sześciu na tabliczkach **nie ma**
  (minotaur i rycerz z Ruin, Eoman, hobgobor, uruk, ogr) — karta mówi wtedy
  „brak na tabliczce".

**52 przydomki są jeszcze bez twarzy.** Gdy zabijesz bossa, którego zestaw
nie zna, powiedz mi, jak nazywał się w walce i który to przydomek — dopiszę.

**Alarm.** Gdy boss ze słownika pojawi się w linii z gry (wejdziesz do
lokacji, w której stoi; przyjdzie; zada pierwszy cios), linia dostaje kolor,
a pod nią staje krótka ramka — o jednym bossie raz na 10 minut:

```
(boss) Wielki potezny minotaur  -  Aer_morkir-Carm_morkir / Ruiny  -  zabity 2x, ostatnio 2 dni temu
       nosi: ozdobny starozytny buzdygan (suma 17), matowy smukly buzdygan otoczony… (32 zl 80 sr)
       bije: matowym smuklym buzdyganem otoczonym delikatna czarna poswiata
```

To ta sama wiedza, co w podpowiedzi po zabiciu — tylko **przed** walką.
Gdy o bossie nic jeszcze nie wiem, ramka mówi: „nic jeszcze nie widzialem —
ocen go".

**Dziennik.** Po „Zabiles [boss]" (albo gdy zabił go najemnik) zestaw
zapisuje czas i miejsce z GMCP i pisze jedną linię: `(boss) Mastah zapisany
w dzienniku: 3. raz, poprzednio 2 dni temu`. Dziennik liczy od 16.09.2026 —
wcześniejszych zabić nie ma skąd wziąć.

| komenda | co robi |
|---|---|
| `bossowie` | spis: boss, domena/obszar, ile razy w dzienniku, kiedy ostatnio |
| `bossowie [imię]` | karta: gdzie widziany, zabicia, czym bije, wszystko co nosi i zostawia — z oceną ze zbrojowni (Suma, ochrona, cena) albo „nie ocenialem"; na dole: skąd wiem, że to boss. Wystarczy fragment: `bossowie minotaur`, `bossowie mastaha` |
| `bossowie dziennik` | ostatnie zabicia bossów: kiedy, kto, gdzie |
| `bossowie orchia`, `bossowie srodziemie` | cała tabliczka kapitana z numerami: przydomek i mob, jeśli już rozpoznany; „?" = do odkrycia |
| `bossowie krol minotaurow` | szuka też po przydomku — dla nierozpoznanego mówi, na której tabliczce jest |
| `wl bossowie` | ile rozpoznanych, ile przydomków (ile do odkrycia), ile w dzienniku, ile alarmów w tej sesji |

Karta i spis rysują się na **tablicy na łańcuchach** (żelazo i krew) —
żeby na pierwszy rzut oka odróżnić je od zwoju zbrojowni i karty zielnika.
Nic z tego nie wysyła komend do gry.

### Kalendarz — data i godzina gry, księżyc, PEŁNIA (kwiat paproci)

Zastępuje stary skrypt „Kalendarz najnowszy" (ten usypia się sam przy
każdym `reload`; jego pasek na dole znika). Różnica zasadnicza: **nie ma
żadnego wirtualnego zegara**. Z 27 logów wynika, że czas gry to zwykła
funkcja czasu realnego:

- **doba gry = dokładnie 2 godziny realne** (godzina = 5 min, minuta = 5 s;
  stary skrypt liczył 5,5 s — stąd dryf o kilkadziesiąt minut),
- **nowa doba zaczyna się o nieparzystej godzinie + 20 min 30 s** (19:20:30,
  21:20:30, 23:20:30, 01:20:30…) — **dopóki serwer nie stanie**: Twoje
  zapiski ze stycznia pokazują, że w czasie przestoju serwera zegar gry stoi
  (od stycznia do września „zgubił" ok. 21 h), więc po restarcie ta minuta się
  przesuwa. Kalendarz wykrywa to sam z wschodów i zachodów słońca (dwa zgodne
  pomiary) i można go przestawić ręcznie (`kalendarz ustaw HH:MM`),
- latem słońce wschodzi o 04:00, a zachodzi o 20:00 czasu gry; jesienią
  (z zapisków) ok. 07:00 i 17:00,
- **faza księżyca zmienia się raz na dobę gry, o północy, i zależy od dnia
  roku**: cykl 28 dni po 8 faz (nów, sierp młody, I kwadra, przed pełnią,
  **pełnia**, po pełni, III kwadra, sierp stary), nów w dniach 14, 42, 70, 98,
  126 … każdego roku (**pełnia = dni 28–31, 56–59, 84–87, 112–115, …**).
  Potwierdzone Twoimi dwiema pełniami ze stycznia (dni 199 i 224 roku 265)
  i nowiem („czarna plama") w 70. dniu roku 273 (15.09.2026).

Kalendarz sam czyta wszystko, co gra mówi o czasie (`data`, `czas`,
`ob niebo`, `ob ksiezyc`, wschody i zachody słońca) i zapisuje to z czasem
realnym. Każde `data` sprawdza dzień, każdy wschód/zachód dostraja zegar
co do sekund, każda obserwacja księżyca zawęża model cyklu. Sam **niczego
nie wysyła**.

| komenda | co robi |
|---|---|
| `kalendarz` | zwój: dzień i godzina gry, najbliższy wschód/zachód (czas realny), faza księżyca, **kiedy jest następna pełnia** — realna data i godzina; jeśli do obserwacji pasuje kilka długości cyklu, pokazuje wszystkie i mówi, kiedy jedno `ob ksiezyc` je rozstrzygnie |
| `kalendarz okna` | **okna kwiatu paproci** w tej (albo najbliższej) pełni: które minęło, które trwa, za ile następne |
| `kalendarz ksiezyc` | wszystkie obserwacje księżyca (z logów i z gry) i modele, które do nich pasują |
| `kalendarz sync` | wysyła `data`, `czas`, `ob ksiezyc` — zegar i księżyc sprawdzają się z grą |
| `kalendarz ustaw 12:00` | **tylko po restarcie serwera**: ustawia godzinę gry ręcznie (dzień zostaje). **Nie ustawiaj z odpowiedzi na `czas`** — jest rozmyta: tuż po wschodzie gra mówi „między piątą a siódmą", a jest ok. 06:00. 21.09 `kalendarz ustaw 07:00` przesunął dobry zegar o godzinę gry do przodu — moduł ogłosił pełnię 5 min za wcześnie i uznał, że żaden model nie pasuje. Zegar stroi się sam: z wschodów/zachodów i z **przeskoku fazy księżyca** (dwa `ob ksiezyc` po obu stronach północy gry — faza zmienia się dokładnie o 00:00, więc to pomiar co do minuty) |
| `kalendarz auto 10` | co 10 min wysyła `ob ksiezyc` (odpowiedź znika z ekranu); `kalendarz auto wyl` wyłącza. Gdy księżyc jest pod horyzontem albo jesteś w budynku, gra nic nie mówi — to normalne |
| `kalendarz pasek wl` / `wyl` | jednolinijkowy pasek na dole okna: data, godzina, słońce, księżyc, termin pełni |
| `wl kalendarz` | diagnostyka: kotwica zegara, pomiary z wschodów/zachodów, liczniki; `wl kalendarz reset` przywraca domyślną kotwicę |

Alarm pełni przychodzi sam: ramka **pół godziny przed** i **w chwili
rozpoczęcia** okna pełni (a także gdy gra powie „ksiezyc w pelni", choć
model twierdził inaczej). Okno pełni to 4 doby gry = 8 godzin realnych.

**Kwiat paproci — jak to naprawdę działa** (pierwsza pełnia z tym modułem,
19.09.2026, 48 kwiatów):

- **`szukaj paprotki`**, nie `szukaj kwiatu paproci` (to drugie daje tylko
  „Nie udalo ci sie znalezc niczego interesujacego"). Kwiat przychodzi
  **razem z paprotką**: „Znajdujesz dluga lisciasta rosline." i zaraz „Po
  dokladnym przygladnieciu sie … czerwonozloty pozwijany kwiat, o ktorym
  mowa glownie w legendach." — 48 kwiatów na 58 paprotek.
- Tylko w **pełnię** (faza zmienia się o północy gry) i tylko **od ok. 21:00
  do ok. 02:45 czasu gry** — to z trzech nocy 19.09.2026: noc 1 kwiaty
  00:00–02:10, noc 2 od ~22:30 do ~02:45, noc 3: o 20:00–20:12 **osiem
  paprotek bez kwiatu** (księżyc dopiero wschodził), od 21:25 kwiaty (~85 %),
  po ~02:48 znów bez kwiatu, choć księżyc wisiał jeszcze nisko nad zachodnim
  horyzontem. Czyli: **nie od zachodu słońca** i **nie do samego zachodu
  księżyca** — jak księżyc jest nisko, kwiatu już nie ma. Nocą w lesie jest
  ciemno („Panujacy mrok…") — `/msfera` pomaga; `ob ksiezyc` w gęstym lesie
  widzi tylko „korony drzew".
- Ramka pełni i zwój `kalendarz` pokazują **okna w czasie realnym** (21:00 →
  02:45 gry każdej nocy pełni, w czasie realnym po ~29 min). Kwiat znaleziony
  wcześniej lub później **poszerza** okno na przyszłość; paprotki bez kwiatu
  w pełnię są zapisywane i widać je w `kalendarz okna`. Po `ob ksiezyc`
  w pełnię dostajesz podpowiedź: „SZUKAJ PAPROTKI, okno do ok. HH:MM" albo
  „kwiat pojawia się dopiero ok. 21:00" — raz na okno.
- **Żeby nie przegapić okna:** w pełnię **pasek na dole** ma dodatkowy
  segment — `kwiat: 13:14-13:45 (za 1h 20min)`, a w oknie `kwiat: TERAZ do
  13:45`; **5 minut przed** każdym oknem i **na jego początku** przychodzi
  ramka, a przy zamknięciu jedna linia z następnym terminem. Pełną listę
  (minęło / TERAZ / za ile) daje `kalendarz okna`.
- Kwiat: 10 g, 22 zł, w opisie „Osmunda regalis"; słownik go zna.
- Gdy gra mówi „tarczy slonecznej znikajacej za horyzontem", to jest 20:00 —
  przy rozjeździe zegara kalendarz podpowie od razu `kalendarz ustaw 20:00`
  (19.09 ustawienie 21:00 w tej chwili dało zegar godzinę z przodu).
- **Pełnia 21.09 (DOY 140–143)**: model przewidział ją co do 5 minut
  (zapowiedź 17:30, księżyc „w pełni" o 17:31, kwiaty od 17:31). Zamieszanie
  zrobił ręczny `kalendarz ustaw 07:00` (patrz tabela). Teraz obserwacja
  księżyca w 2 godziny gry od północy pasuje też do dnia obok, dwa `ob ksiezyc`
  po obu stronach zmiany fazy same przestawiają zegar (a przy ładowaniu
  zestawu ostatni taki przeskok z bazy naprawia kotwicę), a leśny zachód
  („Slonce, polyskujac czerwienia, zachodzi. Las okrywa sie…" — bez słowa
  „horyzont") wreszcie się liczy.

Zegar po `data` poprawia się teraz **o tyle, ile trzeba** (do początku albo
końca dnia, który podała gra), a nie o całe doby — 19.09 stara wersja
cofnęła się o dobę przez pięć minut różnicy wokół północy i trzeba było
trzy razy ręcznie przestawiać. Najlepsza kotwica to `data` **tuż po zmianie
dnia w grze**: dwa odczyty po obu stronach północy dają zegar z dokładnością
do odstępu między nimi.

**Najbliższa pełnia** (stan na 17.09.2026 22:24, zegar potwierdzony `data`):
**sobota 19.09, 09:20–17:20** (dni 112–115 roku 273). Kolejne: pon 21.09
17:20 – wt 22.09 01:20, czw 24.09 01:20–09:20 — co 56 h realnych. Jedyne, co może
to przesunąć, to restart serwera; wtedy `kalendarz` pokaże w wierszu „zegar",
że dawno nie był potwierdzony, a pierwszy wschód/zachód po restarcie wypisze
„zamiast o 04:00" — drugi przestawi zegar. W wątpliwości: `kalendarz sync`.

---

### Łazik — sam chodzi po terenie i szuka ziół

Nowy łazik zastępuje skrypt „Lazik zielarz 2B" z profilu. Stary chodził
tylko po trakcie (na skrzyżowaniu i w ślepej uliczce stawał i czekał na
Twój kierunek), po każdym znalezisku wysyłał `otworz woreczek` — a woreczka
nie masz (84 razy „Co chcesz otworzyc?" w dwóch sesjach), i przechwytywał
**każdy** kierunek, jaki wpisałeś (stąd podwójne `e` w logach). Do tego
w grze działała jego **wyłączona** kopia v2.9 — Mudlet wykonuje kod skryptu
niezależnie od flagi, a obie kopie pisały do jednej tabeli. Nowy moduł usypia
go przy ładowaniu; trwałe wyłączenie w profilu zrobię przy najbliższej
okazji, gdy Mudlet będzie zamknięty.

**Jak chodzi.** Stajesz w terenie (trakt, las, łąka, wzgórza, bagno, góry)
i wpisujesz `lazik start`. Łazik:

1. **szuka tu**: `szukaj ziol` — czeka na wynik (szukanie to czynność
   czasowa; nic nie wysyła, dopóki gra nie odpowie). Znalazł → zielnik
   ocenia, słoiki chowają (`sloiki auto wl`), łazik czeka, aż gra ucichnie,
   i szuka dalej. **Trzy znaleziska → idzie dalej.** Nic → szuka jeszcze
   raz; **dwa razy nic pod rząd → idzie dalej.** (Z logów: po trzech
   znaleziskach nigdy nie było czwartego, po dwóch pudłach trzecie szukanie
   nie dało nic w 23 próbach — reguła jest dobrze dobrana.)
2. **wybiera wyjście**: tylko kierunki (`n s e w ne nw se sw u d`), nigdy
   „brama", „schody", „wyjscie" ani zamknięte drzwi. Nie wraca tam, skąd
   przyszedł, ani do lokacji już przeszukanej. Na rozstajach idzie
   **prosto**, potem w kolejności, w jakiej gra wymienia wyjścia. Pamięta
   każdą lokację po jej numerze z GMCP (nazwa „Gdzies w lesie." ma w logach
   110 różnych zestawów wyjść — nazwa niczego nie identyfikuje).
3. **ślepa uliczka** albo wszystko wokół przeszukane → idzie najkrótszą
   znaną drogą do **najbliższej lokacji, która ma jeszcze niezbadane wyjście**,
   i stamtąd próbuje dalej. Gdy nic takiego nie zostało — staje i mówi:
   `przeszukalem wszystko w zasiegu`. `lazik wroc` zaprowadzi Cię wtedy na
   miejsce startu.
4. **nie wchodzi do miast, budynków, jaskiń** (rodzaj terenu z GMCP,
   usługa w lokacji: poczta, kowal, sklep, bank, tablica, karczma, fryzjer;
   **woda** — studnia, źródełko — to teren). Rodzaj „wioska" i brak rodzaju
   rozstrzyga nazwa: „Wioska Aer-morkir." / „Na ulicy." / „W korytarzu."
   odpadają, „Lesne zrodelko." (w mapie też „wioska") przechodzi. Gdy jednak
   wejdzie (bo kierunek prowadził w nieznane), nie szuka tam i od razu
   wychodzi tą samą drogą.

**Kiedy staje sam.** Ktoś Cię zaatakował („X atakuje cie!", „przebija sie
przez twoja obrone", „Koncentrujesz sie na walce"), wpadłeś w panikę,
**ruszyłeś się sam** (nowa lokacja bez jego komendy — łazik nie przechwytuje
Twoich kierunków, więc każdy Twój ruch go zatrzymuje), mało zdrowia (GMCP).
Gdy zgubisz najemnika („Gdzies po drodze zagubiles Gorzoma."), czeka do
30 s, aż dobiegnie („Gorzom wbiega lekko zdyszany."). Gdy jesteś zmęczony
(GMCP, próg „nieco wyczerpany"), robi pauzę i sprawdza co 20 s. Pełny słoik
— ostrzega raz (zioło zostaje w rękach; `sloiki regula … = 2`).

**Pełnia.** W oknie kwiatu paproci (kalendarz) zamiast `szukaj ziol` wysyła
`szukaj paprotki` — wyłączasz przez `lazik paprotka wyl`.

| komenda | co robi |
|---|---|
| `lazik` | karta: gdzie jest, co zrobi, które wyjścia jeszcze do sprawdzenia, liczniki przebiegu, ustawienia |
| `lazik start` | rusza stąd (najpierw szuka tu). Po `lazik stop` albo zatrzymaniu przez walkę — **wznawia** ten sam przebieg (pamięta, co przeszukał), jeśli stoisz tam, gdzie stanął, albo w lokacji już przeszukanej; z obcego miejsca zaczyna nowy |
| `lazik start [kierunek]` | jak wyżej, ale pierwszy krok w podanym kierunku (np. `lazik start n`) |
| `lazik stop` / **F9** | zatrzymuje. Jeśli gra jeszcze szuka, wynik i tak przyjdzie — łazik już na niego nie zareaguje |
| `lazik wroc` | najkrótsza znana droga na miejsce startu (bez szukania po drodze) |
| `lazik pomin` | tę lokację uznaj za przeszukaną, idź dalej |
| `lazik mapa` | zapamiętane lokacje: gdzie ile znalazł, ile wyjść niezbadanych, które „poza" (miasto) — trwałe, zostaje między sesjami |
| `lazik zapomnij` | czyści pamięć **przebiegu** (co przeszukane, punkt startu); mapa zostaje |
| `lazik szukaj [co]` | co wysyłać w lokacji: `lazik szukaj paprotki` → `szukaj paprotki`; `lazik szukaj ziol` wraca do domyślnego. Gdy gra odpowie „Nie udalo ci sie znalezc niczego interesujacego" (nie zna nazwy) — łazik staje i mówi, żeby zmienić |
| `lazik pojemnik sloik` / `woreczek` / `plecak` | gdzie chować znaleziska — to ustawienie słoików (`sloiki pojemnik …`), karta `lazik` je pokazuje. `plecak` = zioła nie schną (bug gry) |
| `lazik progi [znaleziska] [pudla]` | domyślnie `3 2`: trzy znaleziska → idź, dwa pudła pod rząd → idź |
| `lazik zasieg [n]` | nie dalej niż n kroków (po mapie) od startu; `0` = bez limitu |
| `lazik obszar wl\|wyl` | trzymaj się obszaru startu z GMCP (domyślnie **wyl** — trakt i las bywają osobnymi obszarami) |
| `lazik teren wl\|wyl` | filtr terenu (domyślnie **wl**); `wyl` = wchodzi wszędzie, także do wioski |
| `lazik paprotka wl\|wyl` | w oknie kwiatu paproci szukaj paprotki (domyślnie **wl**) |
| `lazik odstep [min]` | pomijaj lokacje przeszukane w ostatnich [min] minutach — także z poprzednich przebiegów (domyślnie `0` = tylko ten przebieg). Zioła odrastają (jedno miejsce dało 55 znalezisk na 77 szukań w jednej sesji), więc po pętli warto wracać |
| `wl lazik` | diagnostyka: faza, lokacja z GMCP (**rodzaj terenu** — sprawdź, czy gra go podaje), ostatnie zdarzenia. Gdy łazik zrobi coś dziwnego, wklej to razem z linią gry |

**Co wysyła do gry:** `szukaj ziol` (albo `szukaj paprotki`) i kierunki.
Nic więcej — oceny robi zielnik, chowanie słoiki. Gdy gra odpowie „W tej
chwili wykonujesz inna czynnosc" na `szukaj`, łazik **czeka** (odstęp rośnie:
3, 6, 12, 24 s — to może być Twoje ręczne szukanie albo wycinanie trofeów;
wynik trwającego szukania i tak przyjmie), a po minucie ciągłej zajętości
staje i mówi dlaczego. Na kierunek — ponawia po 3 s, najwyżej pięć razy.

**Blokady kierunków.** Gdy gra powie, że tędy się nie da („Nie widzisz
zadnego wyjscia…", „Schodzisz z traktu…, lecz zawracasz", zarośla, rozpadlina),
kierunek trafia do mapy **na stałe**. Zamknięta brama, mob zagradzający
przejście, brak odpowiedzi w 6 s (lag) — blokują tylko do końca sesji;
spóźnione przybycie po takim „lagu" łazik rozpoznaje po `idprev` z GMCP
i przyjmuje jak własny ruch. „Nie mozesz wyjsc siedzac!" → staje: wstań.

**Czego nie sprawdziłem w grze:** wszystko powyżej pochodzi z 41 logów
i z kodu paczki `warlock_scripts` — nie z gry na żywo. W szczególności:
czy `gmcp.Room.Info.rodzaj` (rodzaj terenu) naprawdę przychodzi (`wl lazik`
pokaże `rodzaj 8 (las)` albo `brak`), skala zdrowia i zmęczenia w GMCP
(`Hp` 0–13, `Fatigue` 0–9 — z kodu paczki), oraz co gra odpowie na
`szukaj ziol` w mieście (w logach nigdy tam nie szukałeś). Pierwszy
przebieg zrób krótki, w znanym terenie, i zerknij na `wl lazik`.

### Łazik po expowiskach — sam chodzi i bije

To **drugi tryb tego samego łazika**: chodzenie robi ten sam silnik (mapa po
numerach lokacji z GMCP, DFS, powrót ze ślepej uliczki), nowa jest tylko
walka. Włączasz go komendą `lazik exp start` albo klawiszem **F10**.

**Co robi w lokacji.** Dokładnie to, co Ty robisz ręcznie — sprawdziłem to
na Twoich logach (7 sesji, 1074 zabicia):

```
n                                  <- ruch (to robi łazik)
Mur wschodni.
Wytatuowany ..., przebiegly ... i czerwonooki mlody hobgoblin.
gzabij wszystkich                  <- Ty wysyłasz to 321 razy
przejdz za najemnika               <- to samo, co Twój ctrl+1
Zabiles wytatuowanego doswiadczonego hobgoblina.
Koncentrujesz sie na walce z przebieglym chudym hobgoblinem.   <- gra SAMA
Gorzom zabil czerwonookiego wychudzonego hobgoblina.
... ostatni pada ...
w                                  <- dalej
```

Jedna komenda na całą lokację wystarcza, bo `gzabij wszystkich` atakuje
wszystkich naraz, a po każdym trupie gra **sama** bierze następnego. Łazik
tylko patrzy, kto jeszcze żyje — i to nie z tekstu, a z GMCP (`gmcp.Objects`,
tabela, z której korzysta Twoje okienko kondycji i alias `/z 1`).

**Dwa tryby**, tak jak chciałeś:

| tryb | co robi |
|---|---|
| `lazik exp tryb zaslona` | na wejściu wysyła `przejdz za najemnika` (to samo, co ctrl+1) i pilnuje, żebyś został w drugim szeregu. Gdy wypadniesz do pierwszego („bo z tylu nie ma miejsca"), ponawia po 8 s. **Domyślny.** |
| `lazik exp tryb sam` | bijesz w pierwszej linii, komendy zasłony nie wysyła wcale |

**Kogo bije — biała lista na obszar.** Gatunek wolno bić w danym obszarze
tylko wtedy, gdy **masz tam co najmniej 3 własne zabicia różnych okazów**
(liczone z Twojej bazy, `Database_wlznaleziska.db`). Dzięki temu rozdział na
domeny gry wychodzi sam, bez żadnej tabeli światów:

| obszar | co bije |
|---|---|
| `Gobory` | gobor, hobgobor |
| `Trakt_Krolewski, hobgobliny` | hobgoblin |
| `Dol-Guldur, Wieza` | **ork** — bo tam ich zabijałeś |
| `Moria, Kopalnia03` | hobgoblin, troll |
| `Gory, Jaskinie_Goblinow` | goblin |
| `Gory_archonie-Ranhar_gar, Las_Gnolli` | gnoll, ogr |
| `Impur_kir-Dargor_kir, Jaskinie_Karlow` | karl |
| `Aer_morkir-Carm_morkir, Ruiny` | ogar, minotaur |
| `Bagna, MartweBagna`, `Morgul-Mirkwood` | **nic** — masz tam tylko elfy i mężczyzn |

**Orków na Orchii nie tknie**, bo nigdy ich tam nie zabijałeś — nie ma ich
na liście tamtych obszarów. Nowy obszar bez historii: łazik **nie atakuje**,
wypisuje, kto tam stoi, i czeka na Twoją decyzję (`lazik exp cele +gobor`).
Ponad to jest stała lista zakazanych, której nie da się obejść: elf, człowiek,
mężczyzna, kobieta, krasnolud, hobbit, niziołek, gnom, strażnik, gwardzista,
żołnierz, kupiec, karczmarz, handlarz, wieśniak — i imiona najemników, które
zna bramka najemnika.

**Kiedy staje — z ramką alarmu, żeby nie umknęło:**

- w lokacji jest **gracz** (żadnego PK, żadnego bicia komuś pod nosem);
- w lokacji jest **boss** (rozpoznaje go słownik `bossowie`) — `lazik exp boss wyl`, gdy chcesz go bić;
- atakuje Cię coś, **czego nie ma na liście celów** — wtedy mówi wprost: dopuść (`lazik exp cele +…`) albo uciekaj sam;
- `Wpadasz w panike!` — gra wyrzuca Cię z lokacji, więc nie ma sensu udawać, że nic się nie stało;
- **najemnik wpada w panikę** albo ucieka (w trybie zasłony to koniec zasłony);
- Twoja kondycja spadła do progu (domyślnie 5/13);
- walka trwa dłużej niż 10 minut albo w grze zapadła cisza na 45 s przy żywym wrogu;
- brak `gmcp.Objects` (czyli nie wie, kto stoi w lokacji).

**Zanim zacznie walkę**, sprawdza kondycję: przy 10/13 i niższej **czeka
w miejscu**, aż się wylizesz (sprawdza co 20 s), i dopiero wtedy atakuje.
Zmęczenie pauzuje tak samo, jak w trybie zielarskim.

**Leczy najemnika.** Gdy jego kondycja spadnie do 7/13 lub niżej, wysyła
`/mlekn` — Twój własny alias. Zna oba cooldowny z logów („W twym umysle
pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon" i „Czujesz, ze Graam
nie wyslucha jeszcze tej modlitwy"), więc nie strzela w kółko. Wyłączasz
przez `lazik exp lecz 0`; siebie leczy dopiero po `lazik exp leczmnie 6`.

**Kółko po odrodzeniu.** Po obejściu całego expowiska wraca do lokacji
wyczyszczonych ponad 8 minut temu i zaczyna nową rundę — bez końca, dopóki
nie wciśniesz F9. `lazik exp odstep 0` = jedno przejście i koniec.

**Łupu nie zbiera** — robi to Twój własny trigger z profilu („kosztownosci":
`wez kosztownosci z ciala;wloz monety do plecaka;…;/zsk`, 1084 razy w logach).
Łazik tylko **czeka**, aż ta paczka komend i rytuał pogrzebowy ucichną, i
dopiero wtedy rusza dalej.

| komenda | co robi |
|---|---|
| `lazik exp` | karta: kto stoi w lokacji, kogo wolno bić, kondycja moja i najemnika, szereg, liczniki, wszystkie ustawienia |
| `lazik exp start [kierunek]` / **F10** | rusza stąd. F10 drugi raz = stop |
| `lazik exp stop` / **F9** | zatrzymuje |
| `lazik exp tryb sam` \| `zaslona` | dwa tryby (wyżej) |
| `lazik exp cele` | lista dopuszczonych gatunków w tym obszarze, skąd się wzięła, i co stoi w lokacji poza listą |
| `lazik exp cele +gobor` | dopuść gatunek w tym obszarze; `-gobor` = zabroń (Twój wpis wygrywa z historią) |
| `lazik exp lecz [0..13]` | kondycja najemnika, przy której leczysz go `/mlekn` (domyślnie 7, `0` = nie lecz) |
| `lazik exp leczmnie [0..13]` | to samo dla siebie (`/mlek`; domyślnie wyłączone) |
| `lazik exp wsparcie wl\|wyl` | po każdym nowym celu wysyłaj `/nw` (`narozkaz wesprzyj`), żeby najemnik bił to samo. Domyślnie **wyl** |
| `lazik exp progi [walka] [stop]` | kondycja, od której zaczynasz walkę, i ta, przy której stop (domyślnie `10 5`) |
| `lazik exp odstep [min]` | po ilu minutach wracać do wyczyszczonej lokacji (domyślnie 8, `0` = jedno przejście) |
| `lazik exp zasieg [n]` | nie dalej niż n kroków od startu (`0` = bez limitu) |
| `lazik exp obszar wl\|wyl` | zamek na obszar startu (domyślnie **wl** — to główny bezpiecznik) |
| `lazik exp boss wl\|wyl` | boss w lokacji = stop (domyślnie **wl**) |
| `lazik exp maks [s]` | dłuższa walka w jednej lokacji = stop (domyślnie 600 s) |
| `lazik exp okazy [n]` | ile różnych okazów w obszarze wpuszcza gatunek na listę (domyślnie 3) |
| `lazik exp mapa` | expowisko: gdzie ile zabić, ile walk, kiedy ostatnio wyczyszczone |
| `wl exp` | diagnostyka: faza walki, **cała lista obecnych z GMCP**, timery, liczniki, ostatnie zdarzenia |
| `wl obiekty` | **SUROWE** `gmcp.Objects` — co serwer mówi o obecnych i jak to odsiewam |

**`wl obiekty` — komenda, która to uratowała.** Pierwszy przebieg (26.09.2026)
nie zaatakował ani razu, a Twój zrzut `wl obiekty` pokazał dlaczego:

```
Nums    495274, 495101        <- obecni: Gorzom i Ty
495274  Gorzom                <- w Data JEST
                              <- Ciebie (495101) w Data NIE MA
moj odsiew   1 obiektow
```

`gmcp.Objects.Data` to **paczka zmian**, nie stan lokacji — pełną listę trzyma
paczka osobno, a kto jest obecny mówi `Nums`. Czytałem samo `Data`, czyli
widziałem losowy podzbiór obecnych: raz pustkę, raz moby, które już wyszły.
Naprawione. Drugi błąd z tego samego przebiegu: zapas „weź listę celów
z regionu" pytał o obszar **równy** nazwie regionu, a w bazie są tylko pełne
ścieżki (`Gory, Jaskinie_Goblinow`, nie `Gory`) — więc w jaskini goblinów lista
celów wychodziła pusta, choć masz tam 62 okazy goblina. Też naprawione.

Wpisuj `wl obiekty`, kiedy bot zachowa się dziwnie — pokazuje surowo, co mówi
serwer i jak ja to rozumiem.

**Czego nie robi:** nie rzuca lancy ani innych czarów (gra bije sama, runda
po rundzie), nie oskórowuje (`/low` i tak kłóci się z Twoim rytuałem `/zsk`
— ciało znika), **nie ucieka** przy niskim zdrowiu (wpadnięcie w nieznaną
lokację w trakcie walki bywa gorsze niż stanie w niej), nie wzywa nowego
najemnika (kosztuje 30 złotych), nie celuje pojedynczo (`zabij ob_…`) —
lokacja z mieszanką „wolno / nie wolno" jest pomijana, nie rozbierana na
cele.

**Pierwszy przebieg zrób krótko i przy klawiaturze.** Najlepiej w obozie
goborów: `lazik exp odstep 0` (jedno przejście), `lazik exp zasieg 3`
(trzy lokacje od startu), i patrz na ekran. Potem `wl exp` — powie, co
widział i co zrobił.

## 6. Kiedy coś nie działa

Komunikaty na czerwono w oknie gry to nie katastrofa — one dokładnie mówią,
co jest nie tak.

| co widzisz | co to znaczy | co zrobić |
|---|---|---|
| `[wl] nie znalazlem e:/programy/Warlock-scripts/init.lua` | zła ścieżka w bootstrapie | Alt+E → Scripts → `wl-bootstrap` → popraw linijkę `WL_ROOT` → Ctrl+S |
| `[wl] blad skladni w init.lua` | plik na dysku jest uszkodzony | napisz mi — podaj treść komunikatu |
| `[wl] blad przy ladowaniu` | coś się wywaliło w trakcie ładowania | j.w. |
| nic się nie dzieje po wpisaniu `wl` | bootstrap się nie wykonał | Alt+E → Scripts → kliknij `wl-bootstrap` → Ctrl+S (zapis = wykonanie) |
| `wl` idzie do gry jako komenda (MUD odpowiada „Nie rozumiem") | j.w. — aliasy nie są zarejestrowane | j.w. |
| po `reload` liczby rosną z każdym razem | to byłby błąd — **zgłoś mi natychmiast** | — |

### Gdzie szukać szczegółów błędu

W oknie Editor (Alt+E) jest sekcja **Errors** — obok Triggers, Aliases,
Scripts itd. Mudlet wypisuje tam błędy Lua razem z numerami linii.
Jeśli mi stamtąd wkleisz tekst, od razu wiem, co naprawić.

Drugie źródło to komunikaty na czerwono bezpośrednio w oknie gry — te też
warto po prostu skopiować i wkleić mi w całości.

### Awaryjne wyłączenie wszystkiego

Gdyby zestaw zaczął przeszkadzać w graniu, wpisz w grze:

```
lua wl.cleanup()
```

To ubija wszystko, co zestaw zarejestrował, i zostawia Mudleta w spokoju
do końca sesji. (`lua ...` to alias Mudleta do wykonywania kodu.)

---

## 7. Jak to wyłączyć albo usunąć

**Na chwilę:** Alt+E → **Scripts** → kliknij `wl-bootstrap` → przycisk
**Deactivate** na pasku → Ctrl+Shift+S. Po restarcie Mudleta zestaw się nie załaduje.

**Na stałe:** Alt+E → **Scripts** → kliknij `wl-bootstrap` → **Delete Item**
→ Ctrl+Shift+S.

W obu przypadkach Twój stary zestaw (triggery, aliasy, keybindy w profilu)
zostaje nietknięty i działa jak działał — bo bootstrap nigdy go nie ruszał.

---

## 8. Słowniczek

**Bootstrap** — mały skrypt-rozrusznik. Nie robi nic sam, tylko wskazuje, skąd
wczytać właściwe rzeczy.

**Profil** — w Mudlecie osobny „zestaw ustawień na grę". Masz trzy: `Warlock`,
`Chimera`, `ArkadiA`. Wszystko, co tu robimy, dotyczy tylko `Warlock`.

**Trigger** — reakcja na tekst z gry („gdy zobaczysz X, zrób Y").

**Alias** — skrót na komendę („gdy wpiszę `/wor`, wyślij trzy komendy po kolei").

**Keybind** — to samo, ale na klawisz (np. Ctrl+1).

**Skrypt** — kod, który wykonuje się raz przy ładowaniu i zwykle definiuje
funkcje używane przez triggery i aliasy.

**Gałąź / manifest** — stary zestaw jest podzielony na trzy części
(`user` = Twoje własne rzeczy, `warlock_scripts` = paczka z internetu,
`mudlet_builtin` = rzeczy Mudleta). W pliku `modules/legacy/manifest.lua`
decydujesz, które z nich mają się ładować z plików. **Na razie wszystkie są
wyłączone i nie zmieniaj tego bez uzgodnienia** — powód jest opisany
w `MIGRACJA-UWAGI.md`, punkt A1.

**`reload`** — przeładowanie zestawu z plików. Sprząta po poprzednim
załadowaniu, więc nie da się zrobić duplikatów.

---

## Co dalej

Gdy chcesz nowy skrypt albo automatyzację — wklej mi log z gry
(surowy tekst tego, co wypisuje MUD) i powiedz, co ma się dziać.
Resztą zajmę się ja: napiszę moduł, sprawdzę, czy nie gryzie się ze starym
zestawem, i powiem Ci, co wpisać. Ty wpisujesz `reload`.

Zasady i kontekst naszej współpracy są w `CLAUDE.md`.
