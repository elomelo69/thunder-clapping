class_name StoryDB
extends RefCounted
## Phase 7 static data: the seven-chapter campaign, cinematic beats, the
## regional world, lore books, festivals, lightning powers and the
## relationship profiles for Ashmara's people.
##
## Nothing in here owns state. Game stores what the player has seen and done;
## this file only describes what exists, so a save can always be validated
## against it.

# ------------------------------------------------------------------ chapters
## Each chapter is a story gate. `beats` are the opening cinematic; the world
## plays them once and Game.advance_chapter() records the milestone.
const CHAPTERS := [
	{
		"id": "ch1", "num": 1, "title": "The Man Who Fell from the Sky",
		"subtitle": "Rain, and a white flash",
		"blurb": "A master's degree, a month on the street, and a storm that should have killed him.",
		"objective": "Find out where the lightning left you.",
		"hint": "Talk to the farmer who found you.",
		"reward_coins": 0, "reward_xp": 0,
	},
	{
		"id": "ch2", "num": 2, "title": "A Second Chance",
		"subtitle": "Dirt under the nails",
		"blurb": "Talukdar gives him work, a roof and a reason to keep breathing. Something in his hands answers the weather.",
		"objective": "Plant and harvest your first crop for Talukdar.",
		"hint": "Till a plot south of the plaza, plant a seed, water it and wait.",
		"reward_coins": 40, "reward_xp": 60,
	},
	{
		"id": "ch3", "num": 3, "title": "Life in Ashmara",
		"subtitle": "Small village, long memories",
		"blurb": "The village starts to know his name. Rafi haggles, Rahima watches the sky, and Mitu asks the question nobody else dares.",
		"objective": "Earn the village's trust. Talk to its people.",
		"hint": "Speak with Rahima, Rafi, Mitu and Lina, and trade at the market.",
		"reward_coins": 60, "reward_xp": 80,
	},
	{
		"id": "ch4", "num": 4, "title": "The Night of Monsters",
		"subtitle": "What the storm woke",
		"blurb": "Monsters come down the east road, and Ashraful's blood answers the thunder before his blade does.",
		"objective": "Defend Ashmara from the raid.",
		"hint": "Survive the night; the raid begins after your second harvest.",
		"reward_coins": 90, "reward_xp": 120,
	},
	{
		"id": "ch5", "num": 5, "title": "The Adventurers' Guild",
		"subtitle": "A licence, not a favour",
		"blurb": "Karim signs him in at rank F. The guild has rules, rivals and a wall of names that never came back.",
		"objective": "Register at the guild and take a licence.",
		"hint": "Lina registers new adventurers at the desk in the guild hall.",
		"reward_coins": 70, "reward_xp": 110,
	},
	{
		"id": "ch6", "num": 6, "title": "Beyond the Village",
		"subtitle": "Roads that leave the valley",
		"blurb": "Mistwood, the Frostveil passes, Emberfall and the drowned capital road. The world is larger than one field.",
		"objective": "Discover the regions beyond Ashmara.",
		"hint": "Open the world map (M) and travel once you have found a waystone.",
		"reward_coins": 120, "reward_xp": 180,
	},
	{
		"id": "ch7", "num": 7, "title": "The Mystery of the Thunder",
		"subtitle": "The sky remembers",
		"blurb": "In the forgotten ruins an inscription names the storm that took him - and the thing the storm was looking for.",
		"objective": "Read the inscriptions of the Forgotten Ruins.",
		"hint": "Find the three storm inscriptions across the regions.",
		"reward_coins": 200, "reward_xp": 320,
	},
]

