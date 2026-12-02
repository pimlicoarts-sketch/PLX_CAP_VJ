// =====================================================
// ★PLX_SOUND（2026-11-25）Mac の音を聞き分けて PLX を動かす
// =====================================================
// ・Mac に入ってくる音を 1秒に100回分析して、7種類の音を聞き分ける
//     KICK（キック）/ SNARE（スネア）/ CLAP（クラップ）/ HAT（ハイハット）/
//     OPEN（オープンハット・シンバル：鳴り続けるか見てから決めるので約 90ms 遅れる）/ TOM（タム）/ BASS（ベース）
// ・それぞれに「何をするか（ACTION）」を割り当てる（下の SND_ACTIONS）
// ・曲は全部まざった音なので、同じ高さの音が同時に鳴ると取り違えることがある
//   （合成した曲での試験：キック 96% / スネア・クラップ 100% / ハット 98% / タム 91% / ベース 70%）
//
// ★Mac で鳴っている音（Music・DJ ソフト・YouTube など）を拾うには
//   1. BlackHole 2ch（無料の仮想オーディオ）を入れる
//   2. 「Audio MIDI 設定」で「複数出力装置」を作り、スピーカー（またはイヤホン）と BlackHole 2ch にチェック
//   3. Mac のサウンド出力をその「複数出力装置」にする → 音は今までどおり聞こえて、PLX にも届く
//   4. 名前に BlackHole がある入力を起動時に自動で選ぶ（I キーで切り替え）
//   ※初めての時、Mac が「マイクへのアクセス」を聞いてくるので許可する
//
// ★操作（画面の文字は英語）
//   V        ：メーター・設定パネルを出す / 消す（起動時は消えている＝OBS に映らない）
//   A        ：音の連動 ON / OFF
//   B        ：BPM AUTO（キックの間隔から BPM を出す）ON / OFF。OFF の時はその時の BPM のまま
//              ★2026-11-27 CC#012 は BPM ではなく ZOOM になった（PLX_ZOOM）
//   I        ：入力の機器を次へ
//   [ ]      ：パネルの行（楽器）を選ぶ
//   , .      ：選んだ行の ACTION を変える
//   - =      ：選んだ行の感度（SENS）を下げる / 上げる
//   ; '      ：選んだ行の間隔（EVERY：何回に1回動かすか）を減らす / 増やす
//   9 0      ：入力のゲインを下げる / 上げる
//   感度はマウスの PLX CONTROL（SENS スライダー）で。CC#031 / 034 / 035 は 3D に移した（PLX_3D）
//   設定は変えるたびに data/plx_sound.json に保存され、次の起動で読み込まれる
//
// ★2026-11-27 聞こえた音で Arduino の LED も光らせる（PLX_ARDUINO タブ。「★PLX_ARDUINO」で検索）
//
// ★必要なライブラリ：Sound（ツール → ライブラリを管理 → "Sound"。Processing Foundation の 2.4 以上）
// =====================================================

import processing.sound.*;

final String SND_INPUT_HINT = "BlackHole"; // ★名前にこれが入っている入力を最初に選ぶ
final int SND_RATE = 100;                  // ★1秒に何回分析するか
final int SND_BANDS = 1024;                // FFT の帯の数（窓 2048 サンプル ≒ 46ms）
final String SND_FILE = "plx_sound.json";
// ★2026-11-27 音が飛ぶ対策：音の入出力のためておく時間（秒）。大きいほど飛びにくいが、MONITOR の音が少し遅れる
//   （ライブラリの最初の値は 出力 0.04 秒 / 入力 0.1 秒。映像が重い瞬間に出力が足りなくなって音が飛んでいた）
final double SND_OUT_LATENCY = 0.12;
final double SND_IN_LATENCY = 0.12;

// 楽器
final int SK_KICK = 0, SK_SNARE = 1, SK_CLAP = 2, SK_HAT = 3, SK_OPEN = 4, SK_TOM = 5, SK_BASS = 6;
final String[] SND_NAMES = { "KICK", "SNARE", "CLAP", "HAT", "OPEN", "TOM", "BASS" };

// 動かし方（ACTION）
final int SA_OFF = 0, SA_BEAT = 1, SA_RIP_CENTER = 2, SA_RIP_QUAD = 3, SA_RIP_CENTER_HI = 4, SA_RIP_QUAD_HI = 5,
          SA_RIP_RANDOM = 6, SA_ACCENT = 7, SA_NEXT_COLOR = 8, SA_NOTE_COLOR = 9, SA_GRID_SHUFFLE = 10;
final String[] SND_ACTIONS = {
  "OFF",                 // 何もしない
  "BEAT SYNC",           // タイルの入れ替え（ビート）をこの瞬間にそろえる
  "RIPPLE CENTER",       // 波紋：画面の真ん中から（パッド7と同じ）
  "RIPPLE QUAD",         // 波紋：4つの区画から（パッド8と同じ）
  "RIPPLE CENTER HI",    // 光る波紋：真ん中から（パッド15と同じ）
  "RIPPLE QUAD HI",      // 光る波紋：4つの区画から（パッド16と同じ）
  "RIPPLE RANDOM",       // 4種類の波紋からランダム
  "ACCENT",              // タイルを少し入れ替える（今の色。強い音ほど多く）
  "NEXT COLOR",          // 次の色へ切り替える
  "NOTE COLOR",          // ベースの音の高さで色を決めて、少し入れ替える
  "GRID SHUFFLE"         // ★マスの大きさはそのままで、タイルの並びを組み直す（色の割合もそのまま）
};

