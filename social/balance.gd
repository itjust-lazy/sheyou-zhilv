extends RefCounted
# All social thresholds, probabilities, deltas and seconds.
const FAVOR_MAX := 100
const SAME_TEAM := 40
const OTHER_TEAM := 0
const WARY := -59
const NEUTRAL := -19
const FRIENDLY := 20
const ALLY := 60
const ADV_MAX := 50
const VICTORY := 10
const SUBMIT := 25
const RELEASE := 10
const CHANGE := {"chat":2, "special":5, "apology":10}
const COOLDOWN := {"chat":30, "special":30, "apology":60}
const ACCEPT := [0.35,0.75,1.0,1.0,1.0]
const GUARANTEE_AFTER := 2
const HELP := 10
const TAUNT := -10
const FIGHT := -10
const BETRAY := -35
const ALLY_PENALTY := -10

const LOYALTY_MAX := 100
const START := {"original":60,"ally":80,"subject":40,"free":0}
const AIDED := 5
const CO_WIN := 5
const CO_LOSS := -5
const TAUNTED := -10
const BETRAYED := -35
const BEAT_RECRUITER := -15
const STABLE := 60
const LEAVE := 20
const SUBJECT_LEAVE := 35
