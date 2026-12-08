{ include("common.asl") }

home(p1, -3, 3).
shoot_dist(25).

/* Start one decision loop. The first plan waits for open play. */
!play.

+!play : play_mode(kick_off_us)
    <- !roll_kickoff; !play.

+!play : not play_mode(play_on)
    <- .wait(100); !play.

+!roll_kickoff : not play_mode(kick_off_us)
    <- true.

+!roll_kickoff : kickable & goal(own, _, A)
    <- Back = A + 25;
       kick(60, Back); .wait(200); !roll_kickoff.

+!roll_kickoff : kickable
    <- turn(45); !roll_kickoff.

+!roll_kickoff : ball_off_angle(A)
    <- turn(A); !roll_kickoff.

+!roll_kickoff : ball(_, _)
    <- dash(60); !roll_kickoff.

+!roll_kickoff
    <- turn(45); !roll_kickoff.

/* Shoot when close. A softer kick advances the ball from farther away. */
+!play : kickable & goal(opp, GD, GA) & shoot_dist(S) & GD < S
    <- kick(100, GA); !play.

+!play : kickable & goal(opp, _, GA)
    <- kick(30, GA); !play.

/* Look for the goal while the ball is within reach. */
+!play : kickable
    <- turn(45); !play.

/* Let the closer teammate take the ball. */
+!play : teammate_closer
    <- .wait(100); !play.

/* Face the ball before chasing it. */
+!play : ball_off_angle(A)
    <- turn(A); !play.

+!play : ball(D, _) & D > 10
    <- dash(100); !play.

+!play : ball(_, _)
    <- dash(60); !play.

/* Scan when the ball is out of sight. */
+!play
    <- turn(45); !play.

-!play
    <- .wait(200); !play.