// =====================================================
// ★PLX_BLENDER（2026-11-27）Blender のデータ（オブジェクトの集合体）を PLX に重ねて、音に合わせて動かす
// =====================================================
// ・Blender で書き出したデータを PLX_CAP_VJ/data/Blender/ に置く
//     ★おすすめ：glTF 2.0（.glb）… マテリアル（色・メタリック・粗さ・放射・画像）とオブジェクトの位置がそのまま入る（PLX_GLB）
//     Wavefront（.obj）… .mtl とテクスチャ画像も同じフォルダに
//   ※フォルダにいくつかある時は、一番新しく保存したもの（.glb / .obj）を使う
// ・Blender で書き出し直すと、PLX を止めずに自動で読み込み直す（1秒ごとに見ている）
//   読み込みは映像と別のスレッドでやるので、大きいデータでも映像は止まらない
// ・今は「全体を1つ」として動かす
//     TRIGGER の音（KICK など / BEAT）が鳴るたびに、全体がふくらんで戻る（PULSE = ふくらむ量）
//     いつもはゆっくり回る（★2026-11-27 X・Y・Z の3つの軸で、それぞれ違う速さで回る：BLENDER_SPIN_X / Y / Z）
//     ★2026-11-27 浮遊：ふわふわ上下に漂い、少し左右に流れ、ゆらゆら傾く（BLENDER_FLOAT_*。0 で止まる）
//     大きさ（SIZE）は 100% = 画面の高さの BLENDER_FIT くらいに自動で合わせた大きさ
// ・★2026-11-27 見え方（MODE）：SOLID（色と陰影）/ WIRE（ワイヤーフレームだけ）/ SOLID+WIRE（色の上に線）
//     ワイヤーフレームは Blender のメッシュの辺をそのまま線にする（同じ辺は1本にまとめる）
//     線の色：WIRE の時 BLENDER_WIRE_COLOR / SOLID+WIRE の時 BLENDER_WIRE_ON_SOLID（Blender の線のような暗い色）
// ・★2026-11-27 照らし方を Blender の「マテリアルプレビュー」に近く
//     上から柔らかい光・横から補う光・後ろから縁を光らせる光。.mtl のつや（Ns・Ks）も使う
//     環境の光がマテリアルの色を白っぽくしないよう、各面の環境色をその面の色にそろえる
//     形のなめらかさは .obj の法線をそのまま使う（Blender で書き出す時「法線」にチェック）
// ・重なる順番：タイル →（ZOOM はタイルだけ）→ オーブ → カレイド → ★Blender → 動画
//   ★2026-11-27 Blender の 3D はカレイド・画面回転（CC#024）とは別（かからない）
// ・★2026-11-27 画面の上で大きな丸を描いて動く（BLENDER_ORBIT_R / BLENDER_ORBIT_SPEED）
// ・★2026-11-27 CAP を貼る機能はなし（うまく貼れなかったので外した）
// ・★2026-11-27 MOTION（動き方）：PLX CONTROL の BLENDER の段で選ぶ
//     FLOAT：今までどおり（3軸でゆっくり回る・浮遊・大きな丸）
//     TOP  ：真上から見た向きにして、Blender の Z 軸（上下の軸）だけで回る＝画面の中でくるくる回る
//            奥行きは固定。ほかの軸では回らない
//            画面全体を使って大きく回る（BLENDER_TOP_RX / RY の楕円）
// ・PLX CONTROL の BLENDER の段で ON/OFF・TRIGGER・PULSE・SIZE を変えられる（data/plx_blender.json に保存）
// =====================================================

