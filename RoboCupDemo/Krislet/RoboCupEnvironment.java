//  Modified by: Aaron Bateni
//  Date:        November 29, 2026
//  Date:        December 7, 2026
//  Date:        December 9, 2026

import jason.asSyntax.ASSyntax;
import jason.asSyntax.Literal;
import jason.asSyntax.NumberTerm;
import jason.asSyntax.Structure;
import jason.asSyntax.Term;
import jason.environment.Environment;

import java.net.InetAddress;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class RoboCupEnvironment extends Environment {

    private static final long CYCLE_WAIT_MS = 150;
    private static final long SEE_WAIT_MS = 300;

    private final Map<String, Player> players = new ConcurrentHashMap<>();
    private String host;
    private int port;
    private String team;
    private PossessionTracker possession;

    public RoboCupEnvironment() {
        super(8);
    }

    @Override
    public void init(String[] args) {
        super.init(args);
        host = System.getProperty("host", args.length > 0 ? args[0] : "localhost");
        port = Integer.parseInt(args.length > 1 ? args[1] : "6000");
        team = System.getProperty("team", args.length > 2 ? args[2] : "Reactive");
        System.out.println("[env] team " + team + " -> " + host + ":" + port);
        possession = new PossessionTracker(team);
    }

    @Override
    public void stop() {
        if (possession != null) {
            possession.report();
        }
        for (Player p : players.values()) {
            if (p.client != null) {
                p.client.bye();
            }
        }
        players.clear();
        System.out.println("[env] connections closed");
        super.stop();
    }

    @Override
    public Collection<Literal> getPercepts(String agName) {
        Player p = players.get(agName);
        if (p == null) {
            return super.getPercepts(agName);
        }
        return new ArrayList<>(p.snapshot);
    }

    @Override
    public boolean executeAction(String agName, Structure action) {
        String name = action.getFunctor();

        if (name.equals("connect")) {
            boolean goalie = action.getArity() > 0 && action.getTerm(0).toString().equals("goalie");
            return connect(agName, goalie);
        }

        Player p = players.get(agName);
        if (p == null || p.client == null) {
            System.err.println("[env] " + agName + " tried " + action + " before connect");
            return false;
        }

        try {
            switch (name) {
                case "move": {
                    double x = num(action, 0), y = num(action, 1);
                    p.awaitNextCycle();
                    p.client.move(x, y);
                    break;
                }
                case "turn": {
                    double moment = num(action, 0);
                    p.awaitNextCycle();
                    p.client.turn(moment);
                    break;
                }
                case "dash": {
                    double power = num(action, 0);
                    p.awaitNextCycle();
                    p.client.dash(power);
                    break;
                }
                case "kick": {
                    double power = num(action, 0), dir = num(action, 1);
                    p.awaitNextCycle();
                    p.client.kick(power, dir);
                    break;
                }
                case "catch_ball": {
                    double dir = num(action, 0);
                    p.awaitNextCycle();
                    p.client.catchBall(dir);
                    break;
                }
                default:
                    System.err.println("[env] unknown action " + action);
                    return false;
            }
            p.awaitFreshSee();
            return true;
        } catch (Exception e) {
            System.err.println("[env] " + agName + " failed " + action + ": " + e);
            return false;
        }
    }

    private synchronized boolean connect(String agName, boolean goalie) {
        if (players.containsKey(agName)) {
            return true;
        }
        try {
            Player p = new Player(agName);
            p.client = new Krislet(InetAddress.getByName(host), port, team, p, goalie);
            players.put(agName, p);

            Thread t = new Thread(() -> {
                try {
                    p.client.mainLoop();
                } catch (Exception e) {
                    System.err.println("[env] " + agName + " connection ended: " + e.getMessage());
                    players.remove(agName, p);
                }
            }, "krislet-" + agName);
            t.setDaemon(true);
            t.start();
            return true;
        } catch (Exception e) {
            System.err.println("[env] " + agName + " could not connect: " + e);
            return false;
        }
    }

    private static double num(Structure action, int i) throws Exception {
        return ((NumberTerm) action.getTerm(i)).solve();
    }

    private class Player implements SensorInput {

        final String agName;
        Krislet client;

        private List<Literal> identity = Collections.emptyList();
        private Literal playMode = null;
        private List<Literal> visual = Collections.emptyList();
        private char side = 'l';

        volatile List<Literal> snapshot = Collections.emptyList();

        private long cycle = 0;
        private long sentCycle = -1;
        private long seeCycle = -1;

        Player(String agName) {
            this.agName = agName;
        }

        private void publish() {
            List<Literal> all = new ArrayList<>(identity);
            if (playMode != null) {
                all.add(playMode);
            }
            all.addAll(visual);
            snapshot = Collections.unmodifiableList(all);
            informAgsEnvironmentChanged(agName);
        }

        synchronized void awaitNextCycle() throws InterruptedException {
            long deadline = System.currentTimeMillis() + CYCLE_WAIT_MS;
            while (cycle <= sentCycle) {
                long left = deadline - System.currentTimeMillis();
                if (left <= 0) break;
                wait(left);
            }
            sentCycle = cycle;
        }

        synchronized void awaitFreshSee() throws InterruptedException {
            long deadline = System.currentTimeMillis() + SEE_WAIT_MS;
            while (seeCycle <= sentCycle) {
                long left = deadline - System.currentTimeMillis();
                if (left <= 0) break;
                wait(left);
            }
        }

        @Override
        public synchronized void connected(String teamName, char side, int number, String mode) {
            this.side = side;
            identity = List.of(
                    ASSyntax.createLiteral("side", ASSyntax.createAtom(String.valueOf(side))),
                    ASSyntax.createLiteral("unum", ASSyntax.createNumber(number)));
            playMode = playModeLiteral(mode);
            System.out.println("[env] " + agName + " is " + teamName + " #" + number + " on side " + side);
            publish();
        }

        @Override
        public synchronized void senseBody(int time) {
            possession.recordCycle(time);
            cycle++;
            notifyAll();
        }

        @Override
        public synchronized void see(VisualInfo info) {
            List<Literal> seen = new ArrayList<>();

            LivePositioning.PlayerPosition playerPosition = LivePositioning.findPlayerCoordinates(info);
            if (playerPosition != null) {
                double x = playerPosition.getPosition().x();
                double y = playerPosition.getPosition().y();
                double heading = Math.toDegrees(playerPosition.getHeading());
                seen.add(ASSyntax.createLiteral("player_heading", ASSyntax.createNumber(heading)));
                seen.add(ASSyntax.createLiteral("player_coords", ASSyntax.createNumber(x), ASSyntax.createNumber(y)));

            }

            for (ObjectInfo o : info.m_objects) {
                if (o == null) continue;
                Term d = ASSyntax.createNumber(o.getDistance());
                Term a = ASSyntax.createNumber(o.getDirection());

                if (o instanceof BallInfo) {
                    if (!o.m_hasDistance)
                        continue;
                    seen.add(ASSyntax.createLiteral("ball", d, a));

                    if (playerPosition != null) {
                        LivePositioning.Point ballPosition = LivePositioning.findBallPosition((BallInfo) o, playerPosition);
                        double ball_x = ballPosition.x();
                        double ball_y = ballPosition.y();
                        seen.add(ASSyntax.createLiteral("ball_coords", ASSyntax.createNumber(ball_x), ASSyntax.createNumber(ball_y)));
                        possession.recordSighting(info.getTime(),
                                playerPosition.getPosition().x(), playerPosition.getPosition().y(),
                                ball_x, ball_y);

                        LivePositioning.Point v = LivePositioning.findBallVelocity((BallInfo) o, playerPosition);
                        seen.add(ASSyntax.createLiteral("ball_vel", ASSyntax.createNumber(v.x()), ASSyntax.createNumber(v.y())));
                    }

                } else if (o instanceof GoalInfo g) {
                    if (g.getSide() == 'l' || g.getSide() == 'r') {
                        String which = (g.getSide() == side) ? "own" : "opp";
                        seen.add(ASSyntax.createLiteral("goal", ASSyntax.createAtom(which), d, a));
                    }

                } else if (o instanceof PlayerInfo pl) {
                    Term n = ASSyntax.createNumber(pl.getTeamNumber());
                    String t = pl.getTeamName();
                    if (t == null || t.isEmpty()) {
                        seen.add(ASSyntax.createLiteral("player", d, a));
                    } else if (t.equals(team)) {
                        seen.add(ASSyntax.createLiteral("teammate", n, d, a));
                    } else {
                        seen.add(ASSyntax.createLiteral("opponent", n, d, a));
                    }
                }
            }


            visual = seen;
            seeCycle = cycle;
            publish();
            notifyAll();
        }

        @Override
        public synchronized void hear(int time, String message) {
            playMode = playModeLiteral(message);
            if (message.trim().equals("time_over")) {
                possession.finalReport();
            }
            publish();
        }

        @Override
        public void hear(int time, int direction, String message) {}

        private Literal playModeLiteral(String raw) {
            String[] parts = raw.trim().split("_");
            StringBuilder sb = new StringBuilder();
            for (String part : parts) {
                if (sb.length() > 0) sb.append('_');
                if (part.equals("l") || part.equals("r")) {
                    sb.append(part.charAt(0) == side ? "us" : "them");
                } else {
                    sb.append(part);
                }
            }
            String mode = sb.toString();
            Term t = mode.matches("[a-z][a-zA-Z0-9_]*")
                    ? ASSyntax.createAtom(mode)
                    : ASSyntax.createString(mode);
            return ASSyntax.createLiteral("play_mode", t);
        }
    }
}
