package dev.timberwake.nightwatch;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.AudioManager;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.TextView;

/** A lightweight prologue and renderer picker, usable even when a 3D driver fails to start. */
public final class CampActivity extends Activity {
    private static final int INK = Color.rgb(15, 29, 32), CREAM = Color.rgb(247, 230, 193),
            AMBER = Color.rgb(253, 178, 105), PANEL = Color.rgb(27, 48, 49);
    private Stage stage;
    private OpeningFilm film;
    private boolean intro, resumed, gles, launching;
    private int position;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        setVolumeControlStream(AudioManager.STREAM_MUSIC);
        gles = getPreferences(MODE_PRIVATE).getBoolean("gles", false);
        setContentView(stage = new Stage());
        hideBars();
        if (state == null || state.getBoolean("intro", true)) {
            position = state == null ? 0 : state.getInt("position");
            showOpening();
        } else showMenu();
    }

    private void hideBars() {
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
    }

    @Override public void onWindowFocusChanged(boolean focus) {
        super.onWindowFocusChanged(focus);
        if (focus) hideBars();
    }

    private void showOpening() {
        closeFilm();
        intro = true;
        stage.removeAllViews();
        ImageView poster = new ImageView(this);
        poster.setScaleType(ImageView.ScaleType.FIT_XY);
        poster.setImageResource(R.drawable.scout_first);
        film = new OpeningFilm(this, position, ready -> poster.setVisibility(ready ? View.GONE : View.VISIBLE), this::showMenu);
        stage.place(film, 0, 0, 960, 540, 0);
        stage.place(poster, 0, 0, 960, 540, 0);
        button("Skip opening", 776, 32, 146, 48, false, v -> showMenu());
        film.setActive(resumed);
    }

    private void showMenu() {
        intro = false;
        position = 0;
        closeFilm();
        stage.removeAllViews();
        background(R.drawable.poster, "Boy Scout Slayer");
        button("Main campaign   ›", 65, 382, 249, 55, true, v -> startWatch(true));
        button("Begin watch   ›", 330, 382, 192, 55, false, v -> startWatch(false));
        button(gles ? "Graphics  ·  GLES / ANGLE" : "Graphics  ·  Vulkan",
                65, 452, 265, 50, false, v -> showGraphics());
        button("Replay opening", 344, 452, 177, 50, false, v -> showOpening());
    }

    private void showGraphics() {
        stage.removeAllViews();
        background(R.drawable.intro_woods, "Hollow Bell Camp");
        View scrim = new View(this);
        scrim.setBackgroundColor(Color.argb(226, 13, 27, 30)); stage.place(scrim, 0, 0, 960, 540, 0);
        label("GRAPHICS", 69, 80, 500, 32, 19, AMBER, false);
        label("Choose a renderer", 66, 119, 785, 65, 46, CREAM, true);
        button((gles ? "" : "✓  ") + "Native Vulkan", 66, 218, 345, 65, !gles, v -> select(false));
        button((gles ? "✓  " : "") + "OpenGL ES / ANGLE", 429, 218, 410, 65, gles, v -> select(true));
        label("ANGLE is requested on Android 17+. Pause during play to see the active driver.",
                68, 304, 826, 64, 20, CREAM, false);
        button("Back to camp", 66, 405, 221, 56, false, v -> showMenu());
    }

    private void select(boolean useGles) {
        gles = useGles;
        getPreferences(MODE_PRIVATE).edit().putBoolean("gles", gles).apply();
        showGraphics();
    }

    private void startWatch(boolean campaigns) {
        if (!resumed || launching) return;
        launching = true;
        Intent i = new Intent(this, WatchActivity.class);
        i.putExtra("command_line_params", new String[]{"--main-pack", "res://watch.pck",
                "--rendering-method", gles ? "gl_compatibility" : "mobile",
                "--rendering-driver", gles ? "opengl3" : "vulkan", "--fullscreen", "--", campaigns ? "campaigns" : "watch"});
        startActivity(i);
    }

    private void closeFilm() {
        if (film != null) {
            film.dispose();
            film = null;
        }
    }

    @Override protected void onResume() {
        super.onResume();
        launching = false;
        resumed = true;
        if (film != null) film.setActive(true);
    }

    @Override protected void onPause() {
        resumed = false;
        if (film != null) film.setActive(false);
        super.onPause();
    }

    @Override protected void onSaveInstanceState(Bundle state) {
        state.putBoolean("intro", intro);
        if (film != null) state.putInt("position", film.positionMs());
        super.onSaveInstanceState(state);
    }

    @Override protected void onDestroy() {
        closeFilm();
        super.onDestroy();
    }

    private void background(int resource, String description) {
        ImageView image = new ImageView(this); image.setImageResource(resource);
        image.setScaleType(ImageView.ScaleType.FIT_XY); image.setContentDescription(description);
        stage.place(image, 0, 0, 960, 540, 0);
    }

    private void label(String words, int x, int y, int w, int h, int size, int color, boolean serif) {
        TextView view = new TextView(this);
        view.setText(words); view.setTextColor(color); view.setGravity(Gravity.CENTER_VERTICAL);
        view.setTypeface(serif ? Typeface.SERIF : Typeface.DEFAULT, Typeface.BOLD);
        stage.place(view, x, y, w, h, size);
    }

    private void button(String words, int x, int y, int w, int h, boolean primary, View.OnClickListener click) {
        Button view = new Button(this, null, android.R.attr.borderlessButtonStyle);
        view.setAllCaps(false); view.setText(words); view.setGravity(Gravity.CENTER);
        view.setTypeface(Typeface.DEFAULT, Typeface.BOLD); view.setPadding(0, 0, 0, 0);
        view.setMinHeight(0); view.setMinimumHeight(0); view.setTextColor(primary ? INK : CREAM);
        GradientDrawable fill = new GradientDrawable();
        fill.setColor(primary ? AMBER : PANEL); fill.setCornerRadius(6); fill.setStroke(2, primary ? AMBER : 0xff668079);
        android.graphics.drawable.RippleDrawable ripple = new android.graphics.drawable.RippleDrawable(
                android.content.res.ColorStateList.valueOf(0x55ffe2ae), fill, null);
        view.setBackground(ripple); view.setOnClickListener(click);
        stage.place(view, x, y, w, h, primary ? 21 : 18);
    }

    /** Native controls retain accessibility semantics within an aspect-preserving illustration. */
    private final class Stage extends ViewGroup {
        private float scale; private int ox, oy;
        Stage() { super(CampActivity.this); setBackgroundColor(INK); }
        void place(View v, int x, int y, int w, int h, int spx) {
            v.setTag(new int[]{x,y,w,h,spx}); addView(v);
        }
        @Override protected void onMeasure(int ws, int hs) {
            int w = MeasureSpec.getSize(ws), h = MeasureSpec.getSize(hs);
            scale = Math.min(w / 960f, h / 540f);
            ox = Math.round((w - 960*scale)/2); oy = Math.round((h - 540*scale)/2);
            for (int i=0; i<getChildCount(); i++) {
                View v = getChildAt(i); int[] b=(int[])v.getTag();
                if (b[4] > 0) ((TextView)v).setTextSize(TypedValue.COMPLEX_UNIT_PX, b[4]*scale);
                v.measure(MeasureSpec.makeMeasureSpec(Math.round(b[2]*scale), MeasureSpec.EXACTLY),
                        MeasureSpec.makeMeasureSpec(Math.round(b[3]*scale), MeasureSpec.EXACTLY));
            }
            setMeasuredDimension(w,h);
        }
        @Override protected void onLayout(boolean changed,int l,int t,int r,int btm) {
            for (int i=0; i<getChildCount(); i++) {
                View v=getChildAt(i); int[] b=(int[])v.getTag();
                int x=ox+Math.round(b[0]*scale), y=oy+Math.round(b[1]*scale);
                v.layout(x,y,x+v.getMeasuredWidth(),y+v.getMeasuredHeight());
            }
        }
    }
}
