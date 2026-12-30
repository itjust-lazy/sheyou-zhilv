extends "res://tools/test_campaign.gd"

# Only player inputs during battle. No stat or position changes after kickoff.
func compete(limit:int):
	p.position=g.club[0].body.position+Vector2(0,21)
	await hold(KEY_E)
	if ui.page=="story":await hold(KEY_ESCAPE)
	await hold(KEY_ENTER)
	await frames(181)
	for j in 1400:
		if g.phase!=g.Phase.PLAY:break
		for action in ["west","east","north","south"]:Input.action_release(action)
		var foe=g.nearest(g.hero)
		if foe and g.hero.vitals.can_act():
			var gap:Vector2=foe.body.position-p.position
			if gap.length()>limit:
				if absf(gap.x)>14:Input.action_press("east" if gap.x>0 else "west")
				if absf(gap.y)>14:Input.action_press("south" if gap.y>0 else "north")
			else:
				var code=KEY_I if p.vitals.charged() else KEY_K if g.hero.stamina>4 else KEY_J
				key(code,true)
				key(code,false)
		await frames(3)
	for action in ["west","east","north","south"]:Input.action_release(action)
	print(g.team_name," ",limit," ",g.left,":",g.right," time ",g.elapsed," hp ",p.vitals.health)
	await frames(305)
	if g.phase==g.Phase.DEFEAT:
		await hold(KEY_ENTER)
		await frames(28)
		await hold(KEY_ESCAPE)
		check(r.area=="301宿舍" and p.vitals.full() and p.vitals.resting,"defeat rest")
		await hold(KEY_E)
		return
	if ui.page=="story":await hold(KEY_ESCAPE)
	check(g.phase==g.Phase.RESULT,"battle settled")
	await plaza()
	await gate("301宿舍")

func run():
	await launch()
	await hold(KEY_ESCAPE)
	for a in r.conversation.residents:
		p.position=r.seat_exit(a.profile.character_id)
		await hold(KEY_E)
		await hold(KEY_E)
		await hold(KEY_7)
	for pitch in ["足球场","室内排球场"]:
		for limit in [39,36,34,41,32]:
			if book.data.records.size()>0:
				p.position=r.seat_exit(p.CHARACTER_ID)
				await hold(KEY_E)
				check(p.vitals.resting,"rest before next match")
				for v in r.vitals.values():
					if v.resting:v._last_usec-=31000000
				await process_frame
				await frames(4)
				await hold(KEY_E)
				for v in r.vitals.values():check(v.full(),"dorm rest "+String(v.character_id))
			await gate("校园广场")
			if ui.page=="story":await hold(KEY_ESCAPE)
			await gate(pitch)
			await compete(limit)
			if g.left>0:break
		if g.left==0:break
	check(book.data.chapter==3,"both chapters won in live combat")
	for a in r.party:check(a.profile.character_id in book.data.active,"members retained")
	print("STORY COMBAT: ",cases," checks, ",failures," failures")
	quit(failures)
