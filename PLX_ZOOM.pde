// =====================================================
// ★PLX_ZOOM（2026-11-27）PLX の画面全体を拡大・縮小する
// =====================================================
// ・Launch Control の CC#012（フェーダー8。前は BPM）だけで動かす（PLX CONTROL の画面には出さない）
//     真ん中 = 1倍 / 上へ = 拡大（一番上 ZOOM_MAX 倍）/ 下へ = 縮小（一番下 ZOOM_MIN 倍）
//     真ん中の近く（ZOOM_CENTER_SNAP）は 1倍にぴったり止まる
//     起動した時は 1倍。フェーダーを動かした時から効く（保存はしない）
// ・縮小した時のまわりは埋めずに背景の色のまま（ZOOM_OUT_MIRROR = true で鏡写しに並べて埋める）
// ・★2026-11-27 3D（TILT / ORBIT）で倒した面を縮小した時、面の角が画面の四角で切れていたのを修正
//   3D のタイルはカメラの側で縮小して描き（面全体が入る）、画面の外にはみ出していた所はそれで埋める
//   ※はみ出した所に出るのはタイルだけ（オーブ・動画・タイルのフィルターは画面の四角の中だけ）
//   ※もしはみ出した所の面が上下さかさまに見えたら P3_ZOOM_FLIP_Y を true に
// ・★2026-11-27 パネル（タイル・波紋・背景・3D の TILT）だけを画面の真ん中から拡大・縮小する
//   オーブ・Blender のデータ・動画・カレイドにはかけない（本体の draw() のタイルのフィルターの直後で呼ぶ）
// ・急に跳ばないよう、なめらかに追いかける。1倍の時は何もしない（重さも今までどおり）
// ・LC_CC_ZOOM でフェーダーの CC 番号を変えられる（-1 = ZOOM を使わない）
// =====================================================

final float ZOOM_MAX = 4.0;     // ★右端（一番上）の倍率
final float ZOOM_MIN = 0.25;    // ★左端（一番下）の倍率（0.25 = 4分の1）
final float ZOOM_CENTER_SNAP = 0.04; // ★真ん中からこれ以内は 1倍
final boolean ZOOM_OUT_MIRROR = false; // ★縮小した時のまわり：false = 背景の色（LC のボタンで選んだ色）/ true = 鏡写しで埋める
final float ZOOM_EASE = 0.12;   // ★追いかける速さ（小さいほどゆっくり）
final boolean P3_ZOOM_FLIP_Y = false; // ★3D の面を縮小した時、はみ出した所が上下さかさまなら true
final int LC_CC_ZOOM = 12;      // ★Launch Control の CC#012 フェーダー8（-1 = 使わない）

float plxZoom = 0.5;            // 0〜1（スライダーの位置。0.5 = 1倍）
float plxZoomBase = 0.5;        // ★2026-12-01 CC#012 のフェーダーの位置（PS2 の左スティックはここから足し引きする。離すとここに戻る）
float plxZoomNow = 1;           // 今の倍率（なめらかに追いかける）
float plxZoomLastKnob = -1;
PShader zoomShader;

final String[] ZOOM_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform float zoom;",
  "uniform float mirror;",
  "uniform vec3 bg;",
  "uniform sampler2D p3tex;",     // ★3D のタイル（カメラ側で縮小済み）
  "uniform float useP3;",
  "uniform float p3flip;",
  "uniform vec2 texOffset;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "vec4 at(vec2 uv) {",
  "  vec2 st = (uv - 0.5) / zoom + 0.5;",
  "  if (mirror < 0.5 && (st.x < 0.0 || st.x > 1.0 || st.y < 0.0 || st.y > 1.0)) {",
  "    if (useP3 > 0.5) {",          // 画面の外にはみ出した 3D の面
  "      vec2 q = clamp(uv, 0.0, 1.0);",
  "      if (p3flip > 0.5) q.y = 1.0 - q.y;",
  "      vec4 t = texture2D(p3tex, q);",
  "      return vec4(mix(bg, t.rgb, t.a), 1.0);",
  "    }",
  "    return vec4(bg, 1.0);",
  "  }",
  "  st = 1.0 - abs(1.0 - mod(st, 2.0));",   // 画面の外は鏡写し
  "  st = clamp(st, texOffset * 0.5, 1.0 - texOffset * 0.5);",
  "  return texture2D(texture, st);",
  "}",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  "  if (zoom >= 1.0) { gl_FragColor = at(uv); return; }",
  // 縮小の時は細かい模様がチカチカしないよう、1ピクセルの中を4か所読んで平均
  "  vec2 o = texOffset * 0.25;",
  "  gl_FragColor = (at(uv + vec2(-o.x, -o.y)) + at(uv + vec2(o.x, -o.y))",
  "               +  at(uv + vec2(-o.x,  o.y)) + at(uv + vec2(o.x,  o.y))) * 0.25;",
  "}"
};

