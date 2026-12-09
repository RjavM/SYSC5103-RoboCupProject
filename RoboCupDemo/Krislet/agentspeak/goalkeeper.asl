{ include("common.asl") }

/* Initial beliefs */

goalkeeper.

home(p5, -50.5, 0).

watch_dist(35).
press_dist(25).
home_out(2).
base_out(8).
press_out(16).
goal_line_limit(-51.5).
box_front(-36).
box_half_width(20.16).
box_inset(1).
contest_dist(5).
blind_rush_dist(10).
close_in_dist(3).
goal_side_gap(1).
catch_dist(1.2).
guard_slack(1.5).
path_slack(0.5).
moving_speed(0.3).
path_width(10).
lost_near_dist(5).
move_tolerance(25).

/* Rules */

side_sign(1)  :- side(l).
side_sign(-1) :- side(r).

team_ball(X,Y) :- ball_coords(BX,BY) & side_sign(S) & X = S*BX & Y = S*BY.
team_ball(X,Y) :- not ball_coords(_,_) & last_ball(BX,BY) & side_sign(S) & X = S*BX & Y = S*BY.

team_ball_vel(VX,VY) :- ball_vel(BVX,BVY) & side_sign(S) & VX = S*BVX & VY = S*BVY.

team_player(X,Y,H) :-
    player_coords(PX,PY) & player_heading(PH) & side_sign(S) &
    X = S*PX & Y = S*PY & H = PH + (1-S)*90.

route_to(TX,TY,T,D) :-
    team_player(X,Y,H) & DX = TX - X & DY = TY - Y &
    D = math.sqrt(DX*DX + DY*DY) & turn_angle(DX,DY,H,T).

face_ball(T) :-
    team_ball(BX,BY) & team_player(X,Y,H) & DX = BX - X & DY = BY - Y &
    turn_angle(DX,DY,H,T).

opposite(A, B) :- A > 0 & B = A - 180.
opposite(A, B) :- A <= 0 & B = A + 180.

near_ball(D,A,R) :-
    ball(BD,BA) & D*D + BD*BD - 2*D*BD*math.cos((A-BA)*math.pi/180) < R*R.

opponent_on_ball :- opponent(_,D,A) & near_ball(D,A,2).
opponent_near_ball :- contest_dist(R) & opponent(_,D,A) & near_ball(D,A,R).
teammate_on_ball :- teammate(_,D,A) & near_ball(D,A,2).

loose_ball :- not opponent_near_ball & not teammate_on_ball.

ball_goal_dist(L) :- team_ball(BX,BY) & DX = BX + 52.5 & L = math.sqrt(DX*DX + BY*BY).

attacker_within(D) :- ball_coords(_,_) & opponent_near_ball & ball_goal_dist(L) & L <= D.

in_box(X,Y,I) :- box_front(F) & box_half_width(W) & X <= F - I & math.abs(Y) <= W - I.

ball_in_box(I) :- ball_coords(_,_) & team_ball(X,Y) & in_box(X,Y,I).

line_point(R,X,Y) :-
    team_ball(BX,BY) & DX = BX + 52.5 & L = math.sqrt(DX*DX + BY*BY) & L > 0.5 &
    D = math.min(R, L) & goal_line_limit(Lim) &
    X = math.max(Lim, -52.5 + D*DX/L) & Y = D*BY/L.

goal_side(X,Y) :- ball_goal_dist(L) & goal_side_gap(G) & R = L - G & line_point(R,X,Y).

path_point(X,Y) :-
    ball_coords(_,_) & team_ball(BX,BY) & team_ball_vel(VX,VY) & team_player(KX,KY,_) &
    moving_speed(M) & V = math.sqrt(VX*VX + VY*VY) & V > M & VX < 0 &
    path_width(W) & math.abs(BY + VY*(-52.5 - BX)/VX) <= W &
    UX = VX/V & UY = VY/V & T = (KX - BX)*UX + (KY - BY)*UY & T > 0 &
    goal_line_limit(Lim) & X = math.max(Lim, BX + T*UX) & Y = BY + T*UY.

closing(V) :-
    ball_coords(_,_) & team_ball(BX,BY) & team_ball_vel(VX,VY) & team_player(X,Y,_) &
    D = math.sqrt((BX-X)*(BX-X) + (BY-Y)*(BY-Y)) & D > 0 &
    V = 0 - (VX*(BX-X) + VY*(BY-Y))/D.

last_ball_near :-
    not ball_coords(_,_) & team_ball(BX,BY) & team_player(X,Y,_) & lost_near_dist(N) &
    (BX-X)*(BX-X) + (BY-Y)*(BY-Y) < N*N.

