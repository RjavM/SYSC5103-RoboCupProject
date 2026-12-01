!start.

+!start <- connect.

+self(T, S, N) : .my_name(p3) <-
    .print("Connected: ", T, ", side=", S, ", number=", N);
    move(-20, -16).

+self(T, S, N) : .my_name(p4) <-
    .print("Connected: ", T, ", side=", S, ", number=", N);
    move(-20, 16).

+ball(D, A) <-
    .print("Jason sees ball: ", D, ", ", A).

+goal(S, D, A) <-
    .print("Goal: ", S, ", ", D, ", ", A).

+player(T, N, D, A) <-
    .print("Player: ", T, ", ", N, ", ", D, ", ", A).

+play_mode(M) <-
    .print("Referee: ", M).

+!shutdown <- .stopMAS.