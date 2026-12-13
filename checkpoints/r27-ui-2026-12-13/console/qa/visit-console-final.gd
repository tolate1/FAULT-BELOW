extends SceneTree

class Starter:
    extends RefCounted
    var host:SceneTree
    func _init(tree:SceneTree)->void:host=tree
    var root:Window:
        get:return host.root
    var current_scene:Node:
        get:return host.current_scene
    var paused:bool:
        get:return host.paused
    var physics_frame:Signal:
        get:return host.physics_frame
    var process_frame:Signal:
        get:return host.process_frame
    func quit(code:=0)->void:
        if code!=0:host.quit(code)
    func change_scene_to_file(path:String)->Error:return host.change_scene_to_file(path)

    ## Through to the real airlock and hub. No transforms, scene properties or game timings are assigned.
    var r
    var actor:CharacterBody3D
    var cam:Camera3D
    var event
    var out:=""
    var tag:=""
    var issues:Array[String]=[]
    var checks:=0
    func ok(test:bool,label:String)->void:
        checks+=1
        print("OK " if test else "FAIL ",label)
        if not test:issues.append(label)
    func input(k:Key,down:bool)->void:
        var e:=InputEventKey.new()
        e.keycode=k;e.physical_keycode=k;e.pressed=down
        Input.parse_input_event(e)
        Input.flush_buffered_events()
    func press(k:Key)->void:
        input(k,true)
        await process_frame
        input(k,false)
        await process_frame
    func walk(k:Key,axis:int,until:float,budget:=160)->bool:
        var start:=actor.global_position
        var signum:=signf(until-start[axis])
        var count:=0
        input(k,true)
        for i in budget:
            await physics_frame
            count+=1
            if (until-actor.global_position[axis])*signum<=0.:break
        input(k,false)
        await physics_frame
        var finish:=actor.global_position
        print("WALK ",OS.get_keycode_string(k)," ",start," -> ",finish," frames=",count)
        # One full 60 Hz move is 60 mm in the hub and on expeditions, vs
        # 39.17 mm in TR-02. Stop at the first position beyond the waypoint.
        var epsilon:=.055 if r.current_route==r.LESSON else .061
        return absf(finish[axis]-until)<epsilon
    func move_to_ladder()->void:
        RenderingServer.render_loop_enabled=false
        ok(await walk(KEY_W,2,2.71),'walk out of comms')
        ok(await walk(KEY_D,0,.61,35),'right of doorway')
        ok(await walk(KEY_W,2,1.91,40),'approach right edge')
        ok(await walk(KEY_D,0,1.17,35),'turn onto passage')
        ok(await walk(KEY_W,2,1.26,35),'enter passage')
        ok(await walk(KEY_W,2,-1.87,120),'clear pit')
        ok(await walk(KEY_W,2,-2.88,60),'reach base before first stair')
        await ticks(9)
    func hold(k:Key,count:int)->void:
        input(k,true)
        for i in count:await physics_frame
        input(k,false)
        await physics_frame
    func complete(k:Key,field:String,start:int,budget:=153)->bool:
        input(k,true)
        for i in budget:
            await physics_frame
            if actor.get(field)>start:break
        input(k,false)
        for i in 8:await physics_frame
        return actor.get(field)==start+1 and not actor.on_ladder and actor.is_on_floor()
    func ticks(n:int)->void:
        for i in n:await physics_frame
    func rotate_x(x:float)->void:
        var m:=InputEventMouseMotion.new()
        m.relative=Vector2(x,0.)
        m.screen_relative=m.relative
        Input.parse_input_event(m)
        Input.flush_buffered_events()
        await process_frame
        await physics_frame
    func click(key:String, shift:float=0.) -> void:
        if r.current_page=="main" and r._console_on():
            var choice:=key
            if key=="slots":choice="saves"
            for i in 5:
                if r.selected==choice:
                    await press(KEY_ENTER)
                    return
                await press(KEY_RIGHT)
            ok(false,"missing C2 action "+key)
            return
        if r._console_on():
            for i in (r.rows.size()+1):
                if r.selected==key:
                    await press(KEY_ENTER)
                    return
                await press(KEY_DOWN)
            ok(false,"missing C2 modal action "+key)
            return
        var b:Button=null
        for item in r.rows:
            if item.name==key: b=item
        if b==null: return
        var pos:Vector2=b.get_global_rect().get_center()+Vector2(shift,0)
        var motion:=InputEventMouseMotion.new()
        motion.position=pos
        motion.global_position=pos
        Input.parse_input_event(motion)
        await process_frame
        for state in [true,false]:
            var e:=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=state
            e.position=pos
            e.global_position=pos
            Input.parse_input_event(e)
            await process_frame
        await process_frame
    func finish()->void:
        print("END ",actor.position," up=",actor.ladder_up," stairs=",actor.steps," falls=",actor.falls)
        var old_grip=current_scene.get_node_or_null("TR02LadderGrip")
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await press(KEY_ESCAPE)
        await click('deck')
        await click('leave')
        for i in 12:await process_frame
        ok(r.current_page=="main" and not is_instance_valid(old_grip) and not is_instance_valid(actor),"leaving removes the grip and tutorial player")
        ok(not r.d14_complete and not r.completed and r.selected=="lesson","quit before threshold did not set either flag")
        print("RESULT ",checks," stair bay assertions, issues ",issues)
        RenderingServer.render_loop_enabled=true
        quit(0 if issues.is_empty() else 6)
    var kind:=""
    func facing(dx:float,dy:float)->void:
        var mouse:=InputEventMouseMotion.new()
        mouse.relative=Vector2(dx,dy)
        mouse.screen_relative=mouse.relative
        Input.parse_input_event(mouse)
        Input.flush_buffered_events()
        await process_frame
        await physics_frame
    func status(label:String)->void:
        var note:Label=current_scene.get("objective")
        var grip:Label=current_scene.get("ladder_note")
        print("STATE ",label," p=",actor.position," eye=",cam.global_position," aim=",-cam.global_basis.z," onfloor=",actor.is_on_floor()," steps=",actor.steps," crouched=",actor.crouched," flash=",actor.flash_on," y=",actor.lamp.light_energy," note=",note.text," show=",note.visible," ladder=",grip.visible)
    func check_screen(title:String)->void:
        await process_frame
        await process_frame
        var extent:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
        for item in r.rows:
            var label_w:float=item.face.get_string_size(item.heading,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
            var detail_w:float=item.detail.get_string_size(item.value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
            ok(label_w+detail_w+39<item.size.x,"row fits "+title+"/"+str(item.name))
            ok(extent.encloses(item.get_global_rect()),"in viewport "+title+"/"+str(item.name))
        for child in r.content.get_children():
            if child is Label:
                ok(extent.encloses(child.get_global_rect()) and child.get_line_count()<=2,"label fits "+title+" "+str(child.text).left(11))
        if OS.get_environment("PROFILE_PICS")=="1":
            RenderingServer.render_loop_enabled=true
            for i in 4:await process_frame
            await RenderingServer.frame_post_draw
            var image:=root.get_texture().get_image()
            ok(image.save_png(out+"/"+tag+"-"+title+".png")==OK,"viewport "+title)
            RenderingServer.render_loop_enabled=false
            await process_frame

    func identity(id:int)->void:
        var value:=[r.profiles.active,r.service_runs,r.service_logs,r.service_codes,int(r.service_due),r.service_bonuses,r.service_tracks,r.earnings.tier,r.earnings.step,int(r.d14_complete),int(r.completed)]
        print("ACTIVE SLOT ",value," ",r.earnings.wallet(r.service_runs)," XP ",r.volume,"% ",r.SERVICE_LOG)
        ok(r.profiles.active==id and r.profile_ok and not r.write_failed and r.earnings.location==r.SERVICE_LOG,"correct selected files")
        if id==1:ok(value==[1,7,3,1,1,0,0,3,2,1,0] and r.earnings.wallet(7)==25,"exact legacy R19 checkpoint")
        if id==2:ok(value==[2,1,0,0,0,0,0,0,0,0,0] and r.earnings.wallet(1)==25,"side A first exit no lesson or purchase")
        if id==3:ok(value==[3,1,1,1,0,0,0,1,0,1,0] and r.earnings.wallet(1)==0,"side B different lesson path award and purchase")

    func enter_choice(number:int,picture:String)->void:
        ok(r.current_page=="main","choosing on deck")
        await click("slots")
        ok(r.current_page=="slots" and r.cards.size()==3,"all three profiles")
        if r.current_page!="slots":return
        for i in 4:
            if r.selected=="slot%d"%number:break
            await press(KEY_DOWN)
        ok(r.selected=="slot%d"%number,"selected preview")
        await check_screen(picture+"-list")
        await press(KEY_ENTER)
        ok(r.current_page=="profile" and r.pending_slot==number,"explicit confirmation")
        if r.current_page=="profile":
            await check_screen(picture+"-detail")

    func switch_existing(number:int,picture:String)->void:
        await enter_choice(number,picture)
        if not issues.is_empty():return
        ok(r.selected=="begin_hub","existing profile continues at hub")
        await press(KEY_ENTER)
        if not await stage("h03_hub.tscn"):return
        await ticks(62)
        identity(number)
        ok(r.volume==70 and r.tremor==1 and not r.changing and not paused,"common options retained while switching")
        ok(current_scene.get_node_or_null("ShiftRewards")!=null and current_scene.get_node_or_null("SignalOperator")!=null,"active profile reached production hub")
        await leave()
        if r.current_page=="main":
            ok(r.selected=="slots" and (not r._console_on() or r.console_face._note.begins_with(r._txt("СЛОТ %02d")%number)),"selection persisted on return")
            await check_screen(picture+"-menu")
    func leave()->void:
        await press(KEY_ESCAPE)
        await ticks(2)
        ok(paused and r.current_page=="pause","pause")
        await click("deck")
        await ticks(3)
        ok(r.current_page=="leave","confirmation")
        await click("leave")
        for i in 100:
            await process_frame
            if r.current_page=="main" and not r.changing:break
        ok(not paused and r.current_page=="main","normal return")

    func route()->void:
        out=OS.get_environment("QA_DIR");tag=OS.get_environment("QA_TAG")
        if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:quit(1);return
        for i in 3:await process_frame
        r=root.get_node("StationRelay")
        var choice:=OS.get_environment("QA_STAGE")
        if choice=="d14-restart":
            ok(r.current_page=="main" and r.d14_complete and not r.completed and r.service_runs==0,"real persisted D-14 completion in a fresh process")
            if not issues.is_empty():return
            # The harness only records an observed result from the previous process.
            # Game data are loaded normally. No world property, save or position is assigned.
            exits=1
            RenderingServer.render_loop_enabled=false
            await active_hub()
            if not await stage("h03_hub.tscn"):return
            await ticks(301)
            await host.call("photo","00-hub-first")
            await hub_roundtrip()
            return
        if choice in ["switch","review"]:
            identity(3 if choice=="switch" else 1)
            ok(r.volume==70,"global settings after cold boot")
            if choice=="switch":
                await switch_existing(2,"two")
                if not issues.is_empty():report();return
                await switch_existing(1,"back")
            else:
                await check_screen("restored")
                for id in [1,2,3]:
                    await enter_choice(id,"slot"+str(id))
                    if not issues.is_empty():report();return
                    await click("cancel")
                    ok(r.current_page=="slots","mouse cancel")
                    await press(KEY_ESCAPE)
                    ok(r.current_page=="main","escape from chooser")
                    identity(1)
            report()
            return
        if choice=="probe":
            identity(1)
            ok(r.current_page=="main" and r.selected=="slots" and r.volume==80,"starting from historical R19 fixture")
            await check_screen("old")
            await enter_choice(2,"empty")
            ok(r.selected=="begin_lesson" and r.profiles.active==1,"default for new profile")
            await press(KEY_ESCAPE)
            ok(r.current_page=="slots" and r.selected=="slot2","Esc returns to highlighted slot")
            await press(KEY_ESCAPE)
            ok(r.current_page=="main" and r.selected=="slots","Esc restores prior deck")
            identity(1)
            for id in [1,2,3]:
                await click("slots")
                ok(r.current_page=="slots","chooser by mouse")
                await click("slot%d"%id)
                await ticks(5)
                print("MOUSE CHOICE ",id," selected ",r.selected)
                ok(r.current_page=="profile" and r.selected==("begin_hub" if id==1 else "begin_lesson"),"button default selects intended launch on mouse "+str(id))
                await click("cancel")
                await click("back")
                identity(1)
            await press(KEY_ESCAPE)
            ok(r.current_page=="exit","exit action still offered")
            await press(KEY_ESCAPE)
            ok(r.current_page=="main" and r.profiles.active==1,"cancel OS quit")
            report()
            return
        if choice=="clean":
            ok(r.current_page=="language" and r.display.welcome and r.selected=="ru","first language")
            ok(r.selected=="ru","keep Russian menus")
            await press(KEY_ENTER)
            ok(r.current_page=="main" and r.display.current=="ru" and ((r.console_face._captions[0] if r._console_on() else r.rows[0].heading)=="Играть") and r.selected=="slots","menu ready without hidden slot")
            await press(KEY_ENTER)
            ok(r.current_page=="slots" and r.selected=="slot1" and r.rows[1].value==r._txt("Новая игра"),"empty first record")
            await press(KEY_ENTER)
            ok(r.current_page=="profile" and r.selected=="begin_lesson" and r.rows[0].heading=="Начать обучение","fresh lesson default in Russian")
            ok(r.profiles.active==1 and not r.completed and not r.d14_complete and r.service_runs==0,"no leaked history")
            if not issues.is_empty():report();return
        elif choice=="skip" or choice=="through":
            var id:=2 if choice=="skip" else 3
            identity(id-1)
            if choice=="skip":
                await click("options")
                ok(r.current_page=="options" and r.selected=="volume","settings")
                await press(KEY_LEFT)
                await press(KEY_ESCAPE)
                ok(r.current_page=="main" and r.volume==70,"device settings")
            ok(r.volume==70,"shared device level")
            await enter_choice(id,"before")
            ok(r.selected=="begin_lesson" and r.profiles.active==id-1,"new slot not committed before launch")
            if not issues.is_empty():report();return
            if choice=="skip":
                await press(KEY_DOWN)
                ok(r.selected=="begin_hub","intentional skip")
                await press(KEY_ENTER)
                RenderingServer.render_loop_enabled=false
                if not await stage("h03_hub.tscn"):report();return
                await ticks(42)
                ok(r.profiles.active==2 and not r.completed and not r.d14_complete and r.service_runs==0 and r.earnings.tier==0 and r.earnings.step==0,"new hub receives no inherited records")
                ok(not r.service_due and r.service_codes==0 and r.earnings.wallet(0)==0,"no credit leak")
                await hub_roundtrip()
                return
        elif r.current_page!="main" or r.selected!="lesson" or r.d14_complete or r.completed:quit(2);return
        await press(KEY_ENTER)
        RenderingServer.render_loop_enabled=false
        for i in 18000:
            if r.changing:OS.delay_msec(3)
            if r.current_page=="play" and not r.changing:break
            await process_frame
        if not r.current_page=="play" or not current_scene.scene_file_path.ends_with("Review.tscn"):quit(3);return
        for i in 4:await physics_frame
        if choice=="clean" or choice=="through":
            ok(r.profiles.active==(1 if choice=="clean" else 3) and r.earnings.tier==0 and r.earnings.step==0 and r.service_runs==0 and r.service_codes==0 and not r.service_due and not r.d14_complete and not r.completed,"new slot entered tutorial clear")
        actor=current_scene.get("live");cam=root.get_camera_3d()
        event=current_scene.get("incident")
        ok(not actor.get("automatic") and actor==cam.get_parent() and actor.is_on_floor(),"real tutorial player and original camera")
        ok(event!=null and event.trigger_count==0 and not event.particles.visible,"no incident before the doorway")
        if event==null:quit(4);return


        var bypass:=current_scene.get_node_or_null("TR02Bypass")
        ok(bypass!=null and bypass.get("active")==true,"03 revision loaded in production pack")
        if not issues.is_empty():quit(5);return
        for key in ["assets/debris.glb","lesson_vent_art/TR02_Vent_Leaf.glb","lesson_vent_art/TR02_Vent_Fixed.glb"]:
            var inspection:=load("res://"+key).instantiate() as Node3D
            var box:=AABB()
            var anchored:=false
            for child in inspection.find_children("*","MeshInstance3D",true,false):
                var local:Transform3D=child.transform
                var relative:=child.get_parent() as Node3D
                while relative!=inspection:
                    local=relative.transform*local
                    relative=relative.get_parent() as Node3D
                var bounds:AABB=local*child.get_aabb()
                box=box.merge(bounds) if anchored else bounds
                anchored=true
            print("LOCAL ",key," ",box)
            inspection.free()
        physics_frame.connect(sample)
        await via_gap()
        if OS.get_environment("QA_TORCH")=="1" and not actor.flash_on:await press(KEY_F)
        await ticks(5)
        await shot("bay",-.15)
        status("base")
        if OS.get_environment("QA_WAY")=="ladder":
            ok(await walk(KEY_A,0,.15,35),"centre through doorway")
            ok(await walk(KEY_W,2,-3.46,40),"enter left bay")
            ok(await walk(KEY_A,0,-.55,100),"align left ladder")
            ok(await complete(KEY_W,"ladder_up",0,183),"walk into original ladder")
            status("ladder")
            ok(await complete(KEY_S,"ladder_down",0,185),"automatic descent")
            ok(await complete(KEY_W,"ladder_up",1,190),"repeat ascent, no trapped state")
        else:
            ok(await walk(KEY_W,2,-4.967,140),"right 5-step run to turning deck")
            await ticks(8)
            status("turn")
            ok(absf(actor.position.y-.78125)<.035 and actor.is_on_floor(),"first landing supports player")
            await hold(KEY_W,19)
            ok(actor.position.z> -5.28 and actor.position.y<.84,"straight through the rear wall is blocked")
            ok(await walk(KEY_S,2,-4.97,22),"back on landing")
            await facing(-PI/.0048,0.)
            await shot("turn",-.66)
            ok(absf(actor.global_basis.z.x-1.)<.015,"physical mouse turn through 90 degrees")
            ok(await walk(KEY_W,0,-.745,100),"three transverse treads to shared deck")
            await ticks(9)
            status("deck")
            ok(absf(actor.position.y-1.25)<.03 and actor.is_on_floor(),"level with stock ladder exit")
            await facing(PI/.0048,0.)
        await shot("upper",-.025)
        ok(await walk(KEY_W,2,-6.219,110),"three higher treads through portal")
        await ticks(6)
        status("high")
        ok(absf(actor.position.y-1.71875)<.03 and actor.is_on_floor(),"upper platform is 1.72 metres high")
        await hold(KEY_W,33)
        ok(actor.position.z> -6.50 and not actor.crouched,"beam blocks standing")
        status("beam")
        await shot("beam",-.956)
        input(KEY_CTRL,true)
        ok(await walk(KEY_W,2,-6.91,85),"crouch into beam")
        input(KEY_CTRL,false)
        await ticks(5)
        ok(actor.crouched,"standing release under beam rejected")
        input(KEY_CTRL,true)
        ok(await walk(KEY_W,2,-7.78,72),"clear beam")
        input(KEY_CTRL,false)
        await ticks(8)
        status("beyond")
        ok(not actor.crouched and current_scene.get("crouch_passed"),"stood up after clearing the beam")
        ok(actor.falls==0 and peak.x<.075 and peak.y<.213,"no fall, warp or jump")
        print("TRACK ",samples," ticks; maximum horizontal and vertical physics increments ",peak)
        if not issues.is_empty():quit(6);return
        var duct:=current_scene.get_node("TR02Bypass")
        ok(current_scene.get("lesson_vent")==duct,"route actions handled by the live level")
        ok(await walk(KEY_W,2,-8.429,60),"approach blocked door")
        await shot("collapse",-.25)
        await press(KEY_E)
        ok(not duct.opening and not duct.opened,"remote use cannot break inlet")
        await hold(KEY_W,41)
        ok(actor.position.z> -9.05,"service door and collapse block the forward route")
        status("door")
        ok(await walk(KEY_S,2,-8.465,28),"centre with return path")
        await facing(PI/.0048,0.)
        ok(await walk(KEY_W,0,.663,74),"approach side inlet")
        status("inlet")
        await shot("inlet",-.686)
        await hold(KEY_W,28)
        ok(actor.position.x<1.38,"inlet physically shut")
        await press(KEY_E)
        ok(duct.opening,"first grille dislodges with E")
        await press(KEY_E)
        await ticks(32)
        ok(duct.opened and duct.enter_hits==1 and not duct.traversed,"single inlet action, no premature exit")
        await hold(KEY_W,32)
        ok(actor.position.x<1.446 and not actor.crouched,"low duct blocks standing player")
        input(KEY_CTRL,true)
        ok(await walk(KEY_W,0,2.37,117),"crawl over broken grille")
        input(KEY_CTRL,false)
        await ticks(11)
        ok(actor.crouched and duct.inside_duct,"forced ceiling retains crouch")
        input(KEY_CTRL,true)
        if OS.get_environment("QA_CHECKS")=="1":
            ok(await walk(KEY_S,0,.83,90),"back out of passage")
            input(KEY_CTRL,false)
            await ticks(14)
            ok(not actor.crouched and duct.opened and not duct.traversed,"re-entry recovers state")
            input(KEY_CTRL,true)
            ok(await walk(KEY_W,0,2.37,117),"pass opened grille freely")
        status("duct")
        await shot("crawl",-.126)
        ok(await walk(KEY_W,0,6.375,215),"first four metres east")
        ok(duct.bend_1 and not duct.bend_2,"entered first bend")
        await facing(-PI/.0048,0.)
        ok(await walk(KEY_W,2,-11.401,186),"north service bend")
        ok(duct.bend_2 and not duct.exit_open,"second bend, still sealed")
        await facing(-PI/.0048,0.)
        ok(await walk(KEY_W,0,3.22,182),"final crawl toward workshop")
        status("outlet")
        await shot("outlet",-.238)
        await hold(KEY_W,36)
        ok(actor.position.x>2.44 and not duct.traversed,"second grille resists until E")
        await press(KEY_E)
        await ticks(34)
        ok(duct.exit_open and duct.exit_hits==1 and not duct.traversed,"exit dislodged, trigger not faked")
        await shot("exit",-.291)
        ok(await walk(KEY_W,0,1.40,88),"physical drop to workshop")
        input(KEY_CTRL,false)
        await ticks(28)
        status("06")
        ok(not actor.crouched and actor.is_on_floor() and absf(actor.position.y-1.195)<.02,"workshop floor and headroom")
        ok(duct.traversed and duct.releases==1 and actor.falls==0,"workshop reached once, no respawn")
        await shot("workshop",-.19)
        if not issues.is_empty():quit(7);return
        link=duct.get_node_or_null("D14Service")
        ok(link!=null and link.get("installed")==true,"service option bound to D-14")
        if not issues.is_empty():await finish();return
        power=current_scene.get("lesson_power")
        power.power_ready.connect(on_power)
        power.finished.connect(on_finish)
        var prev:=actor.global_transform
        await press(KEY_ESCAPE)
        await ticks(6)
        ok(r.current_page=="pause" and paused and actor.global_transform.is_equal_approx(prev),"pause after duct")
        if choice=="clean":ok(r.header.text=="ПАУЗА" and r.rows[0].heading=="Продолжить" and r.rows[-1].heading==r._txt("В главное меню"),"Russian pause remembers language")
        await press(KEY_ESCAPE)
        await ticks(7)
        ok(r.current_page=="play" and not paused and link.installed,"single continuation on resume")
        await route_d14()
    var link
    var power
    var charges:=0
    var exits:=0
    var finish_pose:=Vector3.ZERO
    func on_power()->void:
        charges+=1
        print("EVENT power ",power.activation_count," at ",actor.global_position)
    func on_finish()->void:
        exits+=1
        finish_pose=actor.global_position
        print("EVENT native marker ",current_scene.get("lesson_done")," step=",link.phase," interior=",actor.is_inside_tree()," prior=",r.completed," screen=",r.current_page)
        print("EVENT physical exit ",finish_pose," done=",power.completed," count=",power.finish_count," leaves=",power.opened)
    func action()->String:
        return current_scene.get("objective").text
    func visible_cue(key:String,needle:String)->bool:
        var field=r.get("field_hud")
        if not is_instance_valid(field) or not field.ink.is_visible_in_tree():return false
        for cue in field.items:
            if cue[1]==key and needle in cue[2]:return true
        return false
    func route_d14()->void:
        var extra:=OS.get_environment("QA_EXTRA")=="1"
        if extra:await before_latch()
        ok(await walk(KEY_W,0,-.885,118),"walk to west reserve")
        await ticks(5)
        print("SERVICE on bench ",actor.global_position," ",action())
        ok(action().contains("Удерживай E"),"hold instruction at panel")
        ok(visible_cue("E","удерживай"),"native E hold cue actually drawn")
        if not issues.is_empty():await finish();return
        if extra:await panel_faults()
        await shot("panel",-.154)
        input(KEY_E,true)
        await ticks(57)
        print("SERVICE live charge ",link.phase," ",link.charge," ",action())
        ok(link.phase==1 and link.charge>.4 and link.charge<.79 and link.meter.visible and action().contains("сейчас"),"green segment and command agree")
        await shot("release",-.154)
        input(KEY_E,false)
        await ticks(6)
        ok(link.phase==2 and link.latches==1 and link.openings==0 and not link.meter.visible,"reserve active only after real key-up")
        if not issues.is_empty():await finish();return
        await shot("ready",-.154)
        if extra:
            await press(KEY_E)
            await ticks(3)
            ok(link.phase==2 and link.latches==1,"duplicate use cannot relatch or start swing at the wall")
        ok(await walk(KEY_S,0,.403,64),"back to centre aisle")
        await facing(PI/.0048,0.)
        await ticks(4)
        ok(await walk(KEY_W,2,-13.14,90),"contact D-14")
        await ticks(5)
        print("SERVICE by door ",actor.global_position," ",action())
        ok(action().contains("Открыть D-14"),"service latch available by door")
        ok(visible_cue("E","D-14"),"native D-14 E prompt actually drawn")
        await shot("door",-.138)
        await press(KEY_E)
        await ticks(26)
        ok(link.phase==3 and link.travel>.35 and link.travel<.75 and link.openings==1,"D-14 moves exactly once")
        await shot("swing",-.138)
        if extra:
            var t0:float=link.travel
            var a0:Transform3D=link.hinge.global_transform
            await press(KEY_ESCAPE)
            await ticks(39)
            ok(paused and absf(t0-link.travel)<.03,"pause freezes hinge time")
            ok(link.hinge.global_transform.origin.is_equal_approx(a0.origin),"hinge fixed to wall on pause")
            await press(KEY_ESCAPE)
            await press(KEY_E)
            ok(link.openings==1,"repeat press cannot relaunch door")
        await ticks(41)
        print("SERVICE fully open ",link.hinge.global_transform," ",link.solid.global_position," ",action())
        ok(link.phase==4 and link.openings==1 and not link.solid.disabled and link.door.collision_layer==1,"D-14 is genuinely open with a solid leaf")
        ok(not power.powered and not power.opened and not power.completed and not r.completed,"no false stage completion")
        await shot("clear",-.138)
        if not issues.is_empty():await finish();return
        ok(await walk(KEY_W,2,-14.64,70),"walk through service door")
        if not issues.is_empty():await finish();return
        await shot("generator",-.194)
        if extra:await cold_lock()
        await circuit_course(extra)
        if not issues.is_empty():quit(16);return
        ok(await walk(KEY_W,2,-17.37,120),"walk to generator line")
        if OS.get_environment("QA_TOUCH")=="1":
            ok(await walk(KEY_D,0,.567,26),"sample distant generator")
            await facing(PI/.0048,0.)
            await monitor_prompt(false)
            await facing(-PI/.0048,0.)
            reveal_shell()
        ok(await walk(KEY_D,0,1.124,50),"step to generator")
        await facing(PI/.0048,0.)
        await ticks(8)
        print("SERVICE panel ",action()," actor=",actor.global_position)
        ok(action().begins_with("E") and not power.powered,"native generator control available")
        await shot("cold",-.342)
        if not issues.is_empty():await finish();return
        await press(KEY_E)
        await ticks(11)
        ok(power.starting and not power.powered,"native generator starting")
        if extra:
            await press(KEY_E)
            await press(KEY_ESCAPE)
            await ticks(83)
            ok(paused and power.starting and not power.powered and power.activation_count==1,"pause does not finish or duplicate generator")
            await press(KEY_ESCAPE)
        await ticks(81)
        ok(power.powered and power.activation_count==1 and charges==1,"native generator reaches running state")
        await shot("hot",-.342)
        var note:=current_scene.get("notice") as Label
        print("NOTICE READY ",note.visible," action=",action()," note=",note.text)
        if OS.get_environment("QA_ALIGNMENT")=="1":
            ok(not note.visible and action().contains("Шлюз"),"single confirmation after generator")
        if not issues.is_empty():await finish();return
        await facing(-PI/.0048,0.)
        ok(await walk(KEY_A,0,.404,52),"back to aisle")
        ok(await walk(KEY_W,2,-19.92,115),"enter airlock passage")
        var keypoint:=actor.global_position
        await shot("lock",-.223)
        ok(await walk(KEY_D,0,.686,18),"align lock")
        if OS.get_environment("QA_TOUCH")=="1":
            ok(await walk(KEY_W,2,-20.555,35),"sample distant airlock")
            await monitor_prompt(true)
        ok(await walk(KEY_W,2,-21.424,83),"approach panel")
        await ticks(8)
        print("SERVICE lock ",action()," actor=",actor.global_position)
        ok(action().begins_with("E") and not power.opened,"native lock ready")
        if not issues.is_empty():await finish();return
        await press(KEY_E)
        await ticks(17)
        ok(power.opening and not power.opened and not power.barrier.disabled,"both leaves move while barrier persists")
        if extra:
            await press(KEY_E)
            await press(KEY_ESCAPE)
            await ticks(103)
            ok(paused and power.opening and not power.opened and not power.barrier.disabled,"pause keeps the last door shut")
            await press(KEY_ESCAPE)
        await ticks(86)
        ok(power.opened and power.barrier.disabled and not power.completed,"airlock opens, no credit until crossing")
        if not issues.is_empty():await finish();return
        ok(await walk(KEY_S,2,keypoint.z-.009,52),"step back to inspect open passage")
        ok(await walk(KEY_A,0,keypoint.x+.009,22),"recover prior sightline by walking")
        print("WALK precision ",keypoint," and ",actor.global_position," delta=",actor.global_position.distance_to(keypoint))
        ok(actor.global_position.distance_to(keypoint)<.019,"closed and open views matched by movement")
        await shot("portal",-.223)
        ok(await walk(KEY_A,0,.034,46),"centre before exiting")
        ok(await walk(KEY_W,2,-21.724,73),"near-side passage through open leaves")
        ok(not r.completed and not r.d14_complete and not power.completed and exits==0,"open door never counts as a crossing")
        await shot("through",-.125)
        if OS.get_environment("QA_STOP")=="1":
            print("REHEARSAL stopped before exit ",actor.global_position)
            await finish()
            return
        print("TRACK before crossing ",samples," peak ",peak," ladder ",ladder_peak," falls=",actor.falls)
        input(KEY_W,true)
        for i in 115:
            await physics_frame
            if not is_instance_valid(actor) or r.current_page!="play":break
        input(KEY_W,false)
        for i in 40:
            await process_frame
            if not r.changing and r.current_page=="main":break
        ok(exits==1 and finish_pose.z< -22.65 and absf(finish_pose.x)<.71 and absf(finish_pose.y-1.20)<.46,"real stock finish signal on foot")
        if is_instance_valid(actor):
            print("EVENT end delayed ",current_scene.get("lesson_done")," step=",link.phase," interior=",actor.is_inside_tree()," stock=",power.completed," prior=",r.completed," screen=",r.current_page," position=",actor.global_position)
        print("SERVICE deck ",r.current_page," selected=",r.selected," original stamp=",r.completed," service=",r.d14_complete)
        ok(r.current_page=="main" and not r.completed and r.d14_complete and r.selected=="slots","menu and station after actual crossing")
        if not issues.is_empty():quit(9);return
        await still2("menu")
        var cfg:=ConfigFile.new()
        ok(cfg.load(r.PREFS)==OK and not cfg.get_value("progress","training_complete",true) and cfg.get_value("progress","d14_complete",false),"service path saved without marking original branch")
        if OS.get_environment("QA_STAGE_SPLIT")=="d14":return
        await active_hub()
        for i in 18000:
            await process_frame
            if r.changing:OS.delay_msec(3)
            if not r.changing and r.current_page=="play":break
        ok(r.current_route==r.HUB and r.current_page=="play" and not r.changing and not is_instance_valid(link),"hub entered without stage leftovers")
        await ticks(301)
        await still2("hub")
        await host.call("photo","00-hub-first")
        balances("before")
        if not issues.is_empty():quit(9);return
        await hub_roundtrip()
    func still2(id:String)->void:
        if OS.get_environment("QA_SHOTS")!="1":return
        RenderingServer.render_loop_enabled=true
        for i in 4:await process_frame
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        ok(frame.save_png(out+"/"+tag+"-"+id+".png")==OK,"viewport "+id)
        print("SHOT ",id," ",frame.get_size())
        RenderingServer.render_loop_enabled=false

    func before_latch()->void:
        ok(await walk(KEY_W,0,.414,56),"reach central aisle before choosing a task")
        await facing(PI/.0048,0.)
        await ticks(3)
        ok(await walk(KEY_W,2,-13.088,67),"face D-14 before reserving power")
        await ticks(4)
        ok(action().contains("заперта"),"clear indication of missing reserve")
        await press(KEY_E)
        await hold(KEY_W,76)
        ok(link.phase==0 and link.openings==0 and link.latches==0 and actor.global_position.z> -14.11 and actor.is_on_floor(),"closed D-14 blocks forward walk")
        input(KEY_CTRL,true)
        await hold(KEY_W,21)
        ok(actor.crouched and actor.global_position.z> -14.11 and not power.powered,"Ctrl cannot pass the closed door")
        input(KEY_CTRL,false)
        await ticks(12)
        input(KEY_SPACE,true)
        await hold(KEY_W,16)
        input(KEY_SPACE,false)
        await ticks(45)
        ok(actor.global_position.z> -14.11 and actor.is_on_floor() and actor.falls==0,"cannot jump the closure")
        ok(await walk(KEY_S,2,-11.416,110),"return to reserve wall")
        await facing(-PI/.0048,0.)
        await ticks(3)
        ok(link.phase==0 and action().contains("Резерв"),"reserve guidance restored")

    func panel_faults()->void:
        await hold(KEY_E,13)
        await ticks(4)
        ok(link.phase==0 and link.latches==0 and link.charge==0. and action().contains("Рано"),"early release resets")
        await hold(KEY_E,97)
        await ticks(4)
        ok(link.phase==0 and link.latches==0 and action().contains("Поздно"),"late release resets")
        await hold(KEY_E,151)
        await ticks(4)
        ok(link.phase==0 and link.latches==0 and not link.meter.visible and link.charge==0.,"indefinite E never auto-credits")
        input(KEY_E,true)
        await ticks(37)
        await hold(KEY_S,18)
        await ticks(6)
        input(KEY_E,false)
        await ticks(4)
        ok(link.phase==0 and not link.meter.visible and link.latches==0,"walking away cancels rather than storing")
        ok(await walk(KEY_W,0,-.858,28),"return to reserve panel")
        input(KEY_E,true)
        await ticks(52)
        await facing(PI/.0048,0.)
        await ticks(5)
        input(KEY_E,false)
        await ticks(4)
        ok(link.phase==0 and not link.meter.visible and link.latches==0,"turning away from live meter cancels")
        await facing(-PI/.0048,0.)
        input(KEY_E,true)
        await ticks(56)
        ok(link.phase==1 and link.meter.visible,"ready to pause in green")
        await press(KEY_ESCAPE)
        await ticks(4)
        ok(r.current_page=="pause" and paused and link.phase==0 and not link.meter.visible,"pause cancels without credit")
        input(KEY_E,false)
        await ticks(9)
        await press(KEY_ESCAPE)
        await ticks(16)
        ok(r.current_page=="play" and link.phase==0 and link.latches==0 and not r.d14_complete and not r.completed,"resume requires intentional fresh input")
        await ticks(77)
        ok(action().contains("Удерживай"),"panel reusable after pause")

    func cold_lock()->void:
        ok(await walk(KEY_W,2,-19.923,203),"walk past the idle generator before switching it")
        ok(await walk(KEY_D,0,.70,18),"align with unpowered lock")
        ok(await walk(KEY_W,2,-21.38,79),"reach unpowered lock")
        await ticks(4)
        ok(action().contains("Нет питания"),"native message explains why lock refuses E")
        await shot("empty",-.25)
        await press(KEY_E)
        await ticks(6)
        ok(not power.opening and not power.powered and power.activation_count==0 and not power.opened,"D-14 cannot energize the original lock")
        ok(await walk(KEY_A,0,.02,36),"line up against shut leaves")
        await hold(KEY_W,78)
        ok(actor.global_position.z> -22.35 and not power.barrier.disabled and exits==0,"closed airlock physically blocks travel")
        ok(await walk(KEY_S,2,-19.98,77),"back to aisle through the landing")
        ok(await walk(KEY_D,0,.408,32),"align for reverse aisle")
        ok(await walk(KEY_S,2,-15.96,127),"return to generator side")
        ok(not r.d14_complete and not r.completed,"no save while the lock is closed")

    var ladder_peak:=0.
    var samples:=0
    var peak:=Vector2.ZERO
    var last:=Vector3.ZERO
    func sample()->void:
        if not is_instance_valid(actor) or not actor.is_inside_tree():return
        if samples>0:
            var d:Vector3=actor.global_position-last
            if actor.on_ladder and absf(d.x)<.35 and absf(d.z)<1. and actor.position.z> -4.8 and actor.position.z< -3.67:
                ladder_peak=maxf(ladder_peak,Vector2(d.x,d.z).length())
            else:peak=Vector2(maxf(peak.x,Vector2(d.x,d.z).length()),maxf(peak.y,absf(d.y)))
        last=actor.global_position
        samples+=1
    func shot(id:String,pitch:float)->void:
        if id not in ["release","swing","generator","hot","lock","portal"]:return
        if OS.get_environment("QA_SHOTS")!="1" or DisplayServer.get_name()=="headless":return
        var old:=cam.rotation.x
        await facing(0.,(old-pitch)/.0024)
        RenderingServer.render_loop_enabled=true
        for j in 3:await process_frame
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        ok(frame.save_png(out+"/"+tag+"-"+id+".png")==OK,"viewport "+id)
        print("SHOT ",id," ",actor.global_position," ",cam.rotation," ",frame.get_size())
        RenderingServer.render_loop_enabled=false
        await facing(0.,(cam.rotation.x-old)/.0024)
    func monitor_prompt(gate:bool)->void:
        var name0:="airlock" if gate else "generator"
        var p:=Vector2(actor.global_position.x,actor.global_position.z)
        var at:=Vector2(1.002,-22.027) if gate else Vector2(1.976,-17.37)
        var radius:float=1.46 if gate else 1.32
        var preview:float=1.51 if gate else 1.45
        await ticks(5)
        var wording:=action()
        ok(p.distance_to(at)>radius and p.distance_to(at)<preview,"on-foot sample inside cue-only annulus "+name0)
        await press(KEY_E)
        await ticks(6)
        var usable:bool=power.opening or power.starting
        print("ANNULUS ",name0," separation=",p.distance_to(at)," action=",usable," caption=",wording)
        ok(not usable,"stock actuation unavailable where step-up cue belongs "+name0)
        if OS.get_environment("QA_ALIGNMENT")=="1":ok(not wording.begins_with("E") and wording.contains("ближе"),"no misleading E prompt "+name0)
    func reveal_shell()->void:
        var work:=0
        for member:Node3D in current_scene.get_children().filter(func(n):return n is Node3D):
            if not member.scene_file_path in ["res://assets/service_workshop_r1.glb","res://assets/generator.glb","res://assets/locker.glb"]:continue
            if member.global_position.z> -10.2 or member.global_position.z< -18.2:continue
            var anchored:=false
            var aabb:=AABB()
            for m:MeshInstance3D in member.find_children("*","MeshInstance3D",true,false):
                var b:=m.global_transform*m.get_aabb()
                aabb=aabb.merge(b) if anchored else b
                anchored=true
                if member.scene_file_path.ends_with("workshop_r1.glb") and b.size.length()>.7:print("EQUIPMENT ",m.name," ",b)
            print("EQUIPMENT ROOT ",member.scene_file_path," ",aabb)
            work+=1
        var span:=[Vector2(-1.82,-12.30),Vector2(1.60,-13.66),Vector2(-1.18,-16.61),Vector2(.403,-16.61)]
        var shape=actor.get("standing_shape")
        var query:=PhysicsShapeQueryParameters3D.new()
        query.collision_mask=actor.collision_mask
        query.shape=shape
        query.exclude=[actor.get_rid()]
        for xy:Vector2 in span:
            query.transform=Transform3D(Basis.IDENTITY,Vector3(xy.x,1.21+.5*shape.height,xy.y))
            print("EQUIPMENT probe ",xy," intersects=",actor.get_world_3d().direct_space_state.intersect_shape(query,1).size())

    var wave:=0

    func hub_roundtrip()->void:
        if physics_frame.is_connected(sample):physics_frame.disconnect(sample)
        var service:bool=OS.get_environment("QA_STAGE")!="skip"
        ok(exits==int(service) and r.d14_complete==service and not r.completed and not r.write_failed,"route mark before expedition")
        ok(not FileAccess.file_exists(r.SERVICE_LOG),"no existing shift in fresh profile")
        var offset:=int(OS.get_environment("ROUTE_START"))
        var inventory:=int(OS.get_environment("ROUTE_STOCK"))
        var previous:=int(OS.get_environment("ROUTE_LOGS"))
        var trips:=int(OS.get_environment("ROUTE_VISITS"))
        var pending:bool=OS.get_environment("ROUTE_DUE")=="1"
        var bonuses:int=int(OS.get_environment("ROUTE_BONUS"))
        var cfg:=ConfigFile.new()
        ok(r.service_due==pending and r.service_bonuses==bonuses,"pending contract restored")
        ok(not r.completed and r.service_runs==offset and r.service_logs==previous and r.service_codes==inventory,"service history restored without granting training")
        if not await stage("h03_hub.tscn"):quit(3);return
        for n in range(offset,offset+trips):
            wave=n
            await departure(n)
            if not await stage("Sortie.tscn"):quit(4);return
            if n==0:
                ok(current_scene.guard==null,"first outing unchanged")
                ok(actor.get("rise")==null and not Input.is_physical_key_pressed(KEY_CTRL),"independent expedition player")
                input(KEY_CTRL,true)
                await ticks(15)
                ok(actor.get_script().resource_path=="res://h03_player.gd" and absf(cam.position.y-1.6)<.001 and absf(actor.get_node("Capsule").shape.height-1.72)<.001,"expedition preserved original Ctrl response")
                input(KEY_CTRL,false)
                await ticks(9)
                await outing_shot("start")
            else:ok(current_scene.guard!=null and not current_scene.guard.started,"reserve wing closed and clean")
            if not issues.is_empty():report();return
            ok(current_scene.bank.due==pending and current_scene.radar.floors.size()==(6 if pending else (4 if n>0 else 3)),"contour matches current contract")
            await shift(n)
            if not issues.is_empty():report();return
            if not await stage("h03_hub.tscn"):quit(5);return
            if pending:
                inventory+=1
                if selected("PICK",n):bonuses+=1;inventory+=1
            pending=selected("BANK",n)
            if store_key(n):
                previous+=1
                if not pending:inventory+=1
            if spend_key(n):inventory-=1
            ok(r.service_runs==n+1 and r.service_logs==previous and r.service_codes==inventory and not r.completed,"return, inventory and recovery totals")
            ok(r.service_due==pending and r.service_bonuses==bonuses,"pending receipt committed only at crossing")
            var saved:=cfg.load(r.SERVICE_LOG)
            ok(saved==OK and cfg.get_value("shifts","exits")==n+1 and cfg.get_value("shifts","recovered")==previous and cfg.get_value("shifts","codes")==inventory,"exactly one durable credit or debit")
            await ticks(38)
            print("END_TO_END service=",r.d14_complete," shifts=",r.service_runs," codes=",r.service_codes," logs=",r.service_logs," pending=",r.service_due," saves=",not r.write_failed)
            ok(r.d14_complete==service and not r.write_failed and not r.completed and exits==int(service),"same route retained after shift")
            ok(r.service_runs==n+1 and r.service_codes==inventory,"no repeat award")
            if n in [0,1,2,3]:
                ok(absf(cam.position.y-1.6)<.0001 and absf(actor.get_node("Capsule").shape.height-1.72)<.0001,"fresh standing hub actor")
                balances("after")
                await outing_shot("done")
            if not issues.is_empty():report();return
        ok(r.d14_complete==service and not r.completed,"expedition accounting cannot mark another lesson")
        report()

    func store_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_COLLECT").split(",")
    func spend_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_SPEND").split(",")

    func report()->void:
        print("RINGS primary=",totals," optional=",choices," plan_samples=",plan_samples," spans=",sections," solves=",all_solves," solve_us=",solve_time," jobs=",state)
        print("RESULT ",checks," shift assertions, issues ",issues)
        quit(0 if issues.is_empty() else 8)
    func stage(path:String)->bool:
        for i in 18000:
            await process_frame
            if r.changing:OS.delay_msec(3)
            if r.current_page=="play" and not r.changing and current_scene!=null and current_scene.scene_file_path.ends_with(path):break
            if r.current_page=="error":break
        var pass0:bool=current_scene!=null and current_scene.scene_file_path.ends_with(path) and not r.changing
        ok(pass0,"live scene "+path)
        if not pass0:return false
        await ticks(11)
        actor=current_scene.get_node("Player")
        cam=actor.get_node("Camera")
        ok(actor.is_on_floor() and root.get_camera_3d()==cam,"physical actor in "+path)
        print("ARRIVED ",current_scene.scene_file_path," ",actor.position," ",actor.rotation)
        return true
    func outing_shot(name0:String)->void:
        if name0 in ["fork","offer","deposited","bend","locker","claim","picked","briefing","gallery","panel","record","grate","reader","junction","bypass","collector","breaker","lift","back","holding","short","goal","power","gate","opening","pass"]:
            await ticks(2)
            inspect(name0)
        if OS.get_environment("QA_SHOTS")!="1" or not str(wave) in OS.get_environment("ROUTE_SHOOT").split(","):return
        if not name0 in ["front","briefing","panel","record","pass","done"]:return
        name0=str(wave)+"-"+name0
        var delta:float=0.
        if name0.ends_with("offer") or name0.ends_with("claim") or name0.ends_with("picked") or name0.ends_with("deposited"):delta=.102
        if name0.ends_with("breaker") or name0.ends_with("holding"):delta=.206
        if name0 in ["gate","pass"]:delta=.212
        if delta>0.:await facing(0.,delta/.0022)
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        print("FRAME ",name0," ",image.get_size()," ",cam.global_transform)
        ok(image.save_png(out+"/"+tag+"-"+name0+".png")==OK,"real view "+name0)
        RenderingServer.render_loop_enabled=false
        if delta>0.:await facing(0.,-delta/.0022)

    func turn(degrees:float)->void:
        await facing(deg_to_rad(degrees)/.0022,0.)
    func departure(n:int)->void:
        var link:=current_scene.get_node_or_null("ServiceLink")
        ok(link!=null and link.get("armed")==true and not link.call("at_door"),"hub marker active, distance enforced")
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"E at spawn cannot launch")
        if n==0:
            await press(KEY_M)
            ok(paused and r.current_page=="map","live hub map")
            await outing_shot("plan")
            await press(KEY_ESCAPE)
            ok(not paused and r.current_page=="play","return from hub plan")
        ok(await walk(KEY_W,2,-4.795,208),"hub spawn to expedition threshold")
        ok(link.call("at_door"),"near door facing front")
        # Compare only after the one-shot welcome banner has timed out in both views.
        await ticks(240)
        var anchor:=actor.global_transform
        var head:=cam.global_transform
        await outing_shot("front")
        input(KEY_CTRL,true)
        await ticks(15)
        ok(link.call("at_door") and link.label.visible,"exit remains offered at low height")
        ok(absf(cam.position.y-.89)<.0001 and absf(actor.get_node("Capsule").shape.height-1.04)<.0001,"eye and body down at portal")
        await outing_shot("low")
        await press(KEY_ESCAPE)
        ok(r.current_page=="pause" and paused,"pause while ducking")
        input(KEY_CTRL,false)
        await frames_for_pause(9)
        ok(absf(cam.position.y-.89)<.0001 and actor.global_transform.is_equal_approx(anchor),"paused controller does not process release")
        await press(KEY_ESCAPE)
        await ticks(15)
        ok(r.current_page=="play" and not paused and cam.global_transform.is_equal_approx(head),"stand after release while paused")
        await outing_shot("release")
        input(KEY_CTRL,true)
        await ticks(12)
        await turn(180.)
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"back to door ignored")
        await turn(-180.)
        ok(link.call("at_door") and absf(cam.position.y-.89)<.001,"facing exit while ducking")
        await press(KEY_E)
        input(KEY_CTRL,false)
        ok(r.changing or r.current_route==r.SERVICE,"dispatch by E while crouched")
    func frames_for_pause(count:int)->void:
        for step in count:await process_frame

    func step(k:Key,axis:int,pos:float,limit:int=190)->bool:
        var check0:=await walk(k,axis,pos,limit)
        ok(check0,"reached "+str(pos))
        if not check0:print("MISSED ",actor.position," ",actor.rotation)
        return check0

    func to_lock(field:Node,n:int,side:float)->bool:
        var reserve=field.get("guard")
        var slot_x:=.4+1.175*side
        var inward:Key=KEY_A if side>0. else KEY_D
        var outward:Key=KEY_D if side>0. else KEY_A
        var old_stock:int=r.service_codes
        ok(reserve.stock==old_stock and reserve.dir==side and reserve.racks.size()==2,"correct mirrored chamber and prior stock")
        await ticks(14)
        await outing_shot("grate")
        await hold(KEY_W,47)
        ok(actor.position.z> -14.15 and not reserve.started,"generator access physically barred")
        await step(KEY_S,2,-13.325)
        await step(outward,0,slot_x)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==2,"reader approached from inside")
        await outing_shot("reader")
        await press(KEY_E)
        await ticks(12)
        ok(not reserve.charging and not reserve.started and not reserve.spent,"tap never spends")
        if old_stock==0:
            await hold(KEY_E,57)
            ok(not reserve.started and not reserve.spent,"newly collected record is not a key until extraction")
        if spend_key(n):
            await hold(KEY_E,26)
            await ticks(4)
            ok(not reserve.charging and not reserve.started and reserve.held==0.,"partial E hold releases cleanly")
            input(KEY_E,true)
            await ticks(16)
            ok(reserve.charging and reserve.held>0.,"hold active")
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(32)
            ok(paused and not reserve.charging and not reserve.started,"pause resets hold without spending")
            await press(KEY_ESCAPE)
            await ticks(9)
            input(KEY_E,true)
            await ticks(14)
            await turn(side*90.)
            await ticks(49)
            input(KEY_E,false)
            ok(not reserve.started and not reserve.charging,"looking away cancels hold")
            await turn(-side*90.)
            await ticks(8)
            input(KEY_E,true)
            await ticks(19)
            await outing_shot("holding")
            await ticks(38)
            input(KEY_E,false)
            ok(reserve.started and reserve.spent and not reserve.open and reserve.paid_calls==1,"deliberate input reserves a key once")
            if not reserve.started:return false
            await outing_shot("unlock")
            await ticks(81)
            await press(KEY_E)
            ok(reserve.open and reserve.strokes==1 and reserve.free_calls==0,"paid gate opened exactly once")
            ok(r.service_codes==old_stock,"cost not committed before extraction")
            await step(inward,0,.399)
            await step(KEY_S,2,-12.561)
            await ticks(9)
            await outing_shot("short")
            return true
        await step(KEY_S,2,-12.46)
        await turn(side*90.)
        await outing_shot("entrance")
        await step(KEY_W,0,side*7.135,225)
        await outing_shot("junction")
        await hold(KEY_W,62)
        ok(absf(actor.position.x)<9.50 and absf(actor.position.x)>9.16 and not reserve.open,"direct return is barred")
        await press(KEY_E)
        ok(not reserve.started,"cannot activate through cage")
        if not issues.is_empty():return false
        await step(KEY_S,0,side*7.119)
        await turn(side*90.)
        await outing_shot("bypass")
        await step(KEY_W,2,-8.55,145)
        await turn(-side*90.)
        await outing_shot("collector")
        await step(KEY_W,0,side*12.665,144)
        if selected("PICK",n):
            await retrieve(field,side)
            if not issues.is_empty():return false
        await turn(-side*90.)
        await outing_shot("endcap")
        await step(KEY_W,2,-12.445,154)
        await turn(side*90.)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==1,"facing reserve switch via full loop")
        await outing_shot("breaker")
        await press(KEY_E)
        await press(KEY_E)
        ok(reserve.started and not reserve.spent and not reserve.open and reserve.free_calls==1,"manual release takes no code")
        if not reserve.started:return false
        await turn(-side*180.)
        await ticks(25)
        await outing_shot("lift")
        await ticks(66)
        ok(reserve.open and reserve.strokes==1 and reserve.paid_calls==0 and reserve.racks[1].position.y>3.42,"both gates fully raised")
        await outing_shot("back")
        await step(KEY_W,0,.4,292)
        await turn(side*90.)
        ok(r.service_codes==old_stock,"manual path preserves earlier keys")
        await outing_shot("main")
        return true

    func shift(n:int)->void:
        var field:=current_scene
        var power:Node3D=field.get("power")
        var req:int=field.get("required")
        var side:float=-1. if req==0 else 1.
        var flank:Key=KEY_A if req==0 else KEY_D
        var across:Key=KEY_D if req==0 else KEY_A
        ok(req==n%2 and not field.connected and not power.get("powered"),"current shift and selected line")
        if not field.get("radar") or not field.radar.good:ok(false,"layout ready");return
        if n==0:
            await press(KEY_M)
            ok(not paused and not field.radar.visible and r.current_page=="play","M hides radar without pausing")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(paused and not field.radar.visible and r.current_page=="pause","M in pause ignored")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(not paused and field.radar.visible and not r.changing,"M restores solely mission radar")
        await outing_shot("briefing")
        await press(KEY_F)
        ok(field.headlamp.visible,"F on")
        await step(KEY_W,2,-3.52)
        await step(flank,0,side*3.67)
        await outing_shot("gallery")
        await step(KEY_W,2,-8.27)
        await turn(side*90.)
        await step(KEY_W,0,side*4.151)
        ok(field.call("_near_panel")==req,"approached primary line")
        await outing_shot("panel")
        await press(KEY_E)
        await press(KEY_E)
        ok(field.connected and field.switch_count==1,"line activated exactly once")
        if not field.connected:return
        await turn(-side*90.)
        await step(KEY_W,2,-12.49)
        if store_key(n):
            await step(across,0,-side*3.914)
            await step(KEY_S,2,-8.318)
            await turn(-side*90.)
            ok(field.call("_near_panel")==1-req,"crossed the return arm to auxiliary panel")
            await press(KEY_E)
            await ticks(4)
            ok(field.get("cache_active")==true,"physically collected the optional archive")
            await outing_shot("record")
            await press(KEY_ESCAPE)
            var lock:float=field.get("remaining")
            await ticks(55)
            ok(r.current_page=="pause" and paused and absf(field.get("remaining")-lock)<.01,"paused reserve timer stays fixed")
            await press(KEY_ESCAPE)
            await ticks(9)
            ok(not paused and field.get("remaining")<lock-.075,"resume timer")
            await turn(side*90.)
            await step(KEY_W,2,-12.49)
        await step(KEY_A if actor.position.x>.404 else KEY_D,0,.404)
        if n>0 and not await to_lock(field,n,side):
            ok(false,"reserve test interrupted");return
        if not issues.is_empty():return
        await outing_shot("goal")
        await step(KEY_W,2,-14.83)
        await outing_shot("machine")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        await ticks(9)
        await outing_shot("switch")
        await press(KEY_E)
        ok(power.get("starting")==true and not power.get("powered"),"generator spins up")
        await ticks(84)
        ok(power.get("powered") and power.get("activation_count")==1,"original generator hot")
        await outing_shot("power")
        if not power.get("powered"):return
        await turn(-90.)
        await step(KEY_A,0,.346)
        await step(KEY_W,2,-20.144)
        if selected("BANK",n):
            await deposit(field,n)
            if not issues.is_empty():return
        await step(KEY_D,0,.736)
        await step(KEY_W,2,-21.41)
        await outing_shot("gate")
        await press(KEY_E)
        ok(power.get("opening") and not power.get("opened"),"E starts real airlock")
        await ticks(29)
        await outing_shot("opening")
        await ticks(60)
        ok(power.get("opened") and power.get("barrier").disabled,"airlock travel before clearance")
        await step(KEY_A,0,.01)
        await outing_shot("pass")
        input(KEY_W,true)
        for i in 64:
            await physics_frame
            if not is_instance_valid(actor) or r.changing:break
        input(KEY_W,false)
        ok(r.changing or r.current_route==r.HUB,"physically crossed airlock to end trip")
    var totals:=0
    var plan_samples:=0
    var sections:=0
    var all_solves:=0
    var solve_time:=0
    var choices:=0
    var state:Dictionary={}

    func verify_path(route:PackedVector2Array,position:Vector3,dest:Vector2,sidepath:=false)->bool:
        if route.size()==0:
            print("PATH EMPTY ",wave," player=",position," goal=",dest)
            return false
        var origin:=Vector2(position.x,position.z)
        if route[0].distance_to(origin)>1.065 or route[-1].distance_to(dest)>.452:
            print("PATH DISPLACED ",route[0],origin,route[-1],dest)
            return false
        var physics:=actor.get_world_3d().direct_space_state
        var sensor:=PhysicsShapeQueryParameters3D.new()
        var body:=actor.get_node("Capsule") as CollisionShape3D
        sensor.shape=body.shape
        sensor.exclude=[actor.get_rid()]
        sensor.collision_mask=actor.collision_mask
        var support:=PhysicsRayQueryParameters3D.new()
        support.exclude=[actor.get_rid()]
        support.collision_mask=actor.collision_mask
        var length:=0.
        for i in route.size():
            var spot:=route[i]
            var point:=Vector3(spot.x,1.195,spot.y)
            support.from=point+Vector3.UP*.07
            support.to=point-Vector3.UP*.11
            var floor_hit:=physics.intersect_ray(support)
            if not floor_hit or absf(floor_hit.position.y-point.y)>.025:
                print("NO FLOOR ",point, " ",floor_hit)
                return false
            sensor.transform=Transform3D(Basis(),point+body.position+Vector3.UP*.022)
            sensor.motion=Vector3.ZERO
            var contacts:=physics.intersect_shape(sensor,1)
            if contacts:
                print("TOUCH ",point," ",contacts[0].collider.get_path())
                return false
            if i+1<route.size():
                var v:=route[i+1]-route[i]
                if v.length()>.211:return false
                length+=v.length()
                sensor.motion=Vector3(v.x,0.,v.y)
                var hit:=physics.cast_motion(sensor)
                if hit.size()!=2 or hit[0]<.999:
                    print("PATH OBSTRUCTED ",point," ",v," ",hit)
                    return false
                sections+=1
            plan_samples+=1
        print("TRACE ",wave," ",("OPTION" if sidepath else "PRIMARY")," ",route.size()," start ",route[0]," end ",route[-1]," metres ","%.3f"%length)
        return true

    func inspect(point:String)->void:
        var field=current_scene
        var radar=field.radar
        var reserve=field.guard
        var power=field.power
        var pos:=actor.global_position
        var body:=actor.get_node("Capsule") as CollisionShape3D
        var mask:=0
        var main_blocked:=false
        if reserve!=null:
            var i:=0
            for gate in reserve.racks:
                var shape:=gate.get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not reserve.open or low<1.195+body.shape.height+.02:
                    mask|=1<<i
                    main_blocked=true
                i+=1
        if not power.barrier.disabled or not power.opened:mask|=1<<(0 if reserve==null else 2)
        var expect:="line"
        if field.connected:
            if main_blocked:expect="lifting" if reserve.started else "switch"
            elif not power.powered:expect="power"
            elif mask!=0:expect="lever"
            else:expect="exit"
        var parcel:bool=field.bank.due and not field.bank.picked and field.connected and pos.z> -15.2 and expect!="lifting"
        var reader:bool=bool(reserve!=null and reserve.stock>0 and expect=="switch")
        var mail:bool=field.bank.can_bank() and not field.bank.sealed
        var other:bool=reader or parcel or mail
        if parcel and (not reader or absf(pos.x)>5.05):ok(radar.aside=="Тайник +2",point+" route reaches pending locker")
        if mail:ok(radar.aside=="В тайник",point+" deposit route available before choice")
        var ahead:=-cam.global_basis.z
        var delta:Vector2=radar.screen(Vector2(pos.x,pos.z))-radar.screen(radar.source)
        print("SCOPE ",wave," ",point," ",radar.job," mask=",radar.locked," expected=",mask," live=",radar.source," hud=",radar.get_global_rect()," drift=",delta.length())
        ok(radar.good and radar.visible and radar.active and radar.job==expect and radar.locked==mask,point+" state and blockers")
        ok(delta.length()<1.65 and radar.heading.dot(Vector2(ahead.x,ahead.z).normalized())>.997,point+" movement and facing")
        ok(radar.get_global_rect().position.x>0. and root.size.x-radar.get_global_rect().end.x>=10. and radar.get_global_rect().end.y<root.size.y-65.,point+" unobstructed right inset")
        if reserve:ok(not radar.get_global_rect().intersects(field.code_plate.get_global_rect()),point+" top status stays clear")
        if expect=="lifting":
            ok(radar.route.is_empty() and radar.shortcut.is_empty(),point+" no line through moving bars")
        else:
            ok(verify_path(radar.route,pos,radar.finish),point+" physical chain")
            totals+=1
        if other:
            ok(verify_path(radar.shortcut,pos,radar.marker,true),point+" optional path")
            choices+=1
        else:ok(radar.shortcut.is_empty(),point+" no phantom code lane")
        state[expect]=1
        if point=="grate" or point=="junction":
            var crossed:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y> -9.36:crossed=true
            ok(crossed,point+" detour behind core")
        if point=="back":
            var came_back:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y< -11.6:came_back=true
            ok(came_back,point+" newly open return aisle")
        if point=="pass":
            all_solves+=radar.solves
            solve_time+=radar.path_cost_us
            print("MEASURE ",wave," ",radar.solves," solves in ",radar.path_cost_us," usec")

    func selected(kind:String,n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_"+kind).split(",")

    func deposit(field:Node,n:int)->void:
        var bank=field.bank
        var stats:=Vector3i(r.service_runs,r.service_logs,r.service_codes)
        var initial:bool=r.service_due
        await ticks(4)
        ok(bank.can_bank() and not bank.sealed,"record alive near physical deposit")
        if not bank.can_bank():return
        await outing_shot("fork")
        await turn(-90.)
        await step(KEY_W,0,-.496)
        await ticks(6)
        var note:String=bank.hint(actor.position,-actor.global_basis.z)
        print("OFFER ",note," / remaining=",field.remaining)
        ok(field.objective.text==note,"the displayed choice is not covered by an old activation message")
        ok("сейчас" in note and "+1" in note and "+2" in note and "обход" in note and "следующей смене" in note,"both outcomes visible before action")
        await outing_shot("offer")
        if n==0 or selected("EXHAUSTIVE",n):
            await press(KEY_E)
            await ticks(4)
            ok(not bank.sealed and not bank.holding and bank.deposits==0,"short tap leaves the record in hand")
            input(KEY_E,true)
            await ticks(14)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(12)
            ok(paused and not bank.sealed and not bank.holding,"pause aborts uncommitted hold")
            await press(KEY_ESCAPE)
            await ticks(6)
            input(KEY_E,true)
            await ticks(14)
            await turn(90.)
            await ticks(40)
            input(KEY_E,false)
            ok(not bank.sealed and bank.deposits==0,"turn away before confirming protects record")
            await turn(-90.)
        input(KEY_E,true)
        await ticks(43)
        var left:float=field.remaining
        await ticks(27)
        input(KEY_E,false)
        ok(bank.sealed and bank.deposits==1 and left>0. and absf(field.remaining-left)<.001,"single deposit protects remaining time")
        if n==0 or selected("EXHAUSTIVE",n):
            await hold(KEY_E,41)
            await ticks(8)
            ok(not bank.sealed and bank.returns==1 and field.remaining<left and field.remaining>left-.41,"undo returns the timed record without resetting time")
            await hold(KEY_E,43)
            ok(bank.sealed and bank.deposits==2 and bank.returns==1,"sealed again exactly once")
        ok(Vector3i(r.service_runs,r.service_logs,r.service_codes)==stats and r.service_due==initial,"deposit does not change profile before crossing")
        await outing_shot("deposited")
        await turn(90.)

    func retrieve(field:Node,side:float)->void:
        var bank=field.bank
        ok(bank.due and not bank.picked and field.radar.floors.size()==6,"two physical side-aisle slabs exist only when due")
        var start:=actor.global_position
        var count:int=r.service_codes
        var distance:=0.
        await outing_shot("bend")
        if not await step(KEY_W,0,17.737*side,155):return
        distance+=actor.global_position.distance_to(start)
        var corner:=actor.global_position
        await turn(side*90.)
        await outing_shot("locker")
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"cannot claim from beyond reach")
        if not await step(KEY_W,2,-5.225,105):return
        distance+=actor.global_position.distance_to(corner)
        await turn(180.)
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"must face locker")
        await turn(-180.)
        await ticks(5)
        ok(bank._port(actor.position,-actor.global_basis.z)==2,"reached the physical locker")
        await outing_shot("claim")
        await press(KEY_E)
        await ticks(5)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"pickup remains provisional")
        await outing_shot("picked")
        await press(KEY_E)
        await ticks(7)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"second activation grants nothing")
        await turn(side*180.)
        var outbound:=actor.global_position
        if not await step(KEY_W,2,-8.519,115):return
        distance+=outbound.distance_to(actor.global_position)
        var after_turn:=actor.global_position
        await turn(-side*90.)
        if not await step(KEY_W,0,side*12.698,150):return
        await turn(side*180.)
        await ticks(4)
        distance+=actor.global_position.distance_to(after_turn)
        print("DETOUR input length along two axes ",distance," side=",side," end=",actor.global_position)
        ok(distance>15.85 and actor.global_position.distance_to(start)<.165 and actor.is_on_floor(),"physical extra out-and-back with a real bend, no warp")
    func balances(mark:String)->void:
        var garage=current_scene.get("garage")
        if not is_instance_valid(garage):return
        for s in garage.get("stations"):
            if s.get_meta("card",false):
                print("CARD_BALANCE ",mark," available=",garage.get("wallet")," wall=",s.get_meta("section")," pos=",s.global_position," index=",s.get_meta("active_index")," price=",s.get_meta("price"))
    func active_hub()->void:
        ok(r.current_page=="main" and r.selected=="slots","Play active")
        if r.display.current=="en":ok((r.console_face._captions[0] if r._console_on() else r.rows[0].heading)=="Resume","menu language retained after service lesson")
        await press(KEY_RIGHT)
        ok(r.selected=="saves","dedicated save-slot control is keyboard reachable")
        await press(KEY_ENTER)
        ok(r.current_page=="slots" and r.selected=="slot%d"%r.profiles.active,"remembered selection")
        await press(KEY_ENTER)
        ok(r.current_page=="profile" and r.selected=="begin_hub","continue after completed run")
        await press(KEY_ENTER)


    func sight(id:String)->void:
        var task:Label=current_scene.get("objective")
        print("TAKE ",id," ",actor.global_position," vel=",actor.velocity," hud=",task.text," ground=",actor.is_on_floor()," flash=",actor.flash_on)
        if OS.get_environment("QA_SHOTS")!="1" or id not in ["05-airborne"]:return
        RenderingServer.render_loop_enabled=true
        await RenderingServer.frame_post_draw
        var img:=root.get_texture().get_image()
        var dest:=out+"/"+id+".png"
        ok(not FileAccess.file_exists(dest) and img.save_png(dest)==OK,"view "+id)
        print("FRAME ",id," camera=",cam.global_transform," action=",task.text)
        RenderingServer.render_loop_enabled=false
    func via_gap()->void:
        ok(await walk(KEY_W,2,2.14),"reach first prompt")
        await facing(0.,.47/.0024)
        await ticks(46)
        await sight("01-approach")
        if not actor.flash_on:await press(KEY_F)
        await ticks(8)
        await sight("02-approach-f")
        ok(await walk(KEY_W,2,.86,68),"reach warning")
        await ticks(4)
        await sight("03-edge")
        ok(await walk(KEY_W,2,.34,34),"step to takeoff")
        await ticks(5)
        await sight("04-leap")
        input(KEY_W,true)
        input(KEY_SPACE,true)
        await ticks(5)
        input(KEY_SPACE,false)
        await ticks(10)
        var apex:=actor.global_position
        await sight("05-airborne")
        ok(apex.y>.49 and not actor.is_on_floor(),"in flight under W and Space")
        for i in 54:
            await physics_frame
            if actor.is_on_floor() and actor.global_position.z< -.9:break
        input(KEY_W,false)
        await ticks(5)
        await sight("06-landing")
        ok(actor.falls==0 and actor.is_on_floor() and actor.position.z< -1.09,"landed past the hole")
        await facing(0.,cam.rotation.x/.0024)
        ok(await walk(KEY_W,2,-2.07,52),"continue past pit")
        ok(await walk(KEY_D,0,.79,36),"approach the right stair by hand")
        ok(await walk(KEY_W,2,-2.88,60),"reach base after a jump")
        await ticks(9)


    func check_bay_shell()->void:
        var s:=actor.get_world_3d().direct_space_state
        var down:=PhysicsRayQueryParameters3D.new()
        down.exclude=[actor.get_rid()]
        down.collision_mask=actor.collision_mask
        var capsule:=PhysicsShapeQueryParameters3D.new()
        capsule.exclude=[actor.get_rid()]
        capsule.collision_mask=actor.collision_mask
        capsule.shape=actor.get("standing_shape")
        var misses:=0
        var outside:=0
        for iz in 44:
            for ix in 89:
                var p:=Vector3(-6.68+float(ix)*.1,1.28,-14.561-float(iz)*.1)
                down.from=p
                down.to=p-Vector3(0,.191,0)
                var h:=s.intersect_ray(down)
                if h.is_empty() or absf(h.position.y-1.195)>.002:misses+=1
        for y in [1.355,2.417,3.373]:
            for i in 43:
                var x:float=-2.355-.1*i
                for dir in [-1.,1.]:
                    down.from=Vector3(x,y,-16.77+dir*1.248)
                    down.to=down.from+Vector3(0.,0.,dir*2.)
                    if s.intersect_ray(down).is_empty():outside+=1
                down.from=Vector3(-5.1,y,-14.63-.10*i)
                down.to=down.from+Vector3(-2.,0.,0.)
                if s.intersect_ray(down).is_empty():outside+=1
        var hits:=0
        for z in [-18.373,-15.20]:
            for i in 66:
                var at:=Vector3(-6.06+.073*i,2.06,z)
                capsule.transform=Transform3D(Basis.IDENTITY,at)
                if not s.intersect_shape(capsule,1).is_empty():hits+=1
        print("PROJECTED deck=3916 misses=",misses," perimeter=387 escapes=",outside," corridors=132 blocked=",hits)
        ok(misses==0 and outside==0 and hits==0,"all slab, boundary and standing sweep controls")
    func check_mask(state:int,changes:int,solved:bool)->void:
        var bay=link.bay
        var status:=str(bay.signals[0].text," ",bay.signals[1].text)
        print("CIRCUIT ",status," flips=",bay.turns," live=",power.activation_count," at ",actor.global_position," prompt=",action())
        ok(bay.on==state and bay.turns==changes and bay.is_ready()==solved and bay.latched==(1 if solved else 0),"real selector state "+str(state))
        for i in 2:
            var live:=bool(state&(1<<i))
            ok(bay.signals[i].text.ends_with("ВКЛ" if live else "ВЫКЛ") and (bay.lamps[i].emission_energy_multiplier>.4)==live,"readout "+str(i)+" and light agree")
        ok(not power.starting and not power.powered and power.activation_count==0 and power.finish_count==0 and not power.opened and not power.barrier.disabled and not r.d14_complete and not r.completed and not link.escaped,"no charge or progression before stock starter")
    func blocked_start()->void:
        ok(await walk(KEY_W,2,-17.366,109),"approach native generator before circuit")
        ok(await walk(KEY_D,0,1.12,32),"normal right-side reach before circuit")
        await facing(PI/.0048,0.)
        await ticks(5)
        ok(power.call("in_reach",actor.global_position,-actor.global_basis.z,Vector3(1.976,2.49,-17.37),1.32) and not action().begins_with("E"),"within stock use radius; no misleading start action")
        await press(KEY_E)
        await ticks(5)
        ok(not power.starting and not power.powered and power.activation_count==0 and action().contains("Щит"),"start rejected while one lamp remains out")
        await shot("reject",-.22)
        await facing(-PI/.0048,0.)
        ok(await walk(KEY_A,0,.413,45),"back to open aisle")
        ok(await walk(KEY_S,2,-16.599,45),"repeatable west sightline")
    func circuit_course(extra:bool)->void:
        var bay=link.get_node_or_null("GeneratorCircuit")
        ok(bay!=null and link.bay==bay and link.phase==4,"D14 preflight passed and attached once")
        if not bay:quit(27);return
        check_mask(2,0,false)
        check_bay_shell()
        var reverse:=OS.get_environment("QA_TURN")=="reverse"
        var first:=1 if reverse else 0
        var other:=1-first
        var initial:=0 if reverse else 1
        var z1:float=bay.PANEL_Z[first]
        var z2:float=bay.PANEL_Z[other]
        var first_lane:float=-18.377 if reverse else -15.208
        var second_lane:float=-15.208 if reverse else -18.377
        var transitions:=0
        if extra:await blocked_start()
        else:ok(await walk(KEY_W,2,-16.599,108),"turn into the left bay")
        await facing(-PI/.0048,0.)
        await ticks(3)
        await shot("island",-.16)
        if extra:
            await hold(KEY_W,83)
            var x0:=actor.global_position.x
            input(KEY_CTRL,true)
            await hold(KEY_W,20)
            input(KEY_CTRL,false)
            await ticks(19)
            input(KEY_SPACE,true)
            await hold(KEY_W,22)
            input(KEY_SPACE,false)
            await ticks(39)
            print("BUMP at ",x0," after jump/crouch ",actor.global_position)
            ok(x0< -1.59 and x0> -1.649 and actor.position.x> -1.655 and actor.is_on_floor() and not actor.crouched,"solid body when walking, ducking and jumping")
            ok(await walk(KEY_S,0,-1.12,38),"clear machine before turning")
        else:ok(await walk(KEY_W,0,-1.12,59),"leave D14 leaf and keep rig clear")
        ok(await walk(KEY_D if reverse else KEY_A,2,first_lane,66),"walk around first side of island")
        await shot("opening",-.14)
        ok(await walk(KEY_W,0,-4.338,116),"actual outer lane on foot")
        ok(await walk(KEY_A if reverse else KEY_D,2,-16.735,62),"central station viewpoint")
        var eye:=cam.global_transform
        await shot("station",-.05)
        await press(KEY_E)
        await ticks(6)
        ok(bay.turns==0 and not action().begins_with("E"),"no use from behind unlit remote side")
        ok(await walk(KEY_D if reverse else KEY_A,2,z1,46),"select first channel")
        ok(await walk(KEY_W,0,-5.601,44),"approach first lever")
        await ticks(6)
        ok(action().begins_with("E"),"first usable prompt")
        await shot("one",-.145)
        if extra:
            await facing(2.*PI/.0048,0.)
            await ticks(6)
            await press(KEY_E)
            ok(bay.turns==0 and not action().begins_with("E"),"no lever use while facing away")
            await facing(-2.*PI/.0048,0.)
            await ticks(4)
            await hold(KEY_E,77)
            await ticks(4)
            transitions+=1
            check_mask(initial,transitions,false)
            await press(KEY_ESCAPE)
            await ticks(12)
            await press(KEY_E)
            await ticks(32)
            ok(paused and bay.turns==1 and power.activation_count==0,"pause blocks E; a held tap was one transition")
            await press(KEY_ESCAPE)
            await ticks(9)
            ok(not paused and r.current_page=="play","resume in the same bay")
            await press(KEY_E)
            await ticks(15)
            transitions+=1
            check_mask(2,transitions,false)
        await press(KEY_E)
        await ticks(15)
        transitions+=1
        check_mask(initial,transitions,false)
        ok(absf(bay.levers[first].rotation.z-.51)<.008 and absf(bay.levers[other].rotation.z+.24)<.008,"only first physical lever has moved")
        ok(await walk(KEY_D if not reverse else KEY_A,2,z2,89),"walk whole span to second switch")
        await ticks(5)
        ok(action().begins_with("E"),"second usable prompt")
        await press(KEY_E)
        await ticks(15)
        transitions+=1
        check_mask(3,transitions,true)
        ok(absf(bay.levers[other].rotation.z-.51)<.008,"other lever has moved")
        await press(KEY_E)
        await ticks(5)
        check_mask(3,transitions,true)
        ok(not action().begins_with("E") and action().contains("щит"),"ready circuit refers to separate actual switch")
        ok(await walk(KEY_S,0,eye.origin.x-.016,49),"back to gallery")
        ok(await walk(KEY_A if not reverse else KEY_D,2,eye.origin.z+(-.016 if not reverse else .016),57),"both lit viewpoint")
        await ticks(3)
        print("MATCH ",eye," vs ",cam.global_transform," offset=",eye.origin.distance_to(cam.global_position))
        ok(eye.origin.distance_to(cam.global_position)<.003 and cam.global_basis.is_equal_approx(eye.basis),"lights compared from same camera by walking")
        await shot("confirmed",-.05)
        ok(await walk(KEY_D if not reverse else KEY_A,2,second_lane,63),"take the other side back")
        await facing(2.*PI/.0048,0.)
        await shot("back",-.189)
        ok(await walk(KEY_W,0,-1.072,117),"back through other aisle")
        await facing(-PI/.0048,0.)
        if not reverse:
            ok(await walk(KEY_D,0,.421,61),"leave northern lane")
        else:
            ok(await walk(KEY_W,2,-16.641,60),"step around D14 leaf")
            ok(await walk(KEY_D,0,.421,61),"leave southern lane")
        if actor.global_position.z< -17.45:ok(await walk(KEY_S,2,-16.639,62),"resume native approach")
        ok(actor.is_on_floor() and actor.falls==0 and not bay.is_queued_for_deletion() and bay.turns==transitions,"no teleport, escape or automatic power")
        if not issues.is_empty():quit(24);return