// ★起動時の割り当て（data/plx_sound.json があればそちらが優先）
//                           KICK       SNARE           CLAP      HAT        OPEN           TOM       BASS
int[]   sndAction = {       SA_BEAT,   SA_RIP_QUAD_HI, SA_RIP_CENTER, SA_ACCENT, SA_RIP_CENTER_HI, SA_RIP_RANDOM, SA_ACCENT };
int[]   sndEvery  = {       1,         1,              1,        2,         1,             1,        1 };
boolean[] sndPush = {      true,      true,           false,    false,     false,         true,     false }; // ★3D の PUSH
float[] sndSens   = {       0.55,      0.5,            0.5,      0.5,       0.5,           0.5,      0.7 };

boolean sndOn = true;          // A キー
boolean sndBpmAuto = true;     // B キー
boolean sndPanel = false;      // V キー
int sndRow = 0;                // パネルで選んでいる行
float sndGain = 1.0;           // 9 / 0 キー
int sndColorHold = 8;          // ★NEXT COLOR は前に色を変えてから、この拍数がたつまで次へ進まない（色がばらばらになり過ぎないように）
boolean sndGridOn = true;      // ★GRID SHUFFLE：マスの大きさはそのままで、並び（大きいタイル・小さいタイルの配置）をビートで組み直す
int sndGridEvery = 4;          // ★何拍に1回組み直すか（4 = 1小節）
boolean sndMonitor = false;    // ★MONITOR：入ってきた音を PLX からスピーカーへ出す（音量を PLX で変えられる）
float sndVolume = 1.0;         // ★MONITOR の音量（0〜SND_VOL_MAX。1.0 = 100%。1 より上は入力を大きくして出す）
final float SND_VOL_MAX = 4.0; // ★MONITOR の音量の最大（4.0 = 400%）
volatile float sndInBoost = 1; // 入力を大きくした倍率（分析ではこの分を割り戻す）
final int SND_SETTINGS_VERSION = 2;

// 聞き分けの決まり（合成した曲で調整した値）
final float SND_KICK_LEVEL = 0.55;   // 低音のアタックが、最近のキックの大きさのこれ以上ならキック
final float SND_TOM_CENT = 112;      // それより小さい時、低音の重心（Hz）がこれより高ければタム、低ければベース
final float SND_SNARE_RATIO = 0.5;   // 5-9kHz ÷ 0.9-3kHz がこれより大きければスネア、小さければクラップ
final float SND_OPEN_KEEP = 0.45;    // ハットの 90ms 後に、雑音を引いてこれ以上残っていればオープン
final int   SND_OPEN_MS = 90;

PlxSound plxSound = new PlxSound();

// =====================================================
// 1つの帯の「アタック」を見つける（1秒100回で呼ばれる）
// =====================================================
class SndOnset {
  float avg = 0, prev = 0, mx = 1e-6, peak = 0;
  boolean armed = true;
  double last = -1e9;
  float refr;          // 次に出せるまでの時間（ms）
  float aAvg, dMax;

  SndOnset(float refr) {
    this.refr = refr;
    aAvg = 1 - (float)Math.pow(1 - 0.08, 30.0 / SND_RATE);  // 平均の追いかけ方（約 0.4 秒）
    dMax = (float)Math.pow(0.997, 30.0 / SND_RATE);        // 最大値の下がり方
  }

  // v = 今の強さ / sens = 感度（0〜1）/ floor = 最大値のこれ未満は無視 / freeze = 平均も最大も動かさない
  boolean step(float v, double now, boolean warm, float sens, float floor, boolean freeze) {
    if (freeze) { prev = v; return false; }
    mx = Math.max(v, mx * dMax);
    float thr = avg * (1.9f + (1.15f - 1.9f) * sens);
    if (!armed) {
      peak = Math.max(peak, v);
      if (v < peak * 0.6f) armed = true;      // 一度下がったら次を待つ
    }
    boolean hit = warm && armed && v > prev && v > thr && v > mx * floor && (now - last) > refr;
    if (hit) { armed = false; peak = v; last = now; }
    avg += (v - avg) * aAvg;
    prev = v;
    return hit;
  }

  void reset() {
    avg = 0; prev = 0; mx = 1e-6; peak = 0; armed = true; last = -1e9;
  }
}

class SndEvent {
  int kind;
  float strength;   // 0〜1
  float hz;         // BASS の時の音の高さ
  long wall;        // 聞こえた時刻（System.currentTimeMillis）
  SndEvent(int kind, float strength, float hz, long wall) {
    this.kind = kind; this.strength = strength; this.hz = hz; this.wall = wall;
  }
}

// =====================================================
// 本体
// =====================================================
class PlxSound {
  // ---- 機器 ----
  Sound snd;
  AudioIn in;
  FFT fft;
  final Object lock = new Object();      // 入力を開き直す間は分析を止める
  IntList devIds = new IntList();
  StringList devNames = new StringList();
  int curDev = -1;
  volatile int requestDev = -1;
  IntList outIds = new IntList();
  StringList outNames = new StringList();
  int curOut = -1;
  String wantOut = null;
  volatile int requestOut = -1;
  volatile boolean requestReopen = false;
  float appliedVolume = -1;
  int lastColorMs = -1000000;
  int gridBeat = 0;
  int lastShuffleMs = -100000;
  String macOutName = ""; // 起動した時の Mac のサウンド出力 // ★PLX_CONTROL の画面で選んだ入力（本体のスレッドで開く）
  String wantName = null;
  boolean started = false;
  volatile boolean ready = false; // ★音の準備は別スレッドで（映像の描画を止めない）
  volatile boolean ok = false;
  String status = "not started";
  float hzPerBin = 44100.0 / (SND_BANDS * 2);

