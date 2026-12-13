#!/bin/bash
# Run with Godot 4.3 on an isolated X11 display; this checker never loads a
# real game root or any player's Local/AppData directory.
set -euo pipefail
[[ $# == 3 && -n "${DISPLAY:-}" ]]
engine="$(realpath "$1")"
pack="$(realpath "$2")"
out="$(realpath -m "$3")"
[[ ! -e "$out" ]]
mkdir -p "$out/scene/relay/c2-art"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 -B - "$pack" "$out/scene" "$here/../qa" <<'PY'
import sys, hashlib
from pathlib import Path
pack,probe=map(Path,sys.argv[1:3])
sys.path.insert(0,sys.argv[3])
from pckread import entries
for name, data in entries(pack):
    if name=='relay/c2-art/cabinet.glb':
        (probe/name).write_bytes(data)
        print('EXACT PCK GLB', hashlib.sha256(data).hexdigest())
        break
else:
    raise RuntimeError('No matching cabinet in the specified PCK')
PY
cat > "$out/scene/project.godot" <<'GODOT'
config_version=5
[application]
config/name="C2 Production mesh inspection"
[display]
window/size/viewport_width=1152
window/size/viewport_height=800
[rendering]
renderer/rendering_method="gl_compatibility"
GODOT
cp "$here/inspect_cabinet.gd" "$out/scene"
export XDG_DATA_HOME="$out/scene" XDG_CONFIG_HOME="$out/scene" LP_NUM_THREADS=3 MALLOC_ARENA_MAX=2
timeout 30s "$engine" --path "$out/scene" --resolution 1152x800 --audio-driver Dummy --script "$out/scene/inspect_cabinet.gd" -- "$out" 
sha256sum "$out"/*.png
test "$(sha256sum "$out"/*.png |cut -f1 -d' ' |sort -u |wc -l)" -eq 3