class Standard:
    extends RefCounted
    var host:SceneTree
    func _init(tree:SceneTree)->void:host=tree
    var root:Window:
        get:return host.root
    var current_scene:Node:
        get:return host.current_scene
    var paused:bool:
        get:return host.paused
    var physics_frame:Signal:
        get:return host.physics_frame
    var process_frame:Signal:
        get:return host.process_frame
    func quit(code:=0)->void:
        if code!=0:host.quit(code)
    func change_scene_to_file(path:String)->Error:return host.change_scene_to_file(path)

    ## Independent input checks for the reserve wing. Exercise a real avatar; never set transforms, balances or game timers.
    var r
    var actor:CharacterBody3D
    var cam:Camera3D
    var event
    var out:=""
    var tag:=""
    var issues:Array[String]=[]
    var checks:=0
    func ok(test:bool,label:String)->void:
        checks+=1
        print("OK " if test else "FAIL ",label)
        if not test:issues.append(label)
    func input(k:Key,down:bool)->void:
        var e:=InputEventKey.new()
        e.keycode=k;e.physical_keycode=k;e.pressed=down
        if k!=KEY_CTRL:e.ctrl_pressed=Input.is_physical_key_pressed(KEY_CTRL)
        Input.parse_input_event(e)
        Input.flush_buffered_events()
    func press(k:Key)->void:
        input(k,true)
        await process_frame
        input(k,false)
        await process_frame
    func walk(k:Key,axis:int,until:float,budget:=160)->bool:
        var start:=actor.global_position
        var signum:=signf(until-start[axis])
        var count:=0
        input(k,true)
        for i in budget:
            await physics_frame
            count+=1
            if (until-actor.global_position[axis])*signum<=0.:break
        input(k,false)
        await physics_frame
        var finish:=actor.global_position
        print("WALK ",OS.get_keycode_string(k)," ",start," -> ",finish," frames=",count)
        return absf(finish[axis]-until)<.085
    func hold(k:Key,count:int)->void:
        input(k,true)
        for i in count:await physics_frame
        input(k,false)
        await physics_frame
    func ticks(n:int)->void:
        for i in n:await physics_frame
    func click(key:String, shift:float=0.) -> void:
        if r.current_page=="main" and r._console_on():
            var choice:=key
            if key=="slots":choice="saves"
            for i in 5:
                if r.selected==choice:
                    await press(KEY_ENTER)
                    return
                await press(KEY_RIGHT)
            ok(false,"missing C2 action "+key)
            return
        if r._console_on():
            for i in (r.rows.size()+1):
                if r.selected==key:
                    await press(KEY_ENTER)
                    return
                await press(KEY_DOWN)
            ok(false,"missing C2 modal action "+key)
            return
        var b:Button=null
        for item in r.rows:
            if item.name==key: b=item
        if b==null: return
        var pos:Vector2=b.get_global_rect().get_center()+Vector2(shift,0)
        var motion:=InputEventMouseMotion.new()
        motion.position=pos
        motion.global_position=pos
        Input.parse_input_event(motion)
        await process_frame
        for state in [true,false]:
            var e:=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=state
            e.position=pos
            e.global_position=pos
            Input.parse_input_event(e)
            await process_frame
        await process_frame
    func facing(dx:float,dy:float)->void:
        var mouse:=InputEventMouseMotion.new()
        mouse.relative=Vector2(dx,dy)
        mouse.screen_relative=mouse.relative
        Input.parse_input_event(mouse)
        Input.flush_buffered_events()
        await process_frame
        await physics_frame
    var wave:=0

    var booth:Marker3D
    func leave()->void:
        await press(KEY_ESCAPE)
        await ticks(2)
        ok(paused and r.current_page=="pause","pause")
        await click("deck")
        await ticks(3)
        ok(r.current_page=="leave","confirmation")
        await click("leave")
        for i in 100:
            await process_frame
            if r.current_page=="main" and not r.changing:break
        ok(not paused and r.current_page=="main","normal return")
    func still(label:String)->void:
        if OS.get_environment("QA_SHOTS")!="1":return
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        ok(frame.save_png(out+"/"+tag+"-"+label+".png")==OK,"viewport "+label)
        print("VIEW ",label," ",actor.global_position," ",cam.global_transform)
        RenderingServer.render_loop_enabled=false
    func booth_walk()->void:
        ok(await walk(KEY_W,2,-.41,83),"walk to rewards corridor")
        ok(await walk(KEY_D,0,3.04,95),"turn east")
        await turn(90.)
        print("BOOTH player=",actor.global_position," view=",-cam.global_basis.z," distance=",cam.global_position.distance_to(booth.global_position))

    func check_booth()->bool:
        if not await stage("h03_hub.tscn"):return false
        booth=current_scene.get_node("Shell").markers.get("rewards") as Marker3D
        var window=current_scene.get_node_or_null("ShiftRewards")
        ok(is_instance_valid(window) and window.ready_now and not window.at_hatch(),"reward reader only at its physical hatch")
        if window==null:return false
        print("XP ",r.service_runs," earnings=",r.earnings.wallet(r.service_runs)," tier=",r.earnings.tier," stock=",r.service_codes," banner=",window.banner.text," garage=",current_scene.garage.wallet)
        ok(current_scene.garage.wallet==8000,"stock demo value unchanged and separate")
        return issues.is_empty()
    func verify_ui()->void:
        var counter=current_scene.get_node("ShiftRewards")
        ok(counter.at_hatch() and counter.pane.visible and not counter.banner.visible,"offer visible only when looking at hatch")
        for label in [counter.stock,counter.detail,counter.caption,counter.action]:
            var size0:Vector2=label.get_minimum_size()
            var width:float=counter.pane.size.x-16.-label.position.x
            print("OFFER ",label.text," ",size0," / ",width)
            ok(size0.x<=width+1. and label.get_global_rect().end.y<counter.pane.get_global_rect().end.y,"label within receipt")
    func retreat()->void:
        await turn(-90.)
        ok(await walk(KEY_A,0,.02,75),"return to centre")
        ok(await walk(KEY_S,2,2.956,92),"return to spawn")
    var active_ticks:=0
    var measuring:=false
    func watch()->void:
        if measuring and not paused:active_ticks+=1
    var mode:=""
    var previous_digest:=""
    var traveled:=false
    func snapshot(expected:int,expected_tier:int,expected_logs:int,expected_codes:int,due:bool,bonuses:int)->void:
        var item=ConfigFile.new()
        var amount:int=25*expected-[0,25,75,150][expected_tier]
        var read_status:=item.load(r.SERVICE_LOG)
        ok(read_status==OK and r.service_runs==expected and r.service_logs==expected_logs and r.service_codes==expected_codes,"exact live earnings and progress")
        ok(r.service_due==due and r.service_bonuses==bonuses and r.d14_complete and not r.completed,"old contract and tutorial preserved")
        ok(not r.earnings.blocked and r.earnings.tier==expected_tier and r.earnings.wallet(expected)==amount and r.earnings.seconds()==[26,38,46,50][expected_tier],"progress and earned-only wallet")
        ok(item.get_value("shifts","exits",-1)==expected and item.get_value("shifts","recovered",-1)==expected_logs and item.get_value("shifts","codes",-1)==expected_codes,"correct exits, records and codes on disk")
        ok(item.get_value("dispatch","buffer",0)==expected_tier and item.get_value("shifts","due",false)==due and item.get_value("shifts","bonuses",0)==bonuses,"tier and pending state on disk")
        print("CHECKPOINT ",mode," exits=",r.service_runs," recovered=",r.service_logs," codes=",r.service_codes," due=",r.service_due," bonuses=",r.service_bonuses," XP=",amount," tier=",r.earnings.tier," time=",r.earnings.seconds()," sha=",FileAccess.get_sha256(r.SERVICE_LOG))
    func store_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_COLLECT").split(",")
    func spend_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_SPEND").split(",")

    func report()->void:
        print("RINGS primary=",totals," optional=",choices," samples=",samples," spans=",sections," solves=",all_solves," solve_us=",solve_time," jobs=",state)
        print("RESULT ",checks," shift assertions, issues ",issues)
        quit(0 if issues.is_empty() else 8)
    func stage(path:String)->bool:
        for i in 18000:
            await process_frame
            if r.changing:OS.delay_msec(3)
            if r.current_page=="play" and not r.changing and current_scene!=null and current_scene.scene_file_path.ends_with(path):break
            if r.current_page=="error":break
        var pass0:bool=current_scene!=null and current_scene.scene_file_path.ends_with(path) and not r.changing
        ok(pass0,"live scene "+path)
        if not pass0:return false
        await ticks(11)
        actor=current_scene.get_node("Player")
        cam=actor.get_node("Camera")
        ok(actor.is_on_floor() and root.get_camera_3d()==cam,"physical actor in "+path)
        print("ARRIVED ",current_scene.scene_file_path," ",actor.position," ",actor.rotation)
        return true
    func shot(name0:String)->void:
        await host.call("encounter",wave,name0)
        if name0 in ["fork","offer","deposited","bend","locker","claim","picked","briefing","gallery","panel","record","grate","reader","junction","bypass","collector","breaker","lift","back","holding","short","goal","power","gate","opening","pass"]:
            await ticks(2)
            inspect(name0)
        if OS.get_environment("QA_SHOTS")!="1" or not str(wave) in OS.get_environment("ROUTE_SHOOT").split(","):return
        if not name0 in ["record","claim","pass"]:return
        name0=str(wave)+"-"+name0
        var delta:float=0.
        if name0.ends_with("offer") or name0.ends_with("claim") or name0.ends_with("picked") or name0.ends_with("deposited"):delta=.102
        if name0.ends_with("breaker") or name0.ends_with("holding"):delta=.206
        if name0.ends_with("gate") or name0.ends_with("pass"):delta=.212
        if delta>0.:await facing(0.,delta/.0022)
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        print("FRAME ",name0," ",image.get_size()," ",cam.global_transform)
        ok(image.save_png(out+"/"+tag+"-"+name0+".png")==OK,"real view "+name0)
        RenderingServer.render_loop_enabled=false
        if delta>0.:await facing(0.,-delta/.0022)

    func turn(degrees:float)->void:
        await facing(deg_to_rad(degrees)/.0022,0.)
    func departure(n:int)->void:
        var link:=current_scene.get_node_or_null("ServiceLink")
        ok(link!=null and link.get("armed")==true and not link.call("at_door"),"hub marker active, distance enforced")
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"E at spawn cannot launch")
        if n==0:
            await press(KEY_M)
            ok(paused and r.current_page=="map","live hub map")
            await shot("plan")
            await press(KEY_ESCAPE)
            ok(not paused and r.current_page=="play","return from hub plan")
        ok(await walk(KEY_W,2,-4.795,208),"hub spawn to expedition threshold")
        ok(link.call("at_door"),"near door facing front")
        # Compare only after the one-shot welcome banner has timed out in both views.
        await ticks(240)
        var anchor:=actor.global_transform
        var head:=cam.global_transform
        await shot("front")
        input(KEY_CTRL,true)
        await ticks(15)
        ok(link.call("at_door") and link.label.visible,"exit remains offered at low height")
        ok(absf(cam.position.y-.89)<.0001 and absf(actor.get_node("Capsule").shape.height-1.04)<.0001,"eye and body down at portal")
        await shot("low")
        await press(KEY_ESCAPE)
        ok(r.current_page=="pause" and paused,"pause while ducking")
        input(KEY_CTRL,false)
        await frames_for_pause(9)
        ok(absf(cam.position.y-.89)<.0001 and actor.global_transform.is_equal_approx(anchor),"paused controller does not process release")
        await press(KEY_ESCAPE)
        await ticks(15)
        ok(r.current_page=="play" and not paused and cam.global_transform.is_equal_approx(head),"stand after release while paused")
        await shot("release")
        input(KEY_CTRL,true)
        await ticks(12)
        await turn(180.)
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"back to door ignored")
        await turn(-180.)
        ok(link.call("at_door") and absf(cam.position.y-.89)<.001,"facing exit while ducking")
        await press(KEY_E)
        input(KEY_CTRL,false)
        ok(r.changing or r.current_route==r.SERVICE,"dispatch by E while crouched")
    func frames_for_pause(count:int)->void:
        for step in count:await process_frame

    func step(k:Key,axis:int,pos:float,limit:int=190)->bool:
        var check0:=await walk(k,axis,pos,limit)
        ok(check0,"reached "+str(pos))
        if not check0:print("MISSED ",actor.position," ",actor.rotation)
        return check0

    func to_lock(field:Node,n:int,side:float)->bool:
        var reserve=field.get("guard")
        var slot_x:=.4+1.175*side
        var inward:Key=KEY_A if side>0. else KEY_D
        var outward:Key=KEY_D if side>0. else KEY_A
        var old_stock:int=r.service_codes
        ok(reserve.stock==old_stock and reserve.dir==side and reserve.racks.size()==2,"correct mirrored chamber and prior stock")
        await ticks(14)
        await shot("grate")
        await hold(KEY_W,47)
        ok(actor.position.z> -14.15 and not reserve.started,"generator access physically barred")
        await step(KEY_S,2,-13.325)
        await step(outward,0,slot_x)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==2,"reader approached from inside")
        await shot("reader")
        await press(KEY_E)
        await ticks(12)
        ok(not reserve.charging and not reserve.started and not reserve.spent,"tap never spends")
        if old_stock==0:
            await hold(KEY_E,57)
            ok(not reserve.started and not reserve.spent,"newly collected record is not a key until extraction")
        if spend_key(n):
            await hold(KEY_E,26)
            await ticks(4)
            ok(not reserve.charging and not reserve.started and reserve.held==0.,"partial E hold releases cleanly")
            input(KEY_E,true)
            await ticks(16)
            ok(reserve.charging and reserve.held>0.,"hold active")
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(32)
            ok(paused and not reserve.charging and not reserve.started,"pause resets hold without spending")
            await press(KEY_ESCAPE)
            await ticks(9)
            input(KEY_E,true)
            await ticks(14)
            await turn(side*90.)
            await ticks(49)
            input(KEY_E,false)
            ok(not reserve.started and not reserve.charging,"looking away cancels hold")
            await turn(-side*90.)
            await ticks(8)
            input(KEY_E,true)
            await ticks(19)
            await shot("holding")
            await ticks(38)
            input(KEY_E,false)
            ok(reserve.started and reserve.spent and not reserve.open and reserve.paid_calls==1,"deliberate input reserves a key once")
            if not reserve.started:return false
            await shot("unlock")
            await ticks(81)
            await press(KEY_E)
            ok(reserve.open and reserve.strokes==1 and reserve.free_calls==0,"paid gate opened exactly once")
            ok(r.service_codes==old_stock,"cost not committed before extraction")
            await step(inward,0,.399)
            await step(KEY_S,2,-12.561)
            await ticks(9)
            await shot("short")
            return true
        await step(KEY_S,2,-12.46)
        await turn(side*90.)
        await shot("entrance")
        await step(KEY_W,0,side*7.135,225)
        await shot("junction")
        await hold(KEY_W,62)
        ok(absf(actor.position.x)<9.50 and absf(actor.position.x)>9.16 and not reserve.open,"direct return is barred")
        await press(KEY_E)
        ok(not reserve.started,"cannot activate through cage")
        if not issues.is_empty():return false
        await step(KEY_S,0,side*7.119)
        if mode=="pair":
            var x0:=actor.position.x
            await step(KEY_S,0,side*.41,164)
            var x1:=actor.position.x
            await step(KEY_W,0,side*7.119,164)
            print("RETRACE distance=",absf(x0-x1)+absf(actor.position.x-x1)," position=",actor.position," remaining=",field.remaining)
        await turn(side*90.)
        await shot("bypass")
        await step(KEY_W,2,-8.55,145)
        await turn(-side*90.)
        await shot("collector")
        await step(KEY_W,0,side*12.665,144)
        if selected("PICK",n):
            await retrieve(field,side)
            if not issues.is_empty():return false
        await turn(-side*90.)
        await shot("endcap")
        await step(KEY_W,2,-12.445,154)
        await turn(side*90.)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==1,"facing reserve switch via full loop")
        await shot("breaker")
        await press(KEY_E)
        await press(KEY_E)
        ok(reserve.started and not reserve.spent and not reserve.open and reserve.free_calls==1,"manual release takes no code")
        if not reserve.started:return false
        await turn(-side*180.)
        await ticks(25)
        await shot("lift")
        await ticks(66)
        ok(reserve.open and reserve.strokes==1 and reserve.paid_calls==0 and reserve.racks[1].position.y>3.42,"both gates fully raised")
        await shot("back")
        await step(KEY_W,0,.4,292)
        await turn(side*90.)
        ok(r.service_codes==old_stock,"manual path preserves earlier keys")
        await shot("main")
        return true

    func shift(n:int)->void:
        var field:=current_scene
        var power:Node3D=field.get("power")
        var req:int=field.get("required")
        var side:float=-1. if req==0 else 1.
        var flank:Key=KEY_A if req==0 else KEY_D
        var across:Key=KEY_D if req==0 else KEY_A
        ok(req==n%2 and not field.connected and not power.get("powered"),"current shift and selected line")
        if not field.get("radar") or not field.radar.good:ok(false,"layout ready");return
        ok(field.underpass==(n>=2) and (field.radar.tunnel!=null)==field.underpass,"shift geometry compatible with prior stage")
        if n==0:
            await press(KEY_M)
            ok(not paused and not field.radar.visible and r.current_page=="play","M hides radar without pausing")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(paused and not field.radar.visible and r.current_page=="pause","M in pause ignored")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(not paused and field.radar.visible and not r.changing,"M restores solely mission radar")
        await shot("briefing")
        await press(KEY_F)
        ok(field.headlamp.visible,"F on")
        await step(KEY_W,2,-3.52)
        await step(flank,0,side*3.67)
        await shot("gallery")
        await step(KEY_W,2,-8.27)
        await turn(side*90.)
        await step(KEY_W,0,side*4.151)
        ok(field.call("_near_panel")==req,"approached primary line")
        await shot("panel")
        await press(KEY_E)
        await press(KEY_E)
        ok(field.connected and field.switch_count==1,"line activated exactly once")
        if not field.connected:return
        if field.underpass and selected("CUT",n):
            await turn(-side*180.)
            await ticks(10)
            var rad=field.radar
            ok(rad.good and rad.low_goal and rad.aside=="Ctrl • Запись" and rad.optional,"distinct optional low crossing from the photograph of the panel")
            ok(not rad.route.is_empty() and not rad.shortcut.is_empty(),"both paths available")
            var sample:CapsuleShape3D=actor.get_node("Capsule").shape
            var small:=sample.duplicate() as CapsuleShape3D
            small.height=1.04
            ok(verify_path(rad.shortcut,actor.position,rad.marker,true,small),"all low option segments have support and clearance")
            ok(verify_path(rad.route,actor.position,rad.finish),"primary path physically valid and independent")
            var blocked:=false
            for at in rad.shortcut:
                if rad.network.is_point_solid(rad.cell(at)):blocked=true
            ok(blocked,"normal sized hull rejected on alternate path")
            await step(KEY_W,0,side*.959)
            input(KEY_CTRL,true)
            await step(KEY_W,0,0.)
            input(KEY_CTRL,false)
            await ticks(12)
            ok(absf(cam.position.y-.89)<.003 and rad.under and actor.is_on_floor(),"under beam at normal controls")
            ok(verify_path(rad.shortcut,actor.position,rad.marker,true,small),"underpass graph remains physically navigable")
            ok(verify_path(rad.route,actor.position,rad.finish,false,small),"reverse path remains physically navigable")
            await step(KEY_W,0,-side*4.133)
            ok(actor.is_on_floor() and absf(cam.position.y-1.60)<.003 and not field.cache_active,"record not automatic, upright exit")
            ok(field.connected and not field.guard.started and not field.power.powered and not field.power.opened,"all real gates untouched")
            print("CROSSOVER VISIT ",n," -> ",actor.position," release=",cam.position.y," stock=",r.service_codes)
        else:
            # Original standing route, for both legacy and dual-path cases.
            await turn(-side*90.)
            await step(KEY_W,2,-12.49)
            if store_key(n):
                await step(across,0,-side*3.914)
                await step(KEY_S,2,-8.318)
                await turn(-side*90.)
                print("STOCK VISIT ",n," -> ",actor.position)
        if store_key(n):
            ok(field.call("_near_panel")==1-req,"physically at opposite terminal")
            measuring=true
            await press(KEY_E)
            await ticks(4)
            ok(field.get("cache_active")==true,"physically collected the optional archive")
            ok(field.remaining>=float(field.record_limit)-.19 and field.remaining<=float(field.record_limit) and field.timer.text.contains(str(field.record_limit)+" с"),"pickup starts at advertised duration")
            print("AT RECORD ",field.remaining," ",field.timer.text," ",actor.position)
            await shot("record")
            await press(KEY_ESCAPE)
            var lock:float=field.get("remaining")
            await ticks(55)
            ok(r.current_page=="pause" and paused and absf(field.get("remaining")-lock)<.01,"paused reserve timer stays fixed")
            await press(KEY_ESCAPE)
            await ticks(9)
            ok(not paused and field.get("remaining")<lock-.075,"resume timer")
            await turn(side*90.)
            await step(KEY_W,2,-12.49)
        await step(KEY_A if actor.position.x>.404 else KEY_D,0,.404)
        if n>0 and not await to_lock(field,n,side):
            ok(false,"reserve test interrupted");return
        if not issues.is_empty():return
        await shot("goal")
        await step(KEY_W,2,-14.83)
        await shot("machine")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        await ticks(9)
        await shot("switch")
        await press(KEY_E)
        ok(power.get("starting")==true and not power.get("powered"),"generator spins up")
        await ticks(84)
        ok(power.get("powered") and power.get("activation_count")==1,"original generator hot")
        await shot("power")
        if not power.get("powered"):return
        await turn(-90.)
        await step(KEY_A,0,.346)
        await step(KEY_W,2,-20.144)
        if selected("BANK",n):
            await deposit(field,n)
            if not issues.is_empty():return
        await step(KEY_D,0,.736)
        await step(KEY_W,2,-21.41)
        await shot("gate")
        await press(KEY_E)
        ok(power.get("opening") and not power.get("opened"),"E starts real airlock")
        await ticks(29)
        await shot("opening")
        await ticks(60)
        ok(power.get("opened") and power.get("barrier").disabled,"airlock travel before clearance")
        await step(KEY_A,0,.01)
        await shot("pass")
        traveled=field.cache_active and field.remaining>0.
        if measuring:
            var predicted:float=maxf(0.,field.record_limit-float(active_ticks)/60.)
            print("TIME VERIFICATION ",active_ticks," ticks ",active_ticks/60.," seconds forecast=",predicted," actual=",field.remaining)
            ok(absf(predicted-field.remaining)<.082,"independent unpaused clock matches live deadline")
        print("AT PASS ",field.remaining," ",field.timer.text," ",actor.position," got=",traveled)
        ok(FileAccess.get_sha256(r.SERVICE_LOG)==previous_digest,"open threshold alone never awards")
        if mode=="abort":
            await leave()
            return
        input(KEY_W,true)
        for i in 64:
            await physics_frame
            if not is_instance_valid(actor) or r.changing:break
        input(KEY_W,false)
        measuring=false
        print("SENSOR ",active_ticks," unpaused ticks / ",active_ticks/60.," s")
        ok(r.changing or r.current_route==r.HUB,"physically crossed airlock to end trip")
    var totals:=0
    var samples:=0
    var sections:=0
    var all_solves:=0
    var solve_time:=0
    var choices:=0
    var state:Dictionary={}

    func verify_path(route:PackedVector2Array,position:Vector3,dest:Vector2,sidepath:=false,lowered:CapsuleShape3D=null)->bool:
        if route.size()==0:
            print("PATH EMPTY ",wave," player=",position," goal=",dest)
            return false
        var origin:=Vector2(position.x,position.z)
        if route[0].distance_to(origin)>1.065 or route[-1].distance_to(dest)>.452:
            print("PATH DISPLACED ",route[0],origin,route[-1],dest)
            return false
        var physics:=actor.get_world_3d().direct_space_state
        var sensor:=PhysicsShapeQueryParameters3D.new()
        var body:=actor.get_node("Capsule") as CollisionShape3D
        sensor.shape=body.shape if lowered==null else lowered
        var head:Vector3=body.position if lowered==null else Vector3.UP*lowered.height*.5
        sensor.exclude=[actor.get_rid()]
        sensor.collision_mask=actor.collision_mask
        var support:=PhysicsRayQueryParameters3D.new()
        support.exclude=[actor.get_rid()]
        support.collision_mask=actor.collision_mask
        var length:=0.
        for i in route.size():
            var spot:=route[i]
            var point:=Vector3(spot.x,1.195,spot.y)
            support.from=point+Vector3.UP*.07
            support.to=point-Vector3.UP*.11
            var floor_hit:=physics.intersect_ray(support)
            if not floor_hit or absf(floor_hit.position.y-point.y)>.025:
                print("NO FLOOR ",point, " ",floor_hit)
                return false
            sensor.transform=Transform3D(Basis(),point+head+Vector3.UP*.022)
            sensor.motion=Vector3.ZERO
            var contacts:=physics.intersect_shape(sensor,1)
            if contacts:
                print("TOUCH ",point," ",contacts[0].collider.get_path())
                return false
            if i+1<route.size():
                var v:=route[i+1]-route[i]
                if v.length()>.211:return false
                length+=v.length()
                sensor.motion=Vector3(v.x,0.,v.y)
                var hit:=physics.cast_motion(sensor)
                if hit.size()!=2 or hit[0]<.999:
                    print("PATH OBSTRUCTED ",point," ",v," ",hit)
                    return false
                sections+=1
            samples+=1
        print("TRACE ",wave," ",("OPTION" if sidepath else "PRIMARY")," ",route.size()," start ",route[0]," end ",route[-1]," metres ","%.3f"%length)
        return true

    func inspect(point:String)->void:
        var field=current_scene
        var radar=field.radar
        var reserve=field.guard
        var power=field.power
        var pos:=actor.global_position
        var body:=actor.get_node("Capsule") as CollisionShape3D
        var mask:=0
        var main_blocked:=false
        if reserve!=null:
            var i:=0
            for gate in reserve.racks:
                var shape:=gate.get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not reserve.open or low<1.195+body.shape.height+.02:
                    mask|=1<<i
                    main_blocked=true
                i+=1
        var lane=field.channel
        if lane!=null:
            for i in 2:
                var shape:=lane.rails[i].get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not shape.disabled and low<1.195+body.shape.height+.02:mask|=1<<(2+i)
        var gate_blocked:bool=not power.barrier.disabled or not power.opened
        if gate_blocked:mask|=1<<(0 if reserve==null else (2 if lane==null else 4))
        var expect:="line"
        if field.connected:
            if main_blocked:expect="lifting" if reserve.started else "switch"
            elif not power.powered:expect="power"
            elif gate_blocked:expect="lever"
            else:expect="exit"
        var parcel:bool=field.bank.due and not field.bank.picked and field.connected and pos.z> -15.2 and expect!="lifting"
        var reader:bool=bool(reserve!=null and reserve.stock>0 and expect=="switch")
        var mail:bool=field.bank.can_bank() and not field.bank.sealed
        var other:bool=reader or parcel or mail
        if parcel and (not reader or absf(pos.x)>5.05):ok(radar.aside=="Тайник +2",point+" route reaches pending locker")
        if mail:ok(radar.aside=="В тайник",point+" deposit route available before choice")
        var ahead:=-cam.global_basis.z
        var delta:Vector2=radar.screen(Vector2(pos.x,pos.z))-radar.screen(radar.source)
        print("SCOPE ",wave," ",point," ",radar.job," mask=",radar.locked," expected=",mask," live=",radar.source," hud=",radar.get_global_rect()," drift=",delta.length())
        ok(radar.good and radar.visible and radar.active and radar.job==expect and radar.locked==mask,point+" state and blockers")
        ok(delta.length()<1.65 and radar.heading.dot(Vector2(ahead.x,ahead.z).normalized())>.997,point+" movement and facing")
        ok(radar.get_global_rect().position.x>0. and root.size.x-radar.get_global_rect().end.x>=10. and radar.get_global_rect().end.y<root.size.y-65.,point+" unobstructed right inset")
        if reserve:ok(not radar.get_global_rect().intersects(field.code_plate.get_global_rect()),point+" top status stays clear")
        if expect=="lifting":
            ok(radar.route.is_empty() and radar.shortcut.is_empty(),point+" no line through moving bars")
        else:
            ok(verify_path(radar.route,pos,radar.finish),point+" physical chain")
            totals+=1
        if other:
            ok(verify_path(radar.shortcut,pos,radar.marker,true),point+" optional path")
            choices+=1
        else:ok(radar.shortcut.is_empty(),point+" no phantom code lane")
        state[expect]=1
        if point=="grate" or point=="junction":
            var crossed:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y> -9.36:crossed=true
            ok(crossed,point+" detour behind core")
        if point=="back":
            var came_back:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y< -11.6:came_back=true
            ok(came_back,point+" newly open return aisle")
        if point=="pass":
            all_solves+=radar.solves
            solve_time+=radar.path_cost_us
            print("MEASURE ",wave," ",radar.solves," solves in ",radar.path_cost_us," usec")

    func selected(kind:String,n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_"+kind).split(",")

    func deposit(field:Node,n:int)->void:
        var bank=field.bank
        var stats:=Vector3i(r.service_runs,r.service_logs,r.service_codes)
        var initial:bool=r.service_due
        await ticks(4)
        ok(bank.can_bank() and not bank.sealed,"record alive near physical deposit")
        if not bank.can_bank():return
        await shot("fork")
        await turn(-90.)
        await step(KEY_W,0,-.496)
        await ticks(6)
        var note:String=bank.hint(actor.position,-actor.global_basis.z)
        print("OFFER ",note," / remaining=",field.remaining)
        ok(field.objective.text==note,"the displayed choice is not covered by an old activation message")
        ok("сейчас" in note and "+1" in note and "+2" in note and "обход" in note and "следующей смене" in note,"both outcomes visible before action")
        await shot("offer")
        if n==0 or selected("EXHAUSTIVE",n):
            await press(KEY_E)
            await ticks(4)
            ok(not bank.sealed and not bank.holding and bank.deposits==0,"short tap leaves the record in hand")
            input(KEY_E,true)
            await ticks(14)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(12)
            ok(paused and not bank.sealed and not bank.holding,"pause aborts uncommitted hold")
            await press(KEY_ESCAPE)
            await ticks(6)
            input(KEY_E,true)
            await ticks(14)
            await turn(90.)
            await ticks(40)
            input(KEY_E,false)
            ok(not bank.sealed and bank.deposits==0,"turn away before confirming protects record")
            await turn(-90.)
        input(KEY_E,true)
        await ticks(43)
        var left:float=field.remaining
        await ticks(27)
        input(KEY_E,false)
        ok(bank.sealed and bank.deposits==1 and left>0. and absf(field.remaining-left)<.001,"single deposit protects remaining time")
        if n==0 or selected("EXHAUSTIVE",n):
            await hold(KEY_E,41)
            await ticks(8)
            ok(not bank.sealed and bank.returns==1 and field.remaining<left and field.remaining>left-.41,"undo returns the timed record without resetting time")
            await hold(KEY_E,43)
            ok(bank.sealed and bank.deposits==2 and bank.returns==1,"sealed again exactly once")
        ok(Vector3i(r.service_runs,r.service_logs,r.service_codes)==stats and r.service_due==initial,"deposit does not change profile before crossing")
        await shot("deposited")
        await turn(90.)

    func retrieve(field:Node,side:float)->void:
        var bank=field.bank
        ok(bank.due and not bank.picked and field.radar.floors.size()==6,"two physical side-aisle slabs exist only when due")
        var start:=actor.global_position
        var count:int=r.service_codes
        var distance:=0.
        await shot("bend")
        if not await step(KEY_W,0,17.737*side,155):return
        distance+=actor.global_position.distance_to(start)
        var corner:=actor.global_position
        await turn(side*90.)
        await shot("locker")
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"cannot claim from beyond reach")
        if not await step(KEY_W,2,-5.225,105):return
        distance+=actor.global_position.distance_to(corner)
        await turn(180.)
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"must face locker")
        await turn(-180.)
        await ticks(5)
        ok(bank._port(actor.position,-actor.global_basis.z)==2,"reached the physical locker")
        await shot("claim")
        await press(KEY_E)
        await ticks(5)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"pickup remains provisional")
        await shot("picked")
        await press(KEY_E)
        await ticks(7)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"second activation grants nothing")
        await turn(side*180.)
        var outbound:=actor.global_position
        if not await step(KEY_W,2,-8.519,115):return
        distance+=outbound.distance_to(actor.global_position)
        var after_turn:=actor.global_position
        await turn(-side*90.)
        if not await step(KEY_W,0,side*12.698,150):return
        await turn(side*180.)
        await ticks(4)
        distance+=actor.global_position.distance_to(after_turn)
        print("DETOUR input length along two axes ",distance," side=",side," end=",actor.global_position)
        ok(distance>15.85 and actor.global_position.distance_to(start)<.165 and actor.is_on_floor(),"physical extra out-and-back with a real bend, no warp")
    func active_hub()->void:
        ok(r.current_page=="main" and r.selected=="slots","Play active")
        await press(KEY_RIGHT)
        ok(r.selected=="saves","dedicated save-slot control is keyboard reachable")
        await press(KEY_ENTER)
        ok(r.current_page=="slots" and r.selected=="slot%d"%r.profiles.active,"remembered selection")
        await press(KEY_ENTER)
        ok(r.current_page=="profile" and r.selected=="begin_hub","continue after completed run")
        await press(KEY_ENTER)