## Cinematic beats played when a chapter opens. Beat kinds are handled by
## Cutscene: line, narrator, fade, wait, sfx, flash, shake, camera, banner,
## weather, music, power, heal, chapter.
const CHAPTER_BEATS := {
	"ch1": [
		{"kind": "fade", "to": "black", "time": 0.6},
		{"kind": "banner", "text": "CHAPTER I", "sub": "The Man Who Fell from the Sky"},
		{"kind": "wait", "time": 1.1},
		{"kind": "fade", "to": "clear", "time": 1.0},
		{"kind": "narrator", "text": "Rain on a road that belonged to nobody. Twenty-seven years old, six feet tall, a master's degree in a folder he had sold for food."},
		{"kind": "narrator", "text": "Unemployment. Overpopulation. A city that sold its last honest job to someone's cousin."},
		{"kind": "narrator", "text": "One month of sleeping beside the road had taught him the shape of the sky."},
		{"kind": "sfx", "name": "thunder"},
		{"kind": "flash", "time": 0.5},
		{"kind": "shake", "strength": 9.0, "time": 0.7},
		{"kind": "fade", "to": "black", "time": 0.5},
		{"kind": "wait", "time": 1.4},
		{"kind": "narrator", "text": "Thunder. Then heartbeat. Then nothing at all."},
		{"kind": "wait", "time": 1.0},
		{"kind": "fade", "to": "clear", "time": 1.2},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "worried",
			"text": "Easy. Easy, lad. You are on the ground, not in the ground."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "tired",
			"text": "Is this... did I die? Is this the part after?"},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "smile",
			"text": "If it is, the afterlife has terrible roads and very good soil. I am Talukdar. I farm south of Ashmara."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "tired",
			"text": "Ashraful. I was... there was a storm. And then nothing."},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "neutral",
			"text": "The sky has been strange since the spring. Come on. Walk. The village feeds anyone who works."},
	],
	"ch2": [
		{"kind": "banner", "text": "CHAPTER II", "sub": "A Second Chance"},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "smile",
			"text": "The south field is yours for as long as you work it. That is the whole offer."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "neutral",
			"text": "You are giving a stranger a field."},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "neutral",
			"text": "I am giving a hungry man work. The field stays mine. Fair?"},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "smile",
			"text": "Fair."},
		{"kind": "wait", "time": 0.6},
		{"kind": "narrator", "text": "That evening, washing the soil from his hands, a spark jumped from his palm to the water - blue, and hot, and patient."},
		{"kind": "sfx", "name": "thunder"},
		{"kind": "flash", "time": 0.25},
		{"kind": "power", "id": "spark"},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "worried",
			"text": "That is not a callus. That is not... anything I know."},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "worried",
			"text": "Put that away until you understand it. Storms here have long memories."},
	],
	"ch3": [
		{"kind": "banner", "text": "CHAPTER III", "sub": "Life in Ashmara"},
		{"kind": "narrator", "text": "Days turned into a season. The field answered him. The village started saying his name without pointing first."},
		{"kind": "line", "speaker": "Elder Rahima", "portrait": "rahima", "expr": "neutral",
			"text": "You work like a man with something to prove. What are you proving, boy?"},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "tired",
			"text": "That I am not nothing. Where I come from, a degree and six feet were not enough."},
		{"kind": "line", "speaker": "Elder Rahima", "portrait": "rahima", "expr": "smile",
			"text": "Here, soil does not ask for papers. Neither do I."},
		{"kind": "line", "speaker": "Merchant Rafi", "portrait": "rafi", "expr": "smile",
			"text": "Special price for the man the sky threw away! Do not tell the others."},
		{"kind": "line", "speaker": "Mitu", "portrait": "mitu", "expr": "smile",
			"text": "Did it hurt? The lightning? Did you see a tunnel?"},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "worried",
			"text": "I saw a road. And then rain that was not rain."},
	],
	"ch4": [
		{"kind": "banner", "text": "CHAPTER IV", "sub": "The Night of Monsters"},
		{"kind": "weather", "value": "storm"},
		{"kind": "music", "name": "boss"},
		{"kind": "narrator", "text": "They came down the east road with the storm behind them, as if the weather had opened a door and pushed them through."},
		{"kind": "line", "speaker": "Elder Rahima", "portrait": "rahima", "expr": "angry",
			"text": "Monsters on the east road! They smelled the harvest."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "angry",
			"text": "Then they can smell me instead."},
		{"kind": "narrator", "text": "The first goblin died before Ashraful knew he had moved. The second one died with lightning in its chest - and this time it had not come from the sky."},
		{"kind": "power", "id": "sight"},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "worried",
			"text": "You called the storm, lad. It answered you. That is not a gift. That is a debt."},
	],
	"ch5": [
		{"kind": "banner", "text": "CHAPTER V", "sub": "The Adventurers' Guild"},
		{"kind": "line", "speaker": "Guildmaster Karim", "portrait": "karim", "expr": "neutral",
			"text": "I saw that fight. Footwork, timing, no panic. The guild needs people like you."},
		{"kind": "line", "speaker": "Receptionist Lina", "portrait": "lina", "expr": "smile",
			"text": "Name: Ashraful. Rank: F. Next of kin? It is a tradition, not a prediction."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "tired",
			"text": "Nobody. Not in this world."},
		{"kind": "line", "speaker": "Receptionist Lina", "portrait": "lina", "expr": "worried",
			"text": "Then write Talukdar. He will complain about the paperwork and he will come anyway."},
		{"kind": "narrator", "text": "The guild wall held a hundred carved names. Forty of them had a line struck through, the way a debt is cancelled."},
		{"kind": "line", "speaker": "Guildmaster Karim", "portrait": "karim", "expr": "neutral",
			"text": "Ranks run F to S. Every one is an examination. Nothing here is bought."},
	],
	"ch6": [
		{"kind": "banner", "text": "CHAPTER VI", "sub": "Beyond the Village"},
		{"kind": "narrator", "text": "The guild's maps were older than the guild. Roads ran out of the valley toward places the village only named in warnings."},
		{"kind": "line", "speaker": "Guildmaster Karim", "portrait": "karim", "expr": "neutral",
			"text": "Mistwood east. Frostveil north. Emberfall south. And the drowned ruins on the old capital road."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "neutral",
			"text": "And the capital?"},
		{"kind": "line", "speaker": "Guildmaster Karim", "portrait": "karim", "expr": "worried",
			"text": "Stormhold keeps its gates for people with papers. You will want a rank first."},
		{"kind": "line", "speaker": "Talukdar", "portrait": "talukdar", "expr": "smile",
			"text": "Take the waystones, lad. Every road here remembers where it has been."},
		{"kind": "power", "id": "surge"},
	],
	"ch7": [
		{"kind": "banner", "text": "CHAPTER VII", "sub": "The Mystery of the Thunder"},
		{"kind": "weather", "value": "storm"},
		{"kind": "narrator", "text": "The Forgotten Ruins did not look like a place where anything had ended. They looked like a place where something had been interrupted."},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "worried",
			"text": "This carving is a storm. And a figure inside it."},
		{"kind": "narrator", "text": "THE SKY REMEMBERS THE ONE IT STRUCK. IT CALLS WHAT IT LOST.", "inscription": true},
		{"kind": "line", "speaker": "Ashraful", "portrait": "ashraful", "expr": "tired",
			"text": "So it was not an accident. It was... a retrieval."},
		{"kind": "narrator", "text": "Somewhere above the ruins, thunder answered him - once, deliberately, the way a person knocks."},
		{"kind": "sfx", "name": "thunder"},
		{"kind": "narrator", "text": "The story of why the storm needed a man from another world was not finished. But for the first time, Ashraful understood that it had begun before he was born."},
	],
}

