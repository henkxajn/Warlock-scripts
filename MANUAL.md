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

### Pęknięta broń — sam bierze zapasowy miecz (5.10.2026)

Zgłoszenie: *„dodaj opcję, że jak gra wychwyci, że miecz pęka, to daje
komendę »odłóż miecz«, »weź miecz z plecaka«, »dobądź miecza«"*.

Od 26.09 do 5.10 Twoja broń pękła **pięć razy** i za każdym razem walczyłeś
dalej bez niej. Linia o pęknięciu ginie w lawinie ciosów, a alarm jej nie
łapał (szukał „Twoj … peka", a gra pisze samą nazwę broni):

| kiedy | co pękło | ile walczyłeś bez niej |
|---|---|---|
| 30.09 | kunsztowny zielonkawy espadon | 261 ciosów **pięściami i łokciami**, 13 zabitych |
| 2.10 | lodowate błyszczące ostrze | 60 zabitych jedną bronią |
| 4.10 | długi lśniący miecz | 98 zabitych jedną bronią (zauważone dopiero przy `i`) |
| 4.10 | lodowate błyszczące ostrze | zapasu w plecaku już nie było |

Teraz, gdy gra napisze `Dlugi lsniacy miecz otoczony wyrazna czarna poswiata
peka!!!`, zestaw od razu wysyła:

```
odloz zlamane bronie
wez miecz z plecaka
dobadz miecza
```

i po odpowiedziach gry mówi jednym wierszem, jak poszło:
`(bron) wymieniony: pekl Dlugi lsniacy miecz … -> w prawej rece: dlugi lsniacy miecz …`.
Gdy w plecaku nie ma zapasu — czerwone **`(!) … w plecaku nie ma zapasowego
miecza`**.

**Dlaczego `odloz zlamane bronie`, a nie `odloz miecz`.** „Miecz" to w grze
nazwa całej klasy broni. 30.09 na `wez miecz z plecaka` gra dała Ci
**lodowate ostrze**, a 14.09 `odloz miecz` odłożyło miecz trzymany w ręce.
Gdy pęka ostrze (3 razy z 5), a w drugiej ręce masz cały miecz, `odloz miecz`
położyłoby na ziemi **ten dobry**. `odloz zlamane bronie` to Twoja własna
komenda z 30.09 — gra odkłada nią tylko złamane. Dwie pozostałe komendy są
dokładnie Twoje. `wez miecz z plecaka` bierze też ostrze albo espadon,
a `dobadz miecza` dobywa właśnie wziętego, bo gra stawia go na początku
ekwipunku.

- **Broń najemnika** (`Czarna ciezka szabla dzierzona przez Gorzoma peka!!!`)
  — nic nie wysyła, tylko alarm (czerwona linia i „BRON PEKLA").
- **Broń moba** (`Miecz dzierzony przez goblina peka!!!`) — nic, nawet
  alarmu: to dobra wiadomość, nie zagrożenie.
- **Trzymaj zapasowy miecz w plecaku** — bez niego wymiana tylko odkłada
  złamany.

| komenda | co robi |
|---|---|
| `bron` | karta: co robię, gdy pęknie, i co pękło w tej sesji |
| `bron wyl` | wyłącza wymianę — zostaje sam alarm, jak dawniej |
| `bron wl` | włącza z powrotem (domyślnie **włączona**) |

**Czego nie sprawdziłem w grze:** całej sekwencji naraz. Każda z trzech
komend działała u Ciebie osobno (logi 14.09, 30.09, 4.10), ale nigdy nie
poszły w jednej chwili, zaraz po pęknięciu. Jeśli wiersz `(bron)` powie coś
dziwnego — wklej mi kawałek logu od linii `… peka!!!`.

### Mędrzec — test antybotowy (6.10.2026)

W nocy z 5 na 6 października łazik exp bił hobgobliny w Morii, a Ty spałeś.
**6.10 o 02:47:56**, zaraz po zabiciu hobgoblina, gra przeniosła Cię do
lokacji `Posrod mgiel.`, do „Tajemniczego surowego mędrca”. To test, czy przy
klawiaturze siedzi człowiek. Nikt nie odpowiedział, więc po mniej więcej
kwadransie mędrzec ogłosił, że test oblany, i odesłał Cię z **kulą u nogi**.
Ten kwadrans to szacunek z rytmu bębnów Morii — w mgle log nie ma żadnej
kotwicy czasu. Kula zabiera **około 1/3 expa za każde zabicie**: na jeden
„postęp” trzeba było 10 zabić przed nią i 16 po niej.

Teraz, gdy w lokacji pojawi się `Tajemniczy surowy medrzec.`, zestaw:

- rysuje dużą ramkę ze ściągawką (niżej),
- gra dźwięk alarmu (`C:\Windows\Media\Alarm01.wav`, pełna głośność)
  i powtarza go **co 30 s**, dopóki mędrzec nie zada pierwszego pytania —
  wtedy wiadomo, że jesteś,
- pokazuje **dymek Windows** (widać go nawet przy zminimalizowanym Mudlecie)
  i **miga Mudletem na pasku zadań**, aż do niego wejdziesz,
- **zatrzymuje łazika** — zwykły i exp. Po teście wznawiasz go sam
  (`lazik exp start` / F10 albo `lazik start`).

**Odpowiadasz zawsze sam.** Zestaw nic nie wysyła do gry i nie zna odpowiedzi.
Test sprawdza, czy jesteś przy komputerze, i tak ma zostać.

**Jak zdać** (tak zdałeś 14.09 i 21.09):

1. `popros medrca o pytanie` (działa też `popros o pytanie`).
2. Odpowiadasz **tylko** komendą `wypowiedz <odpowiedź>`, np. `wypowiedz
   plaszcz`. Zwykłe mówienie (`'…`) i `odpowiedz …` się **nie liczą** —
   14.09 próbowałeś obu i zestaw teraz od razu Ci to podpowie.
3. Trzy dobre odpowiedzi kończą test: `Pomyslnie przeszedles przez probe`.
   Za złą odpowiedź testu nie przegrywasz — próbuj dalej albo napisz
   `popros o nowe pytanie`.

| komenda | co robi |
|---|---|
| `medrzec` | ściągawka, plik dźwięku, co było w tej sesji |
| `medrzec test` | **alarm na próbę** — ramka, dźwięk, dymek, miganie; łazik nie staje |
| `medrzec cisza` | przestań dzwonić (test dalej trwa, wynik i tak zobaczysz) |

**Czego nie sprawdziłem w grze:** dźwięku, dymku i migania — w testach są
zaślepki. Po `reload` wpisz raz **`medrzec test`**. Jeśli nic nie usłyszysz,
zestaw powie dlaczego, a jeśli powie, że zagrało — sprawdź głośność Mudleta
w mikserze Windows. Nie wiem też, na jak długo nałożono kulę: opis o tym
milczy, a `pomoc` jej nie zna.

### Kuc i wóz — zaprzęganie jedną komendą (7.10.2026)

Prośba: *„zrób mi jakiś sposób na automatyzację zakładania wodzy, ogłowia,
przyczepiania kuca, zaprzęgania itd."*

7.10 rano w stajni w Ereborze kupiłeś kuca, wodze i ogłowie. Działającej
kolejności komend szukałeś na próbę: kilkanaście razy gra odpowiedziała
`Zaloz co?` albo `Erm... Slucham?`, zanim przyjęła pierwszą. Teraz robi to
jedna komenda:

| komenda | co wysyła do gry, po kolei |
|---|---|
| `kuc zaprzeg` | `kzaloz oglowie kucowi` → `kprzyczep wodze kucowi` → `zaprzegnij kuca do wozu` → `wejdz na woz` |
| `kuc prowadz` | `kzaloz oglowie kucowi` → `kprzyczep wodze kucowi` → `kchwyc kuca` (kuc idzie za Tobą) |
| `kuc pusc` | `kpusc kuca` |
| `kuc stop` | przerywa trwającą serię |
| `kuc` | karta: komendy, stan kuca i wozu, **gdzie zostawiłeś wóz** |

Jak to działa:

- **Każda komenda idzie dopiero po odpowiedzi gry na poprzednią.** Nic nie
  leci na ślepo. Gdy gra milczy, zestaw czeka 3 s i idzie dalej.
- **Prowadzisz kuca za wodze, a każesz go zaprząc** — gra odpowie
  `Ten kon jest przez kogos prowadzony.` (tak było u Ciebie 7.10). Zestaw
  wtedy sam wysyła `kpusc kuca` i zaprzęga jeszcze raz.
- **Ogłowie albo wodze już są na kucu** — gra odmówi (`Co takiego chcesz
  zalozyc?`), bo nie masz ich wtedy przy sobie. To nie przerywa, idzie dalej.
- **Nie ma tu kuca albo wozu** (`Zaprzegnij konia do wozu?`) — stop. Nie
  wsiada na wóz, którego nie zaprzągł.
- Na koniec jeden wiersz, np. `(kuc) gotowe: oglowie zalozone; wodze
  przyczepione; kuc puszczony; zaprzegniety do prostego drewnianego wozu;
  siedzisz na wozie (zejscie: /zw)`. Gdy coś poszło inaczej — co dokładnie
  powiedziała gra.
- **Gdzie zostawiłeś wóz.** Przy zaprzęganiu i przy każdym `Schodzisz z …
  wozu` zestaw zapisuje lokację (z GMCP). Pamięta ją też po `reload`
  i restarcie Mudleta. Widać ją w karcie `kuc`, np. „woz stoi: Glowna aleja
  w Ereborze (Erebor), 07.10 10:41".

Twoje stare aliasy `/ww` (wejdź na wóz), `/zw` (zejdź z wozu), `/wbdw`,
`/wbzw` i `/wrdw` (bale, ruda i węgiel do wozu i z wozu) działają jak
dotąd. Nic z nimi nie robiłem.

**Po pierwszym teście w grze (7.10 wieczorem) poprawiłem dwie rzeczy:**
- `kuc zaprzeg` tam, gdzie **nie było wozu**: gra odpowiedziała dwa razy
  `Erm... Slucham?`, a zestaw pisał „już zaprzęgnięty?" i mimo to wysłał
  `wejdz na woz`. Teraz to stop z „nie ma tu wozu?" i nic więcej nie idzie.
- `kuc prowadz`, gdy ogłowie i wodze **już były na kucu**: wszystko się
  udało, a podsumowanie było pomarańczowe („gra nie przyjęła…"). Gdy kuca
  udało się chwycić albo zaprząc, odmowa przy ogłowiu i wodzach znaczy „już
  były na kucu" — teraz podsumowanie jest zielone: „gotowe: oglowie juz bylo
  na kucu; wodze juz byly przyczepione; prowadzisz kuca".

**Czego jeszcze nie umiem:** wyprzęgania, zdejmowania ogłowia i wodzy
(w pomocy gry: `kzdejmij`, `kodczep`), siodłania (`kosiodlaj`), oddania kuca
do stajni i wozu do wozowni. Tych komend nie ma w żadnym Twoim logu, a nie
zgaduję, co gra na nie odpowie. Zrób to raz ręcznie i wklej mi log — dopiszę.

**Czego nie sprawdziłem w grze:** samej serii. Każda z tych komend zadziałała
u Ciebie 7.10 osobno, wpisana ręcznie, ale nigdy nie poszły jedna po drugiej
z zestawu. Log nie ma echa Twoich komend, więc ich brzmienie wziąłem ze
składni, którą podaje gra (`kpomoc`, `Zaloz co komu?`, `Zaprzegnij konia do
wozu?`). Jeśli wiersz `(kuc)` powie coś dziwnego, wklej mi kawałek logu.

**Poprawka przy okazji.** Bale, które bierzesz z wozu (`Bierzesz drewniany
bal z prostego drewnianego wozu zaprzegnietego w …`), zbrojownia brała za
podniesione **z ziemi** i zapisywała z doklejoną nazwą wozu i kuca. Teraz
wóz to Twój pojemnik, jak plecak, i nic z niego nie trafia do katalogu.
Do wieczora 7.10 uzbierały się 4 takie wpisy (`drewniany bal z prostego
drewnianego wozu …` i podobne). Razem z innymi śmieciami, opisanymi niżej przy
„Górniku", jest ich 12. Mogę je usunąć, gdy zamkniesz Mudleta.

### Górnik — sam kopie, stawia podpory i wozi rudę (7.10.2026)

Prośba: *„chcę mieć automatycznego górnika, czyli skrypt, który będzie mi
zabierał bale z wozu, ustawiał bale i wsuwał bal, czyli tworzył podporę,
potem kuł aż do otworzenia przejścia, zbierał rudy z ziemi i zanosił do wozu,
brał bale znowu, wracał do kopalni itd."*

7.10 przebiłeś ręcznie 10 ścian w kopalni cyny i miedzi na stoku Samotnej
Góry, a potem kilka w kopalni węgla. Teraz cały ten cykl robi jedna komenda:

1. **Przy wozie:** `wloz rudy do wozu`, potem `wez bale z wozu` (na podporę
   trzeba 3 bali).
2. **Wejście do kopalni** i marsz chodnikiem aż do ściany (lokacji bez
   wyjścia w stronę kucia).
3. **Podpora:** `ustaw bal`, `ustaw bal`, `wsun bal`. Gdy gra powie „Aby zbic
   stemple, potrzebujesz jeszcze gwozdzi.", sam wyjmie gwoździe z plecaka.
   W samym wejściu podpory nie stawia, bo to lokacja stała.
4. **Kucie:** `kuj na zachod` aż do „Sciana peka. Korytarz przedluza sie na
   zachod.". **W trakcie kucia nic nie wysyła**, bo każda komenda przerywa
   kucie. Gdy kucie się urwie, kuje dalej.
5. **Zbieranie:** `wez rudy` tam, gdzie kułeś. W drodze powrotnej podnosi też
   rudę, która gdzieś została po drodze.
6. **Powrót do wozu** i od nowa.

| komenda | co robi |
|---|---|
| `gornik start` | cykl, aż skończą się bale albo gwoździe |
| `gornik start 5` | tylko 5 ścian i stop przy wozie |
| `gornik stop` albo **F9** | stój |
| `gornik raz` albo `/gs w` | jedna runda tam, gdzie stoisz (podpora, kucie, zbieranie) — jak stare `/gs` |
| `gornik` | karta: kopalnia, w której jesteś, ile wykopałeś, ile jest w wozie |
| `gornik kopalnie` | co wiem o kopalniach: wejścia, komendy, kierunki |
| `wl gornik` | od środka: w jakiej jest fazie, ostatnie komendy i zdarzenia |

**Zanim wpiszesz `gornik start`:** stań przy wozie przed kopalnią (albo
w kopalni), **trzymaj oskard** (`Trzymasz oburacz stalowy dlugi oskard.`),
miej gwoździe w rękach albo w plecaku i bale w wozie. Na początku zestaw sam
wpisze `i`, żeby sprawdzić, co masz przy sobie.

**Znam dwie kopalnie:**

- **Cyna i miedź** — stok Samotnej Góry („Strome, skaliste zbocze Samotnej
  Gory"). Log nie pokazuje Twoich komend, więc **nie wiem, jak do niej
  wchodzisz**. Wejdź do niej raz ręcznie przy załadowanym zestawie. Zestaw
  zapamięta komendę i napisze `(gornik) … zapamietalem komende wejscia '…'`.
  Od tej chwili `gornik start` działa.
- **Węgiel** — „Kamienista polana w cieniu Gor Mirkwoodu". Wejście to
  wyjście `kopalnia`, więc działa od razu. Węgiel zbiera `wez wegle`, bo
  `wez rudy` daje tam „Wez co?".

**Nowa kopalnia:** stań przed nią i wpisz `gornik nowa [nazwa]`. Potem wejdź
ręcznie i raz zacznij kuć. Wejście, komendę i kierunek zapamiętam sam. Gdyby
coś nie wyszło: `gornik wejscie [komenda]`, `gornik kierunek [kierunek]`.

**Sam staje, gdy:**
- skończą się bale w wozie albo udźwigniesz mniej niż 3,
- skończą się gwoździe,
- nie trzymasz oskarda,
- ktoś Cię zaatakuje — **na stoku krążą wilki**, 7.10 trzy razy Cię
  zaatakowały; walcz sam, bo w rękach masz oskard, nie miecze,
- spadnie Ci zdrowie,
- gra odbije ruch („Nie widzisz zadnego wyjscia prowadzacego na …"),
- znajdziesz się poza kopalnią,
- przyjdzie test antybotowy z mędrcem.

Po każdym stopie powie dlaczego, ile ścian przebił i co niesiesz.

Stary skrypt „Gornik" usypiam przy ładowaniu, a jego `/gs` robi teraz to
samo co `gornik raz`. Stary wysyłał tylko **jedno** `kuj`. Gdy kucie urwało
się przed przebiciem, czekał w nieskończoność. Nie znał też dzisiejszego
zdania o brakujących gwoździach.

**Czego jeszcze nie umiem:**
- **Wynoszenia gruzu**, gdy go za dużo. Wiki: wtedy nie da się chodzić ani
  kuć; brzmienia tej linii nie znam.
- **Odnawiania starych podpór.** Wiem już, co mówi `ob podpore`: „…zdola
  jeszcze wytrzymac okolo czterech dni.".
- **Rozpoznawania zawału.**

Gdy coś takiego zobaczysz, wklej mi log.

**Czego nie sprawdziłem w grze:** całego cyklu. W testach chodzi po
symulowanej kopalni, zbudowanej z Twoich dzisiejszych logów: te same linie
gry, ten sam układ lokacji i GMCP. Za pierwszym razem patrz, co robi, i trzymaj
palec na F9. Gdy wiersz `(gornik)` powie coś dziwnego, wpisz `wl gornik`
i wklej mi to razem z kawałkiem logu.

**Poprawki przy okazji:**
- Linia z rąbania drzewa „Bierzesz zamach i z calej sily rabiesz w drzewo…"
  trafiała do katalogu znalezisk jako dwie „rzeczy". Uzbierało się 8 takich
  wpisów i 4 z wozu, razem 12 śmieci. Mogę je usunąć, gdy zamkniesz Mudleta.
- Moduł `kuc` brał nazwę miejsca, w którym stoi wóz, z niewłaściwego pola GMCP.
  W grze nie zapamiętałby nic. Teraz działa jak łazik.

**Po pierwszym wieczorze w grze (7.10, log `20-40-24`)** — górnik przebił
kilkanaście ścian, ale trzy razy stanął. Wszystkie trzy przyczyny są
poprawione:

1. **„nie widze drogi powrotnej" w ciemnym przodku.** Z każdą ścianą chodnik
   jest dłuższy (przodek był po 3, 5, 7… aż 10 lokacjach), a głęboko jest
   **ciemno**: „Panujacy mrok nie pozwala ci dokladnie okreslic gdzie sie
   znajdujesz." i „Zdaje ci sie ze nie ma stad wyjscia.". Gra nie podaje wtedy
   wyjść, choć one są. Teraz górnik idzie po ciemku **na pamięć**: z powrotem
   w stronę, z której przyszedł, a do ściany próbuje iść w stronę kucia.
   Gdy gra powie „Nie widzisz zadnego wyjscia prowadzacego na zachod.", to
   znaczy „tu jest ściana" — i stawia podporę. Rudy po ciemku gra nazywa
   krócej („ciemna skala", „matowa skala") — też je rozpoznaje. Zrobiłeś
   potem najlepszą rzecz: **sferę blasku** — w jej świetle wszystko widać
   normalnie. Gdy zgaśnie w głębi chodnika, górnik już sobie poradzi.
2. **„mam tylko 1 bali" na pierwszym starcie.** Miałeś w rękach 13 węgli
   z drugiej kopalni, a `wloz rudy do wozu` węgla nie bierze („Wloz co do
   czego?"). Z węglem nie udźwignąłeś bali. Teraz przy wozie odkładam
   **wszystko, co niesiesz**, każde swoją komendą (`wloz wegle do wozu` też),
   a węgiel liczę kopalni węgla.
3. **„gra nie odpowiedziala na 'ustaw bal'".** W przodku stały już dwa
   stemple bez belki („Tunel jest podparty dwoma balami."), a gra na `ustaw
   bal` mówi wtedy „Nie ustawisz wiekszej ilosci bali.". Teraz od razu
   `wsun bal` i dalej.

**Nowe przy okazji:** zamiast 30 linii „Drewniany bal jest zbyt ciezki…" przy
braniu bali z wozu jest jedna: `(gornik) w wozie zostalo 34 bali (starczy na
11 podpor)`. Gdy zostaną mniej niż 3, ostrzega, że to ostatnia podpora.

### Drwal — ścina, ociosuje, bale do wozu (7.10.2026)

Prośba: *„chcę drwala"*. Górnik zużywa 3 bale na każdą podporę, a wieczorem
w wozie zostały dwa. Rano i po południu robiłeś bale ręcznie: `/zt` (zetnij
drzewo), kilka razy `/oc` (ociosaj drzewo), `/wbdw` (bale do wozu) — kilkanaście
komend na jedno drzewo. Teraz robi to:

| komenda | co robi |
|---|---|
| `drwal tutaj` | ścina w **tej** lokacji drzewo po drzewie, aż drzew zabraknie |
| `drwal start` | to samo, a potem **jedzie wozem** do następnej lokacji lasu i tak dalej |
| `drwal start e` | jw., pierwszy krok na wschód |
| `drwal stop` albo **F9** | stój |
| `drwal` | karta: ile ściąłeś, gdzie było najwięcej bali |
| `drwal zasieg 6` | jak daleko (kroków od startu) wolno mu odjechać; `0` = bez limitu |
| `drwal odstep 120` | lokacje wycięte w ciągu tylu minut przejeżdża bez zatrzymania |
| `drwal obszar wl` / `wyl` | trzymaj się obszaru, w którym zacząłeś (domyślnie tak) |
| `wl drwal` | od środka: faza, timery, ostatnie zdarzenia |

Jak to wygląda w jednej lokacji (dokładnie Twoja kolejność z logów):

1. `zejdz z wozu` (jeśli na nim siedzisz),
2. `ociosaj drzewo` — gdy leży tu ścięte drzewo (7.10 po południu zaczynałeś
   od „Dorodna sosna." — 2 bale bez ścinania),
3. `zetnij drzewo` i **czeka**, aż drzewo padnie („…z przerazliwym trzaskiem
   pada na ziemie."); w trakcie ścinania nic nie wysyła,
4. `ociosaj drzewo`, aż gra powie „Nie mozesz juz bardziej obciosac tego
   drzewa." — każde ociosanie to jeden bal na ziemi (z drzewa wychodzi 0–6),
5. `wez bale` + `wloz bale do wozu`, aż na ziemi nic nie zostanie (udźwigniesz
   4, więc przy 6 balach robi to dwa razy),
6. następne drzewo. Gdy gra powie „Nie widzisz takiego drzewa w okolicy.",
   lokacja jest wycięta.

`drwal start` wsiada wtedy na wóz (`wejdz na woz`) i jedzie dalej tym samym
silnikiem co łazik — z mapą, omijaniem ślepych uliczek i zasięgiem. Wóz jedzie
z Tobą tylko, gdy na nim siedzisz, więc **żaden ruch nie idzie bez wozu**.
Lokacje, które nie są lasem (ścieżka, trakt), tylko przejeżdża. Na koniec:
`(drwal) koniec - przejechalem caly las w zasiegu … sciete drzewa: N, bali: M`.

**Sam staje, gdy:**
- ktoś Cię zaatakuje (wilki!),
- spadnie Ci zdrowie,
- pęknie oskard („Musisz miec odpowiednie narzedzie by obciosywac drzewa."),
- nie ma tu wozu (wziął bale, a „Wloz co do czego?"),
- przyjdzie test antybotowy z mędrcem.

**Gdy jesteś zmęczony** („Jestes zbyt zmeczony by obciosywac drzewa.") — nie
staje, tylko **odpoczywa**: co minutę próbuje znowu, a gdy GMCP powie, że
wypocząłeś, wraca od razu. Po pół godzinie zmęczenia staje.

**Zanim wpiszesz `drwal start`:** stań w lesie przy wozie z zaprzęgniętym
kucem (`kuc zaprzeg`) i trzymaj oskard albo topór. Pierwszy raz patrz, co
robi, i trzymaj palec na F9.

**Czego nie wiem (nie ma tego w logach):**
- co gra mówi na `ociosaj drzewo`, gdy nic nie leży — zakładam „Nie widzisz
  takiego drzewa w okolicy." albo ciszę (oba działają),
- czy da się ścinać, siedząc na wozie — zawsze schodzę; gdyby ścinanie nie
  ruszyło, raz schodzę z wozu i próbuję jeszcze raz,
- co mówi **pełny wóz** — gdy gra odpowie coś nieznanego na `wloz bale do
  wozu`, drwal stanie i powie dlaczego,
- jak szybko las odrasta — stąd `drwal odstep`.

Twoje aliasy `/zt`, `/oc`, `/wbdw` działają jak dotąd.

**Czego nie sprawdziłem w grze:** niczego z tego — drwal chodzi w testach po
symulowanym lesie zbudowanym z Twoich logów z 7.10 (te same linie gry, ten sam
GMCP). Gdy wiersz `(drwal)` powie coś dziwnego, wpisz `wl drwal` i wklej mi to
razem z kawałkiem logu.

### Kolory walki — kto kogo i jak mocno

Od 27.09.2026 linie walki koloruje **jeden** skrypt, a nie cztery naraz.
Zasada jest prosta:

> **Barwa** mówi, **kto kogo** uderzył. **Jasność** mówi, **jak mocno**.

Zimne barwy = cios wychodzi od nas. Ciepłe = cios przychodzi do nas.

| barwa | co to jest | ile tego jest na ekranie |
|---|---|---|
| 🟦 **lodowaty błękit** | Twoje ciosy na wrogach | 29 % |
| 🟪 **fiolet** | ciosy Twojego najemnika na wrogach | 16 % |
| 🟥 **czerwień** | ciosy wrogów **na Tobie** | 5 % |
| 🟫 **piasek** | ciosy wrogów na Twoim najemniku | 44 % |

Te procenty to nie ozdoba — z nich wynika cała reszta. Stoisz w drugim
szeregu, więc ciosy w Ciebie to zaledwie 5 % tekstu walki (i tylko 227 z nich
faktycznie weszło w czterech logach). Dlatego **czerwień jest zarezerwowana
wyłącznie dla nich** i tylko ona dostaje tło, gdy cios jest zabójczy.
A ciosy w najemnika, czyli 44 % wszystkiego, co się przewija, są z założenia
**przygaszone** — bo 11 194 z tych 13 326 linii to ciosy, które w ogóle nie
weszły (tarcza, parowanie, zbroja). Nie ma po co ich czytać.

Jasność idzie od 0 do 9, a przed linią stoi **jedna cyfra** w barwie osi — dwa znaki zamiast dawnych
jedenastu (`[CIOS 4/8] `). Skala jest jedna dla wszystkich rodzajów ciosu:
wcześniej ten sam cios pokazywał się raz jako `4/8`, a raz jako `4/7`, bo gra
ma pięć osobnych drabin opisów ran o różnej długości i każdy skrypt dzielił
przez inną liczbę. Zero znaczy „cios **nie wszedł**" — unik, parowanie,
zastawa tarczą, zbroja; dziewiątka to trup i tylko ona dostaje tło.

Co znaczy która cyfra — wypisuje `wl kolory`, a dla pamięci tutaj:

```
0  cios nie wszedl        5  spora rana
1  nikla ranka            6  gleboka rana
2  niewielka rana         7  paskudna rana
3  zauwazalna rana        8  prawie smiertelna
4  dotkliwa rana          9  trup
```

Słowa poza „dotkliwą" są **własne gry** — to drabina ran manewru szermierza,
przeliczona na wspólną skalę. Opis jest orientacyjny: jedna skala niesie
siedem drabin gry, więc „5" z miecza i „5" z obucha to nie musi być dokładnie
to samo. Chodzi o to, żeby dały się porównać dwa ciosy.

Osobną barwę dostaje **ogon linii o żywiołaku Twojej broni** („zmrozone cialo
peka", „cialo wokol rany kamienieje", „niebieskie iskry wyladowan skacza po
ranie"). To cecha broni, nie ciosu — i dotąd nie miał koloru w ogóle, choć
w czterech logach jest tego 2 667 linii.

| komenda | co robi |
|---|---|
| `wl kolory` | cała paleta na ekranie: cztery osie, dziesięć szczebli, żywiołaki, liczniki sesji |
| `wl kolory jasnosc 1` | cała paleta o szczebel jaśniej (zakres −3…3; zapamiętuje się na stałe) |
| `wl kolory znaczniki wyl` | zdejmuje cyfrę z przodu linii |
| `wl kolory surowe` | co skrypt zobaczył w ostatnich liniach — do zgłaszania błędów |

**Jeśli któryś odcień Ci nie leży** — nie trzeba grzebać w kodzie. Zacznij od
`wl kolory jasnosc 1` albo `-1`; jeśli to nie wystarczy, powiedz mi, która oś
i w którą stronę, a przestawię rampę.

**Co zostało wygaszone.** Żeby po linii szedł jeden malarz, a nie kilku,
zestaw przy każdym `reload` wyłącza kolorowanie walki z paczki
`warlock_scripts` (foldery `bez_obrazen`, `ciosy_obrazenia`, `spece` oraz
triggery `zgony`, `ataki`, `opis_walki`) i Twój trigger `niewielkie rana`,
który malował **całą** linię na jeden zielony 635 razy, bez względu na to, kto
kogo uderzył. Nie ruszamy niczego, co wysyła komendy: `gonienie` (pogoń za
uciekającym), `kosztownosci` (zbieranie łupu), `Magia rzucanie`, kondycja,
GMCP, mapper.

> **Statystyki `/stats def`** (chybione, uniki, parowanie, tarcza, zbroja,
> trafienia) liczyły właśnie te wygaszone triggery. Teraz liczy je nasz
> moduł i dopisuje do tej samej tabelki, więc `/stats def` ma działać dalej —
> ale to jedyna rzecz w tej zmianie, której nie umiem sprawdzić poza grą.
> Jak wpiszesz `/stats def` po pierwszej walce i liczby będą rosnąć, to jest
> dobrze; jak staną na zerach — powiedz.

> Wygaszanie robi **kod**, przy każdym `reload`, a nie jednorazowa flaga
> w profilu. Tak musi być, bo paczka ma własny auto-updater
> (`/aktualizuj_skrypty`) i po aktualizacji flaga w profilu wróciłaby na
> swoje miejsce. Flagę można dołożyć dodatkowo, przy **zamkniętym** Mudlecie
> (`tools/profil_wylacz_przejete.py`) — wtedy stare kolory nie wrócą nawet
> wtedy, gdy zestaw się nie załaduje.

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
   **Numeracja ma sufit** (poprawione 26.09.2026): numery szły w górę po
   każdym `wez sloik z plecaka`, a w dół schodziły tylko wtedy, gdy słoik
   naprawdę wracał do plecaka — a zwykle zostaje w rękach. Przez to
   w bazie stała reguła `Jemiola → 23.` przy **jednym** słoiku, a taki numer
   nie istnieje: zestaw po cichu pomijał całą wysyłkę i zioło zostawało
   w rękach bez słowa. Teraz prawdę mówi `i`: linia „Masz przy sobie …"
   wylicza słoiki, które niesiesz luzem (te w plecaku to zapas i nie mają
   numerów), a reguły i liczniki wyżej niż ta liczba wracają na ziemię —
   z głośnym komunikatem, żebyś mógł je ustawić na nowo
   (`sloiki regula jemiola = 1`).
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
| na pokładzie balonu (lokacja „Kosz."), kapitan krzyczy „Dolecielismy…" | `/y` (Twój alias wysiadania). Na ziemi ten sam krzyk nic nie robi — kapitan krzyczy tak samo, gdy balon przylatuje do Ciebie |
| **statek**: „Niewielki statek wplywa do przystani." albo statek już stoi przy pomoście („Niewielki statek." w opisie lokacji) | `zz;wmzp;kup bilet;wejdz na statek;nawezwij;wmdp`. Twój `/t` jest o balonie — przy statku `wejdz na zeppelin` i `wejdz na balon` dostawały „Wejdz gdzie ?", a `wejdz na statek` trzeba było dopisywać z ręki |
| **na pokładzie statku** (lokacja „Poklad."), gra pisze „Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg." | `zejdz ze statku`. Nie `/y` — ten alias zna tylko zeppelin i balon. Zaczepiamy się o zdanie gry, bo krzyk kapitana każda rasa przekręca po swojemu („Doplunelismu du purtu wh Ungir-garze!", „Doplynelismmy do mrrr, prrrzystani na Wyspie Edorrral!") |
| woda (GMCP, nazwa „Przy studni" albo miejsce już znane) | Ty: `f` (Twoja seria picia). Gdy gra odpowie „Pijesz wode z misy" (albo „ze zrodelka", „z jeziorka", „Ostroznie schodzisz do oczka wodnego i pijesz wode…" — tak mówi Jasna dżungla na Wyspie Edorral), najemnik dostaje `narozkaz napij sie z misy`, a źródło zostaje zapamiętane dla tego miejsca — następnym razem oba pijecie od razu. W nowym miejscu, gdzie woda jest pewna (GMCP), a źródła jeszcze nie znamy, zestaw bierze je z **lokacji o tej samej nazwie** — każda „Jasna dzungla" ma to samo oczko wodne. Gdyby trafił źle, pierwsze „Pijesz wode z…" poprawi to samo |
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

### Łowiectwo — oprawianie ciał i wiedza o gatunkach

Do tej pory oprawiał to alias `/low`: 24 komendy `wytnij X z ciala` plus
`przeszukaj cialo`, a trigger `lowca` (na słowie „Wycinasz") wysyłał całą serię
od nowa po każdym udanym cięciu. Kłopot jest w tym, że **wycinanie to czynność
czasowa** — z 25 komend wykonuje się zawsze jedna: pierwsza, która ma co ciąć.
Reszta dostaje „W ciele X nie ma niczego takiego." albo „W tej chwili wykonujesz
inna czynnosc". W logu z 26.09 wyszło z tego ~1100 komend do serwera na 35
wycięć. Dwa dalsze triggery profilu („w ciele nie ma", „wykonujesz inna
czynnosc") istniały tylko po to, żeby ten zgiełk zniknął z ekranu.

Teraz robi to moduł: **jedna komenda i czekanie na odpowiedź**. Dzięki temu wie,
co z czego wyszło — a to jedyna rzecz, której nie widać, gdy seria leci na oślep.

**`ctrl+L`** (albo `lowiectwo tnij`) — oprawia **wszystkie ciała leżące tutaj**,
po kolei. Drugie naciśnięcie przerywa.

**Dlaczego „wszystkie" (29.09.2026).** Zgłoszenie: *„mogę ciąć z jednego ciała
tylko, tego które zabiłem jako ostatnie"*. Tak właśnie działa gra: gołe
`wytnij … z ciala` trafia w **ostatnio zabitego** — świeże ciało staje na
początku stosu, dokładnie jak świeżo wzięty przedmiot. Zmierzone na logu
`2026-09-29#20-20-36`: przy trzech trupach w lokacji wszystkie cięcia poszły
w zabitego najpóźniej, a **49 z 60 ciał wyszło z lokacji nietkniętych**.

Do pozostałych gra pozwala sięgnąć liczebnikiem — `wez miecz z drugiego ciala`
odpowiedziało `Bierzesz wysluzony masywny miecz z ciala prostonosego
zielonowlosego orka.`, więc forma jest potwierdzona odpowiedzią gry.

Koniec wyznacza **gra**, nie licznik zabić: gdy kolejnego ciała nie ma, mówi
`Nie ma tu niczego takiego.` Licznik zabić i tak by się rozjechał — pogrzeb
(Twój alias `/zsk zskpogrzeb cialo` udał się 622 razy w logach) i rozkład
zabierają ciała spod ręki. Dlatego moduł czyta nazwę ciała z **każdej**
odpowiedzi (`Wycinasz … z ciala X`, `W ciele X nie ma niczego takiego`) i gdy
trafi na ciało, które już obrobił, przeskakuje na następne. Wejście do nowej
lokacji zeruje rejestr; `wl lowiectwo` pokazuje, co leży pod nogami.

Jak to leci (od 2.10.2026 — **najpierw przeszukanie**):

1. `przeszukaj cialo` (dla kolejnych ciał `przeszukaj drugie cialo`,
   `trzecie`… — ta sama forma, co Twoje `ob drugie cialo`). Gra mówi, co
   **jeszcze** jest w ciele:
   ```
   Zaczynasz przeszukiwac cialo krzywozebego pobliznionego hobgoblina.
   Po dokladnym przeszukaniu ciala stwierdzasz, ze moglbys sprobowac wyrwac
   lub wyciac dwie rzepki oraz upuscic troche krwi.
   ```
2. Z tej listy **zawsze `wytnij`, nigdy `wyrwij`** (Twoja decyzja — na
   `wyrwij lopatke` gra odpowiada „Uzyj noza") i zawsze w **pojedynczej**:
   `wytnij rzepke z ciala`, nie `rzepki` — 29.09 `wytnij kosci` dostało „nie ma",
   a `wytnij kosc` zadziałało. Tyle razy, ile gra podała („dwie rzepki" = dwa
   cięcia, „piec paznokci" = pięć).
3. „Nie udalo ci sie znalezc niczego interesujacego." znaczy **pusto** —
   od razu następne ciało, bez jednej próby. W logach 64 razy i ani razu
   potem nic z takiego ciała nie wyszło.
4. Części, które ten gatunek już kiedyś oddał, a o których przeszukanie
   **jeszcze nigdy** nie wspomniało (np. oko, serce, mięso, skóra), moduł po
   liście sprawdza jedną krótką próbą — nie wiemy jeszcze, czy przeszukanie je
   w ogóle zgłasza. Gdy któraś wyjdzie, choć listy w niej nie było, powie to:
   `przeszukanie nie wymienilo 'oko', a wyszlo`. Każda lista z gry (także z
   Twojego ręcznego przeszukania) uczy go, którym częściom przeszukanie można
   ufać — wtedy przestaje je sprawdzać.
5. Krwi („upuscic troche krwi") nie ruszamy — to nie cięcie.
6. Na koniec jedna linia: co wyszło i ile. Mięsa i skóry schowasz swoim `ctrl+M`.

Dlaczego tak: w logach z 29.09 jest **12 takich list** i **każda** wymieniała
części, których moduł nie próbował — miał je za „pudło" po innych ciałach tego
gatunku, a co jest w ciele, różni się od ciała do ciała. Wycinałeś je potem
ręcznie (`wytnij rzepke z ciala` → „NOWE: hobgoblina oddaje rzepke").

Dawny sposób — próby część po części, bez przeszukania — zostaje pod
`lowiectwo przeszukuj wyl`, a moduł sam wraca do niego, gdy gra nie odpowie
na `przeszukaj`. Opis prób niżej („Pudło nie jest wieczne") dotyczy właśnie
jego.

#### Pudło nie jest wieczne

To, co da się wyciąć, zależy od umiejętności łowiectwa — więc „w tym ciele tego
nie ma" może znaczyć „jeszcze nie potrafisz". Dlatego każde pudło zapisuje się
ze **znacznikiem umiejętności**, a nie na zawsze. Moduł liczy awanse sam, po
komunikacie „Czujesz ze twoje umiejetnosci w lowieniu dzikich zwierzat poprawily
sie." — `umiejetnosci` podaje tylko słowo („lowiectwo: poprawnie"), a ono nie
drgnęło ani razu przy trzech awansach, więc jest bezużyteczne jako miara.

Kolejność prób przy każdym nowym ciele:

| kolejność | powód | co to znaczy |
|---|---|---|
| 1 | `pewne` | ta część już z tego gatunku wychodziła (najwięcej wycięć pierwsze) |
| 2 | `nowe` | nigdy tu nie próbowana — najpierw te, które oddaje najwięcej innych gatunków |
| 3 | `awans` | próbowałem, nie wyszło, ale od tamtej pory umiejętność poszła w górę |
| 4 | `ponowka` | nie wyszło, lecz minęło 5 ciał tego gatunku — umiejętność rośnie też bez komunikatu |
| — | pomijane | nie wyszło niedawno, przy tej samej umiejetności |

Czyli: **jedno ciało na gatunek niczego nie zamyka.** Cisza gry też nie jest
pudłem (mógł ją zjeść inny skrypt), a „nie ma niczego takiego" *po* udanym
cięciu tej samej części znaczy tylko „więcej tu nie ma" — nie trafia do wiedzy
o gatunku.

#### Co wiem i gdzie jeszcze można odkrywać

`lowiectwo` — spis gatunków: ile ciał oprawiłem, ile części znam, ile jeszcze
**nieznanych**, i co z nich wychodzi. Ta kolumna „nieznan" jest tu po to, żeby
było widać, gdzie umiejętność może jeszcze podskoczyć: najwięcej do zyskania
tam, gdzie „cial" mało, a „nieznan" dużo.

`lowiectwo jaguar` — karta gatunku: każda część, ile razy wyszła, ile razy nie,
co moduł zrobi następnym razem i jak nazywa się rzecz, która z niej wypada
(skóra nosi przymiotniki moba: „czerwonozolta ogromna skora", ząb nie:
„zab jaguara").

Start nie jest od zera — z Twoich 41 logów wyczytałem 33 pary gatunek–część,
które gra już potwierdziła wycięciem: jaguar (8 części), lampart (5), puma (4),
ocelot (3), strzyga (4), ghoul (3), zombie (2), kościej, pajęczyca, pająk,
jaszczur.

| komenda | co robi |
|---|---|
| `ctrl+L`, `lowiectwo tnij` | oprawia **wszystkie** ciała tutaj, od ostatnio zabitego; drugie naciśnięcie przerywa |
| `lowiectwo tnij 2` | tylko drugie ciało na stosie (`1` = ostatnio zabite, czyli zachowanie sprzed 29.09) |
| `lowiectwo stop` | przerywa |
| `lowiectwo` | spis gatunków |
| `lowiectwo [gatunek]` | karta jednego gatunku (wystarczy fragment nazwy) |
| `lowiectwo auto wl` | zaczyna sam po „Rytual ten podziala tylko na ciala humanoidow" — gra mówi tym zdaniem, że przed Tobą zwierzę. Domyślnie **wyłączone**. Od 2.10.2026: **w walce nie tnie** — czeka, aż nikt Cię nie bije (wycinanie blokuje leczenie Gorzoma), a łazik czeka z ruchem, aż oprawianie się skończy |
| `lowiectwo przeszukuj wl` / `wyl` | `wl` (**domyślnie**, od 2.10.2026): najpierw `przeszukaj cialo`, potem `wytnij` tylko tego, co gra wymieni. `wyl`: dawne próby część po części |
| `lowiectwo czesc +grzywe` / `-grzywe` | dołóż albo zdejmij część z listy prób (lista jest Twoja z `/low`, bez wariantu `wyrwij` — na niego gra odpowiada „Uzyj noza") |
| `/om` | **odłóż z siebie wszystkie części ciała** wycięte z ciał (komenda gry `odloz`) |
| `lowiectwo mnoga` | tabela liczby mnogiej części (to ona buduje `/om`) |
| `lowiectwo mnoga ucho = uszy` | naucz formy dla nowej części |
| `wl lowiectwo` | epoka umiejętności, co oprawiam teraz, liczniki sesji |


**`/om` — odłóż części ciała (29.09.2026).** Jedna komenda wykłada z Ciebie
**wszystko, co wycięto z ciał** — komendą gry `odloz`, bez chowania czegokolwiek
do pojemnika:

```
odloz skory; odloz miesa; odloz nerki; odloz uszy; … ; odloz pancerze
```

22 rodzaje, po jednym na komendę. Czego akurat nie masz przy sobie, gra kwituje
niegroźnym `Odloz co?`.

Lista **nie jest przepisana na sztywno** — liczy się z tej samej listy części,
według której moduł tnie. Gdy dołożysz część (`lowiectwo czesc +grzywe`),
wejdzie do `/om` sama.

Jest jeden haczyk: wycinasz w liczbie **pojedynczej** (`wytnij ucho z ciala`),
a odkładasz w **mnogiej** (`odloz uszy`), a polskie formy są nieregularne —
`ucho→uszy`, `oko→oczy`, `kieł→kły`, `ząb→zęby`. Żadna reguła tego nie wyliczy,
więc formy są wypisane wprost: nazwy wzięte z Twojego wpisu `/sak` (stąd komplet
22 rodzajów), a potwierdzone Twoimi własnymi komendami z logów — `odloz czaszki`,
`odloz kly`, `odloz uszy`, `odloz zeby`, `odloz miesa`. Dla **nowej** części
moduł powie głośno, że formy nie zna, i użyje pojedynczej — wtedy:

```
lowiectwo mnoga grzywe = grzywy
```

Zapamięta ją na stałe. `lowiectwo mnoga` bez argumentów pokazuje całą tabelę
i od razu wypisuje, czego brakuje.

> Dwa triggery Twojego profilu zostały **wyłączone** (nie skasowane):
> `lowca`, bo wysyłał `/low` i biłby się z modułem o to samo ciało, oraz
> `w ciele nie ma`, bo kasował z ekranu (`deleteLine`) właśnie te linie, z
> których moduł się uczy. `wykonujesz inna czynnosc` **został** — pierwsze
> wystąpienie zawsze przepuszcza, a tylko ono jest potrzebne. Sam alias `/low`
> działa dalej, gdybyś chciał wrócić do starego sposobu — i **moduł i tak się
> wtedy uczy**: linia „Zaczynasz sprawnie wycinac skore z ciala…" mówi mu
> wszystko, czego potrzebuje, więc Twoje własne cięcia też dopisują się do
> wiedzy o gatunku (bez zliczania ciał).

### Bossowie — kto jest bossem, co nosi, kiedy ostatnio padł

Zbrojownia zbiera, co nosi i zostawia każdy mob — bossowie też. Ten moduł
dokłada to, czego tam nie było: **słownik** (który mob jest bossem),
**dziennik zabić** (kiedy i gdzie padł) i **alarm** przed walką.

Słownik (`modules/wiedza/bossowie.lua`) ma dwie warstwy:

- **Tabliczki kapitana balonu** (`zapytaj karla o bossow`): rejestr bossów
  gry po **przydomkach** — Śródziemie 35, Orchia 25 („Krol Minotaurow",
  „Mastah, Szef Karlow"). Gra nigdy nie wypisuje przydomka przy zabiciu,
  więc sam przydomek nie mówi, jak mob nazywa się w walce.
- **Rozpoznane moby** — 15 wyczytanych z Twojej bazy (rytuały i oceny,
  rzeczy w poświacie, imiona własne). Dziewięć z nich ma dopasowany przydomek
  (Mastah, Uguluk = Przywódca Goblinów spod Samotnej Góry, okrutny kobold =
  Herszt Koboldów, stara mumia = Mumia w kurhanie, gobor = Przywódca Goborów,
  troll z Jaskini2 = Ogromny Troll z Jaskini za Wodospadem, ożywieniec
  = Ożywieniec na pustyni, **dziki szalony kmaran = Mroczny Kmaran Sithe**,
  dumny władczy hobgoblin = Władca Hobgoblinów z Zamku — ten ostatni to
  domysł, „(?)"). Sześciu na tabliczkach **nie ma**
  (minotaur i rycerz z Ruin, Eoman, hobgobor, uruk, ogr) — karta mówi wtedy
  „brak na tabliczce".

**Mroczny Kmaran Sithe** (dopisany 26.09.2026) to „dziki szalony kmaran"
z Wyspy Edorral (obszar „Sithe, lokacje"). Poznać go po broni: **azurowe
smolistoczarne ostrze otoczone delikatna blekitna poswiata** — wiki wymienia
je wśród unikatów jako broń Przywódcy Sithe (magia powietrza, +uniki), i był
jedynym kmaranem z rzeczą w poświacie na całej wyspie. Nosi komplet
drewniany posrebrzany (pancerz, naramienniki, nagolenniki, karwasze),
w ciele była morska turkusowa książka. Bije magią powietrza („Bezsilny
podmuch wiatru otacza trafione miejsce") i dobrze unika.

**51 przydomków jest jeszcze bez twarzy.** Gdy zabijesz bossa, którego zestaw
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
| `kalendarz ustaw 12:00` | **tylko po restarcie serwera**: ustawia godzinę gry ręcznie (dzień zostaje). **Weź godzinę ze słońca, nie z `czas`** — przy rozjeździe zegara linia o wschodzie/zachodzie podaje teraz gotową komendę („zachod slonca o 18:08 czasu gry zamiast o 17:00 … albo od razu: kalendarz ustaw **17:00**"). 26.09 tej podpowiedzi jeszcze nie było: gra napisała tylko „zamiast o 17:00", a wpisane z rozmytego `czas` `kalendarz ustaw 19:00` odsunęło zegar o dwie godziny w drugą stronę. **Nie ustawiaj z odpowiedzi na `czas`** — jest rozmyta: tuż po wschodzie gra mówi „między piątą a siódmą", a jest ok. 06:00. 21.09 `kalendarz ustaw 07:00` przesunął dobry zegar o godzinę gry do przodu — moduł ogłosił pełnię 5 min za wcześnie i uznał, że żaden model nie pasuje. Zegar stroi się sam: z wschodów/zachodów i z **przeskoku fazy księżyca** (dwa `ob ksiezyc` po obu stronach północy gry — faza zmienia się dokładnie o 00:00, więc to pomiar co do minuty) |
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

**Walka nie zatrzymuje łazika — czeka.** (Zmiana z 27.09.2026; wcześniej
stawał na dobre i trzeba było wpisywać `lazik start`.) Gdy ktoś Cię zaatakuje
(„X atakuje cie!", „przebija sie przez twoja obrone", „Koncentrujesz sie na
walce"), łazik **zamiera**: nie wysyła do gry ani jednej komendy, bo postać
bije się sama. Wraca do szukania po 4 sekundach ciszy od chwili, gdy gra
powie, że walka się skończyła:

- `Zabiles <mob>.` — Ty dobiłeś,
- `Gorzom zabil <mob>.` — najemnik dobił (sprawdza, że to **Twój** najemnik),
- `Uspokajasz sie.` — najpewniejszy znak: pada po **ostatnim** przeciwniku
  (w 48 logach 505 razy, a trupów było 2327 — jeden na walkę, nie na trupa),
- `Uciekles <mob>.` / `Udalo ci sie gdzies uciec!` / `Twoja trwoga mija.` —
  wyszedłeś z walki, także po panice.

Gdy zaraz po trupie gra weźmie następnego przeciwnika, powrót się odkłada —
i tak aż do końca. Jeśli GMCP mówi, że ktoś nadal Cię bije, czeka dalej
(najwyżej ~30 s ponad to). Po `Wpadasz w panike!` gra sama wyrzuca Cię
z lokacji — łazik o tym wie, więc nie uzna tego za Twój ręczny ruch; po
wylądowaniu szuka tam, gdzie wypadł. Nie chcesz tego? `lazik po-walce wyl`
przywraca dawne zachowanie (walka = stop).

**Kiedy staje sam.** Mało zdrowia (GMCP), **śmierć najemnika**
(„… zabil Gorzoma." — wtedy trzeba wynająć nowego, więc łazik nie idzie
dalej sam), **ruszyłeś się sam** (nowa lokacja bez jego komendy — łazik nie
przechwytuje Twoich kierunków, więc każdy Twój ruch go zatrzymuje) i walka,
która trwa dłużej niż 5 minut. Gdy zgubisz najemnika („Gdzies po drodze
zagubiles Gorzoma."), czeka do 30 s, aż dobiegnie („Gorzom wbiega lekko
zdyszany."). Gdy jesteś zmęczony (GMCP, próg „nieco wyczerpany"), robi pauzę
i sprawdza co 20 s. Pełny słoik — ostrzega raz (zioło zostaje w rękach;
`sloiki regula … = 2`).

**Wpadnięcie do wody.** Na Martwych Bagnach ziemia usuwa się pod nogami:
„Muliste podloze pod twoimi stopami obsuwa sie, wciagajac cie do padolu
z metna, czarna woda!" — i stoisz w wodzie, z której jedyne wyjście nazywa się
`brzeg`. To jest groźne: po kilku turach na powierzchni postać tonie
(„Jestes pod woda.") i zaczyna się topić („Dlawisz sie woda, a twoje pluca nie
maja czym oddychac." — w Twoim logu z 27.09 jedenaście razy pod rząd).

Łazik reaguje **od razu**, w 0,2 s po tej linii: wysyła `brzeg`, a jeśli nic
się nie zmieni — ponawia (najwyżej 6 razy, potem staje i mówi, żebyś wyszedł
ręcznie). Po „Przeplywasz na brzeg." wraca do roboty w tej samej lokacji.
Zioło, które gra znalazła już w wodzie (szukanie zaczęte przed wpadnięciem
kończy się normalnie), jest policzone.

W praktyce (trzy wpadnięcia 27.09, za każdym razem tak samo) **dwa pierwsze
`brzeg` gra odbija**: wpadasz w trakcie `szukaj ziol`, a szukanie to czynność
czasowa — „W tej chwili wykonujesz inna czynnosc". Przechodzi to trzecie,
po wyniku szukania. Odbite próby nie liczą się do tych sześciu (inaczej dłuższa
czynność zjadłaby cały limit), a ponowienie po odbiciu idzie szybciej — 1,5 s.
Całe wyjście zajmuje więc ok. 6 sekund i postać **nie zaczyna nawet tonąć**
(w logu z 13:12 ani razu nie było „Jestes pod woda.").

Dlaczego po tekście, a nie po mapie: **gra nie mówi GMCP, że jesteś w wodzie**.
Sprawdziłem to na Twoich danych — zioło znalezione w wodzie zapisało się
w bazie na lokacji bagna, w mapie łazika (1768 lokacji) nie ma ani jednej
oznaczonej jako woda, a wyjście `brzeg` nie pojawiło się w żadnym zestawie
wyjść z GMCP. Dla wody, która **jest** osobną lokacją (jeziora, rzeki), łazik
ma drugą drogę: wyjście nazwane `brzeg` w wyjściach z GMCP.

**Pełnia.** W oknie kwiatu paproci (kalendarz) zamiast `szukaj ziol` wysyła
`szukaj paprotki` — wyłączasz przez `lazik paprotka wyl`.

| komenda | co robi |
|---|---|
| `lazik` | karta: gdzie jest, co zrobi, które wyjścia jeszcze do sprawdzenia, liczniki przebiegu, ustawienia |
| `lazik start` | rusza stąd (najpierw szuka tu). Po `lazik stop` albo po zatrzymaniu (mało zdrowia, śmierć najemnika, Twój ruch) — **wznawia** ten sam przebieg (pamięta, co przeszukał), jeśli stoisz tam, gdzie stanął, albo w lokacji już przeszukanej; z obcego miejsca zaczyna nowy. Po „przeszukałem wszystko" (i z innego obszaru niż start) — **zawsze nowy przebieg** (od 5.10.2026; wcześniej wznawiał skończony i od razu stawał) |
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
| `lazik po-walce wl\|wyl` | co robić, gdy zaczyna się walka: **wl** (domyślnie) = czekaj i po walce wróć do szukania; **wyl** = zatrzymaj się, jak przed 27.09.2026 |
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

**Sprawdzone w grze 27.09.2026** (log `2026-09-27#13-12-10`: 65 lokacji,
322 znaleziska): **30 walk → 30 powrotów** do szukania (14 po „Uspokajasz sie.",
16 po „Zabiles"), **3 wpadnięcia do wody → 3 wyjścia** na brzeg, ani razu
„ruszyles sam", jeden stop — i to ten dobry: „przeszukalem wszystko
w zasiegu: lokacji 65, znalezisk 157". Jeśli kiedyś coś nie zagra, wklej mi
kawałek logu razem z `wl lazik` — wiersz `walka` pokazuje, na co czeka, a wiersz
`woda`, ile prób `brzeg` poszło, ile gra odbiła i kiedy była ostatnia linia z wody.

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
- **najemnik wpada w panikę** albo ucieka (w trybie zasłony to koniec zasłony);
- **najemnik ginie** — wtedy staje natychmiast i się nie rusza (dalej biłby się sam);
- Twoja kondycja spadła do progu `hpStop` (5/13) **przy wyłączonym odwrocie** — z włączonym (domyślnie) robi wtedy odwrót, nie stop;
- odwrót się nie udał: wszystkie wyjścia zablokowane, trzy lokacje bez chwili spokoju, albo drugi odwrót z tej samej lokacji w niecałe dwie minuty;
- walka trwa dłużej niż 10 minut albo w grze zapadła cisza na 45 s przy żywym wrogu;
- brak `gmcp.Objects` (czyli nie wie, kto stoi w lokacji).

**Zanim zacznie walkę**, sprawdza kondycję: przy 10/13 i niższej **czeka
w miejscu**, aż się wylizesz (sprawdza co 20 s), i dopiero wtedy atakuje.
Zmęczenie pauzuje tak samo, jak w trybie zielarskim.

**Leczy najemnika.** Gdy jego kondycja spadnie o **dwie kreski** (11/13 lub
niżej), wysyła `/mlekn` — Twój własny alias. Zna oba cooldowny z logów
(„W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon"
i „Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy"), więc nie strzela
w kółko. Szczegóły — razem z maną i odwrotem — niżej. Wyłączasz przez
`lazik exp lecz 0`.

**Kółko po odrodzeniu.** Po obejściu całego expowiska wraca do lokacji
wyczyszczonych ponad 8 minut temu i zaczyna nową rundę — bez końca, dopóki
nie wciśniesz F9. `lazik exp odstep 0` = jedno przejście i koniec (ramka
„EXP - KONIEC PRZEJŚCIA"; F10 zaczyna wtedy nowe przejście). Szczegóły
i to, co się zmieniło 5.10.2026 — niżej, „Koniec przejścia".

**Łupu nie zbiera** — robi to Twój własny trigger z profilu („kosztownosci":
`wez kosztownosci z ciala;wloz monety do plecaka;…;/zsk`, 1084 razy w logach).
Łazik tylko **czeka**, aż ta paczka komend i rytuał pogrzebowy ucichną, i
dopiero wtedy rusza dalej. Od 2.10.2026 czeka też, aż skończy się **oprawianie
ciał** (`lowiectwo`) i **Twoja modlitwa** — ruch w ich trakcie gra odbija albo
przerywa czar.

| komenda | co robi |
|---|---|
| `lazik exp` | karta: kto stoi w lokacji, kogo wolno bić, kondycja moja i najemnika, szereg, liczniki, wszystkie ustawienia |
| `lazik exp start [kierunek]` / **F10** | rusza stąd. F10 drugi raz = stop |
| `lazik exp stop` / **F9** | zatrzymuje |
| `lazik exp tryb sam` \| `zaslona` | dwa tryby (wyżej) |
| `lazik exp magia wl\|wyl\|auto\|nie` | czary: `wyl` = **nic nie czaruje** (ani lancy, ani leczenia), `auto` = lanca wg many (**domyślne**), `wl` = lanca zawsze, `nie` = listy `mustaw` nie ruszam |
| `lazik exp czekaj [s]` / `lazik exp czekaj tu wl\|wyl` | zasadzki: ile sekund czekać w pustej lokacji — **tylko w regionach, gdzie gra je zapowiada** (Moria i te, których się nauczy); `lazik exp czekaj` = karta |
| `lazik exp cele` | lista dopuszczonych gatunków w tym obszarze, skąd się wzięła, i co stoi w lokacji poza listą |
| `lazik exp cele +gobor` | dopuść gatunek w tym obszarze; `-gobor` = zabroń (Twój wpis wygrywa z historią) |
| `lazik exp lecz [0..13]` | kondycja najemnika, przy której leczysz go `/mlekn` (domyślnie **11** = dwie kreski, `0` = nie lecz) |
| `lazik exp leczmnie [0..13]` | to samo dla siebie (`/mlek`; domyślnie wyłączone) |
| `lazik exp wsparcie wl\|wyl` | po każdym nowym celu wysyłaj `/nw` (`narozkaz wesprzyj`), żeby najemnik bił to samo. Domyślnie **wyl** |
| `lazik exp wesprzyj [s]` \| `wl` \| `wyl` | odwrotnie: **Ty** wspierasz najemnika. Gdy Twój cel ucieknie albo przez 10 s nie wyprowadzisz ciosu, łazik wysyła `wesprzyj najemnika` (szczegóły niżej). Domyślnie **10 s**; `0` albo `wyl` = nie wysyłaj; samo `lazik exp wesprzyj` mówi, co ustawione |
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

**Czego nie robi:** nie rzuca lancy ani innych czarów poza leczeniem (gra bije
sama, runda po rundzie), nie oskórowuje (to teraz osobny moduł — `ctrl+L`),
nie wzywa nowego najemnika (kosztuje 30 złotych), nie celuje pojedynczo
(`zabij ob_…`) —
lokacja z mieszanką „wolno / nie wolno" jest pomijana, nie rozbierana na
cele.

#### Leczenie Gorzoma, mana i odwrót (od 27.09.2026)

Wcześniej moduł czekał z leczeniem do **7/13**, czyli aż Gorzomowi zejdzie sześć
kresek — trzy razy za późno. Twoja reguła to dwie kreski, więc próg to teraz
**11/13**. Nie jest to zgadywanie: jedno `/mlekn` leczy „kilka ran" (w Twoich
45 logach 246 razy) i tyle właśnie wraca. Rzucone o kreskę za wcześnie gra
kwituje „**jedna z ran**" — 59 razy na 305 leczeń Gorzoma, czyli co piąte
rzucenie było w połowie zmarnowane. `wl exp` pokazuje oba liczniki, więc widzisz,
czy próg trzyma się rzeczywistości.

**Moduł leczy tylko z drugiego szeregu.** Powiedziałeś: „z pierwszej linii staram
się nie leczyć, bo często czary wtedy nie wchodzą" — więc gdy leczenie jest
potrzebne, a stoimy z przodu, moduł najpierw wysyła `przejdz za najemnika` i leczy
dopiero po schowaniu się. Wyłącznik: `lazik exp ztylu wyl`.

**Siebie w walce nie leczy.** Jeden cooldown, dwóch pacjentów, a w logach stosunek
to 583 : 62 na rzecz Gorzoma. Poobijanego siebie załatwia odwrót (niżej).

**Mana zamiast leczenia.** „Czasami wybieram wejście przed niego, jak mam mało
many" — moduł robi teraz to samo: przy manie **2/11 i mniej**, gdy Gorzom jest
ranny, wysyła `przejdz do przodu` + `narozkaz przejdz do tylu` i zbiera ciosy na
siebie. Z pierwszego szeregu nie czaruje wcale (i tak nie ma czym). Gdy mana
wróci do **5/11**, chowa się za niego i znów leczy — albo wcześniej, **gdy Gorzom
wyzdrowieje**: nie ma już kogo leczyć, więc nie ma po co stać z przodu. Ten drugi
powód dołożyłem 29.09, bo bez niego się zakleszczało: w trzech logach „idę przed
Gorzoma" padło dwa razy, a „wracam za najemnika" **ani razu** — mana nie
dochodziła do 5/11, dopóki lanca siedziała na liście, więc moduł zostawał
w pierwszym szeregu na stałe i tankował bez leczenia. Mana pochodzi z tego samego
źródła, co Twoje okienko kondycji (`Char.Vitals`, 12 stopni).
Progi: `lazik exp mana [przód] [tył]`, `lazik exp mana 0 0` wyłącza.

#### Odwrót — ucieczka na leczenie i powrót

Do tej pory przy **5/13** moduł robił STOP. To nie ratunek: w logu z 26.09 po
komunikacie `(lazik) STOP - malo zdrowia (5/13)` siedem hobgoblinów biło dalej
przez 25 linii, a potem musiałeś uciekać cztery razy, bo każda kolejna lokacja
też była pełna — dopiero piąta („Przy zwodzonym moście") była cicha.

Teraz przy **7/13** moduł wychodzi z walki sam:

1. **Wyjście.** Wysyła kierunek — a to jest ucieczka, więc gra może odmówić:
   `X blokuje ci drogę ucieczki na Y` (7 razy w logach; raz potrzebowałeś
   czterech prób przy pięciu minotaurach). Wtedy próbuje innego wyjścia, a tej
   blokady **nie** zapisuje na całą sesję.
2. **Gdzie.** Najpierw drogą, którą przyszedł — tę lokację sam sprzątnął minutę
   temu. Potem wyjściami do lokacji, które sam wyczyścił (najświeższe pierwsze).
   Na końcu czymkolwiek, byle wyjść. **Nigdy** tam, skąd właśnie ucieka, ani tam,
   gdzie w tym odwrocie już był. Najwyżej trzy lokacje (`lazik exp odwrotkrokow`).
3. **Leczenie.** W cichej lokacji leczy siebie i Gorzoma do **11/13**, kogo
   bardziej brakuje — tego pierwszego. **Nie rusza się w tym czasie**: w ruchu
   czary nie wchodzą (`Nie możesz opanować otaczającej cię energii i ruchu
   jednocześnie` — 46 razy w logach). Jeśli ktoś w trakcie wejdzie i zaatakuje,
   ucieka dalej. Jeśli mana spadnie do zera, a kondycja wciąż niska — staje
   i mówi.
4. **Powrót.** Wraca po mapie tam, skąd uciekł, i bije dalej.

`Wpadasz w panike!` też tu należy: gra wyrzuca Cię sama, więc moduł tylko
uprzedza łazika (inaczej wziąłby to za ruch ręczny i stanął) i leczy się tam,
gdzie wylądujesz. Wcześniej panika była stopem.

**Kiedy jednak staje:** drugi odwrót z tej samej lokacji w niecałe dwie minuty
(„to expowisko jest na nas za mocne"), zablokowane wszystkie wyjścia, trzy
lokacje bez chwili spokoju, leczenie dłuższe niż pięć minut bez poprawy.

| komenda | co robi |
|---|---|
| `lazik exp lecz 11` | próg leczenia Gorzoma (11/13 = dwie kreski) |
| `lazik exp ztylu wl\|wyl` | czy czarować tylko z 2. szeregu (domyślnie **wł**) |
| `lazik exp mana 2 5` | przy 2/11 idę przed niego, przy 5/11 wracam; `0 0` wyłącza |
| `lazik exp odwrot wl\|wyl` | odwrót zamiast stopu (domyślnie **wł**) |
| `lazik exp odwrot 7 11` | przy 7/13 wychodzę, leczę się do 11/13, wracam |
| `lazik exp odwrotkrokow 3` | ile lokacji najwyżej na szukanie spokoju |
| `lazik exp leczmaks 300` | sekundy na leczenie, potem alarm |
| `wl exp` | faza (`walka` / `odwrot` / `leczenie` / `powrot`), kondycja i mana, liczniki odwrotów i „za wcześnie" |

> Tak było do 29.09.2026. Od tamtej pory listą `mustaw` zarządza moduł
> (`lazik exp magia`, niżej w „Magia w walce") — a `lazik exp magia nie`
> przywraca dawne zachowanie: lista zostaje Twoja.


#### Dlaczego zginął Gorzom i co się zmieniło (27.09.2026)

Stało się to na pierwszym przebiegu po tamtej przebudowie i był to **mój błąd**,
nie Twój. Log pokazuje go linia po linii:

```
(exp) 12 celow: dlugowlosy chudy hobgoblin, jednooki mlody hobgoblin, ...i 8 wiecej
gzabij wszystkich
przejdz do przodu
narozkaz przejdz do tylu
(exp) mana 0/11 - nie mam czym leczyc, ide przed Gorzom i zbieram ciosy na siebie
Alez jestes juz w pierwszym szeregu.
przejdz za najemnika            <-- to cofnęło mnie za niego
...około 600 linii ciosów...
Gorzom osuwa sie na ziemie w agonii.
Jednooki dojrzaly hobgoblin zabil Gorzoma.
```

Cztery rzeczy zawiodły jednocześnie:

1. **Nie było limitu celów.** Moduł wszedł w lokację z **dwunastoma**
   hobgoblinami i zaatakował wszystkich. W tym samym logu siedmiu dało się
   wyczyścić w 4:39, a przy trzynastu musiałeś uciekać sam.
2. **Nie było bramki many.** Mana była już **0/11**, czyli nie było czym leczyć
   Gorzoma — a to on stoi z przodu. Wejście w taką walkę to był wyrok.
3. **Zasłona kasowała świadome wyjście przed niego.** `gzabij wszystkich` planuje
   zasłonę na 1,5 s później; mana w tym czasie kazała mi wyjść przed Gorzoma,
   a ta zaplanowana zasłona cofnęła mnie za niego. Skończyło się tym, że Gorzom
   tankował, a ja stałem schowany bez many.
4. **Kondycja Gorzoma w ogóle nie była powodem odwrotu.** Moduł pilnował tylko
   **mojego** zdrowia — a mnie nic nie było, bo byłem schowany. Odwrót włączył
   się dopiero po jego śmierci, kiedy mnie zaczęli tłuc.

#### Co teraz pilnuje jego życia

**Nie wchodzi w lokację z więcej niż ośmioma celami.** Mówi wtedy głośno, ile
ich było, i idzie dalej. Jeśli celów **przybędzie** ponad limit w trakcie walki —
odwrót.

**Limit jest osobny dla każdego expowiska** (Twoja prośba z 28.09: „sa expowiska
gdzie mozemy bic 8 wrogow i jest OK, a sa takie gdzie 1 czy 2 to max").
Ustaw go nisko tam, gdzie jest ciężko, a w reszcie świata nic się nie zmieni:

| komenda | co robi |
|---|---|
| `lazik exp makscelow 2` | **w tym obszarze** (tym, w którym stoisz) najwyżej 2 cele; więcej — mija lokację |
| `lazik exp makscelow` | karta: ile obowiązuje tutaj, skąd to się wzięło, i spis obszarów z własnym limitem |
| `lazik exp makscelow wszedzie 8` | limit tam, gdzie obszar nie ma swojego (to jest ten stary, ogólny) |
| `lazik exp makscelow usun` | skasuj limit tego obszaru — z powrotem jak wszędzie |
| `lazik exp makscelow 0` | tutaj bez limitu |

Wpis dla **regionu** (pierwszy człon nazwy obszaru, np. `Moria`) obejmuje
wszystkie jego podobszary — tak samo jak biała lista celów. Wpis dla konkretnego
obszaru jest ważniejszy od wpisu regionu, a ten od ogólnego. Limity leżą
w `Database_wlexp.db`, więc zostają między sesjami. Liczą się tylko cele
z białej listy (`lazik exp cele`) — mob, którego i tak nie bijesz, limitu nie zjada.

**Bramka many jest od 29.09.2026 wyłączona.** Wcześniej moduł nie zaczynał walki
przy manie 3/11 i mniej — i to była najczęstsza przyczyna tego, że „nie bije".
Trzy logi z 28–29.09 rozstrzygnęły sprawę: 26 razy napisał „czekam, bo bez many
nie wylecze najemnika", a w **25 z tych 26** walka i tak trwała (moby atakują
same) i padło w nich **49 trupów**. Dwa razy doszło do „mana 3/11 nie wraca od
10 min" → STOP, raz dokładnie w chwili, gdy dobijałeś trolla. Czekanie niczego
nie chroniło — zabierało tylko `gzabij wszystkich`, czyli skupienie ognia całej
drużyny. Gdybyś kiedyś chciał ją z powrotem: `lazik exp manawalka 3`.

#### Moria — lokacja wygląda pusto, a po chwili ktoś nadchodzi

Zgłoszenie: *„jak wchodzimy na lokację, wydaje się pusta, ale wystarczy chwilę
poczekać i pojawiają się wrogowie"*.

Log `2026-09-29#20-20-36` to potwierdza i pokazuje mechanizm. Na 123 wejścia do
lokacji **104 wyglądały pusto** — a mimo to **11 razy** przyszła zasadzka.
Mob **nie wchodzi piechotą**: w całym logu nie ma ani jednej linii o wejściu
potwora do lokacji, więc jedynym źródłem prawdy jest GMCP, a ono pokazuje go
dopiero, gdy już stoi. Dlatego łazik, który zaglądał raz i wychodził, tych
mobów po prostu nie widział.

Gra jednak **uprzedza**, i to zawsze tym samym zdaniem:

```
Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.
0 Czarny masywny ork atakuje cie!
```

11 wystąpień, **11 razy zakończone atakiem** — ani jednego fałszywego alarmu.
Drugą formą jest troll: `Z cienia wylania sie wielka, barczysta postac…`.

Co robi teraz łazik:

- w lokacji, która wygląda pusto, **stoi 6 sekund** i zagląda do GMCP jeszcze
  raz (zamiast wyjść od razu);
- gdy usłyszy zapowiedź zasadzki — zostaje dłużej, licząc od niej na nowo;
- gdy naprawdę nikt nie przyszedł — idzie dalej, jak dotąd.

| komenda | co robi |
|---|---|
| `lazik exp czekaj 6` | ile sekund stać w pozornie pustej lokacji (**domyślnie 6**) |
| `lazik exp czekaj 0` | wyłącz — pusta lokacja znaczy „idę dalej", jak przed 29.09 |

Licznik złapanych zasadzek jest w `lazik exp` (wiersz „zasadzki"). **Czasu
czekania nie dało się zmierzyć z logu** — prawie nie stałeś w miejscu — więc
6 s to punkt wyjścia, nie wynik pomiaru. Jeśli w Morii nadal będzie Ci uciekać
za dużo mobów, podnieś; jeśli chodzenie po pustych korytarzach za bardzo
zwolni, obniż.

> **Od 2.10.2026 czeka tylko tam, gdzie gra zasadzki zapowiada** (Moria i każdy
> region, w którym usłyszy zapowiedź) — wcześniej stał 6 s w każdej pustej
> lokacji każdego expowiska. I zna już **pięć** brzmień zapowiedzi, nie dwa.
> Szczegóły w „Zgłoszenie z 2.10.2026" niżej.

#### Gdy walka już trwa — dwie odpowiedzi gry, których moduł nie znał

Zgłoszenie: *„w Morii coś się psuje, nie widzi że wróg atakuje sam, próbuje
atakować mojego najemnika, a potem się wyłącza"*.

Log `2026-09-29#21-23-42` pokazał dokładnie to. Po naprawie zasadzek moduł
zostaje w lokacji i widzi moby — ale mob zdążył zaatakować pierwszy, więc
`gzabij wszystkich` leci **w trwającą już walkę**. A wtedy gra odpowiada inaczej:

```
gzabij wszystkich
Chcesz zaatakowac Gorzoma?!?! Przeciez jestescie razem w jednej druzynie.
```

Korelacja jest jednoznaczna — na 35 wysłań w tym logu:

| kiedy | odpowiedź gry |
|---|---|
| walka **nie** trwała | 11× `Atakujesz …`, odmów **zero** |
| walka **już** trwała | 12× „Chcesz zaatakowac Gorzoma", 2× „Spokojnie…", 9× normalnie |

Czyli „Chcesz zaatakowac Gorzoma" nie znaczy, że moduł celuje w Gorzoma —
znaczy, że **wszystko wrogie jest już zaatakowane** i `wszystkich` nie ma już
kogo dołożyć poza Twoim najemnikiem. Moduł tego zdania nie znał, więc wyglądało
jak cisza: ponawiał komendę, a to właśnie ponowienia robiły serię prób, i po
trzech stawał z alarmem „gra nie odpowiada na `gzabij wszystkich`" — **cztery
razy w jednym przebiegu**.

Teraz oba zdania są rozpoznawane:

- **„Chcesz zaatakowac …"** → potwierdzenie, że walka idzie. Moduł przechodzi
  do fazy walki i **nie ponawia** komendy, dopóki nie padnie trup albo nie
  dojdzie nowy cel.
- **„Spokojnie… walka dopiero sie zaczela"** (712× w logach) → to cierpliwość,
  nie porażka: ponawia po 2,5 s i **nie liczy** tego do limitu prób.

#### Magia w walce — kto naprawdę zjadał manę

To jest odpowiedź na „czasami chciałbym, żeby chodził i bił bez magii, a on nie
bije, bo mam za mało many".

Gra ma **własną listę czarów rzucanych automatycznie**: `mustaw swietlista lanca`
dokłada czar, `mustaw czysc` czyści listę. W trzech sesjach z 28–29.09
przełączałeś ją **ręcznie 115 razy** (59 × „czysc", 56 × „lanca") — zdejmowałeś
lancę, gdy mana była potrzebna, i wracałeś, gdy była.

Miałeś rację, że to konieczne, i logi pokazują dlaczego lepiej, niż się
spodziewałem:

| co się działo | ile razy |
|---|---|
| lanca rzucona z listy automatycznej | **988** |
| leczenie Gorzoma rzucone | 88 |
| leczenie odbite przez „W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon." | **48** |
| czar odbity **z braku many** | **0** |

Czyli: mana nie zablokowała ani jednego czaru. Blokował **wspólny cooldown
modlitw**, który zajmowała lanca — to ona kradła leczenie, nie mana. A skoro
lanca szła za każdym razem, gdy tylko odpadł cooldown, mana stała na 2–3/11
i próg 3/11 był dla Twojej postaci **nieosiągalny** — stąd te dziesięciominutowe
czekania, które nie mogły się skończyć.

Teraz robi to moduł:

| komenda | co robi |
|---|---|
| `lazik exp magia auto` | **domyślne.** To, co robiłeś ręcznie: mana ≤ 4/11 **albo** ranny Gorzom → `mustaw czysc`; mana ≥ 8/11 i Gorzom zdrowy → przywraca czary |
| `lazik exp magia wyl` | walka **bez magii**: na starcie `mustaw czysc`, lista zostaje pusta i **nie ma żadnego leczenia** (ani Gorzoma, ani Ciebie). Bijesz stalą |
| `lazik exp magia wl` | lanca ma być na liście (moduł ją dokłada na starcie) |
| `lazik exp magia nie` | moduł nie rusza listy — ustawiasz ją sam, jak dotąd |
| `lazik exp magia progi 4 8` | progi many dla `auto` |
| `lazik exp magia` | karta: tryb, co jest na liście, ile masz many teraz |

**Leczenie Gorzoma działa w trybach `auto`, `wl` i `nie`.** Od 2.10.2026
`magia wyl` znaczy **„nic nie czaruj"** — także nie lecz (Twoja decyzja; więcej
niżej, w „Zgłoszenie z 2.10.2026").

**`mustaw czysc` jest odwracalne.** Moduł uczy się zawartości listy z odpowiedzi
gry na `mustaw` (`Aktualna liste czarow do automatycznego rzucania:` i wiersze
` -- …`), więc przywraca dokładnie to, co miałeś — także wtedy, gdy ustawisz tam
coś innego niż lanca.

**Pierwszy szereg jest teraz ostatecznością.** Gdy mana siada, a Gorzom jest
ranny, moduł najpierw **zdejmuje czary** (to oddaje i manę, i cooldown) i dopiero
gdy przez 30 s nic to nie da — idzie przed niego zbierać ciosy.

**Kondycja Gorzoma jest teraz drugim powodem odwrotu, na równych prawach
z moją.** Drabinka:

| Gorzom | co robię |
|---|---|
| 11/13 (dwie kreski) | leczę `/mlekn` |
| 10–9/13, a mana pusta | idę przed niego i zbieram ciosy na siebie |
| 8/13, a mana pusta | **odwrót** — leczenie i tak nie pomoże |
| 6/13, zawsze | **odwrót** — jeśli spadł tak nisko *przy* leczeniu, przegrywamy tę walkę |

Ucieczka ratuje też jego: w Twoich logach „Za toba przybywa Gorzom" pada
w 193 z 219 ucieczek, czyli najemnik idzie za Tobą.

**Zasłona nie cofa mnie już za niego, kiedy świadomie stoję z przodu.**

**Jego śmierć = natychmiastowy stop** z ramką. Wcześniej moduł tego nawet nie
zauważał: wzorzec wymagał jednowyrazowego zabójcy, a „Jednooki dojrzaly
hobgoblin zabil Gorzoma." ma trzy słowa.

| komenda | co robi |
|---|---|
| `lazik exp makscelow 8` | ile celów w lokacji najwyżej — **dla tego obszaru** (`0` = bez limitu; `wszedzie 8` = ogólnie, `usun` = skasuj wpis) |
| `lazik exp manawalka 3` | poniżej tej many nie zaczynam walki (`0` = wyłącz) |
| `lazik exp odwrotnajm 6` | kondycja Gorzoma, przy której uciekam (`0` = wyłącz) |
| `wl exp` | wiersz „nie wchodzę" i liczniki: lokacji za tłumnych, zgonów najemnika |


#### Zgłoszenie z 2.10.2026 — pięć poprawek naraz

Twoja lista: *„1. lazik exp z włączonym łowiectwem auto nie przewiduje czasu na
łowiectwo, 2. brakuje opcji włączenia/wyłączenia magii, 3. nie przewiduje
chodzenia solo bez najemnika, 4. każde expowisko traktuje jak Morię i czeka
5 sekund, 5. w Morii omija lokacje, na których są wrogowie do zabicia"*.
Każdą rzecz sprawdziłem najpierw w logach — oto, co się działo i co jest teraz.

**1. Łowiectwo ma czas.** Log z 29.09: ogar padł, łowiectwo zaczęło wycinać
mięso, a łazik po 2,5 s ciszy wysłał `nw` — gra sześć razy odpowiedziała
„W tej chwili wykonujesz inna czynnosc" i łazik **stanął**. Teraz:

- przed **każdym** ruchem łazik pyta, czy coś nie trwa: oprawianie ciał albo
  Twoja modlitwa (2.10 łazik ruszył w środku Twojego leczenia i czar przepadł:
  „Nie mozesz opanowac otaczajacej cie energii i ruchu jednoczesnie"). Jeśli
  tak — mówi `(lazik) oprawiam ciala - czekam z nastepnym krokiem` i czeka;
- `lowiectwo auto` **nie tnie w środku walki**. Sygnał („Rytual ten podziala
  tylko na ciala humanoidow") przychodzi po *pierwszym* trupie, gdy reszta stada
  jeszcze bije — a wycinanie blokuje leczenie Gorzoma. Teraz czeka, aż nikt Cię
  nie bije, i dopiero wtedy bierze się za **wszystkie** ciała;
- gdy w trakcie oprawiania ktoś zaatakuje — oprawianie się wstrzymuje, łazik
  walczy, a po walce wraca do ciał (pomija te, które już obrobił);
- gdy gra odbije ruch z powodu, którego łazik nie zna (np. rytuał pogrzebowy),
  ponawia cierpliwiej: po 3, 6, 12, 24 s — stop dopiero po minucie (dawniej
  po 15 s).

**2. Magia: `lazik exp magia wyl` = nic nie czaruje.** Opcja istniała od
29.09, ale `indra-pomoc` pokazywał tylko gołe „lazik exp" — teraz pod nim stoją
najważniejsze podkomendy, z `lazik exp magia wl|wyl|auto` na czele. Zgodnie
z Twoją decyzją `wyl` znaczy teraz: **ani lancy, ani leczenia** — ani Gorzoma,
ani Ciebie. Odwrót przy niskiej kondycji zostaje, ale w cichej lokacji
**odpoczywa**, aż kondycja wróci sama (ma na to 10 minut), i dopiero wtedy
wraca. Gorzoma wyprowadza z walki wcześniej (przy 8/13), tak jak bez many — bo
leczenia nie będzie. `lazik exp magia auto` przywraca wszystko jak było.

**3. Solo.** Gdy najemnika nie ma przy Tobie (GMCP), łazik to **sam wykrywa**:
linia startu mówi `SOLO - bez najemnika`, nie wysyła `przejdz za najemnika`
(gra odpowiadała „Alez nie masz zadnej druzyny!"), nie ostrzega co lokację.
Zgodnie z Twoją decyzją **w walce Cię nie leczy**, a **po walce dolecza** —
`/mlek` przy 11/13 i niżej (ta sama reguła dwóch kresek co dla Gorzoma), zanim
pójdzie dalej. Jedno wejście bez najemnika to jeszcze nie solo (GMCP bywa
o chwilę za „Za toba przybywa Gorzom") — dwa pod rząd już tak; najemnik wraca
— koniec solo, łazik o tym mówi. Przy okazji: gdy po ciężkiej walce kondycja
spadnie nisko, a nikt Cię już nie bije, łazik **leczy się na miejscu** zamiast
stawać na „malo zdrowia".

**4. Czeka tylko tam, gdzie są zasadzki.** Policzyłem zapowiedzi we wszystkich
64 logach: **274**, wszystkie w Morii, i **256** z nich skończyło się atakiem
(z pozostałych 18 w 16 zdążyłeś wyjść z lokacji). Gra mówi to pięcioma
zdaniami — moduł znał tylko dwa, a najczęstsze („gluchy tupot", 128 razy)
przechodziło bez echa:

```
Z ciemnych korytarzy Khazad-Dum dobywa sie gluchy tupot stop.          128
Z ciemnych korytarzy Khazad-Dum dobywa sie ciezki tupot stop.           78
W ciemnosci rozlega sie metaliczny chrzest i glosny, narastajacy ...    37
Z cienia wylania sie wielka, barczysta postac, stawiajaca ...           22
Slyszysz glosny tupot i skrzeki, a po chwili z ciemnosci wylania ...     9
```

Teraz czeka 6 s w pustej lokacji **tylko w Morii** (wpisana z góry) i w każdym
regionie, w którym usłyszy zapowiedź — **uczy się sam**, raz mówi:
„w regionie X gra zapowiada zasadzki". Gdzie indziej pusta lokacja = od razu
dalej. Zapowiedź zatrzymuje go w lokacji zawsze — także po walce i tuż po
„ide dalej".

| komenda | co robi |
|---|---|
| `lazik exp czekaj` | karta: czy czekam tutaj, w jakich regionach, ile zapowiedzi w tej sesji |
| `lazik exp czekaj tu wyl` / `wl` | ten region: nie czekaj / czekaj (Twój wpis wygrywa, także z Morią) |
| `lazik exp czekaj 6` | ile sekund (0 = nigdzie) |

**5. Bije to, co stoi po drodze.** Log z 2.10: `(lazik) nic tu wiecej - wracam
10 kroki do: Wielka sala w podziemiach Morii` — i osiem lokacji z hobgoblinami
(4, 2, 5, 3, 2, 4, 2, 3) minął bez jednego ciosu, bo w drodze powrotnej
„przechodzi przez znane lokacje bez szukania". Teraz w każdej lokacji, przez
którą tylko przechodzi (trasa, lokacja już odwiedzona, świeżo wyczyszczona),
patrzy w GMCP: są cele z białej listy i nie więcej niż limit — **przerywa trasę
i bije** (`(exp) po drodze: 4 celow - zostaje i bije`), a potem planuje drogę od
nowa. Tak samo, gdy ktoś stanie w lokacji w czasie zbierania łupu albo tuż przed
ruchem — zostaje i bije, zamiast wychodzić spod ciosów. A gdy ktoś Cię
zaatakuje, kiedy łazik czeka na zdrowie — bije się, bo walka i tak trwa.

**Pierwszy przebieg zrób krótko i przy klawiaturze.** Najlepiej w obozie
goborów: `lazik exp odstep 0` (jedno przejście), `lazik exp zasieg 3`
(trzy lokacje od startu), i patrz na ekran. Potem `wl exp` — powie, co
widział i co zrobił. **Po teście wróć do `lazik exp odstep 8` i `lazik exp
zasieg 0`** — z „jednym przejściem" łazik po obejściu expowiska staje, choć
moby się odradzają (tak było u Ciebie od 26.09 do 5.10.2026: patrz „Koniec
przejścia").

#### Gdy przestajesz bić — `wesprzyj najemnika` (3.10.2026)

Zgłoszenie: *„czasami, a nawet często, ja nie atakuję wrogów — łazik powinien
profilaktycznie raz na jakiś czas wysyłać podczas walki `wesprzyj
najemnika`"*.

Przejrzałem wszystkie walki łazika (18 logów, 847 walk) linia po linii.
Normalnie bijesz gęsto — kolejny Twój cios co ok. 2 s, prawie nigdy przerwa
dłuższa niż 8 s. Ale są odcinki, w których przez minutę, dwie, a raz przez
**dziesięć** minut nie pada ani jeden Twój cios, a Gorzom bije się sam.
Prawie zawsze (93 % tego czasu) zaczynają się tak samo — log z 3.10.2026:

```
Przebiegly wychudzony hobgoblin uciekl ci.
Przebiegly wychudzony hobgoblin w panice wybiega na polnoc.
Gorzom koncentruje sie na walce z jednookim chudym hobgoblinem.
... i dalej już tylko Gorzom ...
```

**Ucieka Twój cel.** Gdy go zabijesz, gra sama daje Ci następnego
(„Koncentrujesz sie na walce z…"). Gdy **ucieknie** — nie. Pozostałe
hobgobliny biją Gorzoma (stoisz za nim), więc nikt Cię nie zaczepia,
a `gzabij wszystkich` nic nie da — drużyna walczy już ze wszystkimi, gra
odpowiada tylko „Chcesz zaatakowac Gorzoma?!?!". 3.10.2026 trzy razy
skończyło się to stopem „walka trwa 10 min".

Teraz łazik:

- **zaraz po ucieczce Twojego celu** (`X uciekl ci.` albo `Twoj cel zniknal z
  pola widzenia.`) wysyła `wesprzyj najemnika` — chyba że w tej samej chwili
  gra sama dała Ci nowy cel albo już bijesz kogoś innego. Gdy gra nie
  odpowie, ponawia najwyżej trzy razy;
- **profilaktycznie**: gdy przez 10 s nie wyprowadzisz żadnego ciosu, wysyła
  `wesprzyj najemnika` — i potem nie częściej niż co 10 s. To na rzadkie
  przypadki (np. Gorzom dobił Twój cel, a nowego gra nie dała);
- **nie wysyła na ślepo, gdy bijesz** — w środku walki gra odpowiedziałaby
  tylko „Juz walczysz z…" albo „Spokojnie... walka dopiero sie zaczela"
  (tak odpowiada Gorzom na Twoje `/nw`, sprawdziłem w logach);
- **nie wysyła solo**, poza walką (odwrót, leczenie, zbieranie łupu) i gdy
  uciekł ostatni wróg.

Na ekranie zobaczysz jedną przygaszoną linię, np. `(exp) moj cel uciekl -
wesprzyj najemnika`, a zaraz potem odpowiedź gry — powinna brzmieć
`Wspierasz Gorzoma w walce z …`. Licznik jest w `wl exp` (wiersz
„wesprzyj": ile ucieczek, ile wysłanych, ile przyjętych).

| komenda | co robi |
|---|---|
| `lazik exp wesprzyj` | mówi, co ustawione |
| `lazik exp wesprzyj 15` | po 15 s bez ciosu (najmniej 5 s — krócej wysyłałby w środku zwykłej walki) |
| `lazik exp wesprzyj wyl` / `0` | nie wysyłaj wcale |
| `lazik exp wesprzyj wl` | z powrotem 10 s |

**Sprawdzone w grze (logi 4–5.10.2026):** gra odpowiada dokładnie tak, jak
oczekiwałem — raz `Wspierasz Gorzoma w walce z …`, a 17 razy `Juz walczysz
z …`. To drugie znaczy, że wsparcie było niepotrzebne: w tych logach żaden
Twój cel nie uciekł, a „10 s bez ciosu" wypadało zwykle wtedy, gdy rzucałeś
lancę (w skupieniu modlitwy nie tniesz mieczami). Szkody z tego nie ma —
jedna zbędna komenda — ale da się to wyciszyć, gdyby przeszkadzało.

#### Koniec przejścia — łazik staje, choć moby się odradzają (5.10.2026)

Zgłoszenie: *„zdarza mu się chodzić długo po Morii i wszystko działa
idealnie, a potem on staje, bo wszystko uważa, że wybił. Ale nowe NPC się
pojawiają, a on stoi i nie rusza się już"*.

Przejrzałem logi z 3–5.10.2026. Wszystko działało, dopóki łazik nie obszedł
**całego** obszaru (w Morii 184–207 lokacji, ok. 4 godziny). Wtedy
`(lazik) stop - przeszukalem wszystko w zasiegu`. Złożyły się na to dwie
rzeczy:

1. **Miałeś ustawione „jedno przejście"** (`lazik exp odstep 0` — widać to
   w linii startu: `jedno przejscie]`). Zostało z mojej rady na pierwszy,
   próbny przebieg (26.09). Przy jednym przejściu łazik po obejściu
   wszystkiego ma stanąć — i stawał, a moby w tym czasie się odradzały.
2. **Nie dało się go ruszyć z powrotem.** `lazik exp start` / F10
   „wznawiał" skończone przejście (`(lazik) wznawiam z: …`) i w tej samej
   sekundzie stawał znowu. 4.10 rano próbowałeś tak osiem razy pod rząd
   (i `lazik odstep`), wieczorem jeszcze `lazik exp runda` i `lazik exp
   reset`. Ruszał dopiero po `lazik start` (zielarskim, który przypadkiem
   kasował pamięć przejścia) albo w innej części Morii. To był błąd w łaziku.

**Co się zmieniło:**

- Po „przeszukałem wszystko" **F10 zawsze zaczyna nowe przejście**
  (`(lazik) start z: … - poprzednie przejscie bylo skonczone, zaczynam od
  nowa`). To samo dotyczy łazika zielarskiego.
- Start w **innym obszarze** niż poprzednie przejście też jest zawsze nowym
  przejściem. 5.10 łazik odpowiedział `tu nie ma czego szukac (inny obszar:
  Moria, Kopalnia01)`, bo trzymał się startu z Miasta.
- Koniec jednego przejścia to teraz **ramka**, a nie cicha zielona linia:

  ```
    /\/\/\  EXP - KONIEC PRZEJSCIA  /\/\/\
          obszedlem cale expowisko: 184 lokacji, zabitych 402
          ustawione jest JEDNO PRZEJSCIE (lazik exp odstep 0) - dlatego staje
          chodzenie w kolko, z biciem tego, co sie odrodzi:  lazik exp odstep 8
          nowe przejscie od zaraz:  F10 albo lazik exp start
  ```
- **Czekanie na odrodzenie pilnuje lokacji, w której stoisz.** Przy
  `odstep 8` łazik po obejściu wszystkiego idzie od razu na drugą rundę do
  lokacji wyczyszczonych ponad 8 minut temu. Gdy wszystko jest świeżo czyste
  (małe expowisko), czeka — ale już nie bezczynnie przez minutę. Gdy
  ktoś stanie w Twojej lokacji, bije od razu (a najpóźniej po 10 s).
  Tak samo, gdy ktoś Cię zaatakuje albo gra zapowie zasadzkę („gluchy
  tupot…"). Dawniej przez tę minutę bili Was, a moduł nie leczył Gorzoma.

**Co masz zrobić:** wpisz raz `lazik exp odstep 8`. Od tej chwili łazik chodzi
w kółko, aż wciśniesz F9. Linia startu powie wtedy `runda co 8 min` zamiast
`jedno przejscie`.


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
