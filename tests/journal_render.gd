extends SceneTree

class Screen extends "res://scripts/watch.gd":
    var clipped:={}
    func words(x:float,y:float,txt:String,size:int,col:Color=PAPER,heavy:=false,width:float=-1.0,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
        var face:Font=headline if heavy else font
        var needed:=face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
        if needed>minf(960-x,width if width>0 else 960)+1:
            clipped[txt]=[needed,x,width]
        super.words(x,y,txt,size,col,heavy,width,align)

var target:=""
var failures:=0
func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="): target=arg.trim_prefix("--screens=")
    call_deferred("run")

func check(ok:bool,message:String) -> void:
    if ok: return
    failures+=1
    if failures<10: printerr("FAIL ",message)

func run() -> void:
    var h:=Screen.new()
    h.save_path="user://journal-%d.cfg"%OS.get_process_id()
    root.add_child(h)
    h.set_physics_process(false)
    h.winter.open(h,7)
    var guide=h.guide
    guide.open(h)
    var entries:=0
    for tab in guide.TABS.size():
        guide.select(h,tab)
        for page in guide.pages():
            guide.leaf=page
            h.queue_redraw()
            await RenderingServer.frame_post_draw
        if tab in [5,6]: continue
        guide.leaf=0
        guide.tap(h,guide.card_rect(0).get_center())
        for i in guide.groups[tab].size():
            check(guide.focus_index==i and guide.leaf==i/6,"portrait order")
            var id:int=guide.groups[tab][i]
            for pose in 2:
                check(guide.action==(pose==1) and guide.facing==(1 if pose==0 else -1),"inspect controls")
                h.queue_redraw()
                await RenderingServer.frame_post_draw
                if target!="" and id in [-1,0,52,66,170,201,245,250]:
                    root.get_texture().get_image().save_png(target+"/profile%d-%d.png"%[id,pose])
                guide.tap(h,guide.TURN.get_center())
                guide.tap(h,guide.STANCE.get_center())
            guide.turn(h,1)
            entries+=1
        check(guide.focus_index==0 and guide.leaf==0,"wrap")
        guide.back(h)
        check(guide.focus_index==-1,"return from portrait")
    check(entries==252,"all profiles")
    for k in h.clipped: check(false,"clipped "+k+" "+str(h.clipped[k]))
    print("Journal presentation ",entries," portraits in two poses, ",h.clipped.size()," clipped labels, ",failures," failures")
    h.queue_free()
    await create_timer(.45).timeout
    quit(int(failures!=0))
