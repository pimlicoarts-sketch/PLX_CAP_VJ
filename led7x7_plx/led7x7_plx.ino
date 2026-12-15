// 7x7 LED マトリクス × PLX VJ（Wi-Fi）  基板 v2 用・基板の変更なし
// ボード: ESP32 Dev Module（ESP32-DevKitC V4）  追加ライブラリ: なし（WiFi / SPI は ESP32 に入っている）
//
// Mac の PLX（PLX_WIFI タブ）から Wi-Fi(UDP) で届いた 7×7 の点灯パターンを表示します。
// 音の分析は PLX 側でやるので、基板にマイクも Mac とのケーブルもいりません（電源は USB 充電器やモバイルバッテリー）。
//
// Wi-Fi のつなぎ方（どちらか）
//  A) 下の WIFI_SSID / WIFI_PASS に、Mac がつないでいる Wi-Fi を書く → 同じ Wi-Fi に入る
//  B) A がつながらない（会場に Wi-Fi が無い等）→ 15 秒後に基板が自分で Wi-Fi「LED-7x7」を出す
//     Mac の Wi-Fi で「LED-7x7」（パスワード AP_PASS）を選ぶ
//  どちらも PLX は自動で基板を見つけます（IP の設定は不要）
//
// 表示: 起動時に左から右へ列を順に点灯 → Wi-Fi 待ちの間は真ん中 1 個が点滅
//       PLX から 2 秒何も届かなければ全部消える

#include <WiFi.h>
#include <WiFiUdp.h>
#include <SPI.h>

// ---- ★ここを書き換える
const char *WIFI_SSID = "your-wifi";       // Mac と同じ Wi-Fi の名前（2.4GHz のもの。ESP32 は 5GHz 不可）
const char *WIFI_PASS = "your-password";
const char *AP_SSID   = "LED-7x7";         // B) の時に基板が出す Wi-Fi
const char *AP_PASS   = "plx77777";        // 8 文字以上
const uint16_t PORT   = 7749;              // PLX_WIFI.pde の WIFI_PORT と同じ

// ---- 基板 v2 のピン
const int PIN_DIN = 23, PIN_CLK = 18, PIN_LOAD = 21;          // → 74AHCT125 → MAX7219

// ---- 基板の配線に合わせた対応表（変更しないでください）
const uint8_t ROW_REG[7] = {1, 5, 7, 3, 4, 6, 2};                        // 行 R0〜R6 → MAX7219 桁レジスタ
const uint8_t COL_BIT[7] = {0x08, 0x04, 0x10, 0x01, 0x20, 0x02, 0x40};  // 列 C0〜C6 → セグメントビット

WiFiUDP udp;
uint8_t frame[7];   // frame[行] の bit c = 列 c が点灯

// ---------------- MAX7219
void maxWrite(uint8_t reg, uint8_t val) {
  digitalWrite(PIN_LOAD, LOW);
  SPI.transfer(reg);
  SPI.transfer(val);
  digitalWrite(PIN_LOAD, HIGH);
}

void show() {
  for (int r = 0; r < 7; r++) {
    uint8_t seg = 0;
    for (int c = 0; c < 7; c++) if (frame[r] & (1 << c)) seg |= COL_BIT[c];
    maxWrite(ROW_REG[r], seg);
  }
}

void maxInit() {
  pinMode(PIN_LOAD, OUTPUT);
  digitalWrite(PIN_LOAD, HIGH);
  SPI.begin(PIN_CLK, -1, PIN_DIN, -1);
  SPI.beginTransaction(SPISettings(1000000, MSBFIRST, SPI_MODE0));
  maxWrite(0x0F, 0);  // テスト表示 OFF
  maxWrite(0x09, 0);  // デコードなし
  maxWrite(0x0B, 6);  // DIG0〜DIG6 をスキャン
  maxWrite(0x0A, 8);  // 明るさ 0〜15
  maxWrite(0x0C, 1);  // 動作開始
  memset(frame, 0, sizeof(frame));
  show();
}

void allOff() { memset(frame, 0, sizeof(frame)); show(); }

void bootSweep() {   // 配線の確認：列を左から順に
  for (int c = 0; c < 7; c++) {
    for (int r = 0; r < 7; r++) frame[r] = 1 << c;
    show();
    delay(70);
  }
  allOff();
}

void blinkCenter(unsigned long ms) {
  memset(frame, 0, sizeof(frame));
  if ((ms / 300) % 2) frame[3] = 1 << 3;
  show();
}

// ---------------- Wi-Fi
void startWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);              // ★省電力を切る（切らないと光るのが最大 0.1 秒ほど遅れる）
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  unsigned long t0 = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < 15000) { blinkCenter(millis()); delay(20); }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("Wi-Fi OK: %s  IP %s\n", WIFI_SSID, WiFi.localIP().toString().c_str());
  } else {
    WiFi.disconnect(true);
    WiFi.mode(WIFI_AP);
    WiFi.softAP(AP_SSID, AP_PASS);
    WiFi.setSleep(false);
    Serial.printf("Wi-Fi AP: %s  IP %s\n", AP_SSID, WiFi.softAPIP().toString().c_str());
  }
  udp.begin(PORT);
}

void setup() {
  Serial.begin(115200);
  maxInit();
  bootSweep();
  startWifi();
}

unsigned long lastRx = 0, lastReply = 0;
bool gotAny = false;

void loop() {
  int n;
  while ((n = udp.parsePacket()) > 0) {
    uint8_t p[16];
    int len = udp.read(p, sizeof(p));
    // 形式: 'P' 'L' '7' 連番 行0〜行6（各 bit c = 列 c）
    if (len >= 11 && p[0] == 'P' && p[1] == 'L' && p[2] == '7') {
      for (int r = 0; r < 7; r++) frame[r] = p[4 + r] & 0x7F;
      show();
      lastRx = millis();
      gotAny = true;
      if (millis() - lastReply > 1000) {   // 「ここにいるよ」を PLX に返す（PLX はそれから基板だけに送る）
        udp.beginPacket(udp.remoteIP(), udp.remotePort());
        udp.print("PLX_LED7");
        udp.endPacket();
        lastReply = millis();
      }
    }
  }
  if (gotAny && millis() - lastRx > 2000) { allOff(); gotAny = false; }  // PLX が止まった
  if (!gotAny) blinkCenter(millis());                                    // PLX 待ち
  // STA で切れたら自動でつなぎ直す（ESP32 の標準動作）
  delay(1);
}
