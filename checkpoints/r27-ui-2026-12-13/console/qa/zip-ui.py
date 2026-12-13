"""Write one frozen Windows x64 playtest only after exact-candidate approval gates.
Run with Python 3.11+, verify ordinary Linux/X11 and real persisted campaign separately.
This tool never executes Windows code, publishes, replaces an existing archive, or edits saves.
"""
from pathlib import Path
import hashlib,struct,json,shutil,sys,zipfile
BASE_ZIP="138791b6c33853cb17ae81dbbecdc660f195720a6d76c303bc1c2b32a482ba16"
BASE_PACK="9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94"
EXE="66b26ad96df7458ea917b632a73ac7c88bb058db24dbd11a457fd50435ab7b13"
ITEMS=["FAULT-BELOW.exe","FAULT-BELOW.pck","КАК-ИГРАТЬ.txt","LICENSES/GODOT.txt","LICENSES/OpenSans-NOTICE.txt","LICENSES/Apache-2.0.txt"]
def digest(p:Path)->str:
    with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
def player(blob:bytes)->None:
    assert hashlib.sha256(blob).hexdigest()==EXE and blob[:2]==b"MZ"
    address=struct.unpack_from("<I",blob,60)[0]
    assert 64<=address and blob[address:address+4]==b"PE\0\0"
    assert struct.unpack_from("<H",blob,address+4)[0]==0x8664
    assert struct.unpack_from("<H",blob,address+24)[0]==0x20b
    assert struct.unpack_from("<H",blob,address+92)[0]==2
    assert b'4.3.stable.official' in blob and b'77dcf97d82cbfe4e4615475fa52ca03da645dbd8' in blob and blob[-4:]!=b"GDPC"
assert __debug__ and len(sys.argv)==9, "zip-ui.py original-R25.zip candidate.pck campaign-report.json native-smoke.log four-formats.log legacy-native.log howto.txt output.zip"
base,pack,report,smoke,formats,legacy,readme,out=map(lambda x:Path(x).resolve(),sys.argv[1:])
assert base!=out and pack!=out and not out.exists() and out.suffix==".zip"
assert digest(base)==BASE_ZIP
actual=digest(pack)
qa=json.loads(report.read_text())
assert qa["sha256"]==actual and qa["first"]["result"].startswith("D14-CHECKPOINT true")
assert qa["fresh"]["result"].startswith("FULL-CAMPAIGN true") and qa["cold"]["result"].startswith("FULL-CAMPAIGN true")
assert qa["cold"]["ledger"]==qa["fresh"]["ledger"] and qa["cold"]["prev"]==qa["fresh"]["prev"]
native=smoke.read_text()
assert f"PACK_SHA={actual}" in native and "PASS native console texture" in native and "clean exit, no script or engine errors" in native
assert "RETURN_WIDE_PIXELS" in native,"return must be verified by a rendered frame"
format_text=formats.read_text()
assert f"PACK_SHA={actual}" in format_text and "PASS all four native C2 window formats" in format_text
for dims in ("800x600","960x540","1120x700","1600x900"):
    assert "PASS "+dims+" settings write" in format_text
assert format_text.count("focus detached to mapped sibling; input and saves untouched")==4
other=legacy.read_text()
assert f"PACK_SHA={actual}" in other and "PASS exact R25 save reads through native Continue" in other and "clean exit, no script or engine errors" in other
guide=readme.read_text()
assert "R27" in guide and "Windows x64" in guide and "Нативный запуск" in guide
guide=(guide.strip().replace("\n","\r\n")+"\r\n").encode("utf-8-sig")
ledger={}
tmp=out.with_suffix(".building")
assert not tmp.exists()
with zipfile.ZipFile(base) as z:
    assert z.namelist()==ITEMS and z.testzip() is None
    player(z.read(ITEMS[0]))
    with z.open(ITEMS[1]) as f:assert hashlib.file_digest(f,"sha256").hexdigest()==BASE_PACK
    with zipfile.ZipFile(tmp,"x") as target:
        for name in ITEMS:
            info=zipfile.ZipInfo(name,(2026,12,13,13,0,0))
            info.compress_type=zipfile.ZIP_DEFLATED
            info.external_attr=0o644 << 16
            with target.open(info,"w") as dest:
                if name==ITEMS[1]:
                    with pack.open("rb") as f:shutil.copyfileobj(f,dest,4<<20)
                    ledger[name]=actual
                elif name==ITEMS[2]:
                    dest.write(guide)
                    ledger[name]=hashlib.sha256(guide).hexdigest()
                else:
                    data=z.read(name)
                    dest.write(data)
                    ledger[name]=hashlib.sha256(data).hexdigest()
with zipfile.ZipFile(tmp) as z:
    assert z.namelist()==ITEMS and z.testzip() is None
    player(z.read(ITEMS[0]))
    for name,expected in ledger.items():
        with z.open(name) as f:assert hashlib.file_digest(f,"sha256").hexdigest()==expected
assert digest(base)==BASE_ZIP and digest(pack)==actual
tmp.rename(out)
print(json.dumps({"name":out.name,"bytes":out.stat().st_size,"sha256":digest(out),"crc":"6/6","pe":"MZ PE32+ AMD64 GUI Godot 4.3","native_windows":False,"files":ledger},ensure_ascii=False))

