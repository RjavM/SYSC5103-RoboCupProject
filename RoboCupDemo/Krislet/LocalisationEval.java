//  File:        LocalisationEval.java
//  Author:      Aaron Bateni
//  Date:        December 10, 2026
//
//  javac -d build/eval LocalisationEval.java LivePositioning.java VisualInfo.java ObjectInfo.java
//  java -cp build/eval LocalisationEval [seeds] [poses]

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.function.ToDoubleFunction;

public class LocalisationEval {

    private static final double HALF_VIEW = 45.0;
    private static final double STEP_L = 0.01;

    private static final Map<String, double[]> LANDMARKS = new LinkedHashMap<>();

    private static final Set<String> BASE15 = Set.of(
            "g l", "g r", "f c", "f c t", "f c b",
            "f l t", "f l b", "f r t", "f r b",
            "f p l t", "f p l c", "f p l b", "f p r t", "f p r c", "f p r b");

    static {
        put("g l", -52.5, 0); put("g r", 52.5, 0);
        put("f c", 0, 0); put("f c t", 0, -34); put("f c b", 0, 34);
        put("f l t", -52.5, -34); put("f l b", -52.5, 34);
        put("f r t", 52.5, -34); put("f r b", 52.5, 34);
        put("f p l t", -36, -20.16); put("f p l c", -36, 0); put("f p l b", -36, 20.16);
        put("f p r t", 36, -20.16); put("f p r c", 36, 0); put("f p r b", 36, 20.16);
        put("f g l t", -52.5, -7.01); put("f g l b", -52.5, 7.01);
        put("f g r t", 52.5, -7.01); put("f g r b", 52.5, 7.01);
        for (String s : new String[] {"t", "b"}) {
            double y = s.equals("t") ? -39 : 39;
            put("f " + s + " 0", 0, y);
            for (int k = 10; k <= 50; k += 10) {
                put("f " + s + " l " + k, -k, y);
                put("f " + s + " r " + k, k, y);
            }
        }
        for (String s : new String[] {"l", "r"}) {
            double x = s.equals("l") ? -57.5 : 57.5;
            put("f " + s + " 0", x, 0);
            for (int k = 10; k <= 30; k += 10) {
                put("f " + s + " t " + k, x, -k);
                put("f " + s + " b " + k, x, k);
            }
        }
        if (LANDMARKS.size() != 55) throw new IllegalStateException("expected 55 landmarks");
    }

    private static void put(String name, double x, double y) {
        LANDMARKS.put(name, new double[] {x, y});
    }

    private record Obs(String name, double dist, int dir) {}

    private record Result(double noFix, double meanErr, double medianErr) {}

    public static void main(String[] args) throws Exception {
        int seeds = args.length > 0 ? Integer.parseInt(args[0]) : 30;
        int poses = args.length > 1 ? Integer.parseInt(args[1]) : 2000;

        List<Result> full = new ArrayList<>(), base = new ArrayList<>();
        for (int seed = 1; seed <= seeds; seed++) {
            Random rng = new Random(seed);
            double[] f = new double[poses], b = new double[poses];
            for (int i = 0; i < poses; i++) {
                double x = -52.5 + 105 * rng.nextDouble();
                double y = -34 + 68 * rng.nextDouble();
                double body = -180 + 360 * rng.nextDouble();
                List<Obs> seen = observe(x, y, body, rng);
                f[i] = error(see(seen, null), x, y);
                b[i] = error(see(seen, BASE15), x, y);
            }
            full.add(summarise(f));
            base.add(summarise(b));
        }

        System.out.printf(Locale.ROOT, "%d seeds (1..%d) x %d poses; mean over seeds [95%% CI]%n%n", seeds, seeds, poses);
        System.out.printf(Locale.ROOT, "%-16s %-26s %-26s %s%n", "metric",
                "current FLAGS table", "original 15 landmarks", "paired t-test (current - 15)");
        report("no fix (%)", full, base, Result::noFix, seeds);
        report("mean error (m)", full, base, Result::meanErr, seeds);
        report("median error (m)", full, base, Result::medianErr, seeds);
    }

    private static List<Obs> observe(double x, double y, double body, Random rng) {
        List<Obs> seen = new ArrayList<>();
        for (Map.Entry<String, double[]> e : LANDMARKS.entrySet()) {
            double fx = e.getValue()[0], fy = e.getValue()[1];
            double d = Math.hypot(fx - x, fy - y);
            double a = Math.toDegrees(Math.atan2(fy - y, fx - x)) - body;
            a = ((a + 180) % 360 + 360) % 360 - 180;
            if (Math.abs(a) <= HALF_VIEW && d > 0.1) {
                double qd = quantize(Math.exp(quantize(Math.log(d), STEP_L)), 0.1);
                seen.add(new Obs(e.getKey(), qd, (int) Math.round(a)));
            }
        }
        Collections.shuffle(seen, rng);
        return seen;
    }

