// =====================================================
// PLX_CAP_VJ
// nanoPAD2 + Launch Control 対応 タイルモザイクVJスケッチ
// =====================================================
// ベース: CAP_MOZAIKU_2025
// CC#045 4-Way全面適用版（translate修正）
// LC ボタン 37-44 背景色直接切り替え版
// 波紋は4種類の独立クラスで動的に同時管理
//   ※クラス名と物理パッドの対応（名前の数字とパッド番号は一致しないので注意）
//     ★2026-11-17 入れ替え後
//     Pad13Ripple = 物理Pad8  （各象限中心発動・通常）
//     Pad14Ripple = 物理Pad7  （全画面中心発動・通常）
//     Pad15Ripple = 物理Pad16 （各象限中心発動・ハイライト）
//     Pad16Ripple = 物理Pad15 （全画面中心発動・ハイライト）
// 波紋スピード BPM 完全無関係版
// CC#016 波紋透明度統一制御版
// CC#037-044 背景色直接切り替え版
// CC#046-047 ネオン色背景追加版
// CC#025 幾何学補正量（オーブグリッド吸着）追加版
// CC#026 円運動・フィボナッチ螺旋強度追加版
// CC#046 ネオンブルー背景時のハイライト効果追加版
// s キー画像保存機能追加版
// ★ R キー全てリセット機能（2026-11-20 波紋だけ → 全て に変更。リレーは別）
// ★ T キー波紋だけ一発リセット（2026-11-20 R から移動）
// ★ LC_BTN_14(CC#050) 縦横比切り替え機能追加版
// ★ LC_BTN_15(CC#051) Pad7/8/15/16(全波紋)の縦長比率シミュレーション追加版
// ★ 物理nanoPAD2のScene1のノート番号を実測して登録
//   （Scene2/3/4は登録しない＝ブランク。ただし一部のノート番号は
//    Scene1と重複しているため反応してしまう → NANOPAD_CHANNEL 参照）
// ★ pad1,2,3,9,10,11=色変更 / pad4,5,6,12,13,14=マスサイズ変更 /
//   pad7,8,15,16=波紋操作
// ★ 未使用の死んだコード（RadialAttack等の未発火エフェクトクラス）を整理
// ★★ CC#023 カレイドスコープ追加版
//    ノブ0 = OFF / 少し回すと2分割 → 最大18分割（整数で段階切り替え）
//    画面中心を軸に、タイル・波紋・オーブ・ハイライトを含む最終画面全体に適用
//    ※CC#023にあったオーブ直線移動量(orbLinearAmount)は空きノブCC#027へ移動
// ★★ CC#024 カレイドスコープ回転スピード追加版
//    ※CC#024にあったオーブ規則移動量(orbRegularAmount)は空きノブCC#028へ移動
//    ノブ0 = 停止 / 回すほど速く回転（低速域を細かく調整できるカーブ）
// -----------------------------------------------------
// ★★★ 2026-10-10 修正版
//  [1] 起動直後に波紋(Pad7/8/15/16)がほぼ止まって見える問題を修正
//      CC#020(ノブ8)未操作だと速度倍率0.008倍(約0.14px/フレーム)だった
//      → 未操作時は1.0倍。CC#017(ノブ5)の帯の太さも未操作時1.0倍に
//  [2] CC#012(フェーダー8)未操作だと起動直後にBPMが10に落ちる問題を修正
//      → 未操作時はBPM=100のまま。CC#006/007(フェーダー2/3)も未操作時1.0倍
//  [3] 起動時、読み込み時間ぶんのビートを1フレームでまとめて処理して
//      タイルが一気に入れ替わる問題を修正（setup最後でビート時刻をリセット）
//  [4] NANOPAD_CHANNEL 追加：nanoPAD2のノートをMIDIチャンネルで絞り込める
//      （Scene間のノート番号重複を完全に解消する手段）
//  [5] nanoPAD2が見つからないとき、Java内蔵のSequencer/Synthesizerや
//      Launch Controlを誤ってnanoPADとして開く可能性があったのを修正。
//      開いたデバイス名をコンソールに表示するようにした
//  [6] CC#045モード：中身が同じ4枚のバッファを毎フレーム描いていたのを
//      1枚にまとめて負荷を約1/4に（見た目は同じ）。CC#009反転も効くように
//  [7] ノート番号の重複に関するコメントが実際の配列と合っていなかったので修正
//  [8] 何も効かないコントロールにコメントで「現在未使用」と明記
//      （CC#005 フェーダー1 / CC#018 ノブ6 / CC#019 ノブ7）
// =====================================================

// -----------------------------------------------------
// ★★★ 2026-11-05 色の自動切り替え 追加版
//  ・今の色の CAP 画像を使い切ったら、次の色へ
//    BLUE → GRAY → GREEN → OR → PINK → RED → BLUE …の順
//  ・ビートごとの入れ替えは「まだ前の色のマス」を優先するので、少しずつ全体が次の色へ
//  ・パッドやノブ9/10で色を変えた場合は、その色から数え直す
//  ・AUTO_COLOR_ADVANCE = false で従来どおり（自動では変わらない）
//  ・★2026-11-07 オーブ（CC#013）をカレイドスコープから外すスイッチ
//    LC_BTN_16（CC#052・空きボタン）または O キーで ON/OFF
//    ON  : カレイドスコープはタイル・波紋だけにかかり、オーブはその上にそのまま描かれる
//    OFF : 従来どおり、オーブもカレイドスコープで分割・回転される（起動時はこちら）
//  ・★2026-11-07 CC#025 カレイドスコープの中心点を円を描いて動かす
//    ノブ0 = 中心は画面の真ん中で停止 / 回すほど速く円を描いて回る
//    円の大きさは KALEIDO_CENTER_ORBIT_RADIUS（画面の高さに対する割合）
//    ※CC#025 にあったオーブの幾何学補正（グリッド吸着）は空きノブ CC#018 へ移動
//  ・★2026-11-07 CC#033 カレイドスコープの中心点を直線的に動かす
//    ノブを回したのを感知するたびに、ランダムな方向へ向きを変えてまっすぐ進む
//    回した量が大きいほど速い。画面の端に来たら跳ね返る
//    ノブを 0 に戻すと、中心はなめらかに画面の真ん中へ戻る
//    CC#025（円運動）と同時に使うと、円運動しながら直線的に流れる
//  ・★2026-11-10 CC#032 カレイドスコープの中心点（＝カレイドの数）を増やす
//    ノブ0 = 中心1つ（従来どおり）→ 回すほど 2 / 4 / 6 / 9 / 12 / 16 / 20 / 25 / 30 / 36 個に増える
//    画面をマス目に分けて、各マスに小さなカレイドを並べる。隣のマスとは鏡写しなので継ぎ目がつながる
//    CC#025（円運動）/ CC#033（直線移動）/ CC#024（回転）はすべての中心に同時にかかる
//    ※カレイド（CC#023）が OFF のときは効かない
//  ・★2026-11-10 カレイドの境界線が点線のようにチカチカする問題を修正
//    atan の不定値を避ける / 画面端の読み取りを半ピクセル内側に / ミップマップOFF
//  ・★2026-11-10 CC#032 で中心点を増やすとオーブが出なくなる問題を修正
//    オーブを画面と一緒にカレイドにかけるのをやめ、オーブ専用バッファに別にカレイドをかけて上に重ねる
//  ・★2026-11-10 オーブがカレイドの境界で点線のように見える問題を修正
//    カレイドのシェーダーで1ピクセルを4点読んで平均（境界のギザギザをなめらかに）
//  ・★2026-11-10 CC#032 を2段階に分けた：まず中心1つのカレイド → それを縮めてマス目に鏡写しで並べる
//    （1つのシェーダーでまとめて計算すると、2x2 以上でオーブが境界の点線にしか映らなかったため）
//    オーブのバッファ（透明あり）にマス目のシェーダーをかけると中身が消えるので、
//    オーブだけは image() で鏡写しに並べて描く（drawOrbBufferTiled）
//  ・★2026-11-09 解像度 2304x1440 版（※今は確認用に半分の 1152x720。SCREEN_W/H で戻せる）
//    画面サイズを 2304x1440 に固定（USE_FULLSCREEN = true で従来の全画面に戻せる）
//    16:10 になったので、マスが正方形になるようにマスサイズのプリセットを変更
//      1象限 1152x720 を 8x5 / 16x10 / 24x15 / 32x20 / 48x30 / 64x40 で分割
//      （1マス 144 / 72 / 48 / 36 / 24 / 18 px）。起動時は 16x10（72px）
//  ・★2026-11-09 CC#023 カレイドの分割数を1目盛りごとに変える
//    0 = OFF / 1 = 2分割 / 2 = 3分割 / … / 17 以上 = 18分割（1目盛りで1つ増える）
//  ・★2026-11-09 光とグラデーション
//    CC#005（フェーダー1）中心から広がる光 … ★2026-11-17 廃止（CC#005 は前面の mp4 に変更）
//      光の中心はカレイドの中心（CC#025 円運動 / CC#033 直線移動）と一緒に動く
//      ビートごとにふわっと明るくなる。色は今の CAP の色＋白
//    CC#019（ノブ7）CAP の色のグラデーション … 0 = OFF / 回すほど濃く
//      光の中心が明るい CAP の色、外側ほど深い色。CAP の色が変わるとなめらかに変わる
//    どちらも画面の一番最後（カレイド・オーブの後）にかかる
//  ・★2026-11-17 前面の mp4（data/Movie/map_movie02.mp4）
//    CC#005（フェーダー1）… 0 = OFF（再生も止まる）/ 上げるほど濃く
//    ※CC#005 にあった「中心から広がる光」は廃止。CC#019 のグラデーションはそのまま
//    画面の一番前（カレイド・オーブ・光の後）に重ね、透明な部分から PLX の VJ が見える
//    ★大きさ CC#006（フェーダー2）MOVIE_SCALE_MIN〜MAX（未操作時 MOVIE_SCALE）/ 再生スピード MOVIE_SPEED（ゆっくり）/ ループは2つの動画をクロスフェードしてつなぐ
//    mp4 は普通は透過情報を持てないので、色を抜いて透明にする（M キーで切り替え）
//      黒を抜く（起動時）→ 白を抜く → 緑を抜く → 動画の透過そのまま → 黒を抜く …
//    ★フィルター CC#007（フェーダー3）を5等分：なし / モノクロ / 虹色 / 色相回転 / ポップアート
//      ※CC#007 にあった「パッド色変更時のアクセント量倍率」は廃止（常に1.0倍）
//    ※Processing の Video ライブラリが必要（ツール → ライブラリを管理 → "Video Library for Processing 4"）
// -----------------------------------------------------
// ★★★ 2026-11-17 軽量化（アトラス版）
//  ・CAP_60 / CAP_120 の jpg 約5,000枚を、1枚のアトラス画像 data/mosaic_atlas.png から描く
//    （data/Atlas/ に mosaic_atlas.png と mosaic_colors.png を置く。jpg はもう読み込まない）
//  ・カクつきの主な原因だった「初めて使う jpg をその場で読み込む／GPU へ送る」が無くなった
//  ・タイル・波紋は image() を何千回も呼ぶ代わりに、まとめて数回で描く（4面ミラーも込み）
//  ・（CC#009 反転は、後でタイルのフィルターの6段目に変更）
//  ・波紋の当たり判定は1フレーム1回だけ（今までは4象限ぶん4回計算していた）
//  ・見た目・操作・MIDI の割り当ては今までどおり。オーブ（Dot_xx.PNG）は高画質のまま別画像で描く
//  ・★前面の mp4：抜けすぎた内側の穴を、まわりの近い色で埋める（H キーで ON/OFF、起動時 ON）
//    強さは MOVIE_FILL_RADIUS（穴の大きさ）/ MOVIE_FILL_NEED（埋めやすさ）で調整
//  ・★CC#021 / CC#022 に余韻：ノブを止めた後も入れ替えがだんだん減りながら続く（KNOB_AFTERGLOW_SEC 秒）
//    CC#021 は色の変化もだんだんまばらに。ビートの速さもなめらかに元へ戻る
//  ・★CC#024 回転を、カレイド OFF の時も画面全体にかける（四隅は鏡写しで埋める）
//    ノブ 0 で止まる（その角度のまま）。カレイドを ON/OFF しても角度はつながる
//  ・★CC#019 グラデーションは廃止（ノブ7は現在未使用）
//  ・★CC#009（フェーダー5）をタイルのフィルターに変更（CC#007 の mp4 フィルターと同じ種類＋反転）
//    フェーダーを6等分：なし / モノクロ / 虹色 / 色相回転 / ポップアート / 反転
//    タイル・波紋・背景にかかる（オーブ・mp4 にはかからない）。※従来の「タイル反転」は6段目に入れた
//  ・★CC#024 ノブ 0 で回転が元の向き（0度）へ、CC#025 ノブ 0 で中心が真ん中（円の最初の位置）へなめらかに戻る
//  ・★オーブ画像を data/Orb/ の Dot_001〜054.png / Flower_01〜49.png に変更
//    CC#019（ノブ7）0 = Dot だけ → 回すほど Flower が1つずつ増える（Mix）→ 127 = Flower だけ
//  ・★ノブの入れ替え：CC#016 = オーブの種類（10段階）/ CC#019 = 波紋透明度 /
//    CC#018 = 波紋の帯の太さ / CC#017 = オーブ幾何学補正（グリッド吸着）
//  ・★起動時の "Waited 5000ms" エラー対策：アトラスは裏で読み込み、mp4 は別のフレームで準備する
//  ・★ちらつき対策：CC#024 の画面回転を4点平均でなめらかに / CC#009・CC#007 の段の境目に遊びをつけた
// -----------------------------------------------------
// ★★★ 2026-11-17 縦長 1080x1920 版
//  ・SCREEN_W / SCREEN_H を 1080 / 1920 に
//  ・マスサイズのプリセットを 9:16 用に（9x16 / 18x32 / 27x48 / 36x64 / 45x80 / 54x96、起動時 18x32）
//  ・CC#032 カレイドの中心点は縦方向から先に増える（1x1 → 1x2 → 2x2 → 2x3 …）
//  ・USE_EXTERNAL_MONITOR = true で外部モニターに全画面（DISPLAY_INDEX = 0 なら外部モニターを自動で探す）
//    外部モニターの番号は自動で探して、Processing の fullScreen(P2D, 番号) で出す
//  ・マスの横の数は画面の縦横比から自動で決める（どの画面の形でもマスが正方形）
// -----------------------------------------------------
// ★★★ 2026-11-18 マスを大きく
//  ・プリセットを「1象限の短い辺を何マスに分けるか」に変更（5 / 10 / 15 / 20 / 30 / 40）
//    横長 2304x1440 の時と同じ比率。1080x1920 なら 約108 / 54 / 36 / 27 / 18 / 13.5 px
//  ・外部モニターが横長でも縦長でも、画面に対するマスの大きさは同じ
// -----------------------------------------------------
// ★★★ 2026-11-18 オーブ同士の透けをなくす / Flower の輪郭を消す
//  ・オーブは1つずつ不透明で、奥から手前の順に描く（重なった所で後ろが透けない・奥が手前に乗らない）
//  ・透明度（CC#011）と合成モードは、描き終わったオーブ全体にまとめてかける
//  ・奥のオーブは透かす代わりに少し暗くして遠く見せる
//  ・PNG の透明な部分の色がフチに混ざって輪郭の線が出ていたので、起動時に透明部分の色をフチの色で埋め、
//    縮める時も透明度を考えて縮める
// -----------------------------------------------------
// ★★★ 2026-11-18 オーブのブラー（CC#030）
//  ・ノブ約10刻みで12パターン：0〜9 = なし / ぼかし弱・中・強 / 横ブレ弱・強 / 縦ブレ / 斜めブレ /
//    ズーム弱・強 / 回転ブラー弱・強 / ソフトフォーカス
//  ・オーブ（奥・手前とも）だけにかかる。グロー（CC#008）の前にかける
// -----------------------------------------------------
// ★★★ 2026-11-18 動画（CC#005）を円の軌道で動かす
//  ・CC#029：回すと動画が画面の真ん中から円の軌道へなめらかに出ていき、その軌道を回る。回すほど速い
//  ・ノブ 0 で、なめらかに真ん中へ戻る
// -----------------------------------------------------
// ★★★ 2026-11-18 背景に無数の星（CC#010 を 0 にした時）
//  ・タイル透明度（CC#010 フェーダー6）を下げきると、背景に無数の細かい白い星がふわっと出る
//    （フェーダーの下 1/4 で出てくる。未操作の時は出ない）
//  ・星は四角いピクセル。全体がごくゆっくり回る
//  ・星1つずつが、白 ⇔ グレーをゆっくり行き来する（それぞれタイミングと速さが違う）
//  ・その上に、ほんのりまたたく星を少しだけ
//  ・CC#005：0 = 動画も星も出ない → 半分（63.5）で動画も星も最大 → そこから 127 までで星だけゆっくり消える（動画は最大のまま）
//  ・暗い背景（CC#037 黒など）で一番きれいに見える
// -----------------------------------------------------
// ★★★ 2026-11-18 オーブに奥行き
//  ・オーブ1つずつが手前⇔奥をゆっくり行き来する。奥では動画（CC#005）の後ろ、手前では前を通る
//  ・奥ほど小さく薄く、手前ほど大きく。動画を通り抜ける所はなめらかに入れ替わる
//  ・オーブを「奥用（orbBuffer）」「手前用（orbFrontBuffer）」に描き分け、手前用を動画の後に重ねる
//  ・ORB_DEPTH = false で従来どおり（全部動画の後ろ）。速さ・大きさの差は ORB_DEPTH_* で調整
// -----------------------------------------------------
// ★★★ 2026-11-18 オーブを軽く
//  ・Dot / Flower の画像を起動時に長い辺 ORB_MAX_SIDE（512px）まで縮める（毎フレーム大きい画像を縮めて描かない）
//  ・全部のオーブ画像を起動時に GPU へ送っておく（CC#013 / CC#016 で初めて出る画像の引っかかりを無くす）
// -----------------------------------------------------
// ★★★ 2026-11-18 穴埋めは動画に最初から入れておく
//  ・MovieFillBake で穴埋めした動画を作り、data/Movie/map_movie02.mp4 と差し替える
//  ・重い穴埋めの処理（movieFill）は起動時 OFF に。リアルタイムでは黒を抜くだけ
// -----------------------------------------------------
// ★★★ 2026-11-20 Arduino の16リレー（4列×4段）を BPM に同期
//  ・CC#012（フェーダー8）の BPM でビートごとに Arduino へ合図を送る（ファイル末尾の RELAY SYNC）
//  ・Arduino 側は Relay16_BPM.ino。Arduino が見つからなければリレーなしでそのまま動く
// -----------------------------------------------------
// ★★★ 2026-11-20 R キーで全てリセット（resetAll）
//  ・波紋だけでなく、ノブ・フェーダー・ボタンで変えた状態を全部「起動直後」に戻す
//    （色・マス・背景・カレイド・回転・動画・星・オーブ・フィルター・BPM など）
//  ・リレー（RELAY SYNC）は別：つなぎ直さず、拍の刻みもそのまま続く
//    ※BPM は 100 に戻るので、リレーも 100 で刻む（いつもどおり BPM に同期）
//  ・LC のノブ・フェーダーは「未操作」扱いに戻る。次に触ったところからその値が効く
// -----------------------------------------------------
// ★★★ 2026-11-20 リレーをシンプルに / マスの筋を修正
//  ・CC#012：0 = リレーの点滅 OFF（Scene2 のパッドだけで光る）/ 1 = BPM 60 … 127 = BPM 180（VJ も同じ BPM）
//    127（一番上）= リレー16個全部点きっぱなし（VJ は BPM 180）
//    スライダーの値を "v値" で Arduino へ送る（未操作の時は BPM 100 にあたる値）
//  ・マスの端を整数のピクセルにそろえた（CC#010 で薄くした時の筋・マスのズレ対策）
//  ・リレーは16個全部が CC#012 の BPM で点滅
//  ・nanoPAD2 Scene2：左の6パッド = リレー（パッド1 = 押している間だけ全灯 / 2・3・9・10・11 = パターン）
//    マスのサイズ・波紋は Scene1 と同じ位置。Scene2 の時は CC#012 でリレーを 0 でオフ / 127 でオン / その間はそのまま（映像の BPM は今までどおり）
//    Scene2 の MIDI チャンネルを 2 にする（SCENE2_CHANNEL）
// -----------------------------------------------------
// ★★★ 2026-11-23 OBS で 1920x1080 を撮る
//  ・USE_EXTERNAL_MONITOR = false / SCREEN_W x SCREEN_H = 1920 x 1080 のウィンドウで出す
//  ・OBS は「ウィンドウキャプチャ」でこのウィンドウを撮る（キャンバスも 1920x1080）
//  ・ウィンドウは外部モニターの左上に出す（WINDOW_ON_EXTERNAL）。1280x1024 のモニターでは右と下がはみ出す
//  ・外部モニターに全画面で出す時は USE_EXTERNAL_MONITOR = true（今はこちら。大きさはモニターの解像度になる）
//  ・外部モニターが2つある時は 1920x1080 のモニター（PREFER_W x PREFER_H）を自動で選ぶ。DISPLAY_INDEX で番号指定も可
// -----------------------------------------------------
// ★★★ 2026-11-25 Arduino（16リレー）を外した
//  ・不具合が出るので、Arduino とのシリアル通信をすべて外した（processing.serial も使わない）
//    RELAY SYNC（relaySetup / relayUpdate / リレーへの合図）、nanoPAD2 Scene2 のリレーのパッド、
//    R キーのリセットにあったリレーの処理をなくした
//  ・CC#012（フェーダー8）は BPM だけ（0〜1 = 60 / 127 = 180。未操作の時は 100）
//  ・nanoPAD2 Scene2：リレーだったパッド（1・2・3・9・10・11）は何もしない。
//    マスのサイズ（4・5・6・12・13・14）と波紋（7・8・15・16）は今までどおり Scene1 と同じ
//  ・※上の 2026-11-20 のリレーの説明は、昔の記録として残してある
// ★★★ 2026-11-25 Launch Control を名前で探す
//  ・今までは MIDI 機器の並び順 LC_DEVICE_INDEX（6番）で決め打ちだったので、USB の抜き差しや
//    別の MIDI 機器をつなぐと順番がずれて開けなかった
//  ・名前に「Launch Control」がある入力を探して開く（見つからない時だけ LC_DEVICE_INDEX を使う）
//  ・nanoPAD2 を探す時も、見つかった Launch Control の番号を飛ばす
// ★★★ 2026-11-25 Mac の音を聞き分けて動かす（PLX_SOUND タブ）
//  ・KICK / SNARE / CLAP / HAT / OPEN / TOM / BASS を聞き分けて、タイル・波紋・色に割り当てる
//  ・V キーで設定パネル（英語）。A = ON/OFF、B = BPM AUTO、I = 入力、[ ] , . - = ; ' 9 0 = 設定
//  ・Sound ライブラリ（Processing Foundation 2.4 以上）が必要
//  ・この本体タブで変えたのは3か所だけ（draw の最初 / draw の最後 / keyPressed の最初。「★PLX_SOUND」で検索）
// ★★★ 2026-11-25 使われていないコードを整理（見た目・操作は変わらない）
//  ・廃止済みの「光とグラデーション」（シェーダー・変数・関数）をなくした（data/lightgrad.glsl も作らない）
//  ・使っていない変数・関数をなくした：Scene3/4 のノート番号表、createPlaceholderImage、knobAlphaFast、
//    bgBrightness、neutralGrayValue、lcOverlayAlpha、lcRadialThicknessMul、lcRadialSpeedMul、
//    orbEffectStrength、beatCount、midiX、Tile の baseImg / lastWaveId
//  ・いつも同じ値だった変数をなくした：invertAmount（いつも 0）、lcReplaceScale / lcAccentScale（いつも 1.0）、
//    useForcedColor / forcedColor（いつも OFF）
// ★★★ 2026-11-27 CC#012（フェーダー8）を BPM から ZOOM に変更
//  ・BPM は PLX_SOUND の BPM AUTO（キックの間隔）で決める。AUTO OFF の時はその時の BPM のまま（起動時 100）
//  ・CC#012 は PLX の画面全体の拡大・縮小（PLX_ZOOM。真ん中 = 1倍 / 一番上 = 4倍 / 一番下 = 4分の1）
// ★★★ 2026-11-27 Blender のデータ（.obj）を重ねる（PLX_BLENDER タブ。data/Blender/ に .obj を置く）
//  ・draw() に plxBlenderDraw() を足した（★カレイド・CC#024 の画面回転の後＝カレイドはかからない。オーブの上・動画の下）
// ★★★ 2026-11-27 ZOOM（CC#012）はパネル（タイル・波紋・背景）だけにかける（タイルのフィルターの直後）
// ★★★ 2026-11-27 見直し・軽量化（完成版）
//  ・オーブが出ていない時（CC#011 = 0 など）は、カレイド・画面回転をオーブのバッファにかけない（全画面の処理 2回分を省く）
//  ・Blender のデータがない時は、3D 用の大きなバッファを作らない（PLX_BLENDER）
//  ・PLX CONTROL のプレビューは 5 フレームに1回（前は 3）。操作画面は 24fps（前は 30）
//  ・Arduino の通信は、OFF・探している間はゆっくり見る（PLX_ARDUINO）
//  ・オーブの画像は data/Orb を 512px に縮めた版に差し替えると、起動が速くなる（Orb_512.zip）
// ★★★ 2026-11-27 起動はいつもリセット（R キー）と同じ状態から
//  ・3D（TILT / DEPTH / FOG / ORBIT）は保存しない。R キーで 3D と ZOOM もリセットされる
//  ・音の設定（ACTION / SENS / 入力・出力など）と ARDUINO の設定は今までどおり保存して読み込む
// -----------------------------------------------------

import java.util.ArrayList;
import java.util.HashMap;
import java.io.File;
import javax.sound.midi.*;
import processing.video.*;
import java.awt.GraphicsEnvironment;
import java.awt.GraphicsDevice;
import java.awt.Rectangle;

