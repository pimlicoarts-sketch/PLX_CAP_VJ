// =====================================================
// ★PLX_PAD（2026-12-01）USB につないだ PlayStation 2 のコントローラーでエフェクトをかける
// =====================================================
// ・Mac の IOKit（HID）を JNA で直接読む（JNA は Video ライブラリに入っているものを使う）
// ・ゲームパッドとして見える最初の USB 機器を自動で開く（抜けても 2 秒ごとに探し直す）
// ・ボタンの並びはアダプターによって違うので、最初は「よくある並び」で動かす
//   違っていたら PLX CONTROL の PAD の段の LEARN を押して、画面の指示どおりに △ ○ × □ … を順に押す（覚えて data/plx_pad.json に保存）
// ・コントローラーは ANALOG のランプが点いた状態で使う（消えているとスティックが動かない）
//
// ★ボタン（押した瞬間に1回）
//   ×        ：波紋（全画面の中心から1つ）
//   ○        ：★ジャンプ（キューブがウェーブのように跳ぶ。平らなパネルの時はパネルが跳ぶ）
//   □        ：★キューブ（パネル）を 90度くるっと回す（押すたびに横・縦を交互に）
//   ★波動拳  ：↓ ↘ → + □ でスーパー回転（3回転して止まる）。↓ ↙ ← + □ で逆回り
//   △        ：★マスの大きさを順番に変える（大 → … → 細かい → 大 …）
//   R1       ：★パネルをキューブにする。押すたびに画面にきれいに並ぶ数へ増えて、一番上まで行くと減っていく（行ったり来たり）
//              縦長なら 1 → 2 → 6 → 8 → 15 → 18 → 15 → 8 → 6 → 2 → 1 → 2 …
//   L1       ：★キューブを減らす（0 で平らなパネルに戻る）
//   L2       ：★パネル（キューブ）の向きを元に戻す。なめらかに正面へ戻って、ぴったり止まる
//              戻すもの：十字キー・□・波動拳で回した分 / キューブそれぞれの回転 / TILT（CC#031）・ORBIT（CC#036）/ 画面の回転（左スティック左右・CC#024）
//              十字キーか □ を押すと、また回り出す（ノブは回すとまた効く）
//   R2       ：タイルのフィルター（CC#009 と同じ 6 段）を次へ（最後まで行くと「なし」に戻る）
//   ↑ / ↓    ：★押している間、パネルを縦に回す（X 軸。360度ぐるっと回る）
//   ← / →    ：★押している間、パネルを横に回す（Y 軸。360度ぐるっと回る）
//              離してもその向きにゆっくり回り続ける（PAD_ROT_DRIFT）。START で止まって元に戻る
//   L3 / R3  ：マスを大きく / 細かく（スティックを押しこむ）
//   SELECT   ：オーブを出す / 消す
//   START    ：全部リセット（R キーと同じ）
// ★スティック（倒している間だけ。離すと元に戻る）
//   左スティック 上下：ZOOM（★CC#012 のフェーダーの今の大きさから、上 = 拡大 / 下 = 縮小。離すとフェーダーの大きさに戻る）
//   左スティック 左右：画面の回転（CC#024 と同じ。倒すほど速い）
//   右スティック 上下：3D の FOG / 左右：3D の ORBIT
// =====================================================

// ★2026-12-01 JNA は import しない（Video ライブラリにも JNA が入っていて「Duplicate Library Problem」になるため）
//   クラスは com.sun.jna.… と名前を全部書いて使う。JNA は Video ライブラリに入っているものを使う（code/jna.jar は不要）

final String PAD_FILE = "plx_pad.json";
final float PAD_DEADZONE = 0.30;      // ★左スティックの遊び（これより小さい傾きは 0）
final float PAD_DEADZONE_R = 0.55;    // ★右スティックの遊び。2026-12-02 このコントローラーの右スティックは離しても 3割ほど倒れたままになるので広く（しっかり倒した時だけ ORBIT・FOG が効く）
final float PAD_STICK_FULL = 0.85;    // ★これだけ倒せば「倒しきり」にする（アダプターによっては端まで届かないので）
                                      //   ZOOM の一番下・一番上が CC#012 の一番下（4分の1）・一番上（4倍）と同じになる
final float PAD_ROT_SPEED = 1.6;      // ★十字キーでパネルを回す速さ（ラジアン/秒。1.6 で約4秒で1回転）
final float PAD_ROT_DRIFT = 0.15;     // ★離した後に回り続ける速さ（押している時の何倍か。0 で止まる）
final float PAD_ROT_EASE = 2.5;       // ★速さが変わるなめらかさ（大きいほど早く変わる）

// PS2 のボタン（番号は内部で使う並び）
final int PB_TRI = 0, PB_CIR = 1, PB_CRS = 2, PB_SQR = 3, PB_L1 = 4, PB_R1 = 5, PB_L2 = 6, PB_R2 = 7,
  PB_SEL = 8, PB_START = 9, PB_UP = 10, PB_DOWN = 11, PB_LEFT = 12, PB_RIGHT = 13, PB_L3 = 14, PB_R3 = 15;
