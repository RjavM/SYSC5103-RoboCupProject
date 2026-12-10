//  Modified by: Aaron Bateni
//  Date:        December 9, 2026

import java.util.Map;

public class LivePositioning {
    // Fixed landmarks on the standard 105 x 68 m pitch. Negative Y is up.
    private static final Map<String, Point> FLAGS = Map.ofEntries(
            Map.entry("g l", new Point(-52.5, 0)),
            Map.entry("g r", new Point(52.5, 0)),
            Map.entry("f g l t", new Point(-52.5, -7.01)),
            Map.entry("f g l b", new Point(-52.5, 7.01)),
            Map.entry("f g r t", new Point(52.5, -7.01)),
            Map.entry("f g r b", new Point(52.5, 7.01)),
            Map.entry("f l 0", new Point(-57.5, 0)),
            Map.entry("f l t 10", new Point(-57.5, -10)),
            Map.entry("f l b 10", new Point(-57.5, 10)),
            Map.entry("f r 0", new Point(57.5, 0)),
            Map.entry("f r t 10", new Point(57.5, -10)),
            Map.entry("f r b 10", new Point(57.5, 10)),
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

    static PlayerPosition findPlayerCoordinates(VisualInfo info) {
        ObjectInfo flag1 = null;
        ObjectInfo flag2 = null;

        //Find any two flags with a distance
        for (ObjectInfo objectInfo: info.m_objects) {
            if ((objectInfo instanceof FlagInfo || objectInfo instanceof GoalInfo) && FLAGS.containsKey(objectInfo.m_flag_name)) {
                if (objectInfo.m_hasDistance) {
                    if (flag1 == null) {
                        flag1 = objectInfo;
                        //Ensure that the flag found is a different flag
                    } else if (!flag1.m_flag_name.equals(objectInfo.m_flag_name)) {
                        flag2 = objectInfo;
                        break;
                    }
                }
            }
        }

        //This means location is unknown, if this is the case search. Might change this to some invalid val like -999, -999
        if (flag1 == null || flag2 == null) {
            return null;
        }

        Point point1 = FLAGS.get(flag1.m_flag_name);
        Point point2 = FLAGS.get(flag2.m_flag_name);

        //Find the true angle of the line between the two flags
        double angleBetweenFlags = Math.atan2(point2.y() - point1.y(), point2.x() - point1.x());

        // Get the flag coords from the perspective of the player
        Point relativePoint1 = offset(flag1, 0);
        Point relativePoint2 = offset(flag2, 0);

        //Find the angle between the flags from the player's perspective
        double angleFromPlayerPov = Math.atan2(relativePoint2.y() - relativePoint1.y(), relativePoint2.x() - relativePoint1.x());

        // This determines the player heading. We needed to calculate because we dont know exactly where the player is looking
        double playerHeading = angleBetweenFlags - angleFromPlayerPov;

        //Find actual offset, now that we know which direction the player is heading
        Point offsetToFlag1 = offset(flag1, playerHeading);

        //Subtract the offset from the flag to find the correct position
        Point calculatedPosition = new Point(point1.x() - offsetToFlag1.x(), point1.y() - offsetToFlag1.y());

        return new PlayerPosition(calculatedPosition, playerHeading);

    }

    static Point findBallPosition(BallInfo ball, PlayerPosition playerPosition) {
        Point ballCoords = offset(ball, playerPosition.getHeading());
        return new Point(playerPosition.getPosition().x() + ballCoords.x(), playerPosition.getPosition().y() + ballCoords.y());
    }

    static Point findBallVelocity(BallInfo ball, PlayerPosition playerPosition, double speed, double speedDir) {
        double a = Math.toRadians(ball.getDirection()) + playerPosition.getHeading();
        double radial = ball.getDistChange();
        double tangential = Math.toRadians(ball.getDirChange()) * ball.getDistance();
        double s = Math.toRadians(speedDir) + playerPosition.getHeading();
        return new Point(radial * Math.cos(a) - tangential * Math.sin(a) + speed * Math.cos(s),
                radial * Math.sin(a) + tangential * Math.cos(a) + speed * Math.sin(s));
    }
}
