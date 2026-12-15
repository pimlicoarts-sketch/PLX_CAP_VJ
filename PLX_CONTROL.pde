// =====================================================
// ★PLX_CONTROL（2026-11-25）操作用の画面（映像とは別の縦長ウインドウ。画面の文字は英語）
// =====================================================
// ・上：実行中の映像のプレビュー（クリックで ON / OFF）
// ・その下：入力の機器・ゲイン・SOUND ON/OFF・BPM AUTO
// ・OUTPUT / MONITOR / VOL：MONITOR ON の時、入ってきた音を PLX から選んだスピーカーへ出す（音量は VOL）
//     → Mac のサウンド出力を「BlackHole 2ch」だけにして、PLX の MONITOR を ON にすると、音量を PLX で変えられる
//     （複数出力装置を使う時は MONITOR OFF のまま。ON にすると同じ音が2回鳴る）
// ・GRID SHUFFLE：マスの大きさはそのままで、タイルの並びをビートに合わせて組み直す（every = 何拍に1回）
// ・COLOR HOLD：NEXT COLOR で色を変えたあと、この拍数は次の色へ進まない
// ・3D：TILT / DEPTH / FOG / ORBIT は LC の CC#031 / 034 / 035 / 036 だけで動かす（★2026-11-27 画面のスライダーは外した。PLX_3D）
// ・PUSH（行ごと）：その音が鳴ったらタイルを手前へ押し出す（DEPTH を上げた時だけ）
// ・7種類の音（KICK / SNARE / CLAP / HAT / OPEN / TOM / BASS）ごとに
//     聞こえた瞬間に光るランプ・強さのメーター・ACTION（クリックで一覧から選ぶ）・EVERY（− +）・SENS（スライダー）
// ・★2026-11-27 ARDUINO（PLX_ARDUINO）：ON / OFF・つながっているか・TEST・HOLD（光る長さ）
//     LED 1〜7 のボタンをクリックして、どの音で光るかを選ぶ（OFF / KICK … BASS / BEAT）。光っている LED はボタンも光る
//     ARDUINO の設定は data/plx_arduino.json に保存される
// ・★2026-11-27 BLENDER（PLX_BLENDER）：ON / OFF・MODE（SOLID / WIRE / SOLID+WIRE）・読み込んだデータ・TRIGGER（どの音でふくらむか）・PULSE（ふくらむ量）・SIZE
//     data/plx_blender.json に保存される
// ・★2026-12-01 PAD（PLX_PAD）：PS2 コントローラーの状態・最後に押したボタン・LEARN（ボタンの並びを覚える）
// ・★2026-11-27 スクロール：ウインドウが低い時（横長の画面など）は、ホイール / トラックパッド・右端のバーで上下に動かせる
//     中身は PLX_CONTROL_H の高さで並べる。ウインドウを高くすればスクロールなしで全部見える
//     SENS をホイールで変える時は shift を押しながら
// ・変えた設定は PLX_SOUND と同じ data/plx_sound.json に保存される
// ・このウインドウは閉じられない（映像のウインドウを ESC / ⌘Q で閉じると全部終わる）
// ・PLX_CONTROL_ENABLED = false でこのウインドウを出さない（V キーのパネルは使える）
// =====================================================

final boolean PLX_CONTROL_ENABLED = true;
final int PLX_CONTROL_W = 480;
final int PLX_CONTROL_H = 900; // ★2026-12-01 PAD の段を足して 864 → 900
final int PLX_PREVIEW_EVERY = 5; // ★何フレームに1回プレビューを送るか（大きいほど本体が軽い。2026-11-27 3 → 5）

final int PLX_CONTROL_OPEN_FRAME = 60; // ★映像が動き出してから何フレーム後に操作画面を開くか

PlxControl plxControl;
boolean plxControlWanted = false;

// setup() の最後で呼ぶ（ここでは開かない。setup 中にウインドウを作ると Mac の JOGL が
// "Waited 5000ms" で止まるので、映像が動き出してから別スレッドで開く）
void plxControlSetup() {
  plxControlWanted = PLX_CONTROL_ENABLED;
}

void plxControlOpen() {
  plxControlWanted = false;
  plxControl = new PlxControl();
  Thread t = new Thread(new Runnable() {
    public void run() {
      try {
        PApplet.runSketch(new String[] { "PLX_CONTROL" }, plxControl);
      } catch (Throwable e) {
        println("[CONTROL] Cannot open the control window: " + e);
      }
    }
  }, "PLX_CONTROL_OPEN");
  t.setDaemon(true);
  t.start();
}

// draw() の一番最後（plxSoundOverlay の中）で呼ぶ：プレビュー用に今の画面を渡す
void plxControlCapture() {
  if (plxControlWanted && frameCount >= PLX_CONTROL_OPEN_FRAME) plxControlOpen();
  if (plxControl == null || !plxControl.previewOn) return;
  if (frameCount % PLX_PREVIEW_EVERY != 0) return;
  if (plxControl.newFrame != null) return; // まだ前のを受け取っていない
  plxControl.newFrame = get();
}

int plxMainWidth() { return width; }
int plxMainHeight() { return height; }
float plxMainFrameRate() { return frameRate; }

class PlxControl extends PApplet {
  // プレビュー
  volatile PImage newFrame = null;
  PImage preview = null;
  volatile boolean previewOn = true;
  int pvCount = 0, pvStart = 0;
  float pvFps = 0;

  // 操作中
  int dragSlider = -1;     // 0〜6 = SENS / 10 = GAIN
  int menuRow = -1;        // ACTION の一覧を開いている行（-1 = なし / 99 = 入力の機器）
  float menuX, menuY;
  int hoverRow = -1;

  PFont fB, fM, fS;

