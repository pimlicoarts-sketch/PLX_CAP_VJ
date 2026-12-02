// =====================================================
// ★PLX_3D（2026-11-26）タイルに奥行きを出す
// =====================================================
// ・タイルの面を 3D（P3D のバッファ）で描いて、画面に重ねる
// ・Launch Control のノブ（PLX CONTROL の 3D 欄のスライダーでも同じ）
//     CC#031 TILT  ：画面の面を倒して、奥へ続く床のように見せる（0 = 真正面）
//     CC#034 DEPTH ：音（ACTION の PUSH）や波紋でタイルが手前にせり出す量（0 = せり出さない）
//     CC#035 FOG   ：奥ほど背景の色に霞む（0 = 霞なし）
//     CC#036 ORBIT ：カメラがゆっくり左右に回り込む速さ（0 = 止まって、なめらかに正面へ戻る）
// ・4つとも 0（せり出しも戻りきった）の時は、今までの平面の描き方のまま（重さも今までどおり）
// ・カレイド・オーブ・動画・フィルターは、この 3D のタイルの上に今までどおりかかる
// ・CC#045 の縦横入れ替えモードの時は 3D にならない
// =====================================================

final int P3_CC_TILT = 31, P3_CC_DEPTH = 34, P3_CC_FOG = 35, P3_CC_ORBIT = 36;
final float P3_TILT_MAX = 1.40;    // ★TILT を一番上にした時の倒す角度（ラジアン。1.40 ≒ 80度。2026-11-26 60度 → 80度。90度 = 1.57 で真横）
final float P3_ORBIT_MAX = 0.55;   // ★ORBIT で左右に回り込む角度の最大（ラジアン ≒ 30度）
final float P3_DEPTH_MAX = 0.35;   // ★DEPTH を一番上にした時、一番せり出す量（画面の高さに対する割合）
final float P3_SPRING = 0.10;      // ★せり出したタイルが戻るばねの強さ（大きいほど早く戻る）
final float P3_DAMP = 0.80;        // ★戻る時の揺れの止まりやすさ（小さいほどすぐ止まる）

// ★2026-12-01 十字キーの回る速さ（離してもゆっくり回り続ける）
float p3PadVelX = 0, p3PadVelY = 0;
// ★2026-12-01 キューブ（PS2 の R1 で増える / L1 で減る。0 = 平らなパネル）
int p3CubeCount = 0;
// ★2026-12-01 □：キューブ（パネル）を 90度くるっと回す / L2：ジャンプ
final float P3_TURN_EASE = 7.0;      // ★90度回る速さ（大きいほど早い）
final float P3_JUMP_SEC = 0.55;      // ★ジャンプの長さ（秒）
final float P3_JUMP_HEIGHT = 0.55;   // ★ジャンプの高さ（キューブの時：並べた1マスに対する割合）
final float P3_JUMP_PANEL = 0.10;    // ★ジャンプの高さ（平らなパネルの時：画面の高さに対する割合）
final int P3_JUMP_STAGGER_MS = 35;   // ★キューブごとにずらす時間（ウェーブのように跳ぶ）
float p3TurnX = 0, p3TurnY = 0;            // 今の角度（なめらかに追いかける）
float p3TurnTX = 0, p3TurnTY = 0;          // 目標の角度
int p3JumpStart = -100000;
int p3TurnLastMs = 0;
final int P3_CUBE_MAX = 60;          // ★キューブの最大数（2026-12-01 18 → 60。縦長なら … 18 → 28 → 32 → 40 → 45 → 60）
final float P3_CUBE_WINDOW = 0.5;    // ★面に貼るパネルの真ん中の範囲（パネルの短い辺に対する割合。小さいほどマスが大きく見える）
final float P3_CUBE_DEPTH = 1.2;     // ★DEPTH（CC#034）でキューブが手前へ飛び出す量（タイルの何倍か）
float[] p3CubeZ = new float[P3_CUBE_MAX], p3CubeV = new float[P3_CUBE_MAX]; // キューブが手前へ出た量と速さ（DEPTH）
final float P3_CUBE_SIZE = 0.5;      // ★キューブの大きさ（並べた1マスに対する割合。回っても隣とぶつからない大きさ）
final float P3_CUBE_SPIN = 0.35;     // ★キューブがそれぞれゆっくり回る速さ（ラジアン/秒）
float p3CubeSpin = 0;
// ★2026-12-01 向きのリセット（PS2 の L2）：キューブそれぞれの回転も正面にそろえて止める
//   十字キーか □ を押すと、また回り出す
boolean p3SpinOn = false; // ★2026-12-02 起動時は止めておく
float p3SpinAmt = 0;   // それぞれの回転のかかり具合（0 = 全部正面）
int p3CubeLastMs = 0;
float p3PadRotX = 0, p3PadRotY = 0; // ★2026-12-01 PS2 の十字キーで回す角度（ラジアン。縦 = X 軸 / 横 = Y 軸。360度回る）
float p3Tilt = 0, p3Depth = 0, p3Fog = 0, p3Orbit = 0; // 0〜1（ノブとスライダーで同じ値を動かす）
float[] p3LastKnob = { -1, -1, -1, -1 };
boolean[] p3KnobHold = new boolean[4];
float p3TiltNow = 0, p3OrbitAngle = 0, p3OrbitPhase = 0;
boolean p3AnyMoving = false;

