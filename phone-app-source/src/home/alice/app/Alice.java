package home.alice.app;

import android.Manifest;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.ToneGenerator;
import android.media.AudioManager;
import android.net.ConnectivityManager;
import android.net.LinkAddress;
import android.net.LinkProperties;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.speech.RecognitionListener;
import android.speech.RecognizerIntent;
import android.speech.SpeechRecognizer;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.util.Base64;
import java.io.File;
import java.io.FileOutputStream;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.json.JSONArray;
import org.json.JSONObject;

/** The conversation itself. It lives outside the screen, so the wake word also works while the app is not open. Main thread only. */
final class Alice implements RecognitionListener {
    /** Whoever shows the conversation. */
    interface Screen { void changed(); void level(float rms); void askForContacts(); }

    private static Alice one;
    static Alice get(Context c) { if (one == null) one = new Alice(c.getApplicationContext()); return one; }

    final SharedPreferences saved;
    final Actions actions;
    final Chats chats;
    volatile int mode = OrbView.IDLE;
    volatile String answer = "Hi, I'm Alice. What can I do for you?";
    String said = "", status = "";
    Screen screen;   // null while the app is not on screen
    private final Context app;
    private final Handler main = new Handler(Looper.getMainLooper());
    private Link link;
    private SpeechRecognizer ear;
    private MediaPlayer player;
    private TextToSpeech voice;
    private boolean voiceReady;
    private String session = "", waitingAction, waitingTarget;
    private String chatId;              // the chat that is going on
    private long chatAt;                // when it was last used
    private boolean chosen, viewing;    // it is an old one the user went back to; its page is open
    private List<Chats.Said> bring;     // it came from the PC and isn't kept on this phone yet
    private volatile int turn;   // answers to a question that was cut off are ignored

    private Alice(Context c) {
        app = c;
        saved = c.getSharedPreferences("alice", Context.MODE_PRIVATE);
        actions = new Actions(c);
        chats = new Chats(new File(c.getFilesDir(), "chats.txt"));
        chatId = chats.current(System.currentTimeMillis()); chatAt = System.currentTimeMillis();
        voice = new TextToSpeech(c, ok -> { voiceReady = ok == TextToSpeech.SUCCESS; if (voiceReady) voice.setLanguage(Locale.UK); });
        voice.setOnUtteranceProgressListener(new UtteranceProgressListener() {
            @Override public void onStart(String id) { }
            @Override public void onDone(String id) { main.post(() -> { if (id.equals("" + turn)) setMode(OrbView.IDLE); }); }
            @Override public void onError(String id) { onDone(id); }
        });
        String key = saved.getString("key", null);
        if (key != null) link = new Link(Base64.decode(key, Base64.NO_WRAP), Link.PORT);
    }

    boolean paired() { return link != null; }

    private void show(String s, String a) { if (s != null) said = s; if (a != null) answer = a; if (screen != null) screen.changed(); }
    private void setMode(int m) { mode = m; if (screen != null) screen.changed(); }

