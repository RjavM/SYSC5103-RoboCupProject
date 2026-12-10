/* Initial beliefs */

home(1, -40,   0).
home(2, -25, -15).
home(3, -25,  15).
home(4, -12, -20).
home(5, -11,   0).

kickable_dist(1.0).
shoot_dist(25).
turn_tolerance(10).
support_dist(15).

/* Rules */

kickable :- ball(D,_) & kickable_dist(K) & D <= K.

dead_ball :- play_mode(M) &
             (M == before_kick_off | M == half_time | M == time_over |
              .substring("goal_", M)).

ball_off_angle(A) :- ball(_,A) & turn_tolerance(T) & math.abs(A) > T.

teammate_closer :-
    ball(BD,BA) & BD > 2 &
    teammate(_,TD,TA) &
    TD*TD + BD*BD - 2*TD*BD*math.cos((TA-BA)*math.pi/180) < (BD-1)*(BD-1).

opposite(A, B) :- A > 0 & B = A - 180.
opposite(A, B) :- A <= 0 & B = A + 180.

/* Start-up */

!start.

+!start <- connect.

+unum(N) : side(S)
   <- .print("Connected as number ", N, " on side ", S);
      !play.

/* Set pieces */

+play_mode(before_kick_off) <- !go_home.
+play_mode(M) : .substring("goal_", M) <- !go_home.

+!go_home : unum(N) & home(N,X,Y) <- move(X,Y).
+!go_home <- true.

/* Reactive loop */

+!play : dead_ball
   <- .wait(100); !play.

+!play : kickable & goal(opp,GD,GA) & shoot_dist(S) & GD < S
   <- kick(100, GA); !play.

+!play : kickable & goal(opp,_,GA)
   <- kick(30, GA); !play.

+!play : kickable & goal(own,_,OA) & opposite(OA, Away)
   <- kick(80, Away); !play.

+!play : kickable
   <- turn(45); !play.

+!play : ball_off_angle(A)
   <- turn(A); !play.

+!play : teammate_closer & ball(D,_) & support_dist(SD) & D > SD
   <- dash(50); !play.
+!play : teammate_closer
   <- .wait(100); !play.

+!play : ball(D,_) & D > 10
   <- dash(100); !play.
+!play : ball(_,_)
   <- dash(60); !play.

+!play
   <- turn(45); !play.

-!play
   <- .wait(200); !play.

+player_coords(X, Y, T)
    <- .print("Player position: ", X, ", ", Y, ", ", T).

+timed_coords(X, Y, T)
    <- .print("Timed Player position: ", X, ", ", Y, ", ", T).

+ball(D, A)
    <- .print("Jason sees ball: ", D, ", ", A).