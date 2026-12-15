// =====================================================
// ★PLX_ARDUINO（2026-11-27）Arduino Nano の LED 7個を音に合わせて光らせる
// =====================================================
// ・Arduino 側は PLX_LED.ino（LED 1〜7 = D2〜D8）
// ・LED 1〜7 それぞれに「どの音で光るか」を決める（PLX CONTROL の ARDUINO の段でクリックして選ぶ）
//     OFF / KICK / SNARE / CLAP / HAT / OPEN / TOM / BASS / BEAT（PLX のビート）
// ・音が聞こえたら HOLD（ミリ秒）だけ光って消える
// ・ARDUINO ON / OFF：OFF にすると LED を全部消して、Arduino とのつながりを切る
// ・TEST：LED を 1 → 7 の順に光らせる（配線の確認）
// ・Arduino は名前（usbserial / usbmodem など）で自動で探す。PLX_LED.ino が入っている Arduino だけにつなぐ
// ・通信は映像とも音の分析とも別のスレッドでやる（つながらない・抜けた時も映像は止まらない）
//   抜けたら 2 秒ごとに探し直し、挿し直せば自動でつながる
// ・PLX が止まっても、Arduino は 2 秒何も届かなければ LED を全部消す
// ・設定は data/plx_arduino.json に保存され、次の起動で読み込まれる
// ・本体のタブは変えていない。PLX_SOUND の3か所（「★PLX_ARDUINO」で検索）から呼んでいる
// =====================================================

import processing.serial.*; // ★Serial ライブラリ（Processing に最初から入っている）。中の jssc を直接使う
import jssc.*;

final int LED_COUNT = 7;
final int LED_SRC_OFF = 0, LED_SRC_BEAT = 8; // 1〜7 = SND_NAMES の 0〜6（KICK〜BASS）
final String[] LED_SRC_NAMES = { "OFF", "KICK", "SNARE", "CLAP", "HAT", "OPEN", "TOM", "BASS", "BEAT" };
final String ARD_FILE = "plx_arduino.json";
final int ARD_BAUD = 115200;
final String ARD_HELLO = "PLX_LED";          // ★PLX_LED.ino が返す名前
final String[] ARD_PORT_HINTS = { "usbserial", "usbmodem", "wchusbserial", "slab_usbtouart", "ttyusb", "ttyacm" };

// ★起動時の設定（data/plx_arduino.json があればそちらが優先）
boolean ardOn = true;                                    // ARDUINO ON / OFF
int[] ledSrc = { 1, 2, 3, 4, 5, 6, 7 };                  // LED 1〜7 の音（1 = KICK … 7 = BASS）
int ledHoldMs = 80;                                      // ★光っている長さ（ミリ秒）
final int LED_HOLD_MIN = 20, LED_HOLD_MAX = 1000;

PlxArduino plxArduino = new PlxArduino();

class PlxArduino {
  java.util.concurrent.atomic.AtomicLongArray offAt = new java.util.concurrent.atomic.AtomicLongArray(LED_COUNT); // この時刻（ms）まで光る
  volatile String status = "starting";
  volatile String portName = "";
  volatile boolean connected = false;
  volatile int shownMask = 0;       // 今 Arduino に送ってある LED の状態（画面のランプ用）
  volatile long testStart = -1;     // TEST を押した時刻
  boolean started = false;

  SerialPort port = null;
  int sentMask = -1;
  long lastSend = 0, lastScan = -100000;
  StringBuilder rx = new StringBuilder();

  long nowMs() { return System.nanoTime() / 1000000L; }

  void start() {
    if (started) return;
    started = true;
    plxArduinoLoad();
    Thread t = new Thread(new Runnable() {
      public void run() { loop(); }
    }, "PLX_ARDUINO");
    t.setDaemon(true);
    t.start();
    // 終了する時に LED を消す
    Runtime.getRuntime().addShutdownHook(new Thread(new Runnable() {
      public void run() { closePort(true); }
    }));
  }

  // LED i（0〜6）を HOLD だけ光らせる（どのスレッドから呼んでもよい）
  void flash(int i) {
    if (i < 0 || i >= LED_COUNT) return;
    offAt.set(i, nowMs() + ledHoldMs);
  }

