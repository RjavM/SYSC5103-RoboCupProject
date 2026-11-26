# RoboCup: Jason BDI Integration

This project integrates Jason 3.3.3 with the existing Krislet RoboCup client. Krislet handles communication and message parsing, while Jason handles beliefs, goals, plans and decision-making through AgentSpeak.

The integration supports five independent agents, each with its own Krislet instance, UDP connection and belief base.

## 1. Prerequisites

- Java JDK 21
- Jason 3.3.3 (`jason-bin-3.3.3.zip`)
- Git Bash (for Windows users)
- Code Editor
- Course-provided RoboCup server and monitor

Download Jason from: [https://github.com/jason-lang/jason/releases](https://github.com/jason-lang/jason/releases)

Verify your Java installation:

```bash
java -version
javac -version
```

## 2. Jason Setup

Extract `jason-bin-3.3.3.zip`.&#x20;

Add the extracted Jason `bin` directory to your system PATH and verify the installation in Git Bash:

```bash
jason --version
```

Inside `RoboCupDemo/Krislet`, create a `lib` directory and copy the Jason executable as a JAR:

```bash
mkdir -p lib
cp "$(which jason)" lib/jason-3.3.3.jar
```

The Jason executable contains the Java archive required for compilation and execution.

## 3. Compilation and Execution

Start `rcssserver.exe` and `rcssmonitor.exe` from the course-provided simulator directories.

Navigate to the Krislet directory:

```bash
cd RoboCupDemo/Krislet
```

Compile:

```bash
bash compile.sh
```

Run:

```bash
bash run.sh
```

`run.sh` automatically compiles the Java source before launching the MAS. Compiled classes are stored in `build/`.

## 4. Environment Configuration

The multi-agent system is configured through `robocup.mas2j`:

```java
MAS robocup {
    infrastructure: Centralised

    environment: RoboCupEnvironment("localhost", "6000", "TestTeam")

    agents:
        p1 test.asl;
        p2 test.asl;
        p3 test.asl;
        p4 test.asl;
        p5 test.asl;
}
```

The environment accepts three parameters:

| Parameter | Description                                    |
| --------- | ---------------------------------------------- |
| Host      | RoboCup server IP address or hostname          |
| Port      | Initial server connection port (default: 6000) |
| Team      | Team name registered with the server           |

For an externally hosted match, replace `localhost` with the server's IP address and update the port if required. No Java recompilation is needed for configuration changes.

Agents can use separate `.asl` files by changing the corresponding agent file declarations.

## 5. Architecture

```text
RoboCup Server
      ↕ UDP
Krislet instances (one per player)
      ↕ SensorInput / SendCommand
RoboCupEnvironment
      ↕ Percepts / External actions
Jason AgentSpeak agents (p1–p5)
```

A `ConcurrentHashMap` associates each Jason agent with its corresponding Krislet instance. Each client has a separate `PlayerSensor` that routes observations to the correct agent.

Java provides the perception and action interface. Playing strategies should be implemented in AgentSpeak.

## 6. Files Introduced

| File                      | Responsibility                                                      |
| ------------------------- | ------------------------------------------------------------------- |
| `RoboCupEnvironment.java` | Client management, percept conversion, action execution and cleanup |
| `robocup.mas2j`           | Environment configuration and agent declarations                    |
| `test.asl`                | Basic integration testing and example AgentSpeak plans              |
| `compile.sh`              | Compiles Java sources into `build/`                                 |
| `run.sh`                  | Compiles and launches the MAS                                       |
| `.vscode/settings.json`   | Configures Java dependencies for VS Code                            |

## 7. Changes to Existing Krislet Files

### Krislet.java

- Added an overloaded constructor accepting a `SensorInput` implementation.
- Modified `parseInitCommand()` to create the original `Brain` only when no custom sensor handler is provided.
- Added a `connected()` callback to communicate the assigned team, side, uniform number and initial play mode.
- Changed the initialization order inside `mainLoop()`:

```java
m_socket.receive(packet);
m_port = packet.getPort();
parseInitCommand(new String(buffer));
```

This helped because server-assigned UDP port must be updated before parsing triggers the initialization callback. Otherwise, Jason may request an action before the correct destination port is available.

### SoccerInterfaces.java

Added a default initialization callback to `SensorInput`:

```java
default void connected(String team, char side, int number, String playMode) {}
```

The default implementation preserves compatibility with the original `Brain`.

Existing visual parsing, auditory parsing and soccer command implementations are reused. `Brain.java` remains unchanged.

## 8. AgentSpeak Interface

### Integrated Actions

These external actions can be called directly from AgentSpeak plans:

| Action      | Description                                                             |
| ----------- | ----------------------------------------------------------------------- |
| `connect`   | Start the agent's Krislet connection                                    |
| `move(X,Y)` | Set the player's position before kickoff or during permitted play modes |
| `turn(A)`   | Turn the player's body by the requested moment                          |
| `dash(P)`   | Accelerate using the specified power                                    |
| `kick(P,A)` | Kick using the specified power and relative direction                   |

Action success indicates command dispatch, not confirmation that the server accepted or performed the action.

### Additional Krislet Actions

The following commands exist in Krislet but are not currently exposed to AgentSpeak:

| Krislet method              | Purpose                            |
| --------------------------- | ---------------------------------- |
| `turn_neck(moment)`         | Turn the player's head             |
| `say(message)`              | Send a player message              |
| `changeView(angle,quality)` | Change visual coverage and quality |
| `bye()`                     | Disconnect from the server         |

These can be exposed through `executeAction()` if required. `bye()` is currently used internally during environment shutdown.

### Integrated Percepts

| Percept           | Arguments                                                               |
| ----------------- | ----------------------------------------------------------------------- |
| `self(T,S,N)`     | Team name, assigned side, uniform number                                |
| `ball(D,A)`       | Ball distance and relative direction                                    |
| `goal(S,D,A)`     | Goal side, distance and relative direction                              |
| `player(T,N,D,A)` | Observed player's team, uniform number, distance and relative direction |
| `play_mode(M)`    | Initial play mode or latest referee message                             |

Team names, sides and referee messages are represented as strings.

Example percepts:

```prolog
self("TestTeam","l",1)
ball(10,0)
goal("r",62.8,-5)
player("TestTeam",2,5,0)
play_mode("before_kick_off")
```

**Important:**

- Visual percepts are replaced when new visual observations arrive.
- Self identity and referee percepts are preserved during visual updates.
- An observed player's uniform number may be `0` if unknown.
- Jason agent names do not necessarily match server-assigned uniform numbers.
- An absent visual percept means the object is not currently perceived.

### Auditory Integration

| Callback                         | Status                                                             |
| -------------------------------- | ------------------------------------------------------------------ |
| `hear(time, message)`            | Referee messages converted to `play_mode(M)`                       |
| `hear(time, direction, message)` | Player messages received in Java but not exposed as Jason percepts |

Flag and line observations are currently not exposed.

## 9. Agent Initialization

Each agent must request its connection before executing soccer actions.

Example from `test.asl`:

```prolog
!start.

+!start <- connect.

+self(T, S, N) <-
    .print("Connected: ", T, ", ", S, ", ", N);
    move(-10, (N - 3) * 5).

+ball(D, A) <-
    .print("Ball: ", D, ", ", A).
```

The addition of `self(T,S,N)` indicates successful server initialization and removes the need for an arbitrary startup delay.

The current AgentSpeak file is intended for integration testing, not actual playing strategy.

## 10. Optional Development Aliases

To compile and run manually, add the following aliases to `~/.bashrc` when using Git Bash on Windows:

```bash
alias jasoncompile='javac -cp "$(cygpath -w "$(which jason)");."'

alias jasonrun='java -cp "$(cygpath -w "$(which jason)");." jason.infra.local.RunLocalMAS'
```

Reload the configuration:

```bash
source ~/.bashrc
```

From the Krislet directory:

```bash
jasoncompile *.java
jasonrun robocup.mas2j
```

These aliases use the globally installed Jason executable rather than the local JAR.

## 11. VS Code Configuration

Open the repository root in VS Code.

To resolve missing Jason imports (red squiggly lines), ensure `lib/jason-3.3.3.jar` exists and `.vscode/settings.json` contains:

```json
{
    "java.project.sourcePaths": [
        "RoboCupDemo/Krislet"
    ],
    "java.project.referencedLibraries": [
        "RoboCupDemo/Krislet/lib/**/*.jar"
    ]
}
```

If necessary, open the Command Palette and execute:

`Java: Clean Java Language Server Workspace`

## 12. Known Setup Issues

### Jason CLI class-loader error on Windows

Jason 3.3.3 may fail when executing `jason mas start` because of incorrect JAR entry path separators on Windows.

The provided scripts and aliases bypass this issue by directly invoking:

```text
jason.infra.local.RunLocalMAS
```

### Jason JAR configuration warning

Jason may report that its configured JAR differs from the classpath JAR because of differences in Windows path formatting.

This warning can be ignored when Jason confirms that it is using the correct classpath JAR.

Alternatively, use the global Jason installation through the aliases in Section 10 to avoid the local JAR path mismatch. Keep the local JAR for VS Code dependency resolution.

### Environment initialization arguments

An `ArrayIndexOutOfBoundsException` during environment initialization may indicate missing host, port or team parameters in `robocup.mas2j`.

## 13. Integration Status

Verified:

- Five independent Jason–Krislet connections.
- Individual agent identities and visual percepts.
- Ball, goal and player-to-player perception.
- Referee percepts.
- Move and turn command execution.
- Event-based connection initialization.
- Basic graceful shutdown.
- Compilation and launch scripts.

Remaining:

- Complete dash and kick execution testing.
- Remote server connectivity testing.
- AgentSpeak playing strategies.
- Additional actions and percepts if required.

Graceful shutdown uses the existing Krislet `bye()` method. Cleanup during forced termination is not guaranteed.
