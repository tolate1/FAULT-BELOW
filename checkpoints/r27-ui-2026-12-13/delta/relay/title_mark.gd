extends Control
## Handmade cut-letter logotype. Not a raster, font derivative, or generated image.
const PAPER:=Color("#ead8ad")
const RUST:=Color("#b77b35")
const GLYPHS:={
    "F":[[0,0,11,0,11,57,0,57],[0,0,31,0,29,10,0,10],[0,23,26,23,24,33,0,33]],
    "A":[[0,57,10,0,20,0,10,57],[19,0,25,0,35,57,24,57],[10,36,25,36,28,44,8,44],[12,0,23,0,23,10,12,10]],
    "U":[[0,0,11,0,11,45,16,50,16,57,5,57,0,52],[24,0,35,0,35,51,30,57,17,57,17,49,24,45],[8,47,27,47,27,57,8,57]],
    "L":[[0,0,11,0,11,57,0,57],[0,47,31,47,29,57,0,57]],
    "T":[[0,0,36,0,34,10,0,10],[12,7,23,7,23,57,12,57]],
    "B":[[0,0,11,0,11,57,0,57],[0,0,27,0,33,6,30,10,0,10],[21,8,33,6,33,21,27,27,22,25],[0,23,27,23,34,29,25,33,0,33],[23,30,34,29,34,51,28,57,22,51],[0,47,26,47,28,57,0,57]],
    "E":[[0,0,11,0,11,57,0,57],[0,0,31,0,29,10,0,10],[0,23,26,23,24,33,0,33],[0,47,31,47,29,57,0,57]],
    "O":[[0,7,7,0,28,0,35,7,31,10,7,10],[0,7,11,7,11,50,0,50],[24,7,35,7,35,50,24,50],[0,50,7,57,28,57,35,50,31,47,4,47]],
    "W":[[0,0,10,0,16,46,13,57,8,57],[18,17,25,17,18,57,9,57],[18,17,25,17,33,57,24,57],[33,0,43,0,34,57,26,57]],
}
const ADV:={"F":36,"A":40,"U":40,"L":36,"T":39,"B":40,"E":36,"O":40,"W":45}

func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)

func _clip_half(seed:PackedVector2Array,limit:float,keep_upper:bool)->PackedVector2Array:
    var out:=PackedVector2Array()
    var last:Vector2=seed[seed.size()-1]
    var left:=last.y+.22*last.x-limit
    for current in seed:
        var right:=current.y+.22*current.x-limit
        var a:bool=left<0. if keep_upper else left>0.
        var b:bool=right<0. if keep_upper else right>0.
        if a!=b:out.append(last.lerp(current,left/(left-right)))
        if b:out.append(current)
        last=current
        left=right
    return out

func _segment(poly:PackedVector2Array,where:Vector2,factor:float,tone:Color)->void:
    if poly.size()<3:return
    var final_poly:=PackedVector2Array()
    for point in poly:final_poly.append(where+point*factor)
    draw_colored_polygon(final_poly,tone)

func _word(word:String,where:Vector2,factor:float,fracture:bool)->void:
    var x:=0.
    for k in word:
        var runs:Array=GLYPHS[k]
        for run:Array in runs:
            var piece:=PackedVector2Array()
            for i in range(0,run.size(),2):piece.append(Vector2(float(run[i])+x,float(run[i+1])))
            if fracture and x<116.:
                var above:=_clip_half(piece,47.,true)
                var below:=_clip_half(piece,49.7,false)
                _segment(above,where,factor,PAPER)
                _segment(below,where+Vector2(-2.,1.5)*factor,factor,PAPER)
            else:_segment(piece,where,factor,PAPER)
        x+=float(ADV[k])

func _draw()->void:
    var scale0:=minf(size.x/214.,size.y/135.)
    if scale0<.15:return
    _word("FAULT",Vector2(4.,0.)*scale0,scale0,false)
    _word("BELOW",Vector2(4.,66.)*scale0,scale0,true)
    draw_colored_polygon(PackedVector2Array([Vector2(0.,133.)*scale0,Vector2(170.,133.)*scale0,Vector2(166.,137.)*scale0,Vector2(0.,137.)*scale0]),RUST)
