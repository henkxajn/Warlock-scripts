# -*- coding: utf-8 -*-
"""
Wylaczenie skryptu "Zielnik nowy" w profilu Mudleta (isActive="no", BEZ kasowania).

Po co
-----
Od 15.09.2026 zielnik jest modulem w plikach (modules/zielnik.lua). Stary
skrypt w profilu przy KAZDYM starcie Mudleta zaklada wlasne triggery na
"Znajdujesz <ziolo>" i sam wysyla "ocen ziolo" - dwa zielniki naraz to dwie
oceny kazdego ziola i dwa komunikaty. Modul usypia go przy ladowaniu
(Herb.disable() - jego wlasna funkcja), ale to dziala do konca sesji; przy
nastepnym starcie Mudleta stary skrypt znowu sie zglasza. Trwale zalatwia
to dopiero flaga w profilu.

Wylaczamy, nie kasujemy: pomylke widac od razu i cofa sie ja jednym
przestawieniem flagi. Kod skryptu zostaje w profilu nietkniety.

Skryptu "Lazik zielarz 2B" NIE ruszamy - to bot zbierajacy (wlaczany
/lazik), ktory ocen nie wysyla; z nowym zielnikiem nie koliduje.

Uruchomienie
------------
    python tools/profil_zielnik_wylacz.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_zielnik_wylacz.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY. Inaczej nadpisze zmiane wlasnym zapisem przy wyjsciu.

Procedura jak w tools/profil_wylacz.py: kopia zapasowa zrodla, podmiana
SAMYCH BAJTOW atrybutu (bez przepisywania XML-a), zapis jako nowy plik
current/RRRR-MM-DD#GG-MM-SS.xml ORAZ autosave.xml, weryfikacja element po
elemencie (liczba elementow, zmienione atrybuty, zmienione pola tekstowe).

Po zapisie odswiez indeks kolizji: python tools/odswiez_kolizje.py zapisz
"""
import io
import os
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from profil_zielnik import zbuduj_indeks, mudlet_dziala, CURRENT  # noqa: E402

DO_WYLACZENIA = [
    ("Script", "Zielnik nowy", "zastapiony przez modules/zielnik.lua - dublowalby ocene ziol"),
]

# Te maja ZOSTAC wlaczone - kontrola w druga strone po zapisie.
MAJA_ZOSTAC = [("Script", "wl-bootstrap"), ("Script", "Lazik zielarz 2B")]


def znajdz(elementy, tag, nazwa):
    """Zwraca (indeks, element). Musi byc dokladnie jeden."""
    trafienia = [(i, e) for i, e in enumerate(elementy)
                 if e.tag == tag and (e.findtext("name") or "").strip() == nazwa]
    if len(trafienia) != 1:
        raise SystemExit("PRZERYWAM: elementow %s o nazwie %r jest %d, ma byc jeden"
                         % (tag, nazwa, len(trafienia)))
    return trafienia[0]


def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"

    zrodlo = sorted((os.path.join(CURRENT, f) for f in os.listdir(CURRENT)
                     if f.endswith(".xml") and f != "autosave.xml"),
                    key=os.path.getmtime)[-1]
    dane = open(zrodlo, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)
    print("Zrodlo : %s\n" % zrodlo)

    edycje = []
    for tag, nazwa, powod in DO_WYLACZENIA:
        i, el = znajdz(elementy, tag, nazwa)
        skrypt = " ".join((el.findtext("script") or "").split())[:70]
        print("  %-6s %-18s isActive=%-4s  %s" % (tag, nazwa, el.get("isActive"), powod))
        if skrypt:
            print("       skrypt: %r" % skrypt)
        if el.get("isActive") != "yes":
            print("       [JUZ WYLACZONY - pomijam]")
            continue
        start = offsety[i][0]
        koniec_tagu = dane.index(b">", start) + 1
        tag_bajty = dane[start:koniec_tagu]
        if tag_bajty.count(b'isActive="yes"') != 1:
            raise SystemExit("PRZERYWAM: nie umiem jednoznacznie podmienic isActive w %r"
                             % tag_bajty[:120])
        edycje.append((start, koniec_tagu,
                       tag_bajty.replace(b'isActive="yes"', b'isActive="no"', 1), nazwa))

    for tag, nazwa in MAJA_ZOSTAC:
        _, el = znajdz(elementy, tag, nazwa)
        print("  %-6s %-18s isActive=%-4s  (ma zostac)" % (tag, nazwa, el.get("isActive")))

    print("\nDo wylaczenia: %d z %d" % (len(edycje), len(DO_WYLACZENIA)))
    if not edycje:
        print("Nic do roboty.")
        return 0

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. "
              "Aby wykonac: python tools/profil_zielnik_wylacz.py zapisz")
        return 0

    if mudlet_dziala():
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-wylaczeniem-zielnika"))
    if not os.path.isdir(kopia):
        os.makedirs(kopia)
    io.open(os.path.join(kopia, os.path.basename(zrodlo)), "wb").write(dane)
    print("\nKopia zapasowa zrodla: %s" % kopia)

    wynik = dane
    for start, koniec, nowy, _ in sorted(edycje, key=lambda x: -x[0]):
        wynik = wynik[:start] + nowy + wynik[koniec:]
    # Kazda podmiana skraca plik o jeden bajt ("yes" -> "no").
    if len(wynik) != len(dane) - len(edycje):
        raise SystemExit("PRZERYWAM: zmiana dlugosci pliku inna niz oczekiwana")

    docelowy = os.path.join(CURRENT, time.strftime("%Y-%m-%d#%H-%M-%S.xml"))
    open(docelowy, "wb").write(wynik)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(wynik)
    print("Zapisano:\n   %s\n   %s  (ta sama tresc)"
          % (docelowy, os.path.join(CURRENT, "autosave.xml")))

    e2 = list(ET.fromstring(open(docelowy, "rb").read()).iter())
    if len(e2) != len(elementy):
        raise SystemExit("PRZERYWAM: po zapisie zmienila sie liczba elementow")
    zmienione = [(a.findtext("name"), a.attrib.get("isActive"), b.attrib.get("isActive"))
                 for a, b in zip(elementy, e2) if a.attrib != b.attrib]
    tekst = [a.tag for a, b in zip(elementy, e2) if (a.text or "") != (b.text or "")]
    print("Weryfikacja: elementow %d (bez zmian), zmienionych atrybutow %d, "
          "zmienionych pol tekstowych %d" % (len(e2), len(zmienione), len(tekst)))
    for z in zmienione:
        print("   %s: isActive %s -> %s" % z)
    if len(zmienione) != len(edycje) or len(tekst) != 0:
        raise SystemExit("PRZERYWAM: zmieniono cos poza flagami isActive")
    for tag, nazwa in MAJA_ZOSTAC:
        _, el = znajdz(e2, tag, nazwa)
        if el.get("isActive") != "yes":
            raise SystemExit("PRZERYWAM: %r mial zostac wlaczony, a nie jest" % nazwa)
    print("Kontrola w druga strone: %s nadal wlaczone."
          % ", ".join(repr(n) for _, n in MAJA_ZOSTAC))
    return 0


if __name__ == "__main__":
    sys.exit(main())
