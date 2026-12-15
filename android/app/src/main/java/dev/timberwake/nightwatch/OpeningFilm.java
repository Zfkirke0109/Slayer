package dev.timberwake.nightwatch;

import android.content.Context;
import android.content.res.AssetFileDescriptor;
import android.graphics.SurfaceTexture;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.view.Surface;
import android.view.TextureView;
import java.io.IOException;

/** Plays the campfire opening and remembers its position through surface recreation. */
final class OpeningFilm extends TextureView implements TextureView.SurfaceTextureListener {
    private final Runnable onFirstFrame;
    private final Runnable onFinished;
    private MediaPlayer player;
    private Surface surface;
    private int position;
    private boolean prepared;
    private boolean active;
    private boolean disposed;

    OpeningFilm(Context context, int startMs, Runnable onFirstFrame, Runnable onFinished) {
        super(context);
        position = Math.max(0, startMs);
        this.onFirstFrame = onFirstFrame;
        this.onFinished = onFinished;
        setSurfaceTextureListener(this);
        setContentDescription("A black knight watches scouts around a campfire and draws his sword.");
    }

    int positionMs() {
        if (prepared && player != null) position = player.getCurrentPosition();
        return position;
    }

    void setActive(boolean isActive) {
        active = isActive;
        if (prepared && player != null) {
            if (active) player.start();
            else if (player.isPlaying()) player.pause();
        }
    }

    @Override public void onSurfaceTextureAvailable(SurfaceTexture texture, int width, int height) {
        if (disposed) return;
        surface = new Surface(texture);
        MediaPlayer movie = new MediaPlayer();
        player = movie;
        try (AssetFileDescriptor fd = getResources().openRawResourceFd(R.raw.scout_opening)) {
            movie.setSurface(surface);
            movie.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE).build());
            movie.setDataSource(fd.getFileDescriptor(), fd.getStartOffset(), fd.getLength());
            movie.setOnPreparedListener(mp -> {
                if (mp != player) return;
                prepared = true;
                if (position > 0) mp.seekTo(position, MediaPlayer.SEEK_CLOSEST);
                if (active) mp.start();
            });
            movie.setOnInfoListener((mp, what, extra) -> {
                if (mp == player && what == MediaPlayer.MEDIA_INFO_VIDEO_RENDERING_START) onFirstFrame.run();
                return false;
            });
            movie.setOnCompletionListener(mp -> { if (mp == player) onFinished.run(); });
            movie.setOnErrorListener((mp, what, extra) -> {
                if (mp == player) onFinished.run();
                return true;
            });
            movie.prepareAsync();
        } catch (IOException | RuntimeException unavailable) {
            post(() -> { if (!disposed && movie == player) onFinished.run(); });
        }
    }

    private void releasePlayback() {
        if (player != null) {
            player.setOnPreparedListener(null);
            player.setOnInfoListener(null);
            player.setOnCompletionListener(null);
            player.setOnErrorListener(null);
            player.release();
            player = null;
        }
        prepared = false;
        if (surface != null) { surface.release(); surface = null; }
    }

    void dispose() {
        disposed = true;
        active = false;
        releasePlayback();
    }

    @Override public boolean onSurfaceTextureDestroyed(SurfaceTexture texture) {
        if (!disposed) positionMs();
        releasePlayback();
        return true;
    }
    @Override public void onSurfaceTextureSizeChanged(SurfaceTexture texture, int width, int height) {}
    @Override public void onSurfaceTextureUpdated(SurfaceTexture texture) {}
}