  // ---- 分析（別スレッド）----
  float[] spec = new float[SND_BANDS];
  SndOnset oLow = new SndOnset(100), oBass = new SndOnset(120), oMid = new SndOnset(120), oHat = new SndOnset(60);
  float kickMax = 1e-6;
  double lastKick = -1e9, lastMid = -1e9, lastOpen = -1e9;
  float lastOpenPeak = 0;
  double lowCandAt = -1; float lowCandL = 0, lowCandCent = 0, lowCandStr = 0; long lowCandWall = 0;
  ArrayList<double[]> hatPending = new ArrayList<double[]>(); // {時刻, 山, 雑音, 次が来たか(0/1), wall}
  int framesSinceOpen = 0;
  ArrayList<SndEvent> queue = new ArrayList<SndEvent>();

  // メーター用（0〜1）と、最後に聞こえた時刻
  volatile float[] meter = new float[7];
  long[] hitWall = new long[7];
  volatile float bassHz = 0;

  // ---- 本体側 ----
  int[] count = new int[7];
  IntList intervals = new IntList();
  int lastKickMs = -100000;
  float bpmEst = 0;
  int colorStep = 0;

  // ---------------------------------------------------
  // 始める（setup が5秒を超えないよう、最初のフレームで呼ぶ）
  // ---------------------------------------------------
  void start(PApplet app) {
    started = true;
    loadSettings();
    try {
      snd = new Sound(app);
      hzPerBin = Sound.sampleRate() / (float)(SND_BANDS * 2);
      com.jsyn.devices.AudioDeviceManager m = Sound.getAudioDeviceManager();
      println("[SOUND] Audio inputs:");
      for (int i = 0; i < m.getDeviceCount(); i++) {
        if (m.getMaxInputChannels(i) <= 0) continue;
        devIds.append(i);
        devNames.append(m.getDeviceName(i));
        println("   [" + (devNames.size() - 1) + "] " + m.getDeviceName(i) + " (" + m.getMaxInputChannels(i) + " ch)");
      }
      if (devIds.size() == 0) {
        status = "no audio input found";
        println("[SOUND] " + status);
        return;
      }
      int pick = -1;
      if (wantName != null) pick = devNames.index(wantName);
      if (pick < 0) {
        for (int i = 0; i < devNames.size(); i++) {
          if (devNames.get(i).toLowerCase().indexOf(SND_INPUT_HINT.toLowerCase()) >= 0) { pick = i; break; }
        }
      }
      if (pick < 0) {
        int def = m.getDefaultInputDeviceID();
        for (int i = 0; i < devIds.size(); i++) if (devIds.get(i) == def) pick = i;
      }
      if (pick < 0) pick = 0;
      // 出力（MONITOR 用）。BlackHole に戻すと音がぐるぐる回るので一覧に入れない
      println("[SOUND] Audio outputs:");
      for (int i = 0; i < m.getDeviceCount(); i++) {
        if (m.getMaxOutputChannels(i) <= 0) continue;
        String nm = m.getDeviceName(i);
        if (plxBadOutput(nm)) continue; // BlackHole・複数出力装置・機器セットは入れない（音がぐるぐる回る）
        outIds.append(i);
        outNames.append(nm);
        println("   [" + (outNames.size() - 1) + "] " + nm);
      }
      try {
        int defo0 = m.getDefaultOutputDeviceID();
        if (defo0 >= 0) macOutName = m.getDeviceName(defo0);
      } catch (Throwable e) { }
      int op = (wantOut != null) ? outNames.index(wantOut) : -1;
      if (op < 0) {
        int defo = m.getDefaultOutputDeviceID();
        for (int i = 0; i < outIds.size(); i++) if (outIds.get(i) == defo) op = i;
      }
      if (op < 0 && outIds.size() > 0) op = 0;
      curOut = op;
      open(app, pick);

      // 分析は映像と別のスレッドで 1秒100回
      Thread th = new Thread(new Runnable() {
        public void run() { analysisLoop(); }
      }, "PLX_SOUND");
      th.setDaemon(true);
      th.start();
    } catch (Throwable e) {
      ok = false;
      status = "Sound library error: " + e.getMessage();
      println("[SOUND] " + status);
    }
  }

  void open(PApplet app, int idx) {
    synchronized(lock) {
      try {
        ok = false;
        if (in != null) in.stop();
        // ★音が飛ばないよう、ためておく時間を長く（この後で機器を開き直す時に効く）
        try {
          com.jsyn.devices.AudioDeviceManager adm = Sound.getAudioDeviceManager();
          adm.setSuggestedOutputLatency(SND_OUT_LATENCY);
          adm.setSuggestedInputLatency(SND_IN_LATENCY);
        } catch (Throwable e3) { }
        if (curOut >= 0) {
          try { Sound.outputDevice(outIds.get(curOut)); } catch (Throwable e2) { println("[SOUND] Cannot use output: " + outNames.get(curOut)); }
        }
        Sound.inputDevice(devIds.get(idx));
        in = new AudioIn(app, 0);
        if (sndMonitor && curOut >= 0) in.play(); else in.start(); // ★MONITOR の時だけスピーカーへ出す
        appliedVolume = -1; // 次のフレームで音量をかける
        if (fft == null) fft = new FFT(app, SND_BANDS);
        fft.input(in);
        curDev = idx;
        status = devNames.get(idx);
        resetAnalysis();
        ok = true;
        println("[SOUND] Input: " + devNames.get(idx));
      } catch (Throwable e) {
        ok = false;
        curDev = idx;
        status = "cannot open: " + devNames.get(idx);
        println("[SOUND] Cannot open input (" + devNames.get(idx) + "): " + e.getMessage());
      }
    }
  }

