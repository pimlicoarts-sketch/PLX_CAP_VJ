// =====================================================================
//  CapAtlas.pde（PLX_CAP_VJ と同じフォルダに置く）
//  CAP_120 / CAP_60 の全 jpg を1枚にまとめたアトラスから描く
//
//  data/ に置くもの:
//    mosaic_atlas.png   4088x4088（73x73マス、1マス56px）
//    mosaic_colors.png  73x73（マス数と空きマスの判定に使う）
//
//  アトラスの並び（左上から右へ、行ごと）:
//    CAP_120  BLUE → GRAY → GREEN → OR → PINK → RED（各 0001 から順）
//    CAP_60   BLUE → GRAY → GREEN → OR → PINK → RED
//    Dot      最後に54枚（このスケッチでは使わない）
//  枚数は getMaxCount() の値をそのまま使う
// =====================================================================

class CapAtlas {
  PImage atlas, atlasInv;
  int grid, tileSrc, total;
  float du, dv, insetU, insetV;
  HashMap<String, Integer> off120 = new HashMap<String, Integer>();
  HashMap<String, Integer> off60  = new HashMap<String, Integer>();

  // 読み込み済みの画像を受け取る（読み込みは requestImage で裏で行う）
  CapAtlas(PImage atlasImg, PImage col) {
    int ms = millis();
    atlas = atlasImg;

    grid = col.width;
    tileSrc = atlas.width / grid;

    // 空きマス（平均色が真っ黒）を除いた有効なマス数
    col.loadPixels();
    total = grid * grid;
    while (total > 0 && (col.pixels[total - 1] & 0xFFFFFF) == 0) total--;

    // 隣のマスがにじまないよう、1px 内側を使う
    float inset = 1.0;
    insetU = inset / atlas.width;
    insetV = inset / atlas.height;
    du = (tileSrc - 2 * inset) / (float) atlas.width;
    dv = (tileSrc - 2 * inset) / (float) atlas.height;

    // 色ごとの開始位置
    int acc = 0;
    for (int i = 0; i < colorGroups.length; i++) {
      off120.put(colorGroups[i], acc);
      acc += getMaxCount(colorGroups[i], 120);
    }
    for (int i = 0; i < colorGroups.length; i++) {
      off60.put(colorGroups[i], acc);
      acc += getMaxCount(colorGroups[i], 60);
    }
    if (acc > total) {
      println("★アトラスのマス数(" + total + ")が CAP の枚数(" + acc + ")より少ないです。getMaxCount() を確認してください");
    }

    println("🧩 CAP アトラス: " + total + "マス（CAP " + acc + "枚）/ " + tileSrc + "px / 読み込み " + (millis() - ms) + "ms");
  }

  // CAP_60 / CAP_120 の group の n 番目（0 から）→ アトラスの番号
  int index(int sizeType, String group, int n) {
    Integer o = (sizeType == 60) ? off60.get(group) : off120.get(group);
    if (o == null) return -1;
    int a = o + n;
    return (a >= 0 && a < total) ? a : -1;
  }

  // ---- まとめて描く ----
  // tint() は begin の前に設定する
  void begin(PGraphics pg, boolean inverted) {
    pg.noStroke();
    pg.textureMode(NORMAL);
    pg.beginShape(QUADS);
    pg.texture((inverted && atlasInv != null) ? atlasInv : atlas); // ★反転アトラスは今は作らない
  }

  void quad(PGraphics pg, int idx, float x, float y, float w, float h, boolean flipX, boolean flipY) {
    int cx = idx % grid, cy = idx / grid;
    float u0 = cx * tileSrc / (float) atlas.width + insetU;
    float v0 = cy * tileSrc / (float) atlas.height + insetV;
    float u1 = u0 + du, v1 = v0 + dv;
    if (flipX) { float t = u0; u0 = u1; u1 = t; }
    if (flipY) { float t = v0; v0 = v1; v1 = t; }
    pg.vertex(x,     y,     u0, v0);
    pg.vertex(x + w, y,     u1, v0);
    pg.vertex(x + w, y + h, u1, v1);
    pg.vertex(x,     y + h, u0, v1);
  }

  void end(PGraphics pg) {
    pg.endShape();
    pg.textureMode(IMAGE);
  }
}
