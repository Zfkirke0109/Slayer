extends RefCounted
## Keep pre-2.1 saves readable, but accept only the plain data used by this game.
## A full campaign and inventory are well under 8 KiB.
const MAX_BYTES=65536

# A full save uses about twenty brackets. The cap bounds parser depth even if the
# quote tracking below were ever confused, e.g. by a quote inside a comment.
const MAX_BRACKETS:=64

static func plain(text:String) -> bool:
    # Reject Variant constructors before ConfigFile can interpret them. Braces
    # inside strings do not count towards the array/dictionary nesting limit.
    if text.is_empty() or "(" in text or ")" in text: return false
    if text.count("[")+text.count("{")>MAX_BRACKETS: return false
    var quoted:=false
    var escaped:=false
    var comment:=false
    var depth:=0
    for c in text:
        # ConfigFile ignores everything after an unquoted ';' up to the line end, so a
        # quote there must not toggle string state and hide the nesting that follows.
        if comment:
            if c=="\n": comment=false
        elif escaped:
            escaped=false
        elif quoted and c=="\\":
            escaped=true
        elif c=='"':
            quoted=not quoted
        elif not quoted:
            if c==";": comment=true
            elif c in ["[","{"]: depth+=1
            elif c in ["]","}"]: depth-=1
            if depth<0 or depth>6: return false
    return depth==0 and not quoted

# A comment preserves ConfigFile compatibility. An interrupted prefix cannot
# be accepted as a complete save just because its partial body still parses.
const HEADER=";slayer-v1 "
var generation:=0
var pending:=PackedByteArray()
var legacy_backup:=PackedByteArray()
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

# Version 2.1.2 wrote the complete ConfigFile to .tmp before replacing the
# primary. Its final field can be lost while a shorter prefix still parses.
func _prefer_legacy_temp(main:ConfigFile,temp:ConfigFile,data:PackedByteArray) -> bool:
    if FileAccess.get_modified_time(current_path+".tmp")<FileAccess.get_modified_time(current_path): return false
    if temp.encode_to_text().to_utf8_buffer()!=data: return false
    for section in main.get_sections():
        for key in main.get_section_keys(section):
            if not temp.has_section_key(section,key): return false
    return true

func recover(path:String) -> ConfigFile:
    current_path=path
    pending=PackedByteArray()
    legacy_backup=PackedByteArray()
    var primary:=_bytes(path)
    var main:=_decode(primary)
    var data:=_bytes(path+".tmp")
    var temp:=_decode(data)
    if main.get("version",-1)==0 and temp.get("version",-1)==0 and data!=primary:
        # Timestamps can tie within one second. Preserve the other candidate
        # before replacing either file, even if that requires a later retry.
        var prefer_temp:=_prefer_legacy_temp(main.config,temp.config,data)
        generation=0
        pending=data
        legacy_backup=primary if prefer_temp else data
        _promote()
        return temp.config if prefer_temp else main.config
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
    var destination:=current_path
    if not legacy_backup.is_empty():
        var backup:=current_path+".legacy"
        if legacy_backup==pending:
            destination=backup
        elif _bytes(backup)!=legacy_backup:
            var saved:=_write_verified(backup,legacy_backup)
            if saved!=OK: return saved
    var status:=_replace(tmp,destination)
    if status==OK:
        pending=PackedByteArray()
        legacy_backup=PackedByteArray()
    return status

func _write_verified(path:String,bytes:PackedByteArray) -> Error:
    var file:=FileAccess.open(path,FileAccess.WRITE)
    if file==null: return FileAccess.get_open_error()
    var stored:=_store(file,bytes)
    file.flush()
    var status:=file.get_error()
    file.close()
    if not stored or status!=OK or _bytes(path)!=bytes:
        return ERR_FILE_CANT_WRITE
    return OK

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
    var status:=_write_verified(path+".tmp",bytes)
    if status!=OK: return status
    generation+=1
    pending=bytes
    return _promote()
