package home.alice.app;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.json.JSONException;
import org.json.JSONObject;

/** What was said before. Kept in the app's own private file on this phone, one line for each question. Plain Java, so it can be tested on the PC too. */
final class Chats {
    static final class Said {
        final long at; final String question, answer, chat; final int kind;   // at is 0 if the time is not known, chat is empty for those from before 1.5
        Said(long at, String question, String answer, String chat, int kind) { this.at = at; this.question = question; this.answer = answer; this.chat = chat; this.kind = kind; }
    }
    /** An ordinary answer; one about an email, which must never be sent back to the Claude that can do things; or one that went wrong. */
    static final int NORMAL = 0, PRIVATE = 1, FAILED = 2;
    /** Questions that came soon after each other belong to one chat. */
    static final long PAUSE = 10 * 60000;
    static final int KEEP = 3000;
    private final File file;
    private final ArrayList<Said> all = new ArrayList<>();

    Chats(File file) {
        this.file = file;
        if (!file.exists()) return;
        try {
            for (String line : new String(Files.readAllBytes(file.toPath()), StandardCharsets.UTF_8).split("\n")) {
                try { JSONObject o = new JSONObject(line); all.add(new Said(o.optLong("t"), o.optString("q"), o.optString("a"), o.optString("c"), o.optInt("k"))); }
                catch (JSONException | RuntimeException ignored) { }   // a line that was cut off, for example by an empty battery
            }
        } catch (IOException ignored) { }
        if (all.size() > KEEP + 500) { all.subList(0, all.size() - KEEP).clear(); save(); }
    }

    private static byte[] line(Said s) {
        try { return (new JSONObject().put("t", s.at).put("q", s.question).put("a", s.answer).put("c", s.chat).put("k", s.kind).toString() + "\n").getBytes(StandardCharsets.UTF_8); }
        catch (JSONException e) { return new byte[0]; }
    }
    private void save() {
        File next = new File(file.getPath() + ".new");
        try {
            try (FileOutputStream out = new FileOutputStream(next)) { for (Said s : all) out.write(line(s)); }
            Files.move(next.toPath(), file.toPath(), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException ignored) { }
    }

    void add(long at, String question, String answer, String chat, int kind) {
        Said s = new Said(at, question, answer, chat, kind);
        all.add(s);
        // The empty line first keeps this one whole if the last one was cut off.
        try (FileOutputStream out = new FileOutputStream(file, true)) { out.write('\n'); out.write(line(s)); } catch (IOException ignored) { }
    }

    /** All chats, the one used last first. */
    List<List<Said>> list() {
        java.util.LinkedHashMap<String, List<Said>> chats = new java.util.LinkedHashMap<>();
        Said last = null; String lastId = "";
        for (Said s : all) {
            String id = s.chat;
            if (id.isEmpty()) { if (last == null || Math.abs(s.at - last.at) > PAUSE) lastId = "m" + s.at; id = lastId; last = s; }   // before 1.5: by time
            List<Said> chat = chats.remove(id);   // and to the end again, as the newest
            if (chat == null) chat = new ArrayList<>();
            chat.add(s); chats.put(id, chat);
        }
        ArrayList<List<Said>> sorted = new ArrayList<>(chats.values());
        java.util.Collections.reverse(sorted);
        return sorted;
    }
    static String idOf(List<Said> chat) { for (Said s : chat) if (!s.chat.isEmpty()) return s.chat; return "m" + chat.get(0).at; }
    /** What was said in this chat, or nothing if it isn't here. */
    List<Said> find(String id) { for (List<Said> chat : list()) if (idOf(chat).equals(id)) return chat; return new ArrayList<>(); }
    /** Keeps a chat from the PC here too, in place of what this phone had of it. */
    void take(String id, List<Said> chat) {
        all.removeAll(find(id));
        for (Said s : chat) all.add(new Said(s.at, s.question, s.answer, id, s.kind));
        save();
    }
    /** The chat that is still going on, because its last question was only just asked, or null. */
    String current(long now) { return all.isEmpty() || now - all.get(all.size() - 1).at > PAUSE ? null : idOf(list().get(0)); }

    private static final java.util.regex.Pattern MAIL = java.util.regex.Pattern.compile("e-?mail|inbox|g-?mail|\\bmails?\\b", java.util.regex.Pattern.CASE_INSENSITIVE);
    /** The last questions and answers, for whoever answers the next one. What emails said is left out: other people wrote them. */
    static List<String[]> earlier(List<Said> chat, int most) {
        ArrayList<String[]> some = new ArrayList<>();
        int size = 0;
        for (int i = chat.size() - 1; i >= 0 && some.size() < most; i--) {
            Said s = chat.get(i);
            if (s.kind == FAILED || s.question.trim().isEmpty() || s.answer.trim().isEmpty()) continue;
            boolean mail = s.kind == PRIVATE || s.chat.isEmpty() && MAIL.matcher(s.question).find();   // before 1.5 these were not marked
            String a = mail ? "I told you about your emails." : s.answer;
            size += s.question.length() + a.length();
            if (size > 24000) break;
            some.add(0, new String[] { s.question, a });
        }
        return some;
    }
    void delete(List<Said> chat) { all.removeAll(chat); save(); }
    void clear() { all.clear(); save(); }

    /** The chats in which all these words were said. */
    static List<List<Said>> search(List<List<Said>> chats, String words) {
        String[] w = words.trim().toLowerCase(Locale.ROOT).split("\\s+");
        ArrayList<List<Said>> found = new ArrayList<>();
        for (List<Said> chat : chats) {
            StringBuilder b = new StringBuilder();
            for (Said s : chat) b.append(s.question).append('\n').append(s.answer).append('\n');
            String text = b.toString().toLowerCase(Locale.ROOT);
            boolean good = true;
            for (String x : w) good &= text.contains(x);
            if (good) found.add(chat);
        }
        return found;
    }
}
