#!/usr/bin/env python3
"""guild_gen.py — the Crafters' Guild order list (Final Boss 2.18): hand-picked items, checked against the game data.

For every pick it reads the draft schematic (name, XP type, target object, ingredient slots), finds the skill box
that grants it (datatables/skill/skills.iff -> datatables/crafting/schematic_group.iff) and checks that every
required component is on the component depot's shelves. A pick that fails a check stops the run.

    tools/guild_gen.py            write screenplays/tasks/tatooine/fb_guild_catalogue.lua
    tools/guild_gen.py --check    exit 1 if the file differs from what would be written
"""
import collections, glob, importlib.machinery, os, re, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = os.path.join(HERE, "..", "MMOCoreORB", "bin", "scripts")
OUT = os.path.join(SCRIPTS, "screenplays", "tasks", "tatooine", "fb_guild_catalogue.lua")
DEPOT = os.path.join(SCRIPTS, "screenplays", "tasks", "tatooine", "fb_component_depot_catalogue.lua")
PROFESSIONS = r"(crafting_(artisan|weaponsmith|armorsmith|tailor|chef|droidengineer|architect)|science_(medic|doctor))_"

# line -> (XP type, {tier: schematics under object/draft_schematic/})
PICKS = collections.OrderedDict([
    ("general", ("crafting_general", {
        1: "item/item_generic_tool weapon/knife_survival weapon/pistol_blaster_cdef item/item_fishing_pole "
           "clothing/clothing_shirt_casual_04 clothing/clothing_pants_casual_25 item/item_survey_tool_mineral "
           "food/dish_travel_biscuits item/item_repairkit_clothing weapon/staff",
        2: "item/item_repairkit_weapon weapon/staff_reinforced weapon/knife_twilek_dagger weapon/axe "
           "clothing/clothing_jacket_casual_12 clothing/clothing_backpack_field_01 clothing/clothing_armor_bone_chest"})),
    ("weapons", ("crafting_weapons_general", {
        2: "weapon/sword weapon/staff_metal weapon/pistol_blaster_d18 weapon/rifle_blaster_dlt20 weapon/pistol_blaster_dl44 "
           "weapon/rifle_light_blaster_dh17_carbine weapon/battleaxe weapon/baton_gaderiffi weapon/sword_curved",
        3: "weapon/pistol_blaster_dh17 weapon/rifle_blaster_e11 weapon/rifle_light_blaster_e11_carbine weapon/katana "
           "weapon/knife_vibroblade weapon/axe_vibro weapon/baton_stun"})),
    ("armor", ("crafting_clothing_armor", {
        2: "clothing/clothing_armor_zam_boots clothing/clothing_armor_zam_chest clothing/clothing_armor_zam_gloves "
           "clothing/clothing_armor_chitin_chest clothing/clothing_armor_chitin_boots clothing/clothing_armor_chitin_helmet",
        3: "clothing/clothing_armor_ubese_helmet clothing/clothing_armor_ubese_jacket clothing/clothing_armor_ubese_boots "
           "clothing/clothing_armor_padded_chest clothing/clothing_armor_padded_helmet"})),
    ("clothing", ("crafting_clothing_general", {
        2: "clothing/clothing_shirt_casual_03 clothing/clothing_pants_casual_01 clothing/clothing_jacket_casual_05 "
           "clothing/clothing_backpack_field_03 clothing/clothing_boots_casual_15 clothing/clothing_hat_field_04 "
           "clothing/clothing_jacket_field_13 clothing/clothing_pants_casual_08",
        3: "clothing/clothing_jacket_formal_03 clothing/clothing_robe_casual_04 clothing/clothing_backpack_field_06 "
           "clothing/clothing_jacket_field_10 clothing/clothing_dress_formal_14"})),
    ("food", ("crafting_food_general", {
        2: "food/dish_synthsteak food/dish_protato food/dessert_bantha_butter food/dessert_pastebread "
           "food/dessert_won_won food/dessert_chandad food/dessert_air_cake",
        3: "food/dish_gruuvan_shaal food/dish_havla food/dessert_gorrnar food/dessert_kiwik_clusjo_swirl "
           "food/dessert_vagnerian_canape food/dish_rakririan_burnout_sauce"})),
    ("medicine", ("crafting_medicine_general", {
        1: "chemistry/med_stimpack_a chemistry/medpack_wound_health_a chemistry/medpack_wound_action_a",
        2: "chemistry/med_stimpack_b chemistry/med_stimpack_c chemistry/medpack_wound_health_b "
           "chemistry/medpack_enhance_health_a chemistry/medpack_cure_disease_a",
        3: "chemistry/med_stimpack_d chemistry/med_stimpack_e chemistry/medpack_enhance_health_c chemistry/medpack_wound_health_d"})),
    ("droids", ("crafting_droid_general", {
        2: "droid/droid_mse droid/droid_treadwell droid/droid_dz70 droid/droid_r5 droid/droid_damage_repair_kit_a "
           "droid/droid_wound_repair_kit_a droid/droid_power droid/droid_r4",
        3: "droid/droid_r2 droid/droid_probot droid/droid_le_repair droid/droid_surgical droid/droid_r3 droid/droid_3p0"})),
    ("structures", ("crafting_structure_general", {
        2: "furniture/furniture_chair_cheap furniture/furniture_table_coffee_cheap furniture/furniture_chest_cheap "
           "furniture/furniture_plants_potted_small furniture/furniture_chair_divan furniture/furniture_bed_small "
           "furniture/furniture_couch_small",
        3: "furniture/furniture_bed_large furniture/furniture_couch_modern furniture/furniture_chair_modern "
           "furniture/furniture_table_modern furniture/furniture_terminal_wall"})),
])