class Risk:
    extends RefCounted
    var host:SceneTree
    func _init(tree:SceneTree)->void:host=tree
    var root:Window:
        get:return host.root
    var current_scene:Node:
        get:return host.current_scene
    var paused:bool:
        get:return host.paused
    var physics_frame:Signal:
        get:return host.physics_frame
    var process_frame:Signal:
        get:return host.process_frame
    func quit(code:=0)->void:
        if code!=0:host.quit(code)
    func change_scene_to_file(path:String)->Error:return host.change_scene_to_file(path)

    ## Independent input checks for the reserve wing. Exercise a real avatar; never set transforms, balances or game timers.
    var r
    var actor:CharacterBody3D
    var cam:Camera3D
    var event
    var out:=""
    var tag:=""
    var issues:Array[String]=[]
    var checks:=0
    func ok(test:bool,label:String)->void:
        checks+=1
        print("OK " if test else "FAIL ",label)
        if not test:issues.append(label)
    func input(k:Key,down:bool)->void:
        var e:=InputEventKey.new()
        e.keycode=k;e.physical_keycode=k;e.pressed=down
        if k!=KEY_CTRL:e.ctrl_pressed=Input.is_physical_key_pressed(KEY_CTRL)
        Input.parse_input_event(e)
        Input.flush_buffered_events()
    func press(k:Key)->void:
        input(k,true)
        await process_frame
        input(k,false)
        await process_frame
    func walk(k:Key,axis:int,until:float,budget:=160)->bool:
        var start:=actor.global_position
        var signum:=signf(until-start[axis])
        var count:=0
        input(k,true)
        for i in budget:
            await physics_frame
            count+=1
            if (until-actor.global_position[axis])*signum<=0.:break
        input(k,false)
        await physics_frame
        var finish:=actor.global_position
        print("WALK ",OS.get_keycode_string(k)," ",start," -> ",finish," frames=",count)
        return absf(finish[axis]-until)<.085
    func hold(k:Key,count:int)->void:
        input(k,true)
        for i in count:await physics_frame
        input(k,false)
        await physics_frame
    func ticks(n:int)->void:
        for i in n:await physics_frame
    func click(key:String, shift:float=0.) -> void:
        if r.current_page=="main" and r._console_on():
            var choice:=key
            if key=="slots":choice="saves"
            for i in 5:
                if r.selected==choice:
                    await press(KEY_ENTER)
                    return
                await press(KEY_RIGHT)
            ok(false,"missing C2 action "+key)
            return
        if r._console_on():
            for i in (r.rows.size()+1):
                if r.selected==key:
                    await press(KEY_ENTER)
                    return
                await press(KEY_DOWN)
            ok(false,"missing C2 modal action "+key)
            return
        var b:Button=null
        for item in r.rows:
            if item.name==key: b=item
        if b==null: return
        var pos:Vector2=b.get_global_rect().get_center()+Vector2(shift,0)
        var motion:=InputEventMouseMotion.new()
        motion.position=pos
        motion.global_position=pos
        Input.parse_input_event(motion)
        await process_frame
        for state in [true,false]:
            var e:=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=state
            e.position=pos
            e.global_position=pos
            Input.parse_input_event(e)
            await process_frame
        await process_frame
    func facing(dx:float,dy:float)->void:
        var mouse:=InputEventMouseMotion.new()
        mouse.relative=Vector2(dx,dy)
        mouse.screen_relative=mouse.relative
        Input.parse_input_event(mouse)
        Input.flush_buffered_events()
        await process_frame
        await physics_frame
    var wave:=0

    var booth:Marker3D
    func leave()->void:
        await press(KEY_ESCAPE)
        await ticks(2)
        ok(paused and r.current_page=="pause","pause")
        await click("deck")
        await ticks(3)
        ok(r.current_page=="leave","confirmation")
        await click("leave")
        for i in 100:
            await process_frame
            if r.current_page=="main" and not r.changing:break
        ok(not paused and r.current_page=="main","normal return")
    func still(label:String)->void:
        if OS.get_environment("QA_SHOTS")!="1":return
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        ok(frame.save_png(out+"/"+tag+"-"+label+".png")==OK,"viewport "+label)
        print("VIEW ",label," ",actor.global_position," ",cam.global_transform)
        RenderingServer.render_loop_enabled=false
    func booth_walk()->void:
        ok(await walk(KEY_W,2,-.41,83),"walk to rewards corridor")
        ok(await walk(KEY_D,0,3.04,95),"turn east")
        await turn(90.)
        print("BOOTH player=",actor.global_position," view=",-cam.global_basis.z," distance=",cam.global_position.distance_to(booth.global_position))

    func check_booth()->bool:
        if not await stage("h03_hub.tscn"):return false
        booth=current_scene.get_node("Shell").markers.get("rewards") as Marker3D
        var window=current_scene.get_node_or_null("ShiftRewards")
        ok(is_instance_valid(window) and window.ready_now and not window.at_hatch(),"reward reader only at its physical hatch")
        if window==null:return false
        print("XP ",r.service_runs," earnings=",r.earnings.wallet(r.service_runs)," tier=",r.earnings.tier," stock=",r.service_codes," banner=",window.banner.text," garage=",current_scene.garage.wallet)
        ok(current_scene.garage.wallet==8000,"stock demo value unchanged and separate")
        return issues.is_empty()
    func verify_ui()->void:
        var counter=current_scene.get_node("ShiftRewards")
        ok(counter.at_hatch() and counter.pane.visible and not counter.banner.visible,"offer visible only when looking at hatch")
        for label in [counter.stock,counter.detail,counter.caption,counter.action]:
            var size0:Vector2=label.get_minimum_size()
            var width:float=counter.pane.size.x-16.-label.position.x
            print("OFFER ",label.text," ",size0," / ",width)
            ok(size0.x<=width+1. and label.get_global_rect().end.y<counter.pane.get_global_rect().end.y,"label within receipt")
    func retreat()->void:
        await turn(-90.)
        ok(await walk(KEY_A,0,.02,75),"return to centre")
        ok(await walk(KEY_S,2,2.956,92),"return to spawn")
    var active_ticks:=0
    var measuring:=false
    func watch()->void:
        if measuring and not paused:active_ticks+=1
        if counting and not paused:running_ticks+=1
    var mode:=""
    var previous_digest:=""
    var traveled:=false
    func snapshot(expected:int,expected_tier:int,expected_logs:int,expected_codes:int,due:bool,bonuses:int)->void:
        var item=ConfigFile.new()
        var amount:int=25*expected-[0,25,75,150][expected_tier]
        var read_status:=item.load(r.SERVICE_LOG)
        ok(read_status==OK and r.service_runs==expected and r.service_logs==expected_logs and r.service_codes==expected_codes,"exact live earnings and progress")
        ok(r.service_due==due and r.service_bonuses==bonuses and r.d14_complete and not r.completed,"old contract and tutorial preserved")
        ok(not r.earnings.blocked and r.earnings.tier==expected_tier and r.earnings.wallet(expected)==amount and r.earnings.seconds()==[26,38,46,50][expected_tier],"progress and earned-only wallet")
        ok(item.get_value("shifts","exits",-1)==expected and item.get_value("shifts","recovered",-1)==expected_logs and item.get_value("shifts","codes",-1)==expected_codes,"correct exits, records and codes on disk")
        ok(item.get_value("dispatch","buffer",0)==expected_tier and item.get_value("shifts","due",false)==due and item.get_value("shifts","bonuses",0)==bonuses,"tier and pending state on disk")
        print("CHECKPOINT ",mode," exits=",r.service_runs," recovered=",r.service_logs," codes=",r.service_codes," due=",r.service_due," bonuses=",r.service_bonuses," XP=",amount," tier=",r.earnings.tier," time=",r.earnings.seconds()," sha=",FileAccess.get_sha256(r.SERVICE_LOG))
    func approach_agent()->void:
        ok(await walk(KEY_W,2,-3.358,152),"approach the east station from spawn")
        ok(await walk(KEY_D,0,2.408,58),"walk off central axis to operator")
        await turn(45.)
    func store_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_COLLECT").split(",")
    func spend_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_SPEND").split(",")

    func report()->void:
        print("RINGS primary=",totals," optional=",choices," samples=",samples," spans=",sections," solves=",all_solves," solve_us=",solve_time," jobs=",state)
        print("RESULT ",checks," shift assertions, issues ",issues)
        quit(0 if issues.is_empty() else 8)
    func stage(path:String)->bool:
        for i in 360:
            await process_frame
            if r.current_page=="play" and not r.changing and current_scene!=null and current_scene.scene_file_path.ends_with(path):break
            if r.current_page=="error":break
        var pass0:bool=current_scene!=null and current_scene.scene_file_path.ends_with(path) and not r.changing
        ok(pass0,"live scene "+path)
        if not pass0:return false
        await ticks(11)
        actor=current_scene.get_node("Player")
        cam=actor.get_node("Camera")
        ok(actor.is_on_floor() and root.get_camera_3d()==cam,"physical actor in "+path)
        print("ARRIVED ",current_scene.scene_file_path," ",actor.position," ",actor.rotation)
        return true
    func shot(name0:String)->void:
        await host.call("encounter",wave,name0)
        if name0 in ["closed","opened","lane","first","landing","outlet","done","drained","decoder","decoding","voice","offered","expired","countdown","again","relay","lit","through","fork","offer","deposited","bend","locker","claim","picked","briefing","gallery","panel","record","grate","reader","junction","bypass","collector","breaker","lift","back","holding","short","goal","power","gate","opening","pass"]:
            await ticks(2)
            inspect(name0)
        if OS.get_environment("QA_SHOTS")!="1" or not str(wave) in OS.get_environment("ROUTE_SHOOT").split(","):return
        if not name0 in OS.get_environment("QA_PHOTOS").split(","):return
        name0=str(wave)+"-"+name0
        var delta:float=0.
        if name0.ends_with("offer") or name0.ends_with("claim") or name0.ends_with("picked") or name0.ends_with("deposited"):delta=.102
        if name0.ends_with("breaker") or name0.ends_with("holding"):delta=.206
        if name0 in ["gate","pass"]:delta=.212
        if delta>0.:await facing(0.,delta/.0022)
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        print("FRAME ",name0," ",image.get_size()," ",cam.global_transform)
        ok(image.save_png(out+"/"+tag+"-"+name0+".png")==OK,"real view "+name0)
        RenderingServer.render_loop_enabled=false
        if delta>0.:await facing(0.,-delta/.0022)

    func turn(degrees:float)->void:
        await facing(deg_to_rad(degrees)/.0022,0.)
    func departure(n:int)->void:
        var link:=current_scene.get_node_or_null("ServiceLink")
        ok(link!=null and link.get("armed")==true and not link.call("at_door"),"hub marker active, distance enforced")
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"E at spawn cannot launch")
        if n==0:
            await press(KEY_M)
            ok(paused and r.current_page=="map","live hub map")
            await shot("plan")
            await press(KEY_ESCAPE)
            ok(not paused and r.current_page=="play","return from hub plan")
        ok(await walk(KEY_W,2,-4.795,208),"hub spawn to expedition threshold")
        ok(link.call("at_door"),"near door facing front")
        # Compare only after the one-shot welcome banner has timed out in both views.
        await ticks(240)
        var anchor:=actor.global_transform
        var head:=cam.global_transform
        await shot("front")
        input(KEY_CTRL,true)
        await ticks(15)
        ok(link.call("at_door") and link.label.visible,"exit remains offered at low height")
        ok(absf(cam.position.y-.89)<.0001 and absf(actor.get_node("Capsule").shape.height-1.04)<.0001,"eye and body down at portal")
        await shot("low")
        await press(KEY_ESCAPE)
        ok(r.current_page=="pause" and paused,"pause while ducking")
        input(KEY_CTRL,false)
        await frames_for_pause(9)
        ok(absf(cam.position.y-.89)<.0001 and actor.global_transform.is_equal_approx(anchor),"paused controller does not process release")
        await press(KEY_ESCAPE)
        await ticks(15)
        ok(r.current_page=="play" and not paused and cam.global_transform.is_equal_approx(head),"stand after release while paused")
        await shot("release")
        input(KEY_CTRL,true)
        await ticks(12)
        await turn(180.)
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"back to door ignored")
        await turn(-180.)
        ok(link.call("at_door") and absf(cam.position.y-.89)<.001,"facing exit while ducking")
        await press(KEY_E)
        input(KEY_CTRL,false)
        ok(r.changing or r.current_route==r.SERVICE,"dispatch by E while crouched")
    func frames_for_pause(count:int)->void:
        for step in count:await process_frame

    func step(k:Key,axis:int,pos:float,limit:int=190)->bool:
        var check0:=await walk(k,axis,pos,limit)
        ok(check0,"reached "+str(pos))
        if not check0:print("MISSED ",actor.position," ",actor.rotation)
        return check0

    func shift(n:int)->void:
        var field:=current_scene
        var power:Node3D=field.get("power")
        var req:int=field.get("required")
        var side:float=-1. if req==0 else 1.
        var flank:Key=KEY_A if req==0 else KEY_D
        var across:Key=KEY_D if req==0 else KEY_A
        ok(req==n%2 and not field.connected and not power.get("powered"),"current shift and selected line")
        if not field.get("radar") or not field.radar.good:ok(false,"layout ready");return
        if n==0:
            await press(KEY_M)
            ok(not paused and not field.radar.visible and r.current_page=="play","M hides radar without pausing")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(paused and not field.radar.visible and r.current_page=="pause","M in pause ignored")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(not paused and field.radar.visible and not r.changing,"M restores solely mission radar")
        await shot("briefing")
        await press(KEY_F)
        ok(field.headlamp.visible,"F on")
        await step(KEY_W,2,-3.52)
        await step(flank,0,side*3.67)
        await shot("gallery")
        await step(KEY_W,2,-8.27)
        await turn(side*90.)
        await step(KEY_W,0,side*4.151)
        ok(field.call("_near_panel")==req,"approached primary line")
        await shot("panel")
        await press(KEY_E)
        await press(KEY_E)
        ok(field.connected and field.switch_count==1,"line activated exactly once")
        if not field.connected:return
        await turn(-side*90.)
        await step(KEY_W,2,-12.49)
        if store_key(n):
            await step(across,0,-side*3.914)
            await step(KEY_S,2,-8.318)
            await turn(-side*90.)
            ok(field.call("_near_panel")==1-req,"crossed the return arm to auxiliary panel")
            if selected("ROUTE",n):await approach_closed(field,side,n)
            if not issues.is_empty():return
            measuring=true
            await press(KEY_E)
            await ticks(4)
            ok(field.get("cache_active")==true,"physically collected the optional archive")
            ok(field.remaining>=float(field.record_limit)-.19 and field.remaining<=float(field.record_limit) and field.timer.text.contains(str(field.record_limit)+" с"),"pickup starts at advertised duration")
            print("AT RECORD ",field.remaining," ",field.timer.text," ",actor.position)
            await shot("record")
            await press(KEY_ESCAPE)
            var lock:float=field.get("remaining")
            await ticks(55)
            ok(r.current_page=="pause" and paused and absf(field.get("remaining")-lock)<.01,"paused reserve timer stays fixed")
            await press(KEY_ESCAPE)
            await ticks(9)
            ok(not paused and field.get("remaining")<lock-.075,"resume timer")
            await turn(side*90.)
            if selected("ROUTE",n):
                await across_lane(field,n,side)
                if not issues.is_empty():return
            else:
                var direct_clock:=active_ticks
                await step(KEY_W,2,-12.49)
                print("DIRECT MEASURE ticks=",active_ticks-direct_clock," seconds=",(active_ticks-direct_clock)/60.)
        await step(KEY_A if actor.position.x>.404 else KEY_D,0,.404)
        if n>0 and not await fast_lock(field,n,side):
            ok(false,"reserve test interrupted");return
        if not issues.is_empty():return
        await shot("goal")
        await step(KEY_W,2,-14.83)
        await shot("machine")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        await ticks(9)
        await shot("switch")
        await press(KEY_E)
        ok(power.get("starting")==true and not power.get("powered"),"generator spins up")
        await ticks(84)
        ok(power.get("powered") and power.get("activation_count")==1,"original generator hot")
        await shot("power")
        if not power.get("powered"):return
        if selected("LIGHT",n):
            await light(field,side)
            if not issues.is_empty():return
        await turn(-90.)
        await step(KEY_A,0,.346)
        await step(KEY_W,2,-20.144)
        if selected("BANK",n):
            await deposit(field,n)
            if not issues.is_empty():return
            if selected("POST",n):
                await post_deposit(field,side)
                if not issues.is_empty():return
        await step(KEY_D,0,.736)
        await step(KEY_W,2,-21.41)
        await shot("gate")
        await press(KEY_E)
        ok(power.get("opening") and not power.get("opened"),"E starts real airlock")
        await ticks(29)
        await shot("opening")
        await ticks(60)
        ok(power.get("opened") and power.get("barrier").disabled,"airlock travel before clearance")
        await step(KEY_A,0,.01)
        await shot("pass")
        traveled=field.cache_active and field.remaining>0.
        if counting:
            var actual:float=field.contract.clock
            print("FINAL CLOCK ",actual," counted ",running_ticks," ticks ",running_ticks/60.," s")
            ok(absf(22.-running_ticks/60.-actual)<.065 and field.contract.flashed and field.contract.live,"independent timer at real exit")
        if measuring and not field.bank.sealed:
            var predicted:float=maxf(0.,field.record_limit-float(active_ticks)/60.)
            print("TIME VERIFICATION ",active_ticks," ticks ",active_ticks/60.," seconds forecast=",predicted," actual=",field.remaining)
            ok(absf(predicted-field.remaining)<.082,"independent unpaused clock matches live deadline")
        if selected("EXHAUST",n):
            await ticks(ceili(field.remaining*60.)+7)
            ok(field.remaining==0. and field.channel.wins==1 and not field.channel.eligible(),"deadline removes provisional stamp while base objective stays open")
            traveled=false
        if selected("LATE",n):
            var started:float=field.contract.clock
            await ticks(ceili(started*60)+34)
            ok(field.contract.expired and not field.contract.flashed and field.contract.clock==0. and not field.escaped,"too late even though beacon answered and exit is open")
            ok(field.power.opened and field.radar.job=="exit" and r.earnings.step==3,"timeout leaves ordinary exit available")
            await shot("toolate")
        print("AT PASS ",field.remaining," ",field.timer.text," ",actor.position," got=",traveled)
        ok(FileAccess.get_sha256(r.SERVICE_LOG)==previous_digest,"open threshold alone never awards")
        if mode=="abort":
            await leave()
            return
        input(KEY_W,true)
        for i in 64:
            await physics_frame
            if not is_instance_valid(actor) or r.changing:break
        input(KEY_W,false)
        measuring=false
        print("SENSOR ",active_ticks," unpaused ticks / ",active_ticks/60.," s")
        ok(r.changing or r.current_route==r.HUB,"physically crossed airlock to end trip")
    var totals:=0
    var samples:=0
    var sections:=0
    var all_solves:=0
    var solve_time:=0
    var choices:=0
    var state:Dictionary={}

    func verify_path(route:PackedVector2Array,position:Vector3,dest:Vector2,sidepath:=false)->bool:
        if route.size()==0:
            print("PATH EMPTY ",wave," player=",position," goal=",dest)
            return false
        var origin:=Vector2(position.x,position.z)
        if route[0].distance_to(origin)>1.065 or route[-1].distance_to(dest)>.452:
            print("PATH DISPLACED ",route[0],origin,route[-1],dest)
            return false
        var physics:=actor.get_world_3d().direct_space_state
        var sensor:=PhysicsShapeQueryParameters3D.new()
        var body:=actor.get_node("Capsule") as CollisionShape3D
        sensor.shape=body.shape
        sensor.exclude=[actor.get_rid()]
        sensor.collision_mask=actor.collision_mask
        var support:=PhysicsRayQueryParameters3D.new()
        support.exclude=[actor.get_rid()]
        support.collision_mask=actor.collision_mask
        var length:=0.
        for i in route.size():
            var spot:=route[i]
            var point:=Vector3(spot.x,1.195,spot.y)
            support.from=point+Vector3.UP*.07
            support.to=point-Vector3.UP*.11
            var floor_hit:=physics.intersect_ray(support)
            if not floor_hit or absf(floor_hit.position.y-point.y)>.025:
                print("NO FLOOR ",point, " ",floor_hit)
                return false
            sensor.transform=Transform3D(Basis(),point+body.position+Vector3.UP*.022)
            sensor.motion=Vector3.ZERO
            var contacts:=physics.intersect_shape(sensor,1)
            if contacts:
                print("TOUCH ",point," ",contacts[0].collider.get_path())
                return false
            if i+1<route.size():
                var v:=route[i+1]-route[i]
                if v.length()>.211:return false
                length+=v.length()
                sensor.motion=Vector3(v.x,0.,v.y)
                var hit:=physics.cast_motion(sensor)
                if hit.size()!=2 or hit[0]<.999:
                    print("PATH OBSTRUCTED ",point," ",v," ",hit)
                    return false
                sections+=1
            samples+=1
        print("TRACE ",wave," ",("OPTION" if sidepath else "PRIMARY")," ",route.size()," start ",route[0]," end ",route[-1]," metres ","%.3f"%length)
        return true

    func inspect(point:String)->void:
        var field=current_scene
        var radar=field.radar
        var reserve=field.guard
        var power=field.power
        var pos:=actor.global_position
        var body:=actor.get_node("Capsule") as CollisionShape3D
        var mask:=0
        var main_blocked:=false
        if reserve!=null:
            var i:=0
            for gate in reserve.racks:
                var shape:=gate.get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not reserve.open or low<1.195+body.shape.height+.02:
                    mask|=1<<i
                    main_blocked=true
                i+=1
        var lane=field.channel
        if lane!=null:
            for i in 2:
                var shape:=lane.rails[i].get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not shape.disabled and low<1.195+body.shape.height+.02:mask|=1<<(2+i)
        var gate_blocked:bool=not power.barrier.disabled or not power.opened
        if gate_blocked:mask|=1<<(0 if reserve==null else (2 if lane==null else 4))
        var expect:="line"
        if field.connected:
            if main_blocked:expect="lifting" if reserve.started else "switch"
            elif not power.powered:expect="power"
            elif gate_blocked:expect="lever"
            else:expect="exit"
        var leg=field.contract
        var waiting:bool=leg!=null and leg.phase==2 and field.bank.picked and reserve.open and not leg.decoded
        var fallback_path:bool=waiting and pos.x*reserve.dir<=5.25
        var record_path:bool=leg!=null and leg.phase==1 and field.connected and not field.cache_active and expect!="lifting" and not (field.bank.due and not field.bank.picked and pos.z> -15.2)
        if waiting and not fallback_path:expect="decode"
        if leg!=null and leg.phase==3 and leg.live and not leg.flashed:expect="signal"
        if leg!=null:
            ok(leg.brief.get_global_rect().end.x<radar.get_global_rect().position.x-5. and leg.brief.get_global_rect().end.y<root.size.y*.25,"signal UI clear "+leg.brief.text)
        var parcel:bool=field.bank.due and not field.bank.picked and field.connected and pos.z> -15.2 and expect!="lifting"
        var reader:bool=bool(reserve!=null and reserve.stock>0 and expect=="switch")
        var mail:bool=field.bank.can_bank() and not field.bank.sealed
        var start_signal:bool=power.powered and leg!=null and leg.phase==3 and not leg.live and not field.bank.can_bank()
        var engaged:bool=lane!=null and field.cache_active and not field.bank.sealed and field.remaining>0. and not lane.arrived and ((lane.dir*pos.x>2.63 and pos.z< -6.77 and pos.z> -13.99) or lane.dir*pos.x>5.16) and expect!="lifting"
        var leaving:bool=lane!=null and lane.active[1] and pos.x*lane.dir>5.42 and pos.z> -4.85 and expect!="lifting"
        var other:bool=(engaged or leaving or reader or parcel or mail or start_signal or fallback_path or record_path) and expect not in ["signal","decode"]
        if fallback_path and not mail:
            ok(radar.aside=="Ответ" and absf(radar.marker.x)>12. and "Щит резерва" not in field.brief.text,"normal way out + optional reply marked separately")
        if record_path:
            ok(radar.aside=="Запись 50 с" and absf(radar.marker.x)>3.72 and radar.marker.x*reserve.dir<0.,"actual upgraded buffer and alternate line marked")
        if parcel and not leaving and not engaged and (not reader or absf(pos.x)>5.05 or (leg!=null and leg.phase==2)) and expect!="signal":ok(radar.aside=="Тайник +2",point+" route reaches pending locker")
        if mail and not leaving and not engaged and expect not in ["decode","signal"]:ok(radar.aside=="В тайник",point+" deposit route available before choice")
        if leaving:
            ok(radar.aside==("Подъём" if mask&8 else "Из рукава") and ((radar.marker.x*lane.dir>5.6) if mask&8 else radar.marker.x*lane.dir<4.8),point+" exit navigable exactly when physically clear")
        elif engaged:
            ok(radar.aside in ["Прыжки +1","Подъём","К выходу","Прыжок 1","Прыжок 2"],point+" independent optional passage")
        var ahead:=-cam.global_basis.z
        var delta:Vector2=radar.screen(Vector2(pos.x,pos.z))-radar.screen(radar.source)
        print("SCOPE ",wave," ",point," ",radar.job," mask=",radar.locked," expected=",mask," live=",radar.source," hud=",radar.get_global_rect()," drift=",delta.length())
        ok(radar.good and radar.visible and radar.active and radar.job==expect and radar.locked==mask,point+" state and blockers")
        ok(delta.length()<1.65 and radar.heading.dot(Vector2(ahead.x,ahead.z).normalized())>.997,point+" movement and facing")
        ok(radar.get_global_rect().position.x>0. and root.size.x-radar.get_global_rect().end.x>=10. and radar.get_global_rect().end.y<root.size.y-65.,point+" unobstructed right inset")
        if reserve:ok(not radar.get_global_rect().intersects(field.code_plate.get_global_rect()),point+" top status stays clear")
        if expect=="lifting":
            ok(radar.route.is_empty() and radar.shortcut.is_empty(),point+" no line through moving bars")
        else:
            ok(verify_path(radar.route,pos,radar.finish),point+" physical chain")
            totals+=1
        if other:
            ok(verify_path(radar.shortcut,pos,radar.marker,true),point+" optional path")
            choices+=1
        else:ok(radar.shortcut.is_empty(),point+" no phantom code lane")
        state[expect]=1
        if point=="grate" or point=="junction":
            var crossed:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y> -9.36:crossed=true
            ok(crossed,point+" detour behind core")
        if point=="back" and expect=="decode":
            # A player who skips a live receiver still sees it, but can physically leave.
            ok((mask&3)==0 and radar.finish.distance_to(Vector2(pos.x,pos.z))<.51 and radar.aside.is_empty(),"missed reply still marked at the nearby open panel")
        elif point=="back":
            var came_back:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y< -11.6:came_back=true
            ok(came_back,point+" newly open return aisle")
        if point=="pass":
            all_solves+=radar.solves
            solve_time+=radar.path_cost_us
            print("MEASURE ",wave," ",radar.solves," solves in ",radar.path_cost_us," usec")

    func selected(kind:String,n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_"+kind).split(",")

    func deposit(field:Node,n:int)->void:
        var bank=field.bank
        var stats:=Vector3i(r.service_runs,r.service_logs,r.service_codes)
        var initial:bool=r.service_due
        await ticks(4)
        ok(bank.can_bank() and not bank.sealed,"record alive near physical deposit")
        if not bank.can_bank():return
        await shot("fork")
        await turn(-90.)
        await step(KEY_W,0,-.496)
        await ticks(6)
        var note:String=bank.hint(actor.position,-actor.global_basis.z)
        print("OFFER ",note," / remaining=",field.remaining)
        ok(field.objective.text==note,"the displayed choice is not covered by an old activation message")
        ok("сейчас" in note and "+1" in note and "+2" in note and "обход" in note and "следующей смене" in note,"both outcomes visible before action")
        await shot("offer")
        if n==0 or selected("EXHAUSTIVE",n):
            await press(KEY_E)
            await ticks(4)
            ok(not bank.sealed and not bank.holding and bank.deposits==0,"short tap leaves the record in hand")
            input(KEY_E,true)
            await ticks(14)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(12)
            ok(paused and not bank.sealed and not bank.holding,"pause aborts uncommitted hold")
            await press(KEY_ESCAPE)
            await ticks(6)
            input(KEY_E,true)
            await ticks(14)
            await turn(90.)
            await ticks(40)
            input(KEY_E,false)
            ok(not bank.sealed and bank.deposits==0,"turn away before confirming protects record")
            await turn(-90.)
        input(KEY_E,true)
        await ticks(43)
        var left:float=field.remaining
        await ticks(27)
        input(KEY_E,false)
        ok(bank.sealed and bank.deposits==1 and left>0. and absf(field.remaining-left)<.001,"single deposit protects remaining time")
        if n==0 or selected("EXHAUSTIVE",n):
            await hold(KEY_E,41)
            await ticks(8)
            ok(not bank.sealed and bank.returns==1 and field.remaining<left and field.remaining>left-.41,"undo returns the timed record without resetting time")
            await hold(KEY_E,43)
            ok(bank.sealed and bank.deposits==2 and bank.returns==1,"sealed again exactly once")
        ok(Vector3i(r.service_runs,r.service_logs,r.service_codes)==stats and r.service_due==initial,"deposit does not change profile before crossing")
        await shot("deposited")
        await turn(90.)

    func retrieve(field:Node,side:float)->void:
        var bank=field.bank
        ok(bank.due and not bank.picked and field.radar.floors.size()==(7 if field.channel!=null else 6),"two physical side-aisle slabs exist only when due")
        var start:=actor.global_position
        var count:int=r.service_codes
        var distance:=0.
        await shot("bend")
        if not await step(KEY_W,0,17.737*side,155):return
        distance+=actor.global_position.distance_to(start)
        var corner:=actor.global_position
        await turn(side*90.)
        await shot("locker")
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"cannot claim from beyond reach")
        if not await step(KEY_W,2,-5.225,105):return
        distance+=actor.global_position.distance_to(corner)
        await turn(180.)
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"must face locker")
        await turn(-180.)
        await ticks(5)
        ok(bank._port(actor.position,-actor.global_basis.z)==2,"reached the physical locker")
        await shot("claim")
        await press(KEY_E)
        await ticks(5)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"pickup remains provisional")
        await shot("picked")
        await press(KEY_E)
        await ticks(7)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"second activation grants nothing")
        await turn(side*180.)
        var outbound:=actor.global_position
        if not await step(KEY_W,2,-8.519,115):return
        distance+=outbound.distance_to(actor.global_position)
        var after_turn:=actor.global_position
        await turn(-side*90.)
        if not await step(KEY_W,0,side*12.698,150):return
        await turn(side*180.)
        await ticks(4)
        distance+=actor.global_position.distance_to(after_turn)
        print("DETOUR input length along two axes ",distance," side=",side," end=",actor.global_position)
        ok(distance>15.85 and actor.global_position.distance_to(start)<.165 and actor.is_on_floor(),"physical extra out-and-back with a real bend, no warp")
    var counting:=false
    var running_ticks:=0
    func decode(field:Node,side:float)->void:
        var mission=field.contract
        ok(mission!=null and mission.phase==2 and mission.need_decode() and mission.at_reserve(),"reply requires live physical panel after lift")
        ok(field.radar.job=="decode" and "Расшифровать" in field.objective.text,"approach and E on the correct terminal")
        await shot("decoder")
        if selected("EXHAUSTIVE",wave):
            await press(KEY_E)
            await ticks(7)
            ok(not mission.decoded and not mission.pending,"tap never decodes")
            input(KEY_E,true)
            await ticks(17)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(49)
            ok(paused and not mission.decoded and not mission.pending and mission.held==0.,"pause cancels answer")
            await press(KEY_ESCAPE)
            await ticks(8)
            input(KEY_E,true)
            await ticks(15)
            await turn(side*90.)
            await ticks(42)
            input(KEY_E,false)
            ok(not mission.decoded and mission.held==0. and not mission.at_reserve(),"turn away breaks signal")
            await turn(-side*90.)
            await ticks(6)
        input(KEY_E,true)
        await ticks(23)
        ok(not mission.decoded and mission.pending and mission.held>.29 and mission.held<.49,"hold on receiver")
        await shot("decoding")
        await ticks(44)
        input(KEY_E,false)
        await ticks(7)
        ok(mission.decoded and not mission.need_decode() and mission.attempts==1 and field.radar.job=="power","decoded, return to power")
        await shot("voice")
        await hold(KEY_E,55)
        ok(mission.attempts==1 and r.earnings.step==2,"no duplicate or early advancement")
    func light(field:Node,side:float)->void:
        var mission=field.contract
        ok(mission!=null and mission.phase==3 and mission.at_beacon() and not mission.live and mission.tries==0,"power-on is not countdown start")
        print("TRANSMITTER ",mission.transmitter," actual ",actor.position," looking ",field._front()," hint ",field.objective.text)
        if not issues.is_empty():return
        await ticks(90)
        ok(not mission.live and "22 с" in field.objective.text and "Начать" in field.objective.text,"player knows stakes before second E")
        await shot("offered")
        await turn(-90.)
        await press(KEY_E)
        await ticks(8)
        ok(not mission.live and mission.tries==0,"turn away denies early start")
        await turn(90.)
        if selected("EXPIRE",wave):
            await press(KEY_E)
            await ticks(87)
            ok(mission.live and mission.clock<21. and not mission.flashed and mission.tries==1,"first start")
            await press(KEY_E)
            ok(mission.tries==1 and mission.clock<21.,"cannot refresh a live session by double press")
            await press(KEY_ESCAPE)
            var freeze:float=mission.clock
            await press(KEY_E)
            await ticks(234)
            ok(paused and absf(freeze-mission.clock)<.0001 and not mission.flashed,"pause freezes beacon")
            await press(KEY_ESCAPE)
            await ticks(1431)
            ok(not paused and not mission.live and mission.clock==0. and not mission.flashed and mission.expired and r.earnings.step==3,"expiration costs no item or stage")
            ok(field.radar.aside=="Повтор" and "Повторить" in field.objective.text,"in-place retry offered")
            await shot("expired")
            if selected("WITHDRAW",wave):return
        var before:int=mission.tries
        counting=true
        running_ticks=0
        await press(KEY_E)
        await ticks(3)
        ok(mission.live and not mission.flashed and mission.clock>21.8 and mission.tries==before+1 and field.radar.job=="signal","beacon starts only from deliberate E")
        await shot("countdown")
        await turn(90.)
        await step(KEY_D,0,.395)
        await step(KEY_W,2,-12.55)
        await shot("forward")
        await turn(180.)
        await shot("again")
        if selected("PAUSELIVE",wave):
            await press(KEY_ESCAPE)
            var stopped:float=mission.clock
            await ticks(180)
            ok(paused and absf(mission.clock-stopped)<.001 and mission.live,"freeze mid-walk and keep gate state")
            await press(KEY_ESCAPE)
            await ticks(8)
            ok(not paused and mission.clock<stopped-.09 and mission.live,"clock resumes from remaining time")
        if selected("WRONG",wave):
            await step(KEY_D if side<0. else KEY_A,0,-3.93*side)
            await step(KEY_S,2,-8.306)
            await turn(-side*90.)
            ok(field._near_panel()!=field.required and field._near_panel()>=0,"reached the opposite panel")
            await press(KEY_E)
            ok(not mission.flashed and mission.live and field.cache_active,"wrong panel cannot transmit; optional record preserved")
            await turn(side*90.)
            await step(KEY_W,2,-12.554)
            await step(KEY_A if side<0. else KEY_D,0,.402)
        await step(KEY_A if side<0. else KEY_D,0,3.963*side)
        await step(KEY_S,2,-8.302)
        await turn(side*90.)
        await ticks(5)
        ok(field._near_panel()==field.required and not mission.flashed and "Передать" in field.objective.text,"return to start terminal over real floor")
        await shot("relay")
        await press(KEY_E)
        await press(KEY_E)
        await ticks(6)
        ok(mission.flashed and mission.activations==1 and field.radar.job=="lever" and field.switch_count==1,"real beacon, no duplicate power")
        await shot("lit")
        await turn(-side*90.)
        await step(KEY_W,2,-12.493)
        await step(KEY_D if side<0. else KEY_A,0,.411)
        await shot("through")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        ok(mission.at_beacon() and mission.live and mission.tries==before+1 and mission.clock>1.,"return to powered checkpoint")
        print("TOUCH time ",running_ticks," estimate ",running_ticks/60.," remaining ",mission.clock)

    var before_gate:=Transform3D.IDENTITY
    var course_clock:=0
    var stride:=0.
    var extreme:=0.
    var witness:=false
    var got_track:=false
    var start_tracks:=0

    func approach_closed(field:Node,side:float,n:int)->void:
        var left:float=-side
        await turn(side*90.)
        await step(KEY_W,2,-11.727)
        await turn(left*90.)
        await ticks(9)
        before_gate=cam.global_transform
        ok(field.channel!=null and field.channel.dir==left and field.radar.gates.size()==5,"two new physical shutters in mirror wing")
        if not field.channel:return
        ok((field.radar.locked&12)==12 and not field.channel.armed,"rear and front barred before pickup")
        await shot("closed")
        if selected("GATE",n):
            var start:=actor.global_position
            await hold(KEY_W,35)
            ok(left*actor.position.x<5.08 and left*actor.position.x>4.78 and not field.channel.engaged,"physical barrier before record")
            await step(KEY_S,0,start.x)
        await turn(side*90.)
        await step(KEY_S,2,-8.318)
        await turn(left*90.)
        ok(field.call("_near_panel")==1-field.required and not field.cache_active,"still need valid archive after visiting threshold")

    func run_section(field:Node,i:int,jump:bool)->void:
        var z0:float=-9.245 if i==0 else -5.995
        var start:float=z0-1.21
        var end:float=z0+1.286
        await step(KEY_W,2,start)
        var low:=9.
        var high:=0.
        var seen:=0
        var down:=0
        input(KEY_W,true)
        if jump:input(KEY_SPACE,true)
        for j in 60:
            await physics_frame
            if j==4:input(KEY_SPACE,false)
            var z:=actor.position.z
            if z>z0-.47 and z<z0+.47:
                low=minf(low,actor.position.y-1.195)
                high=maxf(high,actor.position.y-1.195)
                if actor.is_on_floor():down+=1
                seen+=1
            if z>end:break
        input(KEY_SPACE,false)
        input(KEY_W,false)
        await ticks(4)
        print("AIR ",i," jump=",jump," n=",seen," floor=",down," height=",low,"..",high," landed=",actor.position)
        ok(seen>=12 and actor.is_on_floor() and actor.position.z<end+.09,"really traversed and landed behind strip "+str(i))
        ok((down==0 and low>.143 and high>.50) if jump else (down>10 and low<.01),"height samples independently validate contact")
        ok(field.channel.next_band==i+1,"one crossing of strip "+str(i))
        if not jump:ok(field.channel.failed,"miss revokes bonus")

    func across_lane(field:Node,n:int,side:float)->void:
        var branch=field.channel
        var wing:float=-side
        var x:=wing*8.78
        var z0:=actor.position.z
        var initial:=actor.position
        course_clock=active_ticks
        await step(KEY_W,2,-11.727)
        await turn(wing*90.)
        await ticks(9)
        if not selected("GATE",n):
            ok(cam.global_position.distance_to(before_gate.origin)<.012 and cam.global_basis.is_equal_approx(before_gate.basis),"same player eye at closed and open entrance")
        ok(branch.armed and branch.raised(0) and field.radar.locked&12==8,"room open but separate outlet still shut")
        ok(field.radar.marker.distance_to(Vector2(x,-11.75))<.02 and field.radar.optional,"reserve and bonus route separated")
        print("GATE VIEW ",before_gate," vs ",cam.global_transform)
        await shot("opened")
        if not issues.is_empty():return
        await step(KEY_W,0,x)
        await turn(wing*90.)
        await facing(0.,.376/.0022)
        await ticks(5)
        ok(branch.engaged and not branch.arrived and not branch.failed,"voluntary lane")
        await shot("lane")
        if selected("RETREAT",n):
            await facing(0.,-.376/.0022)
            await turn(side*90.)
            await step(KEY_S,0,initial.x)
            await turn(side*90.)
            await step(KEY_W,2,-12.49)
            ok(not branch.arrived and branch.wins==0 and not branch.raised(1),"turned back without lock or phantom prize")
            return
        if selected("DRAIN",n):
            await ticks(ceili(field.remaining*60.)+66)
            ok(field.remaining<=0. and branch.raised(1) and branch.wins==0,"timeout clears exit and cannot award")
            await shot("drained")
            await step(KEY_W,2,-3.779,172)
        else:
            await run_section(field,0,not selected("DROP1",n))
            await shot("first")
            ok(branch.wins==0 and not branch.arrived,"no partial award")
            if selected("GATE",n):
                await press(KEY_ESCAPE)
                var saved:=actor.global_transform
                var left:float=field.remaining
                await ticks(74)
                ok(paused and saved==actor.global_transform and left==field.remaining,"pause preserves live strip")
                await press(KEY_ESCAPE)
            await run_section(field,1,not selected("DROP2",n))
            var failure:=selected("DROP1",n) or selected("DROP2",n)
            ok(branch.arrived and branch.failed==failure and branch.wins==int(not failure),"once per crossing")
            ok(not branch.raised(1) and field.radar.locked&8==8 and branch.eligible()!=failure,"door not yet open during lift")
            await shot("landing")
            await step(KEY_W,2,-3.779)
        await facing(0.,-.376/.0022)
        await turn(wing*90.)
        await shot("outlet")
        await step(KEY_W,0,wing*3.68,143)
        await turn(wing*90.)
        ok(branch.raised(1) and field.radar.locked&12==0,"actual safe path through second gate")
        if selected("REPEAT",n):
            var once:int=branch.wins
            var target:float=actor.position.x
            await turn(wing*90.)
            await step(KEY_W,0,x)
            await turn(side*90.)
            await step(KEY_W,2,-11.78,150)
            await step(KEY_S,2,-3.775,150)
            await turn(side*90.)
            await step(KEY_W,0,target)
            await turn(wing*90.)
            ok(branch.crossings==1 and branch.wins==once,"re-entering from reverse awards no duplicate")
        got_track=branch.eligible()
        await step(KEY_W,2,-12.49)
        await shot("done")
        var actual:=active_ticks-course_clock
        print("CHANNEL MEASURE from ",initial," to ",actor.position," actual=",actual," ticks / ",actual/60.," s. Live=",field.remaining)
        ok(FileAccess.get_sha256(r.SERVICE_LOG)==previous_digest,"stamped data remains provisional until actual extraction")

    func fast_lock(field:Node,n:int,side:float)->bool:
        var gate=field.guard
        if spend_key(n):
            await step(KEY_W,2,-13.325)
            await step(KEY_A if side<0. else KEY_D,0,.4+1.175*side)
            ok(gate.panel_at(actor.position,-actor.global_basis.z)==2,"actual reader")
            await shot("reader")
            await hold(KEY_E,52)
            ok(gate.spent and gate.started and not gate.open,"reserved prior code only")
            await step(KEY_D if side<0. else KEY_A,0,.40)
            await ticks(54)
            await shot("short")
            return gate.open
        await shot("grate")
        await turn(side*90.)
        await step(KEY_W,0,side*7.135,153)
        await shot("junction")
        await turn(side*90.)
        await step(KEY_W,2,-8.55)
        await turn(-side*90.)
        await step(KEY_W,0,side*12.665)
        if selected("PICK",n):await retrieve(field,side)
        await turn(-side*90.)
        await step(KEY_W,2,-12.445)
        await turn(side*90.)
        ok(gate.panel_at(actor.position,-actor.global_basis.z)==1,"actual manual switch")
        await press(KEY_E)
        await turn(-side*180.)
        await ticks(73)
        await shot("back")
        await step(KEY_W,0,.4,295)
        await turn(side*90.)
        return gate.open and not gate.spent

    func post_deposit(field:Node,side:float)->void:
        var wing:float=-side
        var locked:float=field.remaining
        var strip=field.channel
        var flank:Key=KEY_D if wing>0. else KEY_A
        var opposite:Key=KEY_A if wing>0. else KEY_D
        await step(KEY_D,0,.395)
        await step(KEY_S,2,-12.43)
        await step(flank,0,wing*3.94)
        await step(KEY_S,2,-11.727)
        await turn(wing*90.)
        await ticks(9)
        ok(field.bank.sealed and strip.raised(1) and not strip.seeking(),"hands-free branch is open but has no time-free reward")
        await step(KEY_W,0,wing*8.78)
        await turn(wing*90.)
        for i in 2:
            var z:float=-10.455 if i==0 else -7.205
            await step(KEY_W,2,z)
            input(KEY_W,true)
            await hold(KEY_SPACE,4)
            await ticks(36)
            input(KEY_W,false)
            await ticks(4)
        await step(KEY_W,2,-3.779)
        await turn(wing*90.)
        await step(KEY_W,0,wing*3.68,143)
        await turn(wing*90.)
        await step(KEY_W,2,-12.49)
        await step(opposite,0,.396)
        await step(KEY_W,2,-20.144)
        ok(field.bank.sealed and locked==field.remaining and not strip.eligible() and strip.wins==0 and strip.crossings==0,"no bonus after banking, even if both bands crossed in air")