    // ---- Connecting to the PC ----
    /** Tries a code. Not on the main thread. Returns null if it worked, or what went wrong. */
    String pair(String code) {
        try {
            byte[] key = Link.makeKey(code);
            Link l = new Link(key, Link.PORT);
            String host = l.find(everyone());
            if (host == null) return "I couldn't find your PC. Check the code, that Alice is running on the PC, and that both are on the same Wi-Fi.";
            String s = new JSONObject(l.send(host, hello(), 8000)).optString("session");
            saved.edit().putString("key", Base64.encodeToString(key, Base64.NO_WRAP)).putString("host", host).apply();
            main.post(() -> { link = l; session = s; status = "Connected to your PC"; if (screen != null) screen.changed(); });
            return null;
        } catch (Exception e) { return "That didn't work: " + e.getMessage(); }
    }
    /** Fetches the speech files for the wake word from the PC. Not on the main thread. */
    void fetchSpeech(File to) throws Exception {
        String key = saved.getString("key", null), host = saved.getString("host", "");
        if (key == null) throw new java.io.IOException("connect to your PC first");
        Link l = new Link(Base64.decode(key, Base64.NO_WRAP), Link.PORT);   // its own link, so cancelling a question does not stop this
        java.security.MessageDigest sum = java.security.MessageDigest.getInstance("SHA-256");
        try (FileOutputStream out = new FileOutputStream(to)) {
            long at = 0, size = -1;
            int tries = 0;
            while (size < 0 || at < size) {
                JSONObject r;
                try { r = new JSONObject(l.send(host, new JSONObject().put("type", "speech").put("from", at).toString(), 20000)); }
                catch (java.io.IOException e) {
                    if (++tries > 5) throw new java.io.IOException("I can't reach your PC to get my speech files");
                    Thread.sleep(1000);
                    String found = l.find(everyone()); if (found != null) host = found;
                    continue;
                }
                if (!r.optString("error").isEmpty()) throw new java.io.IOException("your PC doesn't have my speech files");
                byte[] piece = Base64.decode(r.getString("data"), Base64.DEFAULT);
                size = r.getLong("size");
                if (piece.length == 0 || size > 200000000L) throw new java.io.IOException("the speech files didn't arrive properly");
                out.write(piece); sum.update(piece); at += piece.length; tries = 0;
                String now = "Getting my speech files from your PC: " + at * 100 / size + "%";
                main.post(() -> { status = now; if (screen != null) screen.changed(); });
            }
        }
        StringBuilder hex = new StringBuilder();
        for (byte b : sum.digest()) hex.append(String.format(Locale.ROOT, "%02x", b));
        if (!hex.toString().equals(Speech.SHA256)) throw new java.io.IOException("the speech files didn't arrive properly");
        main.post(() -> { status = "Ready. Say \"Alice\" and wait for the beep."; if (screen != null) screen.changed(); });
    }
    void unpair() { quiet(); saved.edit().remove("key").remove("host").remove("away").apply(); link = null; session = ""; status = ""; said = ""; }
    private static String hello() throws org.json.JSONException { return new JSONObject().put("type", "hello").put("name", Build.MODEL).toString(); }

    // ---- Talking to her ----
    /** Stops whatever is going on: listening, waiting for an answer, or her voice. */
    void quiet() {
        turn++;
        if (ear != null) { ear.destroy(); ear = null; }
        if (link != null) link.cancel();
        if (player != null) { player.release(); player = null; }
        voice.stop();
        setMode(OrbView.IDLE);
    }

    void tap() {
        int was = mode;
        quiet();
        if (was == OrbView.LISTENING || was == OrbView.THINKING) { show("", "Okay."); return; }
        listen();
    }

    /** Somebody said her name. */
    void wake() { if (link == null || mode == OrbView.LISTENING) return; quiet(); listen(); }

    void listen() {
        if (!SpeechRecognizer.isRecognitionAvailable(app)) { show("", "This phone has no speech recognition switched on, but you can type to me."); return; }
        show("", "Listening..."); setMode(OrbView.LISTENING);
        int mine = turn;
        // The wake word has to let go of the microphone first.
        main.postDelayed(() -> { if (mine == turn && mode == OrbView.LISTENING) startEar(); }, WakeService.running() ? 260 : 0);
    }

    private void startEar() {
        if (WakeService.running() && screen == null) try { ToneGenerator t = new ToneGenerator(AudioManager.STREAM_MUSIC, 70); t.startTone(ToneGenerator.TONE_PROP_ACK, 120); main.postDelayed(t::release, 400); } catch (RuntimeException ignored) { }
        ear = SpeechRecognizer.createSpeechRecognizer(app);
        ear.setRecognitionListener(this);
        ear.startListening(new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-GB").putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true).putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, app.getPackageName()));
    }

    private static String best(Bundle b) { ArrayList<String> l = b == null ? null : b.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION); return l == null || l.isEmpty() ? "" : l.get(0).trim(); }
    private void endEar() { if (ear != null) { ear.destroy(); ear = null; } }
    @Override public void onResults(Bundle b) {
        if (mode != OrbView.LISTENING) return;
        String s = best(b); endEar();
        if (s.isEmpty()) { show(null, "I didn't catch that."); setMode(OrbView.IDLE); } else ask(s);
    }
    @Override public void onPartialResults(Bundle b) { String s = best(b); if (mode == OrbView.LISTENING && !s.isEmpty()) show(s, null); }
    @Override public void onError(int e) {
        if (mode != OrbView.LISTENING) return;
        endEar();
        show(null, e == SpeechRecognizer.ERROR_NO_MATCH || e == SpeechRecognizer.ERROR_SPEECH_TIMEOUT ? "I didn't catch that."
            : e == SpeechRecognizer.ERROR_NETWORK || e == SpeechRecognizer.ERROR_NETWORK_TIMEOUT ? "Your phone's speech recognition needs internet."
            : e == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ? "Your phone didn't let me use the microphone."
            : "Your phone's speech recognition stopped (" + e + "). Try again.");
        setMode(OrbView.IDLE);
    }
    @Override public void onRmsChanged(float rms) { if (screen != null) screen.level(rms); }
    @Override public void onReadyForSpeech(Bundle b) { }
    @Override public void onBeginningOfSpeech() { }
    @Override public void onBufferReceived(byte[] b) { }
    @Override public void onEndOfSpeech() { }
    @Override public void onEvent(int t, Bundle b) { }

