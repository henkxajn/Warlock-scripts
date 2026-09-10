#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Generator modulow Lua z eksportu Mudleta (legacy/stary-setup.xml).

Uruchomienie:
    python tools/migrate.py

Wejscie : legacy/stary-setup.xml
Wyjscie : modules/legacy/**  (nadpisywane w calosci)
          MIGRACJA-RAPORT.md (statystyki + wykryte konflikty)

Zasada naczelna: 1:1. Wzorce i kod Lua sa przepisywane BEZ ZMIAN
merytorycznych. Jedyne transformacje sa mechaniczne i udokumentowane
w README.md (sekcja "Mapowanie XML -> Lua").
"""

import xml.etree.ElementTree as ET
import hashlib
import json
import os
import re
import sys
import shutil
from collections import OrderedDict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XML = os.path.join(ROOT, "legacy", "stary-setup.xml")
OUT = os.path.join(ROOT, "modules", "legacy")

# Typy wzorcow wg Mudleta (regexCodePropertyList)
PT = {0: "substring", 1: "regex", 2: "begin", 3: "exact",
      4: "luafunction", 5: "linespacer", 6: "color", 7: "prompt"}

# Nazwa folderu-importu tworzonego przez Mudleta przy imporcie profilu.
DATED_RE = re.compile(r"^\d{4}-\d{2}-\d{2}#\d{2}-\d{2}-\d{2}$")

# Paczki dostarczane razem z Mudletem (mudlet-lua/lua/*) - nie sa wlasnoscia uzytkownika.
MUDLET_BUILTIN = {"echo", "run-lua-code", "deleteOldProfiles",
                  "enable-accessibility", "gui-drop"}
# Paczka zewnetrzna instalowana z GitHuba (WarlockMud/mudlet-scripts).
UPSTREAM = {"warlock_scripts", "WarlockScriptsInstaller"}

CONTAINER = {"TriggerGroup", "AliasGroup", "ScriptGroup", "KeyGroup", "TimerGroup",
             "Trigger", "Alias", "Script", "Key", "Timer"}


# --------------------------------------------------------------------------
# pomocnicze
# --------------------------------------------------------------------------

def txt(el, tag):
    n = el.find(tag)
    return (n.text or "") if n is not None else ""


def lst(el, tag):
    n = el.find(tag)
    return [(c.text or "") for c in n] if n is not None else []


def canon(el):
    """Kanoniczna serializacja poddrzewa - do wykrywania duplikatow."""
    parts = [el.tag, "|".join("%s=%s" % kv for kv in sorted(el.attrib.items()))]
    for ch in el:
        if len(ch) == 0 and ch.tag not in ("regexCodeList", "regexCodePropertyList",
                                           "eventHandlerList"):
            parts.append("%s=%s" % (ch.tag, ch.text or ""))
        else:
            parts.append(canon(ch))
    return "\n".join(parts)


def slug(s):
    s = s.strip().lower()
    repl = {"ą": "a", "ć": "c", "ę": "e", "ł": "l", "ń": "n",
            "ó": "o", "ś": "s", "ź": "z", "ż": "z"}
    for k, v in repl.items():
        s = s.replace(k, v)
    s = re.sub(r"[^a-z0-9]+", "_", s)
    s = re.sub(r"_+", "_", s).strip("_")
    return s or "bez_nazwy"


def lua_str(s):
    """Bezpieczny literal Lua. Bajty >127 (UTF-8) przechodza bez zmian."""
    out = ['"']
    for ch in s:
        o = ord(ch)
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif o < 32 or o == 127:
            out.append("\\%d" % o)
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def lua_long_string(s):
    """Literal [==[...]==] z poziomem, ktorego nie ma w tresci."""
    lvl = 0
    while ("]" + "=" * lvl + "]") in s or s.endswith("]" + "=" * lvl):
        lvl += 1
    eq = "=" * lvl
    return "[%s[\n%s\n]%s]" % (eq, s, eq)


LUAC = os.environ.get("LUAC") or shutil.which("luac5.1") or shutil.which("luac")
_luac_warned = [False]


def lua_parses(snippet):
    """True/False/None(nie wiadomo - brak luac)."""
    if not LUAC:
        if not _luac_warned[0]:
            _luac_warned[0] = True
            sys.stderr.write(
                "UWAGA: nie znaleziono luac5.1 - pomijam walidacje skladni Lua.\n"
                "       Ustaw zmienna LUAC na sciezke do luac5.1.exe, zeby ja wlaczyc.\n")
        return None
    import subprocess, tempfile
    fd, tmp = tempfile.mkstemp(suffix=".lua")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(snippet)
        r = subprocess.run([LUAC, "-p", tmp], capture_output=True)
        return r.returncode == 0
    finally:
        try:
            os.remove(tmp)
        except OSError:
            pass


def to_pcre_literal(text):
    """Zamienia wzorzec doslowny (substring/exact/begin) na rownowazny PCRE.

    Escapuje wylacznie znaki ASCII spoza [A-Za-z0-9_]; bajty UTF-8 zostaja
    nietkniete (Mudlet kompiluje PCRE_UTF8|PCRE_UCP)."""
    out = []
    for ch in text:
        if ch.isascii() and not (ch.isalnum() or ch == "_"):
            out.append("\\" + ch)
        else:
            out.append(ch)
    return "".join(out)


# --------------------------------------------------------------------------
# parsowanie
# --------------------------------------------------------------------------

class Item(object):
    def __init__(self, kind, segs, name, active, data, order):
        self.kind = kind          # trigger | alias | script | key
        self.segs = list(segs)    # segmenty sciezki (nazwy moga zawierac "/")
        self.path = "/" + "/".join(segs)   # do wyswietlania
        self.name = name
        self.active = active      # efektywny (z dziedziczeniem po folderach)
        self.own_active = data.pop("own_active")
        self.data = data
        self.order = order
        self.tier = None
        self.duplicate_of = None


def parse():
    tree = ET.parse(XML)
    root = tree.getroot()
    items = []
    counter = [0]

    # 1) wykryj folder-import (duplikat) i zbuduj mape hash -> sciezka
    dup_paths = set()
    for pkg in root:
        outside = {}
        dated = []
        for ch in pkg:
            if ch.tag not in CONTAINER:
                continue
            nm = txt(ch, "name")
            if ch.tag.endswith("Group") and DATED_RE.match(nm):
                dated.append(ch)
            else:
                outside[canon(ch)] = nm
        for d in dated:
            for ch in d:
                if ch.tag not in CONTAINER:
                    continue
                c = canon(ch)
                if c in outside:
                    dup_paths.add("/%s/%s" % (txt(d, "name"), txt(ch, "name")))

    # 2) przejdz drzewo
    def walk(el, segs, active, chain):
        for ch in el:
            if ch.tag not in CONTAINER:
                continue
            nm = txt(ch, "name")
            p = segs + [nm]
            eff = active and (ch.get("isActive") == "yes")

            if ch.tag.endswith("Group") and ch.get("isFolder") == "yes":
                walk(ch, p, eff, chain)
                continue

            counter[0] += 1
            own = ch.get("isActive") == "yes"

            if ch.tag == "Trigger":
                props = [int(x) for x in lst(ch, "regexCodePropertyList")]
                pats = lst(ch, "regexCodeList")
                data = dict(
                    own_active=own,
                    patterns=[(PT.get(t, str(t)), s) for t, s in zip(props, pats)],
                    multiline=ch.get("isMultiline") == "yes",
                    matchAll=ch.get("isPerlSlashGOption") == "yes",
                    filter=ch.get("isFilterTrigger") == "yes",
                    highlight=ch.get("isColorizerTrigger") == "yes",
                    fgColor=txt(ch, "mFgColor"),
                    bgColor=txt(ch, "mBgColor"),
                    soundTrigger=ch.get("isSoundTrigger") == "yes",
                    soundFile=txt(ch, "mSoundFile"),
                    fireLength=int(txt(ch, "mStayOpen") or 0),
                    lineDelta=int(txt(ch, "conditonLineDelta") or 0),
                    command=txt(ch, "mCommand"),
                    code=txt(ch, "script"),
                    parents=list(chain),
                )
                items.append(Item("trigger", p, nm, eff, data, counter[0]))
                walk(ch, p, eff, chain + [(nm, data["patterns"])])

            elif ch.tag == "Alias":
                data = dict(own_active=own, regex=txt(ch, "regex"),
                            command=txt(ch, "command"), code=txt(ch, "script"))
                items.append(Item("alias", p, nm, eff, data, counter[0]))
                walk(ch, p, eff, chain)

            elif ch.tag == "Script":
                data = dict(own_active=own, code=txt(ch, "script"),
                            events=lst(ch, "eventHandlerList"))
                items.append(Item("script", p, nm, eff, data, counter[0]))
                walk(ch, p, eff, chain)

            elif ch.tag == "Key":
                data = dict(own_active=own, keyCode=txt(ch, "keyCode"),
                            keyModifier=txt(ch, "keyModifier"),
                            command=txt(ch, "command"), code=txt(ch, "script"))
                items.append(Item("key", p, nm, eff, data, counter[0]))
                walk(ch, p, eff, chain)

    for pkg in root:
        walk(pkg, [], True, [])

    # 3) tier + oznaczenie duplikatow
    for it in items:
        seg = it.segs
        top = seg[0]
        rest = seg[1:]
        if DATED_RE.match(top):
            branch = "/%s/%s" % (top, rest[0]) if rest else None
            if branch in dup_paths:
                it.duplicate_of = "/" + "/".join(rest)
            head = rest[0] if rest else top
        else:
            head = top
        if head in MUDLET_BUILTIN:
            it.tier = "mudlet_builtin"
        elif head in UPSTREAM:
            it.tier = "warlock_scripts"
        else:
            it.tier = "user"

    return items


# --------------------------------------------------------------------------
# generowanie Lua
# --------------------------------------------------------------------------

HDR = """-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : %s
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

"""

FTR = """
end
"""


BROKEN = []


def emit_code(code, path, indent="  "):
    """Cialo funkcji - DOSLOWNIE, bez zmiany wciec (chroni stringi [[...]]).

    Jesli oryginal ma blad skladni, kod NIE jest poprawiany: laduje do pola
    brokenCode jako tekst, a runtime probuje go skompilowac loadstringiem
    (dokladnie tak, jak robi Mudlet) i zglasza blad przy rejestracji. Dzieki
    temu jeden zepsuty element nie psuje calego pliku modulu."""
    body = code.rstrip("\n")
    if body.strip() == "":
        return "function() end", None
    if lua_parses("return function()\n" + body + "\nend\n") is False:
        BROKEN.append(path)
        return None, lua_long_string(body)
    return "function()\n" + body + "\n" + indent + "end", None


def code_fields(code, path, indent="  "):
    fn, broken = emit_code(code, path, indent)
    if broken is not None:
        return ("  -- !!! ORYGINAL MA BLAD SKLADNI LUA - zachowany 1:1, bez poprawek.\n"
                "  -- Szczegoly w MIGRACJA-UWAGI.md. Runtime zglosi blad przy rejestracji.\n"
                "  brokenCode = " + broken + ",")
    return "  code = " + fn + ","


def emit_trigger(it):
    d = it.data
    L = []
    a = L.append
    a("wl.trigger{")
    a("  path = %s," % lua_str(it.path))
    a("  name = %s," % lua_str(it.name))
    a("  active = %s," % ("true" if it.active else "false"))
    if not it.own_active:
        a("  -- UWAGA: wylaczony we wlasnych ustawieniach (isActive=no)")
    elif not it.active:
        a("  -- UWAGA: wylaczony przez nadrzedny folder")
    a("  patterns = {")
    for t, s in d["patterns"]:
        a("    { %-11s %s }," % ('"%s",' % t, lua_str(s)))
    a("  },")
    flags = []
    if d["multiline"]:
        flags.append("  multiline  = true,")
    if d["matchAll"]:
        flags.append("  matchAll   = true,")
    if d["filter"]:
        flags.append("  filter     = true,")
    if d["fireLength"]:
        flags.append("  fireLength = %d," % d["fireLength"])
    if d["lineDelta"]:
        flags.append("  lineDelta  = %d," % d["lineDelta"])
    if d["highlight"]:
        flags.append("  highlight  = { fg = %s, bg = %s }," %
                     (lua_str(d["fgColor"]), lua_str(d["bgColor"])))
    if d["soundTrigger"] or d["soundFile"]:
        flags.append("  sound      = %s," % lua_str(d["soundFile"]))
    if d["command"]:
        flags.append("  command    = %s," % lua_str(d["command"]))
    if d["parents"]:
        flags.append("  parents = {")
        for pname, ppats in d["parents"]:
            flags.append("    { name = %s, patterns = {" % lua_str(pname))
            for t, s in ppats:
                flags.append("      { %-11s %s }," % ('"%s",' % t, lua_str(s)))
            flags.append("    } },")
        flags.append("  },")
    L.extend(flags)
    a(code_fields(d["code"], it.path))
    a("}")
    return "\n".join(L)


def emit_alias(it):
    d = it.data
    L = ["wl.alias{",
         "  path = %s," % lua_str(it.path),
         "  name = %s," % lua_str(it.name),
         "  active = %s," % ("true" if it.active else "false"),
         "  regex = %s," % lua_str(d["regex"])]
    if d["command"]:
        L.append("  command = %s," % lua_str(d["command"]))
    L.append(code_fields(d["code"], it.path))
    L.append("}")
    return "\n".join(L)


def emit_key(it):
    d = it.data
    L = ["wl.key{",
         "  path = %s," % lua_str(it.path),
         "  name = %s," % lua_str(it.name),
         "  active = %s," % ("true" if it.active else "false"),
         "  keyCode = %s," % (d["keyCode"] or "0"),
         "  keyModifier = %s," % (d["keyModifier"] or "0")]
    if d["command"]:
        L.append("  command = %s," % lua_str(d["command"]))
    L.append(code_fields(d["code"], it.path))
    L.append("}")
    return "\n".join(L)


def emit_script(it):
    d = it.data
    L = ["wl.script{",
         "  path = %s," % lua_str(it.path),
         "  name = %s," % lua_str(it.name),
         "  active = %s," % ("true" if it.active else "false")]
    if d["events"]:
        L.append("  events = { %s }," % ", ".join(lua_str(e) for e in d["events"]))
    L.append(code_fields(d["code"], it.path))
    L.append("}")
    return "\n".join(L)


EMIT = {"trigger": emit_trigger, "alias": emit_alias,
        "key": emit_key, "script": emit_script}


def module_file(it):
    """Sciezka pliku modulu dla danego elementu."""
    seg = list(it.segs)
    if DATED_RE.match(seg[0]):
        seg = seg[1:]
    # sciezka wewnatrz tieru, bez nazwy samego elementu
    if seg and seg[0] in (MUDLET_BUILTIN | UPSTREAM):
        rel = seg[1:-1]
    else:
        rel = seg[:-1]
    if it.kind == "script":
        return "%s/scripts/%s.lua" % (it.tier, slug(it.name))
    if not rel:
        base = "_glowne"
    else:
        base = "_".join(slug(x) for x in rel[:2])
    return "%s/%s/%s.lua" % (it.tier, it.kind + "y" if it.kind != "key" else "keys", base)


def main():
    items = parse()

    # Kasujemy wylacznie to, co sami generujemy - init.lua i manifest.lua
    # w modules/legacy/ sa pisane recznie.
    os.makedirs(OUT, exist_ok=True)
    for tier in ("mudlet_builtin", "warlock_scripts", "user"):
        d = os.path.join(OUT, tier)
        if os.path.isdir(d):
            shutil.rmtree(d)
    for f in ("index.lua", "conflicts.lua"):
        fp = os.path.join(OUT, f)
        if os.path.isfile(fp):
            os.remove(fp)

    unique = [i for i in items if i.duplicate_of is None]
    dups = [i for i in items if i.duplicate_of is not None]

    files = OrderedDict()
    for it in unique:
        f = module_file(it)
        files.setdefault(f, []).append(it)

    for fname, its in files.items():
        full = os.path.join(OUT, fname.replace("/", os.sep))
        os.makedirs(os.path.dirname(full), exist_ok=True)
        folder = ("/" + "/".join(its[0].segs[:-1])) or "/"
        with open(full, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(HDR % folder)
            for it in sorted(its, key=lambda x: x.order):
                fh.write(EMIT[it.kind](it))
                fh.write("\n\n")
            fh.write(FTR)

    # index.lua - kolejnosc ladowania: scripts -> triggers -> aliases -> keys
    order_kind = {"script": 0, "trigger": 1, "alias": 2, "key": 3}

    def fkey(f):
        its = files[f]
        return (order_kind[its[0].kind], min(i.order for i in its))

    idx = os.path.join(OUT, "index.lua")
    with open(idx, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- WYGENEROWANE AUTOMATYCZNIE przez tools/migrate.py - NIE EDYTUJ.\n")
        fh.write("-- Kolejnosc ladowania: skrypty (definiuja globalne funkcje),\n")
        fh.write("-- potem triggery, aliasy, keybindy.\n\nreturn {\n")
        for f in sorted(files, key=fkey):
            its = files[f]
            tier = its[0].tier
            n_on = sum(1 for i in its if i.active)
            fh.write('  { tier = %-17s file = %-46s items = %2d, active = %2d },\n'
                     % ('"%s",' % tier, '"%s",' % f, len(its), n_on))
        fh.write("}\n")

    # ---------------- raport ----------------
    stats = {}
    for it in unique:
        k = (it.tier, it.kind)
        stats.setdefault(k, [0, 0])
        stats[k][0] += 1
        if it.active:
            stats[k][1] += 1

    report = []
    report.append("# Raport migracji (wygenerowany przez tools/migrate.py)\n")
    report.append("Zrodlo: `legacy/stary-setup.xml`\n")
    report.append("\n## Co znaleziono\n")
    report.append("| galaz | rodzaj | wszystkich | aktywnych |")
    report.append("|---|---|---:|---:|")
    for (tier, kind) in sorted(stats):
        n, a = stats[(tier, kind)]
        report.append("| %s | %s | %d | %d |" % (tier, kind, n, a))
    report.append("")
    report.append("\n## Pominiete duplikaty\n")
    report.append("Folder importu profilu Mudleta zawieral kopie bajt-w-bajt "
                  "identyczne z elementami spoza niego. Kazdy taki element wystepuje "
                  "w repo **raz**; ponizej lista pominietych kopii (%d szt.).\n"
                  % len(dups))
    bykind = {}
    for d in dups:
        bykind.setdefault(d.kind, 0)
        bykind[d.kind] += 1
    for k, v in sorted(bykind.items()):
        report.append("* %s: %d" % (k, v))

    report.append("")
    report.append("\n## Elementy z bledem skladni w oryginale\n")
    if BROKEN:
        report.append("Kod przepisany 1:1, BEZ poprawek. Runtime zglosi blad przy "
                      "probie rejestracji (tak samo jak Mudlet).\n")
        for b in BROKEN:
            report.append("* `%s`" % b)
    elif LUAC:
        report.append("Brak - wszystkie ciala funkcji kompiluja sie poprawnie.")
    else:
        report.append("Nie sprawdzono (brak luac5.1 - ustaw zmienna LUAC).")

    with open(os.path.join(ROOT, "MIGRACJA-RAPORT.md"), "w",
              encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(report) + "\n")

    # dane do analizy konfliktow (uzywane przez modules/core.lua)
    conflicts = {"aliases": [], "triggerPatterns": [], "keys": []}
    for it in unique:
        if it.kind == "alias":
            conflicts["aliases"].append({"path": it.path, "regex": it.data["regex"],
                                         "active": it.active})
        elif it.kind == "trigger":
            for t, s in it.data["patterns"]:
                conflicts["triggerPatterns"].append(
                    {"path": it.path, "type": t, "pattern": s, "active": it.active})
        elif it.kind == "key":
            conflicts["keys"].append({"path": it.path, "keyCode": it.data["keyCode"],
                                      "keyModifier": it.data["keyModifier"],
                                      "active": it.active})

    with open(os.path.join(OUT, "conflicts.lua"), "w",
              encoding="utf-8", newline="\n") as fh:
        fh.write("-- WYGENEROWANE AUTOMATYCZNIE przez tools/migrate.py - NIE EDYTUJ.\n")
        fh.write("-- Spis wzorcow legacy. Uzywany przez wl.checkConflicts() do\n")
        fh.write("-- ostrzegania, gdy NOWY modul koliduje ze starym zestawem.\n\n")
        fh.write("return {\n  aliases = {\n")
        for a in conflicts["aliases"]:
            fh.write("    { regex = %s, path = %s, active = %s },\n" %
                     (lua_str(a["regex"]), lua_str(a["path"]),
                      "true" if a["active"] else "false"))
        fh.write("  },\n  triggers = {\n")
        for t in conflicts["triggerPatterns"]:
            fh.write("    { type = %s, pattern = %s, path = %s, active = %s },\n" %
                     (lua_str(t["type"]), lua_str(t["pattern"]), lua_str(t["path"]),
                      "true" if t["active"] else "false"))
        fh.write("  },\n  keys = {\n")
        for k in conflicts["keys"]:
            fh.write("    { keyCode = %s, keyModifier = %s, path = %s, active = %s },\n" %
                     (k["keyCode"] or "0", k["keyModifier"] or "0",
                      lua_str(k["path"]), "true" if k["active"] else "false"))
        fh.write("  },\n}\n")

    if BROKEN:
        print("UWAGA: %d elementow ma blad skladni w oryginale (nie poprawiono):" % len(BROKEN))
        for b in BROKEN:
            print("   " + b)
    print("Wygenerowano %d plikow modulow w modules/legacy/" % len(files))
    print("Elementy unikalne: %d, pominiete duplikaty: %d" % (len(unique), len(dups)))
    for (tier, kind) in sorted(stats):
        n, a = stats[(tier, kind)]
        print("   %-16s %-8s %3d (aktywnych %3d)" % (tier, kind, n, a))


if __name__ == "__main__":
    main()