// =========================
// DISPLAY
// =========================
// ★外部モニターに全画面で出すか
//   true  = 外部モニターに全画面（大きさはそのモニターの解像度になる）
//   false = SCREEN_W x SCREEN_H のウィンドウ
final boolean USE_EXTERNAL_MONITOR = true; // ★外部モニターに全画面（false で SCREEN_W x SCREEN_H = 1920x1080 のウィンドウ）

// ★どのモニターに出すか
//   0 = 自動（メイン画面ではないモニター＝外部モニターを探す）
//   1, 2, … = 起動時にコンソールに出る「🖥 [番号]」のモニター
final int DISPLAY_INDEX = 0;

// ★DISPLAY_INDEX = 0（自動）の時、外部モニターが複数あればこの解像度のモニターを優先する
final int PREFER_W = 1920;
final int PREFER_H = 1080;

// ★USE_EXTERNAL_MONITOR = false の時のウィンドウの大きさ
final int SCREEN_W = 1920; // ★2026-11-23 OBS 1920x1080 用（前は 1080x1920 の縦長）
final int SCREEN_H = 1080;
// ★USE_EXTERNAL_MONITOR = false の時、ウィンドウを外部モニター（DISPLAY_INDEX）の左上に出すか
//   ※1280x1024 のモニターだと 1920x1080 は入りきらず、右と下がはみ出す（OBS のウィンドウキャプチャは全体を撮る）
final boolean WINDOW_ON_EXTERNAL = true;
final int FPS = 30;
// ★2026-11-27 外部モニターに出す時のやり方（「Target VM failed to initialize」で起動しない時は true に）
//   false = macOS の全画面（fullScreen）
//   true  = 外部モニターと同じ大きさのウィンドウを外部モニターの左上に置く（枠は残る）
//           ※起動した後で枠を消す処理は、Mac で画面が灰色のまま固まったので外した
final boolean EXTERNAL_BORDERLESS = false; // ★2026-11-27 true にすると Mac で固まった（灰色のまま）ので false（全画面）に戻した
boolean borderlessExt = false;

// =========================
// nanoPAD2 MIDIチャンネル絞り込み
// =========================
// -1     = 全チャンネルを受け付ける（従来どおり）
// 0〜15  = そのチャンネルのノートだけ受け付ける（MIDI ch1 = 0, ch2 = 1 ...）
// Korg Kontrol Editorで Scene1 だけ別のMIDIチャンネルにしておき、
// ここにそのチャンネルを設定すると、他Sceneのノート重複に一切反応しなくなる。
// コンソールの [PAD] ログに ch=番号 が出るので、それを見て設定するとよい。
final int NANOPAD_CHANNEL = -1;

// nanoPAD pitch map（物理Scene1の実測値。配列の並び＝Trigger Pad-1〜16）
// ★このスケッチが反応するのはこの配列にある16個のノート番号だけ
// ★pad9/12/13 は Korg Kontrol Editor で 96/97/98 に変更済み
// ★pad7/15 は実機ログで 104/105 を確認（2026-10-10）。他Sceneとの重複なし
int[] PAD_PITCHES_NOTE1 = {
  61, 63, 65, 66,   // pad1-4
  67, 70, 104, 73,  // pad5-8
  96, 62, 64, 97,   // pad9-12
  98, 69, 105, 72   // pad13-16
};

// 参考：他の物理Sceneのノート番号（実測値）。このスケッチでは登録しない。
// ★ただし以下はScene1と同じノート番号なので区別できず、反応してしまう：
//   Scene2 pad9,11〜16    → Scene1 pad1,2,10,3,11,5,4 として反応
//   Scene3 pad1,4,5,6     → Scene1 pad14,6,8,16 として反応
//   Scene4 pad13,14,16    → Scene1 pad12,9,13 として反応
// 完全に防ぐには、Kontrol Editorで各SceneのMIDIチャンネルを分けて
// 上の NANOPAD_CHANNEL を設定する。
// ★2026-11-20 Scene2 を実機で1〜16 の順に押して測り直した（前の並びは間違っていた）。MIDI ch2
int[] PAD_PITCHES_NOTE2_REF = {
  53, 55, 57, 59,   // pad1-4
  61, 63, 65, 67,   // pad5-8
  52, 54, 56, 58,   // pad9-12
  60, 62, 64, 66    // pad13-16
};
// ★Scene3 / Scene4 のノート番号は使わないので表は消した（重なりの説明は上のとおり）

// ★Scene1のノート番号→パッド番号(1-16)の対応表。これだけがコード反応する
HashMap<Integer, Integer> pitchToPad = new HashMap<Integer, Integer>();

// =========================
// LC DEVICE
// =========================
final int LC_DEVICE_INDEX = 6;   // ★名前（Launch Control）で見つからなかった時だけ使う並び順（環境で変わる）

// LC knobs
final int LC_KNOB_1  = 13;   // CC#013 オーブ表示数 1〜36
final int LC_KNOB_2  = 14;   // CC#014 オーブ回転スピード
final int LC_KNOB_3  = 15;   // CC#015 オーブサイズ
final int LC_KNOB_4  = 16;   // CC#016 ★オーブの種類 10段階（0=Dot だけ → Mix → 127=Flower だけ）※CC#019 から移動
final int LC_KNOB_5  = 17;   // CC#017 ★オーブ幾何学補正量（グリッド吸着）※CC#018 から移動
final int LC_KNOB_6  = 18;   // CC#018 ★波紋の帯の太さ倍率（未操作時は1.0倍）※CC#017 から移動
final int LC_KNOB_7  = 19;   // CC#019 ★波紋透明度（未操作時は255）※CC#016 から移動

// ★機能ごとの割り当て（ここを変えればノブを入れ替えられる）
final int LC_CC_ORB_TYPE     = LC_KNOB_4; // CC#016
final int LC_CC_RIPPLE_THICK = LC_KNOB_6; // CC#018
final int LC_CC_RIPPLE_ALPHA = LC_KNOB_7; // CC#019
final int ORB_TYPE_STEPS = 10;            // ★CC#016 の段数
final int LC_KNOB_8  = 20;   // CC#020 波紋スピード倍率（未操作時は1.0倍）
final int LC_KNOB_9  = 21;   // CC#021 ランダム色バースト
final int LC_KNOB_10 = 22;   // CC#022 パレット順色バースト
final int LC_KNOB_11 = 23;   // ★CC#023 → カレイドスコープに割り当て
final int LC_KNOB_12 = 24;   // ★CC#024 → カレイドスコープ回転

// LC CC#023 カレイドスコープ分割数コントロール
final int LC_CC_KALEIDOSCOPE = LC_KNOB_11;

// LC CC#027 オーブ直線移動量（★CC#023から移動）
final int LC_CC_ORB_LINEAR = 27;

// LC CC#024 カレイドスコープ回転スピード
final int LC_CC_KALEIDO_ROTATION = LC_KNOB_12;

// LC CC#028 オーブ規則移動量（★CC#024から移動）
final int LC_CC_ORB_REGULAR = 28;

// LC CC#017 幾何学補正量コントロール（★CC#025 → CC#018 → CC#017 へ移動）
final int LC_CC_GEOMETRY_CORRECTION = LC_KNOB_5;

// LC CC#025 カレイドスコープ中心点の円運動スピード
final int LC_CC_KALEIDO_CENTER_ORBIT = 25;

// ★CC#024 / CC#025 をノブ 0 にした時、元の位置へ戻る速さ（1フレームあたり。大きいほど速く戻る）
final float KNOB_RETURN_EASE = 0.06;      // CC#025 用
final float KNOB_ROT_RETURN_EASE = 0.03;  // ★CC#024 用（小さいほどゆっくり）2026-11-20 0.006 → 0.03（約5倍速く戻る）

// LC CC#033 カレイドスコープ中心点の直線移動（ランダム方向）
final int LC_CC_KALEIDO_CENTER_DRIFT = 33;

// LC CC#032 カレイドスコープの中心点（カレイドの数）を増やす
final int LC_CC_KALEIDO_CENTER_COUNT = 32;

// LC CC#026 円運動・フィボナッチ螺旋強度コントロール
final int LC_CC_CIRCULAR_FIBONACCI = 26;

// LC faders
final int LC_FADER_1 = 5;    // CC#005 ★前面の mp4 の濃さ 0=OFF（光は廃止）
final int LC_FADER_2 = 6;    // CC#006 ★前面の mp4 の大きさ（タイル入れ替え量倍率は廃止＝常に1.0倍）
final int LC_FADER_3 = 7;    // CC#007 ★前面の mp4 のフィルター 5段階（アクセント量倍率は廃止＝常に1.0倍）
final int LC_FADER_4 = 8;    // CC#008 オーブのネオングロー
final int LC_FADER_5 = 9;    // CC#009 ★タイルのフィルター 6段階（なし/モノクロ/虹色/色相回転/ポップアート/反転）
final int LC_FADER_6 = 10;   // CC#010 タイル透明度（未操作時255）
final int LC_FADER_7 = 11;   // CC#011 オーブ合成モード（0=オーブ非表示）
final int LC_FADER_8 = 12;   // CC#012 ★2026-11-27 ZOOM（画面全体の拡大。PLX_ZOOM）※前は BPM

// LC buttons
final int LC_BTN_1  = 37;   // 背景 黒
final int LC_BTN_2  = 38;   // 背景 白
final int LC_BTN_3  = 39;   // 背景 グレー
final int LC_BTN_4  = 40;   // 背景 ペールブルー
final int LC_BTN_5  = 41;   // 背景 ペールピンク
final int LC_BTN_6  = 42;   // 背景 ペールパープル
final int LC_BTN_7  = 43;   // 背景 ペールオレンジ
final int LC_BTN_8  = 44;   // 背景 ペールイエロー
final int LC_BTN_9  = 45;   // CC#045 縦横入れ替え(squash)モード ON/OFF
final int LC_BTN_10 = 46;   // ネオンブルー背景 + ハイライト
final int LC_BTN_11 = 47;   // ネオンピンク背景
final int LC_BTN_12 = 48;   // プリセット2(30)を横向き
final int LC_BTN_13 = 49;   // プリセット3(20-ish)を縦向き
final int LC_BTN_14 = 50;   // 縦横比切り替え
final int LC_BTN_15 = 51;   // 全波紋の縦長比率シミュレーション ON/OFF
final int LC_BTN_16 = 52;   // ★オーブをカレイドスコープから外す ON/OFF

// CC#045 縦横入れ替え(squash)モード
boolean cc045_squashMode = false;

// =========================
// PORTRAIT MODE (LC_BTN_14 で切り替え)
// =========================
boolean portraitMode = false;   // ★ 追加: 縦横比切り替えフラグ

// =========================
// NEON BLUE HIGHLIGHT FLAG
// =========================
boolean neonBlueHighlight = false;

// =========================
// VERTICAL ASPECT MODE (CC#051 / LC_BTN_15)
// 全波紋(Pad7/8/15/16)の距離計算だけを、
// モニターが縦(幅と高さを入れ替えた仮想サイズ)だった場合と
// 同じ比率でシミュレーションするためのフラグ。
// 実際の画面サイズ(OUT_W, OUT_H)や描画・グリッドには一切影響しない。
// =========================
boolean verticalAspectMode = false;

// タイルのローカル座標に掛けるスケール（縦横入れ替えを疑似的に再現する）
// verticalAspectMode時：横方向を縮め、縦方向を伸ばすことで、
// 実際の解像度は変えずに「縦長画面だったら」という比率だけを再現する。
float vaScaleX() {
  return verticalAspectMode ? (float)OUT_H / (float)OUT_W : 1.0;
}

float vaScaleY() {
  return verticalAspectMode ? (float)OUT_W / (float)OUT_H : 1.0;
}

// 距離計算に使う仮想キャンバスサイズ（verticalAspectMode時は縦横入れ替え）
float vaCanvasW() {
  return verticalAspectMode ? (float)OUT_H : (float)OUT_W;
}

float vaCanvasH() {
  return verticalAspectMode ? (float)OUT_W : (float)OUT_H;
}

// =========================
// GEOMETRY CORRECTION (CC#025)
// =========================
float geometryCorrectionAmount = 0.0;
float geometryGridSpacing = 60.0; // 画面サイズに対して自動調整される

// =========================
// CIRCULAR FIBONACCI MOTION (CC#026)
// =========================
float circularFibonacciStrength = 0.0;
final float GOLDEN_ANGLE = 2.39996322972865332; // 黄金角（ラジアン）

// =========================
// KALEIDOSCOPE (CC#023)
// =========================
// 0 = OFF / 2〜18 = 分割数（鏡で折り返した扇形がこの数だけ並ぶ）
final int KALEIDO_MIN_SEGMENTS = 2;
final int KALEIDO_MAX_SEGMENTS = 18;
int kaleidoSegments = 0;
int lastPrintedKaleido = -1;
float kaleidoRotation = 0.0;  // 扇形を切り出す角度（ラジアン）。CC#024で毎フレーム加算される
float kaleidoRotSpeed = 0.0;  // 1フレームあたりの回転量（ラジアン）
final float KALEIDO_MAX_ROT_SPEED = 0.12; // 最大：30fpsで約0.6回転/秒

// ★CC#025 カレイドスコープ中心点の円運動
final float KALEIDO_CENTER_ORBIT_RADIUS = 0.18; // ★円の半径（画面の高さに対する割合）
final float KALEIDO_CENTER_MAX_SPEED = 0.06;    // ★最大の回転量（ラジアン/フレーム）30fpsで約0.3回転/秒
float kaleidoCenterAngle = 0.0;   // 中心点が円のどこにいるか
float kaleidoCenterSpeed = 0.0;   // 1フレームあたりの回転量
float kaleidoCenterRadius = 0.0;  // 今の半径（ノブ0で真ん中へなめらかに戻る）

// ★CC#033 カレイドスコープ中心点の直線移動
final float KALEIDO_DRIFT_MAX_SPEED = 0.006; // ★最大の速さ（画面の高さに対する割合/フレーム）
final float KALEIDO_DRIFT_LIMIT = 0.35;      // ★真ん中からどこまで離れてよいか（高さに対する割合）
final int KALEIDO_DRIFT_MIN_FRAMES = 8;      // ★向きを変える最短の間隔（細かく震えないように）
float kaleidoDriftX = 0.0, kaleidoDriftY = 0.0;   // 真ん中からのずれ（高さ基準）
float kaleidoDriftDirX = 1.0, kaleidoDriftDirY = 0.0;
float kaleidoDriftSpeed = 0.0;
boolean kaleidoDriftReturning = false;
int kaleidoDriftLastTurnFrame = -1000;

// ★CC#032 カレイドの中心点の数（横 x 縦のマス目）
// ★ノブを回すとこの順に増える。並びを変えれば増え方を変えられる
// ★縦長画面なので、縦方向を先に増やす（横 x 縦）
final int[][] KALEIDO_CENTER_GRIDS = {
  {1, 1}, {1, 2}, {2, 2}, {2, 3}, {3, 3}, {3, 4},
  {4, 4}, {4, 5}, {5, 5}, {5, 6}, {6, 6}
};
int kaleidoGridIndex = 0;
int lastPrintedKaleidoGrid = -1;
PShader kaleidoShader;
PShader kaleidoTileShader; // ★CC#032 中心点を増やす（マス目に並べる）
PShader rotateShader;      // ★CC#024 カレイド OFF の時も画面を回す

// ★CC#024 画面全体の回転（カレイド OFF の時）
//   回転で空いた四隅は、画面の端で鏡写しに折り返して埋める
final String[] ROTATE_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform float rotation;",
  "uniform float aspect;",
  "uniform vec2 center;",
  "uniform vec2 texOffset;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "vec4 rot(vec2 uv) {",
  "  vec2 p = uv - center;",
  "  p.x *= aspect;",
  "  float c = cos(rotation);",
  "  float s = sin(rotation);",
  "  p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);",
  "  p.x /= aspect;",
  "  vec2 st = p + center;",
  "  st = 1.0 - abs(1.0 - mod(st, 2.0));",  // 画面外は鏡で折り返す
  "  st = clamp(st, texOffset * 0.5, 1.0 - texOffset * 0.5);",
  "  return texture2D(texture, st);",
  "}",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  // ★回転中に細かい模様がチカチカしないよう、1ピクセルの中を4か所読んで平均（カレイドと同じ対策）
  "  vec2 o = texOffset * 0.25;",
  "  gl_FragColor = (rot(uv + vec2(-o.x, -o.y)) + rot(uv + vec2(o.x, -o.y))",
  "               +  rot(uv + vec2(-o.x,  o.y)) + rot(uv + vec2(o.x,  o.y))) * 0.25;",
  "}"
};


// =========================
// ★前面の mp4（CC#005）
// =========================
final String MOVIE_FILE = "Movie/map_movie02.mp4"; // data フォルダの中の場所
final int LC_CC_MOVIE = LC_FADER_1; // ★濃さのコントロール CC#005（0 = OFF）
final float MOVIE_FULL_AT = 63.5;   // ★CC#005 がこの値（127 の半分）で動画も星も最大。ここから 127 までは星だけが消えていく
float starFaderAmount = 0;          // CC#005 で決まる星の濃さ（0〜1）
final boolean MOVIE_MUTE = true; // 音を出さない
// 0 = 縦横比そのまま全体が入る（余りは VJ が見える）/ 1 = 縦横比そのまま画面を埋める（はみ出しは切る）/ 2 = 画面に引き伸ばす
final int MOVIE_FIT = 1;          // ★画面を埋める（はみ出しは切る）
final float MOVIE_SCALE = 1.3;    // ★CC#006 未操作の時の大きさ（1.0 = MOVIE_FIT のまま。中心基準）
final float MOVIE_SCALE_MIN = 0.05; // ★CC#006 を 0 にした時の大きさ（2026-11-26 0.3 → 0.05 もっと小さく）
final float MOVIE_SCALE_MAX = 3.0; // ★CC#006 を一番上にした時の大きさ
float movieScale = MOVIE_SCALE;     // 今の大きさ（なめらかに追いかける）
final float MOVIE_SPEED = 0.5;    // ★再生スピード（1.0 = 普通 / 0.5 = 半分の速さ）
final float MOVIE_XFADE_SEC = 1.5; // ★ループのつなぎ目で重ねる時間（秒）。長いほどなめらか

// 透明にするやり方（M キーで切り替え）
// 0 = 動画の透過そのまま / 1 = 黒を抜く / 2 = 白を抜く / 3 = 緑（MOVIE_KEY_COLOR）を抜く
int movieKeyMode = 1;
final String[] MOVIE_KEY_NAMES = { "動画の透過そのまま", "黒を抜く", "白を抜く", "緑を抜く" };
final float MOVIE_KEY_THRESHOLD = 0.08;  // ★抜く色にこれより近いと完全に透明（上げるほど広く抜ける）
final float MOVIE_KEY_SOFTNESS  = 0.10;  // ★透明→不透明の境目のなめらかさ
final float[] MOVIE_KEY_COLOR = { 0.0, 1.0, 0.0 }; // ★「緑を抜く」の色（RGB 0〜1）

// ★抜けすぎた穴を、まわりの近い色で埋める（H キーで ON/OFF）
//   透明になったピクセルのまわり12方向を調べ、MOVIE_FILL_NEED 方向以上に「残っている色」があれば
//   「内側の穴」とみなして、近い色を混ぜて埋める。外側（本当に抜きたい所）は片側にしか色がないので埋まらない
boolean movieFill = false; // ★2026-11-18 穴埋め済みの動画（MovieFillBake で作成）を使うので OFF。H キーで ON にもできる
final float MOVIE_FILL_RADIUS = 14.0; // ★どこまで離れた色を探すか（動画のピクセル数）。大きいほど大きな穴も埋まる
final float MOVIE_FILL_NEED   = 9.0;  // ★12方向のうち何方向に色があれば埋めるか（下げるほど埋まりやすいが、外側もにじむ）

// ★CC#007 で mp4 にかけるフィルター（フェーダーを5等分。下から順に）
// 0 = なし / 1 = モノクロ / 2 = 虹色（明るさを虹のグラデーションに）/ 3 = 色相回転（色がぐるぐる変わり続ける）/ 4 = ポップアート（鮮やか＋ベタ塗り）
int movieFilter = 0;
int movieFilterPrev = -1;
final String[] MOVIE_FILTER_NAMES = { "なし", "モノクロ", "虹色", "色相回転", "ポップアート" };
final float MOVIE_RAINBOW_SPEED = 0.10; // ★虹色が流れる速さ（0 = 止まる）
final float MOVIE_HUE_SPEED     = 0.15; // ★色相回転の速さ（1.0 = 1秒で1周）
final float MOVIE_POSTER_LEVELS = 3.0;  // ★ポップアートの色の段数（少ないほどベタ塗り）

// ★オーブのブラー（CC#030）
final int LC_CC_ORB_BLUR = 30;
// 段ごとの設定：名前 / 種類（0 = ぼかし・1 = 方向ブレ・2 = ズーム・3 = 回転）/ 強さ / 方向の角度（度）/ くっきり残す量
final String[] ORB_BLUR_NAMES = { "なし", "ぼかし 弱", "ぼかし 中", "ぼかし 強", "横ブレ 弱", "横ブレ 強", "縦ブレ",
                                  "斜めブレ", "ズーム 弱", "ズーム 強", "回転ブラー 弱", "回転ブラー 強", "ソフトフォーカス" };
final int[]   ORB_BLUR_TYPE   = { 0,   0,   0,    0,    1,   1,    1,   1,    2,    2,    3,    3,    0 };
final float[] ORB_BLUR_AMOUNT = { 0,   4,  10,   20,   24,  60,   40,  40, 0.06, 0.16, 0.08, 0.22,   14 }; // ぼかし・ブレ = px / ズーム = 割合 / 回転 = ラジアン
final float[] ORB_BLUR_ANGLE  = { 0,   0,   0,    0,    0,   0,   90,  45,    0,    0,    0,    0,    0 };
final float[] ORB_BLUR_KEEP   = { 0,   0,   0,    0,    0,   0,    0,   0,    0,    0,    0,    0,  0.5 };
int orbBlurStep = 0;
int orbBlurStepPrev = -1;
PShader orbBlurShader;

final String[] ORB_BLUR_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform vec2 texOffset;",
  "uniform int blurType;",
  "uniform float amount;",
  "uniform vec2 dir;",
  "uniform float aspect;",
  "uniform float keep;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  "  vec4 orig = texture2D(texture, uv);",
  "  vec3 sumC = vec3(0.0);",
  "  float sumA = 0.0;",
  "  float n = 0.0;",
  "  if (blurType == 0) {",
  "    for (int x = -2; x <= 2; x++) {",
  "      for (int y = -2; y <= 2; y++) {",
  "        vec2 o = vec2(float(x), float(y)) * 0.5 * amount * texOffset;",
  "        float w = exp(-float(x * x + y * y) / 4.0);",
  "        vec4 c = texture2D(texture, uv + o);",
  "        sumC += c.rgb * c.a * w; sumA += c.a * w; n += w;",
  "      }",
  "    }",
  "  } else {",
  "    vec2 p = uv - vec2(0.5);",
  "    p.x *= aspect;",
  "    for (int i = 0; i < 16; i++) {",
  "      float t = float(i) / 15.0 - 0.5;",
  "      vec2 q;",
  "      if (blurType == 1) {",
  "        q = uv + dir * texOffset * amount * t;",
  "      } else if (blurType == 2) {",
  "        vec2 z = p * (1.0 - amount * (t + 0.5));",
  "        z.x /= aspect;",
  "        q = z + vec2(0.5);",
  "      } else {",
  "        float a = amount * t;",
  "        vec2 r = vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);",
  "        r.x /= aspect;",
  "        q = r + vec2(0.5);",
  "      }",
  "      vec4 c = texture2D(texture, q);",
  "      sumC += c.rgb * c.a; sumA += c.a; n += 1.0;",
  "    }",
  "  }",
  // 透明のあるバッファなので、色は透明度で重みをつけて混ぜる（フチが黒ずまないように）
  "  vec4 blur = vec4(sumA > 0.0001 ? sumC / sumA : vec3(0.0), sumA / n);",
  "  if (keep > 0.0) {",
  // ソフトフォーカス：くっきりした元の絵を半分残す
  "    float oa = orig.a * keep;",
  "    float ba = blur.a * (1.0 - oa);",
  "    float outA = oa + ba;",
  "    vec3 outC = (orig.rgb * oa + blur.rgb * ba) / max(0.0001, outA);",
  "    blur = vec4(outC, outA);",
  "  }",
  "  gl_FragColor = blur;",
  "}"
};

// ★動画を円の軌道で動かす（CC#029）
final int LC_CC_MOVIE_ORBIT = 29;
final float MOVIE_ORBIT_RADIUS = 0.18;     // ★軌道の半径（画面の高さに対する割合）
final float MOVIE_ORBIT_MAX_SPEED = 0.06;  // ★最大の回転量（ラジアン/フレーム）30fpsで約0.3回転/秒
final float MOVIE_ORBIT_EASE = 0.03;       // ★真ん中⇔軌道の出入りの速さ（小さいほどゆっくり）
float movieOrbitAngle = 0;
float movieOrbitRadius = 0;

Movie[] movies = new Movie[2]; // ★同じ mp4 を2つ（ループのつなぎ目を重ねるため）
int movieCur = 0;
boolean movieXfading = false;
float movieXfade = 0;
boolean movieStarted = false;
PShader movieKeyShader;
float movieAmount = 0.0;
boolean moviePlaying = false;