  // 色
  final int BG = 0xFF14161A, PANEL = 0xFF1E2127, LINE = 0xFF2A2E36, TXT = 0xFFE6E6E6, DIM = 0xFF8A919C;
  final int ACC = 0xFF5AD2FF, ORANGE = 0xFFFF9A2A, GREEN = 0xFF5AE68C, RED = 0xFFF05A5A;

  public void settings() {
    // ★画面に入りきらない時は、入る高さで開く（残りはスクロールで見る）
    int h = PLX_CONTROL_H;
    if (displayHeight > 200) h = Math.min(h, displayHeight - 90);
    size(PLX_CONTROL_W, Math.max(360, h));
    pixelDensity(displayDensity());
  }

  public void setup() {
    surface.setTitle("PLX CONTROL");
    surface.setResizable(true);
    frameRate(24); // ★2026-11-27 30 → 24（軽量化）
    fB = createFont("SansSerif.bold", 14, true);
    fM = createFont("SansSerif", 12, true);
    fS = createFont("SansSerif", 10, true);
    pvStart = millis();
  }

  // ★このウインドウを閉じても PLX は終わらない
  public void exit() {
  }

  // ---------------------------------------------------
  // 画面の区切り（幅に合わせて伸びる）
  // ---------------------------------------------------
  float topH() { return 36; }
  float pvX() { return 10; }
  float pvY() { return topH() + 6; }
  float pvW() { return width - 20; }
  float pvH() {
    int mw = plxMainWidth(), mh = plxMainHeight();
    float h = (mw > 0 && mh > 0) ? pvW() * mh / (float)mw : pvW() * 9 / 16.0f;
    return Math.min(h, ch() * 0.22f); // ★2026-11-27 ARDUINO の段のぶん小さく（0.27 → 0.22）
  }
  float infoY() { return pvY() + pvH() + 8; }
  float rowsY() { return infoY() + 290; } // ★2026-12-01 PAD の段のぶん下へ（254 → 290） // ★2026-11-27 ARDUINO・BLENDER の段を足して、3D の段を外した
  float rowH() { return Math.max(46, Math.min(64, (ch() - rowsY() - 40) / 7.0f)); }
  float rowY(int k) { return rowsY() + k * rowH(); }

  // 行の中の位置
  float actX() { return 118; }
  float actW() { return width - 118 - 112 - 52; }
  float pushX() { return actX() + actW() + 6; }
  // 3D のスライダー（4つ横並び）
  float evX() { return width - 102; }
  // ★ARDUINO の段
  float ardY() { return infoY() + 130; }
  float ledY() { return infoY() + 162; }
  float[] btnArd() { return new float[] { 76, ardY() - 10, 50, 20 }; }
  float[] btnTest() { return new float[] { width - 176, ardY() - 10, 48, 20 }; }
  float holdX() { return width - 104; }
  // ★BLENDER の段
  float blY1() { return infoY() + 198; }
  float blY2() { return infoY() + 224; }
  float[] btnBlMotion() { return new float[] { 238, blY1() - 10, 74, 20 }; }
  // ★PAD の段
  float padY() { return infoY() + 258; }
  float[] btnLearn() { return new float[] { width - 82, padY() - 10, 70, 20 }; }
  float[] btnBlend() { return new float[] { 76, blY1() - 10, 50, 20 }; }
  float[] btnTrig() { return new float[] { 76, blY2() - 10, 84, 20 }; }
  float[] btnBlMode() { return new float[] { 134, blY1() - 10, 96, 20 }; }
  float pulseX() { return 226; }
  float sizeX() { return width - 104; }
  float ledGW() { return (width - 24) / (float)LED_COUNT; }
  float[] btnLed(int i) { return new float[] { 12 + i * ledGW(), ledY() - 12, ledGW() - 4, 24 }; }
  float sensX() { return width * 0.52f; }
  float sensW() { return width - sensX() - 14; }
  float lvlX() { return 30; }
  float lvlW() { return sensX() - 30 - 56; }

  // 上の行のボタン
  float[] btnSound() { return new float[] { width - 210, 7, 92, 22 }; }
  float[] btnBpm() { return new float[] { width - 110, 7, 100, 22 }; }
  float[] btnInput() { return new float[] { 64, infoY(), width - 64 - 190, 22 }; }
  float[] sldGain() { return new float[] { width - 100, infoY() + 11, 88 }; }
  float[] btnOutput() { return new float[] { 64, infoY() + 30, width - 64 - 206, 22 }; }
  float[] btnMonitor() { return new float[] { width - 196, infoY() + 30, 74, 22 }; }
  float[] sldVol() { return new float[] { width - 68, infoY() + 41, 56 }; }
  float[] btnGrid() { return new float[] { 96, infoY() + 88, 40, 20 }; }
  float gridStepX() { return 146; }   // − 値 + の左端
  float holdStepX() { return width - 104; }

  boolean in(float[] r, float px, float py) {
    return px >= r[0] && px <= r[0] + r[2] && py >= r[1] && py <= r[1] + r[3];
  }

  // ---------------------------------------------------
  // 描く
  // ---------------------------------------------------
  // ---------------------------------------------------
  // ★スクロール（中身は ch() の高さ。ウインドウがそれより低い時だけ動かせる）
  // ---------------------------------------------------
  float scrollY = 0;
  boolean dragBar = false;
  float barGrab = 0;
  final float BAR_W = 8;

  float ch() { return Math.max(height, PLX_CONTROL_H); }   // 中身の高さ
  float maxScroll() { return Math.max(0, ch() - height); }
  float viewH() { return height - 30; }                     // フッターを除いた見える高さ
  float[] barRect() {
    float track = viewH();
    float h = Math.max(30, track * track / (track + maxScroll()));
    float y = maxScroll() > 0 ? (track - h) * scrollY / maxScroll() : 0;
    return new float[] { width - BAR_W - 2, y, BAR_W, h };
  }
  boolean onBar(float x, float y) { return maxScroll() > 0 && x >= width - BAR_W - 3 && y < viewH(); }

