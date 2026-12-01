# Winning strategies for 5v5 RoboCup 2D

## Summary

This report recommends a zonal 1-2-1-1 formation with a single ball chaser for the 5-versus-5 Jason team: only the player nearest the ball acts on it, while the remaining players occupy positions derived from the ball's location. This principle underlies the leading 2D simulation teams since 2000 \[1\]–\[3\] and can be expressed directly as AgentSpeak rules and plans.

- **Positioning outweighs individual ball skill.** Situation Based Strategic Positioning \[1\] and ball-driven Delaunay formations \[2\] form the basis of most champion teams \[3\]; individual positioning changes in Gliders2d yielded gains of 0.3 to 1.3 goals per game \[4\].
- **Stamina is the principal physical constraint.** Under the course server configuration \[9\], the sustainable average dash power over a half is approximately 45; stamina management alone halved the Gliders2d deficit against HELIOS2018 \[4\].
- **A deep defence and attackers in open space are effective.** Deeper defenders and forwards positioned in open space just onside together added approximately 1.6 goals per game against the agent2d baseline \[4\].
- **The 5-versus-5 pitch is sparsely populated,** which favours long forward kicks over short passing for agents with Krislet-level ball control (Section 3).
- **No published per-role heat maps were found.** The role zones in Section 5 are therefore a design proposal; empirical heat maps can be derived from the game logs the server already records \[6\], \[9\].

## 1. Strategies of leading 2D simulation teams

The leading teams share a common principle: the player best placed to reach the ball acts on it, and all other players move to strategic positions computed from the ball's location \[1\], \[2\]. Low-level skills such as kicking and interception were subsequently learned or tuned, but positioning produced the largest documented gains \[3\], \[4\].

| Technique                                       | Origin                        | Mechanism                                                                                                                                                                                                                          | Reported effect                                                               |
| ----------------------------------------------- | ----------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Situation Based Strategic Positioning (SBSP)    | FC Portugal \[1\]             | Each player is either in an _active_ situation (it engages the ball) or a _strategic_ one (it occupies its position). Positions derive from a formation selected by the current tactic, and players may exchange roles at run time | Champion of RoboCup 2000 \[1\]; no per-feature figures published              |
| Ball-driven formation by Delaunay triangulation | HELIOS \[2\]                  | A designer specifies team positions for sample ball locations; at run time each player's position is interpolated within the triangle containing the ball                                                                          | Basis of the agent2d code base, adopted by approximately 80% of teams \[3\]   |
| Action chain search                             | HELIOS \[2\]                  | Short action sequences (e.g., dribble, pass, shoot) are generated and the resulting states evaluated                                                                                                                               | The authors identify the evaluation function as an open problem \[2\]         |
| Stamina management and pressing level           | Gliders2d \[4, Sec. 2.1–2.2\] | Conditions restrict full-power dashes; the number of cycles a defender presses the ball carrier is tuned                                                                                                                           | Goal difference against HELIOS2018 improved from −12.7 to −6.9 per game \[4\] |
| Forwards in open space                          | Gliders2d \[4, Sec. 2.4\]     | Forwards are placed at gaps between opponents (Voronoi vertices) and just onside                                                                                                                                                   | Goal difference against agent2d improved from +1.6 to +2.4 \[4\]              |
| Deeper defensive formation                      | Gliders2d \[4, Sec. 2.5\]     | Defenders and midfielders are positioned closer to their own goal                                                                                                                                                                  | Goal difference against agent2d improved from +2.4 to +3.2 \[4\]              |
| Risk-tolerant passing                           | Gliders2d \[4, Sec. 2.6\]     | Passes to a marked teammate are permitted within a margin of a few cycles                                                                                                                                                          | Goal difference against agent2d improved from +3.2 to +4.2 \[4\]              |

The Gliders2d figures are averages over approximately 1000 games per configuration, reported by the authors themselves \[4\]. Three findings transfer directly to a small Jason team: conserve stamina, keep defenders deep, and position attackers in open space just onside.

## 2. Heat maps and play styles

