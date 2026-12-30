# Godot 4.x. Run headless as a standalone script. Arguments after -- are GLB paths.
extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var files := OS.get_cmdline_user_args()
    if files.is_empty():
        printerr("请在 -- 后提供一个或多个本地 .glb 文件")
        quit(2)
        return
    var failures := 0
    for path in files:
        var report := inspect(path)
        print(JSON.stringify(report, "  ", false))
        if report.is_empty() or report.has("error"):
            failures += 1
    quit(1 if failures else 0)

func inspect(path: String) -> Dictionary:
    var result := {"file": path.get_file()}
    if not FileAccess.file_exists(path) or path.get_extension().to_lower() != "glb":
        result.error = "需要存在的 GLB 文件"
        return result
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var code := doc.append_from_file(path, state)
    if code != OK:
        result.error = error_string(code)
        return result
    var scene := doc.generate_scene(state)
    if scene == null:
        result.error = "无法生成场景"
        return result
    # In editor-script mode, GLTFDocument can leave importer-only meshes in the scene.
    # Convert those before AnimationPlayer resolves morph targets.
    for source in scene.find_children("*", "ImporterMeshInstance3D", true, false):
        var mesh := MeshInstance3D.new()
        mesh.name = source.name
        mesh.transform = source.transform
        if source.mesh != null:
            mesh.mesh = source.mesh.get_mesh()
        mesh.skin = source.skin
        mesh.set_skeleton_path(source.get_skeleton_path())
        source.replace_by(mesh)
        source.free()
    root.add_child(scene)
    var rigs := scene.find_children("*", "Skeleton3D", true, false)
    var meshes := scene.find_children("*", "MeshInstance3D", true, false)
    var players := scene.find_children("*", "AnimationPlayer", true, false)
    var bound := {}
    result.meshes = meshes.size()
    result.skeletons = rigs.size()
    result.bones = 0
    result.skinned_meshes = 0
    for rig in rigs:
        result.bones += rig.get_bone_count()
    for mesh in meshes:
        var skeleton = mesh.get_node_or_null(mesh.get_skeleton_path())
        if skeleton is Skeleton3D and mesh.skin != null and mesh.skin.get_bind_count() > 0:
            result.skinned_meshes += 1
            bound[skeleton] = true
    result.clips = []
    for player in players:
        player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        for key in player.get_animation_list():
            if key == "RESET":
                continue
            result.clips.append(sample(player, key, bound))
    scene.free()
    return result

func category(key: String) -> String:
    var name := key.to_lower()
    if name.begins_with("normal_attack_"):
        return "普通攻击分段"
    if name == "move_ing":
        return "移动循环候选"
    for word in ["shoot", "fire", "射击", "射撃"]:
        if name.contains(word):
            return "射击候选"
    for word in ["run", "sprint", "跑", "走り"]:
        if name.contains(word):
            return "跑步候选"
    for word in ["walk", "步行", "走路", "歩"]:
        if name.contains(word):
            return "走路候选"
    if name.contains("attack"):
        return "攻击候选，类型待核"
    return "其他或未识别"

func sample(player: AnimationPlayer, key: StringName, bound: Dictionary) -> Dictionary:
    var clip := player.get_animation(key)
    var info := {"name": str(key), "candidate": category(str(key)), "seconds": clip.length,
        "tracks": clip.get_track_count(), "loop": clip.loop_mode != Animation.LOOP_NONE}
    for rig in bound:
        rig.reset_bone_poses()
    player.play(key, 0.0)
    player.advance(0.0)
    var initial := {}
    var changed := {}
    for rig in bound:
        var poses := []
        for i in rig.get_bone_count():
            poses.append(rig.get_bone_pose(i))
        initial[rig] = poses
    # Compare local bone transforms. Ignore scene translation and pure material changes.
    var steps := clampi(ceili(clip.length * 30.0), 12, 300)
    for step in range(1, steps + 1):
        player.seek(clip.length * step / steps, true)
        for rig in bound:
            for i in rig.get_bone_count():
                if not rig.get_bone_pose(i).is_equal_approx(initial[rig][i]):
                    changed[str(rig.get_instance_id()) + "/" + str(i)] = true
    player.stop()
    info.changed_bones_on_skinned_rigs = changed.size()
    return info