  // マウスの位置を中身の座標にして fn を呼ぶ（mouseY を一時的にずらす）
  int realMouseY;
  void toContent() { realMouseY = mouseY; mouseY = mouseY + round(scrollY); }
  void toWindow() { mouseY = realMouseY; }

  public void draw() {
    scrollY = constrain(scrollY, 0, maxScroll());
    background(BG);
    takePreview();
    toContent();
    hoverRow = -1;
    if (realMouseY < viewH()) for (int k = 0; k < 7; k++) if (mouseY >= rowY(k) && mouseY < rowY(k) + rowH()) hoverRow = k;

    pushMatrix();
    translate(0, -round(scrollY));
    drawTop();
    drawPreview();
    drawInfo();
    for (int k = 0; k < 7; k++) drawRow(k);
    if (menuRow >= 0) drawMenu();
    popMatrix();
    toWindow();
    drawFooter();
    drawScrollBar();
  }

  void drawScrollBar() {
    if (maxScroll() <= 0) return;
    float[] b = barRect();
    noStroke();
    fill(0xFF1E2127);
    rect(b[0], 0, b[2], viewH(), 4);
    fill(dragBar || onBar(mouseX, mouseY) ? 0xFFB0B6C0 : 0xFF6A707A);
    rect(b[0], b[1], b[2], b[3], 4);
  }

  void takePreview() {
    PImage fr = newFrame;
    if (fr != null) {
      try {
        fr.resize(Math.max(1, round(pvW())), Math.max(1, round(pvH())));
        preview = fr;
      } catch (Exception e) {
      }
      newFrame = null;
      pvCount++;
    }
    if (millis() - pvStart > 1000) {
      pvFps = pvCount * 1000.0f / (millis() - pvStart);
      pvCount = 0;
      pvStart = millis();
    }
  }

  void button(float[] r, String label, boolean on, int onCol) {
    boolean hov = in(r, mouseX, mouseY);
    noStroke();
    fill(on ? onCol : (hov ? 0xFF3A3F49 : 0xFF2C3038));
    rect(r[0], r[1], r[2], r[3], 5);
    fill(on ? 0xFF101010 : TXT);
    textFont(fS);
    textAlign(CENTER, CENTER);
    text(label, r[0] + r[2] * 0.5f, r[1] + r[3] * 0.5f - 1);
  }

  void drawTop() {
    noStroke();
    fill(0xFF0E0F12);
    rect(0, 0, width, topH());
    fill(TXT);
    textFont(fB);
    textAlign(LEFT, CENTER);
    text("PLX CONTROL", 12, topH() * 0.5f);
    button(btnSound(), sndOn ? "SOUND ON" : "SOUND OFF", sndOn, GREEN);
    button(btnBpm(), sndBpmAuto ? "BPM AUTO ON" : "BPM AUTO OFF", sndBpmAuto, ACC);
  }

  void drawPreview() {
    float x = pvX(), y = pvY(), w = pvW(), h = pvH();
    noStroke();
    fill(0);
    rect(x, y, w, h);
    if (previewOn && preview != null) {
      image(preview, x, y, w, h);
    } else {
      fill(DIM);
      textFont(fM);
      textAlign(CENTER, CENTER);
      text(previewOn ? "Waiting for video..." : "Preview OFF (click to turn on)", x + w * 0.5f, y + h * 0.5f);
    }
    String s = previewOn ? "PREVIEW " + round(pvFps) + " fps" : "PREVIEW OFF";
    textFont(fS);
    float tw = textWidth(s) + 12;
    fill(0, 160);
    rect(x + w - tw - 4, y + 4, tw, 16, 3);
    fill(220);
    textAlign(RIGHT, CENTER);
    text(s, x + w - 10, y + 11);
  }

