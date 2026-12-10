{ include("common.asl") }

home(p2, -12, 0).
shoot_dist(25).

!play.

+!play : not play_mode(play_on)
    <- .wait(100); !play.

+!play : kickable & goal(opp, GD, GA) & shoot_dist(S) & GD < S
    <- kick(100, GA); !play.

+!play : kickable & goal(opp, _, GA)
    <- kick(30, GA); !play.

+!play : kickable
    <- turn(45); !play.

+!play : teammate_closer
    <- .wait(100); !play.

+!play : ball_off_angle(A)
    <- turn(A); !play.

+!play : ball(D, _) & D > 10
    <- dash(100); !play.

+!play : ball(_, _)
    <- dash(60); !play.

+!play
    <- turn(45); !play.

-!play
    <- .wait(200); !play.