    private static String see(List<Obs> seen, Set<String> keep) {
        StringBuilder sb = new StringBuilder("(see 0");
        for (Obs o : seen) {
            if (keep != null && !keep.contains(o.name())) continue;
            sb.append(String.format(Locale.ROOT, " ((%s) %.1f %d)", o.name(), o.dist(), o.dir()));
        }
        return sb.append(")").toString();
    }

    private static double error(String msg, double x, double y) throws Exception {
        VisualInfo info = new VisualInfo(msg);
        info.parse();
        LivePositioning.PlayerPosition p = LivePositioning.findPlayerCoordinates(info);
        if (p == null) return Double.NaN;
        return Math.hypot(p.getPosition().x() - x, p.getPosition().y() - y);
    }

    private static double quantize(double v, double step) {
        return Math.ceil(v / step - 0.5) * step;
    }

    private static Result summarise(double[] errs) {
        double[] ok = Arrays.stream(errs).filter(e -> !Double.isNaN(e)).sorted().toArray();
        double noFix = 100.0 * (errs.length - ok.length) / errs.length;
        double mean = Arrays.stream(ok).average().orElse(Double.NaN);
        double median = ok.length == 0 ? Double.NaN : ok[ok.length / 2];
        return new Result(noFix, mean, median);
    }

    private static void report(String label, List<Result> a, List<Result> b, ToDoubleFunction<Result> f, int n) {
        double[] va = a.stream().mapToDouble(f).toArray();
        double[] vb = b.stream().mapToDouble(f).toArray();
        double[] diff = new double[n];
        for (int i = 0; i < n; i++) diff[i] = va[i] - vb[i];
        double md = mean(diff);
        double t = md / (sd(diff) / Math.sqrt(n));
        double p = pValue(t, n - 1);
        System.out.printf(Locale.ROOT, "%-16s %-26s %-26s diff %+.3f, t(%d) = %.2f, p = %s%n",
                label, ci(va), ci(vb), md, n - 1, t, p < 1e-4 ? "< 0.0001" : String.format(Locale.ROOT, "%.4f", p));
    }

    private static double mean(double[] v) {
        return Arrays.stream(v).average().orElse(Double.NaN);
    }

    private static double sd(double[] v) {
        double m = mean(v), s = 0;
        for (double x : v) s += (x - m) * (x - m);
        return Math.sqrt(s / (v.length - 1));
    }

    private static String ci(double[] v) {
        int n = v.length;
        double m = mean(v), h = tCritical(n - 1) * sd(v) / Math.sqrt(n);
        return String.format(Locale.ROOT, "%.3f [%.3f, %.3f]", m, m - h, m + h);
    }

    private static double tCritical(int df) {
        double lo = 0, hi = 50;
        for (int i = 0; i < 200; i++) {
            double mid = (lo + hi) / 2;
            if (pValue(mid, df) > 0.05) lo = mid; else hi = mid;
        }
        return (lo + hi) / 2;
    }

    private static double pValue(double t, int df) {
        if (Double.isNaN(t)) return Double.NaN;
        if (Double.isInfinite(t)) return 0;
        return incBeta(df / (df + t * t), df / 2.0, 0.5);
    }

    private static double incBeta(double x, double a, double b) {
        if (x <= 0) return 0;
        if (x >= 1) return 1;
        double bt = Math.exp(logGamma(a + b) - logGamma(a) - logGamma(b) + a * Math.log(x) + b * Math.log(1 - x));
        if (x < (a + 1) / (a + b + 2)) return bt * betaCf(x, a, b) / a;
        return 1 - bt * betaCf(1 - x, b, a) / b;
    }

    private static double betaCf(double x, double a, double b) {
        double qab = a + b, qap = a + 1, qam = a - 1, c = 1, d = 1 - qab * x / qap;
        if (Math.abs(d) < 1e-300) d = 1e-300;
        d = 1 / d;
        double h = d;
        for (int m = 1; m <= 300; m++) {
            int m2 = 2 * m;
            double aa = m * (b - m) * x / ((qam + m2) * (a + m2));
            d = 1 + aa * d; if (Math.abs(d) < 1e-300) d = 1e-300;
            c = 1 + aa / c; if (Math.abs(c) < 1e-300) c = 1e-300;
            d = 1 / d; h *= d * c;
            aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2));
            d = 1 + aa * d; if (Math.abs(d) < 1e-300) d = 1e-300;
            c = 1 + aa / c; if (Math.abs(c) < 1e-300) c = 1e-300;
            d = 1 / d;
            double del = d * c;
            h *= del;
            if (Math.abs(del - 1) < 1e-12) break;
        }
        return h;
    }

    private static double logGamma(double x) {
        double[] c = {76.18009172947146, -86.50532032941677, 24.01409824083091,
                -1.231739572450155, 0.1208650973866179e-2, -0.5395239384953e-5};
        double y = x, tmp = x + 5.5;
        tmp -= (x + 0.5) * Math.log(tmp);
        double ser = 1.000000000190015;
        for (double ci : c) ser += ci / ++y;
        return -tmp + Math.log(2.5066282746310005 * ser / x);
    }
}