final int PAD_BTN_COUNT = 16;
final String[] PAD_BTN_NAMES = { "△", "○", "×", "□", "L1", "R1", "L2", "R2",
  "SELECT", "START", "↑", "↓", "←", "→", "L3", "R3" };
// LEARN で押してもらう順番
final int[] PAD_LEARN_ORDER = { PB_TRI, PB_CIR, PB_CRS, PB_SQR, PB_L1, PB_R1, PB_L2, PB_R2, PB_SEL, PB_START, PB_UP, PB_DOWN, PB_LEFT, PB_RIGHT };
// よくある PS2 → USB アダプターのボタン番号（1〜12）→ PS2 のボタン
final int[] PAD_DEFAULT_USAGE = { -1, PB_TRI, PB_CIR, PB_CRS, PB_SQR, PB_L2, PB_R2, PB_L1, PB_R1, PB_SEL, PB_START, PB_L3, PB_R3 };

// 背景の色（△ で順番に）
final int[] PAD_BG_COLORS = { 0xFF000000, 0xFFFFFFFF, 0xFF808080, 0xFFC8DCFF, 0xFFFFC8DC, 0xFFDCC8FF, 0xFFFFDCBE, 0xFFFFF5B4, 0xFF00DCFF, 0xFFFF3CDC };

PlxPad plxPad = new PlxPad();

// ---------------------------------------------------
// Mac の CoreFoundation / IOKit（JNA）
// ---------------------------------------------------
interface PadCF extends com.sun.jna.Library {
  com.sun.jna.Pointer CFStringCreateWithCString(com.sun.jna.Pointer alloc, String s, int enc);
  com.sun.jna.Pointer CFNumberCreate(com.sun.jna.Pointer alloc, long type, com.sun.jna.ptr.IntByReference v);
  byte CFNumberGetValue(com.sun.jna.Pointer num, long type, com.sun.jna.ptr.IntByReference out);
  com.sun.jna.Pointer CFDictionaryCreateMutable(com.sun.jna.Pointer alloc, long cap, com.sun.jna.Pointer keyCB, com.sun.jna.Pointer valCB);
  void CFDictionarySetValue(com.sun.jna.Pointer d, com.sun.jna.Pointer k, com.sun.jna.Pointer v);
  com.sun.jna.Pointer CFArrayCreateMutable(com.sun.jna.Pointer alloc, long cap, com.sun.jna.Pointer cb);
  void CFArrayAppendValue(com.sun.jna.Pointer a, com.sun.jna.Pointer v);
  long CFArrayGetCount(com.sun.jna.Pointer a);
  com.sun.jna.Pointer CFArrayGetValueAtIndex(com.sun.jna.Pointer a, long i);
  long CFSetGetCount(com.sun.jna.Pointer s);
  void CFSetGetValues(com.sun.jna.Pointer s, com.sun.jna.Pointer values);
  com.sun.jna.Pointer CFRunLoopGetCurrent();
  int CFRunLoopRunInMode(com.sun.jna.Pointer mode, double seconds, byte returnAfterSourceHandled);
  void CFRelease(com.sun.jna.Pointer p);
  byte CFStringGetCString(com.sun.jna.Pointer s, byte[] buf, long size, int enc);
  long CFGetTypeID(com.sun.jna.Pointer p);
  long CFStringGetTypeID();
  long CFNumberGetTypeID();
}

interface PadIOK extends com.sun.jna.Library {
  com.sun.jna.Pointer IOHIDManagerCreate(com.sun.jna.Pointer alloc, int options);
  void IOHIDManagerSetDeviceMatchingMultiple(com.sun.jna.Pointer m, com.sun.jna.Pointer arr);
  void IOHIDManagerScheduleWithRunLoop(com.sun.jna.Pointer m, com.sun.jna.Pointer rl, com.sun.jna.Pointer mode);
  int IOHIDManagerOpen(com.sun.jna.Pointer m, int opts);
  com.sun.jna.Pointer IOHIDManagerCopyDevices(com.sun.jna.Pointer m);
  com.sun.jna.Pointer IOHIDDeviceGetProperty(com.sun.jna.Pointer dev, com.sun.jna.Pointer key);
  com.sun.jna.Pointer IOHIDDeviceCopyMatchingElements(com.sun.jna.Pointer dev, com.sun.jna.Pointer match, int opts);
  int IOHIDElementGetType(com.sun.jna.Pointer e);
  int IOHIDElementGetUsagePage(com.sun.jna.Pointer e);
  int IOHIDElementGetUsage(com.sun.jna.Pointer e);
  long IOHIDElementGetLogicalMin(com.sun.jna.Pointer e);
  long IOHIDElementGetLogicalMax(com.sun.jna.Pointer e);
  int IOHIDElementGetCookie(com.sun.jna.Pointer e);
  int IOHIDDeviceGetValue(com.sun.jna.Pointer dev, com.sun.jna.Pointer e, com.sun.jna.ptr.PointerByReference v);
  long IOHIDValueGetIntegerValue(com.sun.jna.Pointer v);
}

