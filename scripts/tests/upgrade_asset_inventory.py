"""Static checks for Rojo's independent upgrade prefabs.

Primitive triangle counts are estimates, not an engine-rendered measurement.
Run from the root of the staged project: python scripts/tests/upgrade_asset_inventory.py
"""
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path("assets/CustomAssets/Upgrades")
GROUPS = {
    "Stage": [f"Stage_{n}" for n in range(1, 6)],
    "Studio": [f"Studio_{n}" for n in range(3)],
    "MicSound": [f"MicSound_{n}" for n in range(1, 6)],
    "LightsFX": [f"LightsFX_{n}" for n in range(1, 6)],
    "Promo": [f"Promo_{n}" for n in range(1, 6)],
    "Cars": [f"Car_{n}" for n in range(1, 4)] + ["BarrierGate"],
}
FAIL = {
    "Script", "LocalScript", "ModuleScript", "RemoteEvent", "UnreliableRemoteEvent",
    "RemoteFunction", "BindableEvent", "BindableFunction", "Sound", "AudioPlayer",
    "Humanoid", "Terrain",
}
ATTACH = 0
for group, expected in GROUPS.items():
    for name in expected:
        p = ROOT / group / f"{name}.rbxmx"
        if not p.is_file():
            raise SystemExit(f"Missing prefab: {p}")
        package = ET.parse(p).getroot()
        top = package.findall("Item")
        assert len(top) == 1 and top[0].attrib["class"] == "Model", p
        assert top[0].findtext("Properties/*[@name='Name']") == name, p
        items = list(top[0].iter("Item"))
        kinds = Counter(i.attrib["class"] for i in items)
        assert not kinds.keys() & FAIL, (p, kinds.keys() & FAIL)
        allowed_referents = {"null", "nil", ""} | {i.attrib.get("referent", "") for i in items}
        for item in items:
            for node in item.findall("Properties/Ref"):
                assert (node.text or "") in allowed_referents, (p, node.attrib, node.text)
        boxes = sum(1 for i in items if i.attrib["class"] == "Part"
                    and i.findtext("Properties/*[@name='shape']", "1") == "1")
        wedges = kinds["WedgePart"] + kinds["CornerWedgePart"]
        analytic = kinds["Part"] - boxes
        unknown = kinds["MeshPart"] + kinds["UnionOperation"]
        assert kinds["Part"] + wedges + unknown > 0, p
        ATTACH += kinds["Attachment"]
        print(f"{group}/{name}: {12 * boxes + 8 * wedges} geometric triangles, "
              f"{analytic} round primitive(s), {unknown} mesh/union(s), {kinds['Attachment']} anchors")
print(f"{sum(map(len, GROUPS.values()))} isolated prefabs; {ATTACH} attachment(s) checked")