  // MONITOR の音量：1 までは出口の音量、1 より上は入力を大きくする（分析はその分を割り戻すので聞き分けは変わらない）
  void applyVolume() {
    synchronized(lock) {
      try {
        float v = constrain(sndVolume, 0, SND_VOL_MAX);
        Sound.volume(Math.min(1.0f, v));
        float boost = Math.max(1.0f, v);
        if (in != null) in.amp(boost);
        sndInBoost = boost;
      } catch (Throwable e) {
        println("[SOUND] volume: " + e.getMessage());
      }
    }
  }

  void resetAnalysis() {
    oLow.reset(); oBass.reset(); oMid.reset(); oHat.reset();
    kickMax = 1e-6;
    lowCandAt = -1;
    hatPending.clear();
    framesSinceOpen = 0;
    intervals.clear();
  }

  String outName() {
    return (curOut >= 0 && curOut < outNames.size()) ? outNames.get(curOut) : "-";
  }

  // 入力を開き直す（描画を止めないよう別スレッドで）
  void reopenLater(final PApplet a, final int idx) {
    Thread t = new Thread(new Runnable() {
      public void run() { open(a, idx); saveSettings(); }
    }, "PLX_SOUND_OPEN");
    t.setDaemon(true);
    t.start();
  }

  String deviceName() {
    return (curDev >= 0 && curDev < devNames.size()) ? devNames.get(curDev) : "-";
  }

  // ---------------------------------------------------
  // 分析スレッド
  // ---------------------------------------------------
  void analysisLoop() {
    long period = 1000000000L / SND_RATE;
    long next = System.nanoTime();
    while (true) {
      try {
        synchronized(lock) {
          if (ok && fft != null && sndOn) analyzeOnce();
        }
      } catch (Throwable e) {
        // 分析で何か起きても止めない
      }
      next += period;
      long sleep = next - System.nanoTime();
      if (sleep < -period * 5) next = System.nanoTime(); // 大きく遅れたら追いかけない
      if (sleep > 0) {
        try { Thread.sleep(sleep / 1000000L, (int)(sleep % 1000000L)); } catch (InterruptedException e) { return; }
      }
    }
  }

  int bin(float hz) {
    return constrain(round(hz / hzPerBin), 1, SND_BANDS - 1);
  }

  float band(float lo, float hi) {
    int a = bin(lo), b = bin(hi);
    float s = 0;
    for (int i = a; i <= b; i++) s += spec[i];
    return s / (b - a + 1) * sndGain / sndInBoost;
  }

  float centroid(float lo, float hi) {
    int a = bin(lo), b = bin(hi);
    float s = 0, w = 0;
    for (int i = a; i <= b; i++) { s += spec[i] * i; w += spec[i]; }
    return (w > 0) ? s / w * hzPerBin : 0;
  }

  // ベースの音の高さ（一番強い帯の前後で山の位置をなめらかに求める）
  float bassPitch() {
    int a = bin(35), b = bin(260), best = a;
    for (int i = a; i <= b; i++) if (spec[i] > spec[best]) best = i;
    if (best <= 0 || best >= SND_BANDS - 1) return best * hzPerBin;
    float l = spec[best - 1], c = spec[best], r = spec[best + 1];
    float d = (l - 2 * c + r);
    float off = (Math.abs(d) > 1e-12) ? 0.5f * (l - r) / d : 0;
    return (best + constrain(off, -0.5, 0.5)) * hzPerBin;
  }

  void emit(int kind, float strength, float hz, long wall) {
    hitWall[kind] = wall;
    plxLedSound(kind); // ★PLX_ARDUINO 聞こえた瞬間に LED を光らせる（ACTION・EVERY とは別）
    synchronized(queue) {
      queue.add(new SndEvent(kind, constrain(strength, 0, 1), hz, wall));
    }
  }

  void analyzeOnce() {
    fft.analyze(spec);
    analyzeSpec(System.nanoTime() / 1e6, System.currentTimeMillis());
  }

