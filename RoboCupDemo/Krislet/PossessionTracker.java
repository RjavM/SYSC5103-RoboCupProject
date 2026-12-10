import java.util.HashSet;
import java.util.Set;

public class PossessionTracker {

    public static final double POSSESSION_RADIUS = 2.0;

    private final String team;
    private final Set<Integer> possessed = new HashSet<>();
    private boolean finalReported = false;

    public PossessionTracker(String team) {
        this.team = team;
    }

    // Called on every see in which the ball's distance is known.
    public synchronized void recordBallDistance(int cycle, double distance) {
        if (distance <= POSSESSION_RADIUS) {
            possessed.add(cycle);
        }
    }

    public synchronized int possessedCycles() {
        return possessed.size();
    }

    // Prints the count once at time_over, however many players hear it.
    public synchronized void finalReport() {
        if (!finalReported) {
            finalReported = true;
            print("[possession] FINAL");
        }
    }

    // Prints the count so far, e.g. when the MAS is stopped before time_over.
    public synchronized void report() {
        print("[possession]");
    }

    private void print(String label) {
        System.out.printf("%s %s: %d possessed cycles%n", label, team, possessedCycles());
    }
}