  void drawInfo() {
    float y = infoY();
    textFont(fS);
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("INPUT", 12, y + 11);
    float[] b = btnInput();
    boolean hov = in(b, mouseX, mouseY);
    noStroke();
    fill(hov || menuRow == 99 ? 0xFF3A3F49 : 0xFF2C3038);
    rect(b[0], b[1], b[2], b[3], 5);
    fill(plxSound.ok ? TXT : RED);
    textFont(fM);
    String dn = plxSound.ok ? plxSound.status : "not working: " + plxSound.status;
    while (textWidth(dn) > b[2] - 26 && dn.length() > 3) dn = dn.substring(0, dn.length() - 1);
    text(dn, b[0] + 8, b[1] + 11);
    fill(DIM);
    text("▾", b[0] + b[2] - 14, b[1] + 11);

    // GAIN
    float[] g = sldGain();
    textFont(fS);
    fill(DIM);
    textAlign(RIGHT, CENTER);
    text("GAIN " + nf(sndGain, 1, 2), g[0] - 8, g[1]);
    slider(g[0], g[1], g[2], gainNorm(), dragSlider == 10, ACC);

    // OUTPUT（MONITOR：PLX からスピーカーへ出して、音量をここで変える）
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("OUTPUT", 12, y + 41);
    float[] ob = btnOutput();
    noStroke();
    fill(in(ob, mouseX, mouseY) || menuRow == 98 ? 0xFF3A3F49 : 0xFF2C3038);
    rect(ob[0], ob[1], ob[2], ob[3], 5);
    textFont(fM);
    fill(TXT);
    String on = plxSound.outName();
    while (textWidth(on) > ob[2] - 26 && on.length() > 3) on = on.substring(0, on.length() - 1);
    text(on, ob[0] + 8, ob[1] + 11);
    fill(DIM);
    text("\u25BE", ob[0] + ob[2] - 14, ob[1] + 11);
    button(btnMonitor(), sndMonitor ? "MONITOR ON" : "MONITOR OFF", sndMonitor, GREEN);
    float[] v = sldVol();
    textFont(fS);
    fill(DIM);
    textAlign(RIGHT, CENTER);
    text("VOL " + round(sndVolume * 100) + "%", v[0] - 10, v[1]);
    slider(v[0], v[1], v[2], volToNorm(sndVolume), dragSlider == 11, sndVolume > 1.001f ? ORANGE : (sndMonitor ? GREEN : 0xFF6A707A));

    // BPM・ベースの音
    textAlign(LEFT, CENTER);
    textFont(fM);
    fill(ACC);
    text(plxSound.bpmText(), 12, y + 66);
    fill(DIM);
    text("BASS NOTE  " + plxSound.noteName(plxSound.bassHz), width * 0.42f, y + 66);
    textFont(fS);
    textAlign(RIGHT, CENTER);
    text("VIDEO " + nf(plxMainFrameRate(), 1, 1) + " fps", width - 14, y + 66);

    // GRID SHUFFLE / COLOR HOLD
    float gy = y + 98;
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("GRID SHUFFLE", 12, gy);
    button(btnGrid(), sndGridOn ? "ON" : "OFF", sndGridOn, GREEN);
    stepButton(gridStepX(), gy, "\u2212");
    fill(sndGridOn ? TXT : DIM);
    textFont(fS);
    textAlign(CENTER, CENTER);
    text(sndGridEvery + " beat" + (sndGridEvery > 1 ? "s" : ""), gridStepX() + 46, gy);
    stepButton(gridStepX() + 72, gy, "+");
    textAlign(RIGHT, CENTER);
    fill(DIM);
    text("COLOR HOLD", holdStepX() - 6, gy);
    stepButton(holdStepX(), gy, "\u2212");
    fill(TXT);
    textAlign(CENTER, CENTER);
    text(sndColorHold + " beats", holdStepX() + 46, gy);
    stepButton(holdStepX() + 72, gy, "+");
    textAlign(LEFT, CENTER);

    // ★2026-11-27 3D（TILT / DEPTH / FOG / ORBIT）のスライダーは外した（LC のノブだけで動かす）
    drawArduino();
    drawBlender();
    drawPad();
    textFont(fS);
    fill(DIM);
    textAlign(LEFT, CENTER);
    // 見出し
    text("SOUND", 30, rowsY() - 8);
    text("ACTION", actX(), rowsY() - 8);
    text("PUSH", pushX() + 6, rowsY() - 8);
    text("EVERY", evX() + 14, rowsY() - 8);
    stroke(LINE);
    line(10, rowsY() - 1, width - 10, rowsY() - 1);
    noStroke();
  }

  // ★ARDUINO（PLX_ARDUINO）：ON/OFF・状態・TEST・HOLD と、LED 1〜7 の音
  void drawArduino() {
    float ay = ardY();
    stroke(LINE);
    line(10, ay - 20, width - 10, ay - 20);
    noStroke();
    textFont(fS);
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("ARDUINO", 12, ay);
    button(btnArd(), ardOn ? "ON" : "OFF", ardOn, GREEN);
    // 状態
    String st = ardOn ? plxArduino.status : "OFF";
    // ★PLX_WIFI 7×7 基板が Wi-Fi で見つかっていればそれを表示（USB の Arduino もつながっていれば + USB）
    if (ardOn && plxWifi.connected) st = "WiFi " + plxWifi.boardIp + (plxArduino.connected ? " + USB" : "");
    textFont(fS);
    fill(!ardOn ? DIM : ((plxArduino.connected || plxWifi.connected) ? GREEN : 0xFFFFC040));
    float sx = btnArd()[0] + btnArd()[2] + 8, sw = btnTest()[0] - 8 - sx;
    while (textWidth(st) > sw && st.length() > 3) st = st.substring(0, st.length() - 1);
    textAlign(LEFT, CENTER);
    text(st, sx, ay);
    button(btnTest(), "TEST", plxArduino.testStart >= 0, ORANGE);
    // HOLD（光る長さ）
    stepButton(holdX(), ay, "\u2212");
    fill(TXT);
    textFont(fS);
    textAlign(CENTER, CENTER);
    text(ledHoldMs + " ms", holdX() + 46, ay);
    stepButton(holdX() + 72, ay, "+");
    // LED 1〜7
    int lit = plxArduino.shownMask | plxWifi.shownMask; // ★PLX_WIFI
    for (int i = 0; i < LED_COUNT; i++) {
      float[] r = btnLed(i);
      boolean on = (lit & (1 << i)) != 0;
      boolean hov = in(r, mouseX, mouseY) || menuRow == 100 + i;
      noStroke();
      fill(on ? 0xFFFFD24A : (hov ? 0xFF3A3F49 : 0xFF2C3038));
      rect(r[0], r[1], r[2], r[3], 5);
      textFont(fS);
      textAlign(CENTER, CENTER);
      fill(on ? 0xFF101010 : (ledSrc[i] == LED_SRC_OFF ? DIM : TXT));
      text((i + 1) + " " + LED_SRC_NAMES[ledSrc[i]], r[0] + r[2] * 0.5f, r[1] + r[3] * 0.5f - 1);
    }
  }

