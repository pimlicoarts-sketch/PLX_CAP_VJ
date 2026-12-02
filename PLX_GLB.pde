// =====================================================
// ★PLX_GLB（2026-11-27）Blender の glTF バイナリ（.glb）を読む（PLX_BLENDER から使う）
// =====================================================
// ・Blender：ファイル → エクスポート → glTF 2.0 → 形式「glTF バイナリ (.glb)」
// ・読むもの：オブジェクトの位置・回転・大きさ（親子も）/ 形（三角形）/ 法線 / UV
//            マテリアル：ベースカラー（色・画像）/ メタリック / 粗さ / 放射 / 透明度
// ・色は Blender と同じに見えるよう、glTF の色（リニア）を画面の色（sRGB）に直す
// ・ワイヤーフレーム：glTF は面が三角形になっているので、Blender の四角い面の対角線を消して
//   Blender のワイヤーフレームに近づける（平らな四角の対角線＝2つの三角形が同じ向きで、その辺が両方の一番長い辺）
// =====================================================

class GlbPrim {
  float[] pos, nrm, uv;   // ワールド座標（ノードの位置・回転・大きさをかけた後）
  int[] idx;              // 三角形
  int col;                // sRGB の色（透明度込み）
  int specular;
  float shininess;
  int emissive;
  PImage tex;             // ベースカラーの画像（なければ null）
}

class GlbModel {
  ArrayList<GlbPrim> prims = new ArrayList<GlbPrim>();
  int objects = 0;
  int triangles = 0;
}

// リニア → sRGB（0〜1）
float linToSrgb(float c) {
  c = Math.max(0, Math.min(1, c));
  return c <= 0.0031308f ? c * 12.92f : (float)(1.055 * Math.pow(c, 1 / 2.4) - 0.055);
}

int srgbColor(float r, float g, float b, float a) {
  return ((int)(Math.max(0, Math.min(1, a)) * 255 + 0.5f) << 24)
    | ((int)(linToSrgb(r) * 255 + 0.5f) << 16)
    | ((int)(linToSrgb(g) * 255 + 0.5f) << 8)
    | (int)(linToSrgb(b) * 255 + 0.5f);
}

