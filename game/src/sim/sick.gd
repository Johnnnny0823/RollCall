class_name Sick
extends Body
## One infected. It only knows what it has seen or heard: goal and seen are never read
## from a target that is out of sight.

var n := 0                  ## index, staggers expensive checks
var look := 0               ## sprite variant
var role := ""              ## who it was, when that was somebody with a name
var tag := ""               ## name a scene calls it by
var via := Vector2.ZERO    ## a pack fans out over the yard on its way
var extra := false         ## came with a pack and leaves with it again
var group := ""             ## corridor, courtyard, lane, field, service, street, far (the big campus), wave (after the classroom)
var home := Vector2.ZERO    ## drifts around here when calm
var goal := Vector2.ZERO    ## last place a sound came from
var heat := 0.0             ## how loud that sound was, fades with time
var mem := 0.0              ## seconds left before the sound is forgotten
var ear := ""               ## what kind of sound it was
var tgt := ""               ## id of the person being chased
var seen := Vector2.ZERO    ## where that person was last visible
var unseen := 0.0           ## seconds since then
var notice := 0.0           ## 0..1 build-up before a chase starts
var door := ""              ## door or table being beaten
var beat := 0.0
var tough := 0              ## shoves absorbed recently, each one staggers less
var tough_t := 0.0
var calm_post := ""         ## door it idly scratches at while nothing else happens
var wait := 0.0
var delay := 0.0            ## seconds until it walks in at the siren
var spent := 0.0            ## daylight only: seconds of chasing it has had to pay for
var hp := Tune.SICK_HP
var back := Vector2(1e6, 0)     ## where it stood before the bell of the new campus called it
var den := Vector2(1e6, 0)      ## where it was meant to end up when it came through the gate
var kind := ""              ## "", runner, wailer, breaker (Kinds)
var burn := 0.0             ## seconds it is still in flames
var blind := 0.0            ## seconds of powder in the eyes
var burst := 0.0            ## runner: breath left
var cool := 0.0             ## wailer: seconds before it can call again
var follow := Vector2.ZERO  ## where the one beside it is looking
var follow_t := 0.0
var going := false          ## mode act: on the way to goal
var pace := 40.0            ## and how fast
var anim := "idle"          ## mode act: what to show while standing

var _jit := Vector2.ZERO
var _hit := false
var _sees := false
var _vis := 0.0