class SignalRun:
    extends RefCounted
    var host:SceneTree
    func _init(tree:SceneTree)->void:host=tree
    var root:Window:
        get:return host.root
    var current_scene:Node:
        get:return host.current_scene
    var paused:bool:
        get:return host.paused
    var physics_frame:Signal:
        get:return host.physics_frame
    var process_frame:Signal:
        get:return host.process_frame
    func quit(code:=0)->void:
        if code!=0:host.quit(code)
    func change_scene_to_file(path:String)->Error:return host.change_scene_to_file(path)

    ## Independent input checks for the reserve wing. Exercise a real avatar; never set transforms, balances or game timers.
    var r
    var actor:CharacterBody3D
    var cam:Camera3D
    var event
    var out:=""
    var tag:=""
    var issues:Array[String]=[]
    var checks:=0
    func ok(test:bool,label:String)->void:
        checks+=1
        print("OK " if test else "FAIL ",label)
        if not test:issues.append(label)
    func input(k:Key,down:bool)->void:
        var e:=InputEventKey.new()
        e.keycode=k;e.physical_keycode=k;e.pressed=down
        if k!=KEY_CTRL:e.ctrl_pressed=Input.is_physical_key_pressed(KEY_CTRL)
        Input.parse_input_event(e)
        Input.flush_buffered_events()
    func press(k:Key)->void:
        input(k,true)
        await process_frame
        input(k,false)
        await process_frame
    func walk(k:Key,axis:int,until:float,budget:=160)->bool:
        var start:=actor.global_position
        var signum:=signf(until-start[axis])
        var count:=0
        input(k,true)
        for i in budget:
            await physics_frame
            count+=1
            if (until-actor.global_position[axis])*signum<=0.:break
        input(k,false)
        await physics_frame
        var finish:=actor.global_position
        print("WALK ",OS.get_keycode_string(k)," ",start," -> ",finish," frames=",count)
        return absf(finish[axis]-until)<.085
    func hold(k:Key,count:int)->void:
        input(k,true)
        for i in count:await physics_frame
        input(k,false)
        await physics_frame
    func ticks(n:int)->void:
        for i in n:await physics_frame
    func click(key:String, shift:float=0.) -> void:
        if r.current_page=="main" and r._console_on():
            var choice:=key
            if key=="slots":choice="saves"
            for i in 5:
                if r.selected==choice:
                    await press(KEY_ENTER)
                    return
                await press(KEY_RIGHT)
            ok(false,"missing C2 action "+key)
            return
        if r._console_on():
            for i in (r.rows.size()+1):
                if r.selected==key:
                    await press(KEY_ENTER)
                    return
                await press(KEY_DOWN)
            ok(false,"missing C2 modal action "+key)
            return
        var b:Button=null
        for item in r.rows:
            if item.name==key: b=item
        if b==null: return
        var pos:Vector2=b.get_global_rect().get_center()+Vector2(shift,0)
        var motion:=InputEventMouseMotion.new()
        motion.position=pos
        motion.global_position=pos
        Input.parse_input_event(motion)
        await process_frame
        for state in [true,false]:
            var e:=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=state
            e.position=pos
            e.global_position=pos
            Input.parse_input_event(e)
            await process_frame
        await process_frame
    func facing(dx:float,dy:float)->void:
        var mouse:=InputEventMouseMotion.new()
        mouse.relative=Vector2(dx,dy)
        mouse.screen_relative=mouse.relative
        Input.parse_input_event(mouse)
        Input.flush_buffered_events()
        await process_frame
        await physics_frame
    var wave:=0

    var booth:Marker3D
    func leave()->void:
        await press(KEY_ESCAPE)
        await ticks(2)
        ok(paused and r.current_page=="pause","pause")
        await click("deck")
        await ticks(3)
        ok(r.current_page=="leave","confirmation")
        await click("leave")
        for i in 100:
            await process_frame
            if r.current_page=="main" and not r.changing:break
        ok(not paused and r.current_page=="main","normal return")
    func still(label:String)->void:
        if OS.get_environment("QA_SHOTS")!="1":return
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var frame:=root.get_texture().get_image()
        ok(frame.save_png(out+"/"+tag+"-"+label+".png")==OK,"viewport "+label)
        print("VIEW ",label," ",actor.global_position," ",cam.global_transform)
        RenderingServer.render_loop_enabled=false
    func booth_walk()->void:
        ok(await walk(KEY_W,2,-.41,83),"walk to rewards corridor")
        ok(await walk(KEY_D,0,3.04,95),"turn east")
        await turn(90.)
        print("BOOTH player=",actor.global_position," view=",-cam.global_basis.z," distance=",cam.global_position.distance_to(booth.global_position))

    func check_booth()->bool:
        if not await stage("h03_hub.tscn"):return false
        booth=current_scene.get_node("Shell").markers.get("rewards") as Marker3D
        var window=current_scene.get_node_or_null("ShiftRewards")
        ok(is_instance_valid(window) and window.ready_now and not window.at_hatch(),"reward reader only at its physical hatch")
        if window==null:return false
        print("XP ",r.service_runs," earnings=",r.earnings.wallet(r.service_runs)," tier=",r.earnings.tier," stock=",r.service_codes," banner=",window.banner.text," garage=",current_scene.garage.wallet)
        ok(current_scene.garage.wallet==8000,"stock demo value unchanged and separate")
        return issues.is_empty()
    func verify_ui()->void:
        var counter=current_scene.get_node("ShiftRewards")
        ok(counter.at_hatch() and counter.pane.visible and not counter.banner.visible,"offer visible only when looking at hatch")
        for label in [counter.stock,counter.detail,counter.caption,counter.action]:
            var size0:Vector2=label.get_minimum_size()
            var width:float=counter.pane.size.x-16.-label.position.x
            print("OFFER ",label.text," ",size0," / ",width)
            ok(size0.x<=width+1. and label.get_global_rect().end.y<counter.pane.get_global_rect().end.y,"label within receipt")
    func retreat()->void:
        await turn(-90.)
        ok(await walk(KEY_A,0,.02,75),"return to centre")
        ok(await walk(KEY_S,2,2.956,92),"return to spawn")
    var active_ticks:=0
    var measuring:=false
    func watch()->void:
        if measuring and not paused:active_ticks+=1
        if counting and not paused:running_ticks+=1
    var mode:=""
    var previous_digest:=""
    var traveled:=false
    func snapshot(expected:int,expected_tier:int,expected_logs:int,expected_codes:int,due:bool,bonuses:int)->void:
        var item=ConfigFile.new()
        var amount:int=25*expected-[0,25,75,150][expected_tier]
        var read_status:=item.load(r.SERVICE_LOG)
        ok(read_status==OK and r.service_runs==expected and r.service_logs==expected_logs and r.service_codes==expected_codes,"exact live earnings and progress")
        ok(r.service_due==due and r.service_bonuses==bonuses and r.d14_complete and not r.completed,"old contract and tutorial preserved")
        ok(not r.earnings.blocked and r.earnings.tier==expected_tier and r.earnings.wallet(expected)==amount and r.earnings.seconds()==[26,38,46,50][expected_tier],"progress and earned-only wallet")
        ok(item.get_value("shifts","exits",-1)==expected and item.get_value("shifts","recovered",-1)==expected_logs and item.get_value("shifts","codes",-1)==expected_codes,"correct exits, records and codes on disk")
        ok(item.get_value("dispatch","buffer",0)==expected_tier and item.get_value("shifts","due",false)==due and item.get_value("shifts","bonuses",0)==bonuses,"tier and pending state on disk")
        print("CHECKPOINT ",mode," exits=",r.service_runs," recovered=",r.service_logs," codes=",r.service_codes," due=",r.service_due," bonuses=",r.service_bonuses," XP=",amount," tier=",r.earnings.tier," time=",r.earnings.seconds()," sha=",FileAccess.get_sha256(r.SERVICE_LOG))
    func approach_agent()->void:
        ok(await walk(KEY_W,2,-3.358,152),"approach the east station from spawn")
        ok(await walk(KEY_D,0,2.408,58),"walk off central axis to operator")
        await turn(45.)
    func store_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_COLLECT").split(",")
    func spend_key(n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_SPEND").split(",")

    func report()->void:
        print("RINGS primary=",totals," optional=",choices," samples=",samples," spans=",sections," solves=",all_solves," solve_us=",solve_time," jobs=",state)
        print("RESULT ",checks," shift assertions, issues ",issues)
        quit(0 if issues.is_empty() else 8)
    func stage(path:String)->bool:
        for i in 360:
            await process_frame
            if r.current_page=="play" and not r.changing and current_scene!=null and current_scene.scene_file_path.ends_with(path):break
            if r.current_page=="error":break
        var pass0:bool=current_scene!=null and current_scene.scene_file_path.ends_with(path) and not r.changing
        ok(pass0,"live scene "+path)
        if not pass0:return false
        await ticks(11)
        actor=current_scene.get_node("Player")
        cam=actor.get_node("Camera")
        ok(actor.is_on_floor() and root.get_camera_3d()==cam,"physical actor in "+path)
        print("ARRIVED ",current_scene.scene_file_path," ",actor.position," ",actor.rotation)
        return true
    func shot(name0:String)->void:
        await host.call("encounter",wave,name0)
        if name0 in ["decoder","decoding","voice","offered","expired","countdown","again","relay","lit","through","fork","offer","deposited","bend","locker","claim","picked","briefing","gallery","panel","record","grate","reader","junction","bypass","collector","breaker","lift","back","holding","short","goal","power","gate","opening","pass"]:
            await ticks(2)
            inspect(name0)
        if OS.get_environment("QA_SHOTS")!="1" or not str(wave) in OS.get_environment("ROUTE_SHOOT").split(","):return
        if not name0 in OS.get_environment("QA_PHOTOS").split(","):return
        name0=str(wave)+"-"+name0
        var delta:float=0.
        if name0.ends_with("offer") or name0.ends_with("claim") or name0.ends_with("picked") or name0.ends_with("deposited"):delta=.102
        if name0.ends_with("breaker") or name0.ends_with("holding"):delta=.206
        if name0 in ["gate","pass"]:delta=.212
        if delta>0.:await facing(0.,delta/.0022)
        RenderingServer.render_loop_enabled=true
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        print("FRAME ",name0," ",image.get_size()," ",cam.global_transform)
        ok(image.save_png(out+"/"+tag+"-"+name0+".png")==OK,"real view "+name0)
        RenderingServer.render_loop_enabled=false
        if delta>0.:await facing(0.,-delta/.0022)

    func turn(degrees:float)->void:
        await facing(deg_to_rad(degrees)/.0022,0.)
    func departure(n:int)->void:
        var link:=current_scene.get_node_or_null("ServiceLink")
        ok(link!=null and link.get("armed")==true and not link.call("at_door"),"hub marker active, distance enforced")
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"E at spawn cannot launch")
        if n==0:
            await press(KEY_M)
            ok(paused and r.current_page=="map","live hub map")
            await shot("plan")
            await press(KEY_ESCAPE)
            ok(not paused and r.current_page=="play","return from hub plan")
        ok(await walk(KEY_W,2,-4.795,208),"hub spawn to expedition threshold")
        ok(link.call("at_door"),"near door facing front")
        # Compare only after the one-shot welcome banner has timed out in both views.
        await ticks(240)
        var anchor:=actor.global_transform
        var head:=cam.global_transform
        await shot("front")
        input(KEY_CTRL,true)
        await ticks(15)
        ok(link.call("at_door") and link.label.visible,"exit remains offered at low height")
        ok(absf(cam.position.y-.89)<.0001 and absf(actor.get_node("Capsule").shape.height-1.04)<.0001,"eye and body down at portal")
        await shot("low")
        await press(KEY_ESCAPE)
        ok(r.current_page=="pause" and paused,"pause while ducking")
        input(KEY_CTRL,false)
        await frames_for_pause(9)
        ok(absf(cam.position.y-.89)<.0001 and actor.global_transform.is_equal_approx(anchor),"paused controller does not process release")
        await press(KEY_ESCAPE)
        await ticks(15)
        ok(r.current_page=="play" and not paused and cam.global_transform.is_equal_approx(head),"stand after release while paused")
        await shot("release")
        input(KEY_CTRL,true)
        await ticks(12)
        await turn(180.)
        await press(KEY_E)
        ok(r.current_route==r.HUB and not r.changing,"back to door ignored")
        await turn(-180.)
        ok(link.call("at_door") and absf(cam.position.y-.89)<.001,"facing exit while ducking")
        await press(KEY_E)
        input(KEY_CTRL,false)
        ok(r.changing or r.current_route==r.SERVICE,"dispatch by E while crouched")
    func frames_for_pause(count:int)->void:
        for step in count:await process_frame

    func step(k:Key,axis:int,pos:float,limit:int=190)->bool:
        var check0:=await walk(k,axis,pos,limit)
        ok(check0,"reached "+str(pos))
        if not check0:print("MISSED ",actor.position," ",actor.rotation)
        return check0

    func to_lock(field:Node,n:int,side:float)->bool:
        var reserve=field.get("guard")
        var slot_x:=.4+1.175*side
        var inward:Key=KEY_A if side>0. else KEY_D
        var outward:Key=KEY_D if side>0. else KEY_A
        var old_stock:int=r.service_codes
        ok(reserve.stock==old_stock and reserve.dir==side and reserve.racks.size()==2,"correct mirrored chamber and prior stock")
        await ticks(14)
        await shot("grate")
        await hold(KEY_W,47)
        ok(actor.position.z> -14.15 and not reserve.started,"generator access physically barred")
        await step(KEY_S,2,-13.325)
        await step(outward,0,slot_x)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==2,"reader approached from inside")
        await shot("reader")
        await press(KEY_E)
        await ticks(12)
        ok(not reserve.charging and not reserve.started and not reserve.spent,"tap never spends")
        if old_stock==0:
            await hold(KEY_E,57)
            ok(not reserve.started and not reserve.spent,"newly collected record is not a key until extraction")
        if spend_key(n):
            await hold(KEY_E,26)
            await ticks(4)
            ok(not reserve.charging and not reserve.started and reserve.held==0.,"partial E hold releases cleanly")
            input(KEY_E,true)
            await ticks(16)
            ok(reserve.charging and reserve.held>0.,"hold active")
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(32)
            ok(paused and not reserve.charging and not reserve.started,"pause resets hold without spending")
            await press(KEY_ESCAPE)
            await ticks(9)
            input(KEY_E,true)
            await ticks(14)
            await turn(side*90.)
            await ticks(49)
            input(KEY_E,false)
            ok(not reserve.started and not reserve.charging,"looking away cancels hold")
            await turn(-side*90.)
            await ticks(8)
            input(KEY_E,true)
            await ticks(19)
            await shot("holding")
            await ticks(38)
            input(KEY_E,false)
            ok(reserve.started and reserve.spent and not reserve.open and reserve.paid_calls==1,"deliberate input reserves a key once")
            if not reserve.started:return false
            await shot("unlock")
            await ticks(81)
            await press(KEY_E)
            ok(reserve.open and reserve.strokes==1 and reserve.free_calls==0,"paid gate opened exactly once")
            ok(r.service_codes==old_stock,"cost not committed before extraction")
            await step(inward,0,.399)
            await step(KEY_S,2,-12.561)
            await ticks(9)
            await shot("short")
            return true
        await step(KEY_S,2,-12.46)
        await turn(side*90.)
        await shot("entrance")
        await step(KEY_W,0,side*7.135,225)
        await shot("junction")
        await hold(KEY_W,62)
        ok(absf(actor.position.x)<9.50 and absf(actor.position.x)>9.16 and not reserve.open,"direct return is barred")
        await press(KEY_E)
        ok(not reserve.started,"cannot activate through cage")
        if not issues.is_empty():return false
        await step(KEY_S,0,side*7.119)
        if mode=="pair":
            var x0:=actor.position.x
            await step(KEY_S,0,side*.41,164)
            var x1:=actor.position.x
            await step(KEY_W,0,side*7.119,164)
            print("RETRACE distance=",absf(x0-x1)+absf(actor.position.x-x1)," position=",actor.position," remaining=",field.remaining)
        await turn(side*90.)
        await shot("bypass")
        await step(KEY_W,2,-8.55,145)
        await turn(-side*90.)
        await shot("collector")
        await step(KEY_W,0,side*12.665,144)
        if selected("PICK",n):
            await retrieve(field,side)
            if not issues.is_empty():return false
        await turn(-side*90.)
        await shot("endcap")
        await step(KEY_W,2,-12.445,154)
        await turn(side*90.)
        ok(reserve.panel_at(actor.position,-actor.global_basis.z)==1,"facing reserve switch via full loop")
        await shot("breaker")
        await press(KEY_E)
        await press(KEY_E)
        ok(reserve.started and not reserve.spent and not reserve.open and reserve.free_calls==1,"manual release takes no code")
        if not reserve.started:return false
        await turn(-side*180.)
        await ticks(25)
        await shot("lift")
        await ticks(66)
        ok(reserve.open and reserve.strokes==1 and reserve.paid_calls==0 and reserve.racks[1].position.y>3.42,"both gates fully raised")
        if selected("DECODE",n):
            await turn(-side*180.)
            await ticks(8)
            await decode(field,side)
            if not issues.is_empty():return false
            await turn(side*180.)
        await shot("back")
        await step(KEY_W,0,.4,292)
        await turn(side*90.)
        ok(r.service_codes==old_stock,"manual path preserves earlier keys")
        await shot("main")
        if field.contract!=null and field.contract.phase==2 and field.bank.picked and not field.contract.decoded:
            await ticks(9)
            inspect("missed")
            ok(field.radar.job=="power" and absf(field.radar.marker.x)>12. and absf(actor.position.x)<.52 and field.radar.shortcut.size()>77,"crossed physical return route and retained optional response")
        return true

    func shift(n:int)->void:
        var field:=current_scene
        var power:Node3D=field.get("power")
        var req:int=field.get("required")
        var side:float=-1. if req==0 else 1.
        var flank:Key=KEY_A if req==0 else KEY_D
        var across:Key=KEY_D if req==0 else KEY_A
        ok(req==n%2 and not field.connected and not power.get("powered"),"current shift and selected line")
        if not field.get("radar") or not field.radar.good:ok(false,"layout ready");return
        if n==0:
            await press(KEY_M)
            ok(not paused and not field.radar.visible and r.current_page=="play","M hides radar without pausing")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(paused and not field.radar.visible and r.current_page=="pause","M in pause ignored")
            await press(KEY_ESCAPE)
            await press(KEY_M)
            ok(not paused and field.radar.visible and not r.changing,"M restores solely mission radar")
        await shot("briefing")
        await press(KEY_F)
        ok(field.headlamp.visible,"F on")
        await step(KEY_W,2,-3.52)
        await step(flank,0,side*3.67)
        await shot("gallery")
        await step(KEY_W,2,-8.27)
        await turn(side*90.)
        await step(KEY_W,0,side*4.151)
        ok(field.call("_near_panel")==req,"approached primary line")
        await shot("panel")
        await press(KEY_E)
        await press(KEY_E)
        ok(field.connected and field.switch_count==1,"line activated exactly once")
        if not field.connected:return
        await turn(-side*90.)
        await step(KEY_W,2,-12.49)
        if store_key(n):
            await step(across,0,-side*3.914)
            await step(KEY_S,2,-8.318)
            await turn(-side*90.)
            ok(field.call("_near_panel")==1-req,"crossed the return arm to auxiliary panel")
            measuring=true
            await press(KEY_E)
            await ticks(4)
            ok(field.get("cache_active")==true,"physically collected the optional archive")
            ok(field.remaining>=float(field.record_limit)-.19 and field.remaining<=float(field.record_limit) and field.timer.text.contains(str(field.record_limit)+" с"),"pickup starts at advertised duration")
            print("AT RECORD ",field.remaining," ",field.timer.text," ",actor.position)
            await shot("record")
            await press(KEY_ESCAPE)
            var lock:float=field.get("remaining")
            await ticks(55)
            ok(r.current_page=="pause" and paused and absf(field.get("remaining")-lock)<.01,"paused reserve timer stays fixed")
            await press(KEY_ESCAPE)
            await ticks(9)
            ok(not paused and field.get("remaining")<lock-.075,"resume timer")
            await turn(side*90.)
            await step(KEY_W,2,-12.49)
        await step(KEY_A if actor.position.x>.404 else KEY_D,0,.404)
        if n>0 and not await to_lock(field,n,side):
            ok(false,"reserve test interrupted");return
        if not issues.is_empty():return
        await shot("goal")
        await step(KEY_W,2,-14.83)
        await shot("machine")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        await ticks(9)
        await shot("switch")
        await press(KEY_E)
        ok(power.get("starting")==true and not power.get("powered"),"generator spins up")
        await ticks(84)
        ok(power.get("powered") and power.get("activation_count")==1,"original generator hot")
        await shot("power")
        if not power.get("powered"):return
        if selected("LIGHT",n):
            await light(field,side)
            if not issues.is_empty():return
        await turn(-90.)
        await step(KEY_A,0,.346)
        await step(KEY_W,2,-20.144)
        if selected("BANK",n):
            await deposit(field,n)
            if not issues.is_empty():return
        await step(KEY_D,0,.736)
        await step(KEY_W,2,-21.41)
        await shot("gate")
        await press(KEY_E)
        ok(power.get("opening") and not power.get("opened"),"E starts real airlock")
        await ticks(29)
        await shot("opening")
        await ticks(60)
        ok(power.get("opened") and power.get("barrier").disabled,"airlock travel before clearance")
        await step(KEY_A,0,.01)
        await shot("pass")
        traveled=field.cache_active and field.remaining>0.
        if counting:
            var actual:float=field.contract.clock
            print("FINAL CLOCK ",actual," counted ",running_ticks," ticks ",running_ticks/60.," s")
            ok(absf(22.-running_ticks/60.-actual)<.065 and field.contract.flashed and field.contract.live,"independent timer at real exit")
        if measuring and not field.bank.sealed:
            var predicted:float=maxf(0.,field.record_limit-float(active_ticks)/60.)
            print("TIME VERIFICATION ",active_ticks," ticks ",active_ticks/60.," seconds forecast=",predicted," actual=",field.remaining)
            ok(absf(predicted-field.remaining)<.082,"independent unpaused clock matches live deadline")
        print("AT PASS ",field.remaining," ",field.timer.text," ",actor.position," got=",traveled)
        ok(FileAccess.get_sha256(r.SERVICE_LOG)==previous_digest,"open threshold alone never awards")
        if mode=="abort":
            await leave()
            return
        input(KEY_W,true)
        for i in 64:
            await physics_frame
            if not is_instance_valid(actor) or r.changing:break
        input(KEY_W,false)
        measuring=false
        print("SENSOR ",active_ticks," unpaused ticks / ",active_ticks/60.," s")
        ok(r.changing or r.current_route==r.HUB,"physically crossed airlock to end trip")
    var totals:=0
    var samples:=0
    var sections:=0
    var all_solves:=0
    var solve_time:=0
    var choices:=0
    var state:Dictionary={}

    func verify_path(route:PackedVector2Array,position:Vector3,dest:Vector2,sidepath:=false)->bool:
        if route.size()==0:
            print("PATH EMPTY ",wave," player=",position," goal=",dest)
            return false
        var origin:=Vector2(position.x,position.z)
        if route[0].distance_to(origin)>1.065 or route[-1].distance_to(dest)>.452:
            print("PATH DISPLACED ",route[0],origin,route[-1],dest)
            return false
        var physics:=actor.get_world_3d().direct_space_state
        var sensor:=PhysicsShapeQueryParameters3D.new()
        var body:=actor.get_node("Capsule") as CollisionShape3D
        sensor.shape=body.shape
        sensor.exclude=[actor.get_rid()]
        sensor.collision_mask=actor.collision_mask
        var support:=PhysicsRayQueryParameters3D.new()
        support.exclude=[actor.get_rid()]
        support.collision_mask=actor.collision_mask
        var length:=0.
        for i in route.size():
            var spot:=route[i]
            var point:=Vector3(spot.x,1.195,spot.y)
            support.from=point+Vector3.UP*.07
            support.to=point-Vector3.UP*.11
            var floor_hit:=physics.intersect_ray(support)
            if not floor_hit or absf(floor_hit.position.y-point.y)>.025:
                print("NO FLOOR ",point, " ",floor_hit)
                return false
            sensor.transform=Transform3D(Basis(),point+body.position+Vector3.UP*.022)
            sensor.motion=Vector3.ZERO
            var contacts:=physics.intersect_shape(sensor,1)
            if contacts:
                print("TOUCH ",point," ",contacts[0].collider.get_path())
                return false
            if i+1<route.size():
                var v:=route[i+1]-route[i]
                if v.length()>.211:return false
                length+=v.length()
                sensor.motion=Vector3(v.x,0.,v.y)
                var hit:=physics.cast_motion(sensor)
                if hit.size()!=2 or hit[0]<.999:
                    print("PATH OBSTRUCTED ",point," ",v," ",hit)
                    return false
                sections+=1
            samples+=1
        print("TRACE ",wave," ",("OPTION" if sidepath else "PRIMARY")," ",route.size()," start ",route[0]," end ",route[-1]," metres ","%.3f"%length)
        return true

    func inspect(point:String)->void:
        var field=current_scene
        var radar=field.radar
        var reserve=field.guard
        var power=field.power
        var pos:=actor.global_position
        var body:=actor.get_node("Capsule") as CollisionShape3D
        var mask:=0
        var main_blocked:=false
        if reserve!=null:
            var i:=0
            for gate in reserve.racks:
                var shape:=gate.get_child(0) as CollisionShape3D
                var low:=shape.global_position.y-(shape.shape as BoxShape3D).size.y*.5
                if not reserve.open or low<1.195+body.shape.height+.02:
                    mask|=1<<i
                    main_blocked=true
                i+=1
        if not power.barrier.disabled or not power.opened:mask|=1<<(0 if reserve==null else 2)
        var expect:="line"
        if field.connected:
            if main_blocked:expect="lifting" if reserve.started else "switch"
            elif not power.powered:expect="power"
            elif mask!=0:expect="lever"
            else:expect="exit"
        var leg=field.contract
        var waiting:bool=leg!=null and leg.phase==2 and field.bank.picked and reserve.open and not leg.decoded
        var fallback_path:bool=waiting and pos.x*reserve.dir<=5.25
        var record_path:bool=leg!=null and leg.phase==1 and field.connected and not field.cache_active and expect!="lifting" and not (field.bank.due and not field.bank.picked and pos.z> -15.2)
        if waiting and not fallback_path:expect="decode"
        if leg!=null and leg.phase==3 and leg.live and not leg.flashed:expect="signal"
        if leg!=null:
            ok(leg.brief.get_global_rect().end.x<radar.get_global_rect().position.x-5. and leg.brief.get_global_rect().end.y<root.size.y*.25,"signal UI clear "+leg.brief.text)
        var parcel:bool=field.bank.due and not field.bank.picked and field.connected and (pos.z> -15.2 or (leg!=null and leg.phase==2)) and expect!="lifting"
        var reader:bool=bool(reserve!=null and reserve.stock>0 and expect=="switch")
        var mail:bool=field.bank.can_bank() and not field.bank.sealed
        var start_signal:bool=power.powered and leg!=null and leg.phase==3 and not leg.live and not field.bank.can_bank()
        var other:bool=(reader or parcel or mail or start_signal or fallback_path or record_path) and expect not in ["signal","decode"]
        if fallback_path and not mail:
            ok(radar.aside=="Ответ" and absf(radar.marker.x)>12. and "Щит резерва" not in field.brief.text,"normal way out + optional reply marked separately")
        if record_path:
            ok(radar.aside=="Запись 50 с" and absf(radar.marker.x)>3.72 and radar.marker.x*reserve.dir<0.,"actual upgraded buffer and alternate line marked")
        if parcel and (not reader or absf(pos.x)>5.05 or (leg!=null and leg.phase==2)) and expect!="signal":ok(radar.aside=="Тайник +2",point+" route reaches pending locker")
        if mail and expect not in ["decode","signal"]:ok(radar.aside=="В тайник",point+" deposit route available before choice")
        var ahead:=-cam.global_basis.z
        var delta:Vector2=radar.screen(Vector2(pos.x,pos.z))-radar.screen(radar.source)
        print("SCOPE ",wave," ",point," ",radar.job," mask=",radar.locked," expected=",mask," live=",radar.source," hud=",radar.get_global_rect()," drift=",delta.length())
        ok(radar.good and radar.visible and radar.active and radar.job==expect and radar.locked==mask,point+" state and blockers")
        ok(delta.length()<1.65 and radar.heading.dot(Vector2(ahead.x,ahead.z).normalized())>.997,point+" movement and facing")
        ok(radar.get_global_rect().position.x>0. and root.size.x-radar.get_global_rect().end.x>=10. and radar.get_global_rect().end.y<root.size.y-65.,point+" unobstructed right inset")
        if reserve:ok(not radar.get_global_rect().intersects(field.code_plate.get_global_rect()),point+" top status stays clear")
        if expect=="lifting":
            ok(radar.route.is_empty() and radar.shortcut.is_empty(),point+" no line through moving bars")
        else:
            ok(verify_path(radar.route,pos,radar.finish),point+" physical chain")
            totals+=1
        if other:
            ok(verify_path(radar.shortcut,pos,radar.marker,true),point+" optional path")
            choices+=1
        else:ok(radar.shortcut.is_empty(),point+" no phantom code lane")
        state[expect]=1
        if point=="grate" or point=="junction":
            var crossed:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y> -9.36:crossed=true
            ok(crossed,point+" detour behind core")
        if point=="back" and expect=="decode":
            # A player who skips a live receiver still sees it, but can physically leave.
            ok((mask&3)==0 and radar.finish.distance_to(Vector2(pos.x,pos.z))<.51 and radar.aside.is_empty(),"missed reply still marked at the nearby open panel")
        elif point=="back":
            var came_back:=false
            for p in radar.route:
                if absf(p.x)>9.24 and absf(p.x)<10.25 and p.y< -11.6:came_back=true
            ok(came_back,point+" newly open return aisle")
        if leg!=null and leg.phase==2:
            var to_locker:bool=field.connected and not field.bank.picked and field.bank.due and expect!="lifting"
            var to_reader:bool=waiting and expect!="lifting"
            var intent:bool=to_locker or to_reader
            ok(radar.follows_reply()==intent,point+" story wins only until reply")
            if intent:
                var goal_label:="Тайник" if to_locker else "Ответ"
                ok(radar.lead_title()==goal_label,point+" selected goal")
                var true_target:Vector3=field.bank.target if to_locker else reserve.control
                var true_dest:=Vector2(true_target.x,true_target.z)
                var main_path:PackedVector2Array=radar.lead_chain()
                ok(not main_path.is_empty() and main_path[-1].distance_to(true_dest)<1.21,point+" lead route contacts real destination")
                if to_locker:ok("тайник" in field.brief.text,point+" headline tracks unretrieved answer")
                if point=="collector":ok("бирюзовой" in field.objective.text and "Следуй по жёлтой" not in field.objective.text,"no contradictory sign at the turn")
                if point=="pass":
                    ok("этап" in field.objective.text and "порогом" in field.objective.text,"explicit cost at threshold")
            else:
                ok(radar.lead_title()==radar.label and radar.lead_chain()==radar.route,point+" exact standard route")
        if point=="pass":
            all_solves+=radar.solves
            solve_time+=radar.path_cost_us
            print("MEASURE ",wave," ",radar.solves," solves in ",radar.path_cost_us," usec")

    func selected(kind:String,n:int)->bool:
        return str(n) in OS.get_environment("ROUTE_"+kind).split(",")

    func deposit(field:Node,n:int)->void:
        var bank=field.bank
        var stats:=Vector3i(r.service_runs,r.service_logs,r.service_codes)
        var initial:bool=r.service_due
        await ticks(4)
        ok(bank.can_bank() and not bank.sealed,"record alive near physical deposit")
        if not bank.can_bank():return
        await shot("fork")
        await turn(-90.)
        await step(KEY_W,0,-.496)
        await ticks(6)
        var note:String=bank.hint(actor.position,-actor.global_basis.z)
        print("OFFER ",note," / remaining=",field.remaining)
        ok(field.objective.text==note,"the displayed choice is not covered by an old activation message")
        ok("сейчас" in note and "+1" in note and "+2" in note and "обход" in note and "следующей смене" in note,"both outcomes visible before action")
        await shot("offer")
        if n==0 or selected("EXHAUSTIVE",n):
            await press(KEY_E)
            await ticks(4)
            ok(not bank.sealed and not bank.holding and bank.deposits==0,"short tap leaves the record in hand")
            input(KEY_E,true)
            await ticks(14)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(12)
            ok(paused and not bank.sealed and not bank.holding,"pause aborts uncommitted hold")
            await press(KEY_ESCAPE)
            await ticks(6)
            input(KEY_E,true)
            await ticks(14)
            await turn(90.)
            await ticks(40)
            input(KEY_E,false)
            ok(not bank.sealed and bank.deposits==0,"turn away before confirming protects record")
            await turn(-90.)
        input(KEY_E,true)
        await ticks(43)
        var left:float=field.remaining
        await ticks(27)
        input(KEY_E,false)
        ok(bank.sealed and bank.deposits==1 and left>0. and absf(field.remaining-left)<.001,"single deposit protects remaining time")
        if n==0 or selected("EXHAUSTIVE",n):
            await hold(KEY_E,41)
            await ticks(8)
            ok(not bank.sealed and bank.returns==1 and field.remaining<left and field.remaining>left-.41,"undo returns the timed record without resetting time")
            await hold(KEY_E,43)
            ok(bank.sealed and bank.deposits==2 and bank.returns==1,"sealed again exactly once")
        ok(Vector3i(r.service_runs,r.service_logs,r.service_codes)==stats and r.service_due==initial,"deposit does not change profile before crossing")
        await shot("deposited")
        await turn(90.)

    func retrieve(field:Node,side:float)->void:
        var bank=field.bank
        ok(bank.due and not bank.picked and field.radar.floors.size()==6,"two physical side-aisle slabs exist only when due")
        var start:=actor.global_position
        var count:int=r.service_codes
        var distance:=0.
        await shot("bend")
        if not await step(KEY_W,0,17.737*side,155):return
        distance+=actor.global_position.distance_to(start)
        var corner:=actor.global_position
        await turn(side*90.)
        await shot("locker")
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"cannot claim from beyond reach")
        if not await step(KEY_W,2,-5.225,105):return
        distance+=actor.global_position.distance_to(corner)
        await turn(180.)
        await press(KEY_E)
        ok(not bank.picked and bank.claims==0,"must face locker")
        await turn(-180.)
        await ticks(5)
        ok(bank._port(actor.position,-actor.global_basis.z)==2,"reached the physical locker")
        await shot("claim")
        await press(KEY_E)
        await ticks(5)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"pickup remains provisional")
        await shot("picked")
        await press(KEY_E)
        await ticks(7)
        ok(bank.picked and bank.claims==1 and r.service_codes==count,"second activation grants nothing")
        await turn(side*180.)
        var outbound:=actor.global_position
        if not await step(KEY_W,2,-8.519,115):return
        distance+=outbound.distance_to(actor.global_position)
        var after_turn:=actor.global_position
        await turn(-side*90.)
        if not await step(KEY_W,0,side*12.698,150):return
        await turn(side*180.)
        await ticks(4)
        distance+=actor.global_position.distance_to(after_turn)
        print("DETOUR input length along two axes ",distance," side=",side," end=",actor.global_position)
        ok(distance>15.85 and actor.global_position.distance_to(start)<.165 and actor.is_on_floor(),"physical extra out-and-back with a real bend, no warp")
    var counting:=false
    var running_ticks:=0
    func decode(field:Node,side:float)->void:
        var mission=field.contract
        ok(mission!=null and mission.phase==2 and mission.need_decode() and mission.at_reserve(),"reply requires live physical panel after lift")
        ok(field.radar.job=="decode" and "Расшифровать" in field.objective.text,"approach and E on the correct terminal")
        await shot("decoder")
        if selected("EXHAUSTIVE",wave):
            await press(KEY_E)
            await ticks(7)
            ok(not mission.decoded and not mission.pending,"tap never decodes")
            input(KEY_E,true)
            await ticks(17)
            await press(KEY_ESCAPE)
            input(KEY_E,false)
            await ticks(49)
            ok(paused and not mission.decoded and not mission.pending and mission.held==0.,"pause cancels answer")
            await press(KEY_ESCAPE)
            await ticks(8)
            input(KEY_E,true)
            await ticks(15)
            await turn(side*90.)
            await ticks(42)
            input(KEY_E,false)
            ok(not mission.decoded and mission.held==0. and not mission.at_reserve(),"turn away breaks signal")
            await turn(-side*90.)
            await ticks(6)
        input(KEY_E,true)
        await ticks(23)
        ok(not mission.decoded and mission.pending and mission.held>.29 and mission.held<.49,"hold on receiver")
        await shot("decoding")
        await ticks(44)
        input(KEY_E,false)
        await ticks(7)
        ok(mission.decoded and not mission.need_decode() and mission.attempts==1 and field.radar.job=="power","decoded, return to power")
        await shot("voice")
        await hold(KEY_E,55)
        ok(mission.attempts==1 and r.earnings.step==2,"no duplicate or early advancement")
    func light(field:Node,side:float)->void:
        var mission=field.contract
        ok(mission!=null and mission.phase==3 and mission.at_beacon() and not mission.live and mission.tries==0,"power-on is not countdown start")
        print("TRANSMITTER ",mission.transmitter," actual ",actor.position," looking ",field._front()," hint ",field.objective.text)
        if not issues.is_empty():return
        await ticks(90)
        ok(not mission.live and "22 с" in field.objective.text and "Начать" in field.objective.text,"player knows stakes before second E")
        await shot("offered")
        await turn(-90.)
        await press(KEY_E)
        await ticks(8)
        ok(not mission.live and mission.tries==0,"turn away denies early start")
        await turn(90.)
        if selected("EXPIRE",wave):
            await press(KEY_E)
            await ticks(87)
            ok(mission.live and mission.clock<21. and not mission.flashed and mission.tries==1,"first start")
            await press(KEY_E)
            ok(mission.tries==1 and mission.clock<21.,"cannot refresh a live session by double press")
            await press(KEY_ESCAPE)
            var freeze:float=mission.clock
            await press(KEY_E)
            await ticks(234)
            ok(paused and absf(freeze-mission.clock)<.0001 and not mission.flashed,"pause freezes beacon")
            await press(KEY_ESCAPE)
            await ticks(1431)
            ok(not paused and not mission.live and mission.clock==0. and not mission.flashed and mission.expired and r.earnings.step==3,"expiration costs no item or stage")
            ok(field.radar.aside=="Повтор" and "Повторить" in field.objective.text,"in-place retry offered")
            await shot("expired")
            if selected("WITHDRAW",wave):return
        var before:int=mission.tries
        counting=true
        running_ticks=0
        await press(KEY_E)
        await ticks(3)
        ok(mission.live and not mission.flashed and mission.clock>21.8 and mission.tries==before+1 and field.radar.job=="signal","beacon starts only from deliberate E")
        await shot("countdown")
        await turn(-90.)
        await step(KEY_A,0,.395)
        await step(KEY_S,2,-12.55)
        await shot("again")
        if selected("WRONG",wave):
            await step(KEY_D if side<0. else KEY_A,0,-3.93*side)
            await step(KEY_S,2,-8.306)
            await turn(-side*90.)
            ok(field._near_panel()!=field.required and field._near_panel()>=0,"reached the opposite panel")
            await press(KEY_E)
            ok(not mission.flashed and mission.live and field.cache_active,"wrong panel cannot transmit; optional record preserved")
            await turn(side*90.)
            await step(KEY_W,2,-12.554)
            await step(KEY_A if side<0. else KEY_D,0,.402)
        await step(KEY_A if side<0. else KEY_D,0,3.963*side)
        await step(KEY_S,2,-8.302)
        await turn(side*90.)
        await ticks(5)
        ok(field._near_panel()==field.required and not mission.flashed and "Передать" in field.objective.text,"return to start terminal over real floor")
        await shot("relay")
        await press(KEY_E)
        await press(KEY_E)
        await ticks(6)
        ok(mission.flashed and mission.activations==1 and field.radar.job=="lever" and field.switch_count==1,"real beacon, no duplicate power")
        await shot("lit")
        await turn(-side*90.)
        await step(KEY_W,2,-12.493)
        await step(KEY_D if side<0. else KEY_A,0,.411)
        await shot("through")
        await step(KEY_W,2,-17.38)
        await step(KEY_D,0,1.26)
        await turn(90.)
        ok(mission.at_beacon() and mission.live and mission.tries==before+1 and mission.clock>1.,"return to powered checkpoint")
        print("TOUCH time ",running_ticks," estimate ",running_ticks/60.," remaining ",mission.clock)