final String BLENDER_DIR = "Blender";      // ★data の中のフォルダ
final float BLENDER_FIT = 0.6;             // ★SIZE 100% の時、画面の高さのどれくらいに収めるか
final float BLENDER_SPIN_X = 0.23;         // ★X 軸（前後に転がる）の回る速さ（ラジアン/秒。0 で止まる）
final float BLENDER_SPIN_Y = 0.31;         // ★Y 軸（その場で横に回る）
final float BLENDER_SPIN_Z = 0.17;         // ★Z 軸（画面の中で回る）
// ★画面の上で大きな丸を描く
final float BLENDER_ORBIT_R = 0.33;        // ★丸の半径（画面の短い辺に対する割合。0 で真ん中にとどまる）
final float BLENDER_ORBIT_SPEED = 0.22;    // ★丸を回る速さ（ラジアン/秒。0.22 で約29秒で1周）
// ★MOTION
final int BM_FLOAT = 0, BM_TOP = 1;
final String[] BLENDER_MOTION_NAMES = { "FLOAT", "TOP" };
final float BLENDER_TOP_RX = 0.36;         // ★TOP：横に回る幅（画面の幅に対する割合）
final float BLENDER_TOP_RY = 0.36;         // ★TOP：縦に回る幅（画面の高さに対する割合）
final float BLENDER_TOP_SPIN_Z = 0.5;      // ★TOP：Blender の Z 軸で回る速さ（ラジアン/秒。マイナスで逆回り）
final float BLENDER_PULSE_DECAY = 0.0065;  // ★ふくらみが戻る速さ（大きいほど早く戻る。1ms あたり）
// ★浮遊（ふわふわ漂う）
final float BLENDER_FLOAT_UP = 0.035;      // ★上下に漂う幅（画面の高さに対する割合）
final float BLENDER_FLOAT_SIDE = 0.025;    // ★左右・前後に流れる幅（画面の高さに対する割合）
final float BLENDER_FLOAT_TILT = 0.12;     // ★ゆらゆら傾く角度（ラジアン ≒ 7度）
final float BLENDER_FLOAT_SPEED = 0.35;    // ★漂う速さ（1.0 で約6秒で1回上下。小さいほどゆっくり）
final String BLENDER_FILE = "plx_blender.json";
// ★見え方
final int BL_SOLID = 0, BL_WIRE = 1, BL_SOLID_WIRE = 2;
final String[] BLENDER_MODE_NAMES = { "SOLID", "WIRE", "SOLID+WIRE" };
final int BLENDER_WIRE_COLOR = 0xFFE6F0FF;     // ★WIRE の時の線の色
final int BLENDER_WIRE_ON_SOLID = 0x60101418;  // ★SOLID+WIRE の時の線の色（透ける暗い色。細かいメッシュで真っ黒にならないよう薄め。濃くするなら先頭の 60 を C0 などに）
final float BLENDER_WIRE_WEIGHT = 1.0;         // ★線の太さ（px）
final int BLENDER_WIRE_MAX_EDGES = 600000;     // ★これより辺が多い時はワイヤーフレームを作らない（重すぎるので）
final int BLENDER_TRIG_BEAT = 7;           // 0〜6 = SND_NAMES（KICK〜BASS）/ 7 = BEAT / 8 = OFF
final String[] BLENDER_TRIG_NAMES = { "KICK", "SNARE", "CLAP", "HAT", "OPEN", "TOM", "BASS", "BEAT", "OFF" };

boolean blendOn = true;
int blendTrig = 0;        // KICK
float blendPulse = 0.3;   // ふくらむ量（0.3 = 30% 大きくなる）
float blendSize = 1.0;    // SIZE（1.0 = 100%）
int blendMode3d = BL_SOLID; // ★MODE
int blendMotion = BM_FLOAT;  // ★MOTION

PlxBlender plxBlender = new PlxBlender();

class PlxBlender {
  PGraphics buf;
  PShape shape = null;            // 描く形（P3D 用に変換したもの）
  volatile PShape loadedObj = null; // 裏で読み終わった形（次のフレームで変換する）
  volatile float[] loadedEdges = null; // ★ワイヤーフレームの辺（x1,y1,z1,x2,y2,z2 …）
  PShape wire = null;
  volatile PVector loadedCenter, loadedSize;
  PVector center = new PVector(), size = new PVector(1, 1, 1);
  volatile String status = "no data (put .glb / .obj in data/" + BLENDER_DIR + "/)";
  volatile GlbModel loadedGlb = null; // ★裏で読み終わった .glb
  volatile boolean loading = false;
  String curPath = "";
  long curStamp = -1;
  long lastCheck = 0;
  boolean started = false;
  boolean settingsLoaded = false;