class PadElem {
  com.sun.jna.Pointer ref;
  int type, page, usage, cookie;
  long min, max;
  long value;
  boolean seen = false; // ★本当の値を1回でも読めたか（読めるまではスティックを真ん中として扱う）
  boolean armed = false; // ★2026-12-02 一度真ん中に戻ったのを確かめてから効かせる（起動時に勝手に回らないように）
}

class PlxPad {
  volatile String status = "starting";
  volatile String deviceName = "";
  volatile boolean connected = false;
  volatile int lastPressed = -1;       // 画面に出す、最後に押したボタン
  volatile long lastPressedMs = 0;
  volatile float lx, ly, rx, ry;       // スティック（-1〜1。上がマイナス）
  volatile int learnStep = -1;         // LEARN 中なら何番目か（-1 = していない）
  boolean started = false;

  java.util.concurrent.ConcurrentLinkedQueue<Integer> events = new java.util.concurrent.ConcurrentLinkedQueue<Integer>();
  boolean[] down = new boolean[PAD_BTN_COUNT];
  boolean[] ready = new boolean[PAD_BTN_COUNT]; // ★2026-12-02 一度離れたのを確かめたボタンだけ効かせる（起動時に押しっぱなし扱いで回らないように）
  // ボタンのつながり："B:cookie" / "H:cookie:方向(0=↑ 2=→ 4=↓ 6=←)"
  String[] binds = new String[PAD_BTN_COUNT];
  String deviceKey = "";

  PadCF cf;
  PadIOK iok;
  com.sun.jna.Pointer mgr, mode, dev, elemArray;
  ArrayList<PadElem> elems = new ArrayList<PadElem>();
  PadElem axX, axY, axZ, axRx, axRy, axRz, hat;
  HashMap<Integer, PadElem> byCookie = new HashMap<Integer, PadElem>();
  long lastScan = 0;
  boolean[] learnPrevBtn;
  int learnPrevHat = -1;

  void start() {
    if (started) return;
    started = true;
    Thread t = new Thread(new Runnable() {
      public void run() { loop(); }
    }, "PLX_PAD");
    t.setDaemon(true);
    t.start();
  }

  long nowMs() { return System.nanoTime() / 1000000L; }

  void loop() {
    try {
      if (!System.getProperty("os.name").toLowerCase().contains("mac")) { status = "Mac only"; return; }
      cf = com.sun.jna.Native.load("CoreFoundation", PadCF.class);
      iok = com.sun.jna.Native.load("IOKit", PadIOK.class);
      com.sun.jna.NativeLibrary cfl = com.sun.jna.NativeLibrary.getInstance("CoreFoundation");
      mode = cfl.getGlobalVariableAddress("kCFRunLoopDefaultMode").getPointer(0);
      com.sun.jna.Pointer keyCB = cfl.getGlobalVariableAddress("kCFTypeDictionaryKeyCallBacks");
      com.sun.jna.Pointer valCB = cfl.getGlobalVariableAddress("kCFTypeDictionaryValueCallBacks");
      com.sun.jna.Pointer arrCB = cfl.getGlobalVariableAddress("kCFTypeArrayCallBacks");
      mgr = iok.IOHIDManagerCreate(null, 0);
      // ゲームパッド（5）・ジョイスティック（4）・複数軸（8）を探す
      com.sun.jna.Pointer arr = cf.CFArrayCreateMutable(null, 0, arrCB);
      int[] usages = { 5, 4, 8 };
      for (int u : usages) {
        com.sun.jna.Pointer d = cf.CFDictionaryCreateMutable(null, 0, keyCB, valCB);
        cf.CFDictionarySetValue(d, cfStr("DeviceUsagePage"), cfNum(1));
        cf.CFDictionarySetValue(d, cfStr("DeviceUsage"), cfNum(u));
        cf.CFArrayAppendValue(arr, d);
      }
      iok.IOHIDManagerSetDeviceMatchingMultiple(mgr, arr);
      iok.IOHIDManagerScheduleWithRunLoop(mgr, cf.CFRunLoopGetCurrent(), mode);
      int r = iok.IOHIDManagerOpen(mgr, 0);
      if (r != 0) println("[PAD] IOHIDManagerOpen: 0x" + Integer.toHexString(r));
      status = "no controller (USB) - searching...";
    } catch (Throwable e) {
      status = "cannot start: " + e.getMessage();
      println("[PAD] " + status + "（Video ライブラリが入っているか確認）");
      return;
    }
    while (true) {
      try {
        cf.CFRunLoopRunInMode(mode, 0.004, (byte) 0); // HID の値を新しくする
        if (nowMs() - lastScan > 2000) { lastScan = nowMs(); scan(); }
        if (dev != null) poll();
      } catch (Throwable e) {
        println("[PAD] " + e);
        dropDevice("lost controller - searching...");
        try { Thread.sleep(200); } catch (InterruptedException ie) { return; }
      }
      if (dev == null) {
        try { Thread.sleep(40); } catch (InterruptedException ie) { return; }
      }
    }
  }

  com.sun.jna.Pointer cfStr(String s) { return cf.CFStringCreateWithCString(null, s, 0x08000100); }
  com.sun.jna.Pointer cfNum(int v) { return cf.CFNumberCreate(null, 3, new com.sun.jna.ptr.IntByReference(v)); }