  // ---------------------------------------------------
  // 通信のスレッド
  // ---------------------------------------------------
  void loop() {
    while (true) {
      try {
        if (!ardOn) {
          if (port != null) closePort(true);
          status = "OFF";
        } else if (port == null) {
          if (nowMs() - lastScan > 2000) {
            lastScan = nowMs();
            connect();
          }
        } else {
          readIncoming();
          sendState();
        }
      } catch (Throwable e) {
        println("[ARDUINO] " + e);
        closePort(false);
        status = "lost connection - searching...";
      }
      // ★つながっている時は 2ms ごと（LED の光る長さを正確に）。OFF・探している間はゆっくり（軽量化）
      try { Thread.sleep(port != null ? 2 : 50); } catch (InterruptedException e) { return; }
    }
  }

  int wantMask() {
    long now = nowMs();
    int m = 0;
    for (int i = 0; i < LED_COUNT; i++) if (now < offAt.get(i)) m |= (1 << i);
    // TEST：1 → 7 の順に 0.12 秒ずつ、2回
    if (testStart >= 0) {
      long dt = now - testStart;
      int step = (int)(dt / 120);
      if (step >= LED_COUNT * 2) testStart = -1;
      else m |= 1 << (step % LED_COUNT);
    }
    return m;
  }

  void sendState() throws Exception {
    int m = wantMask();
    StringBuilder sb = new StringBuilder();
    if (sentMask < 0) {
      sb.append('0');
      sentMask = 0;
    }
    for (int i = 0; i < LED_COUNT; i++) {
      int bit = 1 << i;
      if ((m & bit) != (sentMask & bit)) sb.append((m & bit) != 0 ? (char)('1' + i) : (char)('a' + i));
    }
    long now = nowMs();
    if (sb.length() == 0 && now - lastSend >= 500) sb.append('h'); // 生きてるよの合図
    if (sb.length() > 0) {
      if (!port.writeString(sb.toString())) throw new Exception("write failed");
      lastSend = now;
      sentMask = m;
      shownMask = m;
    }
  }

  void readIncoming() throws Exception {
    int n = port.getInputBufferBytesCount();
    if (n <= 0) return;
    String s = port.readString(n);
    if (s != null && s.length() > 0) {
      rx.append(s);
      if (rx.length() > 200) rx.delete(0, rx.length() - 200);
    }
  }

  // ---------------------------------------------------
  // Arduino を探してつなぐ
  // ---------------------------------------------------
  String[] candidatePorts() {
    java.util.LinkedHashSet<String> all = new java.util.LinkedHashSet<String>();
    try {
      for (String p : SerialPortList.getPortNames("/dev/", java.util.regex.Pattern.compile("cu\\..*"))) all.add(p);
    } catch (Throwable e) { }
    try {
      for (String p : SerialPortList.getPortNames()) all.add(p);
    } catch (Throwable e) { }
    // 名前が Arduino らしいものだけ。Mac は cu. を先に（tty. は開く時に待たされることがある）
    StringList cu = new StringList(), other = new StringList();
    for (String p : all) {
      String l = p.toLowerCase();
      boolean hit = false;
      for (String h : ARD_PORT_HINTS) if (l.indexOf(h) >= 0) hit = true;
      if (!hit) continue;
      if (l.indexOf("/cu.") >= 0) cu.append(p); else other.append(p);
    }
    // 同じ機器の tty. は、cu. があれば使わない
    for (String p : other.array()) {
      String twin = p.replace("/tty.", "/cu.");
      if (!cu.hasValue(twin)) cu.append(p);
    }
    return cu.array();
  }