  // spec（今の音の帯ごとの強さ）から聞き分ける。now = ms
  void analyzeSpec(double now, long wall) {
    framesSinceOpen++;
    boolean warm = framesSinceOpen > SND_RATE * 0.7; // 開いた直後の約0.7秒は出さない

    float L = band(40, 110);      // キック
    float A = band(40, 330);      // 低音全部（キック・タム）
    float B = band(45, 260);      // ベース
    float N = band(900, 5000);    // スネア・クラップ
    float H = band(8000, 15000);  // ハイハット
    float dK = (float)Math.pow(0.998, 30.0 / SND_RATE);
    kickMax = Math.max(L, kickMax * dK);

    // ---- 低音のアタック → キック / タム（大きければすぐキック。小さければ 40ms 待って決める）----
    if (oLow.step(A, now, warm, sndSens[SK_KICK], 0.15, false)) {
      if (L > kickMax * SND_KICK_LEVEL) {
        emit(SK_KICK, L / kickMax, 0, wall);
        lastKick = now;
        lowCandAt = -1;
      } else {
        lowCandAt = now; lowCandL = L; lowCandCent = centroid(40, 330); lowCandWall = wall;
        lowCandStr = oLow.mx > 0 ? A / oLow.mx : 0.5;
      }
    }
    if (lowCandAt >= 0) {
      lowCandL = Math.max(lowCandL, L);
      if (lowCandL > kickMax * SND_KICK_LEVEL) {
        emit(SK_KICK, lowCandL / kickMax, 0, lowCandWall);
        lastKick = now;
        lowCandAt = -1;
      } else if (now - lowCandAt >= 40) {
        if (lowCandCent > SND_TOM_CENT && (now - lastKick) > 100) emit(SK_TOM, lowCandStr, 0, lowCandWall);
        lowCandAt = -1;
      }
    }

    // ---- ベース（キックの直後 150ms は見ない。平均もキックで上がらないように止める）----
    boolean quiet = (now - lastKick) < 150;
    if (oBass.step(B, now, warm, sndSens[SK_BASS], 0.2, quiet)) {
      if (centroid(40, 330) <= SND_TOM_CENT) {
        float hz = bassPitch();
        bassHz = hz;
        emit(SK_BASS, oBass.mx > 0 ? B / oBass.mx : 0.5, hz, wall);
      }
    }

    // ---- 中音のアタック → スネア / クラップ ----
    float midSens = Math.max(sndSens[SK_SNARE], sndSens[SK_CLAP]);
    boolean midHit = oMid.step(N, now, warm, midSens, 0.3, false);
    if (midHit) {
      lastMid = now;
      float ratio = band(5000, 9000) / Math.max(1e-9, band(900, 3000));
      emit(ratio > SND_SNARE_RATIO ? SK_SNARE : SK_CLAP, oMid.mx > 0 ? N / oMid.mx : 0.5, 0, wall);
    }

    // ---- 高音のアタック → HAT はすぐ。90ms 後も鳴っていたら OPEN も ----
    float hatFloor = oHat.avg;
    float hatSens = Math.max(sndSens[SK_HAT], sndSens[SK_OPEN]);
    if (oHat.step(H, now, warm, hatSens, 0.3, false) && (now - lastMid) > 60) {
      boolean ringing = (now - lastOpen) < 300 && H < lastOpenPeak * 0.8; // オープンの余韻の中の小さな山は数えない
      if (!ringing) {
        for (double[] p : hatPending) p[3] = 1; // 次のハットが来たら、前のはオープンではない
        hatPending.add(new double[] { now, H, hatFloor, 0, wall });
        emit(SK_HAT, oHat.mx > 0 ? H / oHat.mx : 0.5, 0, wall);
      }
    }
    for (int i = hatPending.size() - 1; i >= 0; i--) {
      double[] p = hatPending.get(i);
      if (now - p[0] < SND_OPEN_MS) continue;
      boolean isOpen = p[3] < 0.5 && (H - p[2]) > SND_OPEN_KEEP * (p[1] - p[2]);
      if (isOpen) {
        lastOpen = p[0];
        lastOpenPeak = (float)p[1];
        emit(SK_OPEN, oHat.mx > 0 ? (float)(p[1] / oHat.mx) : 0.5, 0, (long)p[4]); // 時刻はハットが聞こえた瞬間
      }
      hatPending.remove(i);
    }

    // ---- メーター ----
    meter[SK_KICK] = oLow.mx > 0 ? constrain(L / Math.max(kickMax, 1e-6f), 0, 1) : 0;
    meter[SK_TOM] = oLow.mx > 0 ? constrain(A / oLow.mx, 0, 1) : 0;
    meter[SK_BASS] = oBass.mx > 0 ? constrain(B / oBass.mx, 0, 1) : 0;
    meter[SK_SNARE] = meter[SK_CLAP] = oMid.mx > 0 ? constrain(N / oMid.mx, 0, 1) : 0;
    meter[SK_HAT] = meter[SK_OPEN] = oHat.mx > 0 ? constrain(H / oHat.mx, 0, 1) : 0;
  }

  // ---------------------------------------------------
  // 本体側（メインのスレッド。processMidiQueue の前）
  // ---------------------------------------------------
  void update(PApplet app) {
    if (!started) {
      // ★音の準備（機器を開くなど）は時間がかかることがあるので、描画のスレッドではやらない
      //   （描画が5秒止まると JOGL が "Waited 5000ms" で落ちる）
      started = true;
      final PApplet a = app;
      Thread t = new Thread(new Runnable() {
        public void run() { start(a); ready = true; }
      }, "PLX_SOUND_START");
      t.setDaemon(true);
      t.start();
    }
    if (!ready) return;
    if (requestDev >= 0 && requestDev < devIds.size()) {
      int r = requestDev;
      requestDev = -1;
      reopenLater(app, r);
    } else if (requestOut >= 0 && requestOut < outIds.size()) {
      curOut = requestOut;
      requestOut = -1;
      if (curDev >= 0) reopenLater(app, curDev);
    } else if (requestReopen) {
      requestReopen = false;
      if (curDev >= 0) reopenLater(app, curDev);
    }
    if (ok && appliedVolume != sndVolume) {
      appliedVolume = sndVolume;
      applyVolume();
    }
    if (devIds.size() == 0) return;


    ArrayList<SndEvent> evs;
    synchronized(queue) {
      evs = new ArrayList<SndEvent>(queue);
      queue.clear();
    }
    if (sndOn) {
      for (SndEvent e : evs) apply(e);
    }

    // BPM AUTO：BPM は音から決める（★2026-11-27 CC#012 は ZOOM になったので、もう止めない）
    if (sndOn && sndBpmAuto) {
      if (bpmEst > 0 && Math.abs(bpmEst - BPM) > 1.5) {
        BPM = constrain(round(bpmEst), 40, 240);
        beatInterval = 60000 / BPM;
        printBPMOnly();
      }
    }

  }

