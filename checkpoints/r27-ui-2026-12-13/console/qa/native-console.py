"""Clean-start Linux playtest, no --script/scene override. XTEST drives a single isolated Xvfb instance."""
import ctypes as C,os,sys,subprocess as sp,time,re,signal,hashlib
from pathlib import Path
engine,pack,tag=sys.argv[1:]
with open(pack,"rb") as f:print("PACK_SHA="+hashlib.file_digest(f,"sha256").hexdigest(),flush=True)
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
 time.sleep(.35)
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
 global proc,log,origin,win,proc_start,win_w,win_h
 proc_start=time.monotonic()
 log=Path(os.environ['QA_DIR'])/f'native-{tag}-{seq}.log'
 with log.open('w') as f: proc=sp.Popen([engine,'--resolution','1600x900','--main-pack',pack,'--rendering-method','gl_compatibility','--audio-driver','Dummy'],stdout=f,stderr=sp.STDOUT)
 wait_log("RELAY main ready")
 for trial in range(70):
  tree=sp.check_output(['xwininfo','-root','-tree'],text=True)
  match=re.search(r'(0x[0-9a-f]+) "FAULT BELOW[^"]*".*?([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)',tree)
  if match:break
  time.sleep(.08)
 assert match,tree[:650]
 win=int(match[1],16);win_w,win_h=int(match[2]),int(match[3]);origin=(int(match[4]),int(match[5]))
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

import math
def point(u,v):
 p=(-1.1182352, -.1049485, -3.3)
 side=(.57857224,-.03398485,-.81492282)
 up=(-.20278399,.96176575,-.18407959)
 p=[p[i]+side[i]*(u-.5)*1.33657988+up[i]*(.5-v)*1.18039234 for i in range(3)]
 ratio=win_w/win_h
 yaw=max(0,min(.13,(1.70-ratio)*.08))
 px,pz=math.cos(yaw)*p[0]-math.sin(yaw)*p[2],math.sin(yaw)*p[0]+math.cos(yaw)*p[2]
 p[0],p[2]=px,pz
 f=1/(math.tan(math.radians(48/2))*max(1.,1.62/ratio))
 return (round(win_w*(.5+p[0]*f/(-p[2]*2*ratio))),round(win_h*(.5-p[1]*f/(-p[2]*2))))
try:
 open_game(1)
 wait_log("RELAY page=language")
 time.sleep(.8);shot("language-zoom")
 input_key("Return");wait_log("RELAY display language=ru saved=true")
 wait_log("RELAY page=main")
 time.sleep(1.2);shot("home")
 click(round(.89*win_w),round(.60*win_h))
 time.sleep(.6)
 assert log.read_text().count("RELAY page=main")==1
 print("PASS click outside monitor has no action",flush=True)
 click(*point(.52,388/656));wait_log("RELAY page=options")
 time.sleep(.65);shot("settings-zoom")
 input_key("Left");wait_log("RELAY page=options",2)
 cfg=list(xdg.rglob("station-device-v1.cfg"))
 assert len(cfg)==1 and "volume=70" in cfg[0].read_text(),cfg[0].read_text() if cfg else cfg
 print("PASS keyboard inside physical monitor writes volume only",flush=True)
 shot("volume-changed")
 input_key("Escape");wait_log("RELAY page=main",2)
 time.sleep(.8)
 click(*point(.46,317/656));wait_log("RELAY page=slots")
 time.sleep(.8);shot("slots-zoom")
 input_key("Down");input_key("Return");wait_log("RELAY page=profile")
 time.sleep(.65);shot("slot-two")
 assert not list(xdg.rglob("station-active*"))
 input_key("Return");wait_log("RELAY playing=res://Review.tscn")
 assert ("active=2" in next(xdg.rglob("station-active*")).read_text())
 time.sleep(4.6);shot("book")
 input_key("Escape");wait_log("RELAY page=pause")
 time.sleep(.8);shot("paused")
 input_key("Escape");wait_log("RELAY playing=res://Review.tscn",2)
 time.sleep(3.8)
 input_key("Escape");wait_log("RELAY page=pause",2)
 for _ in range(3):input_key("Down")
 input_key("Return");wait_log("RELAY page=leave")
 input_key("Down");input_key("Return");wait_log("RELAY page=main",3)
 time.sleep(.8);shot("main-restored")
 input_key("Escape");wait_log("RELAY page=exit")
 input_key("Down");input_key("Return");finish()
 print("PASS native console texture, projected mouse, modal close-up, keyboard, slot two, tutorial, pause, return",flush=True)
finally:
 if 'proc' in globals() and proc.poll() is None:
  proc.terminate();proc.wait(10)
 x.XCloseDisplay(d)