PGraphics p3Buf;
int p3FilteredFrame = -1; // ★2026-12-01 CC#009 タイルのフィルターを 3D のバッファにかけたフレーム
int p3ZoomFrame = -1;    // ★PLX_ZOOM：カメラ側で縮小して描いたフレーム
float p3ZoomUsed = 1;    // そのときの倍率
PShader p3Shader;

// draw() の最初（plxSoundUpdate の中）で毎フレーム
void plx3dUpdate() {
  int[] ccs = { P3_CC_TILT, P3_CC_DEPTH, P3_CC_FOG, P3_CC_ORBIT };
  for (int k = 0; k < 4; k++) {
    if (!lcCCReceived[ccs[k]]) continue;
    float v = lcCC[ccs[k]];
    if (Math.abs(v - p3LastKnob[k]) < 0.004) continue; // ノブを回した時だけ（スライダーで変えた値を上書きしない）
    // ★2026-12-02 L2 のあとは、ノブをはっきり回すまで効かせない（ノブの小さなゆれで傾きが戻ってこないように）
    if (p3KnobHold[k] && Math.abs(v - p3LastKnob[k]) < 0.03) continue;
    p3KnobHold[k] = false;
    p3LastKnob[k] = v;
    if (k == 0) p3Tilt = v;
    else if (k == 1) p3Depth = v;
    else if (k == 2) p3Fog = v;
    else p3Orbit = v;
  }

  // 角度はなめらかに追いかける
  p3TiltNow += (p3Tilt * P3_TILT_MAX - p3TiltNow) * 0.08;
  if (p3Tilt == 0 && Math.abs(p3TiltNow) < 0.0005) p3TiltNow = 0; // ★2026-12-02 ぴったり 0 に止める
  if (p3Orbit > 0.001) {
    p3OrbitPhase += p3Orbit * 0.02;
    float target = (float)Math.sin(p3OrbitPhase) * P3_ORBIT_MAX;
    p3OrbitAngle += (target - p3OrbitAngle) * 0.08;
  } else {
    p3OrbitAngle *= 0.94; // 正面へ戻る
    if (Math.abs(p3OrbitAngle) < 0.0005) { p3OrbitAngle = 0; p3OrbitPhase = 0; }
  }

  // せり出し（ばね）
  p3AnyMoving = false;
  for (int i = 0; i < tiles.size(); i++) {
    Tile t = tiles.get(i);
    if (t.z3 == 0 && t.v3 == 0) continue;
    t.v3 = (t.v3 - t.z3 * P3_SPRING) * P3_DAMP;
    t.z3 += t.v3;
    if (Math.abs(t.z3) < 0.0005 && Math.abs(t.v3) < 0.0005) { t.z3 = 0; t.v3 = 0; }
    else p3AnyMoving = true;
  }
}

// ★2026-11-27 R キーのリセット（resetAll）：3D を全部 0（平面）に戻す
void plx3dReset() {
  p3Tilt = 0; p3Depth = 0; p3Fog = 0; p3Orbit = 0;
  for (int k = 0; k < 4; k++) p3LastKnob[k] = -1;
  p3TiltNow = 0; p3OrbitAngle = 0; p3OrbitPhase = 0;
  p3PadRotX = 0; p3PadRotY = 0;
  p3PadVelX = 0; p3PadVelY = 0;
  p3CubeCount = 0;
  p3TurnX = p3TurnY = p3TurnTX = p3TurnTY = 0;
  // ★2026-12-02 起動時・リセット後は回転を止めた状態から（十字キーか □ でまた回り出す）
  p3SpinOn = false; p3SpinAmt = 0; p3CubeSpin = 0;
  p3TurnCount = 0;
  padRotReturn = false;
  p3JumpStart = -100000;
  for (int i = 0; i < p3CubeZ.length; i++) { p3CubeZ[i] = 0; p3CubeV[i] = 0; }
  p3AnyMoving = false;
  for (int i = 0; i < tiles.size(); i++) { tiles.get(i).z3 = 0; tiles.get(i).v3 = 0; }
}

boolean plx3dActive() {
  return p3TiltNow > 0.0005 || Math.abs(p3OrbitAngle) > 0.0005 || p3Fog > 0.001 || p3Depth > 0.001 || p3AnyMoving
    || p3PadRotX != 0 || p3PadRotY != 0 || p3CubeCount > 0
    || p3TurnX != 0 || p3TurnTX != 0 || p3TurnY != 0 || p3TurnTY != 0 || p3Jumping();
}

