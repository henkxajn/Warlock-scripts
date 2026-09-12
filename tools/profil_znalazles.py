# -*- coding: utf-8 -*-
"""
Wylaczenie triggera "Znalazles" w profilu Mudleta.

DLACZEGO
--------
Trigger (wzorzec ^Znajdujesz (.+)\\.$, kod send("ocen ziolo")) robi dzis dwie
szkody naraz:

1. STRZELA W OPISY LOKACJI. Wzorzec lapie takze "Znajdujesz SIE w przestronnym,
   lecz przytulnym wnetrzu karczmy..." - wtedy leci "ocen ziolo" bez powodu,
   a gra odpowiada "Co chcesz ocenic?". Zmierzone w logu 2026-09-12#20-49-48:
   2 opisy lokacji -> 2 razy "ocen ziolo" -> 2 razy "Co chcesz ocenic?".

2. DUBLUJE OCENE ZIOL. Po naprawie skryptu "Zielnik nowy" (12.09.2026,
   tools/profil_zielnik.py) jego wlasna auto-ocena wreszcie dziala - i teraz
   OBA elementy wysylaja to samo. Rachunek z tego samego logu:

       znalezionych ziol ("Znajdujesz <ziolo>.")      16
       "[ZIELNIK] AUTO: wysylam 'ocen ziolo'"         16
       echo komendy "ocen ziolo"                      34   = 16 + 16 + 2

   Czyli kazde ziolo jest oceniane DWA RAZY, plus dwa strzaly w prozne.

Zielnik jest lepszym miejscem na te ocene, bo WIE, czego dotyczy: pamieta
nazwe znalezionego ziola, ma okno czasowe i blokade antyspamowa. Stary trigger
wysyla "ocen ziolo" na slepo.

WYLACZAMY, NIE KASUJEMY - zgodnie z zasada z CLAUDE.md. Gdyby okazalo sie,
ze auto-ocena zielnika jednak zawodzi, wystarczy przestawic flage z powrotem.

Uruchomienie:
    python tools/profil_znalazles.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_znalazles.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY. Inaczej nadpisze zmiane wlasnym zapisem przy wyjsciu.

Natychmiastowy zamiennik na biezaca sesje (dziala bez zamykania gry):
    lua disableTrigger("Znalazles")
"""
import io
import os
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from profil_zielnik import zbuduj_indeks, mudlet_dziala, CURRENT  # noqa: E402

NAZWA = "Znalazles"


def znajdz(root, elementy, offsety, dane):
    """Zwraca (indeks, element) triggera o danej nazwie. Musi byc dokladnie jeden."""
    trafienia = [(i, e) for i, e in enumerate(elementy)
                 if e.tag == "Trigger" and (e.findtext("name") or "").strip() == NAZWA]
    if len(trafienia) != 1:
        raise SystemExit("PRZERYWAM: triggerow o nazwie %r jest %d, ma byc jeden"
                         % (NAZWA, len(trafienia)))
    return trafienia[0]


def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"

    zrodlo = sorted((os.path.join(CURRENT, f) for f in os.listdir(CURRENT)
                     if f.endswith(".xml") and f != "autosave.xml"),
                    key=os.path.getmtime)[-1]
    dane = open(zrodlo, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)
    i, el = znajdz(root, elementy, offsety, dane)

    print("Zrodlo : %s" % zrodlo)
    print("Trigger: %s" % NAZWA)
    lista = el.find("regexCodeList")
    print("  wzorce: %s" % ([x.text for x in lista] if lista is not None else []))
    print("  skrypt: %r" % (el.findtext("script") or "").strip())
    print("  isActive: %s" % el.get("isActive"))

    if el.get("isActive") != "yes":
        print("\nJest juz wylaczony - nie ma czego robic.")
        return 0

    start = offsety[i][0]
    koniec_tagu = dane.index(b">", start) + 1
    tag = dane[start:koniec_tagu]
    if tag.count(b'isActive="yes"') != 1:
        raise SystemExit("PRZERYWAM: nie umiem jednoznacznie podmienic isActive w %r" % tag[:120])
    nowy_tag = tag.replace(b'isActive="yes"', b'isActive="no"', 1)

    print("\n  %s\n  ->\n  %s" % (tag.decode("utf-8"), nowy_tag.decode("utf-8")))

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. Aby wykonac: python tools/profil_znalazles.py zapisz")
        return 0

    if mudlet_dziala():
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-wylaczeniem-znalazles"))
    if not os.path.isdir(kopia):
        os.makedirs(kopia)
    io.open(os.path.join(kopia, os.path.basename(zrodlo)), "wb").write(dane)
    print("\nKopia zapasowa zrodla: %s" % kopia)

    wynik = dane[:start] + nowy_tag + dane[koniec_tagu:]
    if len(wynik) != len(dane) - 1:
        raise SystemExit("PRZERYWAM: zmiana dlugosci pliku inna niz oczekiwana")

    docelowy = os.path.join(CURRENT, time.strftime("%Y-%m-%d#%H-%M-%S.xml"))
    open(docelowy, "wb").write(wynik)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(wynik)
    print("Zapisano:\n   %s\n   %s  (ta sama tresc)"
          % (docelowy, os.path.join(CURRENT, "autosave.xml")))

    # Weryfikacja: element po elemencie wzgledem stanu sprzed zmiany.
    r2 = ET.fromstring(open(docelowy, "rb").read())
    e2 = list(r2.iter())
    if len(e2) != len(elementy):
        raise SystemExit("PRZERYWAM: po zapisie zmienila sie liczba elementow")
    zmienione = [(a.tag, a.attrib, b.attrib) for a, b in zip(elementy, e2) if a.attrib != b.attrib]
    tekst = [a.tag for a, b in zip(elementy, e2) if (a.text or "") != (b.text or "")]
    print("Weryfikacja: elementow %d (bez zmian), zmienionych atrybutow %d, "
          "zmienionych pol tekstowych %d" % (len(e2), len(zmienione), len(tekst)))
    for z in zmienione:
        print("   %s: %s -> %s" % z)
    if len(zmienione) != 1 or len(tekst) != 0:
        raise SystemExit("PRZERYWAM: zmieniono cos poza jedna flaga isActive")
    return 0


if __name__ == "__main__":
    sys.exit(main())