# ------------------------------------------------------------------- powers
## Lightning is a story reward and a resource, never a free win: each power
## costs stamina, has a long cooldown, and scales with level rather than
## replacing the weapon.
const POWERS := [
	{
		"id": "spark", "name": "Static Spark", "chapter": 2, "icon": "spark",
		"stamina": 18.0, "cooldown": 40.0, "damage": 12.0, "radius": 96.0,
		"kind": "burst",
		"blurb": "A short arc of blue lightning. Costs a fifth of a young adventurer's stamina.",
	},
	{
		"id": "sight", "name": "Storm Sight", "chapter": 4, "icon": "sight",
		"stamina": 10.0, "cooldown": 60.0, "damage": 0.0, "radius": 220.0,
		"kind": "reveal",
		"blurb": "The air shows what it remembers: hidden seams, buried caches and old inscriptions.",
	},
	{
		"id": "surge", "name": "Thunder Step", "chapter": 6, "icon": "surge",
		"stamina": 26.0, "cooldown": 75.0, "damage": 26.0, "radius": 120.0,
		"kind": "dash",
		"blurb": "A crack of displaced air: a short dash that leaves lightning where he stood.",
	},
]

# ------------------------------------------------------------------ regions
## Every playable region is generated from this data, so a new area is a table
## entry rather than a hand-built map. `zone` picks the terrain recipe in
## RegionBuilder; colours tint the shared tileset and props.
const REGIONS := {
	"ashmara": {
		"name": "Ashmara Village", "zone": "village", "level": 1, "chapter": 1,
		"order": 0, "playable": false, "start_discovered": true,
		"blurb": "A farming village of forty roofs, one well and one stubborn bell.",
		"music": "village", "ambience": "village", "weather": "clear",
		"connections": ["whispering_forest"],
		"travel_point": "ashmara_plaza", "lore": "lore_ashmara", "secret": "",
	},
	"whispering_forest": {
		"name": "Ancient Whispering Forest", "zone": "forest", "level": 3, "chapter": 3,
		"order": 1, "playable": false, "start_discovered": false,
		"blurb": "The old wood east of the plaza. Travellers say the leaves repeat what you tell them.",
		"music": "explore", "ambience": "forest", "weather": "clear",
		"connections": ["ashmara", "mistwood"],
		"travel_point": "forest_glade", "lore": "lore_forest", "secret": "forest_whisper",
	},
	"mistwood": {
		"name": "Mistwood Swamp", "zone": "swamp", "level": 6, "chapter": 6,
		"order": 2, "playable": true, "start_discovered": false,
		"blurb": "Drowned roots and lantern-fog. The water remembers every footprint.",
		"music": "swamp", "ambience": "swamp", "weather": "fog",
		"ground": 0.78, "fog": 0.5, "connections": ["whispering_forest", "forgotten_ruins"],
		"travel_point": "mistwood_causeway", "lore": "lore_mistwood_inscription",
		"secret": "mistwood_hollow", "monsters": ["mire_toad", "bog_wisp", "swamp_lurker"],
		"resources": ["herb", "bush", "rock"], "lore_count": 1,
	},
	"frostveil": {
		"name": "Frostveil Mountains", "zone": "frost", "level": 9, "chapter": 6,
		"order": 3, "playable": true, "start_discovered": false,
		"blurb": "Wind that files the stone, and snow that falls upward at dusk.",
		"music": "frost", "ambience": "wind", "weather": "snow",
		"ground": 0.86, "fog": 0.35, "connections": ["ashmara", "stormhold"],
		"travel_point": "frostveil_camp", "lore": "lore_frostveil",
		"secret": "frostveil_ice_cave", "monsters": ["frost_wolf", "ice_wraith", "frost_giant"],
		"resources": ["rock", "herb"], "lore_count": 1,
	},
	"emberfall": {
		"name": "Emberfall Valley", "zone": "ember", "level": 12, "chapter": 6,
		"order": 4, "playable": true, "start_discovered": false,
		"blurb": "A valley of warm ash where the ground keeps yesterday's heat.",
		"music": "ember", "ambience": "wind", "weather": "ash",
		"ground": 0.9, "fog": 0.18, "connections": ["ashmara", "forgotten_ruins"],
		"travel_point": "emberfall_camp", "lore": "lore_emberfall",
		"secret": "emberfall_vent", "monsters": ["ember_imp", "ash_hound", "magma_brute"],
		"resources": ["rock", "herb"], "lore_count": 1,
	},
	"forgotten_ruins": {
		"name": "Forgotten Ruins", "zone": "ruins", "level": 14, "chapter": 7,
		"order": 5, "playable": true, "start_discovered": false,
		"blurb": "A court of pale stone with its roof taken by the sky it used to worship.",
		"music": "ruins", "ambience": "wind", "weather": "fog",
		"ground": 0.82, "fog": 0.3, "connections": ["mistwood", "emberfall", "stormhold"],
		"travel_point": "ruins_court", "lore": "lore_ruins_inscription",
		"secret": "ruins_under_court", "monsters": ["ruin_sentinel", "ruin_wraith", "stone_choir"],
		"resources": ["rock", "herb"], "lore_count": 1,
	},
	"stormhold": {
		"name": "Stormhold, the Capital", "zone": "city", "level": 16, "chapter": 6,
		"order": 6, "playable": true, "start_discovered": false,
		"blurb": "Banner-lined streets, a bell tower that rings the hour twice, and gates that ask for papers.",
		"music": "city", "ambience": "city", "weather": "clear",
		"ground": 0.92, "fog": 0.05, "connections": ["frostveil", "forgotten_ruins"],
		"travel_point": "stormhold_gate", "lore": "lore_stormhold",
		"secret": "", "monsters": [], "resources": [], "lore_count": 1,
	},
}

