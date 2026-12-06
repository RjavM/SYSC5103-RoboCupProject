{ include("common.asl") }

+unum(N) : .my_name(p2) & side(S) & play_mode(before_kick_off)
    <- .print("Midfielder ", N, " connected on side ", S);
       move(-12, 0).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.
