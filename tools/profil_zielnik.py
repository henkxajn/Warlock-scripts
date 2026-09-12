# -*- coding: utf-8 -*-
"""
Naprawa skryptu "Zielnik nowy" w profilu Mudleta.

DLACZEGO W PROFILU, A NIE W REPO
--------------------------------
Zielnik zyje w profilu Mudleta. Kopia w repo
(modules/legacy/user/scripts/zielnik_nowy.lua) jest GENEROWANA przez
tools/migrate.py i w dodatku w ogole sie nie laduje (manifest: user = false).
Poprawka wpisana do repo nie zmienilaby w grze nic.

Zywy jest dokladnie JEDEN zielnik - sprawdzone w snapshocie profilu:
"Zielnik nowy" ma isActive="yes", a "Zielnik", "Zielnik 2", "Zielnik 2.6"
i "Zielnik 2.7" maja "no".

CO NAPRAWIAMY (objaw zglosil uzytkownik 12.09.2026: zielnik zapisuje "???")
--------------------------------------------------------------------------
1. parseTrueName nie zna zdania, ktorym gra podaje gatunek.
   Gra pisze:  "... Rozpoznajesz, iz jest to Borowik szatanski czyli
                'Boletus satanas', znany grzyb trujacy."
   Skrypt szukal trzech innych rzeczy i zadna nie trafiala:
     - "Jest to ..."            z WIELKIEJ litery; gra pisze "iz jest to" z malej
     - "rozpoznajesz, ze to"    gra pisze "Rozpoznajesz, iz jest to"
     - cokolwiek po myslniku    generator smieci, patrz punkt 2
   Skrypt DOSTAWAL to zdanie - siedzi w jego wlasnej bazie (zielnik_db.json,
   pole current.text). Wyrzucal je, bo szukal innych slow.

2. Regula "wez cokolwiek po myslniku" wpisywala do bazy urywki zdan jako nazwy
   gatunkow. Dowod na dysku - wpis o kluczu:
     "dlugi prosty lisc - Porastaja pobocza wdzierajac sie na drogi"
   powstaly ze zdania "Nie maja zadnego zastosowania w lecznictwie - porastaja
   pobocza wdzierajac sie na drogi."

3. Raz zapisana nazwa nigdy sie sama nie poprawiala: warunek uzupelniania
   dzialal tylko wtedy, gdy w bazie stalo dokladnie "???". Wpis ze smieciem
   z punktu 2 zostalby w niej na zawsze.

4. Poprawiona nazwa nie trafiala na dysk: Herb.save() wolane bylo wylacznie
   przy zmianie OPISU. Przy ponownej ocenie tego samego ziola opis jest
   identyczny, wiec nazwa poprawiala sie w pamieci i znikala przy zamknieciu
   Mudleta.

5. nowMs() zwracalo SEKUNDY zamiast milisekund - getEpoch() w Mudlecie oddaje
   sekundy (z dokladnoscia do ms), a zapasowa galaz tej samej funkcji robila
   os.time() * 1000. Przez to dwie liczby w skrypcie znaczyly tysiac razy
   wiecej, niz chcial autor:
     - blokada antyspamowa 250 ms  ->  250 SEKUND (auto-ocena raz na 4 minuty)
     - okno przypisania oceny 12 s ->  12000 SEKUND (3 godziny 20 minut),
       a to jedyne zabezpieczenie przed wciagnieciem do zielnika NIE-ziola.

6. Trzy miejsca zakotwiczone sztywno na poczatku linii nie znosily promptu
   "> ", ktory serwer przykleja do tresci (CLAUDE.md ostrzega o tym wprost).

CZEGO NIE RUSZAMY
-----------------
Triggera "Znalazles" (send("ocen ziolo")) - to osobna sprawa i osobna decyzja
uzytkownika. Dopoki auto-ocena zielnika nie odezwie sie w grze, ten trigger
jest JEDYNYM, ktory faktycznie wysyla ocene ziola; wylaczenie go teraz
zostawiloby uzytkownika bez automatycznej oceny.

WYKONANE 12.09.2026 12:46 (Mudlet zamkniety). Wynik zapisany jako
current/2026-09-12#12-46-35.xml oraz autosave.xml. Kopia zapasowa profilu
sprzed zmiany (bez zagniezdzonego Warlock/): E:/programy/Warlock-profil-backup/
2026-09-12_przed-naprawa-zielnika/ - md5 potwierdzone dla 28 plikow XML
i 7 plikow baz.

Weryfikacja po zapisie, element po elemencie wzgledem stanu sprzed zmiany:
liczba elementow identyczna (10 625), zmienionych atrybutow 0, zmienionych pol
tekstowych dokladnie 1 - <script> skryptu "Zielnik nowy" (25 815 -> 27 021
znakow). autosave.xml bajt w bajt taki sam jak nowy snapshot.

Sprawdzenie dzialania na PRAWDZIWYCH opisach, funkcja wyciagnieta z zapisanego
juz profilu i wykonana:
    grzyb (gra podala gatunek)      -> Borowik szatanski
    kwiat (gra NIE podala gatunku)  -> nil
    kwiat z przyklejonym promptem   -> nil   (nie urywek zdania o cenie)
    lisc ze zdaniem z myslnikiem    -> nil   (stara wersja brala stad nazwe)

Uruchomienie:
    python tools/profil_zielnik.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_zielnik.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY. Inaczej nadpisze zmiane wlasnym zapisem przy wyjsciu.
"""
import io
import os
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from xml.parsers import expat

