{ include("common.asl") }

/* Initial beliefs */

home(p1, -6, 3).
shoot_dist(25).
defense_cutoff(-20).
wide_zone(32, 22).

/* Rules */

/* Positive X is upfield. Negative Y is our left. */
side_sign(1) :- side(l).
side_sign(-1) :- side(r).

team_ball(X, Y) :-
    ball_coords(BX, BY) & side_sign(Sign) &
    X = Sign * BX & Y = Sign * BY.

team_player(X, Y, H) :-
    player_coords(PX, PY) & player_heading(Head) & side_sign(Sign) &
    X = Sign * PX & Y = Sign * PY & H = Head + (1 - Sign) * 90.

zone_band(X, Start, Bottom) :- wide_zone(Start, Bottom) & X >= Start.
zone_band(X, Start, 0) :- wide_zone(WideX, _) & X < WideX & defense_cutoff(Start).

/* Chase inside the zone, or press a nearby ball just outside its side. */
can_chase :-
    team_ball(BX, BY) & zone_band(BX, Start, Bottom) & BX >= Start &
    (BY < Bottom | (BY <= Bottom + 4 & ball(Dist, _) & Dist <= 10 & not teammate_closer)).

/* A teammate is within reach of the ball and closer than we are. */
teammate_on_ball :-
    ball(BD, BA) & teammate(_, TD, TA) &
    GapSq = TD * TD + BD * BD - 2 * TD * BD * math.cos((TA - BA) * math.pi / 180) &
    GapSq <= 1.2 * 1.2 & GapSq < BD * BD.

/* Step back inside our lane, then run ahead of the ball. */
support_x(X, Y, _, TX) :-
    zone_band(X, Start, Bottom) & (X < Start | Y >= Bottom) &
    TX = math.max(X, Start + 4).

support_x(X, Y, RunX, TX) :-
    zone_band(X, Start, Bottom) & X >= Start & Y < Bottom &
    TX = math.max(X, RunX).

support_turn(RunX, Turn) :-
    team_player(X, Y, Head) & zone_band(X, _, Bottom) & support_x(X, Y, RunX, TX) &
    DX = TX - X & DY = math.min(Y, Bottom - 4) - Y &
    move_angle(DX, DY, Head, Turn).

/* Follow an out-of-zone ball from inside the boundary. */
shadow_turn(Turn) :-
    team_player(X, Y, Head) & team_ball(BX, BY) & zone_band(BX, Start, Bottom) &
    DX = math.max(BX, Start + 3) - X &
    DY = math.min(BY, Bottom - 3) - Y &
    move_angle(DX, DY, Head, Turn).

shadow_turn(Turn) :-
    not ball(_, _) & team_player(X, Y, _) & zone_band(X, Start, Bottom) &
    (X < Start | Y >= Bottom) & support_turn(X, Turn).

/* Hold position within 3 m of the destination. */
move_angle(DX, DY, Head, Turn) :-
    math.sqrt(DX * DX + DY * DY) > 3 & turn_angle(DX, DY, Head, Turn).

turn_angle(DX, DY, Head, Turn) :-
    angle_to(DX, DY, Bearing) & Diff = Bearing - Head &
    Turn = Diff - 360 * math.floor((Diff + 180) / 360).

angle_to(DX, DY, Aim) :- DX > 0 & Aim = math.atan(DY / DX) * 180 / math.pi.
angle_to(DX, DY, Aim) :- DX < 0 & Aim = math.atan(DY / DX) * 180 / math.pi + 180.
angle_to(DX, DY, 90) :- DX == 0 & DY > 0.
angle_to(DX, DY, -90) :- DX == 0 & DY < 0.

/* Aim diagonally into our own half so the ball clears the kicker. */
back_pass(Back) :-
    (goal(opp, _, A) & Head = 0 - A |
     goal(own, _, A) & Head = 180 - A |
     team_player(_, _, Head)) &
    turn_angle(-1, -1, Head, Back).

/* Aim inside the far post when close to goal. */
far_post(BY, 5) :- BY < 0.
far_post(BY, -5) :- BY >= 0.

corner_aim(Aim) :-
    team_ball(BX, BY) & team_player(_, _, Head) & far_post(BY, PostY) &
    DX = 52.5 - BX & DY = PostY - BY & DX > 0 &
    turn_angle(DX, DY, Head, Aim).

/* Start-up */

!play.

/* Set pieces */

+!play : play_mode(kick_off_us)
    <- !roll_kickoff; !play.

+!play : not play_mode(play_on)
    <- .wait(100); !play.

/* Run upfield once the kickoff pass is out of reach. */
+!roll_kickoff : play_mode(play_on) & not kickable
    <- !support(12, 10, kickoff).

+!roll_kickoff : not play_mode(kick_off_us) & not play_mode(play_on)
    <- true.

+!roll_kickoff : kickable & back_pass(Back)
    <- kick(40, Back); .wait(200); !roll_kickoff.

+!roll_kickoff : not kickable
    <- !follow_ball(80); !roll_kickoff.

+!roll_kickoff
    <- turn(-30); !roll_kickoff.

/* Give the ball to the teammate and make a short run inside our lane. */

+!play : teammate_on_ball & team_ball(BX, _)
    <- RunX = math.min(BX + 8, 45); !support(RunX, 5, handoff); !play.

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
    <- turn(-30); !play.

/* Chase when eligible, then try shadowing or hold the lane. */

+!play : can_chase
    <- !follow_ball(100); !play.

+!play : shadow_turn(Turn) &
         turn_tolerance(Tol) & math.abs(Turn) > Tol
    <- turn(Turn); !play.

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
+!follow_ball(_) <- turn(-30).

/* Support runs after a handoff or kickoff. */

+!support(_, _, handoff) : ball(D, _) & D <= 3 & not teammate_on_ball
    <- true.

+!support(RunX, Steps, Mode) : Steps > 0 & play_mode(play_on) &
                             support_turn(RunX, Turn) & turn_tolerance(Tol) &
                             math.abs(Turn) > Tol
    <- turn(Turn); .wait(150); !support(RunX, Steps - 1, Mode).

+!support(RunX, Steps, Mode) : Steps > 0 & play_mode(play_on) & support_turn(RunX, _)
    <- dash(100); !support(RunX, Steps - 1, Mode).

+!support(RunX, Steps, kickoff) : Steps > 0 & play_mode(play_on) & not team_player(_, _, _)
    <- .wait(150); !support(RunX, Steps - 1, kickoff).

+!support(_, _, _)
    <- .wait(100).
