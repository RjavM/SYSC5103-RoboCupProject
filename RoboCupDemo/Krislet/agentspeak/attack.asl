{ include("common.asl") }

+unum(N) : .my_name(p1) & side(S) & play_mode(before_kick_off)
    <- .print("Striker ", N, " connected on side ", S);
       move(-5, 0).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+player(T, N, D, A) <-
    .print("Player: ", T, ", ", N, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.