  void apply(SndEvent e) {
    int k = e.kind;
    int now = millis();
    int lag = (int)Math.max(0, System.currentTimeMillis() - e.wall); // 聞こえてから今までの遅れ

    // BPM は KICK の間隔から（ACTION に関係なく）
    if (k == SK_KICK) {
      int t = now - lag;
      if (lastKickMs > 0) {
        int iv = t - lastKickMs;
        if (iv >= 280 && iv <= 1100) {
          intervals.append(iv);
          while (intervals.size() > 8) intervals.remove(0);
        }
      }
      lastKickMs = t;
      if (intervals.size() >= 4) {
        IntList s = intervals.copy();
        s.sort();
        float med = s.get(s.size() / 2);
        float sum = 0;
        int cnt = 0;
        for (int i = 0; i < intervals.size(); i++) {
          if (Math.abs(intervals.get(i) - med) <= med * 0.12) { sum += intervals.get(i); cnt++; }
        }
        float b = 60000.0 / (sum / Math.max(1, cnt));
        while (b < 70) b *= 2;
        while (b > 190) b /= 2;
        bpmEst = (bpmEst <= 0) ? b : lerp(bpmEst, b, 0.35);
      }
    }

    count[k]++;
    if (count[k] % Math.max(1, sndEvery[k]) != 0) return;

    int vel = constrain(round(60 + e.strength * 67), 1, 127);
    if (sndPush[k]) plx3dPush(e.strength); // ★PLX_3D PUSH：ACTION とは別に、タイルを手前へ押し出す（CC#034 DEPTH が 0 なら何もしない）
    int a = sndAction[k];
    if (a == SA_RIP_RANDOM) a = SA_RIP_CENTER + int(random(4));

    if (a == SA_BEAT) {
      // タイルの入れ替え（ビート）を、この音が鳴った瞬間にそろえる
      int t = now - lag;
      int eff = Math.max(1, int(beatInterval / Math.max(1.0, lcMainPlaybackSpeed)));
      if (t - lastBeatMillis < eff * 0.35) lastBeatMillis = t; // 拍が出たばかり → 位置だけそろえる
      else lastBeatMillis = now - eff;                         // この後の draw() ですぐ拍が出る
    } else if (a == SA_RIP_CENTER) {
      startPad14Ripple(vel);
    } else if (a == SA_RIP_QUAD) {
      startPad13Ripple(vel);
    } else if (a == SA_RIP_CENTER_HI) {
      startPad16Ripple(vel);
    } else if (a == SA_RIP_QUAD_HI) {
      startPad15Ripple(vel);
    } else if (a == SA_ACCENT) {
      replaceRandomTilesWithColor(currentColor, round(4 + e.strength * 20));
    } else if (a == SA_NEXT_COLOR) {
      // ★前に色を変えてから COLOR HOLD 拍たっていなければ、今の色のまま少しだけ入れ替える
      if (now - lastColorMs < sndColorHold * beatInterval) {
        replaceRandomTilesWithColor(currentColor, round(2 + e.strength * 6));
        return;
      }
      lastColorMs = now;
      colorStep = (indexOfColor(currentColor) + 1) % colorGroups.length;
      injectAccentThenSwitchBase(colorGroups[colorStep], round(8 + e.strength * 24));
    } else if (a == SA_GRID_SHUFFLE) {
      if (now - lastShuffleMs >= 120) { // 続けて鳴っても 0.12 秒に1回まで
        lastShuffleMs = now;
        rebuildTilesPreservePalette();
      }
    } else if (a == SA_NOTE_COLOR) {
      String g = noteColor(e.hz > 0 ? e.hz : bassHz);
      replaceRandomTilesWithColor(g, round(4 + e.strength * 16));
      accentColor = g;
    }
  }

  int indexOfColor(String c) {
    for (int i = 0; i < colorGroups.length; i++) if (colorGroups[i].equals(c)) return i;
    return 0;
  }

  // 音の高さ → 色（12音を6色に。半音2つで1色）
  String noteColor(float hz) {
    if (hz <= 0) return currentColor;
    int pc = noteClass(hz);
    return colorGroups[(pc / 2) % colorGroups.length];
  }

  int noteClass(float hz) {
    int midi = round(69 + 12 * (float)(Math.log(hz / 440.0) / Math.log(2)));
    return ((midi % 12) + 12) % 12;
  }

  String noteName(float hz) {
    if (hz <= 0) return "-";
    String[] n = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" };
    int midi = round(69 + 12 * (float)(Math.log(hz / 440.0) / Math.log(2)));
    return n[((midi % 12) + 12) % 12] + (midi / 12 - 1);
  }

  String bpmText() {
    if (sndBpmAuto) return bpmEst > 0 ? "BPM " + BPM + " (AUTO)" : "BPM " + BPM + " (AUTO: listening...)";
    return "BPM " + BPM + " (fixed)";
  }