No peer-reviewed source consulted for this report presents per-role positional heat maps for 2D simulation teams. The closest analysis is HELIOS's unsupervised clustering of ball positions from game logs, which its authors describe as preliminary \[2, Sec. 3.3\]. Empirical heat maps for this project can be produced from the `.rcg` game logs, which the course server records by default (`game_logging = true`) \[9\] and which contain the position of every player in every cycle \[6, Sec. 6\]; the RoboCupSimData project converts these logs to CSV with the `rcg2csv` tool \[6\].

The most detailed published match statistics are those of CYRUS \[5\], measured over 1000 games against a single opponent: approximately 310 passes per game at 0.89–0.90 accuracy, 60–62% ball possession, and approximately 3 shots per game. Strong teams therefore retain the ball and shoot rarely.

| Play style                 | Player behaviour                                                                     | Suitability for a 5-versus-5 Jason team                                                                                                                                |
| -------------------------- | ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Swarm (unmodified Krislet) | All players pursue the ball                                                          | Low: players cluster, passing lanes close and stamina is exhausted quickly (Section 3). Suitable as the baseline opponent in an evaluation                             |
| Zonal with a single chaser | The nearest player engages the ball; the others hold ball-relative positions         | High: a reduced form of SBSP \[1\] with simple rules, visible structure and low stamina use                                                                            |
| Direct counterattack       | On regaining the ball, a long kick toward a forward positioned near the halfway line | High: exploits the open space of a 5-versus-5 pitch and requires little passing precision                                                                              |
| Possession passing         | Frequent short passes to retain the ball \[5\]                                       | Moderate: requires teammate positions, kick power control and interception checks; a simplified form (pass to an unmarked teammate further forward) is feasible        |
| Dribble and shoot          | The carrier dribbles toward goal and shoots within approximately 20 m                | High as a fallback: already implemented in the team's Assignment 2 Part 3 planning agent \[10\]                                                                        |
| High press                 | Two players close down the opposing ball carrier                                     | Low to moderate: expensive in stamina; Gliders2d tunes pressing duration per situation \[4, Sec. 2.2\]. Suitable only for the striker near the opponent's penalty area |

## 3. Constraints of 5-versus-5 play

With 10 players on a full 105 × 68 m pitch, each player has approximately 714 m² of space, compared with approximately 325 m² in an 11-versus-11 match. Space, stamina and positioning therefore matter more than individual ball control. Parameter values below are taken from the course server configuration \[9\]; their definitions are from the official simulator manual \[8\].

| Factor          | Server value \[9\]                                                                           | Consequence for 5-versus-5 play                                                                                                                                                                                                                                      |
| --------------- | -------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Simulation step | 100 ms per cycle \[8, Sec. 4.8.1\]; `half_time = 300` s                                      | Approximately 3000 cycles per half                                                                                                                                                                                                                                   |
| Stamina         | `stamina_max = 8000`, `stamina_inc_max = 45` per cycle, `stamina_capacity = 130600` per half | A forward dash reduces stamina by its power \[8, Sec. 4.5.2\]. The total budget over a half is approximately (8000 + 130600) / 3000 ≈ 46 per cycle, so continuous full-power running is unsustainable and only one or two players should pursue the ball at any time |
| Offside         | `use_offside = true`                                                                         | The offside referee is active \[8, Sec. 4.7.3\]: forwards must remain onside, and a coordinated defensive line can trap attackers                                                                                                                                    |
| Vision          | `visible_angle = 90`, `visible_distance = 3`                                                 | Objects are seen within 45° of the facing direction; objects behind the player are sensed only within 3 m \[8, Sec. 4.3.2\]. Players must turn to locate the ball                                                                                                    |
| Kickable range  | `kickable_margin = 0.7`, `player_size = 0.3`, `ball_size = 0.085`                            | The ball is kickable when the gap between player and ball is within the margin \[8, Sec. 4.5.3\], i.e., a centre distance of up to 1.085 m. The Krislet threshold of 1.0 m is slightly conservative                                                                  |
| Communication   | `say_msg_size = 10`, `hear_max = 1`, `audio_cut_dist = 50`                                   | Messages are limited to 10 characters, and a player hears at most one message per team every second cycle within 50 m \[8, Sec. 4.3.1\]                                                                                                                              |
| Goalkeeper      | Catchable area 1.2 × 1.0 m, `catch_ban_cycle = 5`                                            | Catching is permitted only inside the penalty area \[8, Sec. 4.5.1\]; a goalkeeper strengthens defence at the cost of one field player                                                                                                                               |

