package home.alice.app;

import android.annotation.SuppressLint;
import android.app.KeyguardManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import org.json.JSONArray;
import org.json.JSONObject;
import org.vosk.Model;
import org.vosk.Recognizer;

/** Waits for "Alice" or "Hey Alice". The sound is only compared on this phone: it is never saved or sent anywhere. */
public final class WakeService extends Service {
    private static volatile WakeService live;
    static boolean running() { return live != null; }
    static final int RATE = 16000, CHUNK = 1600;   // a tenth of a second
    private static final String STOP = "stop", WORDS = "[\"alice\", \"hey alice\", \"hey\", \"police\", \"palace\", \"malice\", \"alas\", \"ellis\", \"office\", \"always\", \"alex\", \"else\", \"[unk]\"]";
    private volatile boolean alive;
    private Thread thread;
    private PowerManager.WakeLock lock;

    static void set(Context c, boolean on) {
        Intent i = new Intent(c, WakeService.class);
        if (on) c.startForegroundService(i); else c.stopService(i);
    }

    @Override public IBinder onBind(Intent i) { return null; }

    @Override public int onStartCommand(Intent intent, int flags, int id) {
        if (intent != null && STOP.equals(intent.getAction())) { Alice.get(this).saved.edit().putBoolean("wake", false).apply(); Alice a = Alice.get(this); if (live == this) live = null; stopSelf(); if (a.screen != null) a.screen.changed(); return START_NOT_STICKY; }
        try {
            if (Build.VERSION.SDK_INT >= 30) startForeground(1, note(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE); else startForeground(1, note());
        } catch (RuntimeException e) { stopSelf(); return START_NOT_STICKY; }   // only allowed while the app is open
        if (thread == null) {
            alive = true; live = this;
            lock = ((PowerManager) getSystemService(POWER_SERVICE)).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "alice:wake");
            lock.acquire();
            thread = new Thread(this::work, "wake word"); thread.start();
        }
        return START_NOT_STICKY;
    }

    @Override public void onDestroy() {
        alive = false; if (live == this) live = null;
        if (lock != null && lock.isHeld()) lock.release();
        super.onDestroy();
    }

    private Notification note() {
        NotificationManager m = (NotificationManager) getSystemService(NOTIFICATION_SERVICE);
        m.createNotificationChannel(new NotificationChannel("wake", "Listening for Alice", NotificationManager.IMPORTANCE_LOW));
        PendingIntent open = PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class), PendingIntent.FLAG_IMMUTABLE);
        PendingIntent stop = PendingIntent.getService(this, 1, new Intent(this, WakeService.class).setAction(STOP), PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Builder(this, "wake").setSmallIcon(R.drawable.note).setContentTitle("Listening for \"Alice\"").setContentText("Say \"Alice\", wait for the beep, then ask.")
            .setContentIntent(open).setOngoing(true).addAction(new Notification.Action.Builder(null, "Stop listening", stop).build()).build();
    }

    /** The speech files come from the PC the first time, over the encrypted link. */
    private File model() throws Exception {
        File to = new File(getFilesDir(), "speech"), done = new File(to, "ready-1");
        if (done.exists()) return to;
        String root = to.getCanonicalPath() + File.separator;
        File packed = new File(getCacheDir(), "speech.zip");
        Alice.get(this).fetchSpeech(packed);
        try (ZipInputStream zip = new ZipInputStream(new java.io.FileInputStream(packed))) {
            byte[] b = new byte[65536];
            for (ZipEntry e; (e = zip.getNextEntry()) != null; ) {
                File f = new File(to, e.getName().replace('\\', '/'));
                if (!f.getCanonicalPath().startsWith(root) && !e.isDirectory()) throw new IOException("bad file name");
                if (e.isDirectory()) { f.mkdirs(); continue; }
                f.getParentFile().mkdirs();
                try (OutputStream out = new FileOutputStream(f)) { for (int n; (n = zip.read(b)) > 0; ) out.write(b, 0, n); }
            }
        }
        packed.delete();
        if (!done.createNewFile()) throw new IOException("could not finish");
        return to;
    }

    @SuppressLint("MissingPermission")
    private void work() {
        Handler main = new Handler(Looper.getMainLooper());
        Alice alice = Alice.get(this);
        KeyguardManager guard = (KeyguardManager) getSystemService(KEYGUARD_SERVICE);
        AudioRecord mic = null;
        try (Model model = new Model(model().getPath()); Recognizer ears = new Recognizer(model, RATE, WORDS)) {
            ears.setWords(true);
            Gate gate = new Gate();
            short[] now = new short[CHUNK];
            int seen = 0;
            while (alive) {
                boolean may = alice.mode != OrbView.LISTENING && alice.paired() && (alice.saved.getBoolean("locked", true) || !guard.isKeyguardLocked());
                if (!may) {
                    if (mic != null) { mic.release(); mic = null; ears.reset(); gate.reset(); seen = 0; }
                    Thread.sleep(alice.mode == OrbView.LISTENING ? 60 : 500);
                    continue;
                }
                if (mic == null) {
                    mic = new AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, Math.max(CHUNK * 8, AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)));
                    if (mic.getState() == AudioRecord.STATE_INITIALIZED) mic.startRecording();
                    if (mic.getRecordingState() != AudioRecord.RECORDSTATE_RECORDING) { mic.release(); mic = null; Thread.sleep(3000); continue; }   // another app has it
                }
                int n = mic.read(now, 0, CHUNK);
                if (n < 0) { mic.release(); mic = null; Thread.sleep(1000); continue; }
                if (n == 0) continue;
                // Not while she says her own name.
                if (alice.mode == OrbView.SPEAKING && alice.answer.toLowerCase(java.util.Locale.ROOT).contains("alice")) { gate.reset(); ears.reset(); seen = 0; continue; }
                short[] sound = gate.pass(now, n);   // silence is not worth the battery
                if (sound == null) { if (gate.justClosed()) { ears.reset(); seen = 0; } continue; }
                boolean end = ears.acceptWaveForm(sound, sound.length);
                String heard = null;
                if (end) heard = ears.getResult();
                else if (ears.getPartialResult().contains("alice")) { if (++seen >= 3) heard = ears.getFinalResult(); } else seen = 0;
                if (heard == null) continue;
                seen = 0;
                if (sureness(heard) >= limit(alice.saved.getInt("sense", 1))) main.post(alice::wake);
                ears.reset();
            }
        } catch (InterruptedException ignored) {
        } catch (Exception | UnsatisfiedLinkError e) {
            main.post(() -> { alice.status = "The wake word stopped: " + e.getMessage(); if (alice.screen != null) alice.screen.changed(); stopSelf(); });
        } finally { if (mic != null) mic.release(); if (live == this) live = null; }
    }

    static double limit(int sense) { return sense == 0 ? 0.97 : sense == 2 ? 0.65 : 0.85; }

    /** How sure the recognizer is that it heard her name, from 0 to 1. */
    static double sureness(String json) {
        double best = 0;
        try {
            JSONArray words = new JSONObject(json).optJSONArray("result");
            for (int i = 0; words != null && i < words.length(); i++) {
                JSONObject w = words.getJSONObject(i);
                double seconds = w.optDouble("end") - w.optDouble("start");
                if (w.optString("word").equals("alice") && seconds >= 0.2 && seconds <= 1.2) best = Math.max(best, w.optDouble("conf", 0));
            }
        } catch (org.json.JSONException ignored) { }
        return best;
    }
}