final String[] MOVIE_KEY_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform int keyMode;",
  "uniform vec3 keyColor;",
  "uniform float threshold;",
  "uniform float softness;",
  "uniform float opacity;",
  "uniform int filterMode;",
  "uniform float posterLevels;",
  "uniform float rainbowShift;",
  "uniform float hueShift;",
  "uniform vec2 texOffset;",     // ★1ピクセルの大きさ（Processingが自動で入れる）
  "uniform float fillRadius;",
  "uniform float fillNeed;",     // 0 = 穴埋め OFF
  "",
  "varying vec4 vertTexCoord;",
  "",
  // ★抜き方に応じた「残す量」（0 = 透明 / 1 = そのまま）
  "float keepAlpha(vec4 c) {",
  "  float d = 1.0;",
  "  if (keyMode == 1) d = max(c.r, max(c.g, c.b));",
  "  else if (keyMode == 2) d = 1.0 - min(c.r, min(c.g, c.b));",
  "  else if (keyMode == 3) d = distance(c.rgb, keyColor) / 1.732;",
  "  float a = c.a;",
  "  if (keyMode != 0) a *= smoothstep(threshold, threshold + softness, d);",
  "  return a;",
  "}",
  "",
  "vec3 hue2rgb(float h) {",
  "  return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);",
  "}",
  "vec3 rgb2hsv(vec3 c) {",
  "  vec4 K = vec4(0.0, -1.0/3.0, 2.0/3.0, -1.0);",
  "  vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));",
  "  vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));",
  "  float d = q.x - min(q.w, q.y);",
  "  return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);",
  "}",
  "vec3 hsv2rgb(vec3 c) {",
  "  return c.z * mix(vec3(1.0), hue2rgb(c.x), c.y);",
  "}",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  "  vec4 c = texture2D(texture, uv);",
  "  vec3 orig = c.rgb;",
  "  float a = keepAlpha(c);",
  // ★穴埋め：透明になった所だけ、12方向に近い順で「残っている色」を探す
  "  if (fillNeed > 0.0 && a < 0.98) {",
  "    vec3 sum = vec3(0.0);",
  "    float wsum = 0.0;",
  "    float dirs = 0.0;",
  "    for (int k = 0; k < 12; k++) {",
  "      float ang = float(k) * 0.5235988;",
  "      vec2 dir = vec2(cos(ang), sin(ang)) * texOffset;",
  "      for (int s = 1; s <= 5; s++) {",
  "        float r = fillRadius * float(s) / 5.0;",
  "        vec4 n = texture2D(texture, uv + dir * r);",
  "        if (keepAlpha(n) > 0.6) {",
  "          float w = 1.0 / r;",          // 近い色ほど強く
  "          sum += n.rgb * w;",
  "          wsum += w;",
  "          dirs += 1.0;",
  "          break;",
  "        }",
  "      }",
  "    }",
  "    if (wsum > 0.0) {",
  "      float enclosed = smoothstep(fillNeed - 2.0, fillNeed, dirs);",
  "      orig = mix(orig, sum / wsum, enclosed * (1.0 - a));",
  "      a = max(a, enclosed);",
  "    }",
  "  }",
  // ★フィルター（色を抜く判定は元の色で済ませてから、見た目だけ変える）
  "  vec3 col = orig;",
  "  if (filterMode == 1) {",
  "    float g = dot(orig, vec3(0.299, 0.587, 0.114));",
  "    col = vec3(g);",
  "  } else if (filterMode == 2) {",
  // 虹色：明るさを虹のグラデーションに置き換える（少しずつ流れる）
  "    float g = dot(orig, vec3(0.299, 0.587, 0.114));",
  "    col = hue2rgb(fract(g * 0.85 + rainbowShift)) * (0.35 + 0.65 * g);",
  "  } else if (filterMode == 3) {",
  // 色相回転：元の色のまま色相だけ回し、彩度を上げる
  "    vec3 h = rgb2hsv(orig);",
  "    h.x = fract(h.x + hueShift);",
  "    h.y = min(1.0, h.y * 1.6 + 0.15);",
  "    col = hsv2rgb(h);",
  "  } else if (filterMode == 4) {",
  // ポップアート：彩度・明るさを最大寄りにして色数を減らす
  "    vec3 h = rgb2hsv(orig);",
  "    h.x = floor(h.x * 6.0 + 0.5) / 6.0;",
  "    h.y = 1.0;",
  "    h.z = max(0.25, floor(h.z * posterLevels + 0.5) / posterLevels);",
  "    col = hsv2rgb(h);",
  "  }",
  "  gl_FragColor = vec4(col, a * opacity);",
  "}"
};

final String[] KALEIDO_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform float segments;",
  "uniform float aspect;",
  "uniform float rotation;",
  "uniform vec2 center;",      // ★カレイドの中心点（0〜1）
  "uniform vec2 texOffset;",   // ★1ピクセルの大きさ（Processingが自動で入れる）
  "",
  "varying vec4 vertTexCoord;",
  "",
  "vec4 kaleido(vec2 uv) {",
  "  vec2 p = uv - center;",
  "  p.x *= aspect;",
  // ★p.x がちょうど 0 だと atan が不定になり点々が出るので避ける
  "  if (abs(p.x) < 1e-5) p.x = 1e-5;",
  "  float r = length(p);",
  "  float a = atan(p.y, p.x) + rotation;",
  "  float seg = 6.28318530718 / segments;",
  "",
  "  a = mod(a, seg);",
  "  a = abs(a - seg * 0.5);",       // 扇形ごとに鏡反転
  "",
  "  vec2 q = vec2(cos(a), sin(a)) * r;",
  "  q.x /= aspect;",
  "  vec2 st = q + center;",
  "",
  "  st = 1.0 - abs(1.0 - mod(st, 2.0));",  // 画面外は鏡で折り返す
  "  st = clamp(st, texOffset * 0.5, 1.0 - texOffset * 0.5);",
  "  return texture2D(texture, st);",
  "}",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  // ★境界の点線対策：1ピクセルの中を4か所読んで平均する
  "  vec2 o = texOffset * 0.25;",
  "  vec4 c = kaleido(uv + vec2(-o.x, -o.y))",
  "         + kaleido(uv + vec2( o.x, -o.y))",
  "         + kaleido(uv + vec2(-o.x,  o.y))",
  "         + kaleido(uv + vec2( o.x,  o.y));",
  "  gl_FragColor = c * 0.25;",
  "}"
};

// ★CC#032 中心点を増やすためのシェーダー
// カレイドをかけ終わった画面（中心1つ・ちゃんと映る状態）を縮めてマス目に並べる。隣のマスは鏡写し
final String[] KALEIDO_TILE_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform vec2 grid;",        // ★横, 縦のマス数
  "uniform vec2 texOffset;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "vec4 tileAt(vec2 uv) {",
  "  vec2 g = uv * grid;",
  "  vec2 id = floor(g);",
  "  vec2 f = fract(g);",
  "  f = mix(f, 1.0 - f, mod(id, 2.0));",
  "  f = clamp(f, texOffset * 0.5, 1.0 - texOffset * 0.5);",
  "  return texture2D(texture, f);",
  "}",
  "",
  "void main() {",
  "  vec2 uv = vertTexCoord.st;",
  // ★縮めるとオーブの細かい模様がチラつくので、1ピクセルの中を4か所読んで平均
  "  vec2 o = texOffset * 0.25;",
  "  vec4 c = tileAt(uv + vec2(-o.x, -o.y))",
  "         + tileAt(uv + vec2( o.x, -o.y))",
  "         + tileAt(uv + vec2(-o.x,  o.y))",
  "         + tileAt(uv + vec2( o.x,  o.y));",
  "  gl_FragColor = c * 0.25;",
  "}"
};

// =========================
// RIPPLE MAX COUNT CONTROL (CC#036)
// =========================
// 波紋の種類ごとの同時発生上限（1〜6）。超えると一番古いものが消える
int maxRippleCount = 3;

// =========================
// RIPPLE ALPHA CONTROL (CC#016)
// =========================
float rippleAlpha = 255.0;

// =========================
// BACKGROUND COLOR
// =========================
color bgColor = color(0);

// =========================
// GLOBAL SCREEN
// =========================
int OUT_W;
int OUT_H;
int QUAD_W;
int QUAD_H;

// =========================
// GRID PRESETS（1象限あたりのセル数）
// =========================
// ★2026-11-18 マスを大きく：1象限の「短い辺」を何マスに分けるかで決める
//   縦長でも横長でも、外部モニターがどんな解像度でも、画面に対するマスの大きさが同じになる
//   （横長 2304x1440 の時と同じ比率。短い辺を 5 / 10 / 15 / 20 / 30 / 40 マス）
//   1080x1920 なら 1マス 約108 / 54 / 36 / 27 / 18 / 13.5 px
//   ★もっと大きくしたい時は数を小さく（例：5 → 3 で約180px）
class GridPreset {
  String label;
  int shortCount; // 1象限の短い辺のマス数

  GridPreset(String label, int shortCount) {
    this.label = label;
    this.shortCount = shortCount;
  }
}

GridPreset[] presets = {
  new GridPreset("短辺5",  5),   // pad4  一番大きい
  new GridPreset("短辺10", 10),  // pad5
  new GridPreset("短辺15", 15),  // pad6
  new GridPreset("短辺20", 20),  // pad12
  new GridPreset("短辺30", 30),  // pad13
  new GridPreset("短辺40", 40)   // pad14 一番細かい
};

int presetIndex = 1; // ★起動時は 短辺10（1080x1920 で約54px）
int gridCols = 10;
int gridRows = 18;
float cellW = 54;
float cellH = 54;

// =========================
// MIDI
// =========================
MidiDevice inputDevice;
Transmitter transmitter;

MidiDevice lcInputDevice;
Transmitter lcTransmitter;

float midiY = 0.0;   // nanoPAD X-Yパッド Y（波紋の太さ・アクセント量・入れ替え量に加算）
Integer learnedXCC = null;
Integer learnedYCC = null;

float[] lcCC = new float[128];
boolean[] lcCCReceived = new boolean[128]; // ★そのCCが一度でも実際に受信されたか
boolean[] lcButtonState = new boolean[128];
boolean[] lcButtonTrig = new boolean[128];

class MidiEventItem {
  int source;
  int command;
  int channel;
  int data1;
  int data2;

  MidiEventItem(int source, int command, int channel, int data1, int data2) {
    this.source = source;
    this.command = command;
    this.channel = channel;
    this.data1 = data1;
    this.data2 = data2;
  }
}

ArrayList<MidiEventItem> midiQueue = new ArrayList<MidiEventItem>();

// =========================
// VISUAL PARAMS
// =========================
float lcOverlayThicknessMul = 1.0;    // 波紋の帯の太さ倍率（CC#018）
float lcOverlaySpeedMul = 1.0;        // 波紋スピード倍率（CC#020）

float lcMainPlaybackSpeed = 1.0;
float lcLargeTileProb = 0.45; // 固定値

// =========================
// ★TILE FILTER (CC#009)
// =========================
// フェーダーを6等分。下から順に
int tileFilter = 0;
int tileFilterPrev = -1;
final String[] TILE_FILTER_NAMES = { "なし", "モノクロ", "虹色", "色相回転", "ポップアート", "反転" };
PShader tileFilterShader;
// 虹色・色相回転・ポップアートの速さ／段数は mp4 と同じ値（MOVIE_RAINBOW_SPEED / MOVIE_HUE_SPEED / MOVIE_POSTER_LEVELS）

final String[] TILE_FILTER_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision highp float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform int filterMode;",
  "uniform float posterLevels;",
  "uniform float rainbowShift;",
  "uniform float hueShift;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "vec3 hue2rgb(float h) {",
  "  return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);",
  "}",
  "vec3 rgb2hsv(vec3 c) {",
  "  vec4 K = vec4(0.0, -1.0/3.0, 2.0/3.0, -1.0);",
  "  vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));",
  "  vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));",
  "  float d = q.x - min(q.w, q.y);",
  "  return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);",
  "}",
  "vec3 hsv2rgb(vec3 c) {",
  "  return c.z * mix(vec3(1.0), hue2rgb(c.x), c.y);",
  "}",
  "",
  "void main() {",
  "  vec4 c = texture2D(texture, vertTexCoord.st);",
  "  vec3 orig = c.rgb;",
  "  vec3 col = orig;",
  "  if (filterMode == 1) {",
  "    col = vec3(dot(orig, vec3(0.299, 0.587, 0.114)));",
  "  } else if (filterMode == 2) {",
  "    float g = dot(orig, vec3(0.299, 0.587, 0.114));",
  "    col = hue2rgb(fract(g * 0.85 + rainbowShift)) * (0.35 + 0.65 * g);",
  "  } else if (filterMode == 3) {",
  "    vec3 h = rgb2hsv(orig);",
  "    h.x = fract(h.x + hueShift);",
  "    h.y = min(1.0, h.y * 1.6 + 0.15);",
  "    col = hsv2rgb(h);",
  "  } else if (filterMode == 4) {",
  "    vec3 h = rgb2hsv(orig);",
  "    h.x = floor(h.x * 6.0 + 0.5) / 6.0;",
  "    h.y = 1.0;",
  "    h.z = max(0.25, floor(h.z * posterLevels + 0.5) / posterLevels);",
  "    col = hsv2rgb(h);",
  "  } else if (filterMode == 5) {",
  "    col = 1.0 - orig;",
  "  }",
  "  gl_FragColor = vec4(col, c.a);",
  "}"
};

// =========================
// NEON GLOW SHADER (CC#008)
// =========================
// 0=発光なし / 127=強い発光
float glowAmount = 0.0;
PShader glowShader;
PGraphics orbBuffer; // ★オーブだけを描画する専用バッファ（ここだけにグローをかける）
PGraphics orbFrontBuffer; // ★奥行き：動画より手前にいるオーブ（動画の後に重ねる）

// =========================
// ★背景の無数の星（CC#010 を 0 にした時）
// =========================
final int GALAXY_FIELD_COUNT = 1500;    // ★星の数（多いほど密に）
final int STAR_MIN_PX = 2;              // ★一番小さい星の大きさ（px・四角）
final int STAR_MAX_PX = 6;              // ★一番大きい星の大きさ（px・四角）
final float GALAXY_ROT_SPEED = 0.004;   // ★回る速さ（ラジアン/秒）。0 で止まる。0.004 で約26分で1回転
final float GALAXY_SHOW_BELOW = 0.25;   // ★CC#010 がこれより下で出てくる（0〜1）
final int GALAXY_TWINKLE_COUNT = 30;    // ★またたく星の数
final float GALAXY_TWINKLE_DEPTH = 0.2;  // ★またたきの強さ（0 = またたかない / 1 = 完全に消える）
final float STAR_GRAY = 110;            // ★一番グレーになった時の明るさ（0 = 黒 / 255 = 白のまま）
final float STAR_COLOR_PERIOD_MIN = 6;  // ★白 ⇔ グレーを1往復する時間（秒）の短い方
final float STAR_COLOR_PERIOD_MAX = 14; // ★長い方
float[] sX, sY, sSize, sBright, sSpeed, sPhase;
boolean galaxyReady = false;
float galaxyAmount = 0;   // 今の濃さ（なめらかに追いかける）
float galaxyAngle = 0;
float[] twX, twY, twSpeed, twPhase, twSize;

// ★オーブの奥行き（手前⇔奥を行き来する）
final boolean ORB_DEPTH = true;          // false = 従来どおり全部動画の後ろ
final float ORB_DEPTH_SPEED = 0.25;      // ★行き来の速さ（1秒あたりの角度ラジアン。0.25 で約25秒で1往復）
final float ORB_DEPTH_SCALE_FAR = 0.55;  // ★一番奥の大きさ
final float ORB_DEPTH_SCALE_NEAR = 1.45; // ★一番手前の大きさ
final float ORB_DEPTH_ALPHA_FAR = 0.55;  // ★一番奥の濃さ
final float ORB_DEPTH_FADE = 0.12;       // ★動画を通り抜ける時の入れ替わりの幅（大きいほどゆっくり）

// ★オーブをカレイドスコープの影響から外すか（LC_BTN_16 / O キーで切り替え）
boolean orbsExcludeKaleido = false;

// ★シェーダーのソースコードを直接埋め込み。setup()内で実行時に
//   data/glow.glsl として自動生成するため、外部ファイルを手で
//   用意する必要はない。
final String[] GLOW_SHADER_SOURCE = {
  "#ifdef GL_ES",
  "precision mediump float;",
  "precision mediump int;",
  "#endif",
  "",
  "#define PROCESSING_TEXTURE_SHADER",
  "",
  "uniform sampler2D texture;",
  "uniform vec2 texOffset;",
  "uniform float glowStrength;",
  "uniform float threshold;",
  "",
  "varying vec4 vertTexCoord;",
  "",
  "void main() {",
  "  vec4 baseColor = texture2D(texture, vertTexCoord.st);",
  "",
  "  vec4 bloom = vec4(0.0);",
  "  float count = 0.0;",
  "",
  "  for (int x = -2; x <= 2; x++) {",
  "    for (int y = -2; y <= 2; y++) {",
  "      vec2 offset = vec2(float(x), float(y)) * texOffset * 3.0;",
  "      vec4 c = texture2D(texture, vertTexCoord.st + offset);",
  "      float brightness = max(c.r, max(c.g, c.b));",
  "      if (brightness > threshold) {",
  "        bloom += c;",
  "      }",
  "      count += 1.0;",
  "    }",
  "  }",
  "  bloom /= count;",
  "",
  "  vec3 finalColor = baseColor.rgb + bloom.rgb * glowStrength * 4.5;",
  "  gl_FragColor = vec4(finalColor, baseColor.a);",
  "}"
};

float mainImageAlpha = 255.0;

int dotDisplayCount = 1;
float dotLayerAlpha = 255.0;
float dotOrbitSpeed = 1.0;

// ★Dot画像の自転（その場でゆっくり回る）
//   1秒あたりの回転角度（度）。6 = 1分で1回転 / 3 でもっとゆっくり / 0 で停止
final float DOT_SPIN_DEG_PER_SEC = 6.0;
float dotSizeMul = 1.0;
float orbLinearAmount = 0.0;   // ★CC#027で制御
float orbRegularAmount = 0.0;  // ★CC#028で制御

int orbBlendMode = BLEND;
float orbSingleSizeBoost = 1.0;
float orbOriginalMix = 0.0;

int lastPrintedBPM = -999;

// =========================
// BURST
// =========================
int lastKnob9Raw = -1;
float knob9Burst = 0.0;
int lastKnob9MoveMillis = -999999;
int knob9RushFrames = 0;
float knob9RushReplaceMul = 1.0;
int knob9ColorStepCounter = 0;
int knob9ColorChangeEvery = 2;

int lastKnob10Raw = -1;
int knob10RushFrames = 0;
float knob10RushReplaceMul = 1.0;
String knob10CurrentRushColor = "RED";
String[] knob10RushPalette = { "RED", "OR", "GRAY", "BLUE", "PINK", "GREEN" };
int knob10RushIndex = 0;

final int KNOB_BURST_HOLD_MS = 420;
final float KNOB_BURST_DECAY = 0.965;
final float KNOB_MAX_SPEED = 42.0;
final float KNOB_MIN_DELTA = 0.002;
final int KNOB_REPLACE_BURST_MAX = 180;

// ★CC#021 / CC#022 の余韻
//   ノブを止めた後も、入れ替えがだんだん少なく・ゆっくりになりながら続いて消える
final float KNOB_AFTERGLOW_SEC = 2.5;     // ★余韻の長さ（秒）。0 で従来どおりスパッと止まる
final float KNOB_AFTERGLOW_CURVE = 2.0;   // ★減り方（大きいほど最初に早く減って、長く薄く残る）
float knob9Tail = 0.0, knob10Tail = 0.0;  // 1 → 0 で余韻が消える
int knob9LastAmount = 0, knob10LastAmount = 0;

// =========================
// IMAGES
// =========================
// ★オーブ画像（data/Orb/ の Dot_001〜054.png と Flower_01〜49.png）
final int ORB_DOT_COUNT = 54;
final int ORB_FLOWER_COUNT = 49;
PImage[] dotImgs = new PImage[ORB_DOT_COUNT];
// ★オーブ画像は起動時にこの大きさ（長い辺 px）まで縮める。一番大きく描く時（CC#015 最大）でも約 510px なので見た目は変わらない
final int ORB_MAX_SIDE = 512;
int orbPrepIndex = 0;
float orbCompositeAlpha = 255; // ★オーブ全体にまとめてかける透明度（CC#011）
PImage[] flowerImgs = new PImage[ORB_FLOWER_COUNT];

// ★CC#019 オーブの種類：0 = Dot だけ / 1 = Flower だけ / その間 = その割合で Mix
float orbFlowerMix = 0.0;        // 今の値（なめらかに追いかける）
int orbTypeStep = 0;             // ★CC#016 の段（0〜ORB_TYPE_STEPS-1）
int orbTypeStepPrev = -1;
final float ORB_TYPE_FADE = 0.08; // ★Dot⇔Flower が入れ替わる時のクロスフェードの幅（大きいほどゆっくり重なって変わる）
String[] colorGroups = { "BLUE", "GRAY", "GREEN", "OR", "PINK", "RED" };
String currentColor = "BLUE";

// ★色の自動切り替え
final boolean AUTO_COLOR_ADVANCE = true;
HashMap<String, Boolean> colorExhausted = new HashMap<String, Boolean>();
String lastBaseColor = "";
String accentColor = "PINK";

HashMap<String, Integer> groupIndex60 = new HashMap<String, Integer>();
HashMap<String, Integer> groupIndex120 = new HashMap<String, Integer>();
// ★CAP タイルはすべてアトラス1枚から描く（CapAtlas タブ）
CapAtlas capAtlas;
final String CAP_ATLAS_FILE  = "Atlas/mosaic_atlas.png";  // ★data/Atlas/ の中
final String CAP_COLORS_FILE = "Atlas/mosaic_colors.png";

// ★起動時の読み込みは setup() でまとめてやらず、裏で読みながら少しずつ進める
//   （setup() が5秒を超えると "Waited 5000ms for ..." のエラーが出るため）
boolean appReady = false;
int loadStage = 0;
PImage atlasReq, colorsReq;

// =========================
// BPM
// =========================
int BPM = 100;
int beatInterval = 60000 / BPM;
int lastBeatMillis = 0;
int replacePerBeat = 8;

// CC#045用オフスクリーンバッファ（4象限とも中身は同じなので1枚を使い回す）
PGraphics cc045_buffer = null;

// =========================
// Pad13Ripple（物理Pad7）複数管理・各象限中心発動
// =========================
ArrayList<Object> pad13Ripples = new ArrayList<Object>();

// =========================
// Pad14Ripple（物理Pad8）複数管理・全画面中心発動
// =========================
ArrayList<Object> pad14Ripples = new ArrayList<Object>();

// =========================
// Pad15Ripple（物理Pad15）複数管理・各象限中心発動・ハイライト
// =========================
ArrayList<Object> pad15Ripples = new ArrayList<Object>();

// =========================
// Pad16Ripple（物理Pad16）複数管理・全画面中心発動・ハイライト
// =========================
ArrayList<Object> pad16Ripples = new ArrayList<Object>();

// =====================================================
// HELPERS
// =====================================================
float knobFast(float v) {
  v = constrain(v, 0, 1);
  return pow(v, 0.42);
}

float knobSuperSlow(float v) {
  v = constrain(v, 0, 1);
  return pow(v, 1.9);
}

color groupToDisplayColor(String group) {
  if (group == null) return color(255);
  if (group.equals("BLUE"))  return color(80, 170, 255);
  if (group.equals("GRAY"))  return color(235, 235, 235);
  if (group.equals("GREEN")) return color(70, 255, 150);
  if (group.equals("OR"))    return color(255, 165, 60);
  if (group.equals("PINK"))  return color(255, 80, 210);
  if (group.equals("RED"))   return color(255, 75, 75);
  return color(255);
}

color orbEffectTintForIndex(int idx) {
  if (idx % 3 == 0) return groupToDisplayColor(accentColor);
  if (idx % 3 == 1) return groupToDisplayColor(currentColor);
  return lerpColor(groupToDisplayColor(accentColor), groupToDisplayColor(currentColor), 0.5);
}

color orbSingleTintForIndex(int idx, float originalMix) {
  color fx = orbEffectTintForIndex(idx);
  return lerpColor(fx, color(255), constrain(originalMix, 0, 1));
}

// =====================================================
// GEOMETRY CORRECTION FUNCTION (CC#025)
// =====================================================
float applyGeometryCorrection(float value, float gridSpacing, float correctionAmount) {
  if (correctionAmount <= 0.001) return value;
  
  // グリッドへの吸着量を計算
  float gridPos = round(value / gridSpacing) * gridSpacing;
  
  // 補正量に応じて元の値とグリッド位置を補間
  return lerp(value, gridPos, correctionAmount);
}

// =====================================================
// CIRCULAR FIBONACCI MOTION FUNCTION (CC#026)
// =====================================================
PVector applyCircularFibonacciMotion(float baseX, float baseY, int idx, float time, float strength) {
  if (strength <= 0.001) {
    return new PVector(baseX, baseY);
  }
  
  float orbCount = dotDisplayCount;
  if (orbCount <= 0) orbCount = 1;
  
  // フィボナッチ位相計算：黄金角を使用して螺旋配置を自然に生成
  float fibPhase = idx * GOLDEN_ANGLE;
  
  // 時間に基づいた回転（全体が時計回り）
  float globalRotation = time * 0.35 * strength;
  
  // インデックスごとに微妙に異なる回転速度（各粒子が独立して回転）
  float individualRotation = time * (0.22 + (idx * 0.018) % 0.15) * strength;
  
  // 円運動のベース半径（インデックスに応じて少しずつ異なる）
  float baseRadius = (width * 0.25) * (0.7 + sin(fibPhase * 0.5) * 0.3);
  
  // フィボナッチ螺旋に基づいた半径の変化（時間とともに拡大収縮）
  float radiusPulse = baseRadius * (0.9 + sin(time * 0.15 + fibPhase) * 0.15);
  
  // 円運動成分の計算
  float circularPhase = globalRotation + fibPhase + individualRotation;
  float circularX = cos(circularPhase) * radiusPulse;
  float circularY = sin(circularPhase * 1.3) * radiusPulse * 0.85;
  
  // フィボナッチ的な層状の動き（放出感）
  float layerPhase = idx * 0.42 + time * 0.12;
  float layerDistance = (sin(layerPhase) * 0.5 + 0.5) * width * 0.08;
  
  // 全体の中心位置と円運動成分を組み合わせ
  float finalX = baseX + circularX + (cos(layerPhase) * layerDistance);
  float finalY = baseY + circularY + (sin(layerPhase) * layerDistance);
  
  return new PVector(finalX, finalY);
}