// ★ACTION の PUSH：鳴った瞬間にタイルを手前へ押し出す（強い音ほど大きく・多く）
void plx3dPush(float strength) {
  if (p3Depth <= 0.001 || tiles.size() == 0) return;
  float amt = 0.10 + strength * 0.25;   // ばねで 1 前後まで出る強さ
  float share = 0.25 + strength * 0.35; // 押し出すタイルの割合
  for (int i = 0; i < tiles.size(); i++) {
    if (random(1) > share) continue;
    Tile t = tiles.get(i);
    t.v3 += amt * random(0.4, 1.0);
  }
  // ★2026-12-01 キューブも手前へ飛び出す（DEPTH）
  for (int i = 0; i < p3CubeCount && i < p3CubeV.length; i++) {
    if (random(1) > share) continue;
    p3CubeV[i] += amt * random(0.4, 1.0);
  }
}

// 波紋の通っているタイルを持ち上げる（立体の波）
void plx3dRippleLift() {
  if (p3Depth <= 0.001) return;
  for (int k = 0; k < ovNormTile.size(); k++) {
    Tile t = tiles.get(ovNormTile.get(k));
    t.v3 += 0.035;
  }
  for (int k = 0; k < ovHiTile.size(); k++) {
    Tile t = tiles.get(ovHiTile.get(k));
    t.v3 += 0.05;
  }
}

void plx3dDraw() {
  if (p3Buf == null || p3Buf.width != OUT_W || p3Buf.height != OUT_H) {
    p3Buf = createGraphics(OUT_W, OUT_H, P3D);
    p3Buf.smooth(4);
    try {
      // ★loadShader で読むと Mac の GL に合わせて自動で書き換えてくれるので、一度ファイルに書いてから読む
      //   （new PShader(this, 文字列) だと "#version required" で止まる）
      File dir = new File(System.getProperty("java.io.tmpdir"), "plx_shaders");
      dir.mkdirs();
      String vp = new File(dir, "plx3d_vert.glsl").getAbsolutePath();
      String fp = new File(dir, "plx3d_frag.glsl").getAbsolutePath();
      saveStrings(vp, P3_VERT);
      saveStrings(fp, P3_FRAG);
      p3Shader = loadShader(fp, vp);
      // 試しに小さいバッファで一度使って、ここで失敗するか確かめる（本番の描画中に止まらないように）
      PGraphics tg = createGraphics(8, 8, P3D);
      tg.beginDraw();
      tg.shader(p3Shader);
      tg.noStroke();
      tg.beginShape(QUADS);
      tg.texture(capAtlas.atlas);
      tg.vertex(0, 0, 0, 0, 0);
      tg.vertex(8, 0, 0, 1, 0);
      tg.vertex(8, 8, 0, 1, 1);
      tg.vertex(0, 8, 0, 0, 1);
      tg.endShape();
      tg.endDraw();
      println("[3D] fog shader OK");
    } catch (Throwable e) {
      p3Shader = null;
      println("[3D] fog shader error (3D works without FOG): " + e.getMessage());
    }
  }

  collectRippleOverlays();
  plx3dRippleLift();

  PGraphics pg = p3Buf;
  float eyeZ = (OUT_H * 0.5f) / (float)Math.tan(PI / 6.0);
  float zMax = OUT_H * P3_DEPTH_MAX * p3Depth;

  pg.beginDraw();
  pg.background(red(bgColor), green(bgColor), blue(bgColor), 0); // 透明（後ろの背景・星が見える）
  pg.hint(DISABLE_DEPTH_TEST); // タイルは描いた順（波紋が本体の上に乗る）
  // ★2026-11-27 ZOOM で縮小する時は、カメラの側で縮小する（倒した面の角が画面の四角で切れないように）
  //   視野を 1/倍率 に広げる＝画面の真ん中を中心にそのまま縮めたのと同じ絵になる
  float zo = plx3dZoomOut();
  float zNear = eyeZ / 20.0f, zFar = eyeZ * 20.0f;
  float ymax = zNear * (float)Math.tan(PI / 6.0) / zo;
  float xmax = ymax * (OUT_W / (float)OUT_H);
  pg.frustum(-xmax, xmax, -ymax, ymax, zNear, zFar);
  pg.camera(OUT_W * 0.5f, OUT_H * 0.5f, eyeZ, OUT_W * 0.5f, OUT_H * 0.5f, 0, 0, 1, 0);
  if (p3Shader != null) {
    p3Shader.set("fogColor", red(bgColor) / 255.0f, green(bgColor) / 255.0f, blue(bgColor) / 255.0f);
    p3Shader.set("fogNear", eyeZ);
    p3Shader.set("fogFar", eyeZ * 3.2f);
    p3Shader.set("fogAmt", p3Fog);
    pg.shader(p3Shader);
  }

  if (p3CubeCount > 0) {
    p3DrawCubes(pg, eyeZ); // ★キューブ
  } else {
  pg.pushMatrix();
  // 倒すと上が奥へ遠ざかって画面の上が空くので、倒した分だけ面を大きくして埋める
  float grow = 1.0f + p3TiltNow * 1.2f + Math.abs(p3OrbitAngle) * 0.6f;
  // 手前に来る側がカメラを突き抜けないよう、そのぶん奥へ下げる
  float back = OUT_H * 0.5f * grow * (float)Math.sin(p3TiltNow) + OUT_W * 0.5f * grow * (float)Math.sin(Math.abs(p3OrbitAngle));
  // ★十字キーで回している時も、手前に来る端がカメラを突き抜けないよう奥へ下げる
  back += OUT_H * 0.5f * grow * Math.abs((float)Math.sin(p3PadRotX)) + OUT_W * 0.5f * grow * Math.abs((float)Math.sin(p3PadRotY));
  p3TurnUpdate();
  pg.translate(OUT_W * 0.5f, OUT_H * 0.5f - p3JumpY(0) * OUT_H * P3_JUMP_PANEL, -back); // ★L2 ジャンプ
  pg.rotateY(p3TurnY); // ★□ 90度
  pg.rotateX(p3TurnX);
  pg.rotateY(p3OrbitAngle + p3PadRotY); // ★十字キー ← → でパネルを横に 360度
  pg.rotateX(p3TiltNow + p3PadRotX);    // ★十字キー ↑ ↓ でパネルを縦に 360度
  pg.scale(grow);
  pg.translate(-OUT_W * 0.5f, -OUT_H * 0.5f, 0);

  pg.noStroke();
  pg.blendMode(BLEND);
  pg.tint(255, mainImageAlpha);
  p3Begin(pg);
  for (int i = 0; i < tiles.size(); i++) {
    Tile t = tiles.get(i);
    p3EmitTile(pg, t, t.img, t.z3 * zMax);
  }
  p3End(pg);

  if (ovNormTile.size() > 0) {
    pg.tint(255, rippleAlpha);
    p3Begin(pg);
    for (int k = 0; k < ovNormTile.size(); k++) {
      Tile t = tiles.get(ovNormTile.get(k));
      p3EmitTile(pg, t, ovNormImg.get(k), t.z3 * zMax + 0.5f);
    }
    p3End(pg);
  }
  if (ovHiTile.size() > 0) {
    pg.blendMode(ADD);
    pg.tint(255, rippleAlpha * 0.7f);
    p3Begin(pg);
    for (int k = 0; k < ovHiTile.size(); k++) {
      Tile t = tiles.get(ovHiTile.get(k));
      p3EmitTile(pg, t, ovHiImg.get(k), t.z3 * zMax + 1.0f);
    }
    p3End(pg);
    pg.tint(255, rippleAlpha * 0.35f);
    p3Begin(pg);
    for (int k = 0; k < ovHiTile.size(); k++) {
      Tile t = tiles.get(ovHiTile.get(k));
      p3EmitTile(pg, t, ovHiImg.get(k), t.z3 * zMax + 1.5f);
    }
    p3End(pg);
    pg.blendMode(BLEND);
  }
  pg.noTint();
  pg.popMatrix();
  } // 平らなパネル
  pg.resetShader();
  // ★2026-12-01 CC#009 タイルのフィルターは 3D のバッファにかける（ZOOM で縮小した時の外側の面にも同じ色がかかる）
  if (setTileFilterUniforms()) {
    pg.filter(tileFilterShader);
    p3FilteredFrame = frameCount;
  }
  pg.endDraw();

  pushStyle();
  imageMode(CORNER);
  noTint();
  if (zo < 1) {
    // 縮小して描いたので、画面には拡大して戻す（いつもと同じ見た目）。はみ出した所は PLX_ZOOM が p3Buf から埋める
    float w = width / zo, h = height / zo;
    image(p3Buf, (width - w) * 0.5f, (height - h) * 0.5f, w, h);
    p3ZoomFrame = frameCount;
    p3ZoomUsed = zo;
  } else {
    image(p3Buf, 0, 0, width, height);
  }
  popStyle();
}