PROFIL = r"C:\Users\Komputer\.config\mudlet\profiles\Warlock"
CURRENT = os.path.join(PROFIL, "current")
NAZWA_SKRYPTU = "Zielnik nowy"


# --------------------------------------------------------------------------
# Podmiany - kazda musi wystapic DOKLADNIE RAZ, inaczej przerywamy
# --------------------------------------------------------------------------

# UWAGA NA XML: cialo skryptu siedzi w tekscie elementu <script>, wiec znaki
# specjalne XML-a sa w nim ZAESCAPOWANE. Konkretnie ">=" zapisane jest jako
# "&gt;=". Fragmenty ponizej musza byc przepisane DOKLADNIE tak, jak leza
# w pliku profilu - nie tak, jak wygladaja w edytorze Mudleta.
PODMIANY = [
    (
        "1. parseTrueName: trzy chybione proby -> zdanie, ktorym gra naprawde mowi",
        '''  do
    local line = text:match("Jest to ([^\\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand:gsub("^%l", string.upper) end
    end
  end

  do
    local line = text:match("rozpoznajesz,%s*ze to%s+([^\\n]+)")
    if line then
      local cand = cleanCandidate(line)
      if cand then return cand end
    end
  end

  do
    local cand2 = text:match("%s%-%s([^%.%\\n]+)%.")
    if cand2 then
      cand2 = trim(cand2)
      if #cand2 &gt;= 3 then return cand2:gsub("^%l", string.upper) end
    end
  end

  return nil''',
        '''  -- Gra podaje gatunek WPROST, w srodku akapitu opisu:
  --   "... Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', ..."
  -- Bez kotwicy na poczatku linii: to zdanie stoi w SRODKU akapitu, a trigger
  -- dostaje caly akapit jako jedna linie.
  --
  -- Poprzednie trzy proby szukaly innych slow ("Jest to" z wielkiej litery,
  -- "rozpoznajesz, ze to") i zadna nie trafiala - stad "???" w bazie.
  -- Trzecia brala cokolwiek po myslniku i wpisywala do bazy urywki zdan jako
  -- nazwy gatunkow (stad wpis "dlugi prosty lisc - Porastaja pobocza...").
  -- Lepiej uczciwe "???", ktore da sie pozniej poprawic, niz nazwa zmyslona.
  local gatunek = text:match("[Rr]ozpoznajesz,%s*iz jest to%s+(.-)%s+czyli%s+'")
  if gatunek then
    gatunek = trim(gatunek)
    if gatunek ~= "" then return gatunek end
  end

  return nil''',
    ),
    (
        "2. nowMs: sekundy -> milisekundy (bez tego 250 ms znaczy 250 sekund)",
        '''    local ok, v = pcall(getEpoch)
    if ok and tonumber(v) then return tonumber(v) end''',
        '''    -- getEpoch() oddaje SEKUNDY (z dokladnoscia do milisekund), a zapasowa
    -- galaz nizej milisekundy - bez tego mnozenia te same liczby znaczyly
    -- w skrypcie raz sekundy, raz milisekundy. Skutek: blokada 250 ms dzialala
    -- 250 sekund, a okno przypisania oceny 12 s - ponad trzy godziny.
    local ok, v = pcall(getEpoch)
    if ok and tonumber(v) then return tonumber(v) * 1000 end''',
    ),
    (
        "3. nazwa gatunku poprawia sie takze wtedy, gdy w bazie stoi juz cos zlego",
        '''  if (not e.trueName or e.trueName == "???") and parsedName ~= "" then
    e.trueName = parsedName''',
        '''  -- Wczesniej warunek brzmial: uzupelnij TYLKO gdy stoi dokladnie "???".
  -- Przez to wpis ze zmyslona nazwa (z reguly "po myslniku") zostawal
  -- w bazie na zawsze. Teraz poprawiamy zawsze, gdy gra podala gatunek,
  -- a w bazie stoi co innego - a gra podaje go tylko wtedy, gdy naprawde go zna.
  local nazwaPoprawiona = false
  if parsedName ~= "" and e.trueName ~= parsedName then
    nazwaPoprawiona = true
    e.trueName = parsedName''',
    ),
    (
        "4. poprawiona nazwa trafia na dysk takze wtedy, gdy opis sie nie zmienil",
        '''  if (not e.current) or (e.current.hash ~= h) then
    table.insert(e.versions, { ts=os.time(), hash=h, text=fullText, tags=autoTags })
    e.current = e.versions[#e.versions]
    Herb.save()
    msgNewOrUpdated(key, hadKnownNameBefore)
  end''',
        '''  if (not e.current) or (e.current.hash ~= h) then
    table.insert(e.versions, { ts=os.time(), hash=h, text=fullText, tags=autoTags })
    e.current = e.versions[#e.versions]
    Herb.save()
    msgNewOrUpdated(key, hadKnownNameBefore)
  elseif nazwaPoprawiona then
    -- Opis ten sam, ale nazwa gatunku sie zmienila. Bez tego zapisu poprawka
    -- zyla by tylko do zamkniecia Mudleta - na ekranie widac, w pliku nie ma.
    Herb.save()
    msgNewOrUpdated(key, hadKnownNameBefore)
  end''',
    ),
    (
        "5. ciecie opisu znosi prompt '> ' przyklejony przez serwer",
        '''    if ln:match("^Oceniasz,%s*ze") then break end''',
        '''    if ln:match("^[> ]*Oceniasz,%s*ze") then break end''',
    ),
    (
        "6a. straznik konca bloku znosi prompt",
        '''    if ln:match("^Wiesz jak rozpoznac,") or ln:match("^Nie wiesz jak rozpoznac,") then return end''',
        '''    if ln:match("^[> ]*Wiesz jak rozpoznac,") or ln:match("^[> ]*Nie wiesz jak rozpoznac,") then return end''',
    ),
    (
        "6b. trigger konca bloku (znam ziolo) znosi prompt",
        '''tempRegexTrigger("^Wiesz jak rozpoznac,.*$"''',
        '''tempRegexTrigger("^[> ]*Wiesz jak rozpoznac,.*$"''',
    ),
    (
        "6c. trigger konca bloku (nie znam ziola) znosi prompt",
        '''tempRegexTrigger("^Nie wiesz jak rozpoznac,.*$"''',
        '''tempRegexTrigger("^[> ]*Nie wiesz jak rozpoznac,.*$"''',
    ),
]


