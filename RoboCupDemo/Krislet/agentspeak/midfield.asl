!start.

+!start <- connect.

+self(T, S, N) : .my_name(p2) <-
    .print("Connected: ", T, ", side=", S, ", number=", N);
    move(-12, 0).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+player(T, N, D, A) <-
    .print("Player: ", T, ", ", N, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.