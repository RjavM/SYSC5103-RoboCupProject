# RoboCup-Jason BDI Agents

SYSC 5103 (Intelligent Agents) group project, Carleton University, Fall 2026.

A five-player autonomous soccer team built with Jason AgentSpeak and the Krislet RoboCup client. The team combines role-specific strategies, landmark-based positioning, and shared coordination rules. A reactive baseline team is included for comparison.

## Getting Started

### Requirements

- Java JDK 21, with `java` and `javac` on your PATH.
- Windows for the bundled RoboCup simulator.

Jason 3.3.3 and the RoboCup server and monitor are included in the repository.

### Run a match

1. Start `rcssserver.exe` from `RoboCupDemo/rcssserver-14.0.3-win/`.
2. Start `rcssmonitor.exe` from `RoboCupDemo/rcssmonitor-14.1.0-win/`.
3. From the repository root, open PowerShell and run:

   ```powershell
   cd RoboCupDemo/Krislet
   .\run.bat
   ```

   This compiles the Java sources into `build/` and starts the five-player team configured in `robocup.mas2j`. To compile separately, run `.\compile.bat`.

4. To run the reactive opponent, open another terminal in the Krislet directory and run:

   ```powershell
   java -cp "lib/jason-3.3.3.jar;build" jason.infra.local.RunLocalMAS reactive_team.mas2j
   ```

5. Start the match using the referee controls in the soccer monitor.

Both teams connect to `localhost:6000` by default. Edit the environment arguments in the respective `.mas2j` files to change the server host, port, or team name.

## Team Design

| Agent | Role | Behaviour |
| --- | --- | --- |
| p1 | Attacker | Zone-based chasing, pressing, shadowing, support runs, backward kickoffs and far-post shooting. |
| p2 | Midfielder | Pursues the ball, yields to closer teammates and advances play towards goal. |
| p3, p4 | Defenders | Pursue nearby balls and clear them towards the opponent's goal. |
| p5 | Goalkeeper | Registers as a goalie, adjusts positioning along the goal-to-ball line, anticipates incoming balls, catches and clears. |

The role-specific AgentSpeak files are in `RoboCupDemo/Krislet/agentspeak/`. Their shared rules in `common.asl` handle connection, formation resets, set pieces, ball tracking and basic coordination.

## System Architecture

```mermaid
flowchart TB
    A[Jason AgentSpeak agents] <-->|Percepts and actions| B[RoboCupEnvironment]
    B <-->|Sensor callbacks and client calls| C[Krislet clients]
    C <-->|UDP| D[RoboCup Soccer Server]
    L[LivePositioning] -->|Estimated position and heading| B
```

Each agent has its own Krislet client and belief base. `RoboCupEnvironment.java` converts incoming simulator observations into AgentSpeak percepts and dispatches selected actions. `LivePositioning.java` estimates the player's position and heading from two known field landmarks, then derives ball coordinates and a velocity estimate.

The interface exposes:

- **Percepts:** `side`, `unum`, `play_mode`, `ball`, `goal`, `teammate`, `opponent`, `player`, `player_coords`, `player_heading`, `ball_coords`, and `ball_vel`.
- **Actions:** `connect`, `connect(goalie)`, `move`, `turn`, `dash`, `kick`, and `catch_ball`.

Full field-coordinate percepts are available when localization succeeds. Percept logging is disabled by default. Add the initial belief `debug_log.` to any role agent to enable it.

## Project Files

All paths below are relative to `RoboCupDemo/Krislet/`.

| File | Purpose |
| --- | --- |
| `robocup.mas2j` | Role-based team configuration. |
| `reactive_team.mas2j`, `player.asl` | Reactive baseline team. |
| `agentspeak/` | Shared and role-specific plans. |
| `RoboCupEnvironment.java` | Jason–Krislet integration. |
| `LivePositioning.java` | Landmark-based localization. |
| `compile.bat`, `run.bat` | Windows build and launch scripts. |
