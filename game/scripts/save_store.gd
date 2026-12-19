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

# A comment preserves ConfigFile compatibility. An interrupted prefix cannot
# be accepted as a complete save just because its partial body still parses.
const HEADER=";slayer-v1 "
var generation:=0
var pending:=PackedByteArray()
var current_path:=""

static func _bytes(path:String) -> PackedByteArray:
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null: return PackedByteArray()
    var length:=file.get_length()
    if length<1 or length>MAX_BYTES: return PackedByteArray()
    var data:=file.get_buffer(length)
    if data.size()!=length or data.has(0): return PackedByteArray()
    return data

static func _decode(data:PackedByteArray) -> Dictionary:
    if data.is_empty(): return {}
    var text:=data.get_string_from_utf8()
    if text.to_utf8_buffer()!=data: return {}
    var version:=0
    if text.begins_with(";slayer-"):
        var end:=text.find("\n")
        if end<0 or end>100 or not text.begins_with(HEADER): return {}
        var parts:=text.substr(HEADER.length(),end-HEADER.length()).split(" ")
        if parts.size()!=2 or parts[0].length()>18 or not parts[0].is_valid_int(): return {}
        version=parts[0].to_int()
        text=text.substr(end+1)
        if version<1 or parts[1]!=(parts[0]+"\n"+text).sha256_text(): return {}
    if not plain(text): return {}
    var cfg:=ConfigFile.new()
    if cfg.parse(text)!=OK: return {}
    if not (cfg.has_section("watch") or cfg.has_section("shop") or cfg.has_section("routes")):
        return {}
    return {"config":cfg,"version":version}

static func read(path:String) -> ConfigFile:
    return _decode(_bytes(path)).get("config")

func recover(path:String) -> ConfigFile:
    current_path=path
    pending=PackedByteArray()
    var main:=_decode(_bytes(path))
    var data:=_bytes(path+".tmp")
    var temp:=_decode(data)
    # Unnumbered legacy saves tie at zero. Prefer the primary on any tie.
    if temp.get("version",-1)>main.get("version",-1):
        generation=temp.version
        pending=data
        _promote()
        return temp.config
    generation=main.get("version",0)
    return main.get("config")

# These small I/O operations can also be fault-injected in the recovery tests.
func _store(file:FileAccess,data:PackedByteArray) -> bool:
    return file.store_buffer(data)

func _replace(source:String,dest:String) -> Error:
    return DirAccess.rename_absolute(source,dest)

func _promote() -> Error:
    var tmp:=current_path+".tmp"
    if _bytes(tmp)!=pending: return ERR_FILE_CORRUPT
    var status:=_replace(tmp,current_path)
    if status==OK: pending=PackedByteArray()
    return status

func write(path:String,cfg:ConfigFile) -> Error:
    if current_path!=path: recover(path)
    # Never truncate the only recoverable file. If the rename still fails,
    # the caller schedules another attempt with the latest in-memory state.
    if not pending.is_empty():
        var promotion:=_promote()
        if promotion!=OK: return promotion
    var text:=cfg.encode_to_text()
    var serial:=str(generation+1)
    var digest:=(serial+"\n"+text).sha256_text()
    var bytes:=(HEADER+serial+" "+digest+"\n"+text).to_utf8_buffer()
    if bytes.size()>MAX_BYTES or serial.length()>18 or not plain(text): return ERR_INVALID_DATA
    var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
    if file==null: return FileAccess.get_open_error()
    var stored:=_store(file,bytes)
    file.flush()
    var status:=file.get_error()
    file.close()
    if not stored or status!=OK or _bytes(path+".tmp")!=bytes:
        return ERR_FILE_CANT_WRITE
    generation+=1
    pending=bytes
    return _promote()
