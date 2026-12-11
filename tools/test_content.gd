extends SceneTree

## Headless content validation for Siluh Renceng.
## Run: godot --headless --path . --script res://tools/test_content.gd

const Data = preload("res://scripts/data.gd")

var failures: Array[String] = []
var checks := 0


func expect(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	var nodes: Array = Data.NODES
	# Updated expectations for expanded content
	expect(nodes.size() >= 60, "node count should be >= 60, got %d" % nodes.size())
	expect(Data.AREAS.size() >= 14, "should have >= 14 areas, got %d" % Data.AREAS.size())
	expect(Data.ENEMIES.size() >= 90, "should have >= 90 enemies, got %d" % Data.ENEMIES.size())
	expect(Data.SKILLS.size() >= 42, "should have >= 42 skills, got %d" % Data.SKILLS.size())
	expect(Data.ITEMS.size() >= 29, "should have >= 29 items, got %d" % Data.ITEMS.size())
	expect(nodes[-1].id == "akhir" and nodes[-1].kind == "final", "final node should be last and use the final dialogue")

	var required_enemies := ["boss_lava", "boss_naga", "boss_dosa", "boss_cahaya", "boss_kristal", "boss_pohon", "boss_pintu", "beast_api_2", "spirit_bambu_2", "spirit_bambu_3", "construct_baja_2", "cultist_baja_2", "spirit_air_2", "spirit_api_2", "construct_tanah_2", "beast_tanah_2", "spirit_tanah_2", "beast_bambu_2", "cultist_tanah_2", "bandit_baja_3"]
	for eid in required_enemies:
		expect(Data.ENEMIES.has(eid), "missing enemy " + eid)
	var required_skills := ["goris_lava", "rongga_naga", "timbang_sejarah", "nyanyian_roh", "ruang_kristal", "mengalir_akar", "mantel_kuil", "fanfar_lava", "derai_bambu", "diam_kuil"]
	for sid in required_skills:
		expect(Data.SKILLS.has(sid), "missing skill " + sid)
	var required_items := ["ramuan_lava", "bunga_naga", "kerang_roh", "batu_kristal", "minyak_bambu", "es_kristal", "darma_hutan", "kunci_kuil"]
	for iid in required_items:
		expect(Data.ITEMS.has(iid), "missing item " + iid)
	var required_nodes := ["api_masuk", "api_cerita", "api_kamp", "api_boss", "bambu_masuk", "bambu_cerita", "bambu_kamp", "bambu_boss", "kota_masuk", "kota_cerita", "kota_kamp", "kota_boss", "roh_masuk", "roh_cerita", "roh_kamp", "roh_boss", "kristal_masuk", "kristal_cerita", "kristal_kamp", "kristal_boss", "hutan_masuk", "hutan_cerita", "hutan_kamp", "hutan_boss", "kuil_masuk", "kuil_cerita", "kuil_kamp", "kuil_boss"]
	for nid in required_nodes:
		var found := false
		for n in nodes:
			if n.id == nid:
				found = true
				break
		expect(found, "missing node " + nid)

	var seen := {}
	for n in nodes:
		var id := String(n.id)
		expect(not seen.has(id), "duplicate node id: %s" % id)
		seen[id] = true
		expect(int(n.area) >= 0 and int(n.area) < Data.AREAS.size(), "node %s has invalid area" % id)
		expect(String(n.kind) in ["story", "camp", "boss", "battle", "final"], "node %s has bad kind" % id)
		for eid in n.get("enemies", []):
			expect(Data.enemy(String(eid)).size() > 0, "node %s references missing enemy %s" % [id, eid])
		if String(n.kind) == "story":
			expect(Data.dialogue(String(n.dialogue)).size() > 0, "story node %s has no dialogue" % id)
		if String(n.kind) == "final":
			expect(id == "akhir", "final node should be 'akhir', got %s" % id)
			expect(String(n.dialogue) == "final", "final node should use the final dialogue")

	# Original valley content must exist and be wired in.
	for id in ["tebing", "taman", "penjaga", "sumur", "kamp3"]:
		expect(seen.has(id), "missing valley node %s" % id)
	expect(Data.node("penjaga").kind == "boss", "penjaga should be a boss")
	expect(Data.node("kamp3").checkpoint == true, "kamp3 should be a checkpoint")

	# New area nodes (first batch) must exist
	for id in ["rawa_masuk", "rawa_tengah", "rawa_kamp", "rawa_boss",
	           "gurun_masuk", "gurun_ruin", "gurun_pusat", "gurun_kamp", "gurun_boss",
	           "puncak_masuk", "puncak_tengah", "puncak_guha", "puncak_boss"]:
		expect(seen.has(id), "missing new area node %s" % id)
	expect(Data.node("rawa_boss").kind == "boss", "rawa_boss should be a boss")
	expect(Data.node("gurun_boss").kind == "boss", "gurun_boss should be a boss")
	expect(Data.node("puncak_boss").kind == "boss", "puncak_boss should be a boss")
	expect(Data.node("rawa_kamp").checkpoint == true, "rawa_kamp should be a checkpoint")
	expect(Data.node("gurun_kamp").checkpoint == true, "gurun_kamp should be a checkpoint")
	expect(Data.node("puncak_guha").checkpoint == true, "puncak_guha should be a checkpoint")

	# Enemies, skills and items used by the new content.
	# Check enemies that should definitely exist
	for eid in ["larva_batu", "hantu", "penjaga", "bandit_tanah_0", "bandit_tanah_1", "bandit_baja_0", "bandit_baja_1",
	            "bandit_air_0", "bandit_air_1", "beast_tanah_0", "beast_tanah_1", "spirit_tanah_0", "spirit_tanah_1",
	            "spirit_air_0", "spirit_air_1", "bandit_fisik_0", "bandit_fisik_1", "bandit_fisik_2",
	            "bandit_api_0", "bandit_api_1", "bandit_api_2", "bandit_tanah_2", "bandit_bambu_0", "bandit_bambu_1",
	            "bandit_bambu_2", "bandit_baja_2", "cultist_api_0", "cultist_api_1", "cultist_air_0", "cultist_air_1",
	            "cultist_tanah_0", "cultist_tanah_1", "cultist_bambu_0", "cultist_bambu_1", "cultist_baja_0", "cultist_baja_1",
	            "beast_api_0", "beast_api_1", "beast_air_1", "beast_bambu_0", "beast_bambu_1",
	            "spirit_api_0", "spirit_api_1", "spirit_tanah_1", "spirit_bambu_0", "spirit_bambu_1",
	            "spirit_baja_0", "spirit_baja_1", "construct_tanah_0", "construct_tanah_1",
	            "construct_baja_0", "construct_baja_1", "construct_bambu_0", "construct_bambu_1",
	            "boss_api", "boss_air", "boss_tanah", "boss_bambu", "boss_baja", "boss_fisik"]:
		expect(Data.enemy(eid).size() > 0, "missing enemy %s" % eid)
	for sid in ["tebas", "garuda", "air_sumur", "mantra", "tsunami", "erupsi", "angin_puas", "besi_tebal",
	            "akar_penghisap", "cahaya_fajar", "api_neraka", "hujan_meteor", "bambu_ajaib", "tanah_bertali",
	            "geyser", "badai_debu", "petir_bambu", "pelangi_qa", "magnetik", "lumpuhkan", "regenerasi",
	            "kloning_bayangan", "tekanan_darah", "hujan_air_tawar", "benteng_abadi"]:
		expect(Data.skill(sid).size() > 0, "missing skill %s" % sid)
	for iid in ["ramuan_ahli", "bunga_bintang", "kerang_qi", "ramuan_mahkota", "elixir_abadi", "bunga_nirwana",
	            "batu_manikam", "air_kehidupan", "ramuan_racun", "kilat_bambu", "perisai_roh",
	            "minyak_api", "esensi_angin", "kristal_es", "jamur_raksasa", "air_mawar",
	            "totem_pelindung", "kunci_gaib"]:
		expect(Data.item(iid).size() > 0, "missing item %s" % iid)
	expect(Data.speaker("sela").size() > 0, "missing speaker sela")
	for did in ["taman", "sumur", "gurun_ruin"]:
		expect(Data.dialogue(did).size() > 0, "missing dialogue %s" % did)

	# Assets referenced by content must exist on disk.
	for n in nodes:
		for eid in n.get("enemies", []):
			var e := Data.enemy(String(eid))
			if e.is_empty():
				continue
			var sprite := "res://assets/art/sprite_%s.png" % str(e.get("sprite", ""))
			expect(ResourceLoader.exists(sprite), "missing sprite %s for %s" % [sprite, eid])
	for area in Data.AREAS:
		var bg := "res://assets/art/bg_%s.png" % str(area.get("theme", ""))
		expect(ResourceLoader.exists(bg), "missing background %s for area %s" % [bg, area.id])
	expect(ResourceLoader.exists("res://assets/audio/music/area4.ogg"), "missing area4 music")
	# New area music
	for track in ["swamp", "desert_ruins", "frozen_peak", "volcanic", "bamboo_sea", "ancient_city", "spirit_realm",
	              "cave", "forest_interior", "temple_interior"]:
		expect(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % track), "missing music %s" % track)

	# Skills should stay within the level cap and use valid targets/types.
	for sid in Data.SKILLS.keys():
		var s: Dictionary = Data.skill(sid)
		var lvl := int(s.get("unlock_level", 1))
		expect(lvl >= 1 and lvl <= 12, "skill %s has invalid unlock level %d" % [sid, lvl])
		expect(String(s.get("target", "enemy")) in ["enemy", "all", "self"], "skill %s has bad target" % sid)
		expect(String(s.get("type", "")) in ["attack", "heal", "guard", "buff", "offense", "special"], "skill %s has bad type" % sid)

	print("checks: %d, failures: %d" % [checks, failures.size()])
	for f in failures:
		print("FAIL: ", f)
	if failures.is_empty():
		print("CONTENT OK")
	quit(0 if failures.is_empty() else 1)