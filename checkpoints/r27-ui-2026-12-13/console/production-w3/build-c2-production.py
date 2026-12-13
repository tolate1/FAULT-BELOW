from pathlib import Path
import hashlib,sys,subprocess,tempfile
from pckread import entries

BASE="9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94"
CHANGES={
    "relay/station_relay.gd","relay/relay_row.gd","relay/display_locale.gd",
    "relay/courier.gd","relay/hub_plan.gd","relay/operator.gd","relay/passage.gd",
    "relay/rewards.gd","relay/signal_run.gd","relay/sortie.gd","relay/traffic.gd",
    "relay/service_bay.gd","relay/service_release.gd","relay/shift.gd",
}
ADDS={"relay/dispatch_hud.gd","relay/console_face.gd","relay/title_console_stage.gd"}
def sha(p:Path)->str:
    with p.open("rb") as handle:return hashlib.file_digest(handle,"sha256").hexdigest()
def index(p:Path)->dict[str,str]:
    result={}
    for k,b in entries(p):
        assert k not in result and not k.startswith('/') and '..' not in k.split('/')
        result[k]=hashlib.sha256(b).hexdigest()
    return result
assert __debug__ and len(sys.argv)==5
engine,base,mods,output=map(lambda arg:Path(arg).resolve(),sys.argv[1:])
assert not output.exists() and output.suffix==".pck"
assert "4.3.stable.official.77dcf97d8" in subprocess.check_output([engine,"--version"],text=True)
assert sha(base)==BASE
listed={p.relative_to(mods).as_posix() for p in mods.rglob("*") if p.is_file()}
assets={k for k in listed if k.startswith("relay/c2-art/")}
allowed={"relay/c2-art/cabinet.glb","relay/c2-art/rack.glb","relay/c2-art/peg-tools.glb"}
assert "relay/c2-art/cabinet.glb" in assets and assets <= allowed, assets
assert "relay/c2-art/peg-tools.glb" not in assets or "relay/c2-art/rack.glb" in assets
ADDS |= assets
assert listed==CHANGES|ADDS, listed
for key in assets:
    f=mods/key
    with f.open("rb") as h:
        assert h.read(4)==b"glTF"
        assert 12<f.stat().st_size<16*1024*1024
original=index(base)
assert len(original)==2083
assert CHANGES<=original.keys() and ADDS.isdisjoint(original)
delta={k:sha(mods/k) for k in sorted(listed)}
assert all(delta[k]!=original[k] for k in CHANGES)
with tempfile.TemporaryDirectory(prefix="ui27-",dir=output.parent) as w:
    manifest=Path(w)/"list.txt"
    manifest.write_text("".join(("+" if k in delta else "-")+k+"\n" for k in sorted(original.keys()|delta.keys())),encoding="utf-8")
    runner=Path(__file__).parent/"production.gd"
    subprocess.run([engine,"--headless","--main-pack",base,"--script",runner,"--",manifest,mods,output],check=True,cwd=w)
actual=index(output)
assert len(actual)==2086+len(assets) and actual==original|delta
assert sha(base)==BASE
print("R25 MATCH",BASE,"UNCHANGED",len(original)-len(CHANGES),"CHANGED",len(CHANGES),"ADDED",len(ADDS))
print("CANDIDATE SHA",sha(output),"SIZE",output.stat().st_size)

