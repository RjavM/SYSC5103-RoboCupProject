import java.util.HashSet;
import java.util.Set;

public class PossessionTracker {

    public static final double POSSESSION_RADIUS = 10.0;

    private final String team;
    private final Set<Integer> possessed = new HashSet<>();
    private int lastCycle = 0;
    private boolean finalReported = false;

    public PossessionTracker(String team) {
        this.team = team;
    }

    // Called on every sense_body; advances the game clock.
    public synchronized void recordCycle(int cycle) {
        if (cycle > lastCycle) {
            lastCycle = cycle;
        }
    }

    // Called on every see where both the player and ball positions are known. 
    public synchronized void recordSighting(int cycle, double px, double py, double bx, double by) {
        double dx = bx - px, dy = by - py;
        if (dx * dx + dy * dy <= POSSESSION_RADIUS * POSSESSION_RADIUS) {
            possessed.add(cycle);
        }
        if (cycle > lastCycle) {
            lastCycle = cycle;
        }
    }

    public synchronized int possessedCycles() {
        return possessed.size();
    }

    public synchronized int totalCycles() {
        return lastCycle;
    }

    // Possession as a percentage of total game time, 0 before the clock starts.
    public synchronized double percentage() {
        return lastCycle == 0 ? 0.0 : 100.0 * possessed.size() / lastCycle;
    }

    // Prints the result once at time_over, however many players hear it.
    public synchronized void finalReport() {
        if (!finalReported) {
            finalReported = true;
            System.out.print("[possession] FINAL ");
            report();
        }
    }

    public synchronized void report() {
        System.out.printf("[possession] %s: %.1f%% (%d of %d cycles)%n",
                team, percentage(), possessedCycles(), totalCycles());
    }
}