  float pulseEnv = 0;      // 0〜1
  int lastMs = 0;
  long[] seenHit = new long[7];
  float angX = 0, angY = 0, angZ = 0;
  float orbitA = 0;        // ★大きな丸のどこにいるか
  float topZ = 0;          // ★TOP の Z 軸（Blender）の角度
  float floatT = 0;        // 浮遊の時間（秒）

  // 1秒ごと：data/Blender/ の一番新しい .obj が変わっていたら裏で読み込む
  void checkFile() {
    if (loading) return;
    long now = System.currentTimeMillis();
    if (now - lastCheck < 1000) return;
    lastCheck = now;
    File dir = new File(dataPath(BLENDER_DIR));
    if (!dir.isDirectory()) {
      dir.mkdirs();
      return;
    }
    File newest = null;
    File[] fs = dir.listFiles();
    if (fs == null) return;
    for (File f : fs) {
      String fn = f.getName().toLowerCase();
      if (!fn.endsWith(".obj") && !fn.endsWith(".glb")) continue;
      if (newest == null || f.lastModified() > newest.lastModified()) newest = f;
    }
    if (newest == null) {
      if (shape == null) status = "no data (put .glb / .obj in data/" + BLENDER_DIR + "/)";
      return;
    }
    long stamp = newest.lastModified() ^ (newest.length() << 20);
    if (newest.getAbsolutePath().equals(curPath) && stamp == curStamp) return;
    // 書き出しの途中かもしれないので、0.5 秒おいて大きさが変わらなければ読む
    final File target = newest;
    final long len0 = newest.length();
    loading = true;
    status = "loading " + target.getName() + " ...";
    Thread t = new Thread(new Runnable() {
      public void run() { load(target, len0); }
    }, "PLX_BLENDER_LOAD");
    t.setDaemon(true);
    t.start();
  }

  void load(File f, long len0) {
    try {
      Thread.sleep(500);
      if (f.length() != len0) { loading = false; return; } // まだ書いている途中 → 次の確認で
      long t0 = System.currentTimeMillis();
      if (f.getName().toLowerCase().endsWith(".glb")) {
        // ★glTF バイナリ（PLX_GLB）
        GlbModel gm = loadGlb(f);
        float[] mm = glbBounds(gm);
        if (gm.triangles == 0) {
          status = "no shapes in " + f.getName();
        } else {
          loadedCenter = new PVector((mm[0] + mm[3]) * 0.5f, (mm[1] + mm[4]) * 0.5f, (mm[2] + mm[5]) * 0.5f);
          loadedSize = new PVector(Math.max(1e-6f, mm[3] - mm[0]), Math.max(1e-6f, mm[4] - mm[1]), Math.max(1e-6f, mm[5] - mm[2]));
          float[] edges = glbEdges(gm, Math.max(loadedSize.x, Math.max(loadedSize.y, loadedSize.z)), BLENDER_WIRE_MAX_EDGES);
          if (edges == null) println("[BLENDER] Too many edges for WIRE (max " + BLENDER_WIRE_MAX_EDGES + ")");
          loadedEdges = edges;
          loadedGlb = gm;
          println("[BLENDER] Loaded " + f.getName() + ": " + gm.objects + " objects / " + gm.triangles + " triangles / "
            + (edges == null ? "-" : String.valueOf(edges.length / 6)) + " edges / " + (System.currentTimeMillis() - t0) + " ms");
          status = f.getName() + " (" + gm.objects + " objects / " + gm.triangles + " tris)";
        }
        curPath = f.getAbsolutePath();
        curStamp = f.lastModified() ^ (f.length() << 20);
        loading = false;
        return;
      }
      PShape obj = new PShapeOBJ(PLX_CAP_VJ.this, f.getAbsolutePath());
      // 全体の大きさと中心（自動で画面に合わせるため）
      float[] mm = { Float.MAX_VALUE, Float.MAX_VALUE, Float.MAX_VALUE, -Float.MAX_VALUE, -Float.MAX_VALUE, -Float.MAX_VALUE };
      int[] count = { 0, 0 };
      bounds(obj, mm, count);
      if (count[0] == 0) {
        status = "no shapes in " + f.getName();
      } else {
        loadedCenter = new PVector((mm[0] + mm[3]) * 0.5f, (mm[1] + mm[4]) * 0.5f, (mm[2] + mm[5]) * 0.5f);
        loadedSize = new PVector(Math.max(1e-6f, mm[3] - mm[0]), Math.max(1e-6f, mm[4] - mm[1]), Math.max(1e-6f, mm[5] - mm[2]));
        float[] edges = buildEdges(obj, Math.max(loadedSize.x, Math.max(loadedSize.y, loadedSize.z)));
        loadedEdges = edges;
        loadedObj = obj;
        int objs = countObjects(f);
        if (edges == null) println("[BLENDER] Too many edges for WIRE (max " + BLENDER_WIRE_MAX_EDGES + ")");
        println("[BLENDER] Loaded " + f.getName() + ": " + objs + " objects / " + count[1] + " faces / "
          + (System.currentTimeMillis() - t0) + " ms");
        status = f.getName() + " (" + objs + " objects / " + count[1] + " faces)";
      }
      curPath = f.getAbsolutePath();
      curStamp = f.lastModified() ^ (f.length() << 20);
    } catch (Throwable e) {
      status = "cannot read " + f.getName() + ": " + e.getMessage();
      println("[BLENDER] " + status);
      curPath = f.getAbsolutePath();
      curStamp = f.lastModified() ^ (f.length() << 20);
    }
    loading = false;
  }

