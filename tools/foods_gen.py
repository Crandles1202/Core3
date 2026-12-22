#!/usr/bin/env python3
"""foods_gen.py — the food vendor's shelves (Final Boss 2.16), generated from the game's own data.

Every crafted dish, dessert and drink (object/tangible/food/crafted/{dish,dessert,drink}_*) becomes a row with good, not
master, numbers: QUALITY of the way from the worst to the best end of the template's experimentation bands (nutrition,
duration and uses upward, filling downward toward the lightest), truncated as the server truncates. A template with no
numbers does nothing when eaten and is not sold, except the INGREDIENTS other recipes ask for, sold bare and labelled.
The cantina (bartender) drinks come as they are. Spice — the smugglers' trade — is left out.
Names come from the game's food_name table out of the archives (the key is the file stem without its kind prefix).
Edit this generator, not the Lua it writes.

  tools/foods_gen.py            # writes MMOCoreORB/bin/scripts/screenplays/tasks/tatooine/fb_food_vendor_catalogue.lua
  tools/foods_gen.py --list
  tools/foods_gen.py --check    # no write: the committed file is current, the numbers and the ingredients hold
"""
import glob, importlib.machinery, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "MMOCoreORB", "bin", "scripts")
OUT = os.path.join(ROOT, "screenplays", "tasks", "tatooine", "fb_food_vendor_catalogue.lua")
CG = importlib.machinery.SourceFileLoader("components_gen", os.path.join(HERE, "components_gen.py")).load_module()
KINDS = [("dish", "Dishes", 500), ("dessert", "Desserts", 400), ("drink", "Drinks", 300)]
CANTINA_PRICE = 150
QUALITY = 0.75   # how good: 0 = the worst a chef can turn out, 1 = a master's best
# effectType (Consumable.idl) says what a template's "flavor" band means. Only these are a time in seconds (attribute,
# duration and skill buffs); in a delayed buff (3) it is a count of charges, in an instant food (0) a strength (burst run's
# cooldown cut, in percent) or nothing, in a healing food (6) nothing. QUALITY applies to all of them: more is better.
TIMED = (1, 2, 4)
VENDOR = os.path.join(os.path.dirname(OUT), "fb_food_vendor.lua")
INGREDIENTS = ("dish_protato", "dish_soypro", "drink_alcohol", "dessert_sweet_cake_mix")

def good(worst, best):
    return int(worst + (best - worst) * QUALITY)

def num(body, key, default=None):
    m = re.search(r"\b%s\s*=\s*(-?\d+(?:\.\d+)?)" % key, body)
    return float(m.group(1)) if m else default

def rows():
    out = {}
    for kind, shelf, price in KINDS:
        for f in sorted(glob.glob(os.path.join(ROOT, "object", "tangible", "food", "crafted", kind + "_*.lua"))):
            body = open(f).read()
            if not re.search(r"addTemplate\(", body):
                continue
            stem = os.path.basename(f)[:-4]
            path = "object/tangible/food/crafted/%s.iff" % stem
            key = stem[len(kind) + 1:]
            name = CG.stf_table("food_name").get(key) or CG.human(key)
            row = dict(name=name.strip(), template=path, price=price)
            if stem in INGREDIENTS:
                row["name"] += " (ingredient)"
                out.setdefault(shelf, []).append(row)
                continue
            species = (re.search(r'speciesRestriction\s*=\s*"([^"]*)"', body) or [None, ""])[1]
            if species == "pets" or not num(body, "nutritionMax", 0):
                continue   # pet food, or an empty template: eating it does nothing
            def band(key, default):
                lo, hi = num(body, key + "Min", default), num(body, key + "Max", default)
                return min(lo, hi), max(lo, hi)
            light, heavy = band("filling", 10)
            row.update(nutrition=good(*band("nutrition", 0)), duration=good(*band("flavor", 0)),
                quantity=max(1, good(*band("quantity", 1))), filling=good(heavy, light), effect=int(num(body, "effectType", 0)),
                species=species)
            out.setdefault(shelf, []).append(row)
    for f in sorted(glob.glob(os.path.join(ROOT, "object", "tangible", "food", "bartender_drinks", "*.lua"))):
        body = open(f).read()
        if not re.search(r"addTemplate\(", body):
            continue
        stem = os.path.basename(f)[:-4]
        name = CG.stf_table("food_name").get(stem) or CG.human(stem)
        out.setdefault("Cantina drinks", []).append(dict(name=name.strip(), template="object/tangible/food/bartender_drinks/%s.iff" % stem, price=CANTINA_PRICE))
    for shelf, items in out.items():
        seen = {}
        for it in items:
            if it["name"] in seen:
                it["name"] = "%s [%s]" % (it["name"], os.path.basename(it["template"])[:-4])
            seen[it["name"]] = True
        items.sort(key=lambda it: it["name"])
    order = [s for _, s, _ in KINDS] + ["Cantina drinks"]
    return [(s, out[s]) for s in order if s in out]

