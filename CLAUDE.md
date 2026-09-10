# CLAUDE.md — kontekst projektu

Skrypty Mudletowe do polskiego MUD-a **Warlock** (warlock.pl).
To miejsce robocze: tu powstają nowe skrypty i automatyzacje.

Instrukcja obsługi dla użytkownika: `MANUAL.md`.
Szczegóły techniczne i mapowanie XML→Lua: `README.md`.
Otwarte decyzje po migracji: `MIGRACJA-UWAGI.md`.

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
  `Kalendarz najnowszy` (w `modules/legacy/user/scripts/`).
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

- **Nie dotykaj niczego w `C:\Users\Komputer\.config\mudlet\`.** Odczyt jest OK
  (np. sprawdzenie stanu profilu), zapis — nie. Profil zmienia użytkownik ręcznie.
- **Zawartość `modules/legacy/` jest generowana** przez `tools/migrate.py`
  z `legacy/stary-setup.xml`. Ręczne są tylko dwa pliki:
  `modules/legacy/init.lua` i `modules/legacy/manifest.lua`.
- **Legacy jest 1:1.** Widzisz błąd w starym kodzie? Nie poprawiaj po cichu —
  dopisz uwagę do `MIGRACJA-UWAGI.md` (co / gdzie / dlaczego / propozycja)
  i poczekaj na decyzję.
- **Każda nowa rejestracja przechodzi przez `wl.remember(...)`** albo przez
  `wl.trigger/alias/key/script`. Inaczej `reload` po tym nie posprząta
  i zrobią się duplikaty.
- **Każdy nowy wzorzec/alias/keybind sprawdzaj przez `wl.checkConflicts{...}`**
  — i podawaj `sample`, bo samo porównanie wzorców nie wykryje nakładania się
  (np. nowy `^/z (.+)$` vs stary `^/z (.*)`).
- **`modules/legacy/manifest.lua` ma domyślnie wszystko wyłączone.** Nie zmieniaj
  tego bez wyraźnej decyzji użytkownika — jego profil Mudleta nadal ma te
  elementy zainstalowane i włączenie ich zdublowałoby wszystko
  (patrz `MIGRACJA-UWAGI.md`, punkt A1).

---

## Środowisko

- **Mudlet 4.19.1**, Windows, profil **`Warlock`**, interfejs angielski.
- Katalog repo: `E:\programy\Warlock-scripts` (w Lua: `e:/programy/Warlock-scripts`).
- W Mudlecie siedzi jeden skrypt `wl-bootstrap`, który robi
  `loadfile(".../init.lua")`. Nic więcej.
- Dostępne w Mudlecie: `rex_pcre` (PCRE dla Lua), `lfs`, `lsqlite3`, `yajl`,
  `lua-utf8`, `lpeg`. Wzorce triggerów Mudlet kompiluje z `PCRE_UTF8|PCRE_UCP`,
  bez `PCRE_MULTILINE`.
- W profilu jest **paczka zewnętrzna** `warlock_scripts` v2.1.19
  (github.com/WarlockMud/mudlet-scripts) — pliki Lua w
  `profiles/Warlock/warlock_scripts/`, ładowane przez `require`. Ma własny
  auto-updater (`/aktualizuj_skrypty`). **Nie forkuj jej.** Dostarcza m.in.
  GMCP, mapper, liczniki, okienka — warto sprawdzić, czy czegoś już nie robi,
  zanim napiszesz to od nowa.

## Komendy w grze

| komenda | działanie |
|---|---|
| `reload` (lub `wlreload`) | przeładowuje zestaw z plików, bez duplikatów |
| `wl` | status: co się załadowało, które gałęzie włączone |
| `wl konflikty` | kolizje wewnątrz starego zestawu |
| `lua <kod>` | wykonuje kod Lua (alias Mudleta, np. `lua wl.cleanup()`) |

**Uwaga:** `/reload` **z ukośnikiem** to alias paczki `warlock_scripts`
(`load_scripts(true)`) — co innego niż nasz `reload`.

## Testy

```bash
lua5.1 tools/tests/unit.lua              # 22 asercje na rdzeniu
lua5.1 tools/tests/smoke.lua [katalog]   # pełne załadowanie x3, brak duplikatów
luac5.1 -p <plik.lua>                    # sama składnia
python tools/migrate.py                  # regeneracja modułów z XML-a
```

Lua 5.1 i `luac5.1` nie są zainstalowane w systemie — w razie potrzeby
pobierz LuaBinaries (`lua-5.1.5_Win64_bin.zip`) do katalogu tymczasowego.
`migrate.py` bierze ścieżkę do `luac` ze zmiennej `LUAC`.

## Szkielet nowego modułu

```lua
return function(wl)
  local spec = {
    path = "nowe/zielarstwo/zbieranie", name = "zbieranie", active = true,
    patterns = { { "regex", "^Zrywasz (.+)\\.$" } },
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