  // count[0] = 頂点の数 / count[1] = 面の数
  void bounds(PShape s, float[] mm, int[] count) {
    if (s.getFamily() == GROUP) {
      for (int c = 0; c < s.getChildCount(); c++) bounds(s.getChild(c), mm, count);
      return;
    }
    int n = s.getVertexCount();
    if (n > 0) count[1]++;
    for (int i = 0; i < n; i++) {
      PVector v = s.getVertex(i);
      mm[0] = Math.min(mm[0], v.x); mm[1] = Math.min(mm[1], v.y); mm[2] = Math.min(mm[2], v.z);
      mm[3] = Math.max(mm[3], v.x); mm[4] = Math.max(mm[4], v.y); mm[5] = Math.max(mm[5], v.z);
      count[0]++;
    }
  }

  // ★ワイヤーフレームの辺を集める（同じ辺は1本だけ）。多すぎる時は null
  float[] buildEdges(PShape root, float big) {
    final float q = 1e5f / Math.max(1e-6f, big); // 位置を細かい整数にそろえて同じ点を見つける
    HashMap<String, Integer> ids = new HashMap<String, Integer>();
    java.util.HashSet<Long> seen = new java.util.HashSet<Long>();
    FloatList out = new FloatList();
    ArrayList<PShape> stack = new ArrayList<PShape>();
    stack.add(root);
    while (stack.size() > 0) {
      PShape s = stack.remove(stack.size() - 1);
      if (s.getFamily() == GROUP) {
        for (int c = 0; c < s.getChildCount(); c++) stack.add(s.getChild(c));
        continue;
      }
      int n = s.getVertexCount();
      if (n < 2) continue;
      int[] vid = new int[n];
      PVector[] vs = new PVector[n];
      for (int i = 0; i < n; i++) {
        PVector v = s.getVertex(i);
        vs[i] = v;
        String key = Math.round(v.x * q) + "," + Math.round(v.y * q) + "," + Math.round(v.z * q);
        Integer id = ids.get(key);
        if (id == null) { id = ids.size(); ids.put(key, id); }
        vid[i] = id;
      }
      for (int i = 0; i < n; i++) {
        int j = (i + 1) % n;
        if (vid[i] == vid[j]) continue;
        long a = Math.min(vid[i], vid[j]), b = Math.max(vid[i], vid[j]);
        if (!seen.add((a << 32) | b)) continue;
        if (seen.size() > BLENDER_WIRE_MAX_EDGES) return null;
        out.append(vs[i].x); out.append(vs[i].y); out.append(vs[i].z);
        out.append(vs[j].x); out.append(vs[j].y); out.append(vs[j].z);
      }
    }
    return out.array();
  }