void p3Begin(PGraphics pg) {
  pg.textureMode(NORMAL);
  pg.beginShape(QUADS);
  pg.texture(capAtlas.atlas);
}

void p3End(PGraphics pg) {
  pg.endShape();
  pg.textureMode(IMAGE);
}

// 1枚のタイルを4面ミラーで4枚（平面の emitTile と同じ位置）。z = 手前へ出る量
void p3EmitTile(PGraphics pg, Tile t, int idx, float z) {
  if (idx < 0) return;
  float x = t.px(), y = t.py(), w = t.pw(), h = t.ph();
  p3Quad(pg, idx, x,             y,             w, h, z, false, false);
  p3Quad(pg, idx, OUT_W - x - w, y,             w, h, z, true,  false);
  p3Quad(pg, idx, x,             OUT_H - y - h, w, h, z, false, true );
  p3Quad(pg, idx, OUT_W - x - w, OUT_H - y - h, w, h, z, true,  true );
}

void p3Quad(PGraphics pg, int idx, float x, float y, float w, float h, float z, boolean flipX, boolean flipY) {
  CapAtlas a = capAtlas;
  int cx = idx % a.grid, cy = idx / a.grid;
  float u0 = cx * a.tileSrc / (float) a.atlas.width + a.insetU;
  float v0 = cy * a.tileSrc / (float) a.atlas.height + a.insetV;
  float u1 = u0 + a.du, v1 = v0 + a.dv;
  if (flipX) { float tt = u0; u0 = u1; u1 = tt; }
  if (flipY) { float tt = v0; v0 = v1; v1 = tt; }
  pg.vertex(x,     y,     z, u0, v0);
  pg.vertex(x + w, y,     z, u1, v0);
  pg.vertex(x + w, y + h, z, u1, v1);
  pg.vertex(x,     y + h, z, u0, v1);
}