  String propString(com.sun.jna.Pointer d, String key) {
    com.sun.jna.Pointer k = cfStr(key);
    com.sun.jna.Pointer v = iok.IOHIDDeviceGetProperty(d, k);
    cf.CFRelease(k);
    if (v == null || cf.CFGetTypeID(v) != cf.CFStringGetTypeID()) return "";
    byte[] buf = new byte[256];
    if (cf.CFStringGetCString(v, buf, buf.length, 0x08000100) == 0) return "";
    int n = 0;
    while (n < buf.length && buf[n] != 0) n++;
    try { return new String(buf, 0, n, "UTF-8"); } catch (Exception e) { return ""; }
  }

  int propInt(com.sun.jna.Pointer d, String key) {
    com.sun.jna.Pointer k = cfStr(key);
    com.sun.jna.Pointer v = iok.IOHIDDeviceGetProperty(d, k);
    cf.CFRelease(k);
    if (v == null || cf.CFGetTypeID(v) != cf.CFNumberGetTypeID()) return 0;
    com.sun.jna.ptr.IntByReference out = new com.sun.jna.ptr.IntByReference();
    cf.CFNumberGetValue(v, 3, out);
    return out.getValue();
  }

  // 機器を探す（抜けた・挿したも、ここで分かる）
  void scan() {
    com.sun.jna.Pointer set = iok.IOHIDManagerCopyDevices(mgr);
    if (set == null) {
      if (dev != null) dropDevice("no controller (USB) - searching...");
      return;
    }
    long n = cf.CFSetGetCount(set);
    com.sun.jna.Pointer first = null;
    boolean stillThere = false;
    if (n > 0) {
      com.sun.jna.Memory m = new com.sun.jna.Memory(8 * n);
      cf.CFSetGetValues(set, m);
      for (int i = 0; i < n; i++) {
        com.sun.jna.Pointer d = m.getPointer(8L * i);
        if (first == null) first = d;
        if (dev != null && d.equals(dev)) stillThere = true;
      }
    }
    if (dev != null && !stillThere) dropDevice("no controller (USB) - searching...");
    if (dev == null && first != null) openDevice(first);
    cf.CFRelease(set);
  }

  void openDevice(com.sun.jna.Pointer d) {
    dev = d;
    deviceName = propString(d, "Product");
    if (deviceName.length() == 0) deviceName = "USB controller";
    deviceKey = Integer.toHexString(propInt(d, "VendorID")) + ":" + Integer.toHexString(propInt(d, "ProductID"));
    elemArray = iok.IOHIDDeviceCopyMatchingElements(d, null, 0);
    elems.clear();
    byCookie.clear();
    axX = axY = axZ = axRx = axRy = axRz = hat = null;
    long cnt = elemArray == null ? 0 : cf.CFArrayGetCount(elemArray);
    int buttons = 0;
    for (long i = 0; i < cnt; i++) {
      com.sun.jna.Pointer e = cf.CFArrayGetValueAtIndex(elemArray, i);
      int type = iok.IOHIDElementGetType(e);
      if (type != 1 && type != 2 && type != 3) continue; // 入力だけ
      PadElem pe = new PadElem();
      pe.ref = e;
      pe.type = type;
      pe.page = iok.IOHIDElementGetUsagePage(e);
      pe.usage = iok.IOHIDElementGetUsage(e);
      pe.min = iok.IOHIDElementGetLogicalMin(e);
      pe.max = iok.IOHIDElementGetLogicalMax(e);
      pe.cookie = iok.IOHIDElementGetCookie(e);
      pe.value = (pe.min + pe.max) / 2; // ★最初は真ん中（0 のままだとスティックが端に倒れている扱いになり、起動時に回転・ZOOM していた）
      if (pe.page == 9) buttons++;
      else if (pe.page == 1) {
        if (pe.usage == 0x30 && axX == null) axX = pe;
        else if (pe.usage == 0x31 && axY == null) axY = pe;
        else if (pe.usage == 0x32 && axZ == null) axZ = pe;
        else if (pe.usage == 0x33 && axRx == null) axRx = pe;
        else if (pe.usage == 0x34 && axRy == null) axRy = pe;
        else if (pe.usage == 0x35 && axRz == null) axRz = pe;
        else if (pe.usage == 0x39 && hat == null) hat = pe;
        else continue;
      } else continue;
      elems.add(pe);
      byCookie.put(pe.cookie, pe);
    }
    // ボタンのつながり：保存してあればそれ、なければよくある並び
    if (!loadBinds()) defaultBinds();
    connected = true;
    status = deviceName + " (" + buttons + " buttons)";
    println("[PAD] Connected: " + deviceName + " [" + deviceKey + "] buttons=" + buttons
      + " axes=" + (axX != null ? "X" : "") + (axY != null ? "Y" : "") + (axZ != null ? "Z" : "") + (axRx != null ? "Rx" : "")
      + (axRy != null ? "Ry" : "") + (axRz != null ? "Rz" : "") + (hat != null ? " hat" : ""));
  }