var out:=""
var r
var audits:=0
var frames:=0
var issues:Array=[]
var tests:=0
func _initialize()->void: audit.call_deferred()
func ok(value:bool,msg:String)->bool:
    audits+=1
    if not value:
        issues.append(msg)
        print("FAILED-AUDIT ",msg)
    return value
func photo(stamp:String)->void:
    var before:=RenderingServer.render_loop_enabled
    RenderingServer.render_loop_enabled=true
    for i in 3:await process_frame
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    var path:=out+"/"+stamp+".png"
    ok(image!=null and image.save_png(path)==OK,"save "+stamp)
    RenderingServer.render_loop_enabled=before
    frames+=1
    print("PLATE ",stamp," size=",image.get_size())
func encounter(wave:int,spot:String)->void:
    if current_scene==null or not current_scene.scene_file_path.ends_with("Sortie.tscn") or not current_scene.radar:return
    var z=current_scene
    var note:String=z.contract.brief.text if z.contract!=null else ""
    print("OBS|",wave+1,"|",spot,"|",z.brief.text,"|",note,"|",z.radar.label,"|",z.radar.aside,"|",z.objective.text,"|",z.timer.text,"|",z.actor.position)
    if spot=="gate":
        print("FIELD-KEY ",wave+1," ",z.actor.global_transform," ",z.eye.global_transform," owner=",z.power.hint(z.actor.position,z._front())," visible=",z.objective.text," flash=",z.note_left," retained=",z.bank.sealed)
        if OS.get_environment("VISIT_NEW")=="1":
            ok(z.objective.text==z.power.hint(z.actor.position,z._front()) and "E " in z.objective.text,"key matches current exit, shift "+str(wave+1))
        elif wave==6:
            ok(z.bank.sealed and "здесь" in z.objective.text and "шлюз" in z.power.hint(z.actor.position,z._front()),"stock receipt points at wrong object")
    if wave==6 and spot=="deposited":ok(z.bank.sealed and "Вернуть запись" in z.objective.text,"local undo remains offered at the receiver")
    if wave==6 and spot in ["grate","power","offer","deposited","gate"] or wave==7 and spot in ["reader","picked","breaker","decoder","voice"] or wave==8 and spot in ["offered","relay","lit"]:
        var path:="%02d-%s"%[wave+1,spot]
        if not FileAccess.file_exists(out+"/"+path+".png"):await photo(path)