  // ★環境の光で色が白っぽくならないよう、各面の環境色をその面の色にそろえる
  void matchAmbientToFill(PShape s) {
    if (s.getFamily() == GROUP) {
      for (int c = 0; c < s.getChildCount(); c++) matchAmbientToFill(s.getChild(c));
      return;
    }
    try {
      if (s.getVertexCount() > 0) {
        int c = s.getFill(0);
        // ★Blender の .mtl の色はリニアなので、Blender の画面と同じ色（sRGB）に直す（白＝テクスチャの時はそのまま）
        if ((c & 0x00FFFFFF) != 0x00FFFFFF) {
          c = srgbColor(((c >> 16) & 0xFF) / 255.0f, ((c >> 8) & 0xFF) / 255.0f, (c & 0xFF) / 255.0f, ((c >>> 24) & 0xFF) / 255.0f);
          s.setFill(c);
        }
        s.setAmbient(c | 0xFF000000);
      }
    } catch (Throwable e) { }
  }

  PShape makeWire(float[] e, int col) {
    PShape w = buf.createShape();
    w.beginShape(LINES);
    w.noFill();
    w.stroke(col);
    w.strokeWeight(BLENDER_WIRE_WEIGHT);
    for (int i = 0; i + 5 < e.length; i += 6) {
      w.vertex(e[i], e[i + 1], e[i + 2]);
      w.vertex(e[i + 3], e[i + 4], e[i + 5]);
    }
    w.endShape();
    return w;
  }

  float[] wireEdges = null;
  int wireColor = 0;

  // .obj の中のオブジェクトの数（o の行）
  int countObjects(File f) {
    int n = 0;
    try {
      java.io.BufferedReader r = new java.io.BufferedReader(new java.io.FileReader(f));
      String line;
      while ((line = r.readLine()) != null) if (line.startsWith("o ")) n++;
      r.close();
    } catch (Exception e) { }
    return n;
  }

  // 音・ビートでふくらませる
  void hit() { pulseEnv = 1; }

  void update() {
    if (!settingsLoaded) { settingsLoaded = true; plxBlenderLoad(); }
    if (!blendOn) return;
    checkFile();
    // TRIGGER の音が聞こえたか（PLX_SOUND が音ごとに聞こえた時刻を持っている）
    if (blendTrig >= 0 && blendTrig < 7) {
      long h = plxSound.hitWall[blendTrig];
      if (h != seenHit[blendTrig]) {
        if (seenHit[blendTrig] != 0 && sndOn) hit();
        seenHit[blendTrig] = h;
      }
    }
    int now = millis();
    int dt = (lastMs == 0) ? 0 : Math.min(200, now - lastMs);
    lastMs = now;
    pulseEnv *= (float)Math.exp(-BLENDER_PULSE_DECAY * dt);
    if (pulseEnv < 0.001) pulseEnv = 0;
    angX += BLENDER_SPIN_X * dt / 1000.0f;
    angY += BLENDER_SPIN_Y * dt / 1000.0f;
    angZ += BLENDER_SPIN_Z * dt / 1000.0f;
    orbitA += BLENDER_ORBIT_SPEED * dt / 1000.0f;
    topZ += BLENDER_TOP_SPIN_Z * dt / 1000.0f;
    floatT += BLENDER_FLOAT_SPEED * dt / 1000.0f;
  }