# --------------------------------------------------------------------- lore
## Discoverable books, journals and inscriptions. Lore is proof of exploration
## and the quiet engine of the main mystery.
const LORE := [
	{"id": "lore_ashmara", "title": "Ashmara's Bell", "kind": "book",
		"region": "ashmara", "chapter": 3, "pages": 2,
		"text": "The bell was cast from a storm-struck plough and rung only when the road brought trouble.\nForty roofs, one well, one bell. The village has outlived three kingdoms by refusing to move."},
	{"id": "lore_forest", "title": "A Forester's Journal", "kind": "journal",
		"region": "whispering_forest", "chapter": 3, "pages": 2,
		"text": "Third night in the east wood. The leaves repeat what I say, so I have stopped saying names.\nLast night they answered a question I had not asked out loud."},
	{"id": "lore_mistwood_inscription", "title": "Inscription: The Drowned Road", "kind": "inscription",
		"region": "mistwood", "chapter": 6, "pages": 1,
		"text": "THE ROAD WAS DROWNED TO KEEP SOMETHING FROM WALKING IT. THE WATER IS A DOOR, NOT A GRAVE."},
	{"id": "lore_frostveil", "title": "Frostveil Trail Marker", "kind": "inscription",
		"region": "frostveil", "chapter": 6, "pages": 1,
		"text": "CLIMB ONLY AT DAWN. THE SNOW FALLS UPWARD AFTER DUSK, AND IT TAKES WHAT IT FINDS."},
	{"id": "lore_emberfall", "title": "Emberfall Survey", "kind": "journal",
		"region": "emberfall", "chapter": 6, "pages": 2,
		"text": "The valley's ash is warm in winter and cold in summer - as if the ground keeps the opposite season.\nThe guild says a star fell here. The ash says it was still burning when it landed."},
	{"id": "lore_ruins_inscription", "title": "Inscription: The Sky's Debt", "kind": "inscription",
		"region": "forgotten_ruins", "chapter": 6, "pages": 1,
		"text": "THE SKY REMEMBERS THE ONE IT STRUCK. IT CALLS WHAT IT LOST. A BODY IS ONLY A DOOR."},
	{"id": "lore_ruins_choir", "title": "The Stone Choir", "kind": "book",
		"region": "forgotten_ruins", "chapter": 7, "pages": 2,
		"text": "Nine figures stand in a ring, mouths open, facing a tenth that is missing.\nThe guidebook calls them singers. The chisel marks say they were screaming."},
	{"id": "lore_stormhold", "title": "Stormhold Gate Notice", "kind": "book",
		"region": "stormhold", "chapter": 6, "pages": 2,
		"text": "By order of the Council: no unlicensed adventurer beyond the inner gate.\nThe second bell rings for the storm, not the hour. Do not ask which storm."},
	{"id": "lore_storm_song", "title": "The Storm Song", "kind": "book",
		"region": "ashmara", "chapter": 5, "pages": 3,
		"text": "A children's rhyme: Thunder knocks, thunder calls, thunder borrows, thunder falls.\nRahima sings only the first two lines. When asked for the rest she says the third line is not a line, it is a promise."},
	{"id": "lore_talukdar_letters", "title": "Talukdar's Letters", "kind": "journal",
		"region": "ashmara", "chapter": 4, "pages": 2,
		"text": "To my daughter, who left for the capital and does not write:\nA man fell out of the sky into my south field. He works like he is paying off a debt nobody gave him."},
	{"id": "lore_smith_notes", "title": "A Smith's Notes on Storm Iron", "kind": "journal",
		"region": "ashmara", "chapter": 6, "pages": 2,
		"text": "Storm iron will not hold an edge near its finder's anger. Reheat it, speak to it calmly, quench it in rain.\nRidiculous? The blade disagrees."},
	{"id": "lore_capital_archive", "title": "Archive Fragment", "kind": "book",
		"region": "stormhold", "chapter": 7, "pages": 3,
		"text": "Year 312: a storm without rain crossed the eastern sky and stopped above the ruins for nine days.\nYear 313: the court ordered the inscriptions buried. The mason who obeyed left a copy of this fragment here."},
]

