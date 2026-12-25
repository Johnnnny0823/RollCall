class_name UiIcons
extends RefCounted
## Stand-in icons, used only for names the art sheets do not have.

const C := {
	"K": Color("17131f"), "D": Color("372f40"), "G": Color("716676"), "W": Color("f8f1de"), "P": Color("d2c6ac"),
	"R": Color("c43c40"), "r": Color("e56a58"), "O": Color("ef7a30"), "o": Color("fba44c"), "Y": Color("fad676"),
	"T": Color("4a8f79"), "t": Color("73b495"), "B": Color("4a6791"), "b": Color("7292b5"), "S": Color("6d7d8d"),
	"s": Color("c9d3d3"), "N": Color("5e3a39"), "n": Color("b37f55"),
}

const MAPS := {
	"ui_snd_step": [
		"....KKK.....", "...KWWWK....", "...KWWWK....", "...KWWWKKKK.", "...KKPKKWWWK", "....KKKKWWWK",
		"...KWWKKWWWK", "...KWWK.KPKK", "....KK..KKK.", ".......KWWK.", ".......KWWK.", "........KK.."],
	"ui_snd_door": [
		"KKKKKKKKK...", "KnnnnnnnK...", "KnNNNNNnK.W.", "KnNnnnNnK..W", "KnNnnnNnK.W.", "KnNNNNNnK...",
		"KnnnnnYnK.W.", "KnNNNNNnK..W", "KnNnnnNnK.W.", "KnNNNNNnK...", "KnnnnnnnK...", "KKKKKKKKK..."],
	"ui_snd_bang": [
		".....KK.....", "KK..KrrK..KK", "KrK.KrrK.KrK", ".KrrKrrKrrK.", "..KrrYYrrK..", "KKKrYWWYrKKK",
		"KrrYWWWWYrrK", "KKKrYWWYrKKK", "..KrrYYrrK..", ".KrrKrrKrrK.", "KrK.KrrK.KrK", "KK..KKKK..KK"],
	"ui_snd_can": [
		"...KKKKKK...", "..KssssssK..", "..KSSSSSSK..", "..KRRRRRRK..", "..KRrWWrRK..", "..KRrWWrRK..",
		"..KRRRRRRK..", "..KRRRRRRK..", "..KsssssSK..", "...KKKKKK...", ".W........W.", "..W......W.."],
	"ui_snd_song": [
		"....KKKKKKK.", "....KYYYYYK.", "....KYYYYYK.", "....KYKKKYK.", "....KYK.KYK.", "....KYK.KYK.",
		".KKKKYK.KYK.", "KYYYYYKKKYK.", "KYYYYYKYYYYK", "KYYYYKKYYYYK", ".KKKK.KYYYK.", ".......KKK.."],
	"ui_snd_voice": [
		".KKKKKKKKKK.", "KWWWWWWWWWWK", "KWKKKKKKKWWK", "KWWWWWWWWWWK", "KWKKKKKWWWWK", "KWWWWWWWWWWK",
		".KKWWWKKKKK.", "..KWWK......", "..KWK.......", "..KK........"],
	"ui_snd_cart": [
		"KK..........", "KRK.........", ".KsK........", ".KsKKKKKKKK.", "..KbbbbbbbbK", "..KbBBBBBBbK",
		"..KbbbbbbbbK", "...KKKKKKKK.", "...KsK..KsK.", "...KKK..KKK."],
	"ui_snd_horn": [
		".........KK.", ".......KKsK.", ".....KKsssK.", ".KKKKssssSK.", "KSSKsssssSK.", "KSSKsssssSK.",
		"KSSKsssssSK.", ".KKKKssssSK.", "...KKKsssSK.", "...KSK.KKsK.", "...KKK...KK."],
	"ui_ear": [
		"...KKKKK....", "..KooooOK...", ".KoOKKKoOK..", ".KoK...KoK..", ".KoK.KKKoK..", ".KoKKoooOK..",
		"..KKoOKKK...", "...KoOK.....", "..KKKoK.....", "..KoKoK.....", "..KoooK.....", "...KKK......"],
	"ui_eye": [
		"...KKKKKK...", ".KKWWWWWWKK.", "KWWWRRRRWWWK", "KWWRRKKRRWWK", "KWWRRKKRRWWK", ".KWWRRRRWWK.",
		"..KKWWWWKK..", "....KKKK...."],
	"ui_radio": [
		".K.......", "KGK......", "KGK......", "KGKKKKKK.", "KDDDDDDDK", "KDttttDDK", "KDttttDDK", "KDDDDDDDK",
		"KDGGGGDOK", "KDDDDDDDK", "KDGGGGDDK", "KDDDDDDDK", ".KKKKKKK."],
	"ui_mouse_l": [
		"...KKKKK...", ".KKRRKWWKK.", ".KRRRKWWWK.", "KRRRRKWWWWK", "KRRRRKWWWWK", "KRRRRKWWWWK", "KKKKKKKKKKK",
		"KWWWWWWWWPK", "KWWWWWWWWPK", "KWWWWWWWWPK", ".KWWWWWWPK.", ".KKPPPPPKK.", "...KKKKK..."],
	"ui_mouse_r": [
		"...KKKKK...", ".KKWWKRRKK.", ".KWWWKRRRK.", "KWWWWKRRRRK", "KWWWWKRRRRK", "KWWWWKRRRRK", "KKKKKKKKKKK",
		"KWWWWWWWWPK", "KWWWWWWWWPK", "KWWWWWWWWPK", ".KWWWWWWPK.", ".KKPPPPPKK.", "...KKKKK..."],
	"ui_wheel": [
		"...KKKKK...", ".KKWWKWWKK.", ".KWWKRKWWK.", "KWWWKRKWWWK", "KWWWKRKWWWK", "KWWWKRKWWWK", "KWWWWKWWWWK",
		"KWWWWWWWWPK", "KWWWWWWWWPK", "KWWWWWWWWPK", ".KWWWWWWPK.", ".KKPPPPPKK.", "...KKKKK..."],
	"ui_wheel_up": [
		"...KKKKK...........", ".KKWWKWWKK.........", ".KWWKRKWWK.....K...", "KWWWKRKWWWK...KOK..", "KWWWKRKWWWK..KOOOK.", "KWWWKRKWWWK.KOOOOOK", "KWWWWKWWWWK.KKKOKKK",
		"KWWWWWWWWPK...KOK..", "KWWWWWWWWPK...KOK..", "KWWWWWWWWPK...KKK..", ".KWWWWWWPK.........", ".KKPPPPPKK.........", "...KKKKK..........."],
	"ui_wheel_down": [
		"...KKKKK...........", ".KKWWKWWKK.........", ".KWWKRKWWK....KKK..", "KWWWKRKWWWK...KOK..", "KWWWKRKWWWK...KOK..", "KWWWKRKWWWK.KKKOKKK", "KWWWWKWWWWK.KOOOOOK",
		"KWWWWWWWWPK..KOOOK.", "KWWWWWWWWPK...KOK..", "KWWWWWWWWPK....K...", ".KWWWWWWPK.........", ".KKPPPPPKK.........", "...KKKKK..........."],
	"ui_tick": [
		"..........RR", ".........RR.", "........RR..", ".......RR...", "RR....RR....", ".RR..RR.....", "..RRRR......",
		"...RR......."],
	"ui_cross": ["R.....R", "RR...RR", ".RR.RR.", "..RRR..", ".RR.RR.", "RR...RR", "R.....R"],
	"ui_bandage": [
		".KKKKKKKKKKKK.", "KoooKWWWWKoooK", "KoOoKWPPWKoOoK", "KoooKWPPWKoooK", "KoOoKWWWWKoOoK", "KOOOKPPPPKOOOK",
		".KKKKKKKKKKKK."],
	"snd_growl": [
		"..KKKKKKKKKK..", ".KRRRRRRRRRRK.", "KRWWKWWKWWKWRK", "KRWWKWWKWWKWRK", "KRKKKKKKKKKKRK", "KRKKrrrrrrKKRK", "KRKrrrrrrrrKRK",
		"KRKKKKKKKKKKRK", "KRKWWKWWKWWKRK", "KRKWWKWWKWWKRK", ".KRRRRRRRRRRK.", "..KKKKKKKKKK.."],
	"snd_cook": [
		"....W...W.....", ".....W...W....", "....W...W.....", "..............", "..KKKKKKKKKK..", ".KsssssssssSK.", "KKKKKKKKKKKKKK",
		"KSKsSSSSSSSKSK", "KKKsSSSSSSSKKK", "..KsSSSSSSSK..", "..KsSSSSSSSK..", "...KKKKKKKK..."],
	"crate_small": [
		"KKKKKKKKKKKKKK", "KnnnnnKYKnnnnK", "KnNnnnKYKnnNnK", "KKKKKKKYKKKKKK", "KnnnnnnnnnnnnK", "KnnWWWWWWnnnnK",
		"KnnWRRRRWnnnnK", "KnnWWWWWWnnnnK", "KNnnnnnnnnnnNK", "KKKKKKKKKKKKKK"],
}