  // ★BLENDER（PLX_BLENDER）
  void drawBlender() {
    float y1 = blY1(), y2 = blY2();
    stroke(LINE);
    line(10, y1 - 18, width - 10, y1 - 18);
    noStroke();
    textFont(fS);
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("BLENDER", 12, y1);
    button(btnBlend(), blendOn ? "ON" : "OFF", blendOn, GREEN);
    // MODE
    float[] mb = btnBlMode();
    noStroke();
    fill(in(mb, mouseX, mouseY) || menuRow == 201 ? 0xFF3A3F49 : 0xFF2C3038);
    rect(mb[0], mb[1], mb[2], mb[3], 5);
    fill(TXT);
    textFont(fS);
    textAlign(LEFT, CENTER);
    text(BLENDER_MODE_NAMES[blendMode3d], mb[0] + 8, y1);
    fill(DIM);
    text("\u25BE", mb[0] + mb[2] - 14, y1);
    // MOTION（FLOAT / TOP）
    float[] mo = btnBlMotion();
    noStroke();
    fill(in(mo, mouseX, mouseY) || menuRow == 202 ? 0xFF3A3F49 : 0xFF2C3038);
    rect(mo[0], mo[1], mo[2], mo[3], 5);
    fill(TXT);
    textFont(fS);
    textAlign(LEFT, CENTER);
    text(BLENDER_MOTION_NAMES[blendMotion], mo[0] + 8, y1);
    fill(DIM);
    text("\u25BE", mo[0] + mo[2] - 14, y1);
    String st = blendOn ? plxBlender.status : "OFF";
    fill(!blendOn ? DIM : (plxBlender.shape != null && !plxBlender.loading ? TXT : 0xFFFFC040));
    float sx = mo[0] + mo[2] + 8, sw = width - 12 - sx;
    textFont(fS);
    while (textWidth(st) > sw && st.length() > 3) st = st.substring(0, st.length() - 1);
    textAlign(LEFT, CENTER);
    text(st, sx, y1);
    // ふくらんでいる時に光るランプ
    float pe = plxBlender.pulseEnv;
    fill(lerpColor(0xFF3A3A3A, ORANGE, pe));
    ellipse(60, y2, 8 + 4 * pe, 8 + 4 * pe);
    fill(DIM);
    text("TRIG", 12, y2);
    float[] tb = btnTrig();
    fill(in(tb, mouseX, mouseY) || menuRow == 200 ? 0xFF3A3F49 : 0xFF2C3038);
    rect(tb[0], tb[1], tb[2], tb[3], 5);
    fill(blendTrig == BLENDER_TRIG_NAMES.length - 1 ? DIM : TXT);
    textFont(fS);
    text(BLENDER_TRIG_NAMES[blendTrig], tb[0] + 8, y2);
    fill(DIM);
    text("\u25BE", tb[0] + tb[2] - 14, y2);
    textAlign(RIGHT, CENTER);
    text("PULSE", pulseX() - 6, y2);
    stepButton(pulseX(), y2, "\u2212");
    fill(TXT);
    textFont(fS);
    textAlign(CENTER, CENTER);
    text(round(blendPulse * 100) + "%", pulseX() + 46, y2);
    stepButton(pulseX() + 72, y2, "+");
    textFont(fS);
    fill(DIM);
    textAlign(RIGHT, CENTER);
    text("SIZE", sizeX() - 6, y2);
    stepButton(sizeX(), y2, "\u2212");
    fill(TXT);
    textFont(fS);
    textAlign(CENTER, CENTER);
    text(round(blendSize * 100) + "%", sizeX() + 46, y2);
    stepButton(sizeX() + 72, y2, "+");
  }

  // ★PAD（PLX_PAD）
  void drawPad() {
    float y = padY();
    stroke(LINE);
    line(10, y - 16, width - 10, y - 16);
    noStroke();
    textFont(fS);
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("PAD", 12, y);
    // 最後に押したボタン（1 秒だけ光る）
    boolean recent = plxPad.lastPressed >= 0 && System.nanoTime() / 1000000L - plxPad.lastPressedMs < 1000;
    fill(recent ? ORANGE : 0xFF2C3038);
    rect(48, y - 10, 52, 20, 5);
    fill(recent ? 0xFF101010 : DIM);
    textAlign(CENTER, CENTER);
    text(plxPad.lastPressed >= 0 ? PAD_BTN_NAMES[plxPad.lastPressed] : "-", 74, y - 1);
    // 状態 / LEARN の指示
    boolean learning = plxPad.learnStep >= 0;
    String st = learning ? plxPad.learnPrompt() : plxPad.status;
    fill(learning ? ORANGE : (plxPad.connected ? GREEN : 0xFFFFC040));
    textAlign(LEFT, CENTER);
    float sx = 108, sw = btnLearn()[0] - 8 - sx;
    while (textWidth(st) > sw && st.length() > 3) st = st.substring(0, st.length() - 1);
    text(st, sx, y);
    button(btnLearn(), learning ? "CANCEL" : "LEARN", learning, ORANGE);
  }

  int holdStep(int v, int dir) {
    int st = (dir > 0 ? v : v - 1) < 100 ? 10 : 50;
    return constrain(v + dir * st, LED_HOLD_MIN, LED_HOLD_MAX);
  }

  float gainNorm() {
    // 0.1〜10 を対数で
    return constrain((float)(Math.log(sndGain / 0.1) / Math.log(100)), 0, 1);
  }

  void setGainNorm(float n) {
    sndGain = (float)(0.1 * Math.pow(100, constrain(n, 0, 1)));
  }

  void slider(float x, float y, float w, float v, boolean active, int col) {
    noStroke();
    fill(0xFF2C3038);
    rect(x, y - 3, w, 6, 3);
    fill(col);
    rect(x, y - 3, w * constrain(v, 0, 1), 6, 3);
    fill(active ? 0xFFFFFFFF : 0xFFD0D0D0);
    ellipse(x + w * constrain(v, 0, 1), y, active ? 14 : 12, active ? 14 : 12);
  }

