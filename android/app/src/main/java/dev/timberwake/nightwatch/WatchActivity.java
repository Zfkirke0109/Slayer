package dev.timberwake.nightwatch;

import android.os.Process;
import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;

/** A fresh engine process on each visit lets the camp menu switch renderers safely. */
public final class WatchActivity extends GodotActivity {
    @Override public void onGodotForceQuit(Godot godot) {
        runOnUiThread(() -> {
            finish();
            // Godot requires process teardown between driver changes. The camp has its own process.
            Process.killProcess(Process.myPid());
        });
    }
}
