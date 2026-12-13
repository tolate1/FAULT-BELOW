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

from PIL import Image,ImageChops
photos=Path(os.environ["QA_PHOTOS"])
size="1120x700"
def current(name):
    return photos/("window-"+name+"-"+tag+".png")
def exact(a,b):
    return ImageChops.difference(Image.open(current(a)).convert("RGB"),Image.open(current(b)).convert("RGB")).getbbox() is None
try:
    open_game(1)
    click(213,302);wait_log("RELAY display language=ru saved=true")
    wait_log("RELAY page=main")
    time.sleep(1.0);shot("hero")
    time.sleep(1.4);shot("hero-move")
    assert not exact("hero","hero-move"),"live camera should change frame"
    input_key("Right");time.sleep(.25);shot("hero-saves-focus")
    input_key("Return");wait_log("RELAY page=slots");shot("saves")
    assert not list(xdg.rglob("station-active*"))
    input_key("Down");input_key("Return");wait_log("RELAY page=profile");shot("new-slot")
    input_key("Escape");wait_log("RELAY page=slots",2)
    input_key("Escape");wait_log("RELAY page=main",2)
    click(528,601);wait_log("RELAY page=options")
    for _ in range(3):input_key("Down")
    input_key("Left");wait_log("RELAY page=options",2)
    cfg=list(xdg.rglob("station-device-v1.cfg"))
    assert len(cfg)==1 and "arrival_motion=0" in cfg[0].read_text(),cfg[0].read_text() if cfg else cfg
    shot("accessibility")
    input_key("Escape");wait_log("RELAY page=main",3);time.sleep(.8);shot("static-before")
    time.sleep(1.12);shot("static-after")
    assert exact("static-before","static-after"),"reduced-motion frame changed"
    click(143,601);wait_log("RELAY page=slots",3)
    input_key("Return");wait_log("RELAY page=profile",2)
    input_key("Return");wait_log("RELAY playing=res://Review.tscn")
    time.sleep(4.0);shot("tutorial")
    input_key("Escape");wait_log("RELAY page=pause")
    input_key("Escape");wait_log("RELAY playing=res://Review.tscn",2)
    time.sleep(2.0)
    input_key("Escape");wait_log("RELAY page=pause",2)
    click(215,472);wait_log("RELAY page=leave")
    click(216,358);wait_log("RELAY page=main",4);time.sleep(.7);shot("returned")
    input_key("Escape");wait_log("RELAY page=exit")
    click(212,358);finish()
    print("PASS native title motion, no motion, horizontal focus, mouse selection, fresh training, pause, return",flush=True)
finally:
    if 'proc' in globals() and proc.poll() is None:
        proc.terminate();proc.wait(10)
    x.XCloseDisplay(d)