catchable :- ball(D,_) & catch_dist(C) & D <= C.
catchable :- ball(D,_) & catch_dist(C) & closing(V) & V > 0 & D <= C + V.

our_restart :- play_mode(M) &
               (M == goalie_catch_ball_us | M == free_kick_us | M == goal_kick_us).

dead_ball :- play_mode(M) &
             (M == before_kick_off | M == kick_off_us | M == kick_off_them |
              scored_goal(M)).

far_dir(D) :-
    team_player(X,Y,H) & DX = 52.5 - X & DY = 0 - Y & turn_angle(DX,DY,H,D).
far_dir(D) :- not team_player(_,_,_) & goal(opp,_,D).
far_dir(D) :- not team_player(_,_,_) & not goal(opp,_,_) & goal(own,_,OA) & opposite(OA, D).

/* Reactive loop */

!play.

+!play : our_restart & kickable
   <- -tried_catch; !clear; .wait(200); !play.

+!play : play_mode(goal_kick_us) & ball(_,_)
   <- !follow_ball(60); !play.

+!play : dead_ball
   <- -tried_catch; -moving_to(_,_,_); .wait(100); !play.

+!play : play_mode(play_on) & catchable & not tried_catch & ball(_,A)
   <- catch_ball(A); +tried_catch; !play.

+!play : play_mode(play_on) & kickable
   <- -tried_catch; !clear; !play.

+!play : tried_catch & not catchable
   <- -tried_catch; !play.

+!play : play_mode(play_on) & tried_catch & catchable
   <- -tried_catch; !follow_ball(40); !play.

+!play : play_mode(play_on) & not opponent_on_ball & not teammate_on_ball & path_point(X,Y) & path_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

+!play : play_mode(play_on) & loose_ball & ball_in_box(0) & ball(D,_) & close_in_dist(C) & D <= C
   <- !follow_ball(100); !play.

+!play : play_mode(play_on) & loose_ball & ball_in_box(0) & goal_side(X,Y) & guard_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

+!play : play_mode(play_on) & opponent_on_ball & box_inset(I) & ball_in_box(I)
   <- !follow_ball(100); !play.

+!play : play_mode(play_on) & not ball_coords(_,_) & loose_ball & ball(D,_) & blind_rush_dist(R) & D <= R
   <- !follow_ball(100); !play.

+!play : play_mode(play_on) & press_dist(D) & attacker_within(D) & press_out(R) & line_point(R,X,Y) & guard_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

+!play : play_mode(play_on) & watch_dist(D) & attacker_within(D) & base_out(R) & line_point(R,X,Y) & guard_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

+!play : play_mode(play_on) & ball_coords(_,_) & home_out(R) & line_point(R,X,Y) & guard_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

+!play : not ball(_,_) & last_ball_near & face_ball(T) & turn_tolerance(TT) & math.abs(T) > TT
   <- turn(T); !play.

+!play : not ball(_,_) & moving_to(X,Y,S) & route_to(X,Y,_,D) & D > S
   <- !guard(X,Y,S); !play.

+!play : not ball(_,_) & moving_to(_,_,_)
   <- -moving_to(_,_,_); !play.

+!play : not ball(_,_) & face_ball(T) & turn_tolerance(TT) & math.abs(T) > TT
   <- turn(T); !play.

+!play : not ball(_,_) & last_ball(_,_)
   <- -last_ball(_,_); !play.

+!play : home(_,X,Y) & guard_slack(S)
   <- -+moving_to(X,Y,S); !guard(X,Y,S); !play.

-!play
   <- .wait(200); !play.

/* Guarding */

+!guard(X,Y,S) : route_to(X,Y,T,D) & D > S & math.abs(T) > 135
   <- dash(-100).
+!guard(X,Y,S) : route_to(X,Y,T,D) & D > S & move_tolerance(M) & math.abs(T) > M
   <- turn(T).
+!guard(X,Y,S) : route_to(X,Y,_,D) & D > S
   <- P = math.min(100, 50 + 20*D); dash(P).
+!guard(_,_,_) : ball_off_angle(A)
   <- turn(A).
+!guard(_,_,_) : ball(_,_)
   <- .wait(100).
+!guard(_,_,_)
   <- turn(40).

+!follow_ball(_) : ball_off_angle(A)
   <- turn(A).
+!follow_ball(_) : ball(D,_) & D < 3
   <- dash(30).
+!follow_ball(P) : ball(_,_)
   <- dash(P).
+!follow_ball(_)
   <- turn(40).

/* Clearing */

+!clear : far_dir(D)
   <- kick(100, D).
+!clear
   <- turn(45).