// 奥ほど背景の色に霞むシェーダー（テクスチャ付き）
final String[] P3_VERT = {
  "uniform mat4 transformMatrix;",
  "uniform mat4 modelviewMatrix;",
  "uniform mat4 texMatrix;",
  "attribute vec4 position;",
  "attribute vec4 color;",
  "attribute vec2 texCoord;",
  "varying vec4 vertColor;",
  "varying vec4 vertTexCoord;",
  "varying float vDepth;",
  "void main() {",
  "  gl_Position = transformMatrix * position;",
  "  vDepth = -(modelviewMatrix * position).z;",
  "  vertColor = color;",
  "  vertTexCoord = texMatrix * vec4(texCoord, 1.0, 1.0);",
  "}"
};

final String[] P3_FRAG = {
  "#ifdef GL_ES",
  "precision mediump float;",
  "#endif",
  "uniform sampler2D texture;",
  "uniform vec3 fogColor;",
  "uniform float fogNear;",
  "uniform float fogFar;",
  "uniform float fogAmt;",
  "varying vec4 vertColor;",
  "varying vec4 vertTexCoord;",
  "varying float vDepth;",
  "void main() {",
  "  vec4 c = texture2D(texture, vertTexCoord.st) * vertColor;",
  "  float f = clamp((vDepth - fogNear) / (fogFar - fogNear), 0.0, 1.0) * fogAmt;",
  "  gl_FragColor = vec4(mix(c.rgb, fogColor, f), c.a);",
  "}"
};

// =====================================================
// ★2026-12-01 キューブ（PS2 の R1 / L1）
// =====================================================
// ・数は画面にきれいに並ぶ数だけ（縦長 1080x1920 なら 1 → 2 → 6 → 8 → 15 → 18）。R1 で行ったり来たり（一番上まで行くと減っていく）、L1 で1つ前へ（0 = 平ら）
//   マス目は「1つのマスがほぼ正方形」になる 横 x 縦 の組み合わせから選ぶ（p3CubeSteps）
// ・面には、パネル（4面ミラー）の真ん中を正方形に切り取って貼る
//   キューブごとに切り取る広さを少しずつ変えるので、キューブごとに見えるマスの数・大きさが違う
// ・タイルは1枚ずつ面の上に並べて描くので、DEPTH（CC#034）でタイルが1枚ずつ面から飛び出す（パネルの時と同じ）
//   波紋もタイルの上に重なる
// ・それぞれゆっくり回り、十字キーの回転（p3PadRotX / Y）も全部にかかる
int[][] p3CubeGrid = null;   // 数ごとの {横, 縦}

// 画面にきれいに並ぶキューブの数（小さい順）。1 は必ず入れる
int[] p3CubeSteps() {
  IntList out = new IntList();
  out.append(1);
  ArrayList<int[]> grids = new ArrayList<int[]>();
  grids.add(new int[] { 1, 1 });
  float ar = OUT_H / (float)OUT_W;
  for (int c = 1; c <= P3_CUBE_MAX; c++) {
    int[] rs = { (int)Math.floor(c * ar), (int)Math.ceil(c * ar) };
    for (int r : rs) {
      if (r < 1 || c * r > P3_CUBE_MAX || c * r <= 1 || out.hasValue(c * r)) continue;
      float cellAspect = (OUT_W / (float)c) / (OUT_H / (float)r);
      if (cellAspect < 0.75 || cellAspect > 1.34) continue; // マスがほぼ正方形の時だけ
      out.append(c * r);
      grids.add(new int[] { c, r });
    }
  }
  // 数の小さい順に並べる
  int[] cnt = out.array();
  p3CubeGrid = new int[P3_CUBE_MAX + 1][];
  for (int k = 0; k < cnt.length; k++) p3CubeGrid[cnt[k]] = grids.get(k);
  out.sort();
  return out.array();
}

// ★2026-12-01 R1：行ったり来たり（縦長なら 1 → 2 → 6 → 8 → 15 → 18 → 15 → … → 1 → 2 …）
int p3CubeDir = 1;
void p3CubePingPong() {
  int[] st = p3CubeSteps();
  if (st.length == 0) return;
  int pos = -1;
  for (int k = 0; k < st.length; k++) if (st[k] == p3CubeCount) pos = k;
  if (pos < 0) { p3CubeCount = st[0]; p3CubeDir = 1; return; } // 平らな時は 1 から
  if (st.length == 1) return;
  if (pos + p3CubeDir < 0 || pos + p3CubeDir >= st.length) p3CubeDir = -p3CubeDir; // 端で向きを変える
  p3CubeCount = st[pos + p3CubeDir];
}