GlbModel loadGlb(File f) throws Exception {
  byte[] all = loadBytes(f.getAbsolutePath());
  java.nio.ByteBuffer bb = java.nio.ByteBuffer.wrap(all).order(java.nio.ByteOrder.LITTLE_ENDIAN);
  if (bb.getInt(0) != 0x46546C67) throw new Exception("not a .glb file");
  int off = 12;
  JSONObject js = null;
  int binOff = -1, binLen = 0;
  while (off + 8 <= all.length) {
    int len = bb.getInt(off), type = bb.getInt(off + 4);
    if (type == 0x4E4F534A) js = parseJSONObject(new String(all, off + 8, len, "UTF-8"));
    else if (type == 0x004E4942) { binOff = off + 8; binLen = len; }
    off += 8 + len;
  }
  if (js == null) throw new Exception("no JSON in .glb");

  JSONArray accessors = js.getJSONArray("accessors");
  JSONArray views = js.getJSONArray("bufferViews");
  JSONArray meshes = js.getJSONArray("meshes");
  JSONArray nodes = js.getJSONArray("nodes");
  JSONArray mats = js.hasKey("materials") ? js.getJSONArray("materials") : new JSONArray();
  JSONArray texs = js.hasKey("textures") ? js.getJSONArray("textures") : new JSONArray();
  JSONArray imgs = js.hasKey("images") ? js.getJSONArray("images") : new JSONArray();

  // 画像（ベースカラー）
  PImage[] images = new PImage[imgs.size()];
  for (int i = 0; i < imgs.size(); i++) {
    JSONObject im = imgs.getJSONObject(i);
    if (!im.hasKey("bufferView")) continue;
    JSONObject v = views.getJSONObject(im.getInt("bufferView"));
    int vo = binOff + v.getInt("byteOffset", 0);
    try {
      java.awt.image.BufferedImage bi = javax.imageio.ImageIO.read(new java.io.ByteArrayInputStream(all, vo, v.getInt("byteLength")));
      if (bi != null) {
        PImage p = createImage(bi.getWidth(), bi.getHeight(), ARGB);
        bi.getRGB(0, 0, bi.getWidth(), bi.getHeight(), p.pixels, 0, bi.getWidth());
        p.updatePixels();
        images[i] = p;
      }
    } catch (Exception e) {
      println("[BLENDER] cannot read image " + i + ": " + e.getMessage());
    }
  }

  GlbModel model = new GlbModel();
  // シーンの一番上のノードから、親子をたどる
  int sceneIdx = js.getInt("scene", 0);
  JSONArray roots;
  if (js.hasKey("scenes")) roots = js.getJSONArray("scenes").getJSONObject(sceneIdx).getJSONArray("nodes");
  else { roots = new JSONArray(); for (int i = 0; i < nodes.size(); i++) roots.append(i); }

  ArrayList<Object[]> stack = new ArrayList<Object[]>();
  for (int i = 0; i < roots.size(); i++) stack.add(new Object[] { roots.getInt(i), new PMatrix3D() });
  while (stack.size() > 0) {
    Object[] it = stack.remove(stack.size() - 1);
    int ni = (Integer) it[0];
    PMatrix3D parent = (PMatrix3D) it[1];
    JSONObject nd = nodes.getJSONObject(ni);
    PMatrix3D m = parent.get();
    m.apply(glbNodeMatrix(nd));
    if (nd.hasKey("mesh")) {
      model.objects++;
      JSONObject mesh = meshes.getJSONObject(nd.getInt("mesh"));
      JSONArray prims = mesh.getJSONArray("primitives");
      // 法線用の行列（逆行列の転置）
      PMatrix3D nm = m.get();
      nm.invert();
      nm.transpose();
      for (int p = 0; p < prims.size(); p++) {
        JSONObject pr = prims.getJSONObject(p);
        if (pr.getInt("mode", 4) != 4) continue; // 三角形だけ
        JSONObject at = pr.getJSONObject("attributes");
        if (!at.hasKey("POSITION")) continue;
        GlbPrim g = new GlbPrim();
        float[] lp = glbFloats(bb, binOff, accessors, views, at.getInt("POSITION"));
        g.pos = new float[lp.length];
        float[] o = new float[3];
        for (int k = 0; k + 2 < lp.length; k += 3) {
          m.mult(new float[] { lp[k], lp[k + 1], lp[k + 2] }, o);
          g.pos[k] = o[0]; g.pos[k + 1] = o[1]; g.pos[k + 2] = o[2];
        }
        if (at.hasKey("NORMAL")) {
          float[] ln = glbFloats(bb, binOff, accessors, views, at.getInt("NORMAL"));
          g.nrm = new float[ln.length];
          for (int k = 0; k + 2 < ln.length; k += 3) {
            float x = nm.m00 * ln[k] + nm.m01 * ln[k + 1] + nm.m02 * ln[k + 2];
            float y = nm.m10 * ln[k] + nm.m11 * ln[k + 1] + nm.m12 * ln[k + 2];
            float z = nm.m20 * ln[k] + nm.m21 * ln[k + 1] + nm.m22 * ln[k + 2];
            float l = (float)Math.sqrt(x * x + y * y + z * z);
            if (l > 1e-9) { x /= l; y /= l; z /= l; }
            g.nrm[k] = x; g.nrm[k + 1] = y; g.nrm[k + 2] = z;
          }
        }
        if (at.hasKey("TEXCOORD_0")) g.uv = glbFloats(bb, binOff, accessors, views, at.getInt("TEXCOORD_0"));
        int nv = g.pos.length / 3;
        if (pr.hasKey("indices")) {
          float[] fi = glbFloats(bb, binOff, accessors, views, pr.getInt("indices"));
          g.idx = new int[fi.length];
          for (int k = 0; k < fi.length; k++) g.idx[k] = (int) fi[k];
        } else {
          g.idx = new int[nv];
          for (int k = 0; k < nv; k++) g.idx[k] = k;
        }
        // マテリアル
        float[] base = { 0.8f, 0.8f, 0.8f, 1 };
        float metal = 0, rough = 0.5f;
        float[] emi = { 0, 0, 0 };
        if (pr.hasKey("material") && pr.getInt("material") < mats.size()) {
          JSONObject mt = mats.getJSONObject(pr.getInt("material"));
          JSONObject pbr = mt.hasKey("pbrMetallicRoughness") ? mt.getJSONObject("pbrMetallicRoughness") : new JSONObject();
          if (pbr.hasKey("baseColorFactor")) {
            JSONArray bc = pbr.getJSONArray("baseColorFactor");
            for (int c = 0; c < 4 && c < bc.size(); c++) base[c] = bc.getFloat(c);
          }
          metal = pbr.getFloat("metallicFactor", 1.0f);
          rough = pbr.getFloat("roughnessFactor", 1.0f);
          if (pbr.hasKey("baseColorTexture")) {
            int ti = pbr.getJSONObject("baseColorTexture").getInt("index");
            if (ti < texs.size() && texs.getJSONObject(ti).hasKey("source")) {
              int si = texs.getJSONObject(ti).getInt("source");
              if (si < images.length) g.tex = images[si];
            }
          }
          if (mt.hasKey("emissiveFactor")) {
            JSONArray ef = mt.getJSONArray("emissiveFactor");
            for (int c = 0; c < 3 && c < ef.size(); c++) emi[c] = ef.getFloat(c);
            if (mt.hasKey("extensions") && mt.getJSONObject("extensions").hasKey("KHR_materials_emissive_strength")) {
              float st = mt.getJSONObject("extensions").getJSONObject("KHR_materials_emissive_strength").getFloat("emissiveStrength", 1);
              for (int c = 0; c < 3; c++) emi[c] *= st;
            }
          }
        }
        // 金属は色を暗く・反射を色つきに / 金属でないものは反射は白く弱く。粗いほど反射がぼやけて弱い
        float spec = (0.04f + 0.5f * (1 - rough) * (1 - rough)) * (1 - metal);
        float dimD = 1 - metal * 0.75f;
        g.col = srgbColor(base[0] * dimD, base[1] * dimD, base[2] * dimD, base[3]);
        g.specular = srgbColor(spec + metal * base[0] * 0.8f, spec + metal * base[1] * 0.8f, spec + metal * base[2] * 0.8f, 1);
        float r4 = Math.max(0.02f, rough * rough);
        g.shininess = Math.max(1, Math.min(200, 2 / (r4 * r4) - 2));
        g.emissive = srgbColor(emi[0], emi[1], emi[2], 1) & 0x00FFFFFF;
        model.triangles += g.idx.length / 3;
        model.prims.add(g);
      }
    }
    if (nd.hasKey("children")) {
      JSONArray ch = nd.getJSONArray("children");
      for (int i = 0; i < ch.size(); i++) stack.add(new Object[] { ch.getInt(i), m });
    }
  }
  return model;
}

