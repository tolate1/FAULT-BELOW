# C2 workshop stock · S2

One bounded geometry/light pass over the tested [cold-start correction](startup-r6.md). It keeps C2 as the selected art direction and retains Q plus the startup correction as a reversible fallback. No public package or release is attached to this commit.

- The right shelf takes two exact non-gameplay props from the existing R25 donor `res://assets/service_workshop_r1.glb`, mesh `06_Stock_Consumables`: four visible carton surfaces (TR16, omitting the physical stamped label) and three cable coil surfaces (TR17). The title room copies their geometry + approved original materials only; the donor scene is never attached.
- The existing title D‑14 gets a pressed skin and small kick plate without covering the designation or wired glass. One handle at the lower cabinet is now visible. A restrained upper-wall lobe uses only a dedicated light layer on this title wall/door; the real routes and their lighting are untouched.
- Ordinary fresh 1600×900 Linux/X11 Godot 4.3 Compatibility passed on exact S2: projected mouse, onscreen 70% settings, save slot 02, tutorial, two Escape pauses with one resume, return to the physically displayed wide menu and normal quit. The return is verified visually, not by a navigation log alone. Independent same-angle inspection retained the material changes. Distant wall relief and surfaces are simpler than the reference.
- Exact R6 SHA-256 `cb306b7d60189db5eda4d0be57bb1667922b7e46d0005633719cd7e2075ae99e`. Exact S2 SHA-256 `128898e89501c2f32f9b59e1102a93c9b0d0197cfc5fda8ae048f6d0e4642267`. The only updated file relative to R6 is the title room's `relay/title_console_stage.gd`; the very same first-language correction remains packed.
- Rebuild with the exact original R25 and [console build instructions](README.md). Native Windows was not tested. No new weapons work, campaign gate, asset publication, or change to previously verified save files is contained here.

Full final-candidate regression and packaging remain separate checks, not implied by an art commit.