// スライダーの位置（0〜1）→ 倍率。真ん中 = 1倍。真ん中の近くを細かく動かせるカーブ
float zoomFactor(float v) {
  float d = constrain(v, 0, 1) - 0.5;
  if (Math.abs(d) <= ZOOM_CENTER_SNAP) return 1;
  float t = (Math.abs(d) - ZOOM_CENTER_SNAP) / (0.5 - ZOOM_CENTER_SNAP); // 0〜1
  if (d > 0) return 1 + (ZOOM_MAX - 1) * t * t;
  return (float)Math.pow(ZOOM_MIN, t);
}

// ★R キーのリセット：1倍に戻す
void plxZoomReset() {
  plxZoom = 0.5;
  plxZoomBase = 0.5;
  plxZoomNow = 1;
  plxZoomLastKnob = -1;
}

// draw() の最初（plxSoundUpdate の中）：今のフレームの倍率を決める（3D もこの値で描く）
void plxZoomUpdate() {
  // Launch Control のフェーダー（動かした時だけ）
  if (LC_CC_ZOOM >= 0 && LC_CC_ZOOM < 128 && lcCCReceived[LC_CC_ZOOM]) {
    float v = lcCC[LC_CC_ZOOM];
    if (Math.abs(v - plxZoomLastKnob) >= 0.004) {
      plxZoomLastKnob = v;
      plxZoom = v;
      plxZoomBase = v;
    }
  }

  float target = zoomFactor(plxZoom);
  plxZoomNow += (target - plxZoomNow) * ZOOM_EASE;
  if (Math.abs(plxZoomNow - target) < 0.0005) plxZoomNow = target;
  if (Math.abs(plxZoomNow - 1) > 0.0005) plxZoomLoadShader();
}

boolean zoomShaderFailed = false;
void plxZoomLoadShader() {
  if (zoomShader != null || zoomShaderFailed) return;
  try {
    saveStrings(sketchPath("data/zoom.glsl"), ZOOM_SHADER_SOURCE);
    zoomShader = loadShader("zoom.glsl");
  } catch (Exception e) {
    println("★ズーム用シェーダーの読み込みに失敗しました: " + e.getMessage());
    zoomShaderFailed = true;
  }
}

// 3D をカメラの側で縮小するか（縮小中・まわりを埋めない時だけ）。1 = しない
float plx3dZoomOut() {
  if (ZOOM_OUT_MIRROR || zoomShader == null) return 1;
  return plxZoomNow < 0.9995 ? plxZoomNow : 1;
}

// 本体の draw()：タイルのフィルターの直後（オーブ・Blender より前）
void plxZoomApply() {
  if (Math.abs(plxZoomNow - 1) <= 0.0005 || zoomShader == null) return;

  zoomShader.set("zoom", plxZoomNow);
  zoomShader.set("mirror", ZOOM_OUT_MIRROR ? 1.0 : 0.0);
  zoomShader.set("bg", red(bgColor) / 255.0, green(bgColor) / 255.0, blue(bgColor) / 255.0);
  // ★このフレームで 3D をカメラ側で縮小して描いていれば、はみ出した所をそれで埋める
  boolean p3 = p3ZoomFrame == frameCount && p3Buf != null && Math.abs(p3ZoomUsed - plxZoomNow) < 0.0001;
  zoomShader.set("useP3", p3 ? 1.0 : 0.0);
  zoomShader.set("p3flip", P3_ZOOM_FLIP_Y ? 1.0 : 0.0);
  if (p3) zoomShader.set("p3tex", p3Buf);
  filter(zoomShader);
}
