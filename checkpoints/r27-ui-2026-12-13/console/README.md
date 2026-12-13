# FAULT BELOW · R27 C2 Console

[Chosen ImageGen concept](../reference/title-console-imagegen.jpg) · [Orthographic reference](design/orthographic-imagegen-reference.jpg) · [Earlier materials milestone](material-n.md) · [S3 handoff](s3-return-checkpoint.md)

R27 uses a native, projected display inside a title-only Godot workshop. Its actual controls include Play/Continue, slot selection, settings, language and confirmation. Outside the title workshop the changes are limited to the approved UI script allowlist, not the existing rooms, game rules, saves, section and display models, their lights or their animations. World signage and remaining original strings are not presented as fully translated. The selected C2 concept guided the real camera and meshes; it is not rendered as a flat backdrop, and this is not a claim of photographic equivalence.

## Exact reproducible basis

Use unmodified Godot 4.3 stable (`77dcf97d8`) and the R25 `FAULT-BELOW.pck` whose SHA-256 is `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`. Run from this directory:

```sh
python3 -B qa/build-console.py /path/to/godot4.3 /path/to/R25/FAULT-BELOW.pck ./delta /tmp/FAULT-BELOW-R27-C2.pck
/path/to/godot4.3 --headless --main-pack /tmp/FAULT-BELOW-R27-C2.pck --script "$PWD/qa/check-console.gd"
```

Expected SHA-256 is `17d44041f8f0c0b47588de079a8b5d77168119c36ed39da69be571700f282276` (248,180,288 bytes). The builder verifies all 2,069 unchanged resources, 14 changed resources and 3 added resources. The project checkpoint does not contain the editor originals for every imported asset or the external R25 pack. The main branch is untouched.

## Regression

QA separates a normal Linux/X11 Godot Compatibility launch, the window and old-profile tests, the scripted in-game D-14 service route and expeditions, and the Windows archive format check. It does not substitute these for a native Windows run or for the original, non-D-14 campaign ending. The earlier P and Q reports are retained as historical design checks, not the current candidate.

Replay with a dedicated X11 display (`DISPLAY` must be set). The verifier creates the output directory and profile and must not point at personal saves:

```sh
VISIT_NEW=1 LP_NUM_THREADS=3 MALLOC_ARENA_MAX=2 python3 -B qa/visit-console-final.py /path/to/godot4.3 /tmp/FAULT-BELOW-R27-C2.pck /tmp/fb-r27-validation 17d44041f8f0c0b47588de079a8b5d77168119c36ed39da69be571700f282276
```

The test uses Godot/X11 and scripted normal input; rendering is enabled for image evidence, audio is not evaluated. The release verifier `qa/zip-ui.py` rejects a mismatched pack, incomplete regression, changed ledger at cold start, incompatible Windows executable or invalid ZIP. The Windows player is the original Godot 4.3 export template and expects the PCK beside it.
## Verified Windows x64 playtest

- Archive: `FAULT-BELOW-R27-C2-Console-Windows-x64.zip` (271,802,233 bytes), SHA-256 `ca596b1457cb8b27bc45000fc4e2efa5208e43ac8130663d95dd6d966b54fffd`. The archive contains the EXE and the matching external PCK; extract both to the same folder.
- The actual game launch passed at four window sizes. The older R25 test profile went through Continue, H03, pause and back to C2 without changing its two configuration files.
- D-14 passed, then the same isolated profile completed ten expeditions including the optional three-stage finale and a subsequent ordinary shift. The long-session return to C2 and cold re-entry passed, with matching ledgers and no duplicated awards.
- [Regression and package fingerprints](s3-verified-playtest.json) · [Russian launch guide](qa/PLAYTEST-R27-RU.txt). The branch does not store the large archive.