_cg = importlib.machinery.SourceFileLoader("components_gen", os.path.join(HERE, "components_gen.py")).load_module()

def datatable(path):
    for recs in _cg._archives():
        rec = next((r for r in recs if r.name == path), None)
        if rec is not None:
            break
    else:
        sys.exit("not in the archives: " + path)
    b = rec.data()

    def chunk(at, tag):
        assert b[at:at + 4] == tag, (path, tag)
        n = struct.unpack(">I", b[at + 4:at + 8])[0]
        return b[at + 8:at + 8 + n], at + 8 + n

    cols, at = chunk(b.index(b"COLS"), b"COLS")
    n = struct.unpack("<I", cols[:4])[0]
    names = [c.decode() for c in cols[4:].split(b"\0")[:n]]
    types, at = chunk(at, b"TYPE")
    types = types.split(b"\0")[:n]
    rows, at = chunk(at, b"ROWS")
    count, p, out = struct.unpack("<I", rows[:4])[0], 4, []
    for _ in range(count):
        row = []
        for t in types:
            if t[:1].lower() == b"s":
                end = rows.index(b"\0", p)
                row.append(rows[p:end].decode("latin1"))
                p = end + 1
            else:
                row.append(struct.unpack("<f" if t[:1].lower() == b"f" else "<i", rows[p:p + 4])[0])
                p += 4
        out.append(dict(zip(names, row)))
    return out

def unshared(path):
    return path.replace("/shared_", "/")

def drafts():
    out = {}
    for f in glob.glob(os.path.join(SCRIPTS, "object", "draft_schematic", "**", "*.lua"), recursive=True):
        s = open(f, errors="ignore").read()
        m = re.search(r'addTemplate\(\w+,\s*"([^"]+)"', s)
        if not m:
            continue
        def text(key):
            v = re.search(key + r'\s*=\s*"((?:[^"\\]|\\.)*)"', s)
            return v.group(1).replace("\\'", "'") if v else ""
        def table(key):
            v = re.search(key + r'\s*=\s*\{([^}]*)\}', s)
            return [x.strip().strip('"') for x in v.group(1).split(",") if x.strip()] if v else []
        out[m.group(1)] = dict(name=text("customObjectName"), xpType=text("xpType"), target=text("targetTemplate"),
                               slots=table("ingredientSlotType"), needs=table("resourceTypes"))
    return out

def grants():
    """draft iff -> the skill boxes that grant it, cheapest first"""
    groups = collections.defaultdict(list)
    for r in datatable("datatables/crafting/schematic_group.iff"):
        v = list(r.values())
        groups[v[0]].append(unshared(v[1]))
    out = collections.defaultdict(list)
    for r in datatable("datatables/skill/skills.iff"):
        if not re.match(PROFESSIONS, r["NAME"]):
            continue
        for g in r["SCHEMATICS_GRANTED"].split(","):
            for d in groups.get(g.strip(), []):
                out[d].append(r["NAME"])
    return out

def build():
    all_drafts, granted = drafts(), grants()
    depot = set(unshared(t) for t in re.findall(r'template = "([^"]+)"', open(DEPOT).read()))
    errors, rows = [], []
    for line, (xp_type, tiers) in PICKS.items():
        for tier, picks in sorted(tiers.items()):
            for key in picks.split():
                iff = "object/draft_schematic/%s.iff" % key
                d = all_drafts.get(iff)
                if d is None:
                    errors.append("%s: no such draft schematic" % key)
                    continue
                if d["xpType"] != xp_type:
                    errors.append("%s: pays %s, the %s line pays %s" % (key, d["xpType"], line, xp_type))
                if iff not in granted:
                    errors.append("%s: no skill box grants it" % key)
                    continue
                for slot, need in zip(d["slots"], d["needs"]):
                    if slot in ("1", "2") and unshared(need) not in depot:
                        errors.append("%s: the depot does not sell %s" % (key, unshared(need)))
                rows.append(dict(id=key.split("/")[-1], line=line, tier=tier, box=granted[iff][0], xpType=xp_type,
                                 name=d["name"].replace("Deed for: ", ""), template=unshared(d["target"]), draft=iff))
    ids = [r["id"] for r in rows]
    errors += ["%s: picked twice" % i for i in sorted(set(i for i in ids if ids.count(i) > 1))]
    if errors:
        sys.exit("guild_gen: %d bad pick(s)\n  %s" % (len(errors), "\n  ".join(errors)))
    return rows

def render(rows):
    q = lambda s: '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
    lines = ["-- fb_guild_catalogue.lua — GENERATED by tools/guild_gen.py (Final Boss 2.18); edit the generator.",
             "-- What the Crafters' Guild can ask for: the item, the skill box that grants its schematic, the XP type it pays.",
             "FbGuildCatalogue = {"]
    for r in rows:
        lines.append("\t{ id = %s, line = %s, tier = %d, box = %s, xpType = %s, name = %s, template = %s, draft = %s }," % (
            q(r["id"]), q(r["line"]), r["tier"], q(r["box"]), q(r["xpType"]), q(r["name"]), q(r["template"]), q(r["draft"])))
    lines.append("}")
    return "\n".join(lines) + "\n"

def main(argv):
    rows = build()
    text = render(rows)
    if "--check" in argv:
        same = os.path.exists(OUT) and open(OUT).read() == text
        print("guild catalogue %s (%d orders)" % ("up to date" if same else "DIFFERS", len(rows)))
        return 0 if same else 1
    open(OUT, "w").write(text)
    count = collections.Counter((r["line"], r["tier"]) for r in rows)
    print("wrote %s: %d orders %s" % (os.path.relpath(OUT), len(rows), dict(count)))
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