  void draw() {
    if (!blendOn) return;
    // ★データがまだない時は、大きな 3D 用バッファを作らない（軽量化）
    if (shape == null && loadedObj == null && loadedGlb == null) return;
    if (buf == null || buf.width != OUT_W || buf.height != OUT_H) {
      buf = createGraphics(OUT_W, OUT_H, P3D);
      buf.smooth(4);
    }
    // 裏で読み終わった形を、この P3D 用に変換して差し替える
    PShape obj = loadedObj;
    if (obj != null) {
      loadedObj = null;
      try {
        buf.beginDraw();
        shape = processing.opengl.PShapeOpenGL.createShape((processing.opengl.PGraphicsOpenGL) buf, obj);
        matchAmbientToFill(shape);
        wireEdges = loadedEdges;
        wire = null; // 次に使う時に作る
        buf.endDraw();
        center = loadedCenter;
        size = loadedSize;
      } catch (Throwable e) {
        status = "cannot show: " + e.getMessage();
        println("[BLENDER] " + status);
      }
    }
    GlbModel gm = loadedGlb;
    if (gm != null) {
      loadedGlb = null;
      try {
        buf.beginDraw();
        shape = glbShape(buf, gm);
        wireEdges = loadedEdges;
        wire = null;
        buf.endDraw();
        center = loadedCenter;
        size = loadedSize;
      } catch (Throwable e) {
        status = "cannot show: " + e.getMessage();
        println("[BLENDER] " + status);
      }
    }
    if (shape == null) return;
    PShape solid = shape;
    boolean drawSolid = blendMode3d != BL_WIRE;
    boolean drawWire = (blendMode3d == BL_WIRE || blendMode3d == BL_SOLID_WIRE) && wireEdges != null;
    int wc = (blendMode3d == BL_WIRE) ? BLENDER_WIRE_COLOR : BLENDER_WIRE_ON_SOLID;
    if (drawWire && (wire == null || wireColor != wc)) {
      buf.beginDraw();
      wire = makeWire(wireEdges, wc);
      wireColor = wc;
      buf.endDraw();
    }

    float big = Math.max(size.x, Math.max(size.y, size.z));
    float s = OUT_H * BLENDER_FIT / big * blendSize * (1 + blendPulse * pulseEnv);

    buf.beginDraw();
    buf.clear();
    buf.hint(ENABLE_DEPTH_TEST);
    float eyeZ = (OUT_H * 0.5f) / (float)Math.tan(PI / 6.0);
    buf.perspective(PI / 3.0f, OUT_W / (float)OUT_H, eyeZ / 20.0f, eyeZ * 20.0f);
    buf.camera(OUT_W * 0.5f, OUT_H * 0.5f, eyeZ, OUT_W * 0.5f, OUT_H * 0.5f, 0, 0, 1, 0);
    // ★Blender のマテリアルプレビューに近い照らし方
    buf.ambientLight(60, 62, 68);
    buf.lightSpecular(150, 150, 150);
    buf.directionalLight(210, 205, 195, -0.45f, 0.75f, -0.5f);  // 上・左前から（主な光）
    buf.directionalLight(70, 78, 95, 0.7f, 0.15f, -0.35f);      // 右から（影を明るく補う）
    buf.lightSpecular(60, 60, 60);
    buf.directionalLight(85, 85, 90, 0.1f, -0.4f, 0.9f);        // 後ろから（縁を光らせる）
    buf.pushMatrix();
    // ★浮遊：周期の違う波を重ねて、同じ動きを繰り返して見えないようにする
    float ft = floatT * TWO_PI / 6.0f;
    float fy = (float)(Math.sin(ft) * 0.7 + Math.sin(ft * 0.53 + 1.3) * 0.3) * BLENDER_FLOAT_UP * OUT_H;
    float fx = (float)(Math.sin(ft * 0.37 + 0.6) * 0.6 + Math.sin(ft * 0.71 + 2.1) * 0.4) * BLENDER_FLOAT_SIDE * OUT_H;
    float fz = (float)Math.sin(ft * 0.29 + 4.0) * BLENDER_FLOAT_SIDE * OUT_H * 2;
    float tx = (float)(Math.sin(ft * 0.61 + 0.9) * 0.6 + Math.sin(ft * 1.13) * 0.4) * BLENDER_FLOAT_TILT;
    float tz = (float)(Math.sin(ft * 0.47 + 2.4) * 0.6 + Math.sin(ft * 0.89 + 1.1) * 0.4) * BLENDER_FLOAT_TILT;
    // ★大きな丸（画面の真ん中を中心に、短い辺の BLENDER_ORBIT_R の半径）＋ 浮遊の小さな揺れ
    if (blendMotion == BM_TOP) {
      // ★TOP：画面全体を大きく回る（奥行きは固定）。真上から見た向き（Blender の上 = こちら向き）で
      //   Blender の Z 軸（.glb / .obj では上下の Y 軸）だけで回る
      float ox = (float)Math.cos(orbitA) * OUT_W * BLENDER_TOP_RX, oy = (float)Math.sin(orbitA) * OUT_H * BLENDER_TOP_RY;
      buf.translate(OUT_W * 0.5f + ox, OUT_H * 0.5f + oy, 0);
      buf.rotateX(-HALF_PI);
      buf.rotateY(topZ);
    } else {
      float orR = Math.min(OUT_W, OUT_H) * BLENDER_ORBIT_R;
      float ox = (float)Math.cos(orbitA) * orR, oy = (float)Math.sin(orbitA) * orR;
      buf.translate(OUT_W * 0.5f + ox + fx, OUT_H * 0.5f + oy + fy, fz);
      buf.rotateX(tx + angX);
      buf.rotateZ(tz + angZ);
      buf.rotateY(angY);
    }
    buf.scale(s, -s, s); // Blender の .obj は上が +Y（Processing は下が +Y）なので上下を返す
    buf.translate(-center.x, -center.y, -center.z);
    if (drawSolid && drawWire) {
      // 線が面に埋もれないよう、面を少し奥へずらして描く
      processing.opengl.PGL pgl = buf.beginPGL();
      pgl.enable(processing.opengl.PGL.POLYGON_OFFSET_FILL);
      pgl.polygonOffset(1.0f, 2.0f);
      buf.endPGL();
      buf.shape(solid);
      pgl = buf.beginPGL();
      pgl.disable(processing.opengl.PGL.POLYGON_OFFSET_FILL);
      buf.endPGL();
    } else if (drawSolid) {
      buf.shape(solid);
    }
    if (drawWire) buf.shape(wire);
    buf.popMatrix();
    buf.endDraw();

    pushStyle();
    imageMode(CORNER);
    noTint();
    blendMode(BLEND);
    image(buf, 0, 0, width, height);
    popStyle();
  }
}