// R1 / L1：次の数 / 前の数（0 = 平らなパネル）
void p3CubeNext(int dir) {
  int[] st = p3CubeSteps();
  if (dir > 0) {
    for (int v : st) if (v > p3CubeCount) { p3CubeCount = v; return; }
  } else {
    int prev = 0;
    for (int v : st) if (v < p3CubeCount) prev = v;
    p3CubeCount = prev;
  }
}

// パネル（全画面の座標）を窓（正方形）で切り取ったタイルの四角を out に足す：{x0, y0, x1, y1, u0, v0, u1, v1, z}（x・y は窓の中の 0〜1）
//   tl / il = 波紋で重ねるタイルの番号とアトラスの番号（null なら全部のタイル本体）
void p3CubeTileLayer(FloatList out, float wx, float wy, float side, float zMax, IntList tl, IntList il, float lift) {
  CapAtlas a = capAtlas;
  int n = (tl == null) ? tiles.size() : tl.size();
  for (int k = 0; k < n; k++) {
    Tile t = (tl == null) ? tiles.get(k) : tiles.get(tl.get(k));
    int idx = (tl == null) ? t.img : il.get(k);
    if (idx < 0) continue;
    float x = t.px(), y = t.py(), w = t.pw(), h = t.ph();
    float z = t.z3 * zMax + lift;
    for (int m = 0; m < 4; m++) {
      boolean fx = (m == 1 || m == 3), fy = (m >= 2);
      float qx = fx ? OUT_W - x - w : x, qy = fy ? OUT_H - y - h : y;
      // 窓との重なり
      float cx0 = Math.max(qx, wx), cy0 = Math.max(qy, wy);
      float cx1 = Math.min(qx + w, wx + side), cy1 = Math.min(qy + h, wy + side);
      if (cx1 <= cx0 || cy1 <= cy0) continue;
      int gx = idx % a.grid, gy = idx / a.grid;
      float u0 = gx * a.tileSrc / (float) a.atlas.width + a.insetU, v0 = gy * a.tileSrc / (float) a.atlas.height + a.insetV;
      float u1 = u0 + a.du, v1 = v0 + a.dv;
      if (fx) { float tt = u0; u0 = u1; u1 = tt; }
      if (fy) { float tt = v0; v0 = v1; v1 = tt; }
      // はみ出した分はテクスチャも同じ割合で切る
      float su0 = u0 + (u1 - u0) * (cx0 - qx) / w, su1 = u0 + (u1 - u0) * (cx1 - qx) / w;
      float sv0 = v0 + (v1 - v0) * (cy0 - qy) / h, sv1 = v0 + (v1 - v0) * (cy1 - qy) / h;
      out.append((cx0 - wx) / side); out.append((cy0 - wy) / side);
      out.append((cx1 - wx) / side); out.append((cy1 - wy) / side);
      out.append(su0); out.append(sv0); out.append(su1); out.append(sv1);
      out.append(z);
    }
  }
}

// ★□：90度くるっと（横か縦を交互に。平らなパネルの時は 180度）
int p3TurnCount = 0;
void p3Turn() {
  // 平らなパネルは 90度だと真横を向いて見えなくなるので 180度（裏返し）
  float amt = (p3CubeCount > 0) ? HALF_PI : PI;
  if (p3TurnCount % 2 == 0) p3TurnTY += amt; else p3TurnTX += amt;
  p3TurnCount++;
}

void p3TurnUpdate() {
  int now = millis();
  float dt = (p3TurnLastMs == 0) ? 0 : Math.min(0.1f, (now - p3TurnLastMs) / 1000.0f);
  p3TurnLastMs = now;
  float k = Math.min(1, P3_TURN_EASE * dt);
  p3TurnX += (p3TurnTX - p3TurnX) * k;
  p3TurnY += (p3TurnTY - p3TurnY) * k;
  if (Math.abs(p3TurnTX - p3TurnX) < 0.0005f) p3TurnX = p3TurnTX;
  if (Math.abs(p3TurnTY - p3TurnY) < 0.0005f) p3TurnY = p3TurnTY;
  // 1周したら 0 に戻しておく（見た目は同じ）
  // 止まったら、何周したかを引いておく（見た目は同じ。逆回りのスーパー回転も）
  if (p3TurnX == p3TurnTX) { float kx = Math.round(p3TurnTX / TWO_PI) * TWO_PI; if (kx != 0) { p3TurnTX -= kx; p3TurnX = p3TurnTX; } if (Math.abs(p3TurnX) < 0.001f) p3TurnX = p3TurnTX = 0; }
  if (p3TurnY == p3TurnTY) { float ky = Math.round(p3TurnTY / TWO_PI) * TWO_PI; if (ky != 0) { p3TurnTY -= ky; p3TurnY = p3TurnTY; } if (Math.abs(p3TurnY) < 0.001f) p3TurnY = p3TurnTY = 0; }
}