The characteristic failure mode in this setting is swarming, as exhibited by the unmodified Krislet agent: all players pursue the ball, the team clusters, stamina is depleted, and no teammate is available to receive a pass. The strategies in Sections 1 and 5 are designed to prevent it.

## 4. Feasibility with Krislet-level perception in Jason

Zonal play requires one capability the Krislet client lacks: each player's absolute position on the field. The remaining requirements are either present in Krislet \[10\] or expressible as short AgentSpeak rules \[11\].

| Requirement              | Available in Krislet \[10\]                                                | Gap and proposed approach                                                                                                                                                             |
| ------------------------ | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Absolute position (x, y) | Relative distance and direction to named flags and lines \[8, Sec. 4.3.2\] | Flags are fixed landmarks shown in the manual's field diagram \[8, Fig. 4.2\]; one flag with body orientation, or two flags, yields the player's position. Required for any formation |
| Ball                     | Distance and direction when within the 90° view cone \[8, Sec. 4.3.2\]     | Maintain a belief of the last observed ball position and its age; search by turning when the belief is stale                                                                          |
| Teammates and opponents  | Uniform number only within `unum_far_length` = 20 m \[8, Table 4.17\]      | Sufficient to select an unmarked teammate at short range; long passes target a field position rather than a player                                                                    |
| Ball responsibility      | Not provided                                                               | Players share their distance to the ball; a rule determines whether the agent is the closest. This is the central coordination rule                                                   |
| Play mode                | Referee messages (e.g., `play_on`, `kick_off_l`)                           | Already parsed in the Part 3 `Brain` class \[10\]; represented as a belief such as `play_mode(kick_off_l)`                                                                            |
| Action rate              | The Part 3 `Brain` waits two cycles between commands (200 ms) \[10\]       | Issuing one command per 100 ms cycle doubles responsiveness                                                                                                                           |

Two mechanisms are available for inter-player communication:

- **Jason inter-agent messages** (`.send`, `.broadcast`) \[11\] support rich content and demonstrate the framework's facilities, which the project evaluation explicitly considers \[12\]. They bypass the soccer server, however, which the RoboCup communication model does not permit \[8, Sec. 4.3.1\].
- **Server `say`/`hear` messages** respect the simulation's constraints but are limited to 10 characters and one message heard per team every second cycle \[8, Sec. 4.3.1\].

A compromise is to use Jason messages restricted to content no larger than a `say` message, and to state this design choice in the paper. The choice between these options rests with the team.

## 5. Recommended formation and roles

The recommended configuration is a zonal 1-2-1-1 formation: one goalkeeper, two deep defenders, one midfielder and one striker, with exactly one player (the nearest) engaging the ball. It applies the three findings of Section 1 (stamina conservation, deep defence, attackers in open space just onside) \[4\] using rules simple enough to implement and explain in AgentSpeak.

&#91;embedded content: proposed 1-2-1-1 role zones, designed not measured\]

Each player's home position shifts with the ball, a simplified form of the ball-driven formation of HELIOS \[2\]: as the ball advances, the team advances, but each player remains within its zone. The zone boundaries and the 1-2-1-1 shape are a design proposal informed by \[1\]–\[4\], not measured data; they can be validated against heat maps derived from the team's own game logs (Section 2).