  void drawRow(int k) {
    float y = rowY(k), h = rowH();
    float l1 = y + h * 0.32f, l2 = y + h * 0.72f;
    noStroke();
    if (k == hoverRow) { fill(255, 10); rect(6, y + 1, width - 12, h - 2, 6); }
    stroke(LINE);
    line(10, y + h, width - 10, y + h);
    noStroke();

    // ランプ（聞こえた瞬間に光る）
    float lamp = (float)Math.exp(-(System.currentTimeMillis() - plxSound.hitWall[k]) / 150.0);
    fill(lerpColor(0xFF3A3A3A, ORANGE, lamp));
    ellipse(17, l1, 12 + 4 * lamp, 12 + 4 * lamp);
    fill(TXT);
    textFont(fB);
    textAlign(LEFT, CENTER);
    text(SND_NAMES[k], 30, l1);

    // ACTION（クリックで一覧）
    float ax = actX(), aw = actW();
    boolean hov = mouseX >= ax && mouseX <= ax + aw && mouseY >= l1 - 11 && mouseY <= l1 + 11;
    fill(menuRow == k || hov ? 0xFF3A3F49 : 0xFF2C3038);
    rect(ax, l1 - 11, aw, 22, 5);
    fill(sndAction[k] == SA_OFF ? DIM : TXT);
    textFont(fM);
    text(SND_ACTIONS[sndAction[k]], ax + 8, l1);
    fill(DIM);
    text("▾", ax + aw - 14, l1);

    // PUSH（3D：鳴ったらタイルを手前へ。DEPTH が 0 の時は効かない）
    float[] pb = { pushX(), l1 - 10, 42, 20 };
    button(pb, sndPush[k] ? "ON" : "OFF", sndPush[k], 0xFFB48CFF);

    // EVERY（− 値 +）
    float ex = evX();
    stepButton(ex, l1, "−");
    fill(TXT);
    textFont(fM);
    textAlign(CENTER, CENTER);
    text(sndEvery[k] == 1 ? "every" : "1/" + sndEvery[k], ex + 46, l1);
    stepButton(ex + 72, l1, "+");

    // LEVEL メーター
    textFont(fS);
    textAlign(LEFT, CENTER);
    fill(DIM);
    text("LEVEL", 30, l2);
    float lx = lvlX() + 36, lw = lvlW() - 36 + 56 - 8;
    lw = Math.max(40, sensX() - 46 - lx);
    fill(0xFF2C3038);
    rect(lx, l2 - 4, lw, 8, 3);
    int mc = (k == SK_KICK || k == SK_TOM || k == SK_BASS) ? ORANGE : (k <= SK_CLAP ? 0xFFF0C83C : ACC);
    fill(mc);
    rect(lx, l2 - 4, lw * constrain(plxSound.meter[k], 0, 1), 8, 3);

    // SENS スライダー
    fill(DIM);
    textAlign(RIGHT, CENTER);
    text("SENS " + nf(sndSens[k], 1, 2), sensX() - 6 + 0, l2);
    slider(sensX() + 4, l2, sensW() - 4, sndSens[k], dragSlider == k, 0xFFC8C8C8);
  }

  void stepButton(float x, float cy, String s) {
    boolean hov = mouseX >= x && mouseX <= x + 20 && mouseY >= cy - 10 && mouseY <= cy + 10;
    noStroke();
    fill(hov ? 0xFF3A3F49 : 0xFF2C3038);
    rect(x, cy - 10, 20, 20, 4);
    fill(TXT);
    textFont(fM);
    textAlign(CENTER, CENTER);
    text(s, x + 10, cy - 1);
  }

  void drawFooter() {
    float y = height - 30;
    noStroke();
    fill(0xFF0E0F12);
    rect(0, y, width, 30);
    fill(DIM);
    textFont(fS);
    textAlign(LEFT, CENTER);
    String warn = plxMonitorWarning();
    if (warn != null) {
      fill(0xFFFFC040);
      text("\u26A0 " + warn, 12, y + 15);
    } else {
      text("Click ACTION to choose. Drag SENS / GAIN. Quit: ESC or ⌘Q in the video window.", 12, y + 15);
    }
  }

  // ACTION / 入力の一覧
  String[] menuItems() {
    if (menuRow == 99) return plxSound.devNames.array();
    if (menuRow == 98) return plxSound.outNames.array();
    if (menuRow == 200) return BLENDER_TRIG_NAMES; // ★BLENDER の TRIGGER
    if (menuRow == 201) return BLENDER_MODE_NAMES; // ★BLENDER の MODE
    if (menuRow == 202) return BLENDER_MOTION_NAMES; // ★BLENDER の MOTION
    if (menuRow >= 100) return LED_SRC_NAMES; // ★LED の音
    return SND_ACTIONS;
  }

  float menuW() {
    if (menuRow >= 100) return 110;
    return menuRow >= 98 ? Math.max(btnInput()[2], 200) : actW();
  }
  float menuLeft() { return Math.max(4, Math.min(menuX, width - menuW() - 4)); }
  float itemH() { return 22; }
  float menuTop() {
    float h = itemH() * menuItems().length;
    float y = menuY;
    if (y + h > ch() - 34) y = Math.max(40, ch() - 34 - h);
    return y;
  }

  void drawMenu() {
    String[] items = menuItems();
    float x = menuLeft(), y = menuTop(), w = menuW(), ih = itemH();
    noStroke();
    fill(0, 140);
    rect(x + 3, y + 4, w, ih * items.length, 6);
    fill(0xFF262A31);
    rect(x, y, w, ih * items.length, 6);
    textFont(fM);
    textAlign(LEFT, CENTER);
    int cur = (menuRow == 99) ? plxSound.curDev : (menuRow == 98 ? plxSound.curOut : (menuRow == 200 ? blendTrig : menuRow == 201 ? blendMode3d : menuRow == 202 ? blendMotion : (menuRow >= 100 ? ledSrc[menuRow - 100] : sndAction[menuRow])));
    for (int i = 0; i < items.length; i++) {
      float iy = y + i * ih;
      boolean hov = mouseX >= x && mouseX <= x + w && mouseY >= iy && mouseY < iy + ih;
      if (hov) { fill(0xFF3E7FA8); rect(x + 2, iy + 1, w - 4, ih - 2, 4); }
      fill(i == cur ? ACC : TXT);
      text((i == cur ? "✓ " : "   ") + items[i], x + 8, iy + ih * 0.5f);
    }
  }

