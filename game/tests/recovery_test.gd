extends "res://tests/Client.gd"

const Profile = preload("res://src/api/LocalProfile.gd")

func run():
	var file: String = app.session.profile.path
	var folder := OS.get_environment("KIVOTOS_TEST_DATA")
	check(folder.is_absolute_path() and file.get_base_dir()==folder,"recovery requires temporary directory")
	check(app.screen=="title" and FileAccess.file_exists(file),"first launch")
	var original: String = app.session.profile.token
	# Both a well-formed but unknown guest and an interrupted local write require consent.
	for damaged in [JSON.stringify({"token":"unknown-guest"}),"{",JSON.stringify({"token":original,"pending":{"body":{}}})]:
		var stream := FileAccess.open(file, FileAccess.WRITE)
		check(stream!=null,"write test file")
		stream.store_string(damaged)
		stream.close()
		app.session.profile = Profile.new()
		app.show_title()
		await idle()
		check(app.screen=="offline" and app.old_context=="authrequired","unreadable identity")
		await button("retry")
		check(app.screen=="offline" and not app.panel.confirm_new,"retry must not confirm")
		await button("new")
		check(app.screen=="offline" and FileAccess.get_file_as_string(file)==damaged,"first click must not overwrite")
		await button("new")
		check(app.screen=="title" and app.session.slots.is_empty(),"fresh title with empty slots")
		check(original!=app.session.profile.token and app.session.profile.token==Profile.new().token,"new persisted identity")
		var found := false
		for candidate in DirAccess.get_files_at(folder):
			if candidate.begins_with(file.get_file()+".backup-"):
				if FileAccess.get_file_as_string(folder.path_join(candidate))==damaged:
					found = true
		check(found,"missing verbatim backup")
	await keypress(KEY_ENTER)
	check(app.screen=="board" and app.session.revision==0,"fresh guest can enter")
	print("PASS Unknown guest and damaged files require confirmation, preserve backups and allow a fresh start")
	await goodbye()