    // ---- Which chat a question belongs to ----
    /** Goes back to an old chat: what is asked from now on belongs to it. fromPc: what was said in it, if it came from the PC. */
    void open(String id, List<Chats.Said> fromPc) { chatId = id; chatAt = System.currentTimeMillis(); chosen = viewing = true; bring = fromPc; }
    /** The page of the old chat was closed. The next question starts a new chat. */
    void leave() { if (viewing) { chatId = null; chosen = viewing = false; bring = null; } }
    String chatId() { return chatId; }
    List<Chats.Said> chat() { return bring != null ? bring : chatId == null ? new ArrayList<>() : chats.find(chatId); }
    private void settle() {
        long now = System.currentTimeMillis();
        if (chatId == null || !(viewing && screen != null) && now - chatAt > Chats.PAUSE) { chatId = "m" + now; chosen = viewing = false; bring = null; }
        chatAt = now;
        if (bring != null) { chats.take(chatId, bring); bring = null; }
    }
    private void keep(String question, String id, int kind) { chats.add(System.currentTimeMillis(), question, answer, id, kind); if (id.equals(chatId)) chatAt = System.currentTimeMillis(); if (screen != null) screen.changed(); }

    void ask(String question) {
        if (link == null) return;
        settle();
        String id = chatId; boolean old = chosen;
        List<String[]> earlier = Chats.earlier(chats.find(id), 20);
        status = ""; show(question, "..."); setMode(OrbView.THINKING);
        int mine = ++turn;
        Link l = link;
        new Thread(() -> {
            try {
                JSONObject q = new JSONObject().put("type", "ask").put("text", question).put("apps", new JSONArray(actions.appNames())).put("chat", id);
                if (old) { JSONArray e = new JSONArray(); for (String[] x : earlier) e.put(new JSONObject().put("q", x[0]).put("a", x[1])); q.put("earlier", e); }
                String host = where(l);
                if (mine != turn) return;
                JSONObject r = null;
                if (host != null) {
                    try { r = exchange(l, host, q); learn(r); }
                    catch (java.net.ConnectException | java.net.NoRouteToHostException e) { }   // the question never got there, so it is safe to ask somewhere else
                }
                if (r == null) r = direct(question, mine, old ? earlier : earlier.subList(Math.max(0, earlier.size() - 5), earlier.size()));
                if (r == null) return;
                JSONObject reply = r;
                main.post(() -> { if (mine == turn) { finish(reply); keep(question, id, !reply.optString("error").isEmpty() ? Chats.FAILED : reply.optBoolean("private") ? Chats.PRIVATE : Chats.NORMAL); } });
            } catch (Exception e) {
                String why = e instanceof SecurityException ? "Your PC doesn't accept this phone any more. Disconnect below and use a new code." : e instanceof java.net.SocketTimeoutException ? "Your PC took too long to answer." : e.getMessage();
                main.post(() -> { if (mine == turn) { problem(why == null ? "The connection to your PC dropped." : why); keep(question, id, Chats.FAILED); } });
            }
        }).start();
    }

