extends "res://tools/test_campaign.gd"

# Let the opponents win in live combat, then close during the debrief.
func run():
	await launch()
	await hold(KEY_ESCAPE)
	for actor in r.conversation.residents:
		p.position=r.seat_exit(actor.profile.character_id)
		await hold(KEY_E)
		await hold(KEY_E)
		await hold(KEY_7)
	await gate("校园广场")
	await hold(KEY_ESCAPE)
	await gate("足球场")
	p.position=g.club[0].body.position
	await hold(KEY_E)
	await hold(KEY_ESCAPE)
	await hold(KEY_ENTER)
	for i in 3600:
		if g.phase==g.Phase.DEFEAT:break
		await physics_frame
	check(g.phase==g.Phase.DEFEAT and g.elapsed>5,"actual defeat")
	if g.phase!=g.Phase.DEFEAT:
		quit(1)
		return
	await frames(150)
	await capture("defeat-live")
	await frames(155)
	await capture("defeat-enter")
	await hold(KEY_ENTER)
	await frames(30)
	check(ui.resume=="recover" and p.vitals.health==0,"loss dialogue")
	var ids=book.data.active.duplicate()
	await capture("defeat-huddle")
	r.queue_free()
	await frames(2)
	await launch(true)
	check(ui.resume=="recover" and p.vitals.health==0,"reload resumes pending dialogue")
	check(book.data.records.football.losses==1 and ids==book.data.active,"no duplicate loss")
	await hold(KEY_ESCAPE)
	await frames(4)
	await capture("defeat-seated")
	check(p.seated.visible and book.recovered,"automatic seating")
	for actor in book.actors.values():check(actor.vitals.full(),"full roster")
	await hold(KEY_E)
	check(not book.recovered and p.is_physics_processing(),"recovered controls")
	check(ids==book.data.active,"same active roster")
	print("DEFEAT: ",cases," checks, ",failures," failures")
	quit(failures)
