"""Fresh separately scoped X11 test. No profile fixtures or intervention between actual extractions."""
from pathlib import Path
import os,sys,hashlib,time,subprocess,json,re
from configparser import ConfigParser
qa=Path(__file__).resolve().parent
engine,pack,dest=map(lambda a:Path(a).resolve(),sys.argv[1:4])
if not __debug__ or not os.getenv("DISPLAY") or len(sys.argv)!=5:raise SystemExit("python3 -B watch.py GODOT PACK NEW_DIRECTORY FROZEN_SHA256")
def digest(f):
    with open(f,"rb") as fh:return hashlib.file_digest(fh,"sha256").hexdigest()
assert digest(pack)==sys.argv[4]
new=os.environ["VISIT_NEW"]=="1"
assert "4.3.stable.official.77dcf97d8" in subprocess.check_output([engine,"--version"],text=True)
resume=os.getenv("UI_RESUME_STAGE")=="1"
if not resume:dest.mkdir(exist_ok=False)
tmp=dest/"profile"
if not resume:tmp.mkdir()
assert tmp.is_dir()
app=tmp/"data/godot/app_userdata/FAULT BELOW - TR02 Complete Lesson"
base={k:v for k,v in os.environ.items() if not k.startswith(("QA_","ROUTE_","PROFILE_","QUEST_"))}
base.update(HOME=str(tmp),XDG_DATA_HOME=str(tmp/"data"),XDG_CONFIG_HOME=str(tmp/"config"))
check=subprocess.run([engine,"--headless","--main-pack",pack,"--script",qa/"visit-console-final.gd","--check-only"],env=base,cwd=tmp,capture_output=True,text=True,timeout=34)
if check.returncode or "ERROR:" in check.stderr+check.stdout:
    print((check.stderr+check.stdout)[:1020]);raise AssertionError("parse")
