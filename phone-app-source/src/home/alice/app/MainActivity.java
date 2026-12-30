package home.alice.app;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Insets;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.InputFilter;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowManager;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Switch;
import android.widget.TextView;

/** The screen. The conversation itself is in Alice, so it goes on when this is closed. */
public final class MainActivity extends Activity implements Alice.Screen {
    private static final int MIC = 1, CONTACTS = 2, WAKE = 3;
    private Alice alice;
    private OrbView orb;
    private TextView status, said, answer;
    private EditText typed;
    private Switch wake;
    private Object back;     // what the phone's back button does now, on Android 13 and later
    private Runnable goBack; // the same, or null on the main screen
    // The page of an old chat, or null on other pages.
    private ScrollView optionsScroll;   // null when the options are not open
    private LinearLayout chatList;
    private ScrollView chatScroll;
    private Button chatTalk;
    private TextView chatNote;
    private String chatOpen, chatDrawn, chatFirst;
    private java.util.List<Chats.Said> chatFromPc;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        alice = Alice.get(this);
        alice.leave();   // the page of an old chat does not come back by itself
        if (alice.paired()) showMain(); else showPairing();
    }
    @Override protected void onStart() {
        super.onStart();
        alice.screen = this;
        if (chatList != null && !chatOpen.equals(alice.chatId())) alice.open(chatOpen, alice.chats.find(chatOpen).isEmpty() ? chatFromPc : null);   // she was asked something else while the app was closed
        if (alice.paired() && alice.saved.getBoolean("wake", false) && alice.mayListen() && !WakeService.running()) WakeService.set(this, true);
        if (optionsScroll != null) options();   // back from the phone's own settings: show what is allowed now
        changed();
    }
    @Override protected void onStop() {
        if (alice.screen == this) alice.screen = null;
        // Without the wake word she only listens while the app is open.
        if (alice.mode == OrbView.LISTENING && !WakeService.running()) alice.quiet();
        super.onStop();
    }

    // ---- What Alice tells the screen ----
    @Override public void changed() {
        if (chatList != null) { drawChat(); return; }
        if (orb == null && goBack != null && alice.paired() && alice.mode == OrbView.LISTENING) { showMain(); return; }   // somebody said her name while looking at old chats
        if (orb == null) return;
        orb.setMode(alice.mode); status.setText(alice.status); said.setText(alice.said);
        if (!alice.answer.contentEquals(answer.getText())) answer.setText(alice.answer);
        wake.setChecked(alice.saved.getBoolean("wake", false));
        keepOn();
    }
    private void keepOn() { if (alice.mode == OrbView.IDLE) getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); else getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); }
    @Override public void level(float rms) { if (orb != null) orb.setLevel(rms); }
    @Override public void askForContacts() { requestPermissions(new String[] { Manifest.permission.READ_CONTACTS }, CONTACTS); }

    // ---- Building blocks ----
    private int dp(float n) { return Math.round(n * getResources().getDisplayMetrics().density); }

    private TextView text(String s, float size, int color) {
        TextView t = new TextView(this);
        t.setText(s); t.setTextSize(size); t.setTextColor(color); t.setGravity(Gravity.CENTER); t.setPadding(0, dp(6), 0, dp(6));
        return t;
    }

    private Button button(String s) {
        Button b = new Button(this);
        GradientDrawable d = new GradientDrawable(); d.setColor(0xFFB32020); d.setCornerRadius(dp(12));
        b.setText(s); b.setTextColor(Color.WHITE); b.setAllCaps(false); b.setTextSize(16); b.setBackground(d); b.setMinHeight(dp(48)); b.setPadding(dp(18), 0, dp(18), 0);
        return b;
    }

    private EditText field(String hint) {
        EditText e = new EditText(this);
        GradientDrawable d = new GradientDrawable(); d.setColor(0xFF2A0A0B); d.setCornerRadius(dp(12)); d.setStroke(dp(1), 0x55FF3B3B);
        e.setHint(hint); e.setHintTextColor(0xFFD99C96); e.setTextColor(Color.WHITE); e.setBackground(d); e.setPadding(dp(14), dp(12), dp(14), dp(12)); e.setMinHeight(dp(48));
        return e;
    }

    private LinearLayout page() {
        LinearLayout page = new LinearLayout(this);
        page.setOrientation(LinearLayout.VERTICAL);
        page.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, new int[] { 0xFF3D0C0E, 0xFF150506 }));
        page.setOnApplyWindowInsetsListener((v, in) -> {
            int l = dp(20), t = dp(12), r = dp(20), b = dp(12);
            if (Build.VERSION.SDK_INT >= 30) {
                Insets i = in.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                l += i.left; t += i.top; r += i.right; b += i.bottom;
            } else { t += in.getSystemWindowInsetTop(); b += in.getSystemWindowInsetBottom(); }
            v.setPadding(l, t, r, b);
            return in;
        });
        return page;
    }

    // ---- Screens ----
    private void showPairing() {
        onBack(null); optionsScroll = null; orb = null; chatList = null;
        LinearLayout page = page();
        page.setGravity(Gravity.CENTER);
        page.addView(text("Connect to your PC", 26, Color.WHITE));
        page.addView(text("On your PC, open Alice's dashboard, press Settings, then Phone, then Make a code. Your phone must be on the same Wi-Fi.", 16, 0xFFFFC2BA));
        EditText code = field("XXXX-XXXX-XXXX");
        code.setGravity(Gravity.CENTER); code.setTextSize(22); code.setSingleLine(true);
        code.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS | InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD);
        code.setFilters(new InputFilter[] { new InputFilter.AllCaps(), new InputFilter.LengthFilter(20) });
        LinearLayout.LayoutParams wide = new LinearLayout.LayoutParams(-1, -2); wide.setMargins(0, dp(18), 0, dp(12));
        page.addView(code, wide);
        Button go = button("Connect");
        page.addView(go, new LinearLayout.LayoutParams(-1, -2));
        TextView note = text("", 15, 0xFFFFC2BA);
        page.addView(note);
        go.setOnClickListener(v -> {
            String c = Link.clean(code.getText().toString());
            if (c.length() != 12) { note.setText("The code has 12 letters and numbers."); return; }
            go.setEnabled(false); note.setText("Looking for your PC...");
            new Thread(() -> {
                String wrong = alice.pair(c);
                runOnUiThread(() -> { if (wrong == null) { hideKeyboard(code); showMain(); } else { go.setEnabled(true); note.setText(wrong); } });
            }).start();
        });
        setContentView(page);
    }

    private void showMain() {
        onBack(null); optionsScroll = null; chatList = null;
        LinearLayout page = page();
        status = text("", 13, 0xFFD99C96);
        page.addView(status);
        orb = new OrbView(this);
        orb.setOnClickListener(v -> {
            if (alice.mode == OrbView.IDLE && !alice.mayListen()) requestPermissions(new String[] { Manifest.permission.RECORD_AUDIO }, MIC); else alice.tap();
        });
        page.addView(orb, new LinearLayout.LayoutParams(-1, 0, 5));
        LinearLayout words = new LinearLayout(this);
        words.setOrientation(LinearLayout.VERTICAL);
        said = text("", 15, 0xFFD99C96); answer = text("", 19, 0xFFFFF1EF);
        answer.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        words.addView(said); words.addView(answer);
        ScrollView scroll = new ScrollView(this); scroll.addView(words);
        page.addView(scroll, new LinearLayout.LayoutParams(-1, 0, 3));

        LinearLayout ears = new LinearLayout(this); ears.setGravity(Gravity.CENTER_VERTICAL);
        wake = new Switch(this);
        wake.setText("Listen for \"Alice\""); wake.setTextColor(0xFFFFF1EF); wake.setTextSize(16); wake.setMinHeight(dp(48));
        wake.setOnClickListener(v -> { if (wake.isChecked()) wakeOn(); else { alice.saved.edit().putBoolean("wake", false).apply(); WakeService.set(this, false); } });
        ears.addView(wake, new LinearLayout.LayoutParams(0, -2, 1));
        page.addView(ears);
        LinearLayout buttons = new LinearLayout(this);
        Button old = quietButton("Previous chats"), more = quietButton("Options");
        old.setOnClickListener(v -> { hideKeyboard(typed); showChats(null, ""); }); more.setOnClickListener(v -> { hideKeyboard(typed); options(); });
        buttons.addView(old, new LinearLayout.LayoutParams(0, -2, 1));
        LinearLayout.LayoutParams beside = new LinearLayout.LayoutParams(0, -2, 1); beside.setMargins(dp(8), 0, 0, 0);
        buttons.addView(more, beside);
        LinearLayout.LayoutParams above = new LinearLayout.LayoutParams(-1, -2); above.setMargins(0, dp(4), 0, dp(10));
        page.addView(buttons, above);

        LinearLayout row = new LinearLayout(this); row.setGravity(Gravity.CENTER_VERTICAL);
        typed = field("Or type here"); typed.setTextSize(16); typed.setSingleLine(true); typed.setImeOptions(EditorInfo.IME_ACTION_SEND);
        typed.setOnEditorActionListener((v, id, e) -> { sendTyped(); return true; });
        row.addView(typed, new LinearLayout.LayoutParams(0, -2, 1));
        Button send = button("Send"); send.setOnClickListener(v -> sendTyped());
        LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-2, -2); gap.setMargins(dp(8), 0, 0, 0);
        row.addView(send, gap);
        page.addView(row);
        setContentView(page);
        changed();
    }

    // ---- Previous chats ----
    private Button quietButton(String s) {
        Button b = button(s);
        GradientDrawable d = new GradientDrawable(); d.setColor(0xFF4A1416); d.setCornerRadius(dp(12)); d.setStroke(dp(1), 0x55FF3B3B);
        b.setBackground(d); b.setTextSize(15);
        return b;
    }

    /** Sets what the phone's own back button does. Null: the usual, leaving the app. */
    private void onBack(Runnable r) {
        goBack = r;
        if (Build.VERSION.SDK_INT < 33) return;
        android.window.OnBackInvokedDispatcher d = getOnBackInvokedDispatcher();
        if (back != null) d.unregisterOnBackInvokedCallback((android.window.OnBackInvokedCallback) back);
        back = null;
        if (r != null) { android.window.OnBackInvokedCallback c = r::run; d.registerOnBackInvokedCallback(android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT, c); back = c; }
    }
    @Override public void onBackPressed() { if (goBack != null) goBack.run(); else super.onBackPressed(); }

    private LinearLayout pageWithBack(String title, Runnable r) {
        optionsScroll = null; orb = null; chatList = null; onBack(r);
        LinearLayout page = page(), top = new LinearLayout(this);
        top.setGravity(Gravity.CENTER_VERTICAL);
        Button b = quietButton("Back"); b.setOnClickListener(v -> { hideKeyboard(v); r.run(); });
        TextView t = text(title, 20, Color.WHITE); t.setGravity(Gravity.START); t.setPadding(dp(14), 0, 0, 0);
        top.addView(b); top.addView(t, new LinearLayout.LayoutParams(0, -2, 1));
        page.addView(top);
        return page;
    }

    private static String when(long at) { return new java.text.SimpleDateFormat("EEE d MMM yyyy, HH:mm", java.util.Locale.UK).format(new java.util.Date(at)); }

    /** The list of old chats: those of this phone, or with pc those that came from the PC. */
    private void showChats(java.util.List<java.util.List<Chats.Said>> pc, String words) {
        java.util.List<java.util.List<Chats.Said>> all = pc != null ? pc : alice.chats.list();
        LinearLayout page = pageWithBack(pc != null ? "Chats on your PC" : "Previous chats", pc != null ? () -> showChats(null, "") : this::showMain);
        EditText find = field("Search your chats"); find.setTextSize(16); find.setSingleLine(true); find.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
        find.setOnEditorActionListener((v, id, e) -> { hideKeyboard(v); return true; });
        LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-1, -2); gap.setMargins(0, dp(12), 0, dp(6));
        page.addView(find, gap);
        LinearLayout list = new LinearLayout(this); list.setOrientation(LinearLayout.VERTICAL);
        ScrollView scroll = new ScrollView(this); scroll.addView(list);
        page.addView(scroll, new LinearLayout.LayoutParams(-1, 0, 1));
        find.setText(words); find.setSelection(words.length());
        fill(list, all, pc, words);
        find.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int a, int b, int c) { }
            @Override public void onTextChanged(CharSequence s, int a, int b, int c) { }
            @Override public void afterTextChanged(android.text.Editable s) { fill(list, all, pc, s.toString()); scroll.scrollTo(0, 0); }
        });
        if (pc == null) {
            LinearLayout row = new LinearLayout(this);
            Button older = quietButton("Chats on your PC"), clear = quietButton("Delete all");
            older.setOnClickListener(v -> {
                older.setEnabled(false); older.setText("Looking..."); hideKeyboard(v);
                new Thread(() -> {
                    java.util.List<java.util.List<Chats.Said>> got = null; String wrong = null;
                    try { got = alice.pcChats(); } catch (Exception e) { wrong = e.getMessage() == null ? "I couldn't get the chats from your PC." : e.getMessage(); }
                    java.util.List<java.util.List<Chats.Said>> found = got; String why = wrong;
                    runOnUiThread(() -> {
                        if (isFinishing() || !older.isAttachedToWindow()) return;   // already on another page
                        if (found != null) { showChats(found, ""); return; }
                        older.setEnabled(true); older.setText("Chats on your PC");
                        new AlertDialog.Builder(this).setMessage(why).setPositiveButton("OK", null).show();
                    });
                }).start();
            });
            clear.setEnabled(!all.isEmpty()); clear.setAlpha(all.isEmpty() ? 0.5f : 1);
            clear.setOnClickListener(v -> new AlertDialog.Builder(this).setMessage("Delete all chats kept on this phone? This can't be undone. Chats on your PC stay.")
                .setPositiveButton("Delete all", (x, w) -> { alice.chats.clear(); showChats(null, ""); }).setNegativeButton("Cancel", null).show());
            row.addView(older, new LinearLayout.LayoutParams(0, -2, 3));
            LinearLayout.LayoutParams beside = new LinearLayout.LayoutParams(0, -2, 2); beside.setMargins(dp(8), 0, 0, 0);
            row.addView(clear, beside);
            LinearLayout.LayoutParams above = new LinearLayout.LayoutParams(-1, -2); above.setMargins(0, dp(8), 0, 0);
            page.addView(row, above);
        }
        setContentView(page);
        find.clearFocus(); page.setFocusableInTouchMode(true); page.requestFocus();   // so the keyboard doesn't jump up
    }

    private void fill(LinearLayout list, java.util.List<java.util.List<Chats.Said>> all, java.util.List<java.util.List<Chats.Said>> pc, String words) {
        list.removeAllViews();
        java.util.List<java.util.List<Chats.Said>> found = words.trim().isEmpty() ? all : Chats.search(all, words);
        if (found.isEmpty()) list.addView(text(!words.trim().isEmpty() ? "Nothing found." : pc != null ? "No chats are saved on your PC." : "No chats yet. From now on, everything you ask me here is kept on this phone.", 16, 0xFFFFC2BA));
        for (java.util.List<Chats.Said> chat : found.subList(0, Math.min(100, found.size()))) {
            Chats.Said first = chat.get(0), last = chat.get(chat.size() - 1);
            LinearLayout card = new LinearLayout(this); card.setOrientation(LinearLayout.VERTICAL); card.setPadding(dp(14), dp(10), dp(14), dp(10));
            GradientDrawable d = new GradientDrawable(); d.setColor(0xFF2A0A0B); d.setCornerRadius(dp(12)); card.setBackground(d);
            TextView title = text(first.question, 16, 0xFFFFF1EF), under = text(last.at == 0 ? first.answer : when(last.at) + (chat.size() == 1 ? "" : "  -  " + chat.size() + " questions"), 13, 0xFFD99C96);
            for (TextView t : new TextView[] { title, under }) { t.setGravity(Gravity.START); t.setPadding(0, dp(2), 0, dp(2)); t.setMaxLines(t == title ? 2 : 1); t.setEllipsize(android.text.TextUtils.TruncateAt.END); card.addView(t); }
            card.setOnClickListener(v -> { hideKeyboard(v); showChat(chat, pc, words); });
            LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-1, -2); gap.setMargins(0, dp(4), 0, dp(4));
            list.addView(card, gap);
        }
        if (found.size() > 100) list.addView(text("These are the newest 100. Search to find older ones.", 14, 0xFFD99C96));
    }

    /** An old chat. While this page is open, everything asked belongs to that chat. */
    private void showChat(java.util.List<Chats.Said> chat, java.util.List<java.util.List<Chats.Said>> pc, String words) {
        long at = chat.get(chat.size() - 1).at;
        String id = Chats.idOf(chat);
        LinearLayout page = pageWithBack(at == 0 ? "Chat on your PC" : when(at), () -> { alice.quiet(); alice.leave(); if (pc == null) showChats(null, words); else reloadPc(pc, id, words); });
        if (pc == null) {
            Button del = quietButton("Delete");
            del.setOnClickListener(v -> new AlertDialog.Builder(this).setMessage("Delete this chat? This can't be undone.")
                .setPositiveButton("Delete", (x, w) -> { alice.quiet(); alice.leave(); alice.chats.delete(alice.chats.find(id)); showChats(null, words); }).setNegativeButton("Cancel", null).show());
            ((LinearLayout) page.getChildAt(0)).addView(del);
        }
        LinearLayout list = new LinearLayout(this); list.setOrientation(LinearLayout.VERTICAL); list.setPadding(0, dp(10), 0, 0);
        chatScroll = new ScrollView(this); chatScroll.addView(list);
        page.addView(chatScroll, new LinearLayout.LayoutParams(-1, 0, 1));
        chatNote = text("", 14, 0xFFFFC2BA); page.addView(chatNote);
        LinearLayout row = new LinearLayout(this); row.setGravity(Gravity.CENTER_VERTICAL);
        typed = field("Carry on with this chat"); typed.setTextSize(16); typed.setSingleLine(true); typed.setImeOptions(EditorInfo.IME_ACTION_SEND);
        typed.setFilters(new InputFilter[] { new InputFilter.LengthFilter(1000) });
        typed.setOnEditorActionListener((v, n, e) -> { sendTyped(); return true; });
        row.addView(typed, new LinearLayout.LayoutParams(0, -2, 1));
        Button send = button("Send"); send.setOnClickListener(v -> sendTyped());
        chatTalk = quietButton("Talk");
        chatTalk.setOnClickListener(v -> {
            hideKeyboard(v);
            if (alice.mode == OrbView.IDLE && !alice.mayListen()) requestPermissions(new String[] { Manifest.permission.RECORD_AUDIO }, MIC); else alice.tap();
        });
        for (Button b : new Button[] { send, chatTalk }) { LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-2, -2); gap.setMargins(dp(8), 0, 0, 0); row.addView(b, gap); }
        page.addView(row);
        alice.quiet(); alice.open(id, pc == null ? null : chat);
        chatList = list; chatOpen = id; chatFromPc = pc == null ? null : chat; chatDrawn = null; chatFirst = alice.answer;
        setContentView(page);
        page.setFocusableInTouchMode(true); page.requestFocus();   // so the keyboard doesn't jump up
        drawChat();
    }
    /** Back to the list from the PC, with what was just added to this chat. */
    private void reloadPc(java.util.List<java.util.List<Chats.Said>> pc, String id, String words) {
        java.util.List<Chats.Said> mine = alice.chats.find(id);
        java.util.ArrayList<java.util.List<Chats.Said>> next = new java.util.ArrayList<>(pc);
        for (int i = 0; i < next.size(); i++) if (Chats.idOf(next.get(i)).equals(id) && mine.size() > next.get(i).size()) { next.remove(i); next.add(0, mine); break; }
        showChats(next, words);
    }
    private void drawChat() {
        keepOn();
        boolean hearing = alice.mode == OrbView.LISTENING, busy = alice.mode == OrbView.THINKING;
        java.util.List<Chats.Said> chat = alice.chat();
        chatTalk.setText(hearing || busy ? "Stop" : "Talk");
        // Things that are not part of the chat, such as not having heard anything.
        boolean note = !hearing && !busy && !alice.answer.equals(chatFirst) && (chat.isEmpty() || !alice.answer.equals(chat.get(chat.size() - 1).answer));
        chatNote.setText(note ? alice.answer : alice.status); chatNote.setVisibility(chatNote.length() == 0 ? View.GONE : View.VISIBLE);
        String now = chat.size() + "|" + (hearing || busy ? alice.said : "") + "|" + hearing + busy;
        if (now.equals(chatDrawn)) return;
        chatDrawn = now; chatList.removeAllViews();
        for (Chats.Said s : chat) bubble(s.question, s.answer);
        if (hearing) bubble(alice.said.isEmpty() ? "Listening..." : alice.said, null); else if (busy) bubble(alice.said, "...");
        ScrollView s = chatScroll; LinearLayout l = chatList;
        s.post(() -> s.scrollTo(0, l.getHeight()));
    }
    private void bubble(String question, String answer) {
        TextView q = text(question, 16, 0xFFFFC2BA), a = answer == null ? null : text(answer, 17, 0xFFFFF1EF);
        GradientDrawable d = new GradientDrawable(); d.setColor(0xFF4A1416); d.setCornerRadius(dp(12)); q.setBackground(d);
        for (TextView t : new TextView[] { q, a }) { if (t == null) continue; t.setGravity(Gravity.START); t.setPadding(dp(14), dp(10), dp(14), dp(10)); t.setTextIsSelectable(true); chatList.addView(t); }
    }

    private void hideKeyboard(View v) { ((InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(v.getWindowToken(), 0); }

    private void sendTyped() {
        String s = typed.getText().toString().trim();
        if (s.isEmpty()) return;
        typed.setText(""); hideKeyboard(typed); alice.quiet(); alice.ask(s);
    }

    // ---- Wake word ----
    private void wakeOn() {
        wake.setChecked(false);   // until it really is on
        requestPermissions(Build.VERSION.SDK_INT >= 33 ? new String[] { Manifest.permission.RECORD_AUDIO, Manifest.permission.POST_NOTIFICATIONS } : new String[] { Manifest.permission.RECORD_AUDIO }, WAKE);
    }

    // ---- Options ----
    private void options() {
        int at = optionsScroll == null ? 0 : optionsScroll.getScrollY();   // drawn again after a change: stay at the same place
        int sense = alice.saved.getInt("sense", 1);
        boolean locked = alice.saved.getBoolean("locked", true), top = Settings.canDrawOverlays(this), power = ((PowerManager) getSystemService(POWER_SERVICE)).isIgnoringBatteryOptimizations(getPackageName()), key = alice.saved.contains("claude");
        LinearLayout page = pageWithBack("Options", this::showMain);
        LinearLayout list = new LinearLayout(this); list.setOrientation(LinearLayout.VERTICAL); list.setPadding(0, dp(6), 0, dp(12));

        heading(list, "LISTENING FOR \"ALICE\"");
        LinearLayout card = card(list, "How easily she wakes", "Pick Less if she wakes up by accident, More if she misses her name.");
        LinearLayout row = new LinearLayout(this);
        String[] names = { "Less", "Normal", "More" };
        for (int i = 0; i < 3; i++) {
            int n = i;
            Button b = i == sense ? button(names[i]) : quietButton(names[i]);
            b.setTextSize(15); b.setPadding(dp(4), 0, dp(4), 0); b.setSelected(i == sense);
            b.setOnClickListener(v -> { alice.saved.edit().putInt("sense", n).apply(); options(); });
            LinearLayout.LayoutParams each = new LinearLayout.LayoutParams(0, -2, 1); each.setMargins(i == 0 ? 0 : dp(8), dp(10), 0, 0);
            row.addView(b, each);
        }
        card.addView(row);
        Switch lock = new Switch(this); lock.setChecked(locked); lock.setMinHeight(dp(48)); lock.setContentDescription("Listen while the phone is locked");
        lock.setOnClickListener(v -> alice.saved.edit().putBoolean("locked", lock.isChecked()).apply());
        beside(list, "Listen while the phone is locked", "Anybody near your phone can then ask her things.", lock);

        heading(list, "PHONE PERMISSIONS");
        beside(list, "Open apps for you", "So she can do it while Alice isn't on screen.", permit(top, () -> page(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)));
        beside(list, "Keep listening for a long time", "Stops your phone from putting her to sleep to save battery.", permit(power, () -> page(power ? Settings.ACTION_APPLICATION_DETAILS_SETTINGS : Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)));

        heading(list, "YOUR PC");
        Button claude = quietButton(key ? "Change" : "Add key"); claude.setOnClickListener(v -> claudeKey());
        beside(list, "When your PC is off", key ? "She answers with your Claude credit. About " + alice.spentText() + " used this month." : "She can't answer yet. Add a Claude key to change that.", claude);
        Button off = quietButton("Disconnect");
        off.setOnClickListener(v -> new AlertDialog.Builder(this).setMessage("Disconnect this phone from your PC? You'll need a new code to connect again.")
            .setPositiveButton("Disconnect", (x, w) -> { WakeService.set(this, false); alice.saved.edit().putBoolean("wake", false).apply(); alice.unpair(); showPairing(); }).setNegativeButton("Cancel", null).show());
        beside(list, "Connected to your PC", "Disconnecting means you need a new code to connect again.", off);

        ScrollView scroll = new ScrollView(this); scroll.addView(list);
        page.addView(scroll, new LinearLayout.LayoutParams(-1, 0, 1));
        setContentView(page);
        optionsScroll = scroll;
        scroll.post(() -> scroll.scrollTo(0, at));
    }
    private void heading(LinearLayout list, String s) {
        TextView t = text(s, 12, 0xFFFF7A70); t.setGravity(Gravity.START); t.setLetterSpacing(0.08f); t.setPadding(dp(4), dp(16), 0, dp(4)); t.setAccessibilityHeading(true);
        list.addView(t);
    }
    private LinearLayout words(String title, String note) {
        LinearLayout box = new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL);
        TextView t = text(title, 16, 0xFFFFF1EF), n = text(note, 13, 0xFFE8B4AE);
        for (TextView v : new TextView[] { t, n }) { v.setGravity(Gravity.START); v.setPadding(0, dp(1), 0, dp(1)); box.addView(v); }
        return box;
    }
    private void frame(LinearLayout list, LinearLayout card) {
        GradientDrawable d = new GradientDrawable(); d.setColor(0xFF2A0A0B); d.setCornerRadius(dp(16)); d.setStroke(dp(1), 0x44FF3B3B);
        card.setBackground(d); card.setPadding(dp(16), dp(14), dp(16), dp(14));
        LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-1, -2); gap.setMargins(0, dp(4), 0, dp(6));
        list.addView(card, gap);
    }
    private LinearLayout card(LinearLayout list, String title, String note) { LinearLayout c = words(title, note); frame(list, c); return c; }
    /** A card with a switch or button on its right. */
    private void beside(LinearLayout list, String title, String note, View right) {
        LinearLayout c = new LinearLayout(this); c.setGravity(Gravity.CENTER_VERTICAL);
        c.addView(words(title, note), new LinearLayout.LayoutParams(0, -2, 1));
        LinearLayout.LayoutParams gap = new LinearLayout.LayoutParams(-2, -2); gap.setMargins(dp(12), 0, 0, 0);
        c.addView(right, gap); frame(list, c);
    }
    private Button permit(boolean allowed, Runnable open) { Button b = allowed ? quietButton("Allowed") : button("Allow"); b.setTextSize(15); b.setOnClickListener(v -> open.run()); return b; }
    /** Lets the user paste their own Claude key. It is checked, locked away on this phone, and never shown again. */
    private void claudeKey() {
        EditText key = field("Paste your key here");
        key.setSingleLine(true); key.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD); key.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO);
        TextView note = text("With a Claude key I can answer when your PC is off. It uses prepaid credit from your Claude Console account. The key stays locked on this phone.", 15, 0xFFFFC2BA);
        LinearLayout box = new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL); box.setPadding(dp(20), dp(8), dp(20), 0); box.setBackgroundColor(0xFF150506);
        box.addView(note); box.addView(key, new LinearLayout.LayoutParams(-1, -2));
        AlertDialog.Builder b = new AlertDialog.Builder(this).setTitle("Claude key").setView(box).setPositiveButton("Save", null).setNegativeButton("Cancel", null);
        if (alice.saved.contains("claude")) b.setNeutralButton("Remove the key", (d, w) -> { alice.saved.edit().remove("claude").apply(); options(); });
        AlertDialog d = b.create();
        d.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);   // keeps it out of screenshots
        d.show();
        Button save = d.getButton(AlertDialog.BUTTON_POSITIVE);
        save.setOnClickListener(v -> {
            String k = key.getText().toString().trim();
            if (!k.matches("sk-ant-[A-Za-z0-9_-]{20,200}")) { note.setText("That doesn't look like a Claude key. It starts with sk-ant-."); return; }
            save.setEnabled(false); note.setText("Checking...");
            new Thread(() -> {
                String wrong = null;
                try { new Brain(k, Brain.HOME).check(); Safe.put(alice.saved, k); } catch (Exception e) { wrong = e instanceof java.io.IOException ? e.getMessage() : "This phone couldn't lock the key away."; }
                String why = wrong;
                runOnUiThread(() -> {
                    if (isFinishing()) return;
                    if (why != null) { save.setEnabled(true); note.setText(why); return; }
                    ((android.content.ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE)).clearPrimaryClip();
                    d.dismiss(); options();
                });
            }).start();
        });
    }
    private void page(String action) { try { startActivity(new Intent(action, Uri.parse("package:" + getPackageName()))); } catch (RuntimeException e) { startActivity(new Intent(Settings.ACTION_SETTINGS)); } }

    @Override public void onRequestPermissionsResult(int code, String[] names, int[] results) {
        if (code == MIC) { if (alice.mayListen()) alice.listen(); else if (chatList != null) { chatNote.setText("Without the microphone you can still type to me."); chatNote.setVisibility(View.VISIBLE); } else answer.setText("Without the microphone you can still type to me."); }
        if (code == CONTACTS) alice.contactsAnswered();
        if (code == WAKE) {
            if (!alice.mayListen()) { answer.setText("I need the microphone to hear my name. You can allow it in your phone's settings, under Apps, Alice."); return; }
            alice.saved.edit().putBoolean("wake", true).apply(); WakeService.set(this, true); wake.setChecked(true);
            if (!Settings.canDrawOverlays(this)) new AlertDialog.Builder(this).setTitle("One more thing").setMessage("To open apps while Alice isn't on screen, your phone needs you to allow \"Appear on top\" for her. She can answer you without it.\n\nIf the switch is greyed out: open your phone's Settings, Apps, Alice, the three dots, Allow restricted settings.")
                .setPositiveButton("Open that setting", (d, w) -> page(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)).setNegativeButton("Not now", null).show();
        }
    }
}