# ----------------------------------------------------------------- festivals
## Seasonal village festivals. They are calendar events rather than new maps:
## the village changes clothes, prices and dialogue for a day.
const FESTIVALS := [
	{"id": "thunder_vigil", "name": "The Thunder Vigil", "season": "spring", "day": 3,
		"blurb": "Ashmara leaves a lantern on every doorstep and tells no jokes about storms.",
		"bonus": "renown", "region": "ashmara"},
	{"id": "ember_night", "name": "Ember Night", "season": "summer", "day": 5,
		"blurb": "Bonfires on the plaza until dawn. Rafi sells honeyed pears at twice the price and twice the line.",
		"bonus": "discount", "region": "ashmara"},
	{"id": "harvest_bell", "name": "The Harvest Bell", "season": "autumn", "day": 4,
		"blurb": "The bell rings for something other than trouble. Crops sell for a quarter more.",
		"bonus": "crop_price", "region": "ashmara"},
	{"id": "first_snow", "name": "First Snow", "season": "winter", "day": 1,
		"blurb": "The village shares a meal under the first snow. Nobody is allowed to eat alone.",
		"bonus": "gift", "region": "ashmara"},
]

# -------------------------------------------------------------- relationships
## Friendship is earned by showing up: talking, sharing meals, doing the
## village's work. Levels unlock dialogue, discounts and one story errand each.
const RELATIONSHIP_LEVELS := [0, 20, 50, 90]
const RELATIONSHIP_NAMES := ["Stranger", "Neighbour", "Friend", "Confidant"]
const RELATIONSHIP_POINTS := {"greeting": 2, "gift": 8, "quest": 12, "festival": 10}