# --------------------------------------------------------------------------

def zbuduj_indeks(dane):
    """(root, elementy, offsety) w tej samej kolejnosci dokumentu.
    offsety[i] = (start_tagu_otwierajacego, start_tagu_zamykajacego)."""
    starty = []
    p = expat.ParserCreate()
    p.StartElementHandler = lambda n, a: starty.append(p.CurrentByteIndex)
    konce = {}
    glebokosc = [0]
    stos = []

    def on_start(nazwa, atrybuty):
        stos.append(len(starty))
        starty.append(p2.CurrentByteIndex)

    def on_end(nazwa):
        konce[stos.pop()] = p2.CurrentByteIndex

    starty = []
    p2 = expat.ParserCreate()
    p2.StartElementHandler = on_start
    p2.EndElementHandler = on_end
    p2.Parse(dane, True)

    root = ET.fromstring(dane)
    elementy = list(root.iter())
    if len(elementy) != len(starty):
        raise SystemExit("niezgodnosc liczby elementow: ET=%d expat=%d"
                         % (len(elementy), len(starty)))
    offsety = [(starty[i], konce[i]) for i in range(len(starty))]
    return root, elementy, offsety


def znajdz_skrypt(root, elementy, offsety, dane):
    """Zwraca (start, koniec, tresc_bajtowa) elementu <script> Zielnika."""
    for i, el in enumerate(elementy):
        if el.tag != "Script":
            continue
        if (el.findtext("name") or "").strip() != NAZWA_SKRYPTU:
            continue
        if el.get("isActive") != "yes":
            raise SystemExit('"%s" ma isActive="%s" - nie ruszam czegos wylaczonego'
                             % (NAZWA_SKRYPTU, el.get("isActive")))
        for j in range(i, len(elementy)):
            if elementy[j].tag == "script":
                start_tagu, start_zamykajacego = offsety[j]
                poczatek = dane.index(b">", start_tagu) + 1
                return poczatek, start_zamykajacego, dane[poczatek:start_zamykajacego]
    raise SystemExit('nie znalazlem aktywnego skryptu "%s"' % NAZWA_SKRYPTU)