    /** The address where the PC answers now, at home or from outside, or null. Not on the main thread. */
    private String where(Link l) {
        String away = saved.getString("away", ""), home = saved.getString("host", "");
        List<InetAddress> wifi = everyone();
        List<String> hosts = new ArrayList<>();
        if (!home.isEmpty() && !wifi.isEmpty()) hosts.add(home);
        if (!away.isEmpty() && privateNetwork()) hosts.add(away);
        String host = l.reach(hosts, wifi);
        if (host != null && !host.equals(away) && !host.equals(home)) saved.edit().putString("host", host).apply();
        return host;
    }

    /** The chats that Alice keeps on the PC, the newest first. One is only kept here too once the user carries on with it. Not on the main thread. */
    List<List<Chats.Said>> pcChats() throws Exception {
        String key = saved.getString("key", null);
        if (key == null) throw new java.io.IOException("Connect to your PC first.");
        Link l = new Link(Base64.decode(key, Base64.NO_WRAP), Link.PORT);   // its own link, so a question can go on meanwhile
        String host = where(l);
        if (host == null) throw new java.io.IOException("I can't reach your PC right now. Chats from this phone still work.");
        JSONArray a = new JSONObject(l.send(host, new JSONObject().put("type", "chats").put("grouped", true).toString(), 15000)).optJSONArray("groups");
        if (a == null) throw new java.io.IOException("Your PC couldn't give me its chats.");
        List<List<Chats.Said>> all = new ArrayList<>();
        for (int i = 0; i < a.length(); i++) {
            JSONObject g = a.getJSONObject(i); JSONArray said = g.getJSONArray("said");
            List<Chats.Said> chat = new ArrayList<>();
            for (int k = 0; k < said.length(); k++) { JSONArray s = said.getJSONArray(k); chat.add(new Chats.Said(s.getLong(0), s.getString(1), s.getString(2), g.getString("id"), Chats.NORMAL)); }
            if (!chat.isEmpty()) all.add(chat);
        }
        return all;
    }

    /** Asks Claude without the PC, with the user's own prepaid credit. Null if the question was cut off meanwhile. */
    private JSONObject direct(String question, int mine, List<String[]> earlier) throws Exception {
        String key = Safe.get(saved);
        if (key == null) throw new java.io.IOException("I can't reach your PC. Check that it's on and Alice is running, and that your phone is on your home Wi-Fi or has Tailscale on.");
        if (mine != turn) return null;
        Brain b = new Brain(key, Brain.HOME);
        String now = new java.text.SimpleDateFormat("EEEE d MMMM yyyy, HH:mm", Locale.UK).format(new java.util.Date()) + " (" + java.util.TimeZone.getDefault().getID() + ")";
        try { return b.ask(question, now, String.join("; ", actions.appNames()), earlier); }
        finally {
            long used = b.cost;
            if (used > 0) main.post(() -> { spend(used); status = "Your PC is off, so that used about " + cents(used) + " of your Claude credit."; if (screen != null) screen.changed(); });
        }
    }
    private static String month() { return new java.text.SimpleDateFormat("yyyy-MM", Locale.ROOT).format(new java.util.Date()); }
    private void spend(long used) { saved.edit().putLong("spent", (saved.getString("month", "").equals(month()) ? saved.getLong("spent", 0) : 0) + used).putString("month", month()).apply(); }
    static String cents(long millionths) { return String.format(Locale.ROOT, millionths < 1000000 ? "%.1f cents" : "$%2$.2f", millionths / 10000.0, millionths / 1000000.0); }
    /** What the phone has used of the credit this month, going by the published prices. */
    String spentText() { return cents(saved.getString("month", "").equals(month()) ? saved.getLong("spent", 0) : 0); }
    /** Keeps the address at which the PC can be reached from outside. */
    private void learn(JSONObject r) { String a = r.optString("away"); if (!a.isEmpty() && !a.equals(saved.getString("away", ""))) saved.edit().putString("away", a).apply(); }

    /** One question and its answer. If Alice was restarted on the PC, this first picks up the new session. */
    private JSONObject exchange(Link l, String host, JSONObject q) throws Exception {
        if (host.isEmpty()) throw new java.net.UnknownHostException();
        if (session.isEmpty()) { JSONObject h = new JSONObject(l.send(host, hello(), 5000)); learn(h); session = h.optString("session"); }
        for (int i = 0; ; i++) {
            q.put("session", session).put("n", System.currentTimeMillis());
            JSONObject r = new JSONObject(l.send(host, q.toString(), 90000));
            if (r.optString("error").equals("session") && i == 0) { session = r.optString("session"); continue; }
            return r;
        }
    }

