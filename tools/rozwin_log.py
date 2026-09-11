# -*- coding: utf-8 -*-
"""Odtwarza linie logiczne z logu Mudleta.

Po co to jest
-------------
Pliki `profiles/Warlock/log/*.txt` maja linie zawiniete na 100 znakach.
Robi to **Mudlet przy wyswietlaniu**, nie serwer Warlocka — a trigger dostaje
linie NIEZAWINIETA. Dowod siedzi w repo: `tools/tests/logi/ocen_surowe_z_gry.txt`
to zrzut zmiennej `line` prosto z triggera i sa tam linie po 506 znakow.

Wniosek praktyczny: wzorca triggera **nigdy nie przepisuj z logu .txt** —
przepiszesz urwane zdanie, ktore nigdy sie nie dopasuje. Najpierw przepusc log
przez ten skrypt.

Jak to dziala
-------------
Mudlet lamie zachlannie na granicy slowa. Linia jest kontynuacja poprzedniej,
gdy pierwsze slowo tej linii NIE ZMIESCILOBY SIE juz w poprzedniej:

    len(poprzedni_kawalek) + 1 + len(pierwsze_slowo) > 100

Porownujemy z dlugoscia OSTATNIEGO KAWALKA FIZYCZNEGO, nie calej sklejonej
linii — inaczej po pierwszej sklejce warunek jest zawsze prawdziwy i skleja sie
juz wszystko do konca pliku.

Czego to nie umie
-----------------
Rekonstrukcja jest heurystyczna: gdy osobna wiadomosc trafi zaraz po linii
wypelnionej niemal do konca, zostanie doklejona. Zmierzone na logu z 11.09.2026:
ok. 47 takich sklejek na 5682, czyli niecaly 1%. Poznasz je po tym, ze w srodku
linii stoi poczatek innej wiadomosci (" Wyprowadzasz ", " Zabiles ", " Ruszasz ").
Straz przy granicy zdania (patrz KONIEC ponizej) odsiewa czesc z nich.

Uzycie
------
    python tools/rozwin_log.py <log.txt> [wynik.txt]

Bez drugiego argumentu pisze na stdout. Kazda linia wyniku ma prefiks:

    "<nr_linii_fizycznej>|<tresc>"          gdy nic nie doklejono
    "<nr>+<ile_doklejonych>|<tresc>"        gdy linia powstala ze sklejki

Wejscie moze byc w cp1250 (tak zapisuje Mudlet na Windows) albo w UTF-8 —
kodowanie jest wykrywane. Wyjscie jest zawsze w UTF-8 z koncami linii LF.
"""

import io
import sys

WRAP = 100
KONIEC = (".", "!", "?", ":", '"')
KODOWANIA = ("utf-8", "cp1250", "iso-8859-2", "cp852", "latin-1")


def wczytaj(sciezka):
    """Zwraca liste linii. Kodowanie wykrywa proba dekodowania."""
    surowe = open(sciezka, "rb").read()
    for kod in KODOWANIA:
        try:
            return surowe.decode(kod).split("\n")
        except UnicodeDecodeError:
            continue
    return surowe.decode("latin-1").split("\n")


def rozwin(linie, wrap=WRAP):
    """Skleja zawiniete linie. Zwraca liste (tresc, nr_pierwszej, ile_fizycznych)."""
    out = []  # [tresc, nr, ile_fizycznych, dlugosc_ostatniego_kawalka]
    for i, fizyczna in enumerate(linie):
        nr = i + 1
        if out:
            poprzednia = out[-1][0].rstrip()
            ostatni = out[-1][3]
            tresc = fizyczna.strip()
            pierwsze = tresc.split(" ")[0] if tresc else ""
            kontynuacja = (
                tresc != ""
                and ostatni > 0
                and pierwsze != ""
                and not fizyczna.startswith("> ")
                and ostatni + 1 + len(pierwsze) > wrap
            )
            # Granica zdania, a dalej wielka litera albo znacznik skryptu:
            # to raczej NOWA wiadomosc niz zawiniecie. Sklejamy tylko przy
            # bardzo ciasnym wypelnieniu wiersza, gdzie przypadek jest malo
            # prawdopodobny.
            if (kontynuacja
                    and poprzednia.endswith(KONIEC)
                    and (tresc[0].isupper() or tresc[0] in "[#^*?")
                    and ostatni < wrap - 3):
                kontynuacja = False
            if kontynuacja:
                out[-1][0] = poprzednia + " " + tresc
                out[-1][2] += 1
                out[-1][3] = len(fizyczna.rstrip())
                continue
        out.append([fizyczna.rstrip(), nr, 1, len(fizyczna.rstrip())])
    return [(t, nr, n) for t, nr, n, _ in out]


def main(argv):
    if len(argv) < 2:
        sys.stderr.write(__doc__)
        return 2
    linie = wczytaj(argv[1])
    logiczne = rozwin(linie)
    wynik = u"".join(
        u"%d%s|%s\n" % (nr, (u"+%d" % (n - 1)) if n > 1 else u"", t)
        for t, nr, n in logiczne
    )
    if len(argv) > 2:
        with io.open(argv[2], "w", encoding="utf-8", newline="\n") as f:
            f.write(wynik)
        sklejen = sum(n - 1 for _, _, n in logiczne)
        sys.stderr.write("fizycznych: %d  logicznych: %d  sklejen: %d\n"
                         % (len(linie), len(logiczne), sklejen))
    else:
        out = io.open(sys.stdout.fileno(), "w", encoding="utf-8", newline="\n")
        out.write(wynik)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
