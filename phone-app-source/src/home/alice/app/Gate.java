package home.alice.app;

import java.util.Arrays;

/** Lets sound through only while something louder than the room is going on, including the moment just before it. Plain Java, so it can be tested on the PC. */
final class Gate {
    private static final int BEFORE = 5, AFTER = 9;   // tenths of a second
    private final short[][] kept = new short[BEFORE][];
    private double room = 200;
    private int left;
    private boolean closed;

    void reset() { left = 0; closed = false; Arrays.fill(kept, null); }
    /** True once after a stretch of sound has ended. */
    boolean justClosed() { boolean c = closed; closed = false; return c; }

    /** Returns what should be listened to now, or null for silence. */
    short[] pass(short[] sound, int length) {
        double sum = 0;
        for (int i = 0; i < length; i++) sum += (double) sound[i] * sound[i];
        double level = Math.sqrt(sum / length);
        boolean loud = level > Math.max(90, room * 1.7);
        // The room level drops quickly and rises slowly, so steady noise such as a fan is learned in some seconds.
        room = level < room ? room * 0.8 + level * 0.2 : room * 0.98 + Math.min(level, room * 3) * 0.02;
        if (room < 20) room = 20;
        short[] now = Arrays.copyOf(sound, length);
        if (!loud && left == 0) { System.arraycopy(kept, 1, kept, 0, BEFORE - 1); kept[BEFORE - 1] = now; return null; }
        boolean opening = left == 0;
        left = loud ? AFTER : left - 1;
        if (left == 0) closed = true;
        if (!opening) return now;
        int size = length;
        for (short[] k : kept) if (k != null) size += k.length;
        short[] all = new short[size];
        int at = 0;
        for (short[] k : kept) if (k != null) { System.arraycopy(k, 0, all, at, k.length); at += k.length; }
        System.arraycopy(now, 0, all, at, length);
        Arrays.fill(kept, null);
        return all;
    }
}