  void dropDevice(String st) {
    dev = null;
    elems.clear();
    byCookie.clear();
    axX = axY = axZ = axRx = axRy = axRz = hat = null;
    if (elemArray != null) { try { cf.CFRelease(elemArray); } catch (Throwable e) { } }
    elemArray = null;
    connected = false;
    lx = ly = rx = ry = 0;
    for (int i = 0; i < PAD_BTN_COUNT; i++) { down[i] = false; ready[i] = false; }
    status = st;
    learnStep = -1;
  }

  void defaultBinds() {
    for (int i = 0; i < PAD_BTN_COUNT; i++) binds[i] = null;
    for (PadElem pe : elems) {
      if (pe.page == 9 && pe.usage > 0 && pe.usage < PAD_DEFAULT_USAGE.length) {
        int b = PAD_DEFAULT_USAGE[pe.usage];
        // ★2026-12-01 2人用のアダプターは同じ番号のボタンが2組ある（1P・2P）。最初の組（1P）だけを使う
        //   （前は後の組＝2P で上書きしていて、1P のボタンが反応しなかった）
        if (b >= 0 && binds[b] == null) binds[b] = "B:" + pe.cookie;
      }
    }
    if (hat != null) {
      binds[PB_UP] = "H:" + hat.cookie + ":0";
      binds[PB_RIGHT] = "H:" + hat.cookie + ":2";
      binds[PB_DOWN] = "H:" + hat.cookie + ":4";
      binds[PB_LEFT] = "H:" + hat.cookie + ":6";
    }
  }

  // ハットスイッチの値 → 方向（0 = ↑, 1 = ↗, 2 = →, … 7 = ↖ / -1 = 真ん中）
  int hatDir(PadElem h) {
    long v = h.value - h.min;
    long range = h.max - h.min + 1;
    if (v < 0 || v >= range || range < 4) return -1;
    if (range == 4) return (int) v * 2;
    return (int) v;
  }

  float axis(PadElem a) { return axis(a, PAD_DEADZONE); }
  float axis(PadElem a, float dz) {
    if (a == null || a.max <= a.min || !a.seen) return 0;
    float v = (a.value - a.min) / (float)(a.max - a.min) * 2 - 1;
    if (Math.abs(v) < dz) { a.armed = true; return 0; }
    if (!a.armed) return 0; // ★起動時・挿した時に倒れたままの値が来ても、真ん中に戻るまでは無視
    // 遊びから PAD_STICK_FULL までを 0〜1 に（それより倒すと 1 のまま）
    return Math.signum(v) * Math.min(1, (Math.abs(v) - dz) / Math.max(0.05f, PAD_STICK_FULL - dz));
  }

  boolean bound(int b) {
    String s = binds[b];
    if (s == null) return false;
    String[] p = s.split(":");
    PadElem pe = byCookie.get(Integer.parseInt(p[1]));
    if (pe == null) return false;
    if (p[0].equals("B")) return pe.value != 0;
    if (p[0].equals("H")) {
      int d = hatDir(pe), want = Integer.parseInt(p[2]);
      if (d < 0) return false;
      return d == want || d == (want + 1) % 8 || d == (want + 7) % 8; // 斜めも入れる
    }
    return false;
  }

  void poll() {
    com.sun.jna.ptr.PointerByReference vr = new com.sun.jna.ptr.PointerByReference();
    for (PadElem pe : elems) {
      if (iok.IOHIDDeviceGetValue(dev, pe.ref, vr) == 0 && vr.getValue() != null) {
        pe.value = iok.IOHIDValueGetIntegerValue(vr.getValue());
        pe.seen = true;
      }
    }
    // スティック（左 = X / Y、右 = Z / Rz か Rx / Ry）
    lx = axis(axX);
    ly = axis(axY);
    rx = axis(axZ != null ? axZ : axRx, PAD_DEADZONE_R);
    ry = axis(axRz != null ? axRz : axRy, PAD_DEADZONE_R);

    if (learnStep >= 0) { learnPoll(); return; }
    for (int b = 0; b < PAD_BTN_COUNT; b++) {
      boolean now = bound(b);
      if (!now) ready[b] = true;
      if (!ready[b]) now = false;
      if (now && !down[b]) {
        events.add(b);
        lastPressed = b;
        lastPressedMs = nowMs();
      }
      down[b] = now;
    }
  }

  // ---------------------------------------------------
  // LEARN：画面の指示どおりに押してもらって、ボタンのつながりを覚える
  // ---------------------------------------------------
  void startLearn() {
    if (!connected) return;
    learnPrevBtn = null;
    learnPrevHat = -1;
    learnStep = 0;
    println("[PAD] LEARN: press " + PAD_BTN_NAMES[PAD_LEARN_ORDER[0]]);
  }

  void cancelLearn() {
    learnStep = -1;
    loadBinds();
  }