// ★向きのリセット（PS2 の L2）：□ で回した分も、近い方から元の向きへ。キューブそれぞれの回転も正面にそろえる
// ★2026-12-02 TILT（CC#031）・ORBIT（CC#036）で傾けた分も 0 に戻す（ノブをまた回すと、その値が効く）
void p3ResetView() {
  p3TurnTX = Math.round(p3TurnX / TWO_PI) * TWO_PI;
  p3TurnTY = Math.round(p3TurnY / TWO_PI) * TWO_PI;
  if (p3TurnTX < 0.001f && p3TurnTX > -0.001f) p3TurnTX = 0;
  if (p3TurnTY < 0.001f && p3TurnTY > -0.001f) p3TurnTY = 0;
  p3TurnCount = 0;
  p3SpinOn = false;
  p3Tilt = 0;
  p3Orbit = 0;
  // ノブの今の位置を覚えておく（ノブを回すまでは 0 のまま）
  if (lcCCReceived[P3_CC_TILT]) { p3LastKnob[0] = lcCC[P3_CC_TILT]; p3KnobHold[0] = true; }
  if (lcCCReceived[P3_CC_ORBIT]) { p3LastKnob[3] = lcCC[P3_CC_ORBIT]; p3KnobHold[3] = true; }
}

// キューブが多い時は、ずらす時間を短くする（ウェーブ全体が長くなりすぎないように）
float p3JumpStagger() {
  return P3_JUMP_STAGGER_MS * Math.min(1.0f, 18.0f / Math.max(1, p3CubeCount));
}

// ★波動拳（↓ ↘ → + □）：スーパー回転（dir = 1 右向き / -1 左向き）
final int P3_SUPER_TURNS = 3;        // ★スーパー回転で何回転するか
void p3SuperSpin(int dir) {
  p3TurnTY += dir * P3_SUPER_TURNS * TWO_PI;
  p3SpinOn = true;
  println("[PAD] HADOUKEN! SUPER SPIN");
}

// ★ジャンプ
void p3Jump() { p3JumpStart = millis(); }

boolean p3Jumping() {
  return millis() - p3JumpStart < P3_JUMP_SEC * 1000 + p3JumpStagger() * P3_CUBE_MAX;
}

// i 番目のキューブの跳んでいる高さ（0〜1。放物線）
float p3JumpY(int i) {
  float t = (millis() - p3JumpStart - i * p3JumpStagger()) / (P3_JUMP_SEC * 1000.0f);
  if (t <= 0 || t >= 1) return 0;
  return 4 * t * (1 - t);
}

