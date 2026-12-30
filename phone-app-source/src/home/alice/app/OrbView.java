package home.alice.app;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.DashPathEffect;
import android.graphics.Paint;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.view.View;

/** Alice's rings, the same look as on the PC. Tapping them talks to her. */
final class OrbView extends View {
    static final int IDLE = 0, LISTENING = 1, THINKING = 2, SPEAKING = 3;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF box = new RectF();
    private int mode = IDLE;
    private float level, angle;
    private long last;

    OrbView(Context c) { super(c); setContentDescription("Talk to Alice"); setClickable(true); }

    void setMode(int mode) { this.mode = mode; setContentDescription(mode == IDLE ? "Talk to Alice" : "Stop"); invalidate(); }
    void setLevel(float rms) { level = Math.max(0, Math.min(1, (rms + 2) / 12)); }

    private void ring(Canvas c, float x, float y, float r, float width, int color, float turn, float... dashes) {
        paint.setShader(null); paint.setStyle(Paint.Style.STROKE); paint.setStrokeWidth(width); paint.setColor(color);
        paint.setPathEffect(dashes.length == 0 ? null : new DashPathEffect(dashes, 0));
        box.set(x - r, y - r, x + r, y + r);
        c.save(); c.rotate(turn, x, y); c.drawOval(box, paint); c.restore();
        paint.setPathEffect(null);
    }

    @Override protected void onDraw(Canvas c) {
        long now = System.nanoTime();
        float gone = last == 0 ? 0 : Math.min(0.1f, (now - last) / 1e9f), t = (now / 1000000L % 1000000L) / 1000f;
        last = now;
        angle = (angle + gone * (mode == THINKING ? 150 : mode == IDLE ? 14 : 40)) % 360;
        float x = getWidth() / 2f, y = getHeight() / 2f, r = Math.min(x, y) * 0.92f, u = r / 130f;
        float k = mode == SPEAKING ? (float) (0.5 + 0.5 * Math.sin(t * 9) * Math.cos(t * 3.7)) : mode == LISTENING ? level : (float) (0.5 + 0.5 * Math.sin(t * 2.2)) * 0.4f;
        float glow = r * (0.86f + 0.14f * k);
        paint.setStyle(Paint.Style.FILL);
        paint.setShader(new RadialGradient(x, y, glow, new int[] { 0x99FF3B3B, 0x44FF3B3B, 0x00FF3B3B }, new float[] { 0, 0.6f, 1 }, Shader.TileMode.CLAMP));
        c.drawCircle(x, y, glow, paint);
        ring(c, x, y, 128 * u, 5 * u, 0x99FF3B3B, angle, 2 * u, 8 * u);
        ring(c, x, y, 114 * u, 3 * u, 0xFFFF7A70, -angle * 1.6f, 174 * u, 60 * u, 42 * u, 60 * u);
        ring(c, x, y, 101 * u, 8 * u, 0xCCD62828, angle * 0.7f, 128 * u, 24 * u, 40 * u, 24 * u);
        float core = 82 * u * (0.96f + 0.08f * k);
        paint.setStyle(Paint.Style.FILL);
        paint.setShader(new RadialGradient(x, y, core, new int[] { 0xFF8A1818, 0xFF470B0B, 0xFF681212 }, new float[] { 0, 0.7f, 1 }, Shader.TileMode.CLAMP));
        c.drawCircle(x, y, core, paint);
        ring(c, x, y, core, 2 * u, 0xFFFFC2BA, 0);
        paint.setStyle(Paint.Style.FILL); paint.setColor(Color.WHITE); paint.setTextAlign(Paint.Align.CENTER); paint.setTextSize(28 * u); paint.setLetterSpacing(0.25f);
        c.drawText("ALICE", x + 3 * u, y + 5 * u, paint);
        paint.setLetterSpacing(0); paint.setTextSize(11 * u); paint.setColor(0xFFFFC2BA);
        c.drawText(mode == LISTENING ? "listening" : mode == THINKING ? "thinking" : mode == SPEAKING ? "tap to cut in" : "tap to talk", x, y + 26 * u, paint);
        postInvalidateOnAnimation();
    }
}
