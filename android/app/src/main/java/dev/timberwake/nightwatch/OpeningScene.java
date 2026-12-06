package dev.timberwake.nightwatch;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.view.View;

/** A slowly moving forest vignette scored only with the supplied, untouched AAC recording. */
final class OpeningScene extends View {
    private final Bitmap woods;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF picture = new RectF();
    private final LinearGradient shade = new LinearGradient(0,240,0,540,0x00102023,
            0xff0d1d20,Shader.TileMode.CLAMP);
    private MediaPlayer voice;
    private boolean disposed;

    OpeningScene(Context context, int position, Runnable finished) {
        super(context);
        setContentDescription("Opening transmission at Lantern Clearing");
        woods = BitmapFactory.decodeResource(getResources(),R.drawable.intro_woods);
        try {
            voice = MediaPlayer.create(context,R.raw.opening,new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),0);
            if (voice==null) { post(finished); return; }
            voice.setOnCompletionListener(player -> { if (!disposed) finished.run(); });
            voice.setOnErrorListener((player,what,extra) -> { if (!disposed) finished.run(); return true; });
            if (position>0) voice.seekTo(position);
        } catch (RuntimeException e) { post(() -> { if (!disposed) finished.run(); }); }
    }

    int positionMs() { return voice==null ? 0 : voice.getCurrentPosition(); }
    void setActive(boolean active) {
        if (voice==null || disposed) return;
        if (active) { voice.start(); invalidate(); }
        else if (voice.isPlaying()) voice.pause();
    }
    void dispose() {
        disposed=true;
        if (voice!=null) { voice.setOnCompletionListener(null); voice.release(); voice=null; }
    }

    @Override protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        int ms=positionMs();
        float fraction=voice==null ? 0 : Math.min(1f,ms/(float)Math.max(1,voice.getDuration()));
        canvas.save();
        canvas.scale(getWidth()/960f,getHeight()/540f);
        float pan=26f*fraction;
        picture.set(-pan,-5f-fraction*9,1000f-pan,562f-fraction*9);
        paint.setColor(Color.WHITE); paint.setFilterBitmap(false);
        canvas.drawBitmap(woods,null,picture,paint);
        paint.setColor(0xfffbd58b);
        for (int i=0;i<18;i++) {
            double phase=i*1.79+ms*.00079;
            paint.setAlpha((int)(98+65*Math.sin(phase)));
            canvas.drawCircle((float)(40+i*54+9*Math.sin(phase)),(float)(267+48*Math.sin(phase*.77+i)),1.6f,paint);
        }
        paint.setColor(Color.WHITE);paint.setShader(shade);
        canvas.drawRect(0,0,960,540,paint);paint.setShader(null);
        paint.setTypeface(Typeface.create(Typeface.DEFAULT,Typeface.BOLD));
        paint.setTextSize(20);paint.setColor(0xffffb775);
        canvas.drawText("THE HOLLOW BELL",63,354,paint);
        paint.setTypeface(Typeface.create(Typeface.SERIF,Typeface.BOLD));
        paint.setColor(0xfff7e5c4);paint.setTextSize(42);
        canvas.drawText("Opening transmission",61,407,paint);
        paint.setColor(0xff425852);canvas.drawRect(64,446,484,450,paint);
        paint.setColor(0xffffb775);canvas.drawRect(64,446,64+420*fraction,450,paint);
        canvas.restore();
        if (voice!=null && !disposed && voice.isPlaying()) postInvalidateOnAnimation();
    }
}