  void learnPoll() {
    // 押した瞬間のボタン・ハットを探す
    ArrayList<PadElem> btns = new ArrayList<PadElem>();
    for (PadElem pe : elems) if (pe.page == 9) btns.add(pe);
    if (learnPrevBtn == null || learnPrevBtn.length != btns.size()) {
      learnPrevBtn = new boolean[btns.size()];
      for (int i = 0; i < btns.size(); i++) learnPrevBtn[i] = btns.get(i).value != 0;
      learnPrevHat = hat != null ? hatDir(hat) : -1;
      return;
    }
    String got = null;
    for (int i = 0; i < btns.size(); i++) {
      boolean now = btns.get(i).value != 0;
      if (now && !learnPrevBtn[i]) got = "B:" + btns.get(i).cookie;
      learnPrevBtn[i] = now;
    }
    if (got == null && hat != null) {
      int d = hatDir(hat);
      if (d >= 0 && d % 2 == 0 && d != learnPrevHat) got = "H:" + hat.cookie + ":" + d;
      learnPrevHat = d;
    }
    if (got == null) return;
    int b = PAD_LEARN_ORDER[learnStep];
    // 同じボタンを2つに使わない
    for (int i = 0; i < PAD_BTN_COUNT; i++) if (got.equals(binds[i]) && i != b) binds[i] = null;
    binds[b] = got;
    lastPressed = b;
    lastPressedMs = nowMs();
    learnStep++;
    if (learnStep >= PAD_LEARN_ORDER.length) {
      learnStep = -1;
      saveBinds();
      println("[PAD] LEARN done");
    } else {
      println("[PAD] LEARN: press " + PAD_BTN_NAMES[PAD_LEARN_ORDER[learnStep]]);
    }
  }

  String learnPrompt() {
    int s = learnStep;
    if (s < 0 || s >= PAD_LEARN_ORDER.length) return "";
    return "LEARN " + (s + 1) + "/" + PAD_LEARN_ORDER.length + ": press " + PAD_BTN_NAMES[PAD_LEARN_ORDER[s]];
  }

  void saveBinds() {
    JSONObject all = new JSONObject();
    File f = new File(dataPath(PAD_FILE));
    try { if (f.exists()) all = loadJSONObject(f.getAbsolutePath()); } catch (Exception e) { }
    JSONObject j = new JSONObject();
    for (int i = 0; i < PAD_BTN_COUNT; i++) if (binds[i] != null) j.setString(PAD_BTN_NAMES[i], binds[i]);
    all.setJSONObject(deviceKey, j);
    try { saveJSONObject(all, f.getAbsolutePath()); } catch (Exception e) { println("[PAD] Cannot save data/" + PAD_FILE); }
  }

  boolean loadBinds() {
    File f = new File(dataPath(PAD_FILE));
    if (!f.exists()) return false;
    try {
      JSONObject all = loadJSONObject(f.getAbsolutePath());
      if (!all.hasKey(deviceKey)) return false;
      JSONObject j = all.getJSONObject(deviceKey);
      for (int i = 0; i < PAD_BTN_COUNT; i++) binds[i] = j.hasKey(PAD_BTN_NAMES[i]) ? j.getString(PAD_BTN_NAMES[i]) : null;
      println("[PAD] Loaded buttons: data/" + PAD_FILE);
      return true;
    } catch (Exception e) {
      return false;
    }
  }
}

// =====================================================
// 映像側（draw の最初。plxSoundUpdate の中から）
// =====================================================
int padBgIndex = 0;
boolean padZoomActive = false, padRotActive = false, padFogActive = false, padOrbitActive = false;
float padOrbBackup = -1;
int padLastMs = 0;
// ★波動拳のコマンド
final int PAD_CMD_MS = 450;             // ★↓ → □ をこの時間（ミリ秒）の中で続けて入れる
int padCmdDown = -100000, padQcfRight = -100000, padQcfLeft = -100000;
boolean padRotReturn = false;           // L2 で向きを戻している途中
boolean padKaleidoReturn = false;       // L2 で画面の回転（CC#024）を戻している途中（いつもより早く戻す）
final float PAD_RETURN_EASE = 4.0;      // ★○ で戻る速さ（大きいほど早く戻る）

// 角度を -PI〜PI に収める（ぴったり 0 付近は 0 にして「平ら」に戻す）
float padWrap(float a) {
  while (a > PI) a -= TWO_PI;
  while (a < -PI) a += TWO_PI;
  if (Math.abs(a) < 0.0001f) a = 0;
  return a;
}

