{ include("common.asl") }

/* Initial beliefs */

home(p2, -12, 0).
shoot_dist(25).

zone_start(-20).
zone_top(0).
press_dist(10).
press_margin(4).
support_gap(8).
support_limit(45).
move_slack(3).

/* Rules */

/* Positive X is upfield. Positive Y is our right. */
team_ball(X, Y) :-
    ball_coords(BX, BY) & upfield_sign(Sign) &
    X = Sign * BX & Y = Sign * BY.

team_player(X, Y, H) :-
    player_coords(PX, PY) & player_heading(Head) & upfield_sign(Sign) &
    X = Sign * PX & Y = Sign * PY & H = Head + (1 - Sign) * 90.

in_zone(X, Y) :- zone_start(S) & zone_top(T) & X >= S & Y >= T.

/* Chase inside the zone, or press a nearby ball just outside its top edge. */
can_chase :-
    team_ball(BX, BY) & zone_start(S) & zone_top(T) & BX >= S &
    (BY >= T |
     (press_margin(M) & BY >= T - M & ball(D, _) & press_dist(R) &
      D <= R & not teammate_closer)).

/* A teammate is within reach of the ball and closer than we are. */
teammate_on_ball :-
    ball(BD, BA) & teammate(_, TD, TA) &
    GapSq = TD * TD + BD * BD - 2 * TD * BD * math.cos((TA - BA) * math.pi / 180) &
    GapSq <= 1.2 * 1.2 & GapSq < BD * BD.

/* Step back inside our lane, then run ahead of the ball. */
support_x(X, Y, _, TX) :-
    not in_zone(X, Y) & zone_start(S) & TX = math.max(X, S + 4).

support_x(X, Y, RunX, TX) :-
    in_zone(X, Y) & TX = math.max(X, RunX).

support_turn(RunX, Turn) :-
    team_player(X, Y, Head) & zone_top(T) & support_x(X, Y, RunX, TX) &
    DX = TX - X & DY = math.max(Y, T + 4) - Y &
    move_angle(DX, DY, Head, Turn).

/* Follow an out-of-zone ball from inside the boundary. */
shadow_turn(Turn) :-
    team_player(X, Y, Head) & team_ball(BX, BY) & zone_start(S) & zone_top(T) &
    DX = math.max(BX, S + 3) - X &
    DY = math.max(BY, T + 3) - Y &
    move_angle(DX, DY, Head, Turn).

shadow_turn(Turn) :-
    not ball(_, _) & team_player(X, Y, _) & not in_zone(X, Y) &
    support_turn(X, Turn).

/* Hold position within 3 m of the destination. */
move_angle(DX, DY, Head, Turn) :-
    move_slack(S) & math.sqrt(DX * DX + DY * DY) > S & turn_angle(DX, DY, Head, Turn).

/* Aim inside the far post when close to goal. */
far_post(BY, 5) :- BY < 0.
far_post(BY, -5) :- BY >= 0.

corner_aim(Aim) :-
    team_ball(BX, BY) & team_player(_, _, Head) & far_post(BY, PostY) &
    DX = 52.5 - BX & DY = PostY - BY & DX > 0 &
    turn_angle(DX, DY, Head, Aim).

/* Start-up */

!play.

/* The attacker takes the kickoff; wait for open play. */
+!play : not play_mode(play_on)
    <- .wait(100); !play.

/* Give the ball to the teammate and make a short run inside our lane. */

+!play : teammate_on_ball & team_ball(BX, _) & support_gap(G) & support_limit(L)
    <- RunX = math.min(BX + G, L); !support(RunX, 5); !play.

+!play : teammate_on_ball
    <- .wait(100); !play.

/* Reactive loop */

+!play : kickable & goal(opp, GD, _) & shoot_dist(S) & GD < S &
         corner_aim(Aim)
    <- kick(100, Aim); !play.

+!play : kickable & goal(opp, GD, GA) & shoot_dist(S) & GD < S
    <- kick(100, GA); !play.

+!play : kickable & goal(opp, _, GA)
    <- kick(20, GA); !play.

+!play : kickable
    <- turn(30); !play.

/* Chase when eligible, then try shadowing or hold the lane. */

+!play : can_chase
    <- !follow_ball(100); !play.

+!play : shadow_turn(Turn) & turn_tolerance(Tol) & math.abs(Turn) > Tol
    <- turn(Turn); .wait(150); if (play_mode(play_on) & not kickable) { dash(80) }; !play.

+!play : shadow_turn(_)
    <- dash(80); !play.

+!play : team_ball(_, _)
    <- .wait(100); !play.

+!play
    <- !follow_ball(100); !play.

-!play
    <- .wait(200); !play.

/* Turn towards a visible ball before dashing. */

+!follow_ball(_) : ball_off_angle(A) <- turn(A).
+!follow_ball(Power) : ball(_, _) <- dash(Power).
+!follow_ball(_) <- turn(30).

/* Support run after a handoff. */

+!support(_, _) : ball(D, _) & D <= 3 & not teammate_on_ball
    <- true.

+!support(RunX, Steps) : Steps > 0 & play_mode(play_on) &
                         support_turn(RunX, Turn) & turn_tolerance(Tol) &
                         math.abs(Turn) > Tol
    <- turn(Turn); .wait(150); !support(RunX, Steps - 1).

+!support(RunX, Steps) : Steps > 0 & play_mode(play_on) & support_turn(RunX, _)
    <- dash(100); !support(RunX, Steps - 1).

+!support(_, _)
    <- .wait(100).