static func make(name: String) -> Texture2D:
	if MAPS.has(name):
		var rows: Array = MAPS[name]
		var c := UiCanvas.new((rows[0] as String).length(), rows.size())
		c.map(rows, C)
		return c.tex()
	if name.begins_with("ui_battery"):
		return _battery(int(name.right(1)))
	if name.begins_with("ui_magnet"):
		return _magnet(int(name.right(1)))
	if name.get_slice("_", 1) in ["calm", "tense", "glad"]:
		return _photo(name.get_slice("_", 0))
	return null


static func _battery(level: int) -> Texture2D:
	var c := UiCanvas.new(15, 9)
	c.round_rect(0, 0, 13, 9, C.K)
	c.rect(13, 2, 2, 5, C.K)
	c.rect(1, 1, 11, 7, C.D)
	for i in level:
		var tone: Color = C.R if level == 1 else (C.o if level == 2 else C.t)
		c.rect(2 + i * 3 - (0 if i < 3 else 1), 2, 2, 5, tone)
	return c.tex()


static func _magnet(n: int) -> Texture2D:
	var c := UiCanvas.new(9, 9)
	var tone: Array = [[C.R, C.r], [C.B, C.b], [C.O, C.Y]][n % 3]
	c.disc(4.5, 4.5, 4.5, 4.5, C.K)
	c.disc(4.5, 4.5, 3.5, 3.5, tone[0])
	c.rect(3, 2, 2, 2, tone[1])
	return c.tex()


static func _photo(who: String) -> Texture2D:
	## Head and shoulders cut from the walking sprite, doubled, until portraits exist.
	var path := "res://assets/art/char_%s.png" % who
	var c := UiCanvas.new(48, 48)
	if ResourceLoader.exists(path):
		var sheet := (load(path) as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_RGBA8)
		var head := sheet.get_region(Rect2i(4, 2, 24, 24))
		head.resize(48, 48, Image.INTERPOLATE_NEAREST)
		c.img.blend_rect(head, Rect2i(0, 0, 48, 48), Vector2i.ZERO)
	return c.tex()
