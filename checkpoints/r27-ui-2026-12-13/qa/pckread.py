import struct,sys,hashlib
from pathlib import Path
def entries(file):
 f=open(file,'rb')
 h=struct.unpack('<4sIIIIIQ64xI',f.read(100)); assert h[:6]==(b'GDPC',2,4,3,0,0)
 for i in range(h[-1]):
  n,=struct.unpack('<I',f.read(4));name=f.read(n).strip(b'\0').decode();assert name.startswith("res://")
  offset,size,md5,flags=struct.unpack('<QQ16sI',f.read(36));assert not flags
  here=f.tell();f.seek(h[-2]+offset);data=f.read(size)
  assert len(data)==size
  assert hashlib.md5(data).digest()==md5, name
  yield name[6:],data
  f.seek(here)
