// =====================================================
// PLX_LED — PLX から LED 7個を光らせる（Arduino Nano 用）
// 2026-11-27
// =====================================================
//  ・LED 1〜7 は D2〜D8 につなぐ（LED_PINS で変えられる）
//  ・PLX（Processing）から USB シリアルで1文字ずつ届く
//      '1'〜'7' … その LED を ON
//      'a'〜'g' … その LED を OFF（a = 1 番 … g = 7 番）
//      '0'      … 全部 OFF
//      'h'      … 生きてるよの合図（PLX が 0.5 秒ごとに送る）
//      '?'      … 「PLX_LED」と返す（PLX がこの Arduino を見つけるため）
//  ・PLX から 2 秒何も届かなかったら全部 OFF（ソフトが止まっても光りっぱなしにならない）
//  ・光る長さ（パッと光って消える等）は PLX 側で決める
// =====================================================

const int LED_COUNT = 7;
const int LED_PINS[LED_COUNT] = { 2, 3, 4, 5, 6, 7, 8 };  // ★LED 1〜7 のピン
const unsigned long TIMEOUT_MS = 2000;                    // ★これだけ何も届かなければ全部 OFF

unsigned long lastRx = 0;
bool anyOn = false;

void allOff() {
  for (int i = 0; i < LED_COUNT; i++) digitalWrite(LED_PINS[i], LOW);
  anyOn = false;
}

void setup() {
  for (int i = 0; i < LED_COUNT; i++) pinMode(LED_PINS[i], OUTPUT);
  allOff();
  Serial.begin(115200);
  // 起動したら 1〜7 を順番に一瞬光らせる（配線の確認）
  for (int i = 0; i < LED_COUNT; i++) {
    digitalWrite(LED_PINS[i], HIGH);
    delay(60);
    digitalWrite(LED_PINS[i], LOW);
  }
  Serial.println("PLX_LED");
  lastRx = millis();
}

void loop() {
  while (Serial.available() > 0) {
    char c = Serial.read();
    lastRx = millis();
    if (c >= '1' && c <= '7') {
      digitalWrite(LED_PINS[c - '1'], HIGH);
      anyOn = true;
    } else if (c >= 'a' && c <= 'g') {
      digitalWrite(LED_PINS[c - 'a'], LOW);
    } else if (c == '0') {
      allOff();
    } else if (c == '?') {
      Serial.println("PLX_LED");
    }
    // 'h' は lastRx を更新するだけ
  }
  if (anyOn && millis() - lastRx > TIMEOUT_MS) allOff();
}