// ノードの行列（matrix か、translation・rotation・scale）
PMatrix3D glbNodeMatrix(JSONObject nd) {
  PMatrix3D m = new PMatrix3D();
  if (nd.hasKey("matrix")) {
    JSONArray a = nd.getJSONArray("matrix"); // 列ごとに並んでいる
    m.set(a.getFloat(0), a.getFloat(4), a.getFloat(8), a.getFloat(12),
          a.getFloat(1), a.getFloat(5), a.getFloat(9), a.getFloat(13),
          a.getFloat(2), a.getFloat(6), a.getFloat(10), a.getFloat(14),
          a.getFloat(3), a.getFloat(7), a.getFloat(11), a.getFloat(15));
    return m;
  }
  if (nd.hasKey("translation")) {
    JSONArray t = nd.getJSONArray("translation");
    m.translate(t.getFloat(0), t.getFloat(1), t.getFloat(2));
  }
  if (nd.hasKey("rotation")) {
    JSONArray q = nd.getJSONArray("rotation"); // x, y, z, w
    float x = q.getFloat(0), y = q.getFloat(1), z = q.getFloat(2), w = q.getFloat(3);
    PMatrix3D r = new PMatrix3D(
      1 - 2 * (y * y + z * z), 2 * (x * y - z * w),     2 * (x * z + y * w),     0,
      2 * (x * y + z * w),     1 - 2 * (x * x + z * z), 2 * (y * z - x * w),     0,
      2 * (x * z - y * w),     2 * (y * z + x * w),     1 - 2 * (x * x + y * y), 0,
      0, 0, 0, 1);
    m.apply(r);
  }
  if (nd.hasKey("scale")) {
    JSONArray s = nd.getJSONArray("scale");
    m.scale(s.getFloat(0), s.getFloat(1), s.getFloat(2));
  }
  return m;
}

