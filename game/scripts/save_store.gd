extends RefCounted
## Keep pre-2.1 saves readable, but accept only the plain data used by this game.
## A full campaign and inventory are well under 8 KiB.
const MAX_BYTES=65536

static func plain(text:String) -> bool:
    # Reject Variant constructors before ConfigFile can interpret them. Braces
    # inside strings do not count towards the array/dictionary nesting limit.
    if text.is_empty() or "(" in text or ")" in text: return false
    var quoted:=false
    var escaped:=false
    var depth:=0
    for c in text:
        if escaped:
            escaped=false
        elif quoted and c=="\\":
            escaped=true
        elif c=='"':
            quoted=not quoted
        elif not quoted:
            if c in ["[","{"]: depth+=1
            if c in ["]","}"]: depth-=1
            if depth<0 or depth>6: return false
    return depth==0 and not quoted

static func read(path:String) -> ConfigFile:
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null: return null
    var length:=file.get_length()
    if length<1 or length>MAX_BYTES: return null
    var data:=file.get_buffer(length)
    if data.size()!=length or data.has(0): return null
    var text:=data.get_string_from_utf8()
    if not plain(text) or text.to_utf8_buffer()!=data: return null
    var cfg:=ConfigFile.new()
    if cfg.parse(text)!=OK: return null
    if not (cfg.has_section("watch") or cfg.has_section("shop") or cfg.has_section("routes")):
        return null
    return cfg

static func write(path:String,cfg:ConfigFile) -> Error:
    var tmp:=path+".tmp"
    var text:=cfg.encode_to_text()
    var bytes:=text.to_utf8_buffer()
    if bytes.size()>MAX_BYTES or not plain(text): return ERR_INVALID_DATA
    var file:=FileAccess.open(tmp,FileAccess.WRITE)
    if file==null: return FileAccess.get_open_error()
    var stored:=file.store_buffer(bytes)
    file.flush()
    var status:=file.get_error()
    file.close()
    # Preserve the previous save on a short write, including low storage.
    if not stored or status!=OK or FileAccess.get_file_as_bytes(tmp)!=bytes:
        return ERR_FILE_CANT_WRITE
    return DirAccess.rename_absolute(tmp,path)
