class_name SkyPalette
## The colours of the hour. The paintings behind the city hold only numbers, and these are what they
## mean at dusk, in the storm, and on the evening after the dog has gone home.

## sky: from straight up down to the horizon. cloud and town: from the darkest tone to the lightest.
## near: the same for the houses closest to you. haze: the air between the layers, far and near.
const HOURS := {
	"dusk": {
		"sky": ["121a3e", "192149", "232a55", "303360", "413d6a", "564a73", "6e5a7b", "896c82", "a58188", "be978c", "d2ab8f", "e2be94"],
		"cloud": ["262c54", "343561", "46416d", "5c5078", "786382", "987b8a", "bb9890", "d9b498"],
		"town": ["171d3f", "20264b", "2b2f58", "393963", "4a456f", "65577b", "8d7384", "c09890"],
		"near": ["0d1126", "13182f", "1a2039", "232945", "2f3352", "424362", "615b73", "8f7a80"],
		"haze": ["ab878b", "504c77"], "sun": "eccb9e", "wrong": "9cc08c", "star": "a9b1cc"},
	"after": {
		"sky": ["10294a", "163659", "21456b", "345a7e", "4f7291", "70889e", "959ea6", "b8ada2", "d2b896", "e4c287", "efcb7d", "f6d782"],
		"cloud": ["37557a", "4c6787", "687b92", "8a9099", "aea399", "ceb394", "e6c58c", "f6da98"],
		"town": ["1a2c4a", "273c5b", "384d6b", "4d607b", "6b7486", "918a8a", "bca387", "e6c68c"],
		"near": ["0d182b", "142238", "1d2e47", "293c56", "3b4d64", "57626f", "857d74", "c3a77b"],
		"haze": ["d8bd90", "667a90"], "sun": "fae0a0", "wrong": "b5c79c", "star": "c3ccd0"},
	"storm": {
		"sky": ["1a233d", "222d49", "2c3955", "384663", "465470", "55637d", "667389", "798594", "8f999f", "a5aba7", "babcab", "cbc9ac"],
		"cloud": ["202a47", "2d3956", "3d4b69", "50607c", "677691", "808ea1", "9eaab0", "bdc2bb"],
		"town": ["1a2440", "253151", "324060", "425170", "546480", "6b7b8f", "8b99a4", "acb6b3"],
		"near": ["0d1224", "141c31", "1d2840", "28344e", "36445f", "49586f", "647384", "8b98a1"],
		"haze": ["99a5ac", "4a5a76"], "sun": "c9c6a6", "wrong": "a4c79a", "star": "6d7890"},
}


static func tones(hour: String, what: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: String in HOURS[hour][what]:
		var q := Color(c)
		out.append(Vector3(q.r, q.g, q.b))
	return out


static func tone(hour: String, what: String) -> Vector3:
	var q := Color(HOURS[hour][what] as String)
	return Vector3(q.r, q.g, q.b)


## Dusk, moved towards the golden evening by after and towards the storm by storm.
static func mixed(what: String, after: float, storm: float) -> PackedVector3Array:
	var out := tones("dusk", what)
	var gold := tones("after", what)
	var grey := tones("storm", what)
	for i in out.size():
		out[i] = out[i].lerp(gold[i], after).lerp(grey[i], storm)
	return out


static func one(what: String, after: float, storm: float) -> Vector3:
	return tone("dusk", what).lerp(tone("after", what), after).lerp(tone("storm", what), storm)
