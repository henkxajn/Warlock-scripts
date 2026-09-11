# -*- coding: utf-8 -*-
"""
Odswieza flagi "active" w modules/legacy/conflicts.lua na podstawie ZYWEGO
profilu Mudleta.

PO CO. conflicts.lua powstaje z legacy/stary-setup.xml - z eksportu zrobionego
przed migracja. Kiedy w profilu cos sie wylacza (jak w kroku 0 planu), indeks
o tym nie wie i zglasza kolizje z elementami, ktore juz dawno nie dzialaja.
Objaw: nowy trigger nie chce sie zarejestrowac, bo "koliduje" z czyms
wylaczonym.

DZIEDZICZENIE. Liczy sie SKUTECZNA aktywnosc: element jest aktywny tylko wtedy,
gdy aktywny jest on sam I wszystkie foldery nad nim. Mudlet nie schodzi do
wnetrza wylaczonego folderu (TTrigger::match zaczyna sie od isActive()), wiec
170 triggerow w wylaczonym folderze warlock_scripts jest martwych, choc kazdy
z nich ma wlasna flage "yes".

Ten skrypt NIE rusza niczego poza flagami - wzorce, sciezki i kolejnosc
zostaja bez zmian.

Uruchomienie:
    python tools/odswiez_kolizje.py          - pokazuje, co by zmienil
    python tools/odswiez_kolizje.py zapisz   - zapisuje
"""
import sys, io, os, re, glob
import xml.etree.ElementTree as ET

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFLICTS = os.path.join(REPO, "modules", "legacy", "conflicts.lua")
CURRENT = r"C:\Users\Komputer\.config\mudlet\profiles\Warlock\current"

SEKCJE = {
    "TriggerPackage": ("TriggerGroup", "Trigger"),
    "AliasPackage": ("AliasGroup", "Alias"),
    "KeyPackage": ("KeyGroup", "Key"),
}


def nazwa(e):
    n = e.find("name")
    return (n.text or "") if n is not None else ""


def najnowszyProfil():
    pliki = glob.glob(os.path.join(CURRENT, "*.xml"))
    if not pliki:
        raise SystemExit("nie znalazlem zadnego zapisu profilu w " + CURRENT)
    return max(pliki, key=os.path.getmtime)


def zbierzAktywnosc(plik):
    """Zwraca { sciezka: skuteczna_aktywnosc }."""
    root = ET.parse(plik).getroot()
    out = {}

    def zejdz(wezel, prefiks, rodzicAktywny, tagGrupy, tagElementu):
        for c in wezel:
            if c.tag not in (tagGrupy, tagElementu):
                continue
            wlasna = c.get("isActive") == "yes"
            skuteczna = rodzicAktywny and wlasna
            sciezka = prefiks + "/" + nazwa(c)
            # Ta sama sciezka moze wystapic kilka razy (np. dwa foldery
            # o nazwie warlock_scripts). Wystarczy, ze JEDEN jest aktywny.
            out[sciezka] = out.get(sciezka, False) or skuteczna
            # Schodzimy TAKZE w glab zwyklych elementow: Mudlet pozwala
            # zagniezdzac trigger pod triggerem i alias pod aliasem
            # (np. alias "wor" siedzi w srodku aliasu "dob").
            zejdz(c, sciezka, skuteczna, tagGrupy, tagElementu)

    for sec in root:
        if sec.tag in SEKCJE:
            tagGrupy, tagElementu = SEKCJE[sec.tag]
            zejdz(sec, "", True, tagGrupy, tagElementu)
    return out


def main():
    zapisz = len(sys.argv) > 1 and sys.argv[1] == "zapisz"
    profil = najnowszyProfil()
    aktywnosc = zbierzAktywnosc(profil)
    print("Profil:     %s" % os.path.basename(profil))
    print("Elementow:  %d" % len(aktywnosc))

    tekst = io.open(CONFLICTS, encoding="utf-8", newline="").read()
    wzor = re.compile(r'(path = "((?:[^"\\]|\\.)*)", active = )(true|false)')

    zmiany, nieznane = [], set()

    def podmien(m):
        sciezka = m.group(2).replace('\\\\', '\\')
        bylo = m.group(3)
        if sciezka not in aktywnosc:
            nieznane.add(sciezka)
            return m.group(0)
        jest = "true" if aktywnosc[sciezka] else "false"
        if jest != bylo:
            zmiany.append((sciezka, bylo, jest))
        return m.group(1) + jest

    nowy = wzor.sub(podmien, tekst)

    print("Do zmiany:  %d" % len(zmiany))
    for sciezka, bylo, jest in zmiany[:40]:
        print("   %-5s -> %-5s  %s" % (bylo, jest, sciezka))
    if len(zmiany) > 40:
        print("   ... i jeszcze %d" % (len(zmiany) - 40))
    if nieznane:
        print("Nie ma ich w profilu (zostawiam bez zmian): %d" % len(nieznane))
        for s in sorted(nieznane)[:10]:
            print("   %s" % s)

    if not zapisz:
        print("\n(tryb podgladu - nic nie zapisano; dopisz 'zapisz')")
        return
    if not zmiany:
        print("\nNic do zrobienia.")
        return
    io.open(CONFLICTS, "w", encoding="utf-8", newline="").write(nowy)
    print("\nZapisane: %s" % CONFLICTS)


if __name__ == "__main__":
    main()