// アクセサーの中身を float の並びで（座標・法線・UV・番号のどれでも）
float[] glbFloats(java.nio.ByteBuffer bb, int binOff, JSONArray accessors, JSONArray views, int ai) {
  JSONObject a = accessors.getJSONObject(ai);
  int count = a.getInt("count");
  String type = a.getString("type");
  int comps = type.equals("SCALAR") ? 1 : type.equals("VEC2") ? 2 : type.equals("VEC3") ? 3 : type.equals("VEC4") ? 4 : 16;
  int ct = a.getInt("componentType");
  int csize = (ct == 5126 || ct == 5125) ? 4 : (ct == 5123 || ct == 5122) ? 2 : 1;
  boolean norm = a.getBoolean("normalized", false);
  float[] out = new float[count * comps];
  if (!a.hasKey("bufferView")) return out; // 全部 0
  JSONObject v = views.getJSONObject(a.getInt("bufferView"));
  int base = binOff + v.getInt("byteOffset", 0) + a.getInt("byteOffset", 0);
  int stride = v.getInt("byteStride", comps * csize);
  for (int i = 0; i < count; i++) {
    int p = base + i * stride;
    for (int c = 0; c < comps; c++) {
      int q = p + c * csize;
      float val;
      if (ct == 5126) val = bb.getFloat(q);
      else if (ct == 5125) val = (float)(bb.getInt(q) & 0xFFFFFFFFL);
      else if (ct == 5123) val = bb.getShort(q) & 0xFFFF;
      else if (ct == 5122) val = bb.getShort(q);
      else if (ct == 5121) val = bb.get(q) & 0xFF;
      else val = bb.get(q);
      if (norm) {
        if (ct == 5123) val /= 65535f; else if (ct == 5121) val /= 255f;
        else if (ct == 5122) val = Math.max(val / 32767f, -1); else if (ct == 5120) val = Math.max(val / 127f, -1);
      }
      out[i * comps + c] = val;
    }
  }
  return out;
}

// glb の大きさ（min x,y,z, max x,y,z）
float[] glbBounds(GlbModel m) {
  float[] mm = { Float.MAX_VALUE, Float.MAX_VALUE, Float.MAX_VALUE, -Float.MAX_VALUE, -Float.MAX_VALUE, -Float.MAX_VALUE };
  for (GlbPrim g : m.prims) {
    for (int k = 0; k + 2 < g.pos.length; k += 3) {
      for (int c = 0; c < 3; c++) {
        mm[c] = Math.min(mm[c], g.pos[k + c]);
        mm[3 + c] = Math.max(mm[3 + c], g.pos[k + c]);
      }
    }
  }
  return mm;
}