  // ---------------------------------------------------
  // マウス
  // ---------------------------------------------------
  public void mousePressed() {
    // ★スクロールバー
    if (menuRow < 0 && onBar(mouseX, mouseY)) {
      float[] b = barRect();
      dragBar = true;
      if (mouseY >= b[1] && mouseY <= b[1] + b[3]) barGrab = mouseY - b[1];
      else { barGrab = b[3] * 0.5f; dragBarTo(mouseY); }
      return;
    }
    if (mouseY >= viewH() && menuRow < 0) return; // フッター
    toContent();
    try { pressContent(); } finally { toWindow(); }
  }

  void dragBarTo(float my) {
    float[] b = barRect();
    float track = viewH() - b[3];
    if (track > 0) scrollY = constrain((my - barGrab) / track * maxScroll(), 0, maxScroll());
  }

  void pressContent() {
    if (menuRow >= 0) {
      String[] items = menuItems();
      float x = menuLeft(), y = menuTop(), w = menuW(), ih = itemH();
      if (mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY < y + ih * items.length) {
        int i = (int)((mouseY - y) / ih);
        if (menuRow == 99) {
          plxSound.requestDev = i;
        } else if (menuRow == 98) {
          plxSound.requestOut = i;
        } else if (menuRow == 202) {
          blendMotion = i;
          println("[BLENDER] MOTION: " + BLENDER_MOTION_NAMES[i]);
          plxBlenderSave();
        } else if (menuRow == 201) {
          blendMode3d = i;
          println("[BLENDER] MODE: " + BLENDER_MODE_NAMES[i]);
          plxBlenderSave();
        } else if (menuRow == 200) {
          blendTrig = i;
          println("[BLENDER] TRIGGER: " + BLENDER_TRIG_NAMES[i]);
          plxBlenderSave();
        } else if (menuRow >= 100) {
          int led = menuRow - 100;
          ledSrc[led] = i;
          println("[ARDUINO] LED " + (led + 1) + ": " + LED_SRC_NAMES[i]);
          plxArduino.flash(led); // 選んだ LED を一瞬光らせる
          plxArduinoSave();
        } else {
          sndAction[menuRow] = i;
          println("[SOUND] " + SND_NAMES[menuRow] + ": " + SND_ACTIONS[i]);
          plxSound.saveSettings();
        }
      }
      menuRow = -1;
      return;
    }

    if (in(btnSound(), mouseX, mouseY)) { sndOn = !sndOn; plxSound.saveSettings(); return; }
    if (in(btnBpm(), mouseX, mouseY)) { sndBpmAuto = !sndBpmAuto; plxSound.saveSettings(); return; }
    if (in(btnInput(), mouseX, mouseY)) { menuRow = 99; menuX = btnInput()[0]; menuY = btnInput()[1] + 24; return; }
    if (in(btnOutput(), mouseX, mouseY)) { menuRow = 98; menuX = btnOutput()[0]; menuY = btnOutput()[1] + 24; return; }
    if (in(btnMonitor(), mouseX, mouseY)) {
      sndMonitor = !sndMonitor;
      plxSound.requestReopen = true; // 入力を開き直してスピーカーへ出す / 止める
      return;
    }
    float[] v = sldVol();
    if (mouseX >= v[0] - 8 && mouseX <= v[0] + v[2] + 8 && Math.abs(mouseY - v[1]) < 12) {
      dragSlider = 11;
      sndVolume = normToVol((mouseX - v[0]) / v[2]);
      return;
    }
    // ★ARDUINO
    if (in(btnArd(), mouseX, mouseY)) {
      ardOn = !ardOn;
      println("[ARDUINO] " + (ardOn ? "ON" : "OFF"));
      plxArduinoSave();
      return;
    }
    if (in(btnTest(), mouseX, mouseY)) { plxArduino.testStart = System.nanoTime() / 1000000L; return; }
    if (Math.abs(mouseY - ardY()) <= 10) {
      if (mouseX >= holdX() && mouseX <= holdX() + 20) { ledHoldMs = holdStep(ledHoldMs, -1); plxArduinoSave(); return; }
      if (mouseX >= holdX() + 72 && mouseX <= holdX() + 92) { ledHoldMs = holdStep(ledHoldMs, 1); plxArduinoSave(); return; }
    }
    // ★PAD
    if (in(btnLearn(), mouseX, mouseY)) {
      if (plxPad.learnStep >= 0) plxPad.cancelLearn(); else plxPad.startLearn();
      return;
    }
    // ★BLENDER
    if (in(btnBlend(), mouseX, mouseY)) { blendOn = !blendOn; println("[BLENDER] " + (blendOn ? "ON" : "OFF")); plxBlenderSave(); return; }
    if (in(btnBlMotion(), mouseX, mouseY)) { menuRow = 202; menuX = btnBlMotion()[0]; menuY = btnBlMotion()[1] + 22; return; }
    if (in(btnBlMode(), mouseX, mouseY)) { menuRow = 201; menuX = btnBlMode()[0]; menuY = btnBlMode()[1] + 22; return; }
    if (in(btnTrig(), mouseX, mouseY)) { menuRow = 200; menuX = btnTrig()[0]; menuY = btnTrig()[1] + 22; return; }
    if (Math.abs(mouseY - blY2()) <= 10) {
      if (mouseX >= pulseX() && mouseX <= pulseX() + 20) { blendPulse = constrain(round(blendPulse * 20 - 1) / 20.0f, 0, 1); plxBlenderSave(); return; }
      if (mouseX >= pulseX() + 72 && mouseX <= pulseX() + 92) { blendPulse = constrain(round(blendPulse * 20 + 1) / 20.0f, 0, 1); plxBlenderSave(); return; }
      if (mouseX >= sizeX() && mouseX <= sizeX() + 20) { blendSize = constrain(round(blendSize * 10 - 1) / 10.0f, 0.1f, 3); plxBlenderSave(); return; }
      if (mouseX >= sizeX() + 72 && mouseX <= sizeX() + 92) { blendSize = constrain(round(blendSize * 10 + 1) / 10.0f, 0.1f, 3); plxBlenderSave(); return; }
    }
    for (int i = 0; i < LED_COUNT; i++) {
      if (in(btnLed(i), mouseX, mouseY)) {
        menuRow = 100 + i;
        menuX = btnLed(i)[0];
        menuY = btnLed(i)[1] + 26;
        return;
      }
    }
    float gy = infoY() + 98;
    if (in(btnGrid(), mouseX, mouseY)) { sndGridOn = !sndGridOn; plxSound.saveSettings(); return; }
    if (Math.abs(mouseY - gy) <= 10) {
      float gx = gridStepX(), hx = holdStepX();
      if (mouseX >= gx && mouseX <= gx + 20) { sndGridEvery = Math.max(1, sndGridEvery - 1); plxSound.saveSettings(); return; }
      if (mouseX >= gx + 72 && mouseX <= gx + 92) { sndGridEvery = Math.min(32, sndGridEvery + 1); plxSound.saveSettings(); return; }
      if (mouseX >= hx && mouseX <= hx + 20) { sndColorHold = Math.max(0, sndColorHold - 1); plxSound.saveSettings(); return; }
      if (mouseX >= hx + 72 && mouseX <= hx + 92) { sndColorHold = Math.min(64, sndColorHold + 1); plxSound.saveSettings(); return; }
    }
    float[] g = sldGain();
    if (mouseX >= g[0] - 8 && mouseX <= g[0] + g[2] + 8 && Math.abs(mouseY - g[1]) < 12) {
      dragSlider = 10;
      setGainNorm((mouseX - g[0]) / g[2]);
      return;
    }
    if (mouseX >= pvX() && mouseX <= pvX() + pvW() && mouseY >= pvY() && mouseY <= pvY() + pvH()) {
      previewOn = !previewOn;
      if (!previewOn) preview = null;
      return;
    }

    for (int k = 0; k < 7; k++) {
      float y = rowY(k), h = rowH();
      if (mouseY < y || mouseY >= y + h) continue;
      float l1 = y + h * 0.32f, l2 = y + h * 0.72f;
      // ACTION
      if (mouseX >= actX() && mouseX <= actX() + actW() && Math.abs(mouseY - l1) <= 11) {
        menuRow = k;
        menuX = actX();
        menuY = l1 + 13;
        return;
      }
      // PUSH
      if (mouseX >= pushX() && mouseX <= pushX() + 42 && Math.abs(mouseY - l1) <= 10) {
        sndPush[k] = !sndPush[k];
        plxSound.saveSettings();
        return;
      }
      // EVERY
      float ex = evX();
      if (Math.abs(mouseY - l1) <= 10) {
        if (mouseX >= ex && mouseX <= ex + 20) { sndEvery[k] = Math.max(1, sndEvery[k] - 1); plxSound.saveSettings(); return; }
        if (mouseX >= ex + 72 && mouseX <= ex + 92) { sndEvery[k] = Math.min(16, sndEvery[k] + 1); plxSound.saveSettings(); return; }
      }
      // SENS
      if (mouseX >= sensX() - 4 && Math.abs(mouseY - l2) <= 12) {
        dragSlider = k;
        sndSens[k] = constrain((mouseX - sensX() - 4) / (sensW() - 4), 0, 1);
        return;
      }
    }
  }