  void connect() {
    String[] ports = candidatePorts();
    if (ports.length == 0) {
      status = "no Arduino found (USB) - searching...";
      return;
    }
    for (String p : ports) {
      if (!ardOn) return;
      status = "checking " + p;
      SerialPort sp = new SerialPort(p);
      try {
        sp.openPort();
        sp.setParams(ARD_BAUD, 8, 1, 0);
        try { sp.setDTR(true); } catch (Throwable e) { } // ★Nano はここで起動し直す（約 1.5 秒）
        // 起動の挨拶「PLX_LED」を待つ。来なければ ? を送って聞く
        rx.setLength(0);
        long t0 = nowMs(), lastAsk = 0;
        boolean found = false;
        while (nowMs() - t0 < 3500) {
          int n = sp.getInputBufferBytesCount();
          if (n > 0) {
            rx.append(sp.readString(n));
            if (rx.indexOf(ARD_HELLO) >= 0) { found = true; break; }
          }
          if (nowMs() - t0 > 1800 && nowMs() - lastAsk > 400) {
            sp.writeString("?");
            lastAsk = nowMs();
          }
          Thread.sleep(10);
        }
        if (!found) {
          println("[ARDUINO] " + p + ": no answer from PLX_LED.ino (is PLX_LED.ino uploaded?)");
          try { sp.closePort(); } catch (Throwable e) { }
          status = "Arduino found but PLX_LED.ino not answering";
          continue;
        }
        port = sp;
        portName = p;
        connected = true;
        sentMask = -1;
        lastSend = 0;
        rx.setLength(0);
        status = "connected: " + p.replace("/dev/", "");
        println("[ARDUINO] Connected: " + p);
        return;
      } catch (Throwable e) {
        try { sp.closePort(); } catch (Throwable e2) { }
        println("[ARDUINO] Cannot open " + p + ": " + e.getMessage());
        status = "cannot open " + p.replace("/dev/", "");
      }
    }
  }

  synchronized void closePort(boolean allOff) {
    SerialPort sp = port;
    port = null;
    connected = false;
    shownMask = 0;
    if (sp == null) return;
    try { if (allOff) sp.writeString("0"); } catch (Throwable e) { }
    try { sp.closePort(); } catch (Throwable e) { }
    println("[ARDUINO] Disconnected");
  }
}

// =====================================================
// ほかのタブから呼ぶ
// =====================================================
// draw() のたび（plxSoundUpdate の中）。最初の1回で通信のスレッドを始める
void plxArduinoUpdate() {
  plxArduino.start();
  plxWifiUpdate(); // ★PLX_WIFI 7×7 LED 基板（Wi-Fi）にも同じ光り方を送る
}

// 音が聞こえた瞬間（PLX_SOUND の分析スレッドから）。kind = SK_KICK など
void plxLedSound(int kind) {
  if (!ardOn) return;
  for (int i = 0; i < LED_COUNT; i++) if (ledSrc[i] == kind + 1) plxArduino.flash(i);
}

// PLX のビートごと（plxGridBeat から）
void plxLedBeat() {
  if (!ardOn) return;
  for (int i = 0; i < LED_COUNT; i++) if (ledSrc[i] == LED_SRC_BEAT) plxArduino.flash(i);
}

void plxArduinoSave() {
  JSONObject j = new JSONObject();
  j.setBoolean("on", ardOn);
  j.setInt("holdMs", ledHoldMs);
  JSONArray a = new JSONArray();
  for (int i = 0; i < LED_COUNT; i++) a.setString(i, LED_SRC_NAMES[ledSrc[i]]);
  j.setJSONArray("leds", a);
  try {
    saveJSONObject(j, dataPath(ARD_FILE));
  } catch (Exception e) {
    println("[ARDUINO] Cannot save data/" + ARD_FILE + ": " + e.getMessage());
  }
}

void plxArduinoLoad() {
  File f = new File(dataPath(ARD_FILE));
  if (!f.exists()) return;
  try {
    JSONObject j = loadJSONObject(f.getAbsolutePath());
    ardOn = j.getBoolean("on", ardOn);
    ledHoldMs = constrain(j.getInt("holdMs", ledHoldMs), LED_HOLD_MIN, LED_HOLD_MAX);
    JSONArray a = j.getJSONArray("leds");
    if (a != null) {
      for (int i = 0; i < LED_COUNT && i < a.size(); i++) {
        String n = a.getString(i);
        for (int s = 0; s < LED_SRC_NAMES.length; s++) if (LED_SRC_NAMES[s].equals(n)) ledSrc[i] = s;
      }
    }
    println("[ARDUINO] Loaded settings: data/" + ARD_FILE);
  } catch (Exception e) {
    println("[ARDUINO] Cannot read data/" + ARD_FILE + ": " + e.getMessage());
  }
}