// ★ワイヤーフレームの辺（同じ辺は1本。四角い面の対角線は消す）。多すぎる時は null
float[] glbEdges(GlbModel m, float big, int maxEdges) {
  final float q = 1e5f / Math.max(1e-6f, big);
  FloatList out = new FloatList();
  int total = 0;
  for (GlbPrim g : m.prims) {
    // 同じ位置の頂点を1つにまとめる（UV の継ぎ目で分かれている頂点も）
    HashMap<String, Integer> ids = new HashMap<String, Integer>();
    int nv = g.pos.length / 3;
    int[] vid = new int[nv];
    for (int i = 0; i < nv; i++) {
      String key = Math.round(g.pos[i * 3] * q) + "," + Math.round(g.pos[i * 3 + 1] * q) + "," + Math.round(g.pos[i * 3 + 2] * q);
      Integer id = ids.get(key);
      if (id == null) { id = ids.size(); ids.put(key, id); }
      vid[i] = id;
    }
    int nt = g.idx.length / 3;
    float[] tn = new float[nt * 3];      // 三角形の向き
    HashMap<Long, int[]> edges = new HashMap<Long, int[]>(); // 辺 → {三角形1, 三角形2, 一番長い辺だった数, 頂点a, 頂点b}
    for (int t = 0; t < nt; t++) {
      int[] v = { g.idx[t * 3], g.idx[t * 3 + 1], g.idx[t * 3 + 2] };
      float ax = g.pos[v[1] * 3] - g.pos[v[0] * 3], ay = g.pos[v[1] * 3 + 1] - g.pos[v[0] * 3 + 1], az = g.pos[v[1] * 3 + 2] - g.pos[v[0] * 3 + 2];
      float bx = g.pos[v[2] * 3] - g.pos[v[0] * 3], by = g.pos[v[2] * 3 + 1] - g.pos[v[0] * 3 + 1], bz = g.pos[v[2] * 3 + 2] - g.pos[v[0] * 3 + 2];
      float nx = ay * bz - az * by, ny = az * bx - ax * bz, nz = ax * by - ay * bx;
      float nl = (float)Math.sqrt(nx * nx + ny * ny + nz * nz);
      if (nl > 1e-12) { nx /= nl; ny /= nl; nz /= nl; }
      tn[t * 3] = nx; tn[t * 3 + 1] = ny; tn[t * 3 + 2] = nz;
      float[] len = new float[3];
      for (int e = 0; e < 3; e++) {
        int a = v[e], b = v[(e + 1) % 3];
        float dx = g.pos[a * 3] - g.pos[b * 3], dy = g.pos[a * 3 + 1] - g.pos[b * 3 + 1], dz = g.pos[a * 3 + 2] - g.pos[b * 3 + 2];
        len[e] = dx * dx + dy * dy + dz * dz;
      }
      int longest = (len[0] >= len[1] && len[0] >= len[2]) ? 0 : (len[1] >= len[2] ? 1 : 2);
      for (int e = 0; e < 3; e++) {
        int a = v[e], b = v[(e + 1) % 3];
        if (vid[a] == vid[b]) continue;
        long ka = Math.min(vid[a], vid[b]), kb = Math.max(vid[a], vid[b]);
        long key = (ka << 32) | kb;
        int[] rec = edges.get(key);
        if (rec == null) { rec = new int[] { t, -1, 0, a, b, 1 }; edges.put(key, rec); }
        else { if (rec[1] < 0) rec[1] = t; rec[5]++; }
        if (e == longest) rec[2]++;
      }
    }
    for (int[] rec : edges.values()) {
      // 四角い面の対角線：ちょうど2つの三角形が同じ向きで、どちらでも一番長い辺
      if (rec[5] == 2 && rec[2] == 2 && rec[1] >= 0) {
        int t1 = rec[0], t2 = rec[1];
        float d = tn[t1 * 3] * tn[t2 * 3] + tn[t1 * 3 + 1] * tn[t2 * 3 + 1] + tn[t1 * 3 + 2] * tn[t2 * 3 + 2];
        if (d > 0.9995f) continue;
      }
      if (++total > maxEdges) return null;
      int a = rec[3], b = rec[4];
      out.append(g.pos[a * 3]); out.append(g.pos[a * 3 + 1]); out.append(g.pos[a * 3 + 2]);
      out.append(g.pos[b * 3]); out.append(g.pos[b * 3 + 1]); out.append(g.pos[b * 3 + 2]);
    }
  }
  return out.array();
}

// glb を P3D 用の形にする（描くバッファの中で呼ぶ）
PShape glbShape(PGraphics pg, GlbModel m) {
  PShape root = pg.createShape(GROUP);
  for (GlbPrim g : m.prims) {
    PShape s = pg.createShape();
    s.beginShape(TRIANGLES);
    s.noStroke();
    s.textureMode(NORMAL);
    if (g.tex != null && g.uv != null) s.texture(g.tex);
    s.fill(g.col);
    s.ambient(g.col | 0xFF000000);
    s.specular(g.specular | 0xFF000000);
    s.shininess(g.shininess);
    s.emissive(g.emissive | 0xFF000000);
    for (int k = 0; k < g.idx.length; k++) {
      int i = g.idx[k];
      if (g.nrm != null) s.normal(g.nrm[i * 3], g.nrm[i * 3 + 1], g.nrm[i * 3 + 2]);
      if (g.tex != null && g.uv != null) s.vertex(g.pos[i * 3], g.pos[i * 3 + 1], g.pos[i * 3 + 2], g.uv[i * 2], g.uv[i * 2 + 1]);
      else s.vertex(g.pos[i * 3], g.pos[i * 3 + 1], g.pos[i * 3 + 2]);
    }
    s.endShape();
    root.addChild(s);
  }
  return root;
}
