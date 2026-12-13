"""Clean-start Linux playtest, no --script/scene override. XTEST drives a single isolated Xvfb instance."""
import ctypes as C,os,sys,subprocess as sp,time,re,signal,hashlib
from pathlib import Path
engine,pack,tag=sys.argv[1:]
assert os.environ['DISPLAY']=='127.0.0.1:'+os.environ['DISPLAY_NUM']
assert os.environ['XAUTHORITY'].startswith('/tmp/FB-20261212/auth-')
assert Path(engine).name=='Godot_v4.3-stable_linux.x86_64'
xdg=Path(os.environ['XDG_DATA_HOME'])
assert not (xdg/'godot/app_userdata').exists()
print("clean XDG_DATA_HOME verified; engine primary scene; no injected scripts",flush=True)
x=C.CDLL('libX11.so.6');xt=C.CDLL('libXtst.so.6')
P=C.c_void_p;I=C.c_int;U=C.c_ulong
x.XOpenDisplay.argtypes=(C.c_char_p,);x.XOpenDisplay.restype=P
x.XSetInputFocus.argtypes=(P,U,I,U);x.XSetInputFocus.restype=I
x.XStringToKeysym.argtypes=(C.c_char_p,);x.XStringToKeysym.restype=U
x.XKeysymToKeycode.argtypes=(P,U);x.XKeysymToKeycode.restype=C.c_ubyte
x.XFlush.argtypes=(P,);x.XFlush.restype=I
x.XCloseDisplay.argtypes=(P,)
xt.XTestFakeKeyEvent.argtypes=(P,C.c_uint,I,U)
xt.XTestFakeMotionEvent.argtypes=(P,I,I,I,U)
xt.XTestFakeButtonEvent.argtypes=(P,C.c_uint,I,U)
d=x.XOpenDisplay(None);assert d
def input_key(name):
 code=x.XKeysymToKeycode(d,x.XStringToKeysym(name.encode()))
 assert code
 for down in [1,0]:
  assert xt.XTestFakeKeyEvent(d,code,down,0)
  x.XFlush(d);time.sleep(.08)
def click(a,b):
 assert xt.XTestFakeMotionEvent(d,0,origin[0]+a,origin[1]+b,0)
 x.XFlush(d);time.sleep(.14)
 for down in [1,0]:
  assert xt.XTestFakeButtonEvent(d,1,down,0)
  x.XFlush(d);time.sleep(.08)
def wait_log(pattern,n=1,limit=100):
 start=time.monotonic()
 while time.monotonic()-start<limit:
  txt=log.read_text(errors='replace')
  if txt.count(pattern)>=n:
   print("OBSERVED",pattern,"x",n,"since observed action ms",round((time.monotonic()-start)*1000),"since process start ms",round((time.monotonic()-proc_start)*1000),flush=True)
   time.sleep(.18);print("ok",pattern,n,flush=True);return
  assert proc.poll() is None, (pattern,proc.returncode)
  time.sleep(.05)
 raise RuntimeError((pattern,txt[-550:]))
def shot(slug):
 out=Path(os.environ['QA_PHOTOS'])/f'window-{slug}-{tag}.png'
 sp.run(['import','-display',os.environ['DISPLAY'],'-window',hex(win),str(out)],timeout=10,check=True)
 print(slug, out.stat().st_size,flush=True)
def open_game(seq):
 global proc,log,origin,win,proc_start
 proc_start=time.monotonic()
 log=Path(os.environ['QA_DIR'])/f'native-{tag}-{seq}.log'
 with log.open('w') as f: proc=sp.Popen([engine,'--main-pack',pack,'--rendering-method','gl_compatibility','--audio-driver','Dummy'],stdout=f,stderr=sp.STDOUT)
 wait_log("RELAY main ready")
 for trial in range(70):
  tree=sp.check_output(['xwininfo','-root','-tree'],text=True)
  match=re.search(r'(0x[0-9a-f]+) "FAULT BELOW[^"]*".*?1120x700\+([0-9]+)\+([0-9]+)',tree)
  if match:break
  time.sleep(.08)
 assert match,tree[:650]
 win=int(match[1],16);origin=(int(match[2]),int(match[3]))
 x.XSetInputFocus(d,win,1,0);x.XFlush(d)
 time.sleep(.5)
 print('window',hex(win),origin,flush=True)
def finish():
 assert proc.wait(timeout=18)==0
 txt=log.read_text(errors='replace')
 assert not any(m in txt for m in ['SCRIPT ERROR:','ERROR:','FATAL:'])
 print("clean exit, no script or engine errors",flush=True)
def result(seq,path):
 txt=log.read_text(errors='replace')
 steps=re.findall(r'RELAY loading (\d)/4 at_ms=(\d+)',txt)
 print('REAL LOAD',path,steps,flush=True)
 print("THREADED",re.findall(r"RELAY background scene samples=(\d+)",txt),flush=True)
 assert "RELAY background scene samples=" in txt
 assert [int(e[0]) for e in steps]==list(range(5))
 assert sorted(int(e[1]) for e in steps)==[int(e[1]) for e in steps]
def menu_quit():
 click(215,415);wait_log("RELAY page=exit")
 click(219,358);finish()