const PEOPLE := {
	"talukdar": {
		"name": "Talukdar", "role": "Farmer, and the man who found you",
		"likes": ["crop_rice", "crop_potato", "wood"],
		"gift_line": "You brought me rice? Sit. I will pretend I have not already eaten.",
		"mentor": true,
		"lines": {
			"Stranger": ["Follow the road west. The village is not far."],
			"Neighbour": [
				"Water the crops after planting. Dry soil is a slow way to starve.",
				"Chop trees by the road for wood. Rocks give stone. Everything sells.",
			],
			"Friend": [
				"You have the look of a man who sleeps well now. Good.",
				"When I was young I left this valley for one year. I came back with a wife and forty regrets.",
			],
			"Confidant": [
				"I had a daughter. She went to Stormhold for work and the city kept her.",
				"If you ever reach the capital, tell her the south field is still hers.",
			],
		},
	},
	"rahima": {
		"name": "Elder Rahima", "role": "Village elder",
		"likes": ["herb", "crop_moonbell", "potion"],
		"gift_line": "Herbs. You have been listening, boy.",
		"mentor": true,
		"lines": {
			"Stranger": ["You arrived with the storm. Ashmara has seen stranger things."],
			"Neighbour": [
				"Work the land first. A full stomach makes a steady hand.",
				"The bell rings for trouble. Lately it rings before anyone sees the trouble.",
			],
			"Friend": [
				"My grandmother sang a song about thunder that borrows. She never sang the last line.",
				"You should ask Talukdar about his daughter. Not today. When he is ready.",
			],
			"Confidant": [
				"The third line is: thunder pays what thunder owes. I have always hated it.",
				"Whatever the sky wants from you, do not give it everything at once.",
			],
		},
	},
	"rafi": {
		"name": "Merchant Rafi", "role": "Market stall",
		"likes": ["crop_tomato", "crop_cabbage", "fish"],
		"gift_line": "For me? I will sell it, obviously. But I will think of you.",
		"discount": true,
		"lines": {
			"Stranger": ["Seeds, tonics, a fair price. Fair for me."],
			"Neighbour": ["Bring me crops and I will bring you coin. The board has supply contracts."],
			"Friend": ["For you: six percent off. Do not tell the others, they will want to be liked."],
			"Confidant": [
				"Ten percent. And if the council asks, you are my cousin.",
				"Stormhold prices are double ours. Do not let them cheat you when you go."],
		},
	},
	"karim": {
		"name": "Guildmaster Karim", "role": "Adventurers' Guild",
		"likes": ["ogre_horn", "beast_hide", "guild_blade"],
		"gift_line": "Proof of a hunt. Better than a letter of recommendation.",
		"lines": {
			"Stranger": ["The guild takes proven fighters only."],
			"Neighbour": ["Ranks run F to S. Every one is an examination, nothing is bought."],
			"Friend": [
				"The wall of names is not decoration. It is a warning with spelling mistakes.",
				"Take the regional licences slowly. Dead heroes do not get promoted.",
			],
			"Confidant": ["Forty names struck through. I carved eleven of them myself."],
		},
	},
	"lina": {
		"name": "Receptionist Lina", "role": "Guild desk",
		"likes": ["crop_moonbell", "mushroom", "flour"],
		"gift_line": "Flowers for the desk. Now the board looks friendly.",
		"lines": {
			"Stranger": ["Name, trade and next of kin. The last one is tradition, not a prediction."],
			"Neighbour": ["Daily board renews at midnight. Weekly bounties on the seventh day."],
			"Friend": ["I keep the names of everyone who has not come back. It is a short list, lately."],
			"Confidant": ["If you go to the ruins, take a second lantern. The first one always goes out."],
		},
	},
	"mitu": {
		"name": "Mitu", "role": "Village child",
		"likes": ["crop_carrot", "egg", "fiber"],
		"gift_line": "A carrot! I am going to name it and then eat it.",
		"lines": {
			"Stranger": ["Did you really fall out of the sky?"],
			"Neighbour": ["When I grow up I want to hit monsters like you do. ...but also farm. Farming is safer."],
			"Friend": ["I told everyone the lightning made you. They said I was being silly. I am not silly."],
			"Confidant": ["If the sky takes you back, can I have your axe? ...Too soon? Sorry."],
		},
	},
}

