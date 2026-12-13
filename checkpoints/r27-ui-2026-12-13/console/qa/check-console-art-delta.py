"""Enumerate exact PCK-resource changes between a verified candidate and title-only art.
Works on ordered named resources; never mounts a pack, hits an external service or edits it.
"""
from pckread import entries
from pathlib import Path
from hashlib import sha256, file_digest
import sys
assert len(sys.argv)==4
previous,new,source=map(lambda a:Path(a).resolve(),sys.argv[1:])
def index(p):
    output={}
    for path,body in entries(p):
        assert path not in output
        output[path]=sha256(body).hexdigest()
    return output
a,b=index(previous),index(new)
assert a.keys()==b.keys() and len(b)==2086
changes=sorted(key for key in a if a[key]!=b[key])
assert changes==["relay/title_console_stage.gd"],changes
assert b[changes[0]]==sha256(source.read_bytes()).hexdigest()
def seal(p):
    with p.open("rb") as fp:return file_digest(fp,"sha256").hexdigest()
print("A",seal(previous))
print("B",seal(new))
print("IDENTICAL",len(b)-len(changes),"CHANGED",changes)