// =====================================================
// ほかのタブから呼ぶ
// =====================================================
// draw() の最初（plxSoundUpdate の中）
void plxBlenderUpdate() {
  plxBlender.update();
}

// draw() の中、タイルのフィルターの後・オーブの前（本体の draw() から）
void plxBlenderDraw() {
  plxBlender.draw();
}

// PLX のビートごと（plxGridBeat から）
void plxBlenderBeat() {
  if (blendOn && blendTrig == BLENDER_TRIG_BEAT) plxBlender.hit();
}

void plxBlenderSave() {
  JSONObject j = new JSONObject();
  j.setBoolean("on", blendOn);
  j.setString("trigger", BLENDER_TRIG_NAMES[blendTrig]);
  j.setFloat("pulse", blendPulse);
  j.setFloat("size", blendSize);
  j.setString("mode", BLENDER_MODE_NAMES[blendMode3d]);
  j.setString("motion", BLENDER_MOTION_NAMES[blendMotion]);
  try {
    saveJSONObject(j, dataPath(BLENDER_FILE));
  } catch (Exception e) {
    println("[BLENDER] Cannot save data/" + BLENDER_FILE + ": " + e.getMessage());
  }
}

void plxBlenderLoad() {
  File f = new File(dataPath(BLENDER_FILE));
  if (!f.exists()) return;
  try {
    JSONObject j = loadJSONObject(f.getAbsolutePath());
    blendOn = j.getBoolean("on", blendOn);
    String tn = j.getString("trigger", BLENDER_TRIG_NAMES[blendTrig]);
    for (int i = 0; i < BLENDER_TRIG_NAMES.length; i++) if (BLENDER_TRIG_NAMES[i].equals(tn)) blendTrig = i;
    blendPulse = constrain(j.getFloat("pulse", blendPulse), 0, 1);
    blendSize = constrain(j.getFloat("size", blendSize), 0.1, 3);
    String mn = j.getString("mode", BLENDER_MODE_NAMES[blendMode3d]);
    for (int i = 0; i < BLENDER_MODE_NAMES.length; i++) if (BLENDER_MODE_NAMES[i].equals(mn)) blendMode3d = i;
    String mo = j.getString("motion", BLENDER_MOTION_NAMES[blendMotion]);
    for (int i = 0; i < BLENDER_MOTION_NAMES.length; i++) if (BLENDER_MOTION_NAMES[i].equals(mo)) blendMotion = i;
  } catch (Exception e) {
    println("[BLENDER] Cannot read data/" + BLENDER_FILE + ": " + e.getMessage());
  }
}