def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

def render(shelves):
    lines = ["-- fb_food_vendor_catalogue.lua — GENERATED by tools/foods_gen.py (Final Boss 2.16); edit the generator.",
             "-- A row with `nutrition` is a crafted food given from its template and set to good numbers (setConsumableValues);",
             "-- a row without is an ingredient or a cantina drink, given as the game makes it.",
             "FbFoodVendorCatalogue = {"]
    for shelf, items in shelves:
        lines.append("\t{ name = %s, items = {" % lua_str(shelf))
        for it in items:
            if "nutrition" in it:
                lines.append("\t\t{ name = %s, template = %s, price = %d, nutrition = %d, duration = %d, quantity = %d, filling = %d, effect = %d, species = %s }," % (
                    lua_str(it["name"]), lua_str(it["template"]), it["price"], it["nutrition"], it["duration"], it["quantity"], it["filling"], it["effect"], lua_str(it["species"])))
            else:
                lines.append("\t\t{ name = %s, template = %s, price = %d }," % (lua_str(it["name"]), lua_str(it["template"]), it["price"]))
        lines.append("\t} },")
    lines.append("}")
    return "\n".join(lines) + "\n"

def check(shelves):
    """-> list of problems; reads the templates and the food recipes, writes nothing"""
    bad = []
    if not os.path.exists(OUT) or open(OUT).read() != render(shelves):
        bad.append("catalogue is stale: run tools/foods_gen.py")
    recipes = "".join(m.group(1) for f in glob.glob(os.path.join(ROOT, "object", "draft_schematic", "**", "*.lua"), recursive=True)
                      for m in re.finditer(r"resourceTypes\s*=\s*\{([^}]*)\}", open(f).read()))
    sold = {}
    for shelf, items in shelves:
        for it in items:
            sold[os.path.basename(it["template"])[:-4]] = it
            if "nutrition" in it and (it["nutrition"] <= 0 or it["quantity"] <= 0):
                bad.append("%s does nothing" % it["name"])
    for stem in INGREDIENTS:
        if stem not in sold or "nutrition" in sold[stem]:
            bad.append("ingredient %s is not sold bare" % stem)
        if "/shared_%s.iff" % stem not in recipes:
            bad.append("no recipe asks for %s" % stem)
    for f in glob.glob(os.path.join(ROOT, "object", "tangible", "food", "crafted", "*.lua")):
        stem = os.path.basename(f)[:-4]
        pets = 'speciesRestriction = "pets"' in open(f).read()   # pet food is not her trade (Pastebread)
        if stem not in sold and not pets and "/shared_%s.iff" % stem in recipes:
            bad.append("%s is left off the shelves but a recipe asks for it" % stem)
    return bad + check_rows_text(shelves)

def check_rows_text(shelves):
    """the window's own rowText, run on every crafted row: a time on timed foods and on nothing else"""
    lua = ("ScreenPlay = { new = function(_, t) return t end }\n"
           "dofile(arg[1]) dofile(arg[2])\n"
           "for _, s in ipairs(FbFoodVendorCatalogue) do for _, it in ipairs(s.items) do\n"
           "  if it.nutrition then print(it.template .. '\\t' .. FbFoodVendor:rowText(it)) end\n"
           "end end\n")
    run = subprocess.run(["lua5.3", "-", OUT, VENDOR], input=lua, capture_output=True, text=True)
    if run.returncode:
        return ["rowText did not run: " + run.stderr.strip()]
    text = dict(line.split("\t", 1) for line in run.stdout.splitlines())
    bad = []
    for _, items in shelves:
        for it in items:
            if "nutrition" not in it:
                continue
            row, timed = text.get(it["template"], ""), it["effect"] in TIMED
            want = "%s \u2014 %d uses" % (it["name"], it["quantity"])
            if timed:
                want += ", %d min" % ((it["duration"] + 30) // 60)
                if it["duration"] < 60:
                    bad.append("%s is timed but lasts under a minute" % it["name"])
            if not row.endswith(want):
                bad.append("row reads %r, wanted ...%r" % (row, want))
    return bad

def main(argv):
    shelves = rows()
    if "--list" in argv:
        for shelf, items in shelves:
            print("%s (%d)" % (shelf, len(items)))
            for it in items:
                print("   %-40s %5d cr  %s" % (it["name"], it["price"], "n%d d%ds x%d f%d" % (it["nutrition"], it["duration"], it["quantity"], it["filling"]) if "nutrition" in it else "as is"))
        return 0
    if "--check" in argv:
        bad = check(shelves)
        for line in bad:
            print("FAIL " + line)
        print("foods check: %d rows, %d problem(s)" % (sum(len(i) for _, i in shelves), len(bad)))
        return 1 if bad else 0
    open(OUT, "w").write(render(shelves))
    print("wrote %s: %d shelves, %d rows" % (os.path.relpath(OUT), len(shelves), sum(len(i) for _, i in shelves)))
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
