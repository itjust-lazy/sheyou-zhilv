extends RefCounted

const Relations := preload("res://social/relations.gd")
const C := preload("res://social/balance.gd")
var social: Relations
var sides := {}
var contacts := {}
var betrayed_allies := []
var assists := {}
var main_pair := ""
var traitor := false
var settled := false
var first: StringName
var second: StringName
const DRAW := 0
const UNDECIDED := -1
var winner := UNDECIDED
var left := []
var taunt := ""
var reply := ""

func _init(book: Relations):
	social=book

func preference(id,a,b) -> StringName:
	var diff:=social.favor(id,a)-social.favor(id,b)
	if diff==0:return &""
	return a if diff>0 else b

func open(a,b,helpers:Array,betrayal:bool):
	if social.locked or not sides.is_empty():return
	social.locked=true
	first=a
	second=b
	traitor=betrayal
	main_pair=social.key(a,b)
	# Keep the challenger's usual color where possible. Both combat sides are nonzero.
	sides[a]=2 if social.people[a].current_team==2 else 1
	sides[b]=3-sides[a]
	for helper in helpers:
		if not helper.vitals.available():continue
		var id=helper.vitals.character_id
		if id==a or id==b:continue
		var preferred:=preference(id,a,b)
		if preferred!=&"":sides[id]=sides[preferred]
	for id in social.people:
		social.people[id].spectating=not sides.has(id)
	for id in sides:
		social.people[id].battle_side=sides[id]
		social.people[id].set_combat(true)
	if betrayal:
		for id in social.people:
			if id!=a and id!=b and (social.same(id,b) or social.favor(id,b)>=C.ALLY):
				betrayed_allies.append(id)
	taunt=social.line(a,"betray" if betrayal else "taunt")
	reply=social.line(b,"betrayed" if betrayal else "reply")

func contact(a,b,blocked:bool):
	if settled or not sides.has(a) or not sides.has(b) or sides[a]==sides[b]:return
	contacts[social.key(a,b)]=[a,b]
	if blocked:return
	# An unblocked hit supports a living ally who has already engaged this opponent.
	for friend in sides:
		if friend==a or sides[friend]!=sides[a] or not social.people[friend].can_act():continue
		if not contacts.has(social.key(friend,b)):continue
		var k:=social.key(a,friend)
		if assists.has(k):continue
		assists[k]=[a,friend]

# Nothing is published until the last active fighter on a side falls.
func settle(winning_side:int):
	if settled or not sides.has(first):return
	if winning_side!=DRAW and not sides.values().has(winning_side):return
	settled=true
	winner=winning_side
	var charged:={main_pair:true}
	social.pair(first,second).conflict=true
	if traitor:
		social.add(first,second,C.BETRAY)
		social.loyal(second,C.BETRAYED)
		for id in betrayed_allies:
			social.add(first,id,C.ALLY_PENALTY)
			charged[social.key(first,id)]=true
	else:
		social.add(first,second,C.TAUNT+C.FIGHT)
		if social.same(first,second):social.loyal(second,C.TAUNTED)
	for help in assists.values():
		social.add(help[0],help[1],C.HELP)
		if social.same(help[0],help[1]):social.loyal(help[1],C.AIDED)
	for k in contacts:
		var ids=contacts[k]
		social.pair(ids[0],ids[1]).conflict=true
		if not charged.has(k):social.add(ids[0],ids[1],C.FIGHT)
		if winner==DRAW:continue
		var won=ids[0] if sides[ids[0]]==winner else ids[1]
		var lost=ids[1] if won==ids[0] else ids[0]
		social.triumph(won,lost)
		var member=social.people[won]
		if member.role=="subject" and member.recruiter==lost:
			social.loyal(won,C.BEAT_RECRUITER)
	if winner!=DRAW:reward_teammates()
	# The result is final. Clear the temporary sides before publishing team changes.
	for id in social.people:
		social.people[id].battle_side=0
		social.people[id].spectating=false
	left=social.departures()
	social.save()

func reward_teammates():
	for id in sides:
		for mate in sides:
			if mate!=id and sides[id]==sides[mate] and social.same(id,mate):
				social.loyal(id,C.CO_WIN if sides[id]==winner else C.CO_LOSS)
				break
