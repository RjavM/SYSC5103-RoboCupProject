import java.util.ArrayList;
import java.util.List;
import java.util.Map;

public class LivePositioning {
    // Fixed landmarks on the standard 105 x 68 m pitch. Negative Y is up.
    private static final Map<String, Point> FLAGS = Map.ofEntries(
            Map.entry("g l", new Point(-52.5, 0)),
            Map.entry("g r", new Point(52.5, 0)),
            Map.entry("f c", new Point(0, 0)),
            Map.entry("f c t", new Point(0, -34)),
            Map.entry("f c b", new Point(0, 34)),
            Map.entry("f l t", new Point(-52.5, -34)),
            Map.entry("f l b", new Point(-52.5, 34)),
            Map.entry("f r t", new Point(52.5, -34)),
            Map.entry("f r b", new Point(52.5, 34)),
            Map.entry("f p l t", new Point(-36, -20.16)),
            Map.entry("f p l c", new Point(-36, 0)),
            Map.entry("f p l b", new Point(-36, 20.16)),
            Map.entry("f p r t", new Point(36, -20.16)),
            Map.entry("f p r c", new Point(36, 0)),
            Map.entry("f p r b", new Point(36, 20.16)));

    record Point(double x, double y) {
    }

    static final class PlayerPosition {
        private final Point position;
        private final double heading;

        PlayerPosition(Point position, double heading) {
            this.position = position;
            this.heading = heading;
        }

        Point getPosition() {
            return position;
        }

        double getHeading() {
            return heading;
        }

        Point ballPosition(BallInfo ball) {
            Point ballOffset = offset(ball, heading);
            return new Point(position.x + ballOffset.x, position.y + ballOffset.y);
        }
    }

    private static Point offset(ObjectInfo object, double heading) {
        double a = Math.toRadians(object.getDirection()) + heading;
        double d = object.getDistance();
        return new Point(d * Math.cos(a), d * Math.sin(a));
    }
}
