"""Generate src/data/df_careers.rb from Daggerfall's CLASS*.CFG files.

Reads ARENA2/CLASS00.CFG .. CLASS17.CFG from your own Daggerfall install and
writes a Ruby data file (DF::CAREERS): skills, HP per level, advancement
multiplier, attributes, spell points, equipment rules, tolerances and
special abilities. CLASS18.CFG (an unused copy of Knight with an invalid
skill id) is skipped.

  python tools/bake_careers.py "<...>/DAGGER/ARENA2"

CFG layout (74 bytes; decoding follows Daggerfall Unity ClassFile.cs / DFCareer.cs):
  0-3   tolerance flags: resistant, immune, low tolerance, critical weakness
        (bits: paralysis 1, magic 2, poison 4, fire 8, frost 16, shock 32, disease 64)
  4-5   ability + spell point bitfield (uint16)
  6     rapid healing, 7 regeneration, 9 spell absorption, 10 attack modifiers
  11-12 forbidden materials, 13-15 weapon/armor/shield bitfield (a<<16 | c<<8 | b)
  16-18 primary skill ids, 19-21 major, 22-27 minor, 28-43 name,
  52-53 HP per level, 54-57 advancement multiplier (16.16 fixed),
  58-73 eight attributes (STR INT WIL AGI END PER SPD LUC).
"""
import glob
import os
import struct
import sys

OUT = os.path.join("src", "data", "df_careers.rb")

EFFECTS = ["paralysis", "magic", "poison", "fire", "frost", "shock", "disease"]
PROFS = ["short_blade", "long_blade", "hand_to_hand", "axe", "blunt", "missile"]
ARMORS = ["leather", "chain", "plate"]
SHIELDS = ["buckler", "round_shield", "kite_shield", "tower_shield"]
MATERIALS = ["iron", "steel", "silver", "elven", "dwarven", "mithril", "adamantium",
             "ebony", "orcish", "daedric"]
SP_MULT = {0: 3.0, 4: 2.0, 8: 1.75, 12: 1.5, 16: 1.0, 20: 0.5}
ABILITIES = [(1, "acute_hearing"), (2, "athleticism"), (4, "adrenaline_rush"),
             (8, "no_regen_spell_points"), (16, "sun_damage"), (32, "holy_damage")]
LIGHT_FLAGS = [(1, "in_light"), (2, "in_darkness"), (4, "in_water"), (8, "always")]
GROUPS = [(0x01, 0x10, "undead"), (0x02, 0x20, "daedra"), (0x04, 0x40, "humanoid"),
          (0x08, 0x80, "animals")]


def bits(value, names):
    return [n for i, n in enumerate(names) if value & (1 << i)]


def flags(value, table):
    return [n for b, n in table if value & b]


def parse(path):
    return parse_bytes(open(path, "rb").read())


def parse_bytes(d):
    name = d[28:44].split(b"\0")[0].decode("latin1")
    hp = struct.unpack_from("<H", d, 52)[0]
    adv = struct.unpack_from("<I", d, 54)[0]
    adv = round((adv >> 16) + (adv & 0xFFFF) / 65536.0, 2)
    attrs = list(struct.unpack_from("<8H", d, 58))
    ability = struct.unpack_from("<H", d, 4)[0]
    a, b, c = d[13], d[14], d[15]
    was = (a << 16) | (c << 8) | b
    tol = {}
    for i, eff in enumerate(EFFECTS):
        bit = 1 << i
        if d[0] & bit:
            tol[eff] = "resistant"
        elif d[1] & bit:
            tol[eff] = "immune"
        elif d[2] & bit:
            tol[eff] = "low_tolerance"
        elif d[3] & bit:
            tol[eff] = "critical_weakness"
    bonus = [g for bb, _, g in GROUPS if d[10] & bb]
    phobia = [g for bb, pb, g in GROUPS if not d[10] & bb and d[10] & pb]
    return {
        "name": name, "primary": list(d[16:19]), "major": list(d[19:22]),
        "minor": list(d[22:28]), "hp": hp, "adv": adv, "attrs": attrs,
        "sp": SP_MULT.get((ability & 0x1C00) >> 8, 1.0),
        "abilities": flags(ability & 0xFF, ABILITIES),
        "tol": tol,
        "forbidden_weapons": bits(was & 0x3F, PROFS),
        "expert_weapons": bits((was >> 16) & 0x3F, PROFS),
        "forbidden_armor": bits((was >> 6) & 0x07, ARMORS),
        "forbidden_shields": bits((was >> 9) & 0x0F, SHIELDS),
        "forbidden_materials": bits(struct.unpack_from("<H", d, 11)[0], MATERIALS),
        "bonus_vs": bonus, "phobia": phobia,
        "regeneration": flags(d[7], LIGHT_FLAGS), "rapid_healing": flags(d[6], LIGHT_FLAGS),
        "spell_absorption": flags(d[9], [(1, "in_light"), (2, "in_darkness"), (4, "always")]),
        "darkness_magery": flags((ability & 0x300) >> 8, [(1, "unable_in_light"), (2, "reduced_in_light")]),
        "light_magery": flags((ability & 0xC0) >> 6, [(1, "unable_in_darkness"), (2, "reduced_in_darkness")]),
    }


def rb(v):
    if isinstance(v, list):
        return "[" + ", ".join(rb(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{ " + ", ".join(":%s => %s" % (k, rb(x)) for k, x in v.items()) + " }"
    if isinstance(v, str):
        return ":" + v
    return repr(v)


def main():
    arena2 = sys.argv[1]
    files = sorted(glob.glob(os.path.join(arena2, "CLASS[0-9][0-9].CFG")))
    rows = []
    for path in files:
        r = parse(path)
        if max(r["primary"] + r["major"] + r["minor"]) > 34:
            print("skipped %s (%s): invalid skill id" % (os.path.basename(path), r["name"]))
            continue
        rows.append(r)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    keys = ["forbidden_weapons", "expert_weapons", "forbidden_armor", "forbidden_shields",
            "forbidden_materials", "tol", "abilities", "bonus_vs", "phobia",
            "regeneration", "rapid_healing", "spell_absorption", "darkness_magery", "light_magery"]
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("# Generated by tools/bake_careers.py from Daggerfall's CLASS*.CFG. Don't edit by hand.\n")
        f.write("# Skill ids index DF::SkillConfig::NAMES. attrs: STR INT WIL AGI END PER SPD LUC.\n")
        f.write("# :spell_points is the INT multiplier for spell points.\n")
        f.write("module DF\n  CAREERS = {\n")
        for r in rows:
            f.write('    "%s" => {\n' % r["name"])
            f.write("      :primary => %s, :major => %s, :minor => %s,\n"
                    % (rb(r["primary"]), rb(r["major"]), rb(r["minor"])))
            f.write("      :hp_per_level => %d, :advancement => %r, :spell_points => %r,\n"
                    % (r["hp"], r["adv"], r["sp"]))
            f.write("      :attrs => %s,\n" % rb(r["attrs"]))
            f.write("".join("      :%s => %s,\n" % (k, rb(r[k])) for k in keys))
            f.write("    },\n")
        f.write("  }\nend\n")
    print("wrote %s (%d careers): %s" % (OUT, len(rows), ", ".join(r["name"] for r in rows)))


if __name__ == "__main__":
    main()
