# C2 production · 02, workshop depth and practical light

The actual title workshop is rebuilt around the verified C2 console. D-14 remains shut, with a physical 0.193 m reveal and a floor-level sill. The open three-tier steel rack is a production Blender GLB; the existing carton, coil and case still sit on its measured shelf heights. The bench now has legs, an inset toe and separate drawers.

The original visible ceiling fixture now produces a local, shadow-casting lobe over the rack and rear wall. It does not modify global ambient or illumination in a playable room. A control on the exact new pack switched off only the rear lobe and its ceiling bounce. The shelf test area moved from 28.51 to 43.88 in mean 0–255 sRGB, while the sampled far floor, ceiling and protected CRT area stayed unchanged. See `workshop-proof.json` for screenshots' hashes, sample boxes and measured values. The proof board image SHA-256 is `c6ee8c3d7de5ddf58f4c8e54d844c81fdee84b26627907ff174d975f7465b252`.

The cabinet has an authored UV atlas with baked contact AO and localized cabinet wear. Actual weighted mesh normals are preserved; the material atlas is not a screenshot or a simulated normal pattern. Ordinary Linux/X11 launch at 960 × 540 passed projected interactions, stable motion-off rendering, both supported menu languages, persisted options, and normal exit. The separate alternate camera and key on/off images were diagnostic captures from the same package and are not exported camera changes.

## Rebuild or extract title assets

This is a non-release checkpoint. Start from the unchanged R27 `console/delta` and use the exact R25 source PCK and production builder documented in [witness 01](../production-w1/README.md). Replace its title script with the one in this directory, then reconstruct the two raw GLBs in the cloned delta:

```sh
mkdir -p path/to/delta/relay/c2-art
cat assets/cabinet.glb.gz.part-* | gzip -dc > path/to/delta/relay/c2-art/cabinet.glb
gzip -dc assets/rack.glb.gz > path/to/delta/relay/c2-art/rack.glb
```

- Cabinet `340d32734dd811b32822b76f9a06614b3648644b5762298dffe265041cac8f1e`; `1641312` bytes. Built from the production-w1 cabinet with `bake_cabinet.py`.
- Rack `93c2348566d348e72a0ea0cec6a6b68a7523685641acb59a0cf7064231a58f1e`; `313392` bytes. Authored by `model_rack.py`; open L-profile geometry, normals and UVs, no included lights or gameplay collision.
- Witness C2 PCK `c5bd1998b1b79edb1faaa850098c7efdcd03fbdc4fc0558fcf28c0c8123f847a`; 250,135,968 bytes. A file-by-file comparison against R27 found only the changed title stage script and its two extra GLBs. No new game binary is delivered.
