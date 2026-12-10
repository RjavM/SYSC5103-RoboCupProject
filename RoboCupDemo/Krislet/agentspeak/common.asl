/* Shared startup */
!start.
+!start : goalkeeper <- connect(goalie).
+!start <- connect.

+unum(N) : side(S)
    <- .print("Connected as number ", N, " on side ", S).

/* Initial placement and later formation resets share this path. */
scored_goal(M) :-
    M == goal_us | M == goal_them |
    .substring("goal_us_", M, 0) | .substring("goal_them_", M, 0).

+play_mode(M)
    <- .print("Referee: ", M);
       !set_piece(M).

+!set_piece(before_kick_off)
    <- !go_home.

+!set_piece(M) : scored_goal(M)
    <- !go_home.

+!set_piece(_)
    <- true.

/* Role files own the coordinates; agent names distinguish the defenders. */
+!go_home : .my_name(Name) & home(Name, X, Y)
    <- move(X, Y).

/* Shared thresholds */
kickable_dist(1.0).
turn_tolerance(10).

/* Shared rules */
kickable :-
    ball(D, _) & kickable_dist(K) & D <= K.

ball_off_angle(A) :-
    ball(_, A) & turn_tolerance(T) & math.abs(A) > T.

angle_to(DX, DY, Aim) :- DX > 0 & Aim = math.atan(DY / DX) * 180 / math.pi.
angle_to(DX, DY, Aim) :- DX < 0 & Aim = math.atan(DY / DX) * 180 / math.pi + 180.
angle_to(DX, DY, 90) :- DX == 0 & DY > 0.
angle_to(DX, DY, -90) :- DX == 0 & DY < 0.

turn_angle(DX, DY, Head, Turn) :-
    angle_to(DX, DY, Bearing) & Diff = Bearing - Head &
    Turn = Diff - 360 * math.floor((Diff + 180) / 360).

/* Field coordinates are used as-is, so no side flip is needed. */
last_ball_turn(T) :-
    last_ball(BX, BY) & player_coords(X, Y) & player_heading(H) &
    DX = BX - X & DY = BY - Y & turn_angle(DX, DY, H, T).

teammate_closer :-
    ball(BD, BA) & BD > 2 &
    teammate(_, TD, TA) &
    TD*TD + BD*BD - 2*TD*BD*math.cos((TA-BA)*math.pi/180)
        < (BD-1)*(BD-1).

/* Restarts */
team_restart :-
    play_mode(M) &
    (M == free_kick_us | M == indirect_free_kick_us | M == kick_in_us |
     M == corner_kick_us | M == free_kick_fault_them | M == back_pass_them |
     M == offside_them | M == foul_charge_them | M == catch_fault_them).

restart_taker :- team_restart & not goalkeeper & ball(_, _) & not teammate_closer.

upfield_sign(1) :- side(l).
upfield_sign(-1) :- side(r).

pass_ok(_, A) :-
    player_heading(H) & upfield_sign(S) & S * math.cos((H + A) * math.pi / 180) > 0.
pass_ok(D, A) :-
    player_coords(X, _) & player_heading(H) & upfield_sign(S) &
    S * (X + D * math.cos((H + A) * math.pi / 180)) > 0.

pass_target(D, A) :-
    .findall(t(TD, TA), teammate(_, TD, TA) & TD >= 5 & TD <= 30 & pass_ok(TD, TA), L) &
    L \== [] & .min(L, t(D, A)).

+!play : restart_taker & kickable & pass_target(D, A)
    <- P = math.min(100, 30 + 2.5 * D);
       kick(P, A); .wait(1000); !play.

+!play : restart_taker & kickable & goal(opp, _, GA)
    <- kick(100, GA); .wait(1000); !play.

+!play : restart_taker & kickable
    <- turn(45); !play.

+!play : restart_taker & ball_off_angle(A)
    <- turn(A); !play.

+!play : restart_taker
    <- dash(80); !play.

+!play : team_restart & not goalkeeper & not ball(_, _)
    <- turn(45); !play.

/* Lost the ball: look where it was last seen before the role's own search. */
+!play : play_mode(play_on) & not goalkeeper & not ball(_, _) &
         last_ball_turn(T) & turn_tolerance(Tol) & math.abs(T) > Tol
    <- turn(T); .wait(150); !play.

+!play : play_mode(play_on) & not goalkeeper & not ball(_, _) & last_ball(_, _)
    <- -last_ball(_, _); !play.

/* Shared logs and shutdown. Add the belief debug_log to an agent to print every percept. */
+ball(D, A) : debug_log
    <- .print("Jason sees ball: ", D, ", ", A).

+teammate(N, D, A) : debug_log
    <- .print("Teammate ", N, " at ", D, ", ", A).

+goal(S, D, A) : debug_log
    <- .print("Goal: ", S, ", ", D, ", ", A).

+opponent(N, D, A) : debug_log
    <- .print("Opponent ", N, " at ", D, ", ", A).

+player(D, A) : debug_log
    <- .print("Unidentified player at ", D, ", ", A).

+player_coords(X, Y) : debug_log
    <- .print("Player position: ", X, ", ", Y).

+timed_coords(X, Y, T)
    <- .print("Timed Player position: ", X, ", ", Y, ", ", T).

+ball_coords(X, Y) : debug_log
    <- .print("Ball position: ", X, ", ", Y);
       -+last_ball(X, Y).

+ball_coords(X, Y)
    <- -+last_ball(X, Y).

+!shutdown <- .stopMAS.