// =====================================================
// NEON BLUE HIGHLIGHT FUNCTION
// =====================================================
void applyNeonBlueHighlight() {
  if (!neonBlueHighlight) return;

  pushStyle();
  blendMode(ADD);

  // 基本的なうっすらとした青発光を全画面に
  fill(45, 120, 200, 20);
  noStroke();
  rect(0, 0, width, height);

  // 中心付近に軽い青グロー
  float centerX = width * 0.5;
  float centerY = height * 0.5;
  float glowRadius = sqrt(width * width + height * height) * 0.35;

  // グラデーション的なグロー効果（複数レイヤー）
  for (int i = 0; i < 3; i++) {
    float alpha = 15 - (i * 5);
    float radius = glowRadius - (i * glowRadius * 0.15);
    fill(60, 140, 220, alpha);
    ellipse(centerX, centerY, radius * 2, radius * 2);
  }

  // コーナー方向へのエッジライト
  float edgeAlpha = 12;
  fill(40, 110, 190, edgeAlpha);
  rect(0, 0, width * 0.15, height * 0.15);
  rect(width * 0.85, 0, width * 0.15, height * 0.15);
  rect(0, height * 0.85, width * 0.15, height * 0.15);
  rect(width * 0.85, height * 0.85, width * 0.15, height * 0.15);

  blendMode(BLEND);
  popStyle();
}

// =====================================================
// ★CC#033 カレイド中心点の直線移動
// =====================================================
void handleKaleidoDrift(int val) {
  if (val <= 0) {
    // 0 で真ん中へ戻る
    kaleidoDriftSpeed = 0;
    kaleidoDriftReturning = true;
    return;
  }
  kaleidoDriftReturning = false;
  kaleidoDriftSpeed = pow(val / 127.0, 1.5) * KALEIDO_DRIFT_MAX_SPEED;

  // 回したのを感知するたびに、ランダムな方向へ（短すぎる間隔では変えない）
  if (frameCount - kaleidoDriftLastTurnFrame >= KALEIDO_DRIFT_MIN_FRAMES) {
    float a = random(TWO_PI);
    kaleidoDriftDirX = cos(a);
    kaleidoDriftDirY = sin(a);
    kaleidoDriftLastTurnFrame = frameCount;
  }
}

void updateKaleidoDrift() {
  if (kaleidoDriftReturning) {
    // なめらかに真ん中へ
    kaleidoDriftX = lerp(kaleidoDriftX, 0, 0.06);
    kaleidoDriftY = lerp(kaleidoDriftY, 0, 0.06);
    if (abs(kaleidoDriftX) < 0.0005 && abs(kaleidoDriftY) < 0.0005) {
      kaleidoDriftX = 0;
      kaleidoDriftY = 0;
      kaleidoDriftReturning = false;
    }
    return;
  }

  if (kaleidoDriftSpeed <= 0) return;

  kaleidoDriftX += kaleidoDriftDirX * kaleidoDriftSpeed;
  kaleidoDriftY += kaleidoDriftDirY * kaleidoDriftSpeed;

  // 画面の端（真ん中から KALEIDO_DRIFT_LIMIT 離れた所）で跳ね返る
  float aspect = (float)width / (float)height;
  float limX = KALEIDO_DRIFT_LIMIT * aspect;
  float limY = KALEIDO_DRIFT_LIMIT;
  if (kaleidoDriftX > limX)  { kaleidoDriftX = limX;  kaleidoDriftDirX = -abs(kaleidoDriftDirX); }
  if (kaleidoDriftX < -limX) { kaleidoDriftX = -limX; kaleidoDriftDirX =  abs(kaleidoDriftDirX); }
  if (kaleidoDriftY > limY)  { kaleidoDriftY = limY;  kaleidoDriftDirY = -abs(kaleidoDriftDirY); }
  if (kaleidoDriftY < -limY) { kaleidoDriftY = -limY; kaleidoDriftDirY =  abs(kaleidoDriftDirY); }
}

// =====================================================
// KALEIDOSCOPE FUNCTION (CC#023)
// =====================================================
// 描画し終わった画面全体を、中心を軸に分割数ぶん鏡で折り返す
// ★確認用：D キーで切り替え（0=通常 / 1=カレイド後のオーブだけ / 2=カレイド前のオーブだけ）
int debugOrbView = 0;

boolean kaleidoActive() {
  return kaleidoSegments >= KALEIDO_MIN_SEGMENTS && kaleidoShader != null;
}

void applyKaleidoscope() {
  if (!kaleidoActive()) {
    applyScreenRotation(); // ★カレイド OFF の時は CC#024 で画面全体を回す
    return;
  }

  // ★CC#032 マス目の数（あとで縮めて並べるので、その時に丸く見えるよう縦横比を合わせておく）
  int[] gr = KALEIDO_CENTER_GRIDS[kaleidoGridIndex];
  float cellAspect = ((float)width / (float)height) * gr[1] / (float)gr[0];

  kaleidoShader.set("segments", (float)kaleidoSegments);
  kaleidoShader.set("aspect", cellAspect);
  kaleidoShader.set("rotation", kaleidoRotation);

  // ★CC#025 中心点（画面の真ん中から、半径 kaleidoCenterRadius の円の上）
  float aspect = (float)width / (float)height;
  float cx = 0.5 + (cos(kaleidoCenterAngle) * kaleidoCenterRadius + kaleidoDriftX) / aspect;
  float cy = 0.5 + (sin(kaleidoCenterAngle) * kaleidoCenterRadius + kaleidoDriftY);
  kaleidoShader.set("center", cx, cy);

  filter(kaleidoShader);

  // ★CC#032 中心点を増やす：カレイドをかけ終わった画面を縮めてマス目に並べる（2段階に分けた）
  boolean useTile = (gr[0] * gr[1] > 1) && kaleidoTileShader != null;
  if (useTile) {
    kaleidoTileShader.set("grid", (float)gr[0], (float)gr[1]);
    filter(kaleidoTileShader);
  }

  // ★オーブもカレイドにかける時は、オーブだけのバッファにも同じ処理をかけて、あとで上に重ねる
  // ★オーブが出ていない時は、オーブのバッファにはかけない（軽量化）
  boolean orbsShown = dotDisplayCount > 0 && dotLayerAlpha > 0.01;
  if (!orbsExcludeKaleido && debugOrbView != 2 && (orbsShown || debugOrbView > 0)) {
    orbFrontBuffer.beginDraw();
    orbFrontBuffer.filter(kaleidoShader);
    orbFrontBuffer.endDraw();
    orbBuffer.beginDraw();
    orbBuffer.filter(kaleidoShader);
    // ★オーブのバッファにはマス目のシェーダーをかけない（透明のあるバッファだと中身が消えるため）
    //   並べるのは drawOrbBufferTiled() で image() を使って行う
    orbBuffer.endDraw();
  }
}

// ★CC#024 カレイド OFF の時の画面回転
//   中心はカレイドと同じ（CC#025 円運動 / CC#033 直線移動で動く）
//   オーブも一緒に回る（O キー / LC_BTN_16 でオーブを外している時はオーブは回らない）
void applyScreenRotation() {
  if (rotateShader == null) return;
  float r = kaleidoRotation % TWO_PI;
  if (abs(r) < 0.0001 || abs(r - TWO_PI) < 0.0001) return; // 回っていない時は何もしない

  float aspect = (float)width / (float)height;
  float cx = 0.5 + (cos(kaleidoCenterAngle) * kaleidoCenterRadius + kaleidoDriftX) / aspect;
  float cy = 0.5 + (sin(kaleidoCenterAngle) * kaleidoCenterRadius + kaleidoDriftY);
  rotateShader.set("rotation", r);
  rotateShader.set("aspect", aspect);
  rotateShader.set("center", cx, cy);
  filter(rotateShader);
  // ★奥行き：手前のオーブも画面と一緒に回す（オーブを外している時は回さない）
  if (ORB_DEPTH && !orbsExcludeKaleido && dotDisplayCount > 0 && dotLayerAlpha > 0.01) { // ★オーブが出ている時だけ
    orbFrontBuffer.beginDraw();
    orbFrontBuffer.filter(rotateShader);
    orbFrontBuffer.endDraw();
  }
}

// ★CC#032 カレイドをかけたオーブを、画面と同じマス目に鏡写しで並べて描く
void drawOrbBufferTiled() {
  drawOrbBufferTiled(orbBuffer);
}

void drawOrbBufferTiled(PGraphics ob) {
  int[] gr = KALEIDO_CENTER_GRIDS[kaleidoGridIndex];
  boolean tile = kaleidoActive() && !orbsExcludeKaleido && debugOrbView != 2 && gr[0] * gr[1] > 1;
  if (!tile) {
    drawOrbLayer(ob, 0, 0, width, height);
    return;
  }
  float cw = width / (float)gr[0];
  float ch = height / (float)gr[1];
  pushMatrix();
  for (int j = 0; j < gr[1]; j++) {
    for (int i = 0; i < gr[0]; i++) {
      boolean flipX = (i % 2 == 1);
      boolean flipY = (j % 2 == 1);
      pushMatrix();
      translate(i * cw + (flipX ? cw : 0), j * ch + (flipY ? ch : 0));
      scale(flipX ? -1 : 1, flipY ? -1 : 1);
      drawOrbLayer(ob, 0, 0, cw, ch);
      popMatrix();
    }
  }
  popMatrix();
}

// =====================================================
// TILE
// =====================================================
// 座標は左上象限(0〜QUAD_W, 0〜QUAD_H)のローカル座標。
// drawSymmetry4Way()で4回反転描画されて全画面になる。
class Tile {
  int gx, gy;
  int span;
  int img;       // ★アトラスの番号（-1 = なし）
  String colorGroup;
  float z3 = 0, v3 = 0; // ★PLX_3D せり出し（手前へ出た量と速さ）

  Tile(int gx, int gy, int span, int img, String colorGroup) {
    this.gx = gx;
    this.gy = gy;
    this.span = span;
    this.img = img;
    this.colorGroup = colorGroup;
  }

  float areaCells() {
    return span * span;
  }

  float centerXLocal() {
    return (gx + span * 0.5) * cellW;
  }

  float centerYLocal() {
    return (gy + span * 0.5) * cellH;
  }

  // ★2026-11-20 マスの端を整数のピクセルにそろえる（隣のマスと重ならず、すき間もできない）
  //   前は floor / ceil で1px 重なっていたので、CC#010 で薄くすると重なりが筋に見えていた
  float px() { return round(gx * cellW); }
  float py() { return round(gy * cellH); }
  float pw() { return round((gx + span) * cellW) - px(); }
  float ph() { return round((gy + span) * cellH) - py(); }
  // ★描画は drawTileLayers() でまとめて行う
}

ArrayList<Tile> tiles = new ArrayList<Tile>();
boolean[][] occupied;

// =====================================================
// 波紋の共通仕様（Pad13〜16Rippleクラス共通）
//  ・色：叩くたびに BLUE/GREEN/OR/PINK/RED からランダム（GRAYは出ない）
//  ・リングの帯が通過している間だけ、その色のタイル画像を上に重ねる
//    （元のタイルは置き換えない。通り過ぎると元に戻る）
//  ・帯の太さ：ベロシティでセル1.2〜3.0個分 + X-YパッドY + CC#017倍率
//  ・スピード：18px/フレーム × CC#020倍率（発生した瞬間の値で固定）
//  ・透明度：CC#016
// =====================================================

// =====================================================
// PAD13 RIPPLE CLASS（物理Pad7：各象限中心発動・非ハイライト）
// =====================================================
class Pad13Ripple {
  boolean active = false;
  float radius = 0;
  float speed = 18;
  float bandThickness = 42;
  float maxRadius = 0;
  String targetGroup = "BLUE";
  HashMap<Tile, Integer> overlayImages = new HashMap<Tile, Integer>();

  void start(int velocity) {
    active = true;
    radius = 0;
    overlayImages.clear();

    targetGroup = randomStrongGroup();

    // 各象限ローカル中心基準（verticalAspectMode時は縦横比シミュレーション適用）
    float cx = QUAD_W * vaScaleX() * 0.5;
    float cy = QUAD_H * vaScaleY() * 0.5;
    maxRadius = dist(0, 0, cx, cy) + max(cellW, cellH) * 4.0;

    speed = 18.0 * lcOverlaySpeedMul;

    bandThickness =
      (
        map(velocity, 1, 127, max(cellW, cellH) * 1.2, max(cellW, cellH) * 3.0)
        + map(midiY, 0, 1, 0, max(cellW, cellH) * 1.5)
      ) * lcOverlayThicknessMul;
  }

  void update() {
    if (!active) return;
    radius += speed;

    for (int i = 0; i < tiles.size(); i++) {
      Tile t = tiles.get(i);
      if (overlayImages.containsKey(t)) continue;
      if (affects(t)) {
        int img = (t.span == 1) ? getNextImage60(targetGroup) : getNextImage120(targetGroup);
        if (img >= 0) overlayImages.put(t, img);
      }
    }

    if (radius > maxRadius + bandThickness * 1.5) {
      active = false;
      overlayImages.clear();
    }
  }

  boolean affects(Tile t) {
    if (!active) return false;
    // 各象限ローカル中心基準（verticalAspectMode時は縦横比シミュレーション適用）
    float cx = QUAD_W * vaScaleX() * 0.5;
    float cy = QUAD_H * vaScaleY() * 0.5;
    float d = dist(t.centerXLocal() * vaScaleX(), t.centerYLocal() * vaScaleY(), cx, cy);
    float tileSlack = max(cellW, cellH) * t.span * 0.85;
    return abs(d - radius) <= bandThickness * 0.5 + tileSlack;
  }

  // ★このタイルに重ねるアトラス番号（重ねない時は -1）
  int overlayFor(Tile t) {
    if (!active || !affects(t)) return -1;
    Integer o = overlayImages.get(t);
    return (o == null) ? -1 : o;
  }
}

// =====================================================
// PAD14 RIPPLE CLASS（物理Pad8：全画面中心発動・非ハイライト）
// =====================================================
class Pad14Ripple {
  boolean active = false;
  float radius = 0;
  float speed = 18;
  float bandThickness = 42;
  float maxRadius = 0;
  String targetGroup = "BLUE";
  HashMap<Tile, Integer> overlayImages = new HashMap<Tile, Integer>();

  void start(int velocity) {
    active = true;
    radius = 0;
    overlayImages.clear();

    targetGroup = randomStrongGroup();

    // 全画面中心基準（verticalAspectMode時は仮想キャンバスサイズを使用）
    float cx = vaCanvasW() * 0.5;
    float cy = vaCanvasH() * 0.5;
    maxRadius = dist(0, 0, cx, cy) + max(cellW, cellH) * 4.0;

    speed = 18.0 * lcOverlaySpeedMul;

    bandThickness =
      (
        map(velocity, 1, 127, max(cellW, cellH) * 1.2, max(cellW, cellH) * 3.0)
        + map(midiY, 0, 1, 0, max(cellW, cellH) * 1.5)
      ) * lcOverlayThicknessMul;
  }

  void update() {
    if (!active) return;
    radius += speed;

    for (int i = 0; i < tiles.size(); i++) {
      Tile t = tiles.get(i);
      if (overlayImages.containsKey(t)) continue;
      if (affects(t)) {
        int img = (t.span == 1) ? getNextImage60(targetGroup) : getNextImage120(targetGroup);
        if (img >= 0) overlayImages.put(t, img);
      }
    }

    if (radius > maxRadius + bandThickness * 1.5) {
      active = false;
      overlayImages.clear();
    }
  }

  float getScreenDistance(Tile t) {
    // ★タイルのローカル座標を縦横比シミュレーション用にスケーリング
    //   （verticalAspectMode=false時はvaScaleX/Y=1.0で元の挙動と完全に一致）
    float tx = t.centerXLocal() * vaScaleX();
    float ty = t.centerYLocal() * vaScaleY();

    // 全画面中心基準（verticalAspectMode時は仮想キャンバスサイズを使用）
    float refW = vaCanvasW();
    float refH = vaCanvasH();

    float x1 = tx;
    float y1 = ty;

    float x2 = refW - tx;
    float y2 = ty;

    float x3 = tx;
    float y3 = refH - ty;

    float x4 = refW - tx;
    float y4 = refH - ty;

    float cx = refW * 0.5;
    float cy = refH * 0.5;

    float d1 = dist(x1, y1, cx, cy);
    float d2 = dist(x2, y2, cx, cy);
    float d3 = dist(x3, y3, cx, cy);
    float d4 = dist(x4, y4, cx, cy);

    return min(min(d1, d2), min(d3, d4));
  }

  boolean affects(Tile t) {
    if (!active) return false;
    float d = getScreenDistance(t);
    float tileSlack = max(cellW, cellH) * t.span * 0.85;
    return abs(d - radius) <= bandThickness * 0.5 + tileSlack;
  }

  // ★このタイルに重ねるアトラス番号（重ねない時は -1）
  int overlayFor(Tile t) {
    if (!active || !affects(t)) return -1;
    Integer o = overlayImages.get(t);
    return (o == null) ? -1 : o;
  }
}

// =====================================================
// PAD15 RIPPLE CLASS（物理Pad15：各象限中心発動・ハイライト）
// =====================================================
class Pad15Ripple {
  boolean active = false;
  float radius = 0;
  float speed = 18;
  float bandThickness = 42;
  float maxRadius = 0;
  String targetGroup = "BLUE";
  HashMap<Tile, Integer> overlayImages = new HashMap<Tile, Integer>();

  void start(int velocity) {
    active = true;
    radius = 0;
    overlayImages.clear();

    targetGroup = randomStrongGroup();

    // 各象限ローカル中心基準（verticalAspectMode時は縦横比シミュレーション適用）
    float cx = QUAD_W * vaScaleX() * 0.5;
    float cy = QUAD_H * vaScaleY() * 0.5;
    maxRadius = dist(0, 0, cx, cy) + max(cellW, cellH) * 4.0;

    speed = 18.0 * lcOverlaySpeedMul;

    bandThickness =
      (
        map(velocity, 1, 127, max(cellW, cellH) * 1.2, max(cellW, cellH) * 3.0)
        + map(midiY, 0, 1, 0, max(cellW, cellH) * 1.5)
      ) * lcOverlayThicknessMul;
  }

  void update() {
    if (!active) return;
    radius += speed;

    for (int i = 0; i < tiles.size(); i++) {
      Tile t = tiles.get(i);
      if (overlayImages.containsKey(t)) continue;
      if (affects(t)) {
        int img = (t.span == 1) ? getNextImage60(targetGroup) : getNextImage120(targetGroup);
        if (img >= 0) overlayImages.put(t, img);
      }
    }

    if (radius > maxRadius + bandThickness * 1.5) {
      active = false;
      overlayImages.clear();
    }
  }

  boolean affects(Tile t) {
    if (!active) return false;
    // 各象限ローカル中心基準（verticalAspectMode時は縦横比シミュレーション適用）
    float cx = QUAD_W * vaScaleX() * 0.5;
    float cy = QUAD_H * vaScaleY() * 0.5;
    float d = dist(t.centerXLocal() * vaScaleX(), t.centerYLocal() * vaScaleY(), cx, cy);
    float tileSlack = max(cellW, cellH) * t.span * 0.85;
    return abs(d - radius) <= bandThickness * 0.5 + tileSlack;
  }

  // ★このタイルに重ねるアトラス番号（重ねない時は -1）
  int overlayFor(Tile t) {
    if (!active || !affects(t)) return -1;
    Integer o = overlayImages.get(t);
    return (o == null) ? -1 : o;
  }
}

// =====================================================
// PAD16 RIPPLE CLASS（物理Pad16：全画面中心発動・ハイライト）
// =====================================================
class Pad16Ripple {
  boolean active = false;
  float radius = 0;
  float speed = 18;
  float bandThickness = 42;
  float maxRadius = 0;
  String targetGroup = "BLUE";
  HashMap<Tile, Integer> overlayImages = new HashMap<Tile, Integer>();

  void start(int velocity) {
    active = true;
    radius = 0;
    overlayImages.clear();

    targetGroup = randomStrongGroup();

    // 全画面中心基準（verticalAspectMode時は仮想キャンバスサイズを使用）
    float cx = vaCanvasW() * 0.5;
    float cy = vaCanvasH() * 0.5;
    maxRadius = dist(0, 0, cx, cy) + max(cellW, cellH) * 4.0;

    speed = 18.0 * lcOverlaySpeedMul;

    bandThickness =
      (
        map(velocity, 1, 127, max(cellW, cellH) * 1.2, max(cellW, cellH) * 3.0)
        + map(midiY, 0, 1, 0, max(cellW, cellH) * 1.5)
      ) * lcOverlayThicknessMul;
  }

  void update() {
    if (!active) return;
    radius += speed;

    for (int i = 0; i < tiles.size(); i++) {
      Tile t = tiles.get(i);
      if (overlayImages.containsKey(t)) continue;
      if (affects(t)) {
        int img = (t.span == 1) ? getNextImage60(targetGroup) : getNextImage120(targetGroup);
        if (img >= 0) overlayImages.put(t, img);
      }
    }

    if (radius > maxRadius + bandThickness * 1.5) {
      active = false;
      overlayImages.clear();
    }
  }

  float getScreenDistance(Tile t) {
    // ★タイルのローカル座標を縦横比シミュレーション用にスケーリング
    //   （verticalAspectMode=false時はvaScaleX/Y=1.0で元の挙動と完全に一致）
    float tx = t.centerXLocal() * vaScaleX();
    float ty = t.centerYLocal() * vaScaleY();

    // 全画面中心基準（verticalAspectMode時は仮想キャンバスサイズを使用）
    float refW = vaCanvasW();
    float refH = vaCanvasH();

    float x1 = tx;
    float y1 = ty;

    float x2 = refW - tx;
    float y2 = ty;

    float x3 = tx;
    float y3 = refH - ty;

    float x4 = refW - tx;
    float y4 = refH - ty;

    float cx = refW * 0.5;
    float cy = refH * 0.5;

    float d1 = dist(x1, y1, cx, cy);
    float d2 = dist(x2, y2, cx, cy);
    float d3 = dist(x3, y3, cx, cy);
    float d4 = dist(x4, y4, cx, cy);

    return min(min(d1, d2), min(d3, d4));
  }

  boolean affects(Tile t) {
    if (!active) return false;
    float d = getScreenDistance(t);
    float tileSlack = max(cellW, cellH) * t.span * 0.85;
    return abs(d - radius) <= bandThickness * 0.5 + tileSlack;
  }

  // ★このタイルに重ねるアトラス番号（重ねない時は -1）
  int overlayFor(Tile t) {
    if (!active || !affects(t)) return -1;
    Integer o = overlayImages.get(t);
    return (o == null) ? -1 : o;
  }
}


// =====================================================
// SETTINGS / SETUP / DRAW
// =====================================================
void settings() {
  // ★モニターの一覧（番号は Processing の fullScreen() と同じ数え方）
  int target = -1;
  try {
    GraphicsEnvironment ge = GraphicsEnvironment.getLocalGraphicsEnvironment();
    GraphicsDevice mainDev = ge.getDefaultScreenDevice(); // メニューバーのある画面
    GraphicsDevice[] devs = ge.getScreenDevices();
    // ★2026-11-23 外部モニターが2つある時は、PREFER_W x PREFER_H（1920x1080）のモニターを優先する
    int firstExt = -1, preferred = -1;
    for (int i = 0; i < devs.length; i++) {
      Rectangle r = devs[i].getDefaultConfiguration().getBounds();
      boolean isMain = (devs[i] == mainDev);
      println("🖥 [" + (i + 1) + "] " + r.x + "," + r.y + " " + r.width + "x" + r.height
        + (isMain ? "（メイン）" : "（外部）"));
      if (!isMain && firstExt < 0) firstExt = i;
      if (!isMain && preferred < 0 && r.width == PREFER_W && r.height == PREFER_H) preferred = i;
    }
    int pickIdx = -1;
    if (DISPLAY_INDEX >= 1 && DISPLAY_INDEX <= devs.length) pickIdx = DISPLAY_INDEX - 1;
    else pickIdx = (preferred >= 0) ? preferred : firstExt;
    if (pickIdx >= 0) {
      target = pickIdx + 1;
      Rectangle r = devs[pickIdx].getDefaultConfiguration().getBounds();
      targetMonitorX = r.x;   // ★ウィンドウを外部モニターへ動かす時に使う
      targetMonitorY = r.y;
    }
  } catch (Throwable e) {
    println("★モニターの一覧を取れませんでした: " + e);
  }

  if (!USE_EXTERNAL_MONITOR) {
    size(SCREEN_W, SCREEN_H, P2D);
    if (target > 0 && WINDOW_ON_EXTERNAL) println("🖥 " + SCREEN_W + "x" + SCREEN_H + " のウィンドウをモニター " + target + " に出します");
    return;
  }

  if (target < 0) {
    println("★外部モニターが見つかりません（ディスプレイ設定がミラーになっていないか確認）。ウィンドウで出します");
    size(SCREEN_W, SCREEN_H, P2D);
  } else {
    if (EXTERNAL_BORDERLESS) {
      // ★枠のないウィンドウで外部モニターをうめる（場所は placeWindowOnMonitor で最初の数フレームに合わせる）
      try {
        Rectangle r = GraphicsEnvironment.getLocalGraphicsEnvironment().getScreenDevices()[target - 1].getDefaultConfiguration().getBounds();
        println("🖥 モニター " + target + " に枠なしウィンドウ " + r.width + "x" + r.height + " で出します");
        size(r.width, r.height, P2D);
        borderlessExt = true;
        return;
      } catch (Throwable e) {
        println("★枠なしウィンドウにできませんでした。全画面で出します: " + e);
      }
    }
    println("🖥 モニター " + target + " に全画面で出します");
    fullScreen(P2D, target);
  }
}

