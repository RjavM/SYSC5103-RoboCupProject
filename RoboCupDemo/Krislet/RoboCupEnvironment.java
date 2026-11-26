import jason.environment.Environment;
import jason.asSyntax.Structure;
import jason.asSyntax.Literal;
import jason.asSyntax.NumberTerm;

import java.net.InetAddress;
import java.util.concurrent.ConcurrentHashMap;
import java.util.Map;

public class RoboCupEnvironment extends Environment {

    private final Map<String, Krislet> players = new ConcurrentHashMap<>();
    private String host;
    private int port;
    private String team;

    private class PlayerSensor implements SensorInput {

        private final String agentName;

        PlayerSensor(String agentName) {
            this.agentName = agentName;
        }

        @Override
        public void see(VisualInfo info) {
            removePerceptsByUnif(agentName, Literal.parseLiteral("ball(_,_)"));
            removePerceptsByUnif(agentName, Literal.parseLiteral("goal(_,_,_)"));
            removePerceptsByUnif(agentName, Literal.parseLiteral("player(_,_,_,_)"));

            for (ObjectInfo object : info.m_objects) {

                double distance = object.getDistance();
                double direction = object.getDirection();

                if (object instanceof BallInfo) {

                    addPercept(agentName, Literal.parseLiteral(
                            "ball(" + distance + "," + direction + ")"));

                } else if (object instanceof GoalInfo goal) {

                    char side = goal.getSide();

                    addPercept(agentName, Literal.parseLiteral(
                            "goal(\"" + side + "\"," +
                                    distance + "," + direction + ")"));

                } else if (object instanceof PlayerInfo otherPlayer) {

                    String team = otherPlayer.getTeamName();
                    int number = otherPlayer.getTeamNumber();
                    addPercept(agentName, Literal.parseLiteral(
                            "player(\"" + team + "\"," + number + "," +
                                    distance + "," + direction + ")"));
                }
            }

            informAgsEnvironmentChanged(agentName);
        }

        @Override
        public void hear(int time, int direction, String message) {
            System.out.println("Player message: " + message);
        }

        @Override
        public void hear(int time, String message) {

            removePerceptsByUnif(agentName, Literal.parseLiteral("play_mode(_)"));

            addPercept(agentName, Literal.parseLiteral("play_mode(\"" + message + "\")"));

            informAgsEnvironmentChanged(agentName);

            System.out.println("Referee message: " + message);
        }

        @Override
        public void connected(String team, char side,
                int number, String playMode) {

            addPercept(agentName, Literal.parseLiteral(
                    "self(\"" + team + "\",\"" + side + "\"," + number + ")"));

            addPercept(agentName, Literal.parseLiteral(
                    "play_mode(\"" + playMode + "\")"));

            addPercept(agentName, Literal.parseLiteral("connected"));

            informAgsEnvironmentChanged(agentName);
        }

    }

    @Override
    public void init(String[] args) {
        super.init(args);

        host = args[0];
        port = Integer.parseInt(args[1]);
        team = args[2];

        System.out.println("RoboCup environment initialized");
    }

    private synchronized boolean connectPlayer(String agentName) {
        if (players.containsKey(agentName)) {
            return true;
        }

        try {
            Krislet player = new Krislet(
                    InetAddress.getByName(host),
                    port,
                    team,
                    new PlayerSensor(agentName));

            players.put(agentName, player);

            Thread clientThread = new Thread(() -> {
                try {
                    player.mainLoop();
                } catch (Exception e) {
                    players.remove(agentName, player);
                    e.printStackTrace();
                }
            });

            clientThread.setDaemon(true);
            clientThread.start();

            return true;

        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public boolean executeAction(String agentName, Structure action) {
        if (action.getFunctor().equals("connect")) {
            return connectPlayer(agentName);
        }

        Krislet player = players.get(agentName);

        if (player == null) {
            return false;
        }
        try {
            switch (action.getFunctor()) {

                case "move":
                    player.move(getArg(action, 0), getArg(action, 1));
                    break;

                case "turn":
                    player.turn(getArg(action, 0));
                    break;

                case "kick":
                    player.kick(getArg(action, 0), getArg(action, 1));
                    break;

                case "dash":
                    player.dash(getArg(action, 0));
                    break;

                default:
                    return false;
            }
            return true;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }

    @Override
    public void stop() {
        for (Krislet player : players.values()) {
            player.bye();
        }

        players.clear();

        System.out.println("RoboCup connections closed.");

        super.stop();
    }

    // HELPER METHODS
    private double getArg(Structure action, int index) throws Exception {
        return ((NumberTerm) action.getTerm(index)).solve();
    }
}