class_name SteamLaunch
extends RefCounted
## Your Switch 2 Pro Controller only talks to apps that Steam starts.
## If you open the trainer from its desktop shortcut, this finds the trainer
## in your Steam library (Steam's shortcuts.vdf, read only) and asks Steam to
## start it instead. It never writes to Steam's files.

const MARK := "user://last_steam_handover.txt"


static func started_by_steam() -> bool:
	return OS.has_environment("SteamGameId") or OS.has_environment("SteamAppId") or OS.has_environment("SteamClientLaunch")


static func steam_dir() -> String:
	for d in ["C:/Program Files (x86)/Steam", "C:/Program Files/Steam"]:
		if DirAccess.dir_exists_absolute(d + "/userdata"):
			return d
	return ""


## Returns the steam://rungameid number for this exe, or "" if it is not in the library.
static func find_game_id() -> String:
	var root := steam_dir()
	if root == "":
		return ""
	var exe := OS.get_executable_path().get_file().to_lower()
	var users := DirAccess.get_directories_at(root + "/userdata")
	for u in users:
		var path := root + "/userdata/" + u + "/config/shortcuts.vdf"
		if not FileAccess.file_exists(path):
			continue
		var bytes := FileAccess.get_file_as_bytes(path)
		for entry in parse_shortcuts(bytes):
			var e: String = str(entry.get("exe", "")).to_lower().replace("\"", "")
			if e.ends_with(exe) and entry.has("appid"):
				return game_id(int(entry.appid))
	return ""


## Minimal reader for Steam's binary VDF: 0x00 nested, 0x01 string, 0x02 int32, 0x08 end.
static func parse_shortcuts(b: PackedByteArray) -> Array:
	var out := []
	var i := 0
	var cur := {}
	var depth := 0
	while i < b.size():
		var t := b[i]
		i += 1
		if t == 0x08:
			depth -= 1
			if depth == 1 and not cur.is_empty():
				out.append(cur)
				cur = {}
			continue
		var key := ""
		while i < b.size() and b[i] != 0:
			key += char(b[i])
			i += 1
		i += 1
		key = key.to_lower()
		if t == 0x00:
			depth += 1
		elif t == 0x01:
			var start := i
			while i < b.size() and b[i] != 0:
				i += 1
			var val := b.slice(start, i).get_string_from_utf8()
			i += 1
			if depth == 2:
				cur[key] = val
		elif t == 0x02:
			if i + 4 > b.size():
				break
			var v := b.decode_u32(i)
			i += 4
			if depth == 2:
				cur[key] = v
		else:
			break
	return out


## (appid << 32) | 0x02000000, written out in decimal without overflowing.
static func game_id(appid: int) -> String:
	var a := appid & 0xFFFFFFFF
	# a * 4294967296 + 33554432, done in base 10 strings
	return _add(_mul(str(a), "4294967296"), "33554432")


static func _mul(x: String, y: String) -> String:
	var r := []
	r.resize(x.length() + y.length())
	r.fill(0)
	for i in range(x.length() - 1, -1, -1):
		for j in range(y.length() - 1, -1, -1):
			var p: int = int(x[i]) * int(y[j]) + int(r[i + j + 1])
			r[i + j + 1] = p % 10
			r[i + j] += p / 10
	var s := ""
	for d in r:
		s += str(d)
	s = s.lstrip("0")
	return s if s != "" else "0"


static func _add(x: String, y: String) -> String:
	var s := ""
	var carry := 0
	var i := x.length() - 1
	var j := y.length() - 1
	while i >= 0 or j >= 0 or carry > 0:
		var d := carry
		if i >= 0:
			d += int(x[i])
		if j >= 0:
			d += int(y[j])
		s = str(d % 10) + s
		carry = d / 10
		i -= 1
		j -= 1
	return s


## Hand over to Steam once; never loop.
static func try_handover() -> bool:
	if OS.get_name() != "Windows" or started_by_steam():
		return false
	if "--no-steam" in OS.get_cmdline_user_args() or "--no-steam" in OS.get_cmdline_args():
		return false
	if FileAccess.file_exists(MARK):
		var last := float(FileAccess.get_file_as_string(MARK))
		if Time.get_unix_time_from_system() - last < 30.0:
			return false
	var id := find_game_id()
	if id == "":
		return false
	var f := FileAccess.open(MARK, FileAccess.WRITE)
	f.store_string(str(Time.get_unix_time_from_system()))
	f.close()
	OS.shell_open("steam://rungameid/" + id)
	return true
