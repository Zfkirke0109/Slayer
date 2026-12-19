package dev.timberwake.nightwatch;

import android.content.Context;
import android.content.res.AssetFileDescriptor;
import android.graphics.SurfaceTexture;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.view.Surface;
import android.view.TextureView;
import java.io.IOException;
import java.util.function.Consumer;

/** Plays the campfire opening and remembers its position through surface recreation. */
final class OpeningFilm extends TextureView implements TextureView.SurfaceTextureListener {
    private final Consumer<Boolean> frameReady;
    private final Runnable onFinished;
    private MediaPlayer player;
    private Surface surface;
    private int position;
    private SurfaceTexture currentTexture;
    private boolean prepared;
    private boolean seeking;
    private boolean revealed;
    private boolean finishing;
    private boolean active;
    private boolean disposed;

    OpeningFilm(Context context, int startMs, Consumer<Boolean> frameReady, Runnable onFinished) {
        super(context);
        position = Math.max(0, startMs);
        this.frameReady = frameReady;
        this.onFinished = onFinished;
        setSurfaceTextureListener(this);
        setContentDescription("A black knight watches scouts around a campfire and draws his sword.");
    }

    int positionMs() {
        // A decoder that is still seeking can report zero or the old position.
        if (prepared && !seeking && !finishing && player != null) {
            try {
                position = Math.max(0, player.getCurrentPosition());
            } catch (IllegalStateException unavailable) {
                finish(player);
            }
        }
        return position;
    }

    void setActive(boolean isActive) {
        active = isActive;
        syncPlayback();
    }

    private void syncPlayback() {
        if (!prepared || seeking || finishing || disposed || player == null) return;
        try {
            if (active) player.start();
            else if (player.isPlaying()) player.pause();
        } catch (IllegalStateException unavailable) {
            finish(player);
        }
    }

    // Exit once, outside the current view / decoder callback. Skip and replay
    // dispose the old view before a queued completion can change the menu.
    private void finish(MediaPlayer movie) {
        if (disposed || finishing || movie != player) return;
        finishing = true;
        post(() -> { if (!disposed) onFinished.run(); });
    }

    @Override public void onSurfaceTextureAvailable(SurfaceTexture texture, int width, int height) {
        if (disposed || finishing || currentTexture == texture) return;
        if (currentTexture != null) {
            positionMs();
            releasePlayback();
            if (finishing) return;
        }
        currentTexture = texture;
        frameReady.accept(false);
        try (AssetFileDescriptor fd = getResources().openRawResourceFd(R.raw.scout_opening)) {
            if (fd == null) throw new IOException("Missing opening film");
            surface = new Surface(texture);
            MediaPlayer movie = new MediaPlayer();
            player = movie;
            movie.setSurface(surface);
            movie.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE).build());
            movie.setDataSource(fd.getFileDescriptor(), fd.getStartOffset(), fd.getLength());
            movie.setOnSeekCompleteListener(mp -> {
                if (mp != player || !seeking || finishing) return;
                seeking = false;
                syncPlayback();
            });
            movie.setOnPreparedListener(mp -> {
                if (mp != player || finishing) return;
                prepared = true;
                if (position == 0) {
                    syncPlayback();
                    return;
                }
                try {
                    if (position >= mp.getDuration()) {
                        finish(mp);
                        return;
                    }
                    seeking = true;
                    mp.seekTo(position, MediaPlayer.SEEK_CLOSEST);
                } catch (IllegalStateException unavailable) {
                    finish(mp);
                }
            });
            movie.setOnCompletionListener(this::finish);
            movie.setOnErrorListener((mp, what, extra) -> {
                finish(mp);
                return true;
            });
            movie.prepareAsync();
        } catch (IOException | RuntimeException unavailable) {
            finish(player);
        }
    }

    private void releasePlayback() {
        prepared = false;
        seeking = false;
        revealed = false;
        currentTexture = null;
        if (player != null) {
            MediaPlayer old = player;
            player = null;
            old.setOnPreparedListener(null);
            old.setOnSeekCompleteListener(null);
            old.setOnCompletionListener(null);
            old.setOnErrorListener(null);
            old.release();
        }
        if (surface != null) { surface.release(); surface = null; }
    }

    void dispose() {
        disposed = true;
        active = false;
        releasePlayback();
    }

    @Override public boolean onSurfaceTextureDestroyed(SurfaceTexture texture) {
        if (texture != currentTexture) return true;
        positionMs();
        releasePlayback();
        if (!disposed) frameReady.accept(false);
        return true;
    }

    @Override public void onSurfaceTextureSizeChanged(SurfaceTexture texture, int width, int height) {}

    @Override public void onSurfaceTextureUpdated(SurfaceTexture texture) {
        // Rendering-start info can arrive before the texture actually has pixels.
        if (texture == currentTexture && prepared && !seeking && active && !finishing && !revealed) {
            revealed = true;
            frameReady.accept(true);
        }
    }
}