  // ---------------------------------------------------
  // 画面（V キーのパネル）。draw() の一番最後
  // ---------------------------------------------------
  void overlay() {
    if (!sndPanel) return;

    float s = Math.max(0.6, height / 1080.0);
    float x = 20 * s, y = 20 * s, w = 640 * s, rowH = 30 * s;
    float h = (88 + 7 * 30 + 64) * s;
    pushStyle();
    pushMatrix();
    resetMatrix();
    blendMode(BLEND);
    noStroke();
    fill(0, 225);
    rect(x, y, w, h, 10 * s);

    textAlign(LEFT, CENTER);
    textSize(18 * s);
    fill(255);
    text("PLX SOUND", x + 14 * s, y + 20 * s);
    textSize(13 * s);
    fill(sndOn ? color(90, 230, 140) : color(240, 90, 90));
    text(sndOn ? "ON" : "OFF", x + 130 * s, y + 21 * s);
    fill(200);
    text("INPUT: " + (ok ? status : status + " (not working)") + "   GAIN " + nf(sndGain, 1, 2), x + 175 * s, y + 21 * s);
    fill(140, 210, 230);
    text(bpmText() + "   BASS NOTE " + noteName(bassHz), x + 14 * s, y + 46 * s);

    // 見出し
    float cy = y + 70 * s;
    fill(130);
    textSize(11 * s);
    text("SOUND", x + 34 * s, cy);
    text("LEVEL", x + 120 * s, cy);
    text("ACTION", x + 250 * s, cy);
    text("EVERY", x + 440 * s, cy);
    text("SENS", x + 510 * s, cy);

    long nowWall = System.currentTimeMillis();
    for (int k = 0; k < 7; k++) {
      float ry = y + (88 + k * 30) * s;
      if (k == sndRow) {
        fill(255, 255, 255, 30);
        rect(x + 6 * s, ry - rowH * 0.5, w - 12 * s, rowH, 5 * s);
      }
      // 聞こえた瞬間に光るランプ
      float lamp = (float)Math.exp(-(nowWall - hitWall[k]) / 150.0);
      fill(lerpColor(color(60), color(255, 170, 40), lamp));
      ellipse(x + 20 * s, ry, 12 * s, 12 * s);
      fill(k == sndRow ? color(255) : color(210));
      textSize(14 * s);
      text(SND_NAMES[k], x + 34 * s, ry);
      // 強さのメーター
      fill(50);
      rect(x + 120 * s, ry - 5 * s, 110 * s, 10 * s, 3 * s);
      fill(k == SK_KICK || k == SK_TOM || k == SK_BASS ? color(255, 140, 40) : (k <= SK_CLAP ? color(240, 200, 60) : color(120, 220, 255)));
      rect(x + 120 * s, ry - 5 * s, 110 * s * constrain(meter[k], 0, 1), 10 * s, 3 * s);
      // 割り当て
      fill(sndAction[k] == SA_OFF ? color(120) : color(255));
      textSize(13 * s);
      text(SND_ACTIONS[sndAction[k]], x + 250 * s, ry);
      text(sndEvery[k] == 1 ? "every" : "1/" + sndEvery[k], x + 440 * s, ry);
      fill(50);
      rect(x + 510 * s, ry - 4 * s, 100 * s, 8 * s, 3 * s);
      fill(200);
      rect(x + 510 * s, ry - 4 * s, 100 * s * sndSens[k], 8 * s, 3 * s);
    }

    fill(150);
    textSize(11 * s);
    float fy = y + (88 + 7 * 30 + 10) * s;
    text("V panel   A on/off   B bpm auto   I input   [ ] select   , . action   - = sens   ; ' every   9 0 gain", x + 14 * s, fy);
    text("LC knobs (3D): CC31 tilt   CC34 depth   CC35 fog   CC36 orbit", x + 14 * s, fy + 18 * s);
    text("Settings are saved to data/" + SND_FILE, x + 14 * s, fy + 36 * s);
    popMatrix();
    popStyle();
  }

  // ---------------------------------------------------
  // キー（使ったキーなら true）
  // ---------------------------------------------------
  boolean handleKey(char c, PApplet app) {
    boolean changed = true;
    if (c == 'v' || c == 'V') { sndPanel = !sndPanel; return true; }
    else if (c == 'a' || c == 'A') { sndOn = !sndOn; println("[SOUND] " + (sndOn ? "ON" : "OFF")); }
    else if (c == 'b' || c == 'B') { sndBpmAuto = !sndBpmAuto; println("[SOUND] BPM AUTO " + (sndBpmAuto ? "ON" : "OFF")); }
    else if (c == 'i' || c == 'I') {
      if (devIds.size() > 0) {
        open(app, (curDev + 1) % devIds.size());
        wantName = deviceName();
      }
    }
    else if (c == '[') { sndRow = (sndRow + 6) % 7; return true; }
    else if (c == ']') { sndRow = (sndRow + 1) % 7; return true; }
    else if (c == ',') sndAction[sndRow] = (sndAction[sndRow] + SND_ACTIONS.length - 1) % SND_ACTIONS.length;
    else if (c == '.') sndAction[sndRow] = (sndAction[sndRow] + 1) % SND_ACTIONS.length;
    else if (c == '-') sndSens[sndRow] = constrain(sndSens[sndRow] - 0.05, 0, 1);
    else if (c == '=' || c == '+') sndSens[sndRow] = constrain(sndSens[sndRow] + 0.05, 0, 1);
    else if (c == ';') sndEvery[sndRow] = Math.max(1, sndEvery[sndRow] - 1);
    else if (c == '\'') sndEvery[sndRow] = Math.min(16, sndEvery[sndRow] + 1);
    else if (c == '9') sndGain = constrain(sndGain / 1.25, 0.1, 10);
    else if (c == '0') sndGain = constrain(sndGain * 1.25, 0.1, 10);
    else changed = false;
    if (changed) {
      if (c == ',' || c == '.' || c == '-' || c == '=' || c == '+' || c == ';' || c == '\'') {
        println("[SOUND] " + SND_NAMES[sndRow] + ": " + SND_ACTIONS[sndAction[sndRow]] + " / every " + sndEvery[sndRow] + " / sens " + nf(sndSens[sndRow], 1, 2));
      }
      saveSettings();
    }
    return changed;
  }