void p3DrawCubes(PGraphics pg, float eyeZ) {
  p3TurnUpdate();
  int now = millis();
  float dt = (p3CubeLastMs == 0) ? 0 : Math.min(0.1f, (now - p3CubeLastMs) / 1000.0f);
  p3CubeLastMs = now;
  // それぞれの回転：止めている時は正面（0）へなめらかに戻す
  float ek = Math.min(1, 4.0f * dt);
  if (p3SpinOn) {
    p3CubeSpin += P3_CUBE_SPIN * dt;
    p3SpinAmt += (1 - p3SpinAmt) * ek;
  } else {
    p3SpinAmt -= p3SpinAmt * ek;
    if (p3SpinAmt < 0.001f) { p3SpinAmt = 0; p3CubeSpin = 0; }
  }

  int n = p3CubeCount;
  p3CubeSteps();
  int[] gr = (n <= P3_CUBE_MAX && p3CubeGrid[n] != null) ? p3CubeGrid[n] : null;
  int cols, rows;
  if (gr != null) { cols = gr[0]; rows = gr[1]; }
  else { cols = Math.max(1, (int)Math.ceil(Math.sqrt(n * OUT_W / (float)OUT_H))); rows = (int)Math.ceil(n / (float)cols); }
  float cw = OUT_W / (float)cols, ch = OUT_H / (float)rows;
  float s = Math.min(cw, ch) * P3_CUBE_SIZE;
  float zTile = s * P3_DEPTH_MAX * 2.0f * p3Depth;               // タイルが面から飛び出す量
  float zCube = OUT_H * P3_DEPTH_MAX * p3Depth * P3_CUBE_DEPTH;  // キューブごと飛び出す量

  pg.hint(ENABLE_DEPTH_TEST);
  pg.noStroke();
  pg.blendMode(BLEND);
  pg.textureMode(NORMAL);
  float shortSide = Math.min(OUT_W, OUT_H);
  for (int i = 0; i < n; i++) {
    int c = i % cols, r = i / cols;
    int inRow = (r == rows - 1) ? n - cols * (rows - 1) : cols;
    float x = (c + 0.5f) * cw + (cols - inRow) * cw * 0.5f;
    float y = (r + 0.5f) * ch;
    // DEPTH：キューブごとにも、ばねで手前へ出て戻る
    if (i < p3CubeZ.length) {
      p3CubeV[i] = (p3CubeV[i] - p3CubeZ[i] * P3_SPRING) * P3_DAMP;
      p3CubeZ[i] += p3CubeV[i];
      if (Math.abs(p3CubeZ[i]) < 0.0005 && Math.abs(p3CubeV[i]) < 0.0005) { p3CubeZ[i] = 0; p3CubeV[i] = 0; }
    }
    float cz = (i < p3CubeZ.length) ? p3CubeZ[i] : 0;
    // パネルの真ん中を切り取る（キューブごとに広さを少し変える。1つだけの時は P3_CUBE_WINDOW そのまま）
    float wVar = (n == 1) ? 1 : (float)(0.7 + 0.6 * ((i * 0.6180339887) % 1.0));
    float side = Math.min(shortSide, shortSide * P3_CUBE_WINDOW * wVar);
    float wx = (OUT_W - side) * 0.5f, wy = (OUT_H - side) * 0.5f;
    FloatList base = new FloatList();
    p3CubeTileLayer(base, wx, wy, side, zTile, null, null, 0);
    FloatList ovN = new FloatList(), ovH = new FloatList();
    if (ovNormTile.size() > 0) p3CubeTileLayer(ovN, wx, wy, side, zTile, ovNormTile, ovNormImg, 0.6f);
    if (ovHiTile.size() > 0) p3CubeTileLayer(ovH, wx, wy, side, zTile, ovHiTile, ovHiImg, 1.2f);

    pg.pushMatrix();
    pg.translate(x, y - p3JumpY(i) * Math.min(cw, ch) * P3_JUMP_HEIGHT, -s * 0.5f + cz * zCube); // ★L2 ジャンプ
    pg.rotateY(p3TurnY); // ★□ 90度（全部のキューブが同じ向きにくるっと）
    pg.rotateX(p3TurnX);
    pg.rotateY(p3PadRotY + p3SpinAmt * (p3CubeSpin * (1 + 0.13f * i) + i * 0.9f));
    pg.rotateX(p3PadRotX + p3SpinAmt * (p3CubeSpin * 0.6f * (1 + 0.07f * i) + i * 0.5f));
    p3Box(pg, s * 0.5f, base, mainImageAlpha, BLEND);
    if (ovN.size() > 0) p3Box(pg, s * 0.5f, ovN, rippleAlpha, BLEND);
    if (ovH.size() > 0) p3Box(pg, s * 0.5f, ovH, rippleAlpha * 0.8f, ADD);
    pg.popMatrix();
  }
  pg.blendMode(BLEND);
  pg.hint(DISABLE_DEPTH_TEST);
}

// 6面それぞれに、切り取ったタイルを並べる（h = 半分の大きさ）。面ごとに少し明るさを変えて立体に見せる
// 面の向き：{法線, 右, 下}
final float[][] P3_FACE = {
  { 0, 0, 1,   1, 0, 0,   0, 1, 0 },   // 前
  { 0, 0, -1, -1, 0, 0,   0, 1, 0 },   // 後ろ
  { 1, 0, 0,   0, 0, -1,  0, 1, 0 },   // 右
  { -1, 0, 0,  0, 0, 1,   0, 1, 0 },   // 左
  { 0, -1, 0,  1, 0, 0,   0, 0, 1 },   // 上
  { 0, 1, 0,   1, 0, 0,   0, 0, -1 }   // 下
};
final float[] P3_FACE_SHADE = { 255, 200, 230, 215, 245, 175 };

void p3Box(PGraphics pg, float h, FloatList q, float alpha, int blend) {
  pg.blendMode(blend);
  int n = q.size() / 9;
  for (int f = 0; f < 6; f++) {
    float[] F = P3_FACE[f];
    pg.beginShape(QUADS);
    pg.texture(capAtlas.atlas);
    pg.tint(P3_FACE_SHADE[f], alpha);
    for (int k = 0; k < n; k++) {
      int o = k * 9;
      float a0 = (q.get(o) * 2 - 1) * h, b0 = (q.get(o + 1) * 2 - 1) * h;
      float a1 = (q.get(o + 2) * 2 - 1) * h, b1 = (q.get(o + 3) * 2 - 1) * h;
      float u0 = q.get(o + 4), v0 = q.get(o + 5), u1 = q.get(o + 6), v1 = q.get(o + 7);
      float d = h + q.get(o + 8); // 面からの高さ（DEPTH で飛び出す）
      p3FaceVertex(pg, F, d, a0, b0, u0, v0);
      p3FaceVertex(pg, F, d, a1, b0, u1, v0);
      p3FaceVertex(pg, F, d, a1, b1, u1, v1);
      p3FaceVertex(pg, F, d, a0, b1, u0, v1);
    }
    pg.endShape();
  }
  pg.noTint();
}

void p3FaceVertex(PGraphics pg, float[] F, float d, float a, float b, float u, float v) {
  pg.vertex(F[0] * d + F[3] * a + F[6] * b, F[1] * d + F[4] * a + F[7] * b, F[2] * d + F[5] * a + F[8] * b, u, v);
}