| Role                            | Without the ball                                                                     | When nearest the ball                                                                              | Principal risk                                            |
| ------------------------------- | ------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------- | --------------------------------------------------------- |
| Goalkeeper (1)                  | Stays on the line between the ball and the goal centre, inside the penalty area      | Catches inside the penalty area \[8, Sec. 4.5.1\], then kicks long to a defender or the midfielder | Leaving the penalty area, where catching is not permitted |
| Left and right defenders (2, 3) | Hold a line approximately 25 m from their own goal and shift laterally with the ball | Clear the ball forward and wide, or pass to the midfielder                                         | Advancing too far and leaving the goalkeeper exposed      |
| Midfielder (4)                  | Occupies the central third between the ball and its own goal                         | Turns and passes to the striker if visible; otherwise dribbles forward                             | Covering for the defenders and depleting its stamina      |
| Striker (5)                     | Waits just onside near the opponent's half, offset from the ball                     | Dribbles toward goal and shoots within approximately 20 m, as in the Part 3 planning agent \[10\]  | Offside, and prolonged pressing                           |

For evaluation, a team of five unmodified Krislet agents provides a natural baseline: a consistent win by the 1-2-1-1 team over several games would constitute a clear result for the paper.

## References

1. F. Almeida, L. Mota, N. Lau, and L. P. Reis, "FC Portugal team description paper," RoboCup Soccer Simulation 2D, RoboCup 2013 Symposium Team Description Papers. \[Online\]. Available: <https://staff.fnwi.uva.nl/a.visser/activities/robocup/RoboCup2013/Symposium/TeamDescriptionPapers/SoccerSimulation/Soccer2D/TDP_FCPortugal.pdf>
2. H. Akiyama and H. Shimora, "HELIOS2010 team description," RoboCup 2010 Soccer Simulation 2D League, 2010. \[Online\]. Available: <https://wrighteagle2d.github.io/robocup/2010/2D_TDP_HELIOS.pdf>
3. M. Prokopenko and P. Wang, "Disruptive innovations in RoboCup 2D Soccer Simulation League: from Cyberoos'98 to Gliders2016," arXiv:1612.00947, 2016. \[Online\]. Available: <https://arxiv.org/pdf/1612.00947>
4. M. Prokopenko and P. Wang, "Gliders2d: Source code base for RoboCup 2D Soccer Simulation League," arXiv:1812.10202, 2018. \[Online\]. Available: <https://arxiv.org/pdf/1812.10202>
5. N. Zare et al., "CYRUS Soccer Simulation 2D team description paper 2022," arXiv:2205.10953, 2022. \[Online\]. Available: <https://arxiv.org/pdf/2205.10953>
6. O. Michael, O. Obst, F. Schmidsberger, and F. Stolzenburg, "RoboCupSimData: A RoboCup soccer research dataset," arXiv:1711.01703, 2017. \[Online\]. Available: <https://arxiv.org/pdf/1711.01703>
7. D. Mitrović, M. Ivanović, and H.-D. Burkhard, "Intelligent Jason agents in virtual soccer simulations," in _Multiagent System Technologies (MATES 2013)_, LNCS, vol. 8076. Berlin, Germany: Springer, 2013, pp. 334–345. \[Online\]. Available: <https://link.springer.com/10.1007/978-3-642-40776-5_28>. Note: targets the 3D simulator (SimSpark); only the abstract was consulted.
8. The RoboCup Soccer Simulator Maintenance Committee, "The RoboCup Soccer Simulator users manual," ch. 4, "Soccer Server," last updated Mar. 25, 2024. \[Online\]. Available: <https://rcsoccersim.readthedocs.io/en/latest/soccerserver.html>
9. rcssserver 14.0.3 configuration file `server.conf`, SYSC 5703 course software bundle (Windows), Carleton University.
10. A. Bateni, "Part 3: Planning agent" (Krislet with AIMA planner; `Brain.java`, `Percept.java`, `agent.json`), SYSC 5703 Assignment 2, Carleton University, 2026.
11. R. H. Bordini, J. F. Hübner, and M. Wooldridge, _Programming Multi-Agent Systems in AgentSpeak using Jason_. Chichester, U.K.: Wiley, 2007.
12. SYSC 5703 final project description, "Evaluation criteria," Carleton University, Fall 2026.

All online sources were accessed on 26 November 2026. Reference \[7\] is listed for completeness: it is the only prior work found on Jason agents in soccer simulation, and it is not cited for any specific claim above.