# The chapter in which a region becomes reachable, and the rank gate for the
# capital. Keeps the campaign from opening every map on day one.
const REGION_GATES := {
	"whispering_forest": {"chapter": 1},
	"mistwood": {"chapter": 6},
	"frostveil": {"chapter": 6},
	"emberfall": {"chapter": 6},
	"forgotten_ruins": {"chapter": 6},
	"stormhold": {"chapter": 6, "rank": 2},
}


# ---------------------------------------------------------------- accessors
static func chapter(num: int) -> Dictionary:
	for c: Dictionary in CHAPTERS:
		if int(c["num"]) == num:
			return c
	return {}


static func chapter_count() -> int:
	return CHAPTERS.size()


static func beats_for(num: int) -> Array:
	var c := chapter(num)
	return (CHAPTER_BEATS.get(String(c.get("id", "")), []) as Array).duplicate(true)


static func power(id: String) -> Dictionary:
	for p: Dictionary in POWERS:
		if String(p["id"]) == id:
			return p
	return {}


static func power_ids() -> Array:
	var out: Array = []
	for p: Dictionary in POWERS:
		out.append(String(p["id"]))
	return out


static func region(id: String) -> Dictionary:
	return REGIONS.get(id, {})


static func region_ids() -> Array:
	var out: Array = []
	for id: String in REGIONS:
		out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		return int(REGIONS[a].get("order", 0)) < int(REGIONS[b].get("order", 0)))
	return out


