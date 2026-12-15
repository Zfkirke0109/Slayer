# Boy Scout Slayer · 1.2.0

Play a black-armored knight in three side-view arenas. Face Trail Runners, Quartermasters and Signal Scouts, then defeat the Patrol Captain at Hollow Bell Tower. The opening uses the same illustrated character rig as the game. The camera cuts from the campfire to the sword draw at 7.02 seconds in the supplied recording. Choose **Skip opening** or **Replay opening** at camp.

## Play on Android

Install the signed **arm64-v8a** APK on a 64-bit Android 10 or newer device with OpenGL ES 3.0. Launch **Boy Scout Slayer**, choose **Graphics**, then **Begin watch**. The default is native Vulkan. Select **OpenGL ES / ANGLE** to use the GLES renderer. On Android 17 and later the app manifest asks Android to prefer ANGLE. The OS can choose the vendor driver. While playing, pause to inspect the actual renderer, adapter string and frame rate. Switch renderers by returning to camp.

Hold **Cut** for a three-hit combo. Jump over flares and ground waves, or use **Dash** for a short invulnerable burst. An exclamation mark signals an incoming attack. Each chest restores two vitality before you choose an upgrade for that run. Your best score and audio setting are saved locally.

| Input | Move | Jump | Cut | Dash | Pause |
| --- | --- | --- | --- | --- | --- |
| Touch | Left / right | Jump | Cut, hold for combo | Dash | Pause icon |
| Keyboard | A / D or arrows | Space / W / Up | J | K | Esc / P |
| Gamepad | Left stick / D-pad | A | X | B / RB | Start |

## Camp armory

Defeated scouts automatically pay 10, 15, 18 or 60 coins according to their role. Combo points increase your score. Coins, unlocked items and the equipped item are saved locally across retries and restarts. A complete first watch pays 85 coins.

Select an item to inspect its damage, reach, attack interval and special effect. Choose **Buy & equip** to unlock it. Switching between owned items is free. Choose **Supply chest** to proceed with or without a purchase. After a win or defeat, choose **Armory** on the results screen to spend the final rewards before retrying.

| Item | Cost | Effect |
|---|---:|---|
| Knight Sword | Free | Balanced three-hit combo |
| Twin Fangs | 30 | Fast, close-range attacks |
| Battle Axe | 45 | Extra damage and knockback |
| Ember Pike | 55 | Long, piercing thrust |
| Quake Maul | 65 | Third strike hits both sides |
| Moon Scythe | 80 | Every swing reaches behind the knight |
| Lawn Mower | 75 | Hold Cut to attack while moving at full speed |
| Light Saber | 110 | Clears incoming flares during a swing |
| Storm Blade | 135 | Third strike sends a long lightning wave |

In the armory use touch, arrow keys or the D-pad. Select with 1–9 or move the highlight, confirm with Enter or A, and leave with Back, Esc or B. Android Back pauses or resumes the fight. In a journal or chest, use the on-screen choices. For keyboard choices use the arrow keys and Enter, or number keys. Uninstalling removes the game and its local scores. The renderer setting belongs to this app.

## Rebuild

Use Godot **4.7.2 stable**, JDK 17, Android SDK Platform 36, Android SDK Build Tools 35.0.0, and the included Gradle 8.13 wrapper. Set `ANDROID_HOME` and `JAVA_HOME`, then run `./tools/build.sh` from the checkout. It imports the game, tests the combat, exports the PCK and builds signed debug APKs for arm64-v8a and x86_64. Find them in `android/app/build/outputs/apk/debug/`. Initial dependency resolution requires internet access. The installed game plays offline.

For a release artifact, run `./tools/build.sh release` and sign the unsigned APK with your own Android signing key. Android requires the same certificate for an in-place update. Keep your signing key private. A locally signed development build may require uninstalling a differently signed copy first, which clears its scores.

Version 1.2.0 uses the Android application ID `dev.zfkirke.slayer` so it can coexist with builds of `dev.timberwake.nightwatch`. Saves belong to each installation.

The native launcher plays the bundled MP4. It stores only the selected graphics preference and starts a private Godot activity in a separate process. The Godot project contains the combat simulation, touch input, presentation, original sprite atlas and sounds. Open `game/project.godot` in Godot to edit or play the arena directly. The Android opener and graphics picker are native Android screens.

## Verification

`godot --headless --path game --script ../tests/combat.gd` exercises combat and a full successful campaign. After importing the project, `godot --path game --rendering-method mobile --script ../tests/presentation.gd` exercises touch movement and combat at the same time, pause, resume, upgrade selection and retry. Use `--rendering-method gl_compatibility` for the same presentation checks on OpenGL.

The combat suite covers a full run, exact bounty amounts, ownership, purchases, and all nine items. The presentation suite checks simultaneous touch input, the shop and its saved transaction, the supply chest and retry. Pass `-- --screens=/absolute/output/directory` after the presentation script to capture the battle, journal, armory and patrol.

## Art and audio

All runtime assets are checked in. To regenerate the artwork and effects, install Python with NumPy, SciPy and Pillow, librsvg, Cairo, DejaVu fonts, and FFmpeg with rubberband, libx264 and AAC. Run these from the project root on Linux.

```sh
python tools/illustrate.py
python tools/sound.py
python tools/opening/gear.py
mkdir -p /tmp/slayer-film
python tools/opening/film.py /tmp/slayer-film
```

The original recording lives in `art-source/dialogue.m4a`. The mix lowers the voice by two semitones and adds short reflections, fire and blade sounds. The APK includes the finished film. Godot and font notices are in `android/app/src/main/assets/licenses/`.