void plxPadUpdate() {
  plxPad.start();
  if (!appReady) { plxPad.events.clear(); return; }
  Integer b;
  while ((b = plxPad.events.poll()) != null) padAction(b);

  // ★十字キー：押している間、パネルを回す（縦 = X 軸 / 横 = Y 軸。360度）
  int nowMs = millis();
  float dt = (padLastMs == 0) ? 0 : Math.min(0.1f, (nowMs - padLastMs) / 1000.0f);
  padLastMs = nowMs;
  boolean[] dn = plxPad.down;
  // 押している間は速く、離すと同じ向きにゆっくり（PAD_ROT_DRIFT）回り続ける
  float wantX, wantY;
  if (dn[PB_UP] != dn[PB_DOWN]) wantX = (dn[PB_UP] ? 1 : -1) * PAD_ROT_SPEED;
  else wantX = Math.signum(p3PadVelX) * PAD_ROT_SPEED * PAD_ROT_DRIFT;
  if (dn[PB_RIGHT] != dn[PB_LEFT]) wantY = (dn[PB_RIGHT] ? 1 : -1) * PAD_ROT_SPEED;
  else wantY = Math.signum(p3PadVelY) * PAD_ROT_SPEED * PAD_ROT_DRIFT;
  // ★2026-12-02 L2：決まった時間（PAD_RESET_MS）で、押した時の角度から正面（0）へまっすぐ戻す
  //   戻している間は、十字キー・ノブ・スティック・□ などの回転を全部上書きするので、途中で止まらない
  if (padRotReturn) {
    float t = constrain((nowMs - padResetStart) / (float)PAD_RESET_MS, 0, 1);
    float f = 1 - t * t * (3 - 2 * t);           // 残り（1 → 0。なめらかに）
    p3PadRotX = rsPadX * f;  p3PadRotY = rsPadY * f;
    p3TurnX = p3TurnTX = rsTurnX * f;
    p3TurnY = p3TurnTY = rsTurnY * f;
    p3TiltNow = rsTilt * f;
    p3OrbitAngle = rsOrbit * f; p3OrbitPhase = 0;
    kaleidoRotation = rsKRot * f;
    p3SpinAmt = rsSpin * f; p3SpinOn = false;
    p3PadVelX = 0; p3PadVelY = 0;
    p3Tilt = 0; p3Orbit = 0;
    lcCC[LC_CC_KALEIDO_ROTATION] = 0;
    if (nowMs - padLogLast > 200) { padLogLast = nowMs; padLog("returning"); }
    if (t >= 1) {
      p3PadRotX = p3PadRotY = 0;
      p3TurnX = p3TurnY = p3TurnTX = p3TurnTY = 0;
      p3TiltNow = 0; p3OrbitAngle = 0; kaleidoRotation = 0;
      p3SpinAmt = 0; p3CubeSpin = 0;
      padRotReturn = false;
      padLog("RETURN DONE");
    }
  } else {
    if (dn[PB_UP] || dn[PB_DOWN] || dn[PB_LEFT] || dn[PB_RIGHT]) p3SpinOn = true; // 十字キーでまた回り出す
  }
  if (!padRotReturn) {
    float k = Math.min(1, PAD_ROT_EASE * dt);
    p3PadVelX += (wantX - p3PadVelX) * k;
    p3PadVelY += (wantY - p3PadVelY) * k;
    if (p3PadVelX != 0) p3PadRotX = padWrap(p3PadRotX + p3PadVelX * dt);
    if (p3PadVelY != 0) p3PadRotY = padWrap(p3PadRotY + p3PadVelY * dt);
  }

  // ★スティック（倒している間だけ。離すと元に戻す）
  float lx = plxPad.lx, ly = plxPad.ly, rx = plxPad.rx, ry = plxPad.ry;
  // ★2026-12-01 ZOOM は CC#012 の今の位置（plxZoomBase）から足し引き。離すとフェーダーの位置に戻る
  if (ly != 0) { plxZoom = constrain(plxZoomBase - ly * 0.5f, 0, 1); padZoomActive = true; }
  else if (padZoomActive) { plxZoom = plxZoomBase; padZoomActive = false; }
  if (lx != 0) { lcCC[LC_CC_KALEIDO_ROTATION] = Math.abs(lx); lcCCReceived[LC_CC_KALEIDO_ROTATION] = true; padRotActive = true; }
  else if (padRotActive) { lcCC[LC_CC_KALEIDO_ROTATION] = 0; padRotActive = false; }
  if (ry != 0) { p3Fog = constrain(-ry, 0, 1); padFogActive = true; }
  else if (padFogActive) { p3Fog = 0; padFogActive = false; }
  if (rx != 0) { p3Orbit = constrain(Math.abs(rx), 0, 1); padOrbitActive = true; }
  else if (padOrbitActive) { p3Orbit = 0; padOrbitActive = false; }
}

// ★2026-12-02 調べる用の記録（PLX_CAP_VJ フォルダの plx_pad_log.txt）。向きが戻らない原因を確かめるため
final boolean PAD_LOG = true;
int padLogLast = 0;
void padLog(String what) {
  if (!PAD_LOG) return;
  try {
    String line = nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2) + " " + what
      + " | padRot " + nf(p3PadRotX, 0, 3) + "," + nf(p3PadRotY, 0, 3)
      + " vel " + nf(p3PadVelX, 0, 3) + "," + nf(p3PadVelY, 0, 3)
      + " turn " + nf(p3TurnX, 0, 3) + "," + nf(p3TurnY, 0, 3) + " -> " + nf(p3TurnTX, 0, 3) + "," + nf(p3TurnTY, 0, 3)
      + " tilt " + nf(p3TiltNow, 0, 3) + " orbit " + nf(p3Orbit, 0, 3) + "/" + nf(p3OrbitAngle, 0, 3)
      + " kRot " + nf(kaleidoRotation, 0, 3)
      + " return " + padRotReturn
      + " dn " + (plxPad.down[PB_UP] ? "U" : "") + (plxPad.down[PB_DOWN] ? "D" : "") + (plxPad.down[PB_LEFT] ? "L" : "") + (plxPad.down[PB_RIGHT] ? "R" : "")
      + " stick " + nf(plxPad.lx, 0, 2) + "," + nf(plxPad.ly, 0, 2) + "," + nf(plxPad.rx, 0, 2) + "," + nf(plxPad.ry, 0, 2)
      + " cubes " + p3CubeCount + " 3D " + plx3dActive();
    java.io.FileWriter fw = new java.io.FileWriter(sketchPath("plx_pad_log.txt"), true);
    fw.write(line + "\n");
    fw.close();
  } catch (Exception e) { }
}