// ★2026-11-23 ウィンドウ（USE_EXTERNAL_MONITOR = false）を外部モニターの左上に置く
//   P2D は setup() の中で動かしても効かないことがあるので、最初の数フレームで置き直す
int targetMonitorX = Integer.MIN_VALUE, targetMonitorY = 0;
void placeWindowOnMonitor() {
  if (!borderlessExt && (USE_EXTERNAL_MONITOR || !WINDOW_ON_EXTERNAL)) return;
  if (targetMonitorX == Integer.MIN_VALUE) return; // 外部モニターがない
  if (frameCount > 10) return;
  surface.setLocation(targetMonitorX, targetMonitorY);
}

void setup() {
  // ★境界のチカチカ対策3：ミップマップを切る（境界でぼかし具合が飛んで点線になるのを防ぐ）
  hint(DISABLE_TEXTURE_MIPMAPS);

  println("🖥 画面: " + width + "x" + height);

  frameRate(FPS);
  imageMode(CORNER);
  noStroke();
  noCursor();

  // ★Scene1のノート番号だけを登録する。Scene2/3/4固有のノート
  //   （PAD_PITCHES_NOTE2_REF等）は意図的に登録しない＝反応しない(ブランク)
  for (int i = 0; i < PAD_PITCHES_NOTE1.length; i++) {
    pitchToPad.put(PAD_PITCHES_NOTE1[i], i + 1);
  }

  OUT_W = width;
  OUT_H = height;
  QUAD_W = OUT_W / 2;
  QUAD_H = OUT_H / 2;

  // グリッド間隔を画面サイズに対して自動調整
  // 画面の対角線の1/40程度の値を基本とする
  geometryGridSpacing = sqrt(OUT_W * OUT_W + OUT_H * OUT_H) / 40.0;

  // CC#045用バッファ（縦横入れ替えサイズ。4象限で使い回す）
  cc045_buffer = createGraphics(QUAD_H, QUAD_W, P2D);

  // ★オーブ専用バッファ（CC#008グローをオーブだけにかけるため）
  orbBuffer = createGraphics(OUT_W, OUT_H, P2D);
  orbFrontBuffer = createGraphics(OUT_W, OUT_H, P2D);

  // ★CAP タイルのアトラス（jpg 約5,000枚の代わり）は裏で読み込む → updateLoading()
  atlasReq = requestImage(CAP_ATLAS_FILE);
  colorsReq = requestImage(CAP_COLORS_FILE);

  initGroupIndices();
  loadDotImages();
  makeGalaxy();
  updateGridMetrics();
  openNanoPadPadDevice();
  openLCDevice();
  // ★resetTiles() はアトラスを読み終わってから（updateLoading）

  knob10CurrentRushColor = knob10RushPalette[0];
  printBPMOnly();

  // ★CC#008ネオングロー用シェーダー：外部ファイルを手で置く必要がないよう、
  //   コード内蔵のシェーダーソースを実行時にdataフォルダへ自動生成してから読み込む
  try {
    File dataFolder = new File(sketchPath("data"));
    if (!dataFolder.exists()) dataFolder.mkdirs();
    saveStrings(sketchPath("data/glow.glsl"), GLOW_SHADER_SOURCE);
    glowShader = loadShader("glow.glsl");
  } catch (Exception e) {
    println("★グローシェーダーの読み込みに失敗しました: " + e.getMessage());
    glowShader = null;
  }

  // ★CC#030 オーブのブラー用シェーダー（同様に自動生成）
  try {
    saveStrings(sketchPath("data/orbblur.glsl"), ORB_BLUR_SHADER_SOURCE);
    orbBlurShader = loadShader("orbblur.glsl");
  } catch (Exception e) {
    println("★ブラー用シェーダーの読み込みに失敗しました: " + e.getMessage());
    orbBlurShader = null;
  }

  // ★CC#023カレイドスコープ用シェーダー（同様に自動生成）
  try {
    File dataFolder = new File(sketchPath("data"));
    if (!dataFolder.exists()) dataFolder.mkdirs();
    saveStrings(sketchPath("data/kaleido.glsl"), KALEIDO_SHADER_SOURCE);
    kaleidoShader = loadShader("kaleido.glsl");
  } catch (Exception e) {
    println("★カレイドスコープシェーダーの読み込みに失敗しました: " + e.getMessage());
    kaleidoShader = null;
  }
  try {
    saveStrings(sketchPath("data/kaleido_tile.glsl"), KALEIDO_TILE_SHADER_SOURCE);
    kaleidoTileShader = loadShader("kaleido_tile.glsl");
  } catch (Exception e) {
    println("★カレイド中心点（マス目）シェーダーの読み込みに失敗しました: " + e.getMessage());
    kaleidoTileShader = null;
  }

  // ★CC#009 タイルのフィルター用シェーダー（同様に自動生成）
  try {
    saveStrings(sketchPath("data/tilefilter.glsl"), TILE_FILTER_SHADER_SOURCE);
    tileFilterShader = loadShader("tilefilter.glsl");
  } catch (Exception e) {
    println("★タイルのフィルター用シェーダーの読み込みに失敗しました: " + e.getMessage());
    tileFilterShader = null;
  }

  // ★CC#024 画面回転用シェーダー（同様に自動生成）
  try {
    saveStrings(sketchPath("data/rotate.glsl"), ROTATE_SHADER_SOURCE);
    rotateShader = loadShader("rotate.glsl");
  } catch (Exception e) {
    println("★回転シェーダーの読み込みに失敗しました: " + e.getMessage());
    rotateShader = null;
  }


  // ★前面の mp4 用シェーダー（同様に自動生成）と mp4 の読み込み
  try {
    saveStrings(sketchPath("data/moviekey.glsl"), MOVIE_KEY_SHADER_SOURCE);
    movieKeyShader = loadShader("moviekey.glsl");
  } catch (Exception e) {
    println("★mp4 用シェーダーの読み込みに失敗しました: " + e.getMessage());
    movieKeyShader = null;
  }
  // ★mp4 の読み込み（GStreamer の準備に時間がかかる）も updateLoading() で別のフレームに

  // ★[修正3] 読み込みにかかった時間ぶんのビートを最初のフレームで
  //   まとめて処理しないよう、ここでビートの基準時刻をリセットする
  lastBeatMillis = millis();

  plxControlSetup(); // ★PLX_CONTROL 操作用の画面（プレビュー・音ごとの反応・感度）
}

// ★起動時の読み込みを1フレームずつ進める（1フレームが5秒を超えないように分ける）
void updateLoading() {
  background(0);
  fill(255);
  textSize(18);
  text("LOADING...", 24, 40);

  if (loadStage == 0) {
    // アトラスを裏で読み込み中
    if (atlasReq.width == -1 || colorsReq.width == -1) {
      throw new RuntimeException("★アトラスが見つかりません: data/" + CAP_ATLAS_FILE + " と data/" + CAP_COLORS_FILE + " を置いてください");
    }
    if (atlasReq.width == 0 || colorsReq.width == 0) return;

    capAtlas = new CapAtlas(atlasReq, colorsReq);
    // 最初に GPU へ送っておく（初めて使った瞬間のカクつき防止。画面・CC#045 バッファ両方）
    image(capAtlas.atlas, 0, 0, 1, 1);
    cc045_buffer.beginDraw();
    cc045_buffer.image(capAtlas.atlas, 0, 0, 1, 1);
    cc045_buffer.endDraw();
    resetTiles();
    loadStage = 1;
    return;
  }

  if (loadStage == 1) {
    // オーブ画像が全部読み終わるまで待つ（見つからない画像は名前を表示）
    int waiting = 0;
    for (int i = 0; i < ORB_DOT_COUNT; i++) if (dotImgs[i].width == 0) waiting++;
    for (int i = 0; i < ORB_FLOWER_COUNT; i++) if (flowerImgs[i].width == 0) waiting++;
    if (waiting > 0) return;
    for (int i = 0; i < ORB_DOT_COUNT; i++) if (dotImgs[i].width < 0) println("★見つかりません: data/Orb/Dot_" + nf(i + 1, 3) + ".png");
    for (int i = 0; i < ORB_FLOWER_COUNT; i++) if (flowerImgs[i].width < 0) println("★見つかりません: data/Orb/Flower_" + nf(i + 1, 2) + ".png");

    // ★オーブを軽く：使う大きさまで縮めて、先に GPU へ送っておく（1フレームに少しずつ）
    text("ORB " + orbPrepIndex + " / " + (ORB_DOT_COUNT + ORB_FLOWER_COUNT), 24, 66);
    if (orbPrepIndex < ORB_DOT_COUNT + ORB_FLOWER_COUNT) {
      int start = orbPrepIndex;
      for (int n = 0; n < 6 && orbPrepIndex < ORB_DOT_COUNT + ORB_FLOWER_COUNT; n++, orbPrepIndex++) {
        PImage img = orbPrepImage(orbPrepIndex);
        if (!orbImgReady(img)) continue;
        prepareOrbImage(img);
      }
      // GPU へ送る（オーブは orbBuffer と orbFrontBuffer に描くので、両方に）
      for (int b = 0; b < 2; b++) {
        PGraphics pg = (b == 0) ? orbBuffer : orbFrontBuffer;
        pg.beginDraw();
        for (int i = start; i < orbPrepIndex; i++) {
          PImage img = orbPrepImage(i);
          if (orbImgReady(img)) pg.image(img, 0, 0, 1, 1);
        }
        pg.clear();
        pg.endDraw();
      }
      return;
    }

    loadMovies();
    loadStage = 2;
    // 読み込み中にたまったビートをまとめて処理しないよう、ここで基準時刻をリセット
    lastBeatMillis = millis();
    appReady = true;
    plx3dReset(); // ★2026-12-02 起動時も R・START と同じ「回転が止まった」状態から始める
    println("✅ 準備完了");
  }
}

void loadMovies() {
  File movieFile = new File(dataPath(MOVIE_FILE));
  if (movieFile.exists()) {
    // ★2026-11-25 動画のライブラリが使えない時も止まらず、動画なしで続ける（アプリにした時の保険）
    try {
      movies[0] = new Movie(this, movieFile.getAbsolutePath());
      movies[1] = new Movie(this, movieFile.getAbsolutePath());
      println("🎞 mp4: " + MOVIE_FILE + "（CC#" + LC_CC_MOVIE + " で表示 / M キーで抜き方: " + MOVIE_KEY_NAMES[movieKeyMode] + "）");
    } catch (Throwable e) {
      movies[0] = null;
      movies[1] = null;
      println("★mp4 を開けませんでした（動画なしで続けます）: " + e);
    }
  } else {
    println("★mp4 が見つかりません: " + movieFile.getAbsolutePath());
  }
}

void draw() {
  placeWindowOnMonitor(); // ★ウィンドウを外部モニターへ
  if (!appReady) {
    updateLoading();
    return;
  }
  plxSoundUpdate(); // ★PLX_SOUND 聞こえた音で動かす（processMidiQueue の前）
  processMidiQueue();
  updateLCControls();
  handleLCButtons();

  if (knob9RushFrames > 0) {
    knob9ColorStepCounter++;

    if (knob9ColorStepCounter >= knob9ColorChangeEvery) {
      knob9ColorStepCounter = 0;

      String rushColor = randomGroupFromSix();
      currentColor = rushColor;
      accentColor = rushColor;

      int colorReplace = int((10 + knob9RushFrames * 2.2) * knob9RushReplaceMul);
      colorReplace = constrain(colorReplace, 1, 280);

      replaceRandomTilesWithColor(rushColor, colorReplace);
      replaceRandomTilesWithColor(rushColor, int(colorReplace * 0.6));
      knob9LastAmount = colorReplace;
    } else {
      int rushReplace = int((14 + knob9RushFrames * 2.5) * knob9RushReplaceMul);
      rushReplace = constrain(rushReplace, 1, 260);
      replaceRandomTilesWithColor(currentColor, rushReplace);
      knob9LastAmount = rushReplace;
    }

    knob9RushFrames--;
    if (knob9RushFrames == 0 && KNOB_AFTERGLOW_SEC > 0) knob9Tail = 1.0; // ★ここから余韻
    knob9RushReplaceMul *= 0.92;
    if (knob9RushReplaceMul < 1.0) knob9RushReplaceMul = 1.0;
  }

  if (knob10RushFrames > 0) {
    int rushReplace = int((16 + knob10RushFrames * 2.6) * knob10RushReplaceMul);
    rushReplace = constrain(rushReplace, 1, 300);

    currentColor = knob10CurrentRushColor;
    accentColor = knob10CurrentRushColor;

    replaceRandomTilesWithColor(knob10CurrentRushColor, rushReplace);
    replaceRandomTilesWithColor(knob10CurrentRushColor, int(rushReplace * 0.7));

    knob10LastAmount = rushReplace;
    knob10RushFrames--;
    if (knob10RushFrames == 0 && KNOB_AFTERGLOW_SEC > 0) knob10Tail = 1.0; // ★ここから余韻
    knob10RushReplaceMul *= 0.92;
    if (knob10RushReplaceMul < 1.0) knob10RushReplaceMul = 1.0;
  }

  updateKnobAfterglow();

  int now = millis();
  int effectiveBeatInterval = max(1, int(beatInterval / max(1.0, lcMainPlaybackSpeed)));

  while (now - lastBeatMillis >= effectiveBeatInterval) {
    lastBeatMillis += effectiveBeatInterval;
    plxGridBeat(); // ★PLX_SOUND GRID SHUFFLE（マスの大きさはそのまま、並びをビートで組み直す）

    int extra = int(map(midiY, 0, 1, 0, 20));
    int totalReplace = max(1, replacePerBeat + extra);
    replaceTilesPreferOtherColor(currentColor, totalReplace);

    // ★パッド・ノブで色が変わった時は、その色の「使い切り」をリセットして数え直す
    if (!currentColor.equals(lastBaseColor)) {
      colorExhausted.put(currentColor, false);
      lastBaseColor = currentColor;
    }

    // ★今の色を使い切ったら次の色へ
    if (AUTO_COLOR_ADVANCE && isColorExhausted(currentColor)) {
      advanceToNextColor();
    }
  }

  // Pad13Ripple（物理Pad7）の更新
  for (int i = pad13Ripples.size() - 1; i >= 0; i--) {
    Object r = pad13Ripples.get(i);
    if (r instanceof Pad13Ripple) {
      Pad13Ripple ripple = (Pad13Ripple) r;
      ripple.update();
      if (!ripple.active) {
        pad13Ripples.remove(i);
      }
    }
  }

  // Pad14Ripple（物理Pad8）の更新
  for (int i = pad14Ripples.size() - 1; i >= 0; i--) {
    Object r = pad14Ripples.get(i);
    if (r instanceof Pad14Ripple) {
      Pad14Ripple ripple = (Pad14Ripple) r;
      ripple.update();
      if (!ripple.active) {
        pad14Ripples.remove(i);
      }
    }
  }

  // Pad15Ripple（物理Pad15）の更新
  for (int i = pad15Ripples.size() - 1; i >= 0; i--) {
    Object r = pad15Ripples.get(i);
    if (r instanceof Pad15Ripple) {
      Pad15Ripple ripple = (Pad15Ripple) r;
      ripple.update();
      if (!ripple.active) {
        pad15Ripples.remove(i);
      }
    }
  }

  // Pad16Ripple（物理Pad16）の更新
  for (int i = pad16Ripples.size() - 1; i >= 0; i--) {
    Object r = pad16Ripples.get(i);
    if (r instanceof Pad16Ripple) {
      Pad16Ripple ripple = (Pad16Ripple) r;
      ripple.update();
      if (!ripple.active) {
        pad16Ripples.remove(i);
      }
    }
  }

  background(bgColor);

  // ★背景の無数の星（CC#010 を下げきった時）。CC#045 モードはタイルのバッファが背景を塗るので、タイルの後に重ねる
  updateGalaxy();
  if (!cc045_squashMode) drawGalaxy();

  if (cc045_squashMode) {
    drawCC045Symmetry4WayFull();
    drawGalaxy();
  } else {
    drawSymmetry4Way();
  }

  // ★CC#009 タイルのフィルター（タイル・波紋・背景だけ。オーブはこの後に描く）
  applyTileFilter();

  plxZoomApply(); // ★PLX_ZOOM（CC#012）パネル（タイル・波紋・背景）だけを拡大・縮小。オーブ・Blender・動画にはかけない

  drawPsychedelicOverlay(); // オーブを orbBuffer に描く（OFF の時はここで画面に合成）

  // CC#046 ネオンブルーハイライト効果
  applyNeonBlueHighlight();

  // ★CC#023 カレイドスコープ（最後に画面全体へ適用）
  applyKaleidoscope();

  // ★オーブをカレイドスコープから外す時は、カレイドの後にオーブを重ねる
  // ★カレイド ON の時は、カレイドをかけたオーブをここで重ねる（オーブ OFF の時は何も描かれていない）
  if (orbsExcludeKaleido || kaleidoActive()) {
    if (dotDisplayCount > 0 && dotLayerAlpha > 0.01) drawOrbBufferTiled();
  }

  // ★CC#019 グラデーションは廃止

  plxBlenderDraw(); // ★PLX_BLENDER Blender の 3D（2026-11-27 カレイド・画面回転の後に描く＝カレイドとは別。動画の下）

  // ★前面の mp4（CC#005）。透明な部分から下の VJ が見える
  drawMovieOverlay();

  // ★奥行き：動画より手前にいるオーブを、動画の上に重ねる
  if (ORB_DEPTH && dotDisplayCount > 0 && dotLayerAlpha > 0.01) drawOrbBufferTiled(orbFrontBuffer);

  // ★確認用（D キー）：黒背景にオーブのバッファだけを出す
  if (debugOrbView > 0) {
    background(0);
    drawOrbBufferTiled();
    fill(255);
    textSize(16);
    int[] gr = KALEIDO_CENTER_GRIDS[kaleidoGridIndex];
    text("DEBUG " + (debugOrbView == 1 ? "ORB AFTER KALEIDO" : "ORB BEFORE KALEIDO")
      + "  grid " + gr[0] + "x" + gr[1] + "  seg " + kaleidoSegments, 12, 24);
  }

  plxSoundOverlay(); // ★PLX_SOUND FLASH と設定パネル（V キー）
}

// =====================================================
// ★CC#009 タイルのフィルター
// =====================================================
// ★2026-12-01 3D（CC#031 / 036 など）の時は、3D のタイルのバッファにかける（PLX_3D の plx3dDraw の中）
//   画面にかけると、ZOOM で縮小した時に画面の外を埋める 3D の部分にフィルターがかからず、色がずれて見えていた
void applyTileFilter() {
  if (p3FilteredFrame == frameCount) return; // このフレームは 3D の方でかけ済み
  if (setTileFilterUniforms()) filter(tileFilterShader);
}

// フィルターの設定をシェーダーに入れる（かけない時は false）
boolean setTileFilterUniforms() {
  if (tileFilter == 0 || tileFilterShader == null) return false;
  float tSec = millis() / 1000.0;
  tileFilterShader.set("filterMode", tileFilter);
  tileFilterShader.set("posterLevels", MOVIE_POSTER_LEVELS);
  tileFilterShader.set("rainbowShift", (tSec * MOVIE_RAINBOW_SPEED) % 1.0);
  tileFilterShader.set("hueShift", (tSec * MOVIE_HUE_SPEED) % 1.0);
  return true;
}


// =====================================================
// ★前面の mp4（CC#005）
// =====================================================
// ★ガタつかないループ：同じ mp4 を2つ用意し、終わる少し前にもう片方を頭から再生して
//   クロスフェードで入れ替える（mp4 を頭に戻す瞬間の止まり・チラつきが見えない）
// ★フェーダー 0 で一時停止、上げると続きから再生
void updateMoviePlayback() {
  if (movies[0] == null) return;
  boolean want = movieAmount > 0.001;
  if (want && !moviePlaying) {
    startMovie(movies[movieCur], !movieStarted);
    if (movieXfading) startMovie(movies[1 - movieCur], false);
    movieStarted = true;
    moviePlaying = true;
  } else if (!want && moviePlaying) {
    movies[0].pause();
    movies[1].pause();
    moviePlaying = false;
  }
}

void startMovie(Movie m, boolean fromTop) {
  if (fromTop) m.jump(0);
  m.play();
  m.speed(MOVIE_SPEED);
  if (MOVIE_MUTE) m.volume(0);
}

void updateMovieLoop() {
  Movie cur = movies[movieCur];
  Movie nxt = movies[1 - movieCur];

  if (!movieXfading) {
    float dur = cur.duration();
    if (dur <= 0) return;
    // あと何秒（実際の時間）で終わるか
    float remain = (dur - cur.time()) / max(0.01, MOVIE_SPEED);
    if (remain <= MOVIE_XFADE_SEC) {
      startMovie(nxt, true);   // もう片方を頭から
      movieXfading = true;
      movieXfade = 0;
    }
  } else {
    movieXfade += 1.0 / max(1.0, MOVIE_XFADE_SEC * FPS);
    if (movieXfade >= 1.0) {
      cur.pause();             // 終わった方は止めておく（次のループで頭から使う）
      movieCur = 1 - movieCur;
      movieXfading = false;
      movieXfade = 0;
    }
  }
}

void drawMovieOverlay() {
  updateMoviePlayback();
  if (movies[0] == null || !moviePlaying) return;
  for (int i = 0; i < 2; i++) {
    if (movies[i].available()) movies[i].read();
  }
  updateMovieLoop();

  if (!movieXfading) {
    drawOneMovie(movies[movieCur], 1.0);
  } else {
    // 途中で薄くならないよう、前半は新しい方を濃くしていき、後半で古い方を消していく
    float x = constrain(movieXfade, 0, 1);
    drawOneMovie(movies[movieCur], min(1.0, 2.0 * (1.0 - x)));
    drawOneMovie(movies[1 - movieCur], min(1.0, 2.0 * x));
  }
}

void drawOneMovie(Movie m, float fade) {
  if (fade <= 0.001) return;
  if (m.width <= 0 || m.height <= 0) return; // 最初のフレームがまだ届いていない
  float op = movieAmount * fade;

  // 画面への合わせ方（MOVIE_FIT）× 大きさ（CC#006）。中心はそのまま
  float mw = m.width;
  float mh = m.height;
  float dw = width, dh = height;
  if (MOVIE_FIT != 2) {
    float s = (MOVIE_FIT == 0) ? min(width / mw, height / mh) : max(width / mw, height / mh);
    dw = mw * s;
    dh = mh * s;
  }
  dw *= movieScale;
  dh *= movieScale;
  // ★CC#029 円の軌道（半径 0 = 真ん中）
  float dx = (width - dw) * 0.5 + cos(movieOrbitAngle) * movieOrbitRadius * height;
  float dy = (height - dh) * 0.5 + sin(movieOrbitAngle) * movieOrbitRadius * height;

  pushStyle();
  imageMode(CORNER);
  blendMode(BLEND);
  if (movieKeyShader != null) {
    movieKeyShader.set("keyMode", movieKeyMode);
    movieKeyShader.set("keyColor", MOVIE_KEY_COLOR[0], MOVIE_KEY_COLOR[1], MOVIE_KEY_COLOR[2]);
    movieKeyShader.set("threshold", MOVIE_KEY_THRESHOLD);
    movieKeyShader.set("softness", MOVIE_KEY_SOFTNESS);
    movieKeyShader.set("opacity", op);
    movieKeyShader.set("filterMode", movieFilter);
    movieKeyShader.set("posterLevels", MOVIE_POSTER_LEVELS);
    float tSec = millis() / 1000.0;
    movieKeyShader.set("rainbowShift", (tSec * MOVIE_RAINBOW_SPEED) % 1.0);
    movieKeyShader.set("hueShift", (tSec * MOVIE_HUE_SPEED) % 1.0);
    movieKeyShader.set("fillRadius", MOVIE_FILL_RADIUS);
    movieKeyShader.set("fillNeed", movieFill ? MOVIE_FILL_NEED : 0.0);
    shader(movieKeyShader);
    image(m, dx, dy, dw, dh);
    resetShader();
  } else {
    // シェーダーが使えない時は、色を抜かずに濃さだけ
    tint(255, op * 255);
    image(m, dx, dy, dw, dh);
    noTint();
  }
  popStyle();
}

// CC#045：タイルを縦横入れ替えて描いたバッファを、各象限サイズに引き伸ばして
// 4方向反転配置する。4象限とも中身は同じなのでバッファは1枚だけ描く。
void drawCC045Symmetry4WayFull() {
  cc045_buffer.beginDraw();
  cc045_buffer.background(bgColor);
  drawTileLayers(cc045_buffer, true); // ★タイル・反転・波紋をまとめて描く
  cc045_buffer.endDraw();

  // スクリーンへ4象限配置
  imageMode(CORNER);

  // 左上
  pushMatrix();
  translate(0, 0);
  scale(1, 1);
  image(cc045_buffer, 0, 0, QUAD_W, QUAD_H);
  popMatrix();

  // 右上（左右反転）
  pushMatrix();
  translate(OUT_W, 0);
  scale(-1, 1);
  image(cc045_buffer, 0, 0, QUAD_W, QUAD_H);
  popMatrix();

  // 左下（上下反転）
  pushMatrix();
  translate(0, OUT_H);
  scale(1, -1);
  image(cc045_buffer, 0, 0, QUAD_W, QUAD_H);
  popMatrix();

  // 右下（左右上下反転）
  pushMatrix();
  translate(OUT_W, OUT_H);
  scale(-1, -1);
  image(cc045_buffer, 0, 0, QUAD_W, QUAD_H);
  popMatrix();
}