try:
 open_game(1)
 shot('language')
 wait_log("RELAY page=language")
 assert not list(xdg.rglob('*.cfg*'))
 input_key('Escape');wait_log('RELAY page=exit')
 input_key('Escape');wait_log('RELAY page=language',2)
 assert not list(xdg.rglob('*.cfg*'))
 click(211,358);wait_log('RELAY display language=en saved=true')
 wait_log('RELAY page=main');shot('english')
 locale=list(xdg.rglob("station-display-v1.cfg"))
 assert len(locale)==1 and 'menu="en"' in locale[0].read_text()
 app=locale[0].parent
 def names():return sorted(p.name for p in app.glob("*.cfg*"))
 click(215,358);wait_log('RELAY page=options');shot('en-options')
 input_key('Left');wait_log('RELAY page=options',2)
 cfg=list(xdg.rglob("station-device-v1.cfg"))
 assert len(cfg)==1 and "volume=70" in cfg[0].read_text()
 input_key('Escape');wait_log('RELAY page=main',2)
 click(216,300);wait_log("RELAY page=slots");shot('en-slots')
 click(215,359);wait_log("RELAY page=profile");shot('en-confirm')
 input_key("Escape");wait_log("RELAY page=slots",2)
 input_key("Escape");wait_log("RELAY page=main",3)
 assert names()==['station-device-v1.cfg','station-display-v1.cfg'],names()
 print("PASS language/slot cancellation, no active, progress or expenditure files",flush=True)
 click(987,639);wait_log('RELAY page=language',3);shot('reopen')
 input_key('Escape');wait_log('RELAY page=main',4)
 assert 'menu="en"' in locale[0].read_text() and len(names())==2
 click(215,414);wait_log('RELAY page=exit',2)
 click(215,358);finish()
 open_game(2)
 assert "RELAY page=language" not in log.read_text()
 wait_log("language=en first=false")
 click(216,358);wait_log('RELAY page=options')
 shot('saved-settings')
 input_key('Right');wait_log('RELAY page=options',2)
 assert 'volume=80' in cfg[0].read_text()
 input_key('Escape');wait_log('RELAY page=main',2)
 click(980,639);wait_log('RELAY page=language')
 click(212,303);wait_log('RELAY display language=ru saved=true')
 wait_log('RELAY page=main',3)
 assert 'menu="ru"' in locale[0].read_text()
 click(924,280)
 input_key('Up');time.sleep(.3);shot('russian')
 click(216,300);wait_log('RELAY page=slots')
 click(217,358);wait_log('RELAY page=profile');shot('default-new')
 input_key("Return");wait_log("RELAY loading 2/4");time.sleep(.8);shot('loading')
 wait_log('RELAY playing=res://Review.tscn');result(2,'intro')
 idx=app/'station-active-v1.cfg'
 assert 'active=2' in idx.read_text()
 stamp=hashlib.sha256(idx.read_bytes()).hexdigest()
 time.sleep(3.7);shot("first-hud")
 time.sleep(4.2);input_key('Escape');wait_log('RELAY page=pause')
 time.sleep(1.7);shot('paused')
 input_key('Escape');wait_log('RELAY playing=res://Review.tscn',2)
 time.sleep(7.2);input_key('Escape');wait_log('RELAY page=pause',2)
 time.sleep(.4);click(215,473);wait_log('RELAY page=leave')
 click(218,359);wait_log('RELAY page=main',4)
 menu_quit()
 if os.getenv("QA_HUB")=="1":
  open_game(3)
  assert "RELAY page=language" not in log.read_text()
  wait_log("language=ru first=false")
  shot("restored-slot")
  assert hashlib.sha256(idx.read_bytes()).hexdigest()==stamp
  input_key("Return");wait_log('RELAY page=slots')
  input_key("Return");wait_log('RELAY page=profile')
  input_key("Tab");input_key("Return");wait_log("RELAY playing=res://h03_hub.tscn");result(3,'hub')
  time.sleep(3.8);shot("hub")
  wait_log("REWARDS H03 live")
  input_key("m");wait_log("RELAY map active: shell=H03 boundary=27 marker_count=9 zone=Центральный зал")
  time.sleep(.55);shot("map")
  input_key("Escape");wait_log("RELAY playing=res://h03_hub.tscn",2)
  time.sleep(3.4);input_key("Escape");wait_log("RELAY page=pause")
  time.sleep(.55);click(218,358);wait_log("RELAY map active:",2)
  click(959,62);wait_log("RELAY page=pause",2)
  click(215,529);wait_log("RELAY page=leave")
  click(218,359);wait_log("RELAY page=main",2)
  menu_quit()
  assert names()==['station-active-v1.cfg','station-device-v1.cfg','station-device-v1.cfg.prev','station-display-v1.cfg','station-display-v1.cfg.prev'],names()
  print("PASS slot 2 and menu locale survived restart; cancellation wrote no record",flush=True)
  print("PASS Linux window: Return -> Slots -> Return -> Tab + Return -> hub, M -> map, Esc -> hub, Esc -> pause, mouse to map -> pause -> main -> exit")
 print("PASS clean boot + OS keyboard/mouse + one-time language + persistence + real tutorial pause/resume + confirmed return + exit")
finally:
 if 'proc' in globals() and proc.poll() is None:
  proc.terminate();proc.wait(10)
 x.XCloseDisplay(d)
