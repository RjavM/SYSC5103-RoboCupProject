{ include("common.asl") }

/* Initial beliefs */

/* Starting positions of each defender */
home(p3, -20, -15).
home(p4, -20, 15).
defender.

aggression_limit(4).
clear_limit(-36).
move_slack(5).

/* Rules */

/* Positive X is upfield. Negative Y is our left. */
team_ball(X, Y) :-
    ball_coords(BX, BY) & upfield_sign(Sign) &
    X = Sign * BX & Y = Sign * BY.

team_player(X, Y, H) :-
    player_coords(PX, PY) & player_heading(Head) & upfield_sign(Sign) &
    X = Sign * PX & Y = Sign * PY & H = Head + (1 - Sign) * 90.


/* p3 covers the upper half while p4 covers the lower have. There are 5 units of overlap */
ball_in_zone :-
    .my_name(p3) & team_ball(X, Y) & X < 0 & Y <= 5.

ball_in_zone :-
    .my_name(p4) & team_ball(X, Y) & X < 0 & Y >= -5.

/* Chase the ball if it is within the assigned zone, and behind the aggression limit which is approximately centerfield */
can_defend :-
    ball_in_zone & team_ball(X, _) & aggression_limit(L) & X < L & ball(_, _).





/* Follow the ball sideways while staying in their zone */
support_y(HY, BY, Y) :-
    HY < 0 & Y = math.max(-26, math.min(-4, BY)).

support_y(HY, BY, Y) :-
    HY > 0 & Y = math.min(26, math.max(4, BY)).

/* Find the angle towards some target coord */
move_angle(DX, DY, Head, Turn) :-
    move_slack(S) & math.sqrt(DX * DX + DY * DY) > S & turn_angle(DX, DY, Head, Turn).

/* Calculate the turn needed to return to the home position */
home_turn(Turn) :-
    .my_name(Name) & home(Name, HX, HY) &
    team_player(X, Y, Head) &
    DX = HX - X & DY = HY - Y &
    move_angle(DX, DY, Head, Turn).

/* Support teammate, and follow the ball */
support_turn(Turn) :-
    .my_name(Name) & home(Name, HX, HY) &
    team_player(X, Y, Head) & team_ball(_, BY) &
    support_y(HY, BY, TY) &
    DX = HX - X &DY = TY - Y &
    move_angle(DX, DY, Head, Turn).

/* Calculates the angle needed to clear the ball. This does not need to find the opponent goal */
clear_angle(A) :-
    team_player(_, _, Head) &
    turn_angle(1, 0, Head, A).


/* Wait until the game starts */
!play.

+!play : not play_mode(play_on)
    <- .wait(100); !play.


/* Clears the ball if its too far in the teams half */
+!play : kickable & team_ball(X, _) & clear_limit(L) & X <= L & clear_angle(A)
    <- kick(100, A); !play.

/* Pass towards a teammate */
+!play : kickable & pass_target(D, A)
    <- P = math.min(100, 30 + 2.5 * D);
    kick(P, A); !play.

/* Clear the ball towards opponent goal with maximum power. (It only gets here if it hasn't found a pass to a teammate */
+!play : kickable & goal(opp, _, GA)
    <- kick(100, GA); !play.

+!play : kickable & clear_angle(A)
    <- kick(80, A); !play.

/* Turn if you dont see opponent's goal, when the ball is kickable */
+!play : kickable
    <- turn(45); !play.



/* Go back to home position if the defender is too high up */
+!play : team_player(X, _, _) & aggression_limit(L) & X >= L
    <- !return_home; !play.

/* Go back to home position if the ball is outside the defender's zone */
+!play : team_ball(_, _) & not ball_in_zone
    <- !return_home; !play.

/* Turn towards the ball if you are not aligned with it */
+!play : can_defend & ball_off_angle(A)
    <- turn(A); !play.

/* Sprint towards the ball if it is within the defending distance */
+!play : can_defend & ball(_, _)
    <- dash(100); !play.

/* Turn to the supporting position when the defender is not chasing the ball */
+!play : ball_in_zone & support_turn(Turn) & turn_tolerance(T) & math.abs(Turn) > T
    <- turn(Turn); .wait(150);
    if (play_mode(play_on) & not kickable & ball_in_zone & not can_defend) {
        dash(40)
    }; !play.

/* Move to the supporting position when the defender is not chasing the ball */
+!play : ball_in_zone & support_turn(_)
    <- dash(40); !play.

/* Return to zone if the ball is not seen */
+!play : not ball(_, _) & home_turn(_)
    <- !return_home; !play.

/* Keep tracking the ball if it is seen */
+!play :ball_off_angle(A)
    <- turn(A); !play.

/* Wait if the ball is outside your defending distance */
+!play :team_ball(_, _)
    <- .wait(100); !play.


/* Look for the ball if it is not visible */
+!play
    <- turn(45); !play.

-!play
    <- .wait(200); !play.

/* Turn towards home position */
+!return_home : home_turn(Turn) & turn_tolerance(T) & math.abs(Turn) > T
    <- turn(Turn); .wait(150);
    if (play_mode(play_on) & not kickable & home_turn(_)) {
        dash(40)
    }.

/* Dash to home position */
+!return_home : home_turn(_)
    <- dash(40).

/* Look around for flags, if the defender doesn't know their position */
+!return_home : not team_player(_, _, _)
    <- turn(30).

+!return_home : ball_off_angle(A)
    <- turn(A).

+!return_home
    <- .wait(100).