void keyPressed() {
  if (plxSoundKey()) return; // ★PLX_SOUND 音の設定のキー（V A B I [ ] , . - = ; ' 9 0）
  if (key == 's' || key == 'S') {
    String filename = "cap_mozaiku_" + year() + nf(month(), 2) + nf(day(), 2)
      + "_" + nf(hour(), 2) + nf(minute(), 2) + nf(second(), 2) + ".png";
    save(filename);
    println("💾 画像を保存しました: " + filename);
  }

  // ★ Oキー：オーブをカレイドスコープから外す ON/OFF（LC_BTN_16 と同じ）
  if (key == 'o' || key == 'O') {
    toggleOrbsExcludeKaleido();
  }

  // ★ Dキー：確認用。オーブのバッファだけを表示（通常 → カレイド後 → カレイド前 → 通常）
  if (key == 'd' || key == 'D') {
    debugOrbView = (debugOrbView + 1) % 3;
    int[] gr = KALEIDO_CENTER_GRIDS[kaleidoGridIndex];
    println("🔍 DEBUG " + (debugOrbView == 0 ? "OFF" : (debugOrbView == 1 ? "カレイド後のオーブ" : "カレイド前のオーブ"))
      + " / 中心点 " + gr[0] + "x" + gr[1] + " / 分割 " + kaleidoSegments
      + " / 中心 " + nf(kaleidoCenterRadius, 1, 3) + "," + nf(kaleidoDriftX, 1, 3) + "," + nf(kaleidoDriftY, 1, 3)
      + " / オーブ数 " + dotDisplayCount + " / 透明度 " + nf(dotLayerAlpha, 1, 1)
      + " / 外す " + orbsExcludeKaleido);
  }

  // ★ Mキー：前面の mp4 の抜き方を切り替え（黒 → 白 → 緑 → 動画の透過そのまま → 黒 …）
  if (key == 'm' || key == 'M') {
    int[] order = { 1, 2, 3, 0 }; // 黒 → 白 → 緑 → 透過そのまま
    int pos = 0;
    for (int k = 0; k < order.length; k++) if (order[k] == movieKeyMode) pos = k;
    movieKeyMode = order[(pos + 1) % order.length];
    println("🎞 mp4 の抜き方: " + MOVIE_KEY_NAMES[movieKeyMode]);
  }

  // ★ Hキー：mp4 の抜けすぎた穴を近い色で埋める ON/OFF
  if (key == 'h' || key == 'H') {
    movieFill = !movieFill;
    println("🎞 mp4 の穴埋め: " + (movieFill ? "ON" : "OFF"));
  }

  // ★ Rキー：全てリセット（起動直後の状態へ）
  if (key == 'r' || key == 'R') {
    resetAll();
  }

  // ★ Tキー：波紋だけを一発リセット（色・グリッド・背景等には一切影響しない）
  if (key == 't' || key == 'T') {
    pad13Ripples.clear();
    pad14Ripples.clear();
    pad15Ripples.clear();
    pad16Ripples.clear();
    println("🌊 波紋をリセットしました");
  }
}

// =====================================================
// ★R キー：全てリセット
// =====================================================
void resetAll() {
  if (!appReady) return; // 読み込み中は何もしない

  // --- LC のノブ・フェーダー・ボタン → 未操作に戻す ---
  for (int i = 0; i < 128; i++) {
    lcCC[i] = 0;
    lcCCReceived[i] = false;
    lcButtonState[i] = false;
    lcButtonTrig[i] = false;
  }
  synchronized(midiQueue) { midiQueue.clear(); }
  midiY = 0;

  // --- 波紋 ---
  pad13Ripples.clear();
  pad14Ripples.clear();
  pad15Ripples.clear();
  pad16Ripples.clear();
  maxRippleCount = 3;
  rippleAlpha = 255.0;
  lcOverlayThicknessMul = 1.0;
  lcOverlaySpeedMul = 1.0;

  // --- ボタンで切り替えるもの ---
  bgColor = color(0);
  neonBlueHighlight = false;
  cc045_squashMode = false;
  portraitMode = false;
  verticalAspectMode = false;
  orbsExcludeKaleido = false;
  debugOrbView = 0;

  // --- カレイド・回転・中心点 ---
  kaleidoSegments = 0;
  kaleidoRotation = 0;
  kaleidoRotSpeed = 0;
  kaleidoCenterAngle = 0;
  kaleidoCenterSpeed = 0;
  kaleidoCenterRadius = 0;
  kaleidoDriftX = 0;
  kaleidoDriftY = 0;
  kaleidoDriftSpeed = 0;
  kaleidoDriftReturning = false;
  kaleidoGridIndex = 0;
  lastPrintedKaleido = -1;
  lastPrintedKaleidoGrid = -1;

  // --- オーブ ---
  geometryCorrectionAmount = 0;
  circularFibonacciStrength = 0;
  orbFlowerMix = 0;
  orbTypeStep = 0;

  // --- ノブ9/10 のバースト・余韻 ---
  lastKnob9Raw = -1;
  knob9Burst = 0;
  knob9RushFrames = 0;
  knob9RushReplaceMul = 1.0;
  knob9ColorStepCounter = 0;
  knob9Tail = 0;
  lastKnob10Raw = -1;
  knob10RushFrames = 0;
  knob10RushReplaceMul = 1.0;
  knob10RushIndex = 0;
  knob10CurrentRushColor = knob10RushPalette[0];
  knob10Tail = 0;
  lcMainPlaybackSpeed = 1.0;

  // --- 前面の mp4 ---
  for (int i = 0; i < 2; i++) if (movies[i] != null) movies[i].pause();
  moviePlaying = false;
  movieStarted = false; // 次に出す時は頭から
  movieXfading = false;
  movieXfade = 0;
  movieCur = 0;
  movieAmount = 0;
  movieScale = MOVIE_SCALE;
  movieOrbitAngle = 0;
  movieOrbitRadius = 0;
  movieKeyMode = 1;
  movieFill = false;

  // --- 星・タイルの透明度 ---
  mainImageAlpha = 255.0;
  galaxyAmount = 0;
  galaxyAngle = 0;
  starFaderAmount = 0;

  // --- BPM（拍の時刻はそのまま）---
  BPM = 100;
  beatInterval = 60000 / BPM;

  // --- 色とマス（起動時と同じ BLUE・短辺10 で並べ直す）---
  currentColor = "BLUE";
  accentColor = "PINK";
  lastBaseColor = "";
  colorExhausted.clear();
  initGroupIndices();
  presetIndex = 1;
  resetTiles();

  // --- 3D・ZOOM（★2026-11-27）---
  plx3dReset();
  plxZoomReset();

  println("🔄 全てリセットしました");
  printBPMOnly();
}

// =====================================================
// LOAD
// =====================================================
// ★裏で読み込む（setup が5秒を超えないように）。読み終わるまでそのオーブは描かれないだけ
void loadDotImages() {
  for (int i = 0; i < ORB_DOT_COUNT; i++) {
    dotImgs[i] = requestImage("Orb/Dot_" + nf(i + 1, 3) + ".png");
  }
  for (int i = 0; i < ORB_FLOWER_COUNT; i++) {
    flowerImgs[i] = requestImage("Orb/Flower_" + nf(i + 1, 2) + ".png");
  }
}

PImage orbPrepImage(int i) {
  return (i < ORB_DOT_COUNT) ? dotImgs[i] : flowerImgs[i - ORB_DOT_COUNT];
}

boolean orbImgReady(PImage img) {
  return img != null && img.width > 0 && img.height > 0;
}

// ★idx 番のオーブが Flower になる割合（0〜1）
//   オーブごとに「切り替わる位置」を黄金比でばらしてあるので、ノブを回すと1つずつ順に入れ替わる
float orbFlowerWeight(int idx) {
  float th = (idx * 0.6180339887) % 1.0;
  // ★ノブの端（0 / 127）は必ず全部 Dot / 全部 Flower
  //   切り替わりの幅（ORB_TYPE_FADE）ぶん端から離す（前は 1番目のオーブだけ端にはみ出して、
  //   ノブ 0 でも Flower_001 がうっすら重なりシルエットが残っていた）
  th = ORB_TYPE_FADE + th * (1.0 - 2.0 * ORB_TYPE_FADE);
  float w = smoothstep01((orbFlowerMix - (th - ORB_TYPE_FADE)) / (2 * ORB_TYPE_FADE));
  // なめらかに追いかける途中のごく小さい残りも消す
  if (w < 0.01) w = 0;
  if (w > 0.99) w = 1;
  return w;
}

float smoothstep01(float x) {
  x = constrain(x, 0, 1);
  return x * x * (3 - 2 * x);
}

// 縦横比を保ったまま、長い辺が s になるように描く
void drawOrbImage(PGraphics pg, PImage img, float s, color tintCol, float a) {
  if (!orbImgReady(img) || a <= 0.5) return;
  float w = s, h = s;
  if (img.width > img.height) h = s * img.height / (float)img.width;
  else if (img.height > img.width) w = s * img.width / (float)img.height;
  pg.tint(tintCol, constrain(a, 0, 255));
  pg.image(img, 0, 0, w, h);
}

// =====================================================
// MIDI
// =====================================================
boolean deviceCanTransmit(MidiDevice d) {
  return d.getMaxTransmitters() != 0;
}

// ★[修正5] Java内蔵のソフトウェアMIDI（Real Time Sequencer等）は
//   外部コントローラーではないので、nanoPAD候補から除外する
boolean isSoftwareMidiDevice(MidiDevice d) {
  return (d instanceof Sequencer) || (d instanceof Synthesizer);
}

// ★2026-11-25 Launch Control を名前で探す（見つからない時は LC_DEVICE_INDEX）。-1 = なし
boolean looksLikeLaunchControl(MidiDevice.Info info) {
  String s = (info.getName() + " " + info.getDescription()).toLowerCase();
  return s.indexOf("launch control") != -1 || s.indexOf("launchcontrol") != -1;
}

int findLCIndex(MidiDevice.Info[] infos) {
  // 1回目：名前に Launch Control がある入力
  for (int i = 0; i < infos.length; i++) {
    try {
      if (!looksLikeLaunchControl(infos[i])) continue;
      MidiDevice d = MidiSystem.getMidiDevice(infos[i]);
      if (isSoftwareMidiDevice(d) || !deviceCanTransmit(d)) continue;
      return i;
    } catch (Exception e) {}
  }
  // 2回目：今までどおり LC_DEVICE_INDEX
  if (LC_DEVICE_INDEX >= 0 && LC_DEVICE_INDEX < infos.length) {
    try {
      MidiDevice d = MidiSystem.getMidiDevice(infos[LC_DEVICE_INDEX]);
      if (!isSoftwareMidiDevice(d) && deviceCanTransmit(d)) return LC_DEVICE_INDEX;
    } catch (Exception e) {}
  }
  return -1;
}

boolean looksLikeNanoPad(MidiDevice.Info info) {
  String s = (info.getName() + " " + info.getDescription() + " " + info.getVendor()).toLowerCase();
  return (
    s.indexOf("nanopad") != -1 ||
    s.indexOf("nano pad") != -1 ||
    (s.indexOf("korg") != -1 && s.indexOf("pad") != -1) ||
    s.indexOf("pad") != -1
  );
}

void closeMidiIfOpen() {
  try {
    if (transmitter != null) {
      transmitter.close();
      transmitter = null;
    }
  } catch (Exception e) {}

  try {
    if (inputDevice != null && inputDevice.isOpen()) {
      inputDevice.close();
    }
  } catch (Exception e) {}

  inputDevice = null;
}

void closeLCIfOpen() {
  try {
    if (lcTransmitter != null) {
      lcTransmitter.close();
      lcTransmitter = null;
    }
  } catch (Exception e) {}

  try {
    if (lcInputDevice != null && lcInputDevice.isOpen()) {
      lcInputDevice.close();
    }
  } catch (Exception e) {}

  lcInputDevice = null;
}

void openNanoPadPadDevice() {
  closeMidiIfOpen();

  try {
    MidiDevice.Info[] infos = MidiSystem.getMidiDeviceInfo();
    int lcIdx = findLCIndex(infos); // ★Launch Control は除外する

    // 1回目：名前にnanoPAD/padを含む入力デバイスを探す
    for (int i = 0; i < infos.length; i++) {
      if (i == lcIdx) continue;   // Launch Controlは除外
      MidiDevice device = MidiSystem.getMidiDevice(infos[i]);
      if (isSoftwareMidiDevice(device)) continue;
      if (!deviceCanTransmit(device)) continue;
      if (!looksLikeNanoPad(infos[i])) continue;

      inputDevice = device;
      inputDevice.open();
      transmitter = inputDevice.getTransmitter();
      transmitter.setReceiver(new NanoPadReceiver());
      println("🎹 nanoPAD: [" + i + "] " + infos[i].getName());
      return;
    }

    // 2回目（フォールバック）：Launch Controlとソフトウェアデバイス以外の最初の入力
    for (int i = 0; i < infos.length; i++) {
      if (i == lcIdx) continue;
      if (looksLikeLaunchControl(infos[i])) continue;
      MidiDevice device = MidiSystem.getMidiDevice(infos[i]);
      if (isSoftwareMidiDevice(device)) continue;
      if (!deviceCanTransmit(device)) continue;

      inputDevice = device;
      inputDevice.open();
      transmitter = inputDevice.getTransmitter();
      transmitter.setReceiver(new NanoPadReceiver());
      println("🎹 nanoPAD(名前で見つからず代替): [" + i + "] " + infos[i].getName());
      return;
    }
    println("★nanoPADが見つかりませんでした");
  } catch (Exception e) {
    println("★nanoPADを開けませんでした: " + e.getMessage());
  }
}

void openLCDevice() {
  closeLCIfOpen();

  try {
    MidiDevice.Info[] infos = MidiSystem.getMidiDeviceInfo();
    int idx = findLCIndex(infos);
    if (idx < 0) {
      println("★Launch Control が見つかりませんでした（名前にも、LC_DEVICE_INDEX = " + LC_DEVICE_INDEX + " にもない）。MIDI 機器の一覧:");
      for (int i = 0; i < infos.length; i++) println("   [" + i + "] " + infos[i].getName());
      return;
    }

    MidiDevice device = MidiSystem.getMidiDevice(infos[idx]);
    lcInputDevice = device;
    lcInputDevice.open();
    lcTransmitter = lcInputDevice.getTransmitter();
    lcTransmitter.setReceiver(new LCReceiver());
    println("🎛 Launch Control: [" + idx + "] " + infos[idx].getName());
  } catch (Exception e) {
    println("★Launch Controlを開けませんでした: " + e.getMessage());
  }
}

class NanoPadReceiver implements Receiver {
  public void send(MidiMessage message, long timeStamp) {
    if (!(message instanceof ShortMessage)) return;
    ShortMessage sm = (ShortMessage) message;
    synchronized(midiQueue) {
      midiQueue.add(new MidiEventItem(0, sm.getCommand(), sm.getChannel(), sm.getData1(), sm.getData2()));
    }
  }
  public void close() {}
}

class LCReceiver implements Receiver {
  public void send(MidiMessage message, long timeStamp) {
    if (!(message instanceof ShortMessage)) return;
    ShortMessage sm = (ShortMessage) message;
    synchronized(midiQueue) {
      midiQueue.add(new MidiEventItem(1, sm.getCommand(), sm.getChannel(), sm.getData1(), sm.getData2()));
    }
  }
  public void close() {}
}

void processMidiQueue() {
  ArrayList<MidiEventItem> localQueue = null;

  synchronized(midiQueue) {
    if (midiQueue.size() == 0) return;
    localQueue = new ArrayList<MidiEventItem>(midiQueue);
    midiQueue.clear();
  }

  for (int i = 0; i < localQueue.size(); i++) {
    MidiEventItem e = localQueue.get(i);
    if (e.source == 0) processNanoPadEvent(e);
    else if (e.source == 1) processLCEvent(e);
  }
}

void processNanoPadEvent(MidiEventItem e) {
  if (e.command == ShortMessage.NOTE_ON && e.data2 > 0) {
    // ★確認用ログ：ch=MIDIチャンネル(1〜16)、pad=UNKNOWNは「Scene1以外(=ブランク扱い)」
    int padNum = getPadNumber(e.data1);
    int s2Num = scene2PadNumber(e.channel, e.data1);
    boolean channelOk = (NANOPAD_CHANNEL < 0 || e.channel == NANOPAD_CHANNEL);
    println("[PAD] ch=" + (e.channel + 1) + " pitch=" + e.data1 + " velocity=" + e.data2
      + " -> " + (s2Num > 0 ? "Scene2 pad=" + s2Num
                 : "pad=" + (padNum > 0 ? String.valueOf(padNum) : "UNKNOWN(Scene1以外のノート=ブランク)"))
      + (channelOk ? "" : " (チャンネル違いのため無視)"));

    if (!channelOk) return;

    // ★2026-11-20 Scene2 のパッド（チャンネルが SCENE2_CHANNEL、または Scene2 だけのノート番号）
    int s2 = scene2PadNumber(e.channel, e.data1);
    if (s2 > 0) {
      handleScene2Pad(s2, e.data2);
      return;
    }

    handlePadNote(e.data1, e.data2);
  } else if (e.command == ShortMessage.CONTROL_CHANGE) {
    if (NANOPAD_CHANNEL >= 0 && e.channel != NANOPAD_CHANNEL) return;
    learnXYCC(e.data1); // ★X（1つ目の CC）は覚えるだけで使わない。Y（2つ目）だけ使う
    if (learnedYCC != null && e.data1 == learnedYCC) midiY = constrain(e.data2 / 127.0, 0, 1);
  }
}

void processLCEvent(MidiEventItem e) {
  if (e.command == ShortMessage.CONTROL_CHANGE) {
    int cc = e.data1;
    int val = e.data2;

    // CC#036 波紋の同時発生上限（種類ごと 1〜6）
    if (cc == 36) {
      maxRippleCount = int(map(val, 0, 127, 1, 6));
    }

    // ★CC#023 カレイドスコープ分割数（1目盛りごとに1つ変わる）
    //   0 = OFF / 1 = 2分割 / 2 = 3分割 / … / 17 以上 = 18分割
    if (cc == LC_CC_KALEIDOSCOPE) {
      if (val <= 0) {
        kaleidoSegments = 0;
      } else {
        kaleidoSegments = constrain(val + 1, KALEIDO_MIN_SEGMENTS, KALEIDO_MAX_SEGMENTS);
      }
      if (kaleidoSegments != lastPrintedKaleido) {
        println("🔮 カレイドスコープ: " + (kaleidoSegments == 0 ? "OFF" : kaleidoSegments + "分割"));
        lastPrintedKaleido = kaleidoSegments;
      }
    }

    // CC#017 幾何学補正量コントロール（★CC#018 から移動）
    if (cc == LC_CC_GEOMETRY_CORRECTION) {
      geometryCorrectionAmount = constrain(val / 127.0, 0.0, 1.0);
    }

    // ★CC#032 カレイドの中心点の数：ノブの位置で段階的に増える
    if (cc == LC_CC_KALEIDO_CENTER_COUNT) {
      int n = KALEIDO_CENTER_GRIDS.length;
      kaleidoGridIndex = constrain(int(val / 127.0 * (n - 0.001)), 0, n - 1);
      if (kaleidoGridIndex != lastPrintedKaleidoGrid) {
        int[] gr = KALEIDO_CENTER_GRIDS[kaleidoGridIndex];
        println("🔮 カレイドの中心点: " + (gr[0] * gr[1]) + "個（" + gr[0] + "x" + gr[1] + "）");
        lastPrintedKaleidoGrid = kaleidoGridIndex;
      }
    }

    // ★CC#033 カレイド中心点の直線移動：回すたびにランダムな方向へ
    if (cc == LC_CC_KALEIDO_CENTER_DRIFT) {
      handleKaleidoDrift(val);
    }

    // CC#026 円運動・フィボナッチ螺旋強度コントロール
    if (cc == LC_CC_CIRCULAR_FIBONACCI) {
      circularFibonacciStrength = constrain(val / 127.0, 0.0, 1.0);
    }

    if (cc >= 0 && cc < 128) { lcCC[cc] = val / 127.0; lcCCReceived[cc] = true; }
    if (cc == LC_KNOB_9) handleKnob9Burst(val);
    if (cc == LC_KNOB_10) handleKnob10Burst(val);

    if (cc >= LC_BTN_1 && cc <= LC_BTN_16) {
      boolean nowOn = (val > 0);
      if (nowOn && !lcButtonState[cc]) lcButtonTrig[cc] = true;
      lcButtonState[cc] = nowOn;
    }
  }
}

// ★フェーダーを n 段に分ける（境目でフェーダーの値が揺れても、段が行ったり来たりしない）
int steppedFader(float v, int n, int prev) {
  float raw = constrain(v, 0, 1) * n;
  final float MARGIN = 0.2; // ★段の境目の「遊び」（1段の幅に対する割合）
  if (prev >= 0 && prev < n && raw > prev - MARGIN && raw < prev + 1 + MARGIN) return prev;
  return constrain(floor(raw), 0, n - 1);
}

// ★CC#021 / CC#022 の余韻：入れ替え量がなめらかに減っていき、色の変化もだんだんまばらになる
void updateKnobAfterglow() {
  float step = 1.0 / max(1.0, KNOB_AFTERGLOW_SEC * FPS);

  if (knob9RushFrames == 0 && knob9Tail > 0) {
    float k = pow(knob9Tail, KNOB_AFTERGLOW_CURVE);
    // 色の変化：最初はよく変わり、だんだんまばらに
    if (random(1) < 0.35 * k) {
      String c = randomGroupFromSix();
      currentColor = c;
      accentColor = c;
    }
    float amt = knob9LastAmount * k;
    int n = int(amt) + (random(1) < amt - int(amt) ? 1 : 0); // 端数も確率で出して最後までなめらかに
    if (n > 0) replaceRandomTilesWithColor(currentColor, n);
    knob9Tail = max(0, knob9Tail - step);
  }

  if (knob10RushFrames == 0 && knob10Tail > 0) {
    float k = pow(knob10Tail, KNOB_AFTERGLOW_CURVE);
    float amt = knob10LastAmount * k;
    int n = int(amt) + (random(1) < amt - int(amt) ? 1 : 0);
    if (n > 0) replaceRandomTilesWithColor(knob10CurrentRushColor, n);
    knob10Tail = max(0, knob10Tail - step);
  }
}

void handleKnob9Burst(int rawVal) {
  if (lastKnob9Raw >= 0) {
    float delta = abs(rawVal - lastKnob9Raw) / 127.0;

    if (delta >= KNOB_MIN_DELTA) {
      float impulse = pow(delta, 0.38) * 3.6;
      knob9Burst += impulse;
      knob9Burst = constrain(knob9Burst, 0.0, 1.0);
      lastKnob9MoveMillis = millis();

      String burstColor = randomGroupFromSix();
      currentColor = burstColor;
      accentColor = burstColor;

      int burstReplace = int(map(constrain(delta, 0, 1), 0, 1, 16, KNOB_REPLACE_BURST_MAX));
      burstReplace = max(1, burstReplace);

      replaceRandomTilesWithColor(burstColor, burstReplace);
      replaceRandomTilesWithColor(randomGroupFromSix(), int(burstReplace * 0.75));
      replaceRandomTilesWithColor(randomGroupFromSix(), int(burstReplace * 0.55));

      knob9Tail = 0; // ★また回したら余韻は打ち切って新しいラッシュへ
      knob9RushFrames = int(map(constrain(delta, 0, 1), 0, 1, 10, 34));
      knob9RushReplaceMul = map(constrain(delta, 0, 1), 0, 1, 3.0, 18.0);
      knob9ColorChangeEvery = int(map(constrain(delta, 0, 1), 0, 1, 3, 1));
      knob9ColorStepCounter = 0;
    }
  }
  lastKnob9Raw = rawVal;
}

void handleKnob10Burst(int rawVal) {
  if (lastKnob10Raw >= 0) {
    float delta = abs(rawVal - lastKnob10Raw) / 127.0;

    if (delta >= KNOB_MIN_DELTA) {
      knob10RushIndex++;
      if (knob10RushIndex >= knob10RushPalette.length) knob10RushIndex = 0;
      knob10CurrentRushColor = knob10RushPalette[knob10RushIndex];

      currentColor = knob10CurrentRushColor;
      accentColor = knob10CurrentRushColor;

      int burstReplace = int(map(constrain(delta, 0, 1), 0, 1, 20, KNOB_REPLACE_BURST_MAX));
      burstReplace = max(1, burstReplace);

      replaceRandomTilesWithColor(knob10CurrentRushColor, burstReplace);
      replaceRandomTilesWithColor(knob10CurrentRushColor, int(burstReplace * 0.8));
      replaceRandomTilesWithColor(knob10CurrentRushColor, int(burstReplace * 0.6));

      knob10Tail = 0; // ★また回したら余韻は打ち切って新しいラッシュへ
      knob10RushFrames = int(map(constrain(delta, 0, 1), 0, 1, 12, 36));
      knob10RushReplaceMul = map(constrain(delta, 0, 1), 0, 1, 3.5, 20.0);
    }
  }
  lastKnob10Raw = rawVal;
}

void updateLCControls() {
  dotDisplayCount  = constrain(1 + int(lcCC[LC_KNOB_1] * 35.999), 1, 36);
  dotOrbitSpeed    = map(lcCC[LC_KNOB_2], 0, 1, 0.2, 3.0);
  dotSizeMul       = map(lcCC[LC_KNOB_3], 0, 1, 0.4, 3.0);
  // ★オーブ直線移動はCC#027（CC#023はカレイドスコープ専用）
  orbLinearAmount  = constrain(lcCC[LC_CC_ORB_LINEAR], 0, 1);

  // ★CC#024 カレイドスコープ回転（0=停止 / 回すほど速い。pow2で低速を細かく）
  float rv = 0;
  if (lcCCReceived[LC_CC_KALEIDO_ROTATION]) {
    rv = constrain(lcCC[LC_CC_KALEIDO_ROTATION], 0, 1);
    kaleidoRotSpeed = pow(rv, 2.0) * KALEIDO_MAX_ROT_SPEED;
  }
  if (rv > 0.001) {
    padKaleidoReturn = false;
    kaleidoRotation += kaleidoRotSpeed;
    if (kaleidoRotation > TWO_PI) kaleidoRotation -= TWO_PI;
  } else {
    // ★ノブ 0：角度 0（元の向き）へ、近い方向から なめらかに戻る
    kaleidoRotSpeed = 0;
    if (kaleidoRotation > PI) kaleidoRotation -= TWO_PI;
    kaleidoRotation = lerp(kaleidoRotation, 0, padKaleidoReturn ? 0.12 : KNOB_ROT_RETURN_EASE); // ★2026-12-02 L2 の時は早く戻す
    if (abs(kaleidoRotation) < 0.0005) { kaleidoRotation = 0; padKaleidoReturn = false; }
  }

  // ★CC#025 カレイド中心点の円運動（0=真ん中で停止 / 回すほど速い。pow2で低速を細かく）
  float targetRadius = 0.0;
  if (lcCCReceived[LC_CC_KALEIDO_CENTER_ORBIT]) {
    float cv = constrain(lcCC[LC_CC_KALEIDO_CENTER_ORBIT], 0, 1);
    kaleidoCenterSpeed = pow(cv, 2.0) * KALEIDO_CENTER_MAX_SPEED;
    if (cv > 0.001) targetRadius = KALEIDO_CENTER_ORBIT_RADIUS;
  }
  kaleidoCenterRadius = lerp(kaleidoCenterRadius, targetRadius, KNOB_RETURN_EASE); // 急に跳ばないように
  if (targetRadius > 0) {
    kaleidoCenterAngle += kaleidoCenterSpeed;
    if (kaleidoCenterAngle > TWO_PI) kaleidoCenterAngle -= TWO_PI;
  } else {
    // ★ノブ 0：中心は画面の真ん中へ戻る。真ん中に着いたら円の位置も最初（角度 0）に戻しておく
    kaleidoCenterSpeed = 0;
    if (kaleidoCenterRadius < 0.0005) {
      kaleidoCenterRadius = 0;
      kaleidoCenterAngle = 0;
    }
  }

  updateKaleidoDrift();
  updateMovieOrbit();
  orbRegularAmount = constrain(lcCC[LC_CC_ORB_REGULAR], 0, 1);  // ★CC#024から移動

  // ★CC#019 波紋透明度統一制御（★未操作の場合はフル可視のまま維持）※CC#016 から移動
  if (lcCCReceived[LC_CC_RIPPLE_ALPHA]) {
    rippleAlpha = map(lcCC[LC_CC_RIPPLE_ALPHA], 0, 1, 0.0, 255.0);
  }

  // ★[修正1] CC#018 波紋の帯の太さ倍率 0.25〜4.8（未操作の場合は1.0倍のまま）※CC#017 から移動
  if (lcCCReceived[LC_CC_RIPPLE_THICK]) {
    float k5 = knobFast(lcCC[LC_CC_RIPPLE_THICK]);
    lcOverlayThicknessMul = map(k5, 0, 1, 0.25, 4.8);
  }

  // ★CC#016 オーブの種類 10段階（未操作の場合は Dot だけ）※CC#019 から移動
  //   1段目 = Dot だけ → 段が上がるごとに Flower が増える → 10段目 = Flower だけ
  if (lcCCReceived[LC_CC_ORB_TYPE]) orbTypeStep = steppedFader(lcCC[LC_CC_ORB_TYPE], ORB_TYPE_STEPS, orbTypeStep);
  else orbTypeStep = 0;
  if (orbTypeStep != orbTypeStepPrev) {
    println("🌸 オーブ: " + (orbTypeStep == 0 ? "Dot だけ" : (orbTypeStep == ORB_TYPE_STEPS - 1 ? "Flower だけ" : "Mix " + (orbTypeStep + 1) + "/" + ORB_TYPE_STEPS)));
    orbTypeStepPrev = orbTypeStep;
  }
  float targetFlower = orbTypeStep / (float)(ORB_TYPE_STEPS - 1);
  orbFlowerMix = lerp(orbFlowerMix, targetFlower, 0.15);

  // ★[修正1] CC#020 波紋スピード倍率 0.008〜4.0（未操作の場合は1.0倍のまま）
  //   ノブ中央付近(約64)でほぼ1.0倍。波紋が発生した瞬間の値で速度が決まる
  if (lcCCReceived[LC_KNOB_8]) {
    float k8 = knobSuperSlow(lcCC[LC_KNOB_8]);
    lcOverlaySpeedMul = map(k8, 0, 1, 0.008, 4.0);
  }

  int now = millis();
  if (now - lastKnob9MoveMillis <= KNOB_BURST_HOLD_MS && knob9Burst > 0.001) {
    lcMainPlaybackSpeed = 1.0 + knob9Burst * (KNOB_MAX_SPEED - 1.0);
  } else if (KNOB_AFTERGLOW_SEC > 0) {
    // ★余韻：ビートの速さもスパッと戻さず、KNOB_AFTERGLOW_SEC かけて普通の速さへ
    float decay = pow(0.02, 1.0 / max(1.0, KNOB_AFTERGLOW_SEC * FPS));
    lcMainPlaybackSpeed = 1.0 + (lcMainPlaybackSpeed - 1.0) * decay;
    if (lcMainPlaybackSpeed < 1.01) lcMainPlaybackSpeed = 1.0;
  } else {
    lcMainPlaybackSpeed = 1.0;
  }

  knob9Burst *= KNOB_BURST_DECAY;
  if (knob9Burst < 0.001) knob9Burst = 0.0;

  // ★CC#005 前面の mp4 の濃さ（0 = OFF）※中心から広がる光は廃止（lightAmount は常に 0）
  // ★0〜半分で動画が濃くなり、半分（MOVIE_FULL_AT）で最大（そこから上は最大のまま）
  float raw5 = constrain(lcCC[LC_CC_MOVIE], 0, 1) * 127.0;
  movieAmount = constrain(raw5 / MOVIE_FULL_AT, 0, 1);
  // ★星：0〜半分で動画と一緒に出てきて半分で最大 → そこから 127 で星だけゆっくり消える
  if (raw5 <= MOVIE_FULL_AT) starFaderAmount = raw5 / MOVIE_FULL_AT;
  else starFaderAmount = 1.0 - constrain((raw5 - MOVIE_FULL_AT) / (127.0 - MOVIE_FULL_AT), 0, 1);

  // ★CC#006 前面の mp4 の大きさ（未操作の場合は MOVIE_SCALE のまま。急に跳ばないようなめらかに）
  float targetMovieScale = MOVIE_SCALE;
  if (lcCCReceived[LC_FADER_2]) targetMovieScale = lerp(MOVIE_SCALE_MIN, MOVIE_SCALE_MAX, lcCC[LC_FADER_2]);
  movieScale = lerp(movieScale, targetMovieScale, 0.15);

  // ★CC#007 前面の mp4 のフィルター（5段階。未操作の場合は「なし」）
  if (lcCCReceived[LC_FADER_3]) movieFilter = steppedFader(lcCC[LC_FADER_3], 5, movieFilter);
  else movieFilter = 0;
  if (movieFilter != movieFilterPrev) {
    println("🎞 mp4 フィルター: " + MOVIE_FILTER_NAMES[movieFilter]);
    movieFilterPrev = movieFilter;
  }

  // ★CC#030 オーブのブラー（約10刻みで段が変わる。未操作の時は「なし」）
  if (lcCCReceived[LC_CC_ORB_BLUR]) orbBlurStep = steppedFader(lcCC[LC_CC_ORB_BLUR], ORB_BLUR_NAMES.length, orbBlurStep);
  else orbBlurStep = 0;
  if (orbBlurStep != orbBlurStepPrev) {
    println("🌫 オーブのブラー: " + ORB_BLUR_NAMES[orbBlurStep]);
    orbBlurStepPrev = orbBlurStep;
  }

  // CC#008 ネオングロー強度（0=発光なし〜127=強い発光）
  glowAmount = lcCC[LC_FADER_4];
  // ★CC#009 タイルのフィルター（6段階。未操作の場合は「なし」）
  if (lcCCReceived[LC_FADER_5]) tileFilter = steppedFader(lcCC[LC_FADER_5], 6, tileFilter);
  else tileFilter = 0;
  if (tileFilter != tileFilterPrev) {
    println("🎨 タイルのフィルター: " + TILE_FILTER_NAMES[tileFilter]);
    tileFilterPrev = tileFilter;
  }

  // CC#010 タイル透明度（★未操作の場合はフル可視(255)のまま維持）
  if (lcCCReceived[LC_FADER_6]) {
    if (lcCC[LC_FADER_6] >= 0.999) mainImageAlpha = 255.0;
    else mainImageAlpha = lcCC[LC_FADER_6] * 255.0;
  }

  // CC#011 オーブ合成モード（0=オーブ非表示。起動直後もオーブは出ない）
  float raw11 = constrain(lcCC[LC_FADER_7] * 127.0, 0, 127);

  if (raw11 <= 0.0) {
    orbBlendMode = BLEND;
    dotLayerAlpha = 0.0;
    orbSingleSizeBoost = 1.0;
    orbOriginalMix = 0.0;
  } else if (raw11 <= 28.0) {
    float t = map(raw11, 1.0, 28.0, 0.0, 1.0);
    orbBlendMode = BLEND;
    dotLayerAlpha = lerp(12.0, 180.0, t);
    orbSingleSizeBoost = lerp(0.90, 1.00, t);
    orbOriginalMix = 0.10;
  } else if (raw11 <= 47.0) {
    float t = map(raw11, 29.0, 47.0, 0.0, 1.0);
    orbBlendMode = ADD;
    dotLayerAlpha = lerp(170.0, 235.0, t);
    orbSingleSizeBoost = lerp(1.02, 1.10, t);
    orbOriginalMix = lerp(0.00, 0.05, t);
  } else if (raw11 <= 64.0) {
    float t = map(raw11, 48.0, 64.0, 0.0, 1.0);
    orbBlendMode = DODGE;
    dotLayerAlpha = lerp(210.0, 255.0, t);
    orbSingleSizeBoost = lerp(1.08, 1.18, t);
    orbOriginalMix = 0.00;
  } else if (raw11 <= 82.0) {
    float t = map(raw11, 65.0, 82.0, 0.0, 1.0);
    orbBlendMode = HARD_LIGHT;
    dotLayerAlpha = lerp(220.0, 255.0, t);
    orbSingleSizeBoost = lerp(1.12, 1.22, t);
    orbOriginalMix = 0.00;
  } else if (raw11 <= 99.0) {
    float t = map(raw11, 83.0, 99.0, 0.0, 1.0);
    orbBlendMode = DIFFERENCE;
    dotLayerAlpha = lerp(215.0, 255.0, t);
    orbSingleSizeBoost = lerp(1.08, 1.18, t);
    orbOriginalMix = 0.00;
  } else if (raw11 <= 116.0) {
    float t = map(raw11, 100.0, 116.0, 0.0, 1.0);
    orbBlendMode = SOFT_LIGHT;
    dotLayerAlpha = lerp(255.0, 242.0, t);
    orbSingleSizeBoost = lerp(1.10, 1.02, t);
    orbOriginalMix = lerp(0.08, 0.55, t);
  } else {
    float t = map(raw11, 117.0, 127.0, 0.0, 1.0);
    orbBlendMode = BLEND;
    dotLayerAlpha = 255.0;
    orbSingleSizeBoost = 1.0;
    orbOriginalMix = lerp(0.55, 1.00, t);
  }

  // ★CC#012 BPM → 2026-11-27 廃止（CC#012 は ZOOM。BPM は PLX_SOUND の BPM AUTO で決める）
}

void handleLCButtons() {
  // CC#037-044 背景色直接切り替え
  if (consumeLCButton(LC_BTN_1)) {
    bgColor = color(0, 0, 0);         // CC37 黒
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_2)) {
    bgColor = color(255, 255, 255);   // CC38 白
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_3)) {
    bgColor = color(128, 128, 128);   // CC39 グレー
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_4)) {
    bgColor = color(200, 220, 255);   // CC40 ペールブルー
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_5)) {
    bgColor = color(255, 200, 220);   // CC41 ペールピンク
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_6)) {
    bgColor = color(220, 200, 255);   // CC42 ペールパープル
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_7)) {
    bgColor = color(255, 220, 190);   // CC43 ペールオレンジ
    neonBlueHighlight = false;
  }
  if (consumeLCButton(LC_BTN_8)) {
    bgColor = color(255, 245, 180);   // CC44 ペールイエロー
    neonBlueHighlight = false;
  }

  // CC#045 縦横入れ替え(squash)モード ON/OFF
  if (consumeLCButton(LC_BTN_9))  cc045_squashMode = !cc045_squashMode;
  
  // CC#046 ネオンブルー背景 + ハイライト効果有効
  if (consumeLCButton(LC_BTN_10)) {
    bgColor = color(0, 220, 255);    // CC46 ネオンブルー
    neonBlueHighlight = true;
  }
  
  // CC#047 ネオンピンク背景 + ハイライト効果無効
  if (consumeLCButton(LC_BTN_11)) {
    bgColor = color(255, 60, 220);   // CC47 ネオンピンク
    neonBlueHighlight = false;
  }

  // ★ LC_BTN_12(CC#048): プリセット2(30)を横向きで表示
  if (consumeLCButton(LC_BTN_12)) {
    portraitMode = false;
    setGridPreset(2);
  }

  // ★ LC_BTN_13(CC#049): プリセット3(20-ish)を縦向きで表示
  if (consumeLCButton(LC_BTN_13)) {
    portraitMode = true;
    setGridPreset(3);
  }

  // ★ LC_BTN_14(CC#050) 縦横比切り替え
  if (consumeLCButton(LC_BTN_14)) {
    portraitMode = !portraitMode;
    rebuildTilesPreservePalette();
  }

  // ★ LC_BTN_15(CC#051) Pad7/8/15/16(全波紋)の縦長比率シミュレーション切り替え
  //   モニター解像度・グリッドには一切影響しない。各Rippleクラスの距離計算のみ変化。
  if (consumeLCButton(LC_BTN_15)) {
    verticalAspectMode = !verticalAspectMode;
  }

  // ★ LC_BTN_16(CC#052) オーブをカレイドスコープから外す ON/OFF
  if (consumeLCButton(LC_BTN_16)) {
    toggleOrbsExcludeKaleido();
  }
}

void toggleOrbsExcludeKaleido() {
  orbsExcludeKaleido = !orbsExcludeKaleido;
  println("🔮 オーブ: " + (orbsExcludeKaleido ? "カレイドの影響なし" : "カレイドの影響あり"));
}

boolean consumeLCButton(int cc) {
  if (lcButtonTrig[cc]) {
    lcButtonTrig[cc] = false;
    return true;
  }
  return false;
}

// nanoPADから最初に届いたCCをX、2番目に届いた別のCCをYとして自動学習する
void learnXYCC(int cc) {
  if (learnedXCC == null) {
    learnedXCC = cc;
    return;
  }
  if (learnedXCC != null && learnedYCC == null && cc != learnedXCC) learnedYCC = cc;
}

void printBPMOnly() {
  println("BPM: " + BPM);
}

int getPadNumber(int pitch) {
  Integer pad = pitchToPad.get(pitch);
  if (pad == null) return -1;
  return pad;
}

// ★Scene1のノート番号のときだけ実際の処理を行う
void handlePadNote(int pitch, int velocity) {
  int pad = getPadNumber(pitch);
  if (pad < 0) return; // Scene1以外のノート(Scene2/3/4固有分)は完全に無視＝ブランク
  handleScene1Pad(pad, velocity);
}

// Scene1 のパッド番号ごとの動き（Scene2 のマスのサイズ・波紋もここを使う）
void handleScene1Pad(int pad, int velocity) {
  int accentAmount = int(map(velocity, 1, 127, 4, 20)) + int(map(midiY, 0, 1, 0, 40));
  accentAmount = max(1, accentAmount);

  if (pad == 1) injectAccentThenSwitchBase("BLUE", accentAmount);
  else if (pad == 2) injectAccentThenSwitchBase("GRAY", accentAmount);
  else if (pad == 3) injectAccentThenSwitchBase("GREEN", accentAmount);
  else if (pad == 9) injectAccentThenSwitchBase("OR", accentAmount);
  else if (pad == 10) injectAccentThenSwitchBase("PINK", accentAmount);
  else if (pad == 11) injectAccentThenSwitchBase("RED", accentAmount);
  else if (pad == 4) setGridPreset(0);    // 短辺5（一番大きい・約108px）
  else if (pad == 5) setGridPreset(1);    // 短辺10（約54px）
  else if (pad == 6) setGridPreset(2);    // 短辺15（約36px）
  else if (pad == 12) setGridPreset(3);   // 短辺20（約27px）
  else if (pad == 13) setGridPreset(4);   // 短辺30（約18px）
  else if (pad == 14) setGridPreset(5);   // 短辺40（一番細かい・約13.5px）
  // ★2026-11-17 シングル（全画面中心）と4つ（各象限中心）を入れ替え
  else if (pad == 7) startPad14Ripple(velocity);   // 全画面中心（シングル）・通常
  else if (pad == 8) startPad13Ripple(velocity);   // 各象限中心（4つ）・通常
  else if (pad == 15) startPad16Ripple(velocity);  // 全画面中心（シングル）・ハイライト
  else if (pad == 16) startPad15Ripple(velocity);  // 各象限中心（4つ）・ハイライト
}

// Pad13Ripple 開始（物理Pad7：各象限中心発動）
void startPad13Ripple(int velocity) {
  if (pad13Ripples.size() >= maxRippleCount) {
    pad13Ripples.remove(0);
  }
  Pad13Ripple r = new Pad13Ripple();
  r.start(velocity);
  pad13Ripples.add(r);
}

// Pad14Ripple 開始（物理Pad8：全画面中心発動）
void startPad14Ripple(int velocity) {
  if (pad14Ripples.size() >= maxRippleCount) {
    pad14Ripples.remove(0);
  }
  Pad14Ripple r = new Pad14Ripple();
  r.start(velocity);
  pad14Ripples.add(r);
}

// Pad15Ripple 開始（物理Pad15：各象限中心発動・ハイライト）
void startPad15Ripple(int velocity) {
  if (pad15Ripples.size() >= maxRippleCount) {
    pad15Ripples.remove(0);
  }
  Pad15Ripple r = new Pad15Ripple();
  r.start(velocity);
  pad15Ripples.add(r);
}

// Pad16Ripple 開始（物理Pad16：全画面中心発動・ハイライト）
void startPad16Ripple(int velocity) {
  if (pad16Ripples.size() >= maxRippleCount) {
    pad16Ripples.remove(0);
  }
  Pad16Ripple r = new Pad16Ripple();
  r.start(velocity);
  pad16Ripples.add(r);
}

// 左上象限のタイルを4方向に反転して全画面に描く
// ★pushMatrix/scale で4回描く代わりに、座標とテクスチャの向きを反転して1回でまとめて描く
void drawSymmetry4Way() {
  if (plx3dActive()) { plx3dDraw(); return; } // ★PLX_3D 奥行き（TILT / DEPTH / FOG / ORBIT がすべて 0 なら今までどおり平面）
  drawTileLayers(g, false);
}

// ★波紋で重ねるタイル（1フレーム1回だけ集める）
IntList ovNormTile = new IntList(), ovNormImg = new IntList(); // Pad7 / Pad8（通常）
IntList ovHiTile = new IntList(),   ovHiImg = new IntList();   // Pad15 / Pad16（ハイライト）

void collectRippleOverlays() {
  ovNormTile.clear(); ovNormImg.clear();
  ovHiTile.clear();   ovHiImg.clear();
  boolean any = pad13Ripples.size() + pad14Ripples.size() + pad15Ripples.size() + pad16Ripples.size() > 0;
  if (!any) return;

  for (int i = 0; i < tiles.size(); i++) {
    Tile t = tiles.get(i);
    for (int j = 0; j < pad13Ripples.size(); j++) {
      Object r = pad13Ripples.get(j);
      if (r instanceof Pad13Ripple) {
        int o = ((Pad13Ripple) r).overlayFor(t);
        if (o >= 0) { ovNormTile.append(i); ovNormImg.append(o); }
      }
    }
    for (int j = 0; j < pad14Ripples.size(); j++) {
      Object r = pad14Ripples.get(j);
      if (r instanceof Pad14Ripple) {
        int o = ((Pad14Ripple) r).overlayFor(t);
        if (o >= 0) { ovNormTile.append(i); ovNormImg.append(o); }
      }
    }
    for (int j = 0; j < pad15Ripples.size(); j++) {
      Object r = pad15Ripples.get(j);
      if (r instanceof Pad15Ripple) {
        int o = ((Pad15Ripple) r).overlayFor(t);
        if (o >= 0) { ovHiTile.append(i); ovHiImg.append(o); }
      }
    }
    for (int j = 0; j < pad16Ripples.size(); j++) {
      Object r = pad16Ripples.get(j);
      if (r instanceof Pad16Ripple) {
        int o = ((Pad16Ripple) r).overlayFor(t);
        if (o >= 0) { ovHiTile.append(i); ovHiImg.append(o); }
      }
    }
  }
}

// タイル1枚ぶんの四角を出す
// toBuffer = false：画面に4面ミラーで4枚 / true：CC#045 用バッファに縦横入れ替えの位置で1枚
void emitTile(PGraphics pg, Tile t, int idx, boolean toBuffer) {
  if (idx < 0) return;
  if (toBuffer) {
    capAtlas.quad(pg, idx, t.py(), t.px(), t.ph(), t.pw(), false, false);
    return;
  }
  float x = t.px(), y = t.py(), w = t.pw(), h = t.ph();
  capAtlas.quad(pg, idx, x,             y,             w, h, false, false); // 左上
  capAtlas.quad(pg, idx, OUT_W - x - w, y,             w, h, true,  false); // 右上（左右反転）
  capAtlas.quad(pg, idx, x,             OUT_H - y - h, w, h, false, true ); // 左下（上下反転）
  capAtlas.quad(pg, idx, OUT_W - x - w, OUT_H - y - h, w, h, true,  true ); // 右下
}

// タイル本体 → 波紋（通常）→ 波紋（ハイライト）をそれぞれ1回でまとめて描く
// （タイル同士は重ならないので、今までの「1枚ずつ本体＋波紋」と見た目は同じ）
void drawTileLayers(PGraphics pg, boolean toBuffer) {
  pg.pushStyle();
  pg.noStroke();
  pg.blendMode(BLEND);

  // タイル本体（反転は CC#009 タイルのフィルターの6段目でかける）
  pg.tint(255, mainImageAlpha);
  capAtlas.begin(pg, false);
  for (int i = 0; i < tiles.size(); i++) emitTile(pg, tiles.get(i), tiles.get(i).img, toBuffer);
  capAtlas.end(pg);

  collectRippleOverlays();

  // Pad7 / Pad8 の波紋（通常）
  if (ovNormTile.size() > 0) {
    pg.tint(255, rippleAlpha);
    capAtlas.begin(pg, false);
    for (int k = 0; k < ovNormTile.size(); k++) emitTile(pg, tiles.get(ovNormTile.get(k)), ovNormImg.get(k), toBuffer);
    capAtlas.end(pg);
  }

  // Pad15 / Pad16 の波紋（ハイライト：加算で2回）
  if (ovHiTile.size() > 0) {
    pg.blendMode(ADD);
    pg.tint(255, rippleAlpha * 0.7);
    capAtlas.begin(pg, false);
    for (int k = 0; k < ovHiTile.size(); k++) emitTile(pg, tiles.get(ovHiTile.get(k)), ovHiImg.get(k), toBuffer);
    capAtlas.end(pg);
    pg.tint(255, rippleAlpha * 0.35);
    capAtlas.begin(pg, false);
    for (int k = 0; k < ovHiTile.size(); k++) emitTile(pg, tiles.get(ovHiTile.get(k)), ovHiImg.get(k), toBuffer);
    capAtlas.end(pg);
    pg.blendMode(BLEND);
  }

  pg.noTint();
  pg.popStyle();
}

