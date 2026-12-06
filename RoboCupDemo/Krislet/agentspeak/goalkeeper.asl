{ include("common.asl") }

+unum(N) : .my_name(p5) & side(S) & play_mode(before_kick_off)
    <- .print("Goalkeeper ", N, " connected on side ", S);
       move(-50, 0).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.
