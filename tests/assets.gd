extends SceneTree
const T=preload("res://scripts/expedition.gd")
var failures:=0
var frames:=0
var maps:={}
var portraits:={}

func verify(ok:bool,message:String) -> void:
    if ok: return
    failures+=1
    if failures<16: printerr("FAIL ",message)

func read_sheet(name:String) -> Image:
    var tex:Texture2D=load("res://art/"+name+".png")
    if not tex:
        verify(false,name+" missing")
        return Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
    var img:=tex.get_image()
    if img.is_compressed(): verify(img.decompress()==OK,name+" could not decompress")
    return img

func digest(img:Image) -> String:
    var ctx:=HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update(img.get_data())
    return ctx.finish().hex_encode()

func cast_sheet(name:String,side:int,columns:int,rows:int) -> void:
    var img:=read_sheet(name)
    verify(img.get_width()==columns*side and img.get_height()>=rows*side,name+" size")
    for row in rows:
        for col in columns:
            var cell:=img.get_region(Rect2i(col*side,row*side,side,side))
            var used:=cell.get_used_rect()
            verify(used.size.x>side/10 and used.size.y>side/4,"%s row %d pose %d"%[name,row,col])
            frames+=1
            if col==0:
                var key:=digest(cell)
                verify(not portraits.has(key),"%s duplicate portrait %d"%[name,row])
                portraits[key]=true

func terrain(img:Image) -> void:
    var key:=digest(img)
    verify(not maps.has(key) and img.get_used_rect().size==img.get_size(),"missing or repeated terrain")
    maps[key]=true

func defeat_layers() -> int:
    var classic:=read_sheet("parts")
    var expansion:=read_sheet("havoc/layers")
    var detail:=read_sheet("havoc/aftermath")
    var count:=0
    for id in T.FIRST+T.D.ACTORS.size():
        if not T.valid(id) or T.material(id)!="adult": continue
        var row:=id-T.FIRST
        for slot in 8:
            var region:Image
            if row<0: region=classic.get_region(Rect2i(160*slot,160*id,160,160))
            else: region=expansion.get_region(Rect2i((row%4*8+slot)*64,row/4*64,64,64))
            verify(region.get_used_rect().has_area(),"empty layer %d for profile %d"%[slot,id])
            count+=1
    for slot in 9:
        verify(detail.get_region(Rect2i(slot*32,0,32,32)).get_used_rect().has_area(),"empty detail %d"%slot)
    verify(count==1032,"adult layer coverage")
    return count

func _initialize() -> void:
    var layers:=defeat_layers()
    cast_sheet("cast",256,8,1)
    cast_sheet("patrol",256,16,15)
    cast_sheet("command",256,16,10)
    for i in ceili(T.D.ACTORS.size()/14.0):
        cast_sheet("havoc/cast%d"%i,128,20,mini(14,T.D.ACTORS.size()-14*i))
    for i in 9: terrain(read_sheet("ground%d"%i))
    for i in 11:
        var land:=read_sheet("havoc/land%d"%i)
        for row in 5: terrain(land.get_region(Rect2i(0,row*270,480,270)))
    verify(frames==4928 and portraits.size()==252 and maps.size()==64,"roster and terrain coverage")
    print("Art audit ",frames," poses, ",portraits.size()," portraits, ",maps.size()," maps, ",layers," defeat layers, ",failures," failures")
    quit(int(failures>0))