if not resume:assert not list(app.glob("*.cfg*"))
args=dict(QA_DIR=dest,QA_TAG='fresh',QA_STAGE='clean',QA_TIER=0,QA_TRACKS=0,QA_SHOTS=0,QA_ALIGNMENT=1,QA_TORCH=1,QA_EXTRA=0,PROFILE_PICS=0,ROUTE_START=0,ROUTE_STOCK=0,ROUTE_LOGS=0,ROUTE_DUE=0,ROUTE_BONUS=0,ROUTE_VISITS=1,ROUTE_COLLECT='0,1,2,6',ROUTE_SPEND='1,3,5,8',ROUTE_CUT='2',ROUTE_ROUTE='1',ROUTE_BANK='6',ROUTE_PICK='7',ROUTE_DECODE='7',ROUTE_LIGHT='8')
base.update({k:str(v) for k,v in args.items()})
def fire(label,cold):
    mode="d14" if label=="d14" else "full"
    env=dict(base,COLD=str(int(cold)),QA_STAGE_SPLIT=mode,QA_STAGE="d14-restart" if label=="clean" else "clean",QA_SHOTS="1" if label=="d14" else "0",QA_EXTRA="1" if label=="d14" else "0")
    cmd=[engine,"--main-pack",pack,"--rendering-method","gl_compatibility","--audio-driver","Dummy","--fixed-fps","60","--script",qa/"visit-console-final.gd"]
    log=dest/(label+".log")
    phase="" 
    print("START",label,"sha",sys.argv[4],flush=True)
    with log.open("xb") as fh:
        child=subprocess.Popen(cmd,cwd=tmp,env=env,stdout=fh,stderr=subprocess.STDOUT)
        begin=time.monotonic()
        size=0
        latest=begin
        peak=0
        while child.poll() is None:
            try:child.wait(timeout=.2)
            except subprocess.TimeoutExpired:pass
            try:
                s=Path(f"/proc/{child.pid}/status").read_text()
                with (dest/(label+".rss")).open('a') as monitor:
                    monitor.write("%.2f %s %s %s\n"%(time.monotonic()-begin,re.search(r"VmRSS:\s+(\d+)",s)[1],re.search(r"VmHWM:\s+(\d+)",s)[1],re.search(r"MemAvailable:\s+(\d+)",Path('/proc/meminfo').read_text())[1]))
                peak=max(peak,int(re.search(r"VmHWM:\s+(\d+)",s)[1]))
            except Exception:pass
            if log.stat().st_size!=size:
                size=log.stat().st_size
                latest=time.monotonic()
                lines=log.read_text(errors="replace").splitlines()
                last=next((l for l in reversed(lines) if l.startswith(("AUDIT ","QA-SEGMENT ","FULL-CAMPAIGN ","FAILED-AUDIT ","SCRIPT ERROR","END_TO_END "))),"")
                if last and last!=phase:
                    print("RSS-PEAK",peak,last[:215],flush=True);phase=last
                if any("SCRIPT ERROR:" in l for l in lines):
                    child.terminate()
                    child.wait(timeout=12)
                    break
            if time.monotonic()-begin>1150 or time.monotonic()-latest>160:
                child.terminate()
                child.wait(timeout=12)
                raise SystemExit("timeout")
    text=log.read_text(errors="replace")
    print("PROCESS",label,child.returncode,peak,round(time.monotonic()-begin,1),flush=True)
    if label=="d14":
        assert child.returncode==0 and "D14-CHECKPOINT true" in text and not any(k in text for k in ("ERROR:","FAIL ","FAILED-AUDIT","FATAL:")),text[-3800:]
        stamp=app/"station-relay.cfg"
        evidence={f.name:digest(f) for f in app.glob("*.cfg")}
        assert len(evidence)>=2 and "d14_complete=true" in stamp.read_text() and "training_complete=false" in stamp.read_text(),evidence
        assert not (app/"service-shifts-v1.cfg").exists()
        return {"peak_kb":peak,"result":next(l for l in text.splitlines() if l.startswith("D14-CHECKPOINT ")),"files":evidence}
    if child.returncode or any(k in text for k in ("ERROR:","FAIL ","FAILED-AUDIT","FATAL:","ObjectDB instances leaked")) or "FULL-CAMPAIGN true" not in text:
        for line in text.splitlines():
            if line.startswith(("ERROR:","SCRIPT ERROR","FAIL ","FAILED-AUDIT ","QA-SEGMENT ","FULL-CAMPAIGN ","WARNING:")):print(line[:245])
        raise AssertionError("campaign")
    db=app/"service-shifts-v1.cfg"
    c=ConfigParser()
    assert c.read(db)
    assert (c.getint("shifts","exits"),c.getint("shifts","recovered"),c.getint("shifts","codes"),c.getint("dispatch","buffer"),c.getint("last_signal","stage"))==((10,4,4,3,4) if new else (7,4,1,3,2))
    return {"peak_kb":peak,"result":next(l for l in text.splitlines() if l.startswith("FULL-CAMPAIGN ")),"ledger":digest(db),"prev":digest(db.with_name(db.name+".prev"))}
if resume:
    assert "D14-CHECKPOINT true" in (dest/"d14.log").read_text()
    assert digest(app/"station-relay.cfg")=="3512bbb735b496126913009626913f09713ff418ffa31d3a50f9a90accf9fc32"
    assert digest(app/"station-display-v1.cfg")=="88b3ffebbe462ad8b27341c1bbf972aebb79b647c1016508168dacc6452e6490"
    assert not (app/"service-shifts-v1.cfg").exists()
    first={"result":next(l for l in (dest/"d14.log").read_text().splitlines() if l.startswith("D14-CHECKPOINT ")),"exact_save":digest(app/"station-relay.cfg")}
else:first=fire("d14",False)
print("PROVED",first,flush=True)
fresh=fire("clean",False)
cold=fire("cold",True) if new else None
if new:assert (fresh["ledger"],fresh["prev"])==(cold["ledger"],cold["prev"])
assert digest(pack)==sys.argv[4]
data=dict(sha256=digest(pack),first=first,fresh=fresh,cold=cold,images={p.name:digest(p) for p in dest.glob("*.png")})
(dest/"report.json").write_text(json.dumps(data,ensure_ascii=False,indent=2))
print("PROVED",fresh["result"],cold["result"] if new else "baseline","images",len(data["images"]))