static func playable_regions() -> Array:
	var out: Array = []
	for id: String in region_ids():
		if bool(region(id).get("playable", false)):
			out.append(id)
	return out


static func region_name(id: String) -> String:
	return String(region(id).get("name", id.capitalize()))


static func region_gate(id: String) -> Dictionary:
	return REGION_GATES.get(id, {})


static func lore(id: String) -> Dictionary:
	for entry: Dictionary in LORE:
		if String(entry["id"]) == id:
			return entry
	return {}


static func lore_ids() -> Array:
	var out: Array = []
	for entry: Dictionary in LORE:
		out.append(String(entry["id"]))
	return out


static func lore_for_region(region_id: String) -> Array:
	var out: Array = []
	for entry: Dictionary in LORE:
		if String(entry.get("region", "")) == region_id:
			out.append(entry)
	return out


static func inscription_count() -> int:
	var total := 0
	for entry: Dictionary in LORE:
		if String(entry.get("kind", "")) == "inscription":
			total += 1
	return total


static func inscription_ids() -> Array:
	var out: Array = []
	for entry: Dictionary in LORE:
		if String(entry.get("kind", "")) == "inscription":
			out.append(String(entry["id"]))
	return out


static func festival_for(season: String, season_day: int) -> Dictionary:
	for f: Dictionary in FESTIVALS:
		if String(f.get("season", "")) == season and int(f.get("day", 0)) == season_day:
			return f
	return {}


static func festival_ids() -> Array:
	var out: Array = []
	for f: Dictionary in FESTIVALS:
		out.append(String(f["id"]))
	return out


static func person(id: String) -> Dictionary:
	return PEOPLE.get(id, {})


static func person_ids() -> Array:
	var out: Array = []
	for id: String in PEOPLE:
		out.append(id)
	return out


static func relationship_name(points: int) -> String:
	var idx := 0
	for i in RELATIONSHIP_LEVELS.size():
		if points >= int(RELATIONSHIP_LEVELS[i]):
			idx = i
	return String(RELATIONSHIP_NAMES[clampi(idx, 0, RELATIONSHIP_NAMES.size() - 1)])


static func relationship_level(points: int) -> int:
	var idx := 0
	for i in RELATIONSHIP_LEVELS.size():
		if points >= int(RELATIONSHIP_LEVELS[i]):
			idx = i
	return idx


static func lines_for(id: String, level_name: String) -> Array:
	var profile := person(id)
	var lines: Dictionary = profile.get("lines", {})
	var out: Array = lines.get(level_name, [])
	if out.is_empty():
		out = lines.get("Stranger", [])
	return out


static func likes(id: String) -> Array:
	return (person(id).get("likes", []) as Array)


## Friendship discount applied at Rafi's stall: 100% down to 90%.
static func discount_for_level(level: int) -> float:
	match clampi(level, 0, 3):
		1:
			return 0.97
		2:
			return 0.94
		3:
			return 0.9
	return 1.0