def sprawdz_skladnie(cialo_xml):
    """Przepuszcza wynikowy kod przez luac5.1 -p.

    Bez tego latka moglaby wpisac do profilu Lua z bledem skladni - a skrypt
    w profilu wykonuje sie przy starcie Mudleta, wiec blad zobaczylby dopiero
    uzytkownik, i to na czerwono w oknie gry. Encje XML trzeba przedtem cofnac,
    bo "&gt;" to zapis pliku, a nie kod.
    """
    kod = (cialo_xml.decode("utf-8")
           .replace("&lt;", "<").replace("&gt;", ">")
           .replace("&quot;", '"').replace("&apos;", "'")
           .replace("&amp;", "&"))
    luac = os.environ.get("LUAC", "luac5.1")
    tmp = os.path.join(os.environ.get("TEMP", "."), "wl_zielnik_sprawdzenie.lua")
    io.open(tmp, "w", encoding="utf-8", newline="\n").write(kod)
    try:
        w = subprocess.run([luac, "-p", tmp], capture_output=True, text=True)
    except FileNotFoundError:
        print("  (!) nie znalazlem %s - pomijam kontrole skladni" % luac)
        return None
    if w.returncode != 0:
        raise SystemExit("PRZERYWAM: wynikowy kod ma blad skladni:\n%s%s"
                         % (w.stdout, w.stderr))
    return True


def mudlet_dziala():
    try:
        out = subprocess.run(["tasklist"], capture_output=True, text=True).stdout
    except Exception:
        return None
    return "Mudlet.exe" in out


def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"

    zrodlo = sorted((os.path.join(CURRENT, f) for f in os.listdir(CURRENT)
                     if f.endswith(".xml") and f != "autosave.xml"),
                    key=os.path.getmtime)[-1]
    dane = open(zrodlo, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)
    poczatek, koniec, cialo = znajdz_skrypt(root, elementy, offsety, dane)

    print("Zrodlo : %s" % zrodlo)
    print("Skrypt : %s  (%d bajtow ciala)\n" % (NAZWA_SKRYPTU, len(cialo)))

    nowe = cialo
    for opis, stare, zamiana in PODMIANY:
        b_stare = stare.encode("utf-8")
        ile = nowe.count(b_stare)
        if ile != 1:
            raise SystemExit(
                "PRZERYWAM: fragment podmiany %r wystepuje %d razy (ma wystapic raz).\n"
                "Skrypt w profilu rozni sie od tego, na czym ta latka byla pisana."
                % (opis, ile))
        nowe = nowe.replace(b_stare, zamiana.encode("utf-8"), 1)
        print("  ok  %s" % opis)

    print("\nCialo skryptu: %d -> %d bajtow (%+d)" % (len(cialo), len(nowe), len(nowe) - len(cialo)))

    if sprawdz_skladnie(nowe):
        print("Kontrola skladni: wynikowy kod przechodzi luac5.1 -p")

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. Aby wykonac: python tools/profil_zielnik.py zapisz")
        return 0

    dziala = mudlet_dziala()
    if dziala:
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.\n"
                         "Zamknij Mudleta i uruchom ponownie.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-naprawa-zielnika"))
    if not os.path.isdir(kopia):
        os.makedirs(kopia)
    io.open(os.path.join(kopia, os.path.basename(zrodlo)), "wb").write(dane)
    print("\nKopia zapasowa zrodla: %s" % kopia)

    wynik = dane[:poczatek] + nowe + dane[koniec:]

    # Kontrola: poza cialem skryptu plik ma byc bajt w bajt ten sam.
    if wynik[:poczatek] != dane[:poczatek] or wynik[len(wynik) - (len(dane) - koniec):] != dane[koniec:]:
        raise SystemExit("PRZERYWAM: zmiana dotknela czegos poza cialem skryptu")

    docelowy = os.path.join(CURRENT, time.strftime("%Y-%m-%d#%H-%M-%S.xml"))
    open(docelowy, "wb").write(wynik)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(wynik)
    print("Zapisano:\n   %s\n   %s  (ta sama tresc)"
          % (docelowy, os.path.join(CURRENT, "autosave.xml")))

    # Weryfikacja: plik nadal sie parsuje i liczba elementow sie zgadza.
    r2 = ET.fromstring(open(docelowy, "rb").read())
    if len(list(r2.iter())) != len(elementy):
        raise SystemExit("PRZERYWAM: po zapisie zmienila sie liczba elementow")
    print("Weryfikacja: XML sie parsuje, elementow tyle samo (%d)." % len(elementy))
    return 0


if __name__ == "__main__":
    sys.exit(main())
