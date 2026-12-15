// =====================================================
// ★PLX_WIFI（2026-12-15）7×7 LED 基板（ESP32）を Wi-Fi で光らせる。Mac とケーブルでつながなくてよい
// =====================================================
// ・基板側は led7x7_plx.ino（ESP32 DevKitC + MAX7219、7×7 = 49 個）
// ・Mac と基板を同じ Wi-Fi につなぐだけ。IP アドレスの設定はいらない
//   （PLX が UDP でネットワーク全体に送る → 基板が「PLX_LED7」と返事 → それからは基板だけに送る）
// ・光らせ方は PLX_ARDUINO と同じ設定を使う（PLX CONTROL の ARDUINO の段）
//     LED 1〜7 の音  → 基板の 列 1〜7（左から）。その音が聞こえたら列がまるごと HOLD だけ光る
//     ON / OFF・TEST・HOLD もそのまま効く
//   USB の Arduino Nano とも同時に使える（両方光る）
// ・音の分析は今まで通り PLX（Mac）でやる。基板にマイクはいらない
// ・通信は別のスレッド。基板が見つからなくても映像は止まらない
// ・PLX が止まったら、基板は 2 秒で全部消える
// ・本体のタブは変えていない。PLX_ARDUINO から呼び出し 1 行、PLX_CONTROL の ARDUINO の表示に 2 か所（「★PLX_WIFI」で検索）
// =====================================================

final int WIFI_PORT = 7749;              // ★基板の led7x7_plx.ino と同じ番号
final String WIFI_HELLO = "PLX_LED7";    // ★基板が返す名前

PlxWifi plxWifi = new PlxWifi();

class PlxWifi {
  volatile boolean connected = false;   // 基板から返事が来ている
  volatile String boardIp = "";
  volatile int shownMask = 0;           // 今 基板に送ってある LED 1〜7（列）の状態（画面のランプ用）
  boolean started = false;

  java.net.DatagramSocket sock = null;
  java.net.InetAddress board = null;    // 返事をくれた基板（見つかるまでは null = ネットワーク全体に送る）
  long lastReply = -100000, lastSend = 0;
  int sentMask = -1;
  int seq = 0;

  long nowMs() { return System.nanoTime() / 1000000L; }

  void start() {
    if (started) return;
    started = true;
    Thread t = new Thread(new Runnable() {
      public void run() { loop(); }
    }, "PLX_WIFI");
    t.setDaemon(true);
    t.start();
    Runtime.getRuntime().addShutdownHook(new Thread(new Runnable() {
      public void run() { try { send(0); } catch (Throwable e) { } }
    }));
  }

  void loop() {
    while (true) {
      try {
        if (sock == null) {
          sock = new java.net.DatagramSocket();
          sock.setBroadcast(true);
          sock.setSoTimeout(1);
        }
        readReplies();
        int m = ardOn ? plxArduino.wantMask() : 0;
        long now = nowMs();
        // 変わった時はすぐ、変わらなくても 0.2 秒ごとに送る（基板の「2 秒で消える」を防ぐ・見つけ直す）
        if (m != sentMask || now - lastSend >= 200) {
          if (ardOn || sentMask != 0) send(m);
        }
      } catch (Throwable e) {
        println("[WIFI] " + e);
        try { if (sock != null) sock.close(); } catch (Throwable e2) { }
        sock = null;
        board = null;
        connected = false;
        try { Thread.sleep(1000); } catch (InterruptedException ie) { return; }
      }
      try { Thread.sleep(2); } catch (InterruptedException e) { return; }
    }
  }

  // 列 i（0〜6）が光る → 7 行すべての bit i を立てる
  void send(int mask) throws Exception {
    if (sock == null) return;
    byte[] p = new byte[11];
    p[0] = 'P'; p[1] = 'L'; p[2] = '7';
    p[3] = (byte)(seq++ & 0xFF);
    for (int r = 0; r < 7; r++) p[4 + r] = (byte)(mask & 0x7F);
    // 基板の返事が 3 秒来なければ、またネットワーク全体に送って探す
    if (board != null && nowMs() - lastReply > 3000) {
      board = null;
      connected = false;
      println("[WIFI] LED board lost - searching...");
    }
    if (board != null) {
      sock.send(new java.net.DatagramPacket(p, p.length, board, WIFI_PORT));
    } else {
      for (java.net.InetAddress a : broadcastAddrs()) {
        try { sock.send(new java.net.DatagramPacket(p, p.length, a, WIFI_PORT)); } catch (Throwable e) { }
      }
    }
    lastSend = nowMs();
    sentMask = mask;
    shownMask = mask;
  }

  // 255.255.255.255 と、Mac の各ネットワーク（Wi-Fi 等）のブロードキャスト先
  java.util.ArrayList<java.net.InetAddress> bcCache = null;
  long bcTime = -100000;
  java.util.ArrayList<java.net.InetAddress> broadcastAddrs() {
    if (bcCache != null && nowMs() - bcTime < 5000) return bcCache;
    java.util.ArrayList<java.net.InetAddress> l = new java.util.ArrayList<java.net.InetAddress>();
    try { l.add(java.net.InetAddress.getByName("255.255.255.255")); } catch (Throwable e) { }
    try {
      java.util.Enumeration<java.net.NetworkInterface> e = java.net.NetworkInterface.getNetworkInterfaces();
      while (e != null && e.hasMoreElements()) {
        java.net.NetworkInterface ni = e.nextElement();
        if (!ni.isUp() || ni.isLoopback()) continue;
        for (java.net.InterfaceAddress ia : ni.getInterfaceAddresses()) {
          java.net.InetAddress b = ia.getBroadcast();
          if (b != null && !l.contains(b)) l.add(b);
        }
      }
    } catch (Throwable e) { }
    bcCache = l;
    bcTime = nowMs();
    return l;
  }

  void readReplies() throws Exception {
    byte[] b = new byte[64];
    for (int k = 0; k < 8; k++) {
      java.net.DatagramPacket p = new java.net.DatagramPacket(b, b.length);
      try {
        sock.receive(p);
      } catch (java.net.SocketTimeoutException e) {
        return;
      }
      String s = new String(p.getData(), 0, p.getLength(), "US-ASCII");
      if (!s.startsWith(WIFI_HELLO)) continue;
      lastReply = nowMs();
      if (board == null || !board.equals(p.getAddress())) {
        board = p.getAddress();
        boardIp = board.getHostAddress();
        println("[WIFI] LED board found: " + boardIp);
      }
      connected = true;
    }
  }
}

// draw() のたび（PLX_ARDUINO の plxArduinoUpdate から）。最初の1回で通信のスレッドを始める
void plxWifiUpdate() {
  plxWifi.start();
}
