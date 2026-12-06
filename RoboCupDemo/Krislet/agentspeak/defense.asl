{ include("common.asl") }

+unum(N) : .my_name(p3) & side(S) & play_mode(before_kick_off)
    <- .print("Defender ", N, " connected on side ", S);
       move(-20, -16).

+unum(N) : .my_name(p4) & side(S) & play_mode(before_kick_off)
    <- .print("Defender ", N, " connected on side ", S);
       move(-20, 16).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.