func record(tag:String)->void:
    print("AUDIT ",tag," exits=",r.service_runs," logs=",r.service_logs," codes=",r.service_codes," debt=",r.service_due," bonuses=",r.service_bonuses," strips=",r.service_tracks," tier=",r.earnings.tier," step=",r.earnings.step," xp=",r.earnings.wallet(r.service_runs)," current=",r.current_page," mb=",OS.get_static_memory_usage()/1048576.," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," resources=",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
func status(n:int,tag:String)->void:
    record(tag)
    var expect_logs=[0,1,2,3,3,3,3,4,4,4,4]
    var expect_codes=[0,1,2,3,2,2,1,1,3,4,4]
    var expect_step=[0,0,0,0,0,0,0,2,3,4,4]
    var expect_tier=[0,0,1,1,2,2,2,3,3,3,3]
    var expect_balance=[0,25,25,50,25,50,75,25,50,75,100]
    ok(r.profiles.active==1 and not r.display.welcome and r.display.current=="ru",tag+" station account and locale retained")
    ok(r.d14_complete and not r.completed and not r.write_failed,tag+" service route and no false credit")
    ok(r.service_runs==n and r.service_codes==expect_codes[n] and r.service_logs==expect_logs[n],tag+" real rewards and costs")
    ok(r.service_due==(n==7) and r.service_bonuses==int(n>=8) and r.service_tracks==int(n>=2),tag+" real bank and lane")
    ok(r.earnings.step==expect_step[n] and r.earnings.tier==expect_tier[n] and r.earnings.wallet(n)==expect_balance[n],tag+" exact series progress and economy")
    var c:=ConfigFile.new()
    ok(c.load(r.SERVICE_LOG)==OK and c.get_value("shifts","exits")==n and c.get_value("shifts","codes")==expect_codes[n] and c.get_value("shifts","recovered")==expect_logs[n] and c.get_value("dispatch","buffer",0)==expect_tier[n] and c.get_value("last_signal","stage",0)==expect_step[n],tag+" on disk")
    ok(not r.earnings.blocked and not r.earnings.backup_only,tag+" clean active slot")
func watch(d,n:int)->void:
    d.r=r
    d.out=out
    d.tag="cycle-%02d"%n
    d.wave=n
    d.mode="run"
    d.previous_digest=FileAccess.get_sha256(r.SERVICE_LOG)
    physics_frame.connect(d.watch)
func done(d)->bool:
    if physics_frame.is_connected(d.watch):physics_frame.disconnect(d.watch)
    tests+=d.checks
    issues.append_array(d.issues)
    print("QA-SEGMENT ",d.tag," checks=",d.checks," obs=",audits," issues=",issues)
    return issues.is_empty()
func buy(d,n:int)->void:
    var panel=current_scene.get_node("ShiftRewards")
    var before:int=r.earnings.tier
    var digest:=FileAccess.get_sha256(r.SERVICE_LOG)
    await d.booth_walk()
    d.verify_ui()
    if n==1 or n==6:await photo("%02d-price"%n)
    if not d.issues.is_empty():return
    await d.hold(KEY_E,86)
    await d.ticks(7)
    record("purchase"+str(n))
    ok(r.earnings.tier==before+1 and panel.completed_here==1 and r.earnings.wallet(n)==0,"unique completed purchase "+str(n))
    ok(FileAccess.get_sha256(r.SERVICE_LOG+".prev")==digest,"recoverable purchase "+str(n))
    if n==6:await photo("06-pointer")
    await d.retreat()
    print("CASH-WALK ",n," pos=",d.actor.global_position," direction=",-d.cam.global_basis.z)
func check_plan(d,name0:String,from_pause:=false)->void:
    var digest:=FileAccess.get_sha256(r.SERVICE_LOG)
    var actor:CharacterBody3D=d.actor
    var old:=actor.global_transform
    var facing:Transform3D=d.cam.global_transform
    var station=current_scene
    var op=station.get_node("SignalOperator")
    var refund=station.get_node("ShiftRewards")
    var shell=station.get_node("Shell")
    ok(op.ready_now and refund.ready_now,"service desks exist")
    if from_pause:
        await d.press(KEY_ESCAPE)
        ok(r.current_page=="pause" and paused,"enter from pause")
    await d.press(KEY_M)
    for i in 3:await process_frame
    var c=r.chart
    ok(r.current_page=="map" and paused and c.visible and c.valid and c.markers.size()==9,"ordinary M and nine unchanged display markers")
    var p:Vector2=c._bp(shell.to_local(op.marker.global_position))
    var q:Vector2=c._bp(shell.to_local(refund.marker.global_position))
    print("PLAN INSPECT ",name0," tier=",r.earnings.tier," stage=",r.earnings.step," actual=",p," actual2=",q," aim=",facing," size=",c.size," scale=",c.factor," pos=",c.pos," banner=",op.banner.visible)
    if OS.get_environment("VISIT_NEW")=="1":
        ok(c.service_marks.size()==2,"two working service desks")
        ok(c.service_marks.get("agent",Vector2.INF).distance_to(p)<.001 and c.service_marks.get("rewards",Vector2.INF).distance_to(q)<.001,"actual anchors, not screen guesses")
        ok(c.agent_text=="Агент" and c.cash_text=="Награды","known operating labels")
        var expected:="Последний сигнал" if r.earnings.maxed() and r.earnings.step<4 else ""
        ok(c.signal_text==expected,"signal mark only for available campaign")
    if name0=="06-map":
        ok(not op.banner.visible and r.earnings.step==0,"offer expired and optional")
        var cfg:=ConfigFile.new()
        ok(cfg.load(r.SERVICE_LOG)==OK and cfg.get_value("dispatch","buffer",0)==3 and cfg.get_value("shifts","exits",0)==6,"proof of actual three purchases")
        ok(DirAccess.copy_absolute(ProjectSettings.globalize_path(r.SERVICE_LOG),out+"/after6.cfg")==OK and FileAccess.get_sha256(out+"/after6.cfg")==digest,"QA read-only receipt")
    await photo(name0)
    ok(actor.global_transform.is_equal_approx(old) and d.cam.global_transform.is_equal_approx(facing),"map never moves or turns the player")
    await d.press(KEY_M)
    if from_pause:
        ok(r.current_page=="pause" and paused,"map returns to pause")
        await d.press(KEY_ESCAPE)
    await d.ticks(4)
    ok(r.current_page=="play" and not paused and not c.visible,"return from plan safely")
    ok(digest==FileAccess.get_sha256(r.SERVICE_LOG),"map changes no earnings")
func agent(d,subscribe:bool)->void:
    var op=current_scene.get_node("SignalOperator")
    var digest:=FileAccess.get_sha256(r.SERVICE_LOG)
    ok(op.ready_now and not op.in_range() and op.banner.visible==subscribe,"operator advert and range")
    print("OPERATOR-ANNOUNCE ",op.banner.visible," text=",op.banner.text)
    if subscribe:
        await d.ticks(545)
        await check_plan(d,"06-map")
    await d.approach_agent()
    ok(op.in_range() and op.pane.visible,"operator visible from actual walk")
    print("OPERATOR-DECISION ",op.title.text," / ",op.hint.text," ",d.actor.global_position)
    if subscribe:await check_plan(d,"06-map-close",true)
    await photo("06-agent" if subscribe else "11-remembered")
    await d.hold(KEY_E,86)
    await d.ticks(5)
    if subscribe:
        ok(r.earnings.step==1 and r.earnings.tier==3 and r.service_runs==6 and r.service_codes==1,"voluntary signal entry")
        ok(FileAccess.get_sha256(r.SERVICE_LOG+".prev")==digest,"pre-story backup")
        record("signed")
    else:
        ok(r.earnings.step==4 and r.service_codes==4 and FileAccess.get_sha256(r.SERVICE_LOG)==digest,"reading after finale pays nothing")
    await d.turn(-45.)
    ok(await d.walk(KEY_A,0,.011,65),"leave station")
    ok(await d.walk(KEY_S,2,2.956,155),"back to centre")
func segment(n:int)->bool:
    var d
    if n==1:d=Risk.new(self)
    elif n in [6,7,8]:d=SignalRun.new(self)
    else:d=Standard.new(self)
    watch(d,n)
    if not await d.check_booth():return done(d)
    status(n,"after"+str(n))
    var op=current_scene.get_node("SignalOperator")
    var reward=current_scene.get_node("ShiftRewards")
    print("NOTICE ",n," xp=",reward.banner.visible,":",reward.banner.text," story=",op.banner.visible,":",op.banner.text," ending=",op.pane.visible)
    var link=current_scene.get_node("ServiceLink")
    if n>0:
        var facts:Dictionary=link.return_values
        ok(link.has_receipt() and facts.id==n and not facts.get("failed",false),"persisted visit has one report " + str(n))
        ok(facts.xp==r.earnings.UNIT and facts.wallet==r.earnings.wallet(n),"report credits actual balance " + str(n))
        ok(facts.code_total==r.service_codes,"report displays actual code ledger " + str(n))
        ok(not reward.banner.visible,"no competing XP banner " + str(n))
        if n!=9:
            ok(link.receipt_face.visible,"return report shown " + str(n))
            var extent:Rect2=root.get_visible_rect()
            ok(extent.encloses(link.receipt_face.get_global_rect()),"return report in viewport")
        else:
            ok(not link.receipt_face.visible,"report does not cover final response")
    else:
        ok(not link.has_receipt(),"no fabricated credit at new hub arrival")
    await photo("%02d-return"%n)
    if n==9:
        ok(op.pane.visible and "ВОССТАНОВЛЕНА" in op.title.text and "Два кода" in op.hint.text and not op.banner.visible,"series receipt shown")
    if n==10:ok(not op.pane.visible and not op.banner.visible,"one ordinary shift after finale")
    if not issues.is_empty():return done(d)
    if n in [1,7,10]:await check_plan(d,"%02d-desk"%n,n==1)
    if n==7 and OS.get_environment("VISIT_NEW")!="1":
        await d.leave()
        status(7,"baseline menu")
        return done(d)
    if n in [1,3,6]:await buy(d,n)
    if n==6:await agent(d,true)
    if n==9:
        await d.ticks(449)
        print("ENDING-DWELL ",op.pane.visible," ",op.hint.text)
    if n==10:
        await d.leave()
        status(10,"menu")
        return done(d)
    if not d.issues.is_empty() or not issues.is_empty():return done(d)
    d.previous_digest=FileAccess.get_sha256(r.SERVICE_LOG)
    var prior:int=r.earnings.step
    await d.departure(n)
    if not await d.stage("Sortie.tscn"):return done(d)
    ok(current_scene.record_limit==[26,38,46,50][r.earnings.tier],"upgrade effective")
    if prior in [1,2,3]:ok(current_scene.contract!=null and current_scene.contract.phase==prior,"live story phase")
    else:ok(current_scene.contract==null,"ordinary even after finale")
    print("INSTRUCTIONS ",n+1," base=",current_scene.objective.text," choice=",current_scene.record_limit)
    await photo("%02d-arrival"%(n+1))
    if not d.issues.is_empty() or not issues.is_empty():return done(d)
    await d.shift(n)
    if not d.issues.is_empty() or not issues.is_empty():return done(d)
    if not await d.check_booth():return done(d)
    ok(FileAccess.get_sha256(r.SERVICE_LOG+".prev")==d.previous_digest,"recoverable exit "+str(n))
    ok(r.service_runs==n+1,"only one completion")
    return done(d)
func cold()->bool:
    if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:return false
    for i in 5:await process_frame
    r=root.get_node("StationRelay")
    status(10,"cold")
    ok(r.current_page=="main" and r.selected=="slots","no language re-request or bypass")
    if not issues.is_empty():return false
    RenderingServer.render_loop_enabled=false
    var d=Standard.new(self)
    watch(d,10)
    await d.active_hub()
    if not await d.check_booth():return done(d)
    if not done(d):return false
    var review=SignalRun.new(self)
    watch(review,10)
    if not await review.check_booth():return done(review)
    await agent(review,false)
    status(10,"cold review")
    await review.leave()
    return done(review)
func audit()->void:
    out=OS.get_environment("QA_DIR")
    var passed:=true
    if OS.get_environment("COLD")=="1":
        passed=await cold()
    else:
        var d=Starter.new(self)
        await d.route()
        tests+=d.checks
        issues.append_array(d.issues)
        r=root.get_node("StationRelay")
        if OS.get_environment("QA_STAGE_SPLIT")=="d14":
            passed=issues.is_empty() and ok(r.current_page=="main" and r.d14_complete and not r.completed and r.service_runs==0,"D14 persists with no false original credit")
            print("D14-CHECKPOINT ",passed," checks=",tests," audit=",audits," issues=",issues)
            quit(0 if passed else 12)
            return
        passed=issues.is_empty() and ok(r.service_runs==1 and r.current_route==r.HUB,"through to hub")
        d=null
        if passed:
            for n in range(1,11 if OS.get_environment("VISIT_NEW")=="1" else 8):
                if not await segment(n):
                    passed=false
                    break
    print("FULL-CAMPAIGN ",passed," checks=",tests," audit=",audits," frames=",frames," issues=",issues)
    quit(0 if passed and issues.is_empty() else 12)
