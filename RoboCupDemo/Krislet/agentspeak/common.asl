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

teammate_closer :-
    ball(BD, BA) & BD > 2 &
    teammate(_, TD, TA) &
    TD*TD + BD*BD - 2*TD*BD*math.cos((TA-BA)*math.pi/180)
        < (BD-1)*(BD-1).

/* Shared logs and shutdown */
+ball(D, A)
    <- .print("Jason sees ball: ", D, ", ", A).

+teammate(N, D, A)
    <- .print("Teammate ", N, " at ", D, ", ", A).

+goal(S, D, A)
    <- .print("Goal: ", S, ", ", D, ", ", A).

+opponent(N, D, A)
    <- .print("Opponent ", N, " at ", D, ", ", A).

+player(D, A)
    <- .print("Unidentified player at ", D, ", ", A).

+player_coords(X, Y)
    <- .print("Player position: ", X, ", ", Y).

+ball_coords(X, Y)
    <- .print("Ball position: ", X, ", ", Y).

+!shutdown <- .stopMAS.
