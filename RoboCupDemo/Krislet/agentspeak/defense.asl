{ include("common.asl") }

/* Initial positioning */
home(p3, -20, -15).
home(p4, -20, 15).

defending_distance(20).

/* Wait until the game starts */
!play.

+!play : not play_mode(play_on)
    <- .wait(100); !play.


/* Clear the ball towards opponent goal with maximum power. */
+!play : kickable & goal(opp, _, GA)
    <- kick(100, GA); !play.

/* Turn if you dont see opponent's goal, when the ball is kickable */
+!play : kickable
    <- turn(45); !play.

/* Turn towards the ball if you are not aligned with it */
+!play : ball_off_angle(A)
    <- turn(A); !play.

/* Sprint towards the ball if it is within the defending distance */
+!play : ball(D, _) & defending_distance(F) & D <= F
    <- dash(100); !play.

/* Wait if the ball is outside your defending distance */
+!play : ball(_, _)
    <- .wait(100); !play.

/* Look for the ball if it is not visible */
+!play
    <- turn(45); !play.

-!play
    <- .wait(200); !play.