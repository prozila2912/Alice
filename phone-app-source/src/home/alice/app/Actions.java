package home.alice.app;

import android.Manifest;
import android.content.ActivityNotFoundException;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.database.Cursor;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraManager;
import android.media.AudioManager;
import android.net.Uri;
import android.provider.AlarmClock;
import android.provider.ContactsContract.CommonDataKinds.Phone;
import android.provider.Settings;
import android.view.KeyEvent;
import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;

/** The fixed list of things Alice may do on this phone. Nothing is sent, called or bought: those only get prepared for the user. */
final class Actions {
    /** Thrown when the phone first has to ask the user for access to contacts. */
    static final class NeedsContacts extends Exception { }

    private final Context on;
    private boolean visible;
    private final Map<String, ComponentName> apps = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);

    Actions(Context on) { this.on = on; }

    Set<String> appNames() {
        apps.clear();
        PackageManager pm = on.getPackageManager();
        for (ResolveInfo r : pm.queryIntentActivities(new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)) {
            if (r.activityInfo.packageName.equals(on.getPackageName())) continue;
            String name = r.loadLabel(pm).toString().replaceAll("[\\r\\n;|]+", " ").trim();
            if (name.length() > 40) name = name.substring(0, 40).trim();
            if (!name.isEmpty()) apps.putIfAbsent(name, new ComponentName(r.activityInfo.packageName, r.activityInfo.name));
        }
        return new LinkedHashSet<>(apps.keySet());
    }

    /** Carries out one action. Returns null if it worked, or a sentence saying what went wrong. */
    String run(String action, String target, boolean askForContacts, boolean visible) throws NeedsContacts {
        this.visible = visible;
        target = target.trim();
        try {
            switch (action) {
                case "open_app": {
                    if (apps.isEmpty()) appNames();
                    ComponentName c = apps.get(target);
                    if (c == null) return "I can't find " + target + " on this phone.";
                    return open(new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER).setComponent(c).addFlags(Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED));
                }
                case "open_site": {
                    String site = target.replaceFirst("^https?://", "");
                    if (!site.matches("(?i)([a-z0-9-]+\\.)+[a-z]{2,}(/[\\w\\-./?=&%+~@]*)?")) return "That doesn't look like a web address.";
                    return open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://" + site)));
                }
                case "search_web": return open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/search?q=" + Uri.encode(target))));
                case "search_youtube": return open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.youtube.com/results?search_query=" + Uri.encode(target))));
                case "directions": return open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/maps/dir/?api=1&destination=" + Uri.encode(target))));
                case "timer": {
                    int seconds = target.matches("\\d{1,5}") ? Integer.parseInt(target) : 0;
                    if (seconds < 1 || seconds > 86400) return "A timer can be up to 24 hours.";
                    return open(new Intent(AlarmClock.ACTION_SET_TIMER).putExtra(AlarmClock.EXTRA_LENGTH, seconds).putExtra(AlarmClock.EXTRA_MESSAGE, "Alice").putExtra(AlarmClock.EXTRA_SKIP_UI, true));
                }
                case "alarm": {
                    if (!target.matches("([01]?\\d|2[0-3]):[0-5]\\d")) return "I didn't get the time for that alarm.";
                    String[] t = target.split(":");
                    return open(new Intent(AlarmClock.ACTION_SET_ALARM).putExtra(AlarmClock.EXTRA_HOUR, Integer.parseInt(t[0])).putExtra(AlarmClock.EXTRA_MINUTES, Integer.parseInt(t[1])).putExtra(AlarmClock.EXTRA_MESSAGE, "Alice").putExtra(AlarmClock.EXTRA_SKIP_UI, true));
                }
                case "media": return media(target);
                case "volume": return volume(target);
                case "torch": return torch(target);
                case "settings": {
                    String page;
                    switch (target) {
                        case "wifi": page = Settings.ACTION_WIFI_SETTINGS; break;
                        case "bluetooth": page = Settings.ACTION_BLUETOOTH_SETTINGS; break;
                        case "display": page = Settings.ACTION_DISPLAY_SETTINGS; break;
                        case "sound": page = Settings.ACTION_SOUND_SETTINGS; break;
                        case "battery": page = Intent.ACTION_POWER_USAGE_SUMMARY; break;
                        default: page = Settings.ACTION_SETTINGS;
                    }
                    return open(new Intent(page));
                }
                case "call": {   // opens the dialler; the user presses call
                    String number = number(target, askForContacts);
                    String problem = open(new Intent(Intent.ACTION_DIAL, number == null ? null : Uri.fromParts("tel", number, null)));
                    return problem != null ? problem : number == null ? "I couldn't tell which contact " + target + " is, so pick them here." : null;
                }
                case "text": {   // opens the message ready to go; the user presses send
                    String[] parts = target.split("\\s*>\\s*", 2);
                    String number = number(parts[0], askForContacts);
                    String problem = open(new Intent(Intent.ACTION_SENDTO, Uri.fromParts("smsto", number == null ? "" : number, null)).putExtra("sms_body", parts.length > 1 ? parts[1] : ""));
                    return problem != null ? problem : number == null ? "I couldn't tell which contact " + parts[0] + " is, so pick them here." : null;
                }
                default: return "I can't do that on this phone.";
            }
        } catch (ActivityNotFoundException e) { return "No app on this phone can do that.";
        } catch (SecurityException e) { return "The phone didn't allow that."; }
    }

    /** Android only lets an app that is not on screen open things if the user allowed "Appear on top". */
    private String open(Intent i) {
        if (!visible && !Settings.canDrawOverlays(on)) return "I need Appear on top to be allowed for that. It's in my app, under Options.";
        on.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        return null;
    }

    private String media(String target) {
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("(play|pause|stop|next|previous)(?: (\\d{1,2}))?").matcher(target);
        if (!m.matches()) return "I don't know that music control.";
        int key = 0;
        switch (m.group(1)) {
            case "play": key = KeyEvent.KEYCODE_MEDIA_PLAY; break;
            case "pause": key = KeyEvent.KEYCODE_MEDIA_PAUSE; break;
            case "stop": key = KeyEvent.KEYCODE_MEDIA_STOP; break;
            case "next": key = KeyEvent.KEYCODE_MEDIA_NEXT; break;
            case "previous": key = KeyEvent.KEYCODE_MEDIA_PREVIOUS; break;
        }
        int times = m.group(2) == null || key == KeyEvent.KEYCODE_MEDIA_PLAY || key == KeyEvent.KEYCODE_MEDIA_PAUSE ? 1 : Math.max(1, Math.min(10, Integer.parseInt(m.group(2))));
        final int code = key, count = times;
        AudioManager audio = (AudioManager) on.getSystemService(Context.AUDIO_SERVICE);
        new Thread(() -> {
            for (int i = 0; i < count; i++) {
                audio.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_DOWN, code));
                audio.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_UP, code));
                try { Thread.sleep(400); } catch (InterruptedException e) { return; }
            }
        }).start();
        return null;
    }

    private String volume(String target) {
        AudioManager audio = (AudioManager) on.getSystemService(Context.AUDIO_SERVICE);
        int most = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC), now = audio.getStreamVolume(AudioManager.STREAM_MUSIC), step = Math.max(1, most / 7), want;
        if (target.equals("up")) want = now + step;
        else if (target.equals("down")) want = now - step;
        else if (target.equals("mute")) want = 0;
        else if (target.matches("\\d{1,3}")) want = Math.round(most * Math.min(100, Integer.parseInt(target)) / 100f);
        else return "I don't know that volume control.";
        audio.setStreamVolume(AudioManager.STREAM_MUSIC, Math.max(0, Math.min(most, want)), AudioManager.FLAG_SHOW_UI);
        return null;
    }

    private String torch(String target) {
        if (!target.equals("on") && !target.equals("off")) return "Torch on, or off?";
        try {
            CameraManager cameras = (CameraManager) on.getSystemService(Context.CAMERA_SERVICE);
            for (String id : cameras.getCameraIdList()) {
                CameraCharacteristics c = cameras.getCameraCharacteristics(id);
                if (Boolean.TRUE.equals(c.get(CameraCharacteristics.FLASH_INFO_AVAILABLE)) && Integer.valueOf(CameraCharacteristics.LENS_FACING_BACK).equals(c.get(CameraCharacteristics.LENS_FACING))) {
                    cameras.setTorchMode(id, target.equals("on"));
                    return null;
                }
            }
        } catch (Exception e) { return "The torch is busy, maybe the camera is open."; }
        return "I can't find a torch on this phone.";
    }

    /** A phone number as it is, or the number of the one contact with this name. Returns null when it is not clear who is meant. */
    private String number(String who, boolean ask) throws NeedsContacts {
        who = who.trim();
        if (who.matches("[+\\d][\\d ()-]{2,20}")) return who;
        if (on.checkSelfPermission(Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) {
            if (ask) throw new NeedsContacts();
            return null;
        }
        Map<Long, String> exact = new TreeMap<>(), close = new TreeMap<>();
        try (Cursor c = on.getContentResolver().query(Uri.withAppendedPath(Phone.CONTENT_FILTER_URI, Uri.encode(who)),
                new String[] { Phone.CONTACT_ID, Phone.DISPLAY_NAME, Phone.NUMBER }, null, null, Phone.IS_SUPER_PRIMARY + " DESC, " + Phone.IS_PRIMARY + " DESC")) {
            while (c != null && c.moveToNext()) {
                close.putIfAbsent(c.getLong(0), c.getString(2));
                if (who.equalsIgnoreCase(c.getString(1))) exact.putIfAbsent(c.getLong(0), c.getString(2));
            }
        }
        if (exact.size() == 1) return exact.values().iterator().next();
        return exact.isEmpty() && close.size() == 1 ? close.values().iterator().next() : null;
    }
}