  // ---------------------------------------------------
  // 設定の保存・読み込み（data/plx_sound.json）
  // ---------------------------------------------------
  void saveSettings() {
    JSONObject j = new JSONObject();
    j.setBoolean("on", sndOn);
    j.setBoolean("bpmAuto", sndBpmAuto);
    j.setFloat("gain", sndGain);
    j.setInt("version", SND_SETTINGS_VERSION);
    j.setInt("colorHold", sndColorHold);
    // ★2026-11-27 3D（TILT / DEPTH / FOG / ORBIT）は保存しない（起動時はいつもリセットの状態から）
    j.setBoolean("gridShuffle", sndGridOn);
    j.setInt("gridEvery", sndGridEvery);
    j.setBoolean("monitor", sndMonitor);
    j.setFloat("volume", sndVolume);
    if (curOut >= 0) j.setString("output", outName());
    if (curDev >= 0) j.setString("input", deviceName());
    JSONObject per = new JSONObject();
    for (int k = 0; k < 7; k++) {
      JSONObject o = new JSONObject();
      o.setString("action", SND_ACTIONS[sndAction[k]]);
      o.setInt("every", sndEvery[k]);
      o.setFloat("sens", sndSens[k]);
      o.setBoolean("push", sndPush[k]);
      per.setJSONObject(SND_NAMES[k], o);
    }
    j.setJSONObject("sounds", per);
    plxSoundSaveJson(j);
  }

  void loadSettings() {
    JSONObject j = plxSoundLoadJson();
    if (j == null) return;
    sndOn = j.getBoolean("on", sndOn);
    sndBpmAuto = j.getBoolean("bpmAuto", sndBpmAuto);
    sndGain = j.getFloat("gain", sndGain);
    if (j.hasKey("input")) wantName = j.getString("input");
    if (j.hasKey("output")) wantOut = j.getString("output");
    sndColorHold = constrain(j.getInt("colorHold", sndColorHold), 0, 64);
    sndGridOn = j.getBoolean("gridShuffle", sndGridOn);
    sndGridEvery = constrain(j.getInt("gridEvery", sndGridEvery), 1, 32);
    sndMonitor = j.getBoolean("monitor", sndMonitor);
    sndVolume = constrain(j.getFloat("volume", sndVolume), 0, SND_VOL_MAX);
    boolean oldFile = j.getInt("version", 1) < SND_SETTINGS_VERSION; // ★前の版の割り当て（NEXT COLOR など）は使わない
    JSONObject per = j.getJSONObject("sounds");
    if (per == null) return;
    for (int k = 0; k < 7; k++) {
      JSONObject o = per.getJSONObject(SND_NAMES[k]);
      if (o == null) continue;
      String an = o.getString("action", SND_ACTIONS[sndAction[k]]);
      if (!oldFile) for (int a = 0; a < SND_ACTIONS.length; a++) if (SND_ACTIONS[a].equals(an)) sndAction[k] = a;
      sndEvery[k] = constrain(o.getInt("every", sndEvery[k]), 1, 16);
      sndSens[k] = constrain(o.getFloat("sens", sndSens[k]), 0, 1);
      sndPush[k] = o.getBoolean("push", sndPush[k]);
    }
    println("[SOUND] Loaded settings: data/" + SND_FILE);
  }
}

// =====================================================
// 本体のタブから呼ぶ
// =====================================================
// draw() の processMidiQueue() の前
void plxSoundUpdate() {
  plxSound.update(this);
  plx3dUpdate(); // ★PLX_3D
  plxArduinoUpdate(); // ★PLX_ARDUINO（最初の1回で Arduino との通信を始める）
  plxZoomUpdate(); // ★PLX_ZOOM このフレームの倍率（3D もこの値で描く）
  plxBlenderUpdate(); // ★PLX_BLENDER データの読み込み・音でふくらむ
  plxPadUpdate(); // ★PLX_PAD PS2 コントローラー
}

// draw() の一番最後
void plxSoundOverlay() {
  plxSound.overlay();
  plxControlCapture(); // ★PLX_CONTROL プレビュー
}

// keyPressed() の最初。音のキーなら true（本体のキーの処理はしない）
boolean plxSoundKey() {
  return plxSound.handleKey(key, this);
}

JSONObject plxSoundLoadJson() {
  File f = new File(dataPath(SND_FILE));
  if (!f.exists()) return null;
  try {
    return loadJSONObject(f.getAbsolutePath());
  } catch (Exception e) {
    println("[SOUND] Cannot read data/" + SND_FILE + ": " + e.getMessage());
    return null;
  }
}

void plxSoundSaveJson(JSONObject j) {
  try {
    saveJSONObject(j, dataPath(SND_FILE));
  } catch (Exception e) {
    println("[SOUND] Cannot save data/" + SND_FILE + ": " + e.getMessage());
  }
}

// ★本体のビート（タイルの入れ替え）ごとに呼ぶ：GRID SHUFFLE
//   マスの大きさ（プリセット）は変えずに、大きいタイル・小さいタイルの並びを組み直す。色の割合はそのまま
void plxGridBeat() {
  plxLedBeat(); // ★PLX_ARDUINO BEAT の LED
  plxBlenderBeat(); // ★PLX_BLENDER BEAT でふくらむ
  if (!sndGridOn) return;
  plxSound.gridBeat++;
  if (plxSound.gridBeat % Math.max(1, sndGridEvery) != 0) return;
  rebuildTilesPreservePalette();
}

// MONITOR の出力に使うとまずい機器（BlackHole に戻ると入力に回ってきて、音がぐるぐる回る）
boolean plxBadOutput(String nm) {
  String n = nm.toLowerCase();
  return n.indexOf("blackhole") >= 0 || n.indexOf("multi-output") >= 0 || n.indexOf("複数出力") >= 0
      || n.indexOf("aggregate") >= 0 || n.indexOf("機器セット") >= 0;
}

// MONITOR ON なのに Mac の出力が複数出力装置などのまま → 注意を出す
String plxMonitorWarning() {
  if (!sndMonitor) return null;
  String mo = plxSound.macOutName;
  if (mo == null || mo.length() == 0) return null;
  if (mo.toLowerCase().indexOf("blackhole") >= 0) return null;
  return "Set Mac sound output to BlackHole 2ch (now: " + mo + ")";
}
