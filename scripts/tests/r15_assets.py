from pathlib import Path
from xml.etree import ElementTree as E

expected = {"Artists": 5, "Fans": 4}
for kind, count in expected.items():
    files = list(Path("assets/CustomAssets", kind).glob("*.rbxmx"))
    assert len(files) == count
    for file in files:
        items = list(E.parse(file).iter("Item"))
        classes = [item.attrib["class"] for item in items]
        joints = [item for item in items if item.attrib["class"] in {"Motor6D", "AnimationConstraint"}]
        assert classes.count("Humanoid") == 1 and len(joints) == 15, file
        for item in joints:
            endpoints = ("Part0", "Part1") if item.attrib["class"] == "Motor6D" else ("Attachment0", "Attachment1")
            assert all(item.findtext(f"Properties/Ref[@name='{name}']") not in (None, "null") for name in endpoints), file
        assert not any("Script" in name or name == "Sound" for name in classes), file
    print(f"{kind}: {count} R15 models, 15 linked joints each, no scripts/sounds")
