# Timberwake III · The Hollow Bell

An original, offline Android arcade brawler inspired by Flash-era side-view survival games. A camp watchkeeper has until dawn to silence the Hollow Bell. Three arenas, clockwork creatures, a three-hit sword combo, two supply chests and a bell-engine boss form one complete campaign. Zach's 10.69-second opening recording plays when the camp opens. Skip it, or choose **Replay opening** from camp.

## Play on Android

Install the signed **arm64-v8a** APK on a 64-bit Android 10 or newer device with OpenGL ES 3.0. Launch **Timberwake III**, choose **Graphics**, then **Begin watch**. The default is native Vulkan. Select **OpenGL ES / ANGLE** to use the GLES renderer. On Android 17 and later the app manifest asks Android to prefer ANGLE. The OS can choose the vendor driver. While playing, pause to inspect the actual renderer, adapter string and frame rate. Switch renderers by returning to camp.

Hold **Cut** to chain three swings, jump over bolts and ground waves, and use **Dash** for a short invulnerable burst. An exclamation mark signals an incoming attack. Each chest restores two vitality before you choose a permanent upgrade for that run. Your best score and audio setting are saved locally.

| Input | Move | Jump | Cut | Dash | Pause |
| --- | --- | --- | --- | --- | --- |
| Touch | Left / right | Jump | Cut, hold for combo | Dash | Pause icon |
| Keyboard | A / D or arrows | Space / W / Up | J | K | Esc / P |
| Gamepad | Left stick / D-pad | A | X | B / RB | Start |

Android Back pauses or resumes the fight. In a journal or chest, use the on-screen choices. For keyboard choices use the arrow keys and Enter, or number keys. Uninstalling removes the game and its local scores. The renderer setting belongs to this app.

## Rebuild

Use Godot **4.7.2 stable**, JDK 17, Android SDK Platform 36, Android SDK Build Tools 35.0.0, and the included Gradle 8.13 wrapper. Set `ANDROID_HOME` and `JAVA_HOME`, then run `./tools/build.sh` from the checkout. It imports the game, tests the combat, exports the PCK and builds signed debug APKs for arm64-v8a and x86_64. Find them in `android/app/build/outputs/apk/debug/`. Initial dependency resolution requires internet access. The installed game plays offline.

For a release artifact, run `./tools/build.sh release` and sign the unsigned APK with your own Android signing key. Android requires the same certificate for an in-place update. Keep your signing key private. A locally signed development build may require uninstalling a differently signed copy first, which clears its scores.

The native launcher plays the supplied AAC file unchanged. It stores only the selected graphics preference and starts a private Godot activity in a separate process. The Godot project contains the combat simulation, touch input, presentation, original sprite atlas and sounds. Open `game/project.godot` in Godot to edit or play the arena directly. The Android opener and graphics picker are native Android screens.

## Verification

`godot --headless --path game --script ../tests/combat.gd` exercises combat and a full successful campaign. After importing the project, `godot --path game --rendering-method mobile --script ../tests/presentation.gd` exercises touch movement and combat at the same time, pause, resume, upgrade selection and retry. Use `--rendering-method gl_compatibility` for the same presentation checks on OpenGL.

The 1.0.0 release passed 21 combat checks, including a full three-watch win with ordinary inputs. The presentation checks passed on native Vulkan and on OpenGL ES 3.1 through ANGLE over SwiftShader Vulkan in a desktop offscreen test. The arm64 APK was signature-verified, and its opening AAC resource was compared byte for byte with the original upload. Galaxy S26 Ultra hardware performance has not been measured.

The illustration and synthesizer sources are in `tools/`. Original art and audio effects are checked in, so standalone builds require neither Pillow nor NumPy. The opening voice file is user-supplied. Godot and font notices are in `android/app/src/main/assets/licenses/`.

[Android Vulkan and ANGLE documentation](https://developer.android.com/games/develop/vulkan/overview)