// ★2026-12-02 L2：向きを全部、正面に戻す（戻り切るまで面倒を見る）
final int PAD_RESET_MS = 500;           // ★L2 で正面に戻る時間（ミリ秒）
int padResetStart = 0;
float rsPadX, rsPadY, rsTurnX, rsTurnY, rsTilt, rsOrbit, rsKRot, rsSpin; // L2 を押した時の角度

// 一番近い「正面と同じ向き」からのずれ（-PI〜PI）
float padNear0(float a) {
  return a - (float)(Math.floor(a / TWO_PI + 0.5) * TWO_PI);
}

void padResetView() {
  padResetStart = millis();
  rsPadX = padNear0(p3PadRotX);  rsPadY = padNear0(p3PadRotY);
  rsTurnX = padNear0(p3TurnX);   rsTurnY = padNear0(p3TurnY);
  rsTilt = p3TiltNow;            rsOrbit = p3OrbitAngle;
  rsKRot = padNear0(kaleidoRotation);
  rsSpin = p3SpinAmt;
  padRotReturn = true;
  p3PadVelX = 0;
  p3PadVelY = 0;
  p3ResetView();                                  // □・波動拳・キューブそれぞれの回転・TILT・ORBIT
  lcCC[LC_CC_KALEIDO_ROTATION] = 0;               // 画面の回転（CC#024 / 左スティック左右）も止めて元の角度へ
  padKaleidoReturn = true;
  padRotActive = false;
  padOrbitActive = false;
}

void padAction(int b) {
  println("[PAD] " + PAD_BTN_NAMES[b]);
  padLog("PRESS " + PAD_BTN_NAMES[b]);
  if (b == PB_CRS) startPad14Ripple(100);            // × 波紋（全画面の中心）
  else if (b == PB_L2) padResetView();               // L2 パネルの向きを元に戻す（2026-12-01 ○ と入れ替え）
  else if (b == PB_SQR) {                            // □ 90度くるっと（止めていた回転もまた回り出す）
    int t = millis();
    if (t - padQcfRight < PAD_CMD_MS) p3SuperSpin(1);        // 波動拳（↓ ↘ → + □）
    else if (t - padQcfLeft < PAD_CMD_MS) p3SuperSpin(-1);   // 逆向き（↓ ↙ ← + □）
    else { p3Turn(); p3SpinOn = true; }
    padQcfRight = padQcfLeft = -100000;
  }
  else if (b == PB_DOWN) padCmdDown = millis();       // 波動拳の入力：↓
  else if (b == PB_RIGHT) { if (millis() - padCmdDown < PAD_CMD_MS) padQcfRight = millis(); } // ↓ のすぐ後の →
  else if (b == PB_LEFT) { if (millis() - padCmdDown < PAD_CMD_MS) padQcfLeft = millis(); }  // ↓ のすぐ後の ←
  else if (b == PB_CIR) p3Jump();                    // ○ ジャンプ（2026-12-01 L2 と入れ替え）
  else if (b == PB_TRI) {                          // △ マスの大きさを順番に
    setGridPreset((presetIndex + 1) % presets.length);
  } else if (b == PB_R1) {                           // R1 キューブを1つ増やす
    p3CubePingPong();
    println("[PAD] CUBE " + p3CubeCount);
  } else if (b == PB_L1) {                           // L1 キューブを1つ減らす（0 = 平らなパネル）
    p3CubeNext(-1);
    println("[PAD] CUBE " + p3CubeCount);
  } else if (b == PB_R2) {                           // R2 タイルのフィルターを次へ（L2 は何もしない）
    int f = (tileFilter + 1) % 6;
    lcCC[LC_FADER_5] = (f + 0.5f) / 6.0f;
    lcCCReceived[LC_FADER_5] = true;
  } else if (b == PB_L3) setGridPreset(Math.max(0, presetIndex - 1));                  // L3 マスを大きく
  else if (b == PB_R3) setGridPreset(Math.min(presets.length - 1, presetIndex + 1)); // R3 細かく
  // ↑ ↓ ← → は押している間パネルを回す（plxPadUpdate の中）
  else if (b == PB_SEL) {                            // SELECT オーブを出す / 消す（CC#011 と同じ値を動かす）
    if (lcCC[LC_FADER_7] > 0.001) { padOrbBackup = lcCC[LC_FADER_7]; lcCC[LC_FADER_7] = 0; }
    else { lcCC[LC_FADER_7] = padOrbBackup > 0.001 ? padOrbBackup : 0.15f; }
    lcCCReceived[LC_FADER_7] = true;
  } else if (b == PB_START) {                        // START 全部リセット
    resetAll();
    padBgIndex = 0;
  }
}
