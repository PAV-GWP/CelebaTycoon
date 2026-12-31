"""Build a local Studio copy with the exact map, preserving untouched XML bytes."""
from pathlib import Path
import base64, re, sys, subprocess, tempfile
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

# Use the Studio-saved map, including the local wardrobe and Studio audio helper.
original = Path("CourtyardCareer.rbxlx")
data = original.read_bytes()
assert b'>NpcWardrobe<' in data, "Missing Music City NPC assets"
late = "--late" in sys.argv
out = Path("../CourtyardLate.rbxlx" if late else "../CourtyardClean.rbxlx")
def index(blob):
    items = {}
    def visit(root, path):
        for item in root.findall("Item"):
            key = path + "/" + item.findtext("./Properties/*[@name='Name']", "")
            src = item.find("./Properties/*[@name='Source']")
            if src is not None:
                assert key not in items
                items[key] = (item.get("class"), src.text or "")
            visit(item, key)
    visit(ET.fromstring(blob), "")
    return items

with tempfile.TemporaryDirectory() as d:
    code = Path(d)/"code.rbxlx"
    subprocess.run(["rojo","build","default.project.json","-o",str(code)],check=True)
    target = index(code.read_bytes())
if "--qa" in sys.argv:
    assert not late
    out = Path("../CourtyardQA.rbxlx")
    key = "/StarterPlayer/StarterPlayerScripts/Client/Controllers/TabletUI"
    cls, script = target[key]
    probe = """
 if game:GetService("RunService"):IsStudio() and game.GameId==0 then
 task.spawn(function()
  repeat task.wait(1) until currentState and currentState.Music.Count>0
  task.wait(14)
  setOpen(true)
  for _,tab in {"Home","Artists","Venue","Music","Codex","Career","Style","Settings","Music"} do
   selectTab(tab,true)
   task.wait(1)
   print("CourtQA page",tab,contentArea.Visible,contentArea.AbsoluteSize)
  end
  openMusicArtist("twelve_twelve")
  task.wait(1)
  print("CourtQA tablet PASS",contentArea:FindFirstChild("ArtistPins",true)~=nil,GuiService.TouchControlsEnabled)
 end)
 end
"""
    marker = "SetOpen = setOpen,"
    insert = script.rindex("return {",0,script.index(marker))
    target[key] = cls,script[:insert]+probe+script[insert:]
    root = "/ServerScriptService/Server"
    key = root+"/Services/DataService"
    cls, script = target[key]
    target[key] = cls, script.replace("return DataService\n", "DataService.TestCopy=sanitizeProfile\nreturn DataService\n")
    cls, script = target[root]
    qa = Path("scripts/tests/courtyard_studio.luau").read_text(encoding="utf8")
    target[root] = cls, script+"\nif RunService:IsStudio() and game.GameId==0 then\nlocal test=(function()\n"+qa+"\nend)()\ntest(script)\nend\n"
before = index(data)
assert len(before)==106 and before.keys()==target.keys()
sources = {}
for k,(cls,src) in before.items():
    assert target[k][0]==cls
    assert sources.setdefault(src,target[k][1])==target[k][1]
def patch(m):
    old = ET.fromstring(m[0]).text or ""
    if old==sources[old]: return m[0]
    return m[1]+escape(sources[old]).encode()+m[2]
data,n = re.subn(rb'(<ProtectedString name="Source">).*?(</ProtectedString>)',patch,data,flags=re.S)
assert n==len(before)
flag=b'StudioAutoTestResources\x03\x01'
def toggle(m):
    raw=base64.b64decode(m[2])
    old = flag[:-1]+bytes([int(not late)])
    if old not in raw:return m[0]
    return m[1]+base64.b64encode(raw.replace(old,flag[:-1]+bytes([int(late)])))+m[3]
data=re.sub(rb'(<BinaryString name="AttributesSerialize">)([^<]*)(</BinaryString>)',toggle,data)
assert index(data)==target
server=next(i for i in ET.fromstring(data).iter("Item") if i.get("class")=="Script" and i.findtext("./Properties/*[@name='Name']")=="Server")
assert flag[:-1]+bytes([int(late)]) in base64.b64decode(server.findtext("./Properties/*[@name='AttributesSerialize']"))
out.write_bytes(data)
print(out,n,"scripts, StudioAutoTestResources",late)