  public void mouseDragged() {
    if (dragBar) { dragBarTo(mouseY); return; }
    toContent();
    try { dragContent(); } finally { toWindow(); }
  }

  void dragContent() {
    if (dragSlider == 10) {
      float[] g = sldGain();
      setGainNorm((mouseX - g[0]) / g[2]);
    } else if (dragSlider == 11) {
      float[] v = sldVol();
      sndVolume = normToVol((mouseX - v[0]) / v[2]);
    } else if (dragSlider >= 0 && dragSlider < 7) {
      sndSens[dragSlider] = constrain((mouseX - sensX() - 4) / (sensW() - 4), 0, 1);
    }
  }

  // VOL スライダー：真ん中 = 100%、右端 = SND_VOL_MAX（400%）
  float normToVol(float n) {
    n = constrain(n, 0, 1);
    return n <= 0.5f ? n * 2 : 1 + (n - 0.5f) * 2 * (SND_VOL_MAX - 1);
  }
  float volToNorm(float v) {
    return v <= 1 ? v * 0.5f : 0.5f + (v - 1) / (2 * (SND_VOL_MAX - 1));
  }

  public void mouseReleased() {
    dragBar = false;
    if (dragSlider >= 0) {
      if (dragSlider < 7) println("[SOUND] " + SND_NAMES[dragSlider] + " sens " + nf(sndSens[dragSlider], 1, 2));
      plxSound.saveSettings();
    }
    dragSlider = -1;
  }

  public void mouseWheel(processing.event.MouseEvent e) {
    // shift を押しながら：その行の SENS / 押さない時：スクロール
    if (e.isShiftDown() && hoverRow >= 0 && mouseX >= sensX() - 40) {
      sndSens[hoverRow] = constrain(sndSens[hoverRow] - e.getCount() * 0.02f, 0, 1);
      plxSound.saveSettings();
      return;
    }
    if (menuRow >= 0) return;
    scrollY = constrain(scrollY + e.getCount() * 24, 0, maxScroll());
  }

  public void keyPressed() {
    if (key == ESC) { key = 0; menuRow = -1; }
  }
}
