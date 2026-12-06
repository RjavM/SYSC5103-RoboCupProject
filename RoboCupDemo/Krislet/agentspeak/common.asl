/* Shared startup */
!start.
+!start <- connect.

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

/* Shared player logs */
+teammate(N, D, A)
    <- .print("Teammate ", N, " at ", D, ", ", A).

+opponent(N, D, A)
    <- .print("Opponent ", N, " at ", D, ", ", A).

+player(D, A)
    <- .print("Unidentified player at ", D, ", ", A).