    /** Shows what went wrong, and says it if nobody is looking at the app. */
    private void problem(String why) { show(null, why); if (screen == null) speak(why, ""); else setMode(OrbView.IDLE); }

    private void finish(JSONObject r) {
        String error = r.optString("error");
        if (!error.isEmpty()) { problem(error.equals("busy") ? "I'm still busy with your last question." : "Something went wrong between your phone and PC. Try again."); return; }
        String say = r.optString("say"), wrong = null;
        JSONArray steps = r.optJSONArray("phone");
        for (int i = 0; steps != null && i < Math.min(6, steps.length()); i++) {
            JSONObject s = steps.optJSONObject(i);
            String p = s == null ? null : act(s.optString("action"), s.optString("target"), screen != null);
            if (p != null) wrong = wrong == null ? p : wrong + " " + p;
        }
        show(null, wrong == null ? say : wrong);
        String spoken = answer, from = r.optString("sources");
        if (wrong == null && !from.isEmpty()) show(null, say + "\n\nFrom " + from);   // shown, not read aloud
        speak(spoken, wrong == null ? r.optString("audio") : "");
    }

    private String act(String action, String target, boolean askForContacts) {
        try { return actions.run(action, target, askForContacts, screen != null); }
        catch (Actions.NeedsContacts e) { waitingAction = action; waitingTarget = target; if (screen != null) screen.askForContacts(); return null; }
    }
    void contactsAnswered() {
        if (waitingAction == null) return;
        String a = waitingAction, t = waitingTarget; waitingAction = null;
        String p = act(a, t, false); if (p != null) show(null, p);
    }

    private void speak(String say, String audio) {
        setMode(OrbView.SPEAKING);
        int mine = turn;
        if (!audio.isEmpty()) {
            try {
                File f = new File(app.getCacheDir(), "answer.wav");
                try (FileOutputStream out = new FileOutputStream(f)) { out.write(Base64.decode(audio, Base64.DEFAULT)); }
                MediaPlayer p = player = new MediaPlayer();
                p.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANT).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build());
                p.setDataSource(f.getPath());
                p.setOnCompletionListener(x -> { x.release(); if (player == x) player = null; if (mine == turn) setMode(OrbView.IDLE); });
                p.prepare(); p.start();
                return;
            } catch (Exception e) { if (player != null) { player.release(); player = null; } }
        }
        if (!voiceReady || say.isEmpty() || voice.speak(say, TextToSpeech.QUEUE_FLUSH, null, "" + turn) != TextToSpeech.SUCCESS) setMode(OrbView.IDLE);
    }

    boolean mayListen() { return app.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED; }

    /** Whether a private network such as Tailscale is on. */
    private boolean privateNetwork() {
        ConnectivityManager cm = (ConnectivityManager) app.getSystemService(Context.CONNECTIVITY_SERVICE);
        for (Network n : cm.getAllNetworks()) { NetworkCapabilities c = cm.getNetworkCapabilities(n); if (c != null && c.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return true; }
        return false;
    }

    /** The broadcast addresses of the Wi-Fi network, to ask where the PC is. */
    private List<InetAddress> everyone() {
        List<InetAddress> all = new ArrayList<>();
        ConnectivityManager cm = (ConnectivityManager) app.getSystemService(Context.CONNECTIVITY_SERVICE);
        for (Network n : cm.getAllNetworks()) {
            NetworkCapabilities c = cm.getNetworkCapabilities(n);
            LinkProperties p = cm.getLinkProperties(n);
            if (c == null || p == null || !(c.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) || c.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET))) continue;
            for (LinkAddress a : p.getLinkAddresses()) {
                if (!(a.getAddress() instanceof Inet4Address)) continue;
                byte[] b = a.getAddress().getAddress();
                for (int i = a.getPrefixLength(); i < 32; i++) b[i / 8] |= (byte) (128 >> (i % 8));
                try { all.add(InetAddress.getByAddress(b)); } catch (java.net.UnknownHostException ignored) { }
            }
        }
        return all;
    }
}