void drawPsychedelicOverlay() {
  if (dotDisplayCount <= 0) return;

  float alphaBase = constrain(dotLayerAlpha, 0, 255);
  if (alphaBase <= 0.01) return;

  float t = frameCount * 0.03 * dotOrbitSpeed;
  int orbCount = dotDisplayCount;
  float linearMix = constrain(orbLinearAmount, 0, 1);
  float regularMix = constrain(orbRegularAmount, 0, 1);

  float lineTravel = width * 1.3;
  float lineYSpread = height * 0.55;

  int laneCount = max(3, min(12, orbCount));
  float laneStep = height / float(laneCount + 1);

  // ★オーブ全体にまとめてかける透明度（合成モードごとの少しの差も含む）
  float modeMul = 1.0;
  if (orbBlendMode == SOFT_LIGHT) modeMul = 0.95;
  else if (orbBlendMode == DIFFERENCE) modeMul = 0.96;
  else if (orbBlendMode == ADD) modeMul = 0.94;
  orbCompositeAlpha = alphaBase * modeMul;

  // ★奥行き：pass 0 = 奥（orbBuffer・動画の後ろ）/ pass 1 = 手前（orbFrontBuffer・動画の前）
  float depthTime = millis() / 1000.0 * ORB_DEPTH_SPEED;

  // ★奥から手前の順に並べる（手前のオーブが奥のオーブを隠すように）
  if (orbZ.length < orbCount) { orbZ = new float[orbCount]; orbOrder = new int[orbCount]; }
  for (int i = 0; i < orbCount; i++) {
    orbZ[i] = ORB_DEPTH ? sin(depthTime + i * GOLDEN_ANGLE) : 0;
    orbOrder[i] = i;
  }
  for (int i = 1; i < orbCount; i++) { // 数が少ない（最大36）ので単純な並べ替え
    int v = orbOrder[i];
    int j = i - 1;
    while (j >= 0 && orbZ[orbOrder[j]] > orbZ[v]) { orbOrder[j + 1] = orbOrder[j]; j--; }
    orbOrder[j + 1] = v;
  }
  for (int pass = 0; pass < (ORB_DEPTH ? 2 : 1); pass++) {
    PGraphics pg = (pass == 0) ? orbBuffer : orbFrontBuffer;
    pg.beginDraw();
    pg.clear(); // 透明でリセット（ここにオーブだけを描く）
    pg.imageMode(CENTER);
    pg.blendMode(BLEND); // ★オーブ同士は普通に重ねる（手前が奥を隠す）。合成モードは全体を重ねる時にかける

    for (int oi = 0; oi < orbCount; oi++) {
      int idx = orbOrder[oi]; // ★奥から手前の順
      float a = t * (0.8 + idx * 0.07);

      float circularX = width * 0.5 + cos(a + idx) * (width * 0.35);
      float circularY = height * 0.5 + sin(a * 1.3 + idx * 0.6) * (height * 0.35);

      float phaseLinear = (t * 0.55 + idx * 0.18) % TWO_PI;
      float lineProgress = phaseLinear / TWO_PI;
      float linearX = -width * 0.15 + lineProgress * lineTravel;
      float linearY = map(idx, 0, max(1, orbCount - 1),
        height * 0.5 - lineYSpread * 0.5,
        height * 0.5 + lineYSpread * 0.5
      );

      float mix1X = lerp(circularX, linearX, linearMix);
      float mix1Y = lerp(circularY, linearY, linearMix);

      int lane = idx % laneCount;
      float laneY = laneStep * (lane + 1);

      float p = t * (0.72 + lane * 0.015) + idx * 0.22;

      float regularX = width * 0.5 + sin(p) * (width * 0.34) + sin(p * 3.0) * (width * 0.045);
      float regularY = laneY + sin(p * 2.0) * (laneStep * 0.42);

      float mix2X = lerp(mix1X, regularX, regularMix);
      float mix2Y = lerp(mix1Y, regularY, regularMix);

      // =====================================================
      // CC#026 円運動・フィボナッチ螺旋を適用
      // =====================================================
      PVector fibonacciPos = applyCircularFibonacciMotion(mix2X, mix2Y, idx, t, circularFibonacciStrength);
      float finalX = fibonacciPos.x;
      float finalY = fibonacciPos.y;

      // =====================================================
      // CC#025 幾何学補正をここで適用
      // =====================================================
      finalX = applyGeometryCorrection(finalX, geometryGridSpacing, geometryCorrectionAmount);
      finalY = applyGeometryCorrection(finalY, geometryGridSpacing, geometryCorrectionAmount);

      float baseS = (120 + sin(a * 2.1) * 20) * dotSizeMul;
      float drawS = baseS * orbSingleSizeBoost;

      // ★奥行き：z = -1（一番奥）〜 1（一番手前）を、オーブごとにずらしてゆっくり行き来
      //   front = 動画より手前にいる割合（通り抜ける所だけ 0〜1 でなめらかに入れ替わる）
      float depthShade = 1.0; // ★奥ほど暗く（透かさない）
      float front = 0.0;
      if (ORB_DEPTH) {
        float z = orbZ[idx];
        float near = (z + 1) * 0.5;
        drawS *= lerp(ORB_DEPTH_SCALE_FAR, ORB_DEPTH_SCALE_NEAR, near);
        depthShade = lerp(ORB_DEPTH_ALPHA_FAR, 1.0, near);
        front = smoothstep01((z + ORB_DEPTH_FADE) / (2 * ORB_DEPTH_FADE));
      }
      float passAlpha = (pass == 0) ? (1.0 - front) : front;
      if (passAlpha <= 0.002) continue;

      // ★Dot / Flower（CC#019）。オーブごとに別の画像を使う（全54枚 / 49枚から散らして選ぶ）
      PImage dotImg = dotImgs[(idx * 17) % ORB_DOT_COUNT];
      PImage flowerImg = flowerImgs[(idx * 17) % ORB_FLOWER_COUNT];
      float fw = orbFlowerWeight(idx);

      color tc = orbSingleTintForIndex(idx, orbOriginalMix);
      color drawTint = color(red(tc) * depthShade, green(tc) * depthShade, blue(tc) * depthShade);
      // ★1つずつは不透明で描く（通り抜ける所だけ奥⇔手前でなめらかに入れ替え）
      float tintAlpha = 255 * passAlpha;

      // ★ゆっくり自転（偶数番は右回り・奇数番は左回り、初期角度は少しずつずらす）
      float spinDir = (idx % 2 == 0) ? 1.0 : -1.0;
      float spin = radians(DOT_SPIN_DEG_PER_SEC) * (frameCount / (float)FPS) * spinDir
                   + idx * GOLDEN_ANGLE;

      pg.pushMatrix();
      pg.translate(finalX, finalY);
      pg.rotate(spin);
      // 入れ替わりの途中だけ、Dot と Flower を重ねてクロスフェード
      drawOrbImage(pg, dotImg, drawS, drawTint, tintAlpha * (1.0 - fw));
      drawOrbImage(pg, flowerImg, drawS, drawTint, tintAlpha * fw);
      pg.noTint();
      pg.popMatrix();
    }

    pg.blendMode(BLEND);
    pg.imageMode(CORNER);

    // ★CC#030 ブラー（グローの前）
    applyOrbBlur(pg);

    // ★CC#008 グローはこのオーブバッファだけにかける
    if (glowAmount > 0.001 && glowShader != null) {
      glowShader.set("texOffset", 1.0 / (float)OUT_W, 1.0 / (float)OUT_H);
      glowShader.set("glowStrength", glowAmount);
      glowShader.set("threshold", 0.35);
      pg.filter(glowShader);
    }

    pg.endDraw();
  }

  // オーブバッファをメイン画面に合成
  // ★カレイドから外す時は、ここでは合成せず draw() の最後（カレイドの後）で合成する
  // ★カレイドが ON の時は、オーブにも別にカレイドをかけてから draw() の最後で合成する
  if (!orbsExcludeKaleido && !kaleidoActive()) {
    drawOrbLayer(orbBuffer, 0, 0, width, height);
  }
}

float[] orbZ = new float[0];
int[] orbOrder = new int[0];

// ★オーブのバッファを画面に重ねる（透明度 CC#011 と合成モードはここで全体にかける）
void drawOrbLayer(PGraphics ob, float x, float y, float w, float h) {
  pushStyle();
  blendMode(orbBlendMode);
  tint(255, orbCompositeAlpha);
  image(ob, x, y, w, h);
  noTint();
  blendMode(BLEND);
  popStyle();
}

void updateGridMetrics() {
  GridPreset p = presets[presetIndex];

  // ★短い辺を shortCount マスに分け、長い辺はマスがほぼ正方形になる数にする
  //   （どの画面の形・解像度でも、画面に対するマスの大きさが同じ）
  float cell = min(QUAD_W, QUAD_H) / (float)p.shortCount;
  int cols = max(1, round(QUAD_W / cell));
  int rows = max(1, round(QUAD_H / cell));

  if (portraitMode) {
    gridCols = rows;   // ★ 縦モード時はcols/rowsを入れ替え
    gridRows = cols;
  } else {
    gridCols = cols;
    gridRows = rows;
  }

  cellW = QUAD_W / (float)gridCols;
  cellH = QUAD_H / (float)gridRows;
}

void setGridPreset(int idx) {
  if (idx < 0 || idx >= presets.length) return;
  presetIndex = idx;
  rebuildTilesPreservePalette();
}

void resetTiles() {
  tiles.clear();
  updateGridMetrics();
  occupied = new boolean[gridCols][gridRows];
  placeTilesWithPalette(singleColorWeights(currentColor));
}

// グリッドを作り直すときは、今の画面の色の比率を引き継ぐ
// （作り直すと既存の波紋は対象タイルが消えるため、その時点で描かれなくなる）
void rebuildTilesPreservePalette() {
  HashMap<String, Float> weights = capturePaletteWeights();
  tiles.clear();
  updateGridMetrics();
  occupied = new boolean[gridCols][gridRows];
  placeTilesWithPalette(weights);
}

void placeTilesWithPalette(HashMap<String, Float> weights) {
  for (int y = 0; y < gridRows; y++) {
    for (int x = 0; x < gridCols; x++) {
      if (occupied[x][y]) continue;

      boolean tryLarge = random(1) < lcLargeTileProb;

      if (tryLarge && canPlaceLarge(x, y)) {
        String group = chooseColorByWeights(weights);
        int img = getNextImage120(group);

        if (img >= 0) {
          markOccupied(x, y, 2, 2);
          tiles.add(new Tile(x, y, 2, img, group));
        } else {
          String groupS = chooseColorByWeights(weights);
          int imgS = getNextImage60(groupS);
          if (imgS >= 0) {
            markOccupied(x, y, 1, 1);
            tiles.add(new Tile(x, y, 1, imgS, groupS));
          }
        }
      } else {
        String group = chooseColorByWeights(weights);
        int img = getNextImage60(group);
        if (img >= 0) {
          markOccupied(x, y, 1, 1);
          tiles.add(new Tile(x, y, 1, img, group));
        }
      }
    }
  }
}

boolean canPlaceLarge(int x, int y) {
  return x + 1 < gridCols && y + 1 < gridRows &&
    !occupied[x][y] &&
    !occupied[x + 1][y] &&
    !occupied[x][y + 1] &&
    !occupied[x + 1][y + 1];
}

void markOccupied(int x, int y, int w, int h) {
  for (int dx = 0; dx < w; dx++) {
    for (int dy = 0; dy < h; dy++) {
      occupied[x + dx][y + dy] = true;
    }
  }
}

HashMap<String, Float> singleColorWeights(String group) {
  HashMap<String, Float> weights = new HashMap<String, Float>();
  for (int i = 0; i < colorGroups.length; i++) weights.put(colorGroups[i], 0.0);
  weights.put(group, 1.0);
  return weights;
}

HashMap<String, Float> capturePaletteWeights() {
  HashMap<String, Float> weights = new HashMap<String, Float>();
  for (int i = 0; i < colorGroups.length; i++) weights.put(colorGroups[i], 0.0);

  if (tiles.size() == 0) {
    weights.put(currentColor, 1.0);
    return weights;
  }

  float total = 0.0;
  for (int i = 0; i < tiles.size(); i++) {
    Tile t = tiles.get(i);
    float area = t.areaCells();
    weights.put(t.colorGroup, weights.get(t.colorGroup) + area);
    total += area;
  }

  if (total <= 0.0) {
    weights.put(currentColor, 1.0);
    return weights;
  }

  for (int i = 0; i < colorGroups.length; i++) {
    String g = colorGroups[i];
    weights.put(g, weights.get(g) / total);
  }
  return weights;
}

String chooseColorByWeights(HashMap<String, Float> weights) {
  float total = 0.0;
  for (int i = 0; i < colorGroups.length; i++) total += weights.get(colorGroups[i]);
  if (total <= 0.0) return currentColor;

  float r = random(total);
  float acc = 0.0;
  for (int i = 0; i < colorGroups.length; i++) {
    String g = colorGroups[i];
    acc += weights.get(g);
    if (r <= acc) return g;
  }
  return currentColor;
}

void initGroupIndices() {
  for (int i = 0; i < colorGroups.length; i++) {
    groupIndex60.put(colorGroups[i], 0);
    groupIndex120.put(colorGroups[i], 0);
  }
}

// ★次に使う CAP 画像（アトラスの番号を返す。並び・使い切りの判定は今までどおり）
//   CAP_60_色_xxxx.jpg / CAP_120_色_xxxx.jpg の xxxx 番目 ＝ アトラスの決まった位置
int getNextImage60(String group) {
  int idx = groupIndex60.get(group);
  int max = getMaxCount(group, 60);
  if (idx >= max) idx = 0;
  if (idx + 1 >= max) colorExhausted.put(group, true); // ★最後の1枚を使った

  int img = capAtlas.index(60, group, idx);
  groupIndex60.put(group, idx + 1);
  return img;
}

int getNextImage120(String group) {
  int idx = groupIndex120.get(group);
  int max = getMaxCount(group, 120);
  if (idx >= max) idx = 0;
  if (idx + 1 >= max) colorExhausted.put(group, true); // ★最後の1枚を使った

  int img = capAtlas.index(120, group, idx);
  groupIndex120.put(group, idx + 1);
  return img;
}

// dataフォルダ内の CAP_60_色_xxxx.jpg / CAP_120_色_xxxx.jpg の枚数
// ※ファイルが足りないと赤(60)/青(120)の単色タイルが表示される
int getMaxCount(String group, int sizeType) {
  if (sizeType == 60) {
    if (group.equals("BLUE")) return 412;
    if (group.equals("GRAY")) return 470;
    if (group.equals("GREEN")) return 458;
    if (group.equals("OR")) return 489;
    if (group.equals("PINK")) return 387;
    if (group.equals("RED")) return 491;
  } else {
    if (group.equals("BLUE")) return 412;
    if (group.equals("GRAY")) return 470;
    if (group.equals("GREEN")) return 458;
    if (group.equals("OR")) return 228;
    if (group.equals("PINK")) return 387;
    if (group.equals("RED")) return 491;
  }
  return 1;
}

String randomGroupFromSix() {
  return colorGroups[int(random(colorGroups.length))];
}

// 波紋用の色（GRAYを除く5色）
String randomStrongGroup() {
  String[] strongGroups = { "BLUE", "GREEN", "OR", "PINK", "RED" };
  return strongGroups[int(random(strongGroups.length))];
}

// =====================================================
// ★色の自動切り替え
// =====================================================
boolean isColorExhausted(String group) {
  Boolean b = colorExhausted.get(group);
  return b != null && b;
}

// 次の色へ（その色の画像は最初から使う）
void advanceToNextColor() {
  int i = 0;
  for (int k = 0; k < colorGroups.length; k++) {
    if (colorGroups[k].equals(currentColor)) { i = k; break; }
  }
  String next = colorGroups[(i + 1) % colorGroups.length];

  colorExhausted.put(currentColor, false);
  groupIndex60.put(next, 0);
  groupIndex120.put(next, 0);
  colorExhausted.put(next, false);

  currentColor = next;
  accentColor = next;
  lastBaseColor = next;
  println("色を自動切り替え → " + next);
}

// 入れ替え：まだ違う色のマスを優先して target 色へ（全部同じ色なら普通にランダム）
void replaceTilesPreferOtherColor(String targetColor, int amount) {
  if (tiles.size() == 0) return;

  ArrayList<Tile> others = new ArrayList<Tile>();
  for (int i = 0; i < tiles.size(); i++) {
    Tile t = tiles.get(i);
    if (!t.colorGroup.equals(targetColor)) others.add(t);
  }

  if (others.size() == 0) {
    replaceRandomTilesWithColor(targetColor, amount);
    return;
  }

  int n = min(amount, others.size());
  for (int k = 0; k < n; k++) {
    Tile t = others.remove(int(random(others.size())));
    int newImg = (t.span == 1) ? getNextImage60(targetColor) : getNextImage120(targetColor);
    if (newImg >= 0) {
      t.img = newImg;
      t.colorGroup = targetColor;
    }
  }
  // 残りの回数は全体からランダム（画像の入れ替わり感を保つ）
  if (amount > n) replaceRandomTilesWithColor(targetColor, amount - n);
}

void injectAccentThenSwitchBase(String targetColor, int amount) {
  accentColor = targetColor;
  replaceRandomTilesWithColor(targetColor, amount);
  currentColor = targetColor;
}

void replaceRandomTilesWithColor(String targetColor, int amount) {
  if (tiles.size() == 0) return;
  amount = constrain(amount, 1, tiles.size());

  for (int n = 0; n < amount; n++) {
    int idx = int(random(tiles.size()));
    Tile t = tiles.get(idx);
    int newImg = (t.span == 1) ? getNextImage60(targetColor) : getNextImage120(targetColor);
    if (newImg >= 0) {
      t.img = newImg;
      t.colorGroup = targetColor;
    }
  }
}

// =====================================================
// ★背景の無数の星（CC#010 を 0 にした時）
// =====================================================
// 起動時に1回だけ、星の位置・大きさ・明るさ・色が変わる速さを決めておく
// （画面を回しても角が空かないよう、対角線の大きさの正方形にばらまく）
void makeGalaxy() {
  int D = ceil(sqrt(OUT_W * OUT_W + OUT_H * OUT_H));
  sX = new float[GALAXY_FIELD_COUNT];
  sY = new float[GALAXY_FIELD_COUNT];
  sSize = new float[GALAXY_FIELD_COUNT];
  sBright = new float[GALAXY_FIELD_COUNT];
  sSpeed = new float[GALAXY_FIELD_COUNT];
  sPhase = new float[GALAXY_FIELD_COUNT];
  // ほとんどは暗く小さく、たまに明るく大きいものがある。形は四角（ピクセルが見える大きさ）
  for (int i = 0; i < GALAXY_FIELD_COUNT; i++) {
    float k = pow(random(1), 3.0);
    sX[i] = int(random(D)) - D * 0.5;
    sY[i] = int(random(D)) - D * 0.5;
    sSize[i] = round(lerp(STAR_MIN_PX, STAR_MAX_PX, k));
    sBright[i] = lerp(60, 255, k);
    sSpeed[i] = TWO_PI / random(STAR_COLOR_PERIOD_MIN, STAR_COLOR_PERIOD_MAX);
    sPhase[i] = random(TWO_PI);
  }
  galaxyReady = true;

  // ほんのりまたたく星（画面上の決まった位置で明るさだけ変わる）
  twX = new float[GALAXY_TWINKLE_COUNT];
  twY = new float[GALAXY_TWINKLE_COUNT];
  twSpeed = new float[GALAXY_TWINKLE_COUNT];
  twPhase = new float[GALAXY_TWINKLE_COUNT];
  twSize = new float[GALAXY_TWINKLE_COUNT];
  for (int i = 0; i < GALAXY_TWINKLE_COUNT; i++) {
    twX[i] = random(OUT_W);
    twY[i] = random(OUT_H);
    twSpeed[i] = random(0.3, 0.8);
    twPhase[i] = random(TWO_PI);
    twSize[i] = round(random(STAR_MIN_PX + 1, STAR_MAX_PX + 1));
  }
}

void updateGalaxy() {
  // CC#010 が下の GALAXY_SHOW_BELOW より下で出てくる（未操作の時は 255 なので出ない）
  float tileA = mainImageAlpha / 255.0;
  float target = 1.0 - constrain(tileA / GALAXY_SHOW_BELOW, 0, 1);
  // ★CC#005：0 で出ない → 半分で最大 → 127 で星だけ消える（動画は半分から上は最大のまま）
  target *= starFaderAmount;
  galaxyAmount = lerp(galaxyAmount, target, 0.05);
  if (galaxyAmount < 0.002) galaxyAmount = 0;
  galaxyAngle += GALAXY_ROT_SPEED / FPS;
}

void drawGalaxy() {
  if (galaxyAmount <= 0 || !galaxyReady) return;
  float sec = millis() / 1000.0;
  pushStyle();
  pushMatrix();
  blendMode(BLEND);
  noStroke();
  translate(width * 0.5, height * 0.5);
  if (GALAXY_ROT_SPEED != 0) rotate(galaxyAngle);
  // 星1つずつ：白 ⇔ グレーをゆっくり行き来する
  for (int i = 0; i < GALAXY_FIELD_COUNT; i++) {
    float f = 0.5 - 0.5 * cos(sec * sSpeed[i] + sPhase[i]); // 0 = 白 / 1 = グレー
    float v = lerp(255, STAR_GRAY, f);
    fill(v, sBright[i] * galaxyAmount);
    rect(sX[i], sY[i], sSize[i], sSize[i]);
  }
  popMatrix();

  // ほんのりまたたく星
  noStroke();
  for (int i = 0; i < GALAXY_TWINKLE_COUNT; i++) {
    float tw = 1.0 - GALAXY_TWINKLE_DEPTH * (0.5 + 0.5 * sin(sec * twSpeed[i] + twPhase[i]));
    fill(255, 200 * tw * galaxyAmount);
    rect(int(twX[i]), int(twY[i]), twSize[i], twSize[i]); // 四角
  }
  blendMode(BLEND);
  popStyle();
}

// =====================================================
// ★動画を円の軌道で動かす（CC#029）
// =====================================================
void updateMovieOrbit() {
  float v = lcCC[LC_CC_MOVIE_ORBIT];
  // 回すと半径がだんだん大きくなって軌道に入り、0 でだんだん小さくなって真ん中へ戻る
  float targetR = (v > 0.001) ? MOVIE_ORBIT_RADIUS : 0;
  movieOrbitRadius = lerp(movieOrbitRadius, targetR, MOVIE_ORBIT_EASE);
  if (v > 0.001) {
    movieOrbitAngle += pow(v, 2.0) * MOVIE_ORBIT_MAX_SPEED; // 低速を細かく調整できるカーブ
    if (movieOrbitAngle > TWO_PI) movieOrbitAngle -= TWO_PI;
  } else if (movieOrbitRadius < 0.0005) {
    movieOrbitRadius = 0;
    movieOrbitAngle = 0;
  }
}

// =====================================================
// ★オーブのブラー（CC#030）
// =====================================================
void applyOrbBlur(PGraphics pg) {
  if (orbBlurStep <= 0 || orbBlurShader == null) return;
  int k = orbBlurStep;
  float ang = radians(ORB_BLUR_ANGLE[k]);
  orbBlurShader.set("blurType", ORB_BLUR_TYPE[k]);
  orbBlurShader.set("amount", ORB_BLUR_AMOUNT[k]);
  orbBlurShader.set("dir", cos(ang), sin(ang));
  orbBlurShader.set("aspect", (float)pg.width / (float)pg.height);
  orbBlurShader.set("keep", ORB_BLUR_KEEP[k]);
  pg.filter(orbBlurShader);
}

// =====================================================
// ★オーブ画像の下準備（起動時に1回）
// =====================================================
// PNG の透明な部分にも色が入っていて、縮める時・GPU が描く時にその色がフチに混ざり、輪郭の線に見える。
// → 透明度を考えて縮め（premultiply → 縮小 → 戻す）、透明な部分の色をフチの色で埋めておく
void prepareOrbImage(PImage img) {
  img.format = ARGB;
  if (max(img.width, img.height) > ORB_MAX_SIDE) {
    premultiply(img, true);
    if (img.width >= img.height) img.resize(ORB_MAX_SIDE, 0);
    else img.resize(0, ORB_MAX_SIDE);
    premultiply(img, false);
  }
  bleedTransparentColor(img, 3);
}

// forward = true：色に透明度をかける / false：元に戻す
void premultiply(PImage img, boolean forward) {
  img.loadPixels();
  int[] px = img.pixels;
  for (int i = 0; i < px.length; i++) {
    int c = px[i];
    int a = (c >>> 24) & 0xFF;
    int r = (c >> 16) & 0xFF, g = (c >> 8) & 0xFF, b = c & 0xFF;
    if (forward) {
      r = r * a / 255; g = g * a / 255; b = b * a / 255;
    } else if (a > 0) {
      r = min(255, r * 255 / a); g = min(255, g * 255 / a); b = min(255, b * 255 / a);
    }
    px[i] = (a << 24) | (r << 16) | (g << 8) | b;
  }
  img.updatePixels();
}

// 透明な部分（ほぼ透明）の色を、となりの見えている色で埋める（passes ピクセルぶん外へ広げる）。透明度はそのまま
void bleedTransparentColor(PImage img, int passes) {
  img.loadPixels();
  int w = img.width, h = img.height;
  int[] px = img.pixels;
  boolean[] solid = new boolean[px.length];
  for (int i = 0; i < px.length; i++) solid[i] = ((px[i] >>> 24) & 0xFF) > 8;
  for (int p = 0; p < passes; p++) {
    boolean[] next = solid.clone();
    int[] src = px.clone();
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        int i = y * w + x;
        if (solid[i]) continue;
        int r = 0, g = 0, b = 0, n = 0;
        for (int dy = -1; dy <= 1; dy++) {
          int yy = y + dy;
          if (yy < 0 || yy >= h) continue;
          for (int dx = -1; dx <= 1; dx++) {
            int xx = x + dx;
            if (xx < 0 || xx >= w || (dx == 0 && dy == 0)) continue;
            int j = yy * w + xx;
            if (!solid[j]) continue;
            int c = src[j];
            r += (c >> 16) & 0xFF; g += (c >> 8) & 0xFF; b += c & 0xFF; n++;
          }
        }
        if (n > 0) {
          int a = (px[i] >>> 24) & 0xFF;
          px[i] = (a << 24) | ((r / n) << 16) | ((g / n) << 8) | (b / n);
          next[i] = true;
        }
      }
    }
    solid = next;
  }
  img.updatePixels();
}

// =====================================================
// ★nanoPAD2 Scene2（2026-11-25 Arduino を外した後）
// =====================================================
//  ・パッドの並びは Scene1 と同じ
//    パッド4・5・6・12・13・14 = マスのサイズ（Scene1 と同じ）
//    パッド7・8・15・16       = 波紋（Scene1 と同じ）
//    パッド1・2・3・9・10・11 = 何もしない（前は Arduino のリレーだった）
//  ・Scene2 のパッド9〜16 は、そのままだと Scene1 と同じノート番号なので区別できない
//    Korg Kontrol Editor で Scene2 の MIDI チャンネルを 2 にすると全部のパッドが区別できる
final int SCENE2_CHANNEL = 1;    // MIDI ch2（0 = ch1, 1 = ch2 …）。-1 でチャンネルでは見分けない

// Scene2 で何もしないパッド（前はリレー）
final int[] SCENE2_BLANK_PADS = { 1, 2, 3, 9, 10, 11 };

// Scene2 のパッド番号（1〜16）。Scene2 でなければ -1
int scene2PadNumber(int channel, int pitch) {
  boolean byChannel = SCENE2_CHANNEL >= 0 && channel == SCENE2_CHANNEL;
  for (int i = 0; i < PAD_PITCHES_NOTE2_REF.length; i++) {
    if (PAD_PITCHES_NOTE2_REF[i] != pitch) continue;
    // チャンネルが Scene2、または Scene1 と重ならないノート番号なら Scene2
    if (byChannel || !pitchToPad.containsKey(pitch)) return i + 1;
  }
  return -1;
}

void handleScene2Pad(int pad, int velocity) {
  for (int i = 0; i < SCENE2_BLANK_PADS.length; i++) {
    if (SCENE2_BLANK_PADS[i] == pad) return; // 何もしない
  }
  handleScene1Pad(pad, velocity); // マスのサイズ・波紋は Scene1 と同じ
}

// =====================================================
// ★CC#012 の BPM の割り振り
// =====================================================
final int SLIDER_BPM_MIN = 60;   // スライダー 0〜1 の時
final int SLIDER_BPM_MAX = 180;  // スライダー 127 の時

int bpmFromSlider(int raw) {
  if (raw <= 1) return SLIDER_BPM_MIN;
  return round(SLIDER_BPM_MIN + (SLIDER_BPM_MAX - SLIDER_BPM_MIN) * (raw - 1) / 126.0);
}
