# Elastic & Liquid iOS UI Motion Specification

高フレームレート収録（`886×1794 px` / `59.54 fps` / `12.85s`）からのフレーム単位実測データ、および同文法に基づく **Cute Elastic 拡張パターン（5–9）** の仕様です。

> **iOS `pt` 換算基準**: 動画幅 `886px` を標準的なiPhone論理幅 **`393pt`**（iPhone 15/16 Pro相当）に正規化した目安値（**`1px ≈ 0.444pt`**）を併記しています。iPadやPlus/Maxサイズでは幅比率でスケーリングしてください。

---

## Color Palette (Sampled from Reference Motion + Pastel Extensions)

| 用途 | HEX / RGB目安 | SwiftUI `Color` 推奨表現 |
| :--- | :--- | :--- |
| ホーム背景（上〜下） | `#F6ECF9` 〜 `#FDF6FC` | 淡いラベンダー〜ローズの縦 `LinearGradient` |
| シート背景（上〜下） | `#FCE9F6` 〜 `#FEF3FB` | 淡いローズ／ラベンダー系縦 `LinearGradient` |
| 背面スクリム減光 | `RGB [245,230,242]` → `[194,182,201]` | `Color.black.opacity(0.20)`（背景縮小なし） |
| ソフトラベンダー面 | `#E5DCF5` | `Color(red: 0.898, green: 0.863, blue: 0.961)`（Dock `+` / トラック用） |
| テキスト判定アクセント | `#644694` | 下線および飛翔オーブのパープル |
| リマインダー / トーストピル | `#674CB0` 〜 `#654CB0` | 展開時の濃パープル |
| リキッドピル面（白ガラス） | `#F4F4F6` | iOS 26+ は `.glassEffect()`、旧OSは薄白＋微細白リム＋ソフトシャドウ |
| 破壊的アクション（「捨てる」） | `#8B202C`（中央値） / `#A00C1A`（高彩度部） | 濃クリムゾン（`Color(red: 0.63, green: 0.05, blue: 0.10)` 系） |
| 保存アクション（「下書きに保存」） | `#000000`（濃墨） | `#191729`（ダークインク系） |
| 送信ボタン `↑`（非活性 → 活性） | `#A4A0AB` → `#191729` | 1文字目入力で遷移 |

---

## Motion Tokens (`ElasticMotion` Spring & Timing Summary)

| トークン名 | SwiftUI `Animation` | 用途 |
| :--- | :--- | :--- |
| `elasticArchOpen` | `.spring(response: 0.45, dampingFraction: 0.52)` | シート上端アーチ反発（凸→凹サグ減衰） |
| `liquidOpen` | `.spring(response: 0.45, dampingFraction: 0.50)` | リキッドピル1段目・2段目の展開（半周期 `~225ms`、減衰比 `~0.17`） |
| `liquidClose` | `.spring(response: 0.30, dampingFraction: 0.92)` | リキッドピルの収束（オーバーシュート無し） |
| `iconSpin` | `.spring(response: 0.28, dampingFraction: 0.72)` | `×` アイコンの90°回転（`+` を通過） |
| `pillExpand` | `.spring(response: 0.42, dampingFraction: 0.68)` | ベル → リマインダーピル展開（約 `2%` オーバーシュート） |
| `squishPress` | `.spring(response: 0.22, dampingFraction: 0.78)` | 押下時の横潰れ（`x: 1.07, y: 0.90`） |
| `squishRelease` | `.spring(response: 0.36, dampingFraction: 0.45)` | 離した瞬間のぷるんとした弾性戻り |
| `elasticTab` | `.spring(response: 0.40, dampingFraction: 0.62)` | Dock・タブ切替時の有機的追従 |
| `elasticTabFast / Slow` | `0.28 / 0.56` vs `0.44 / 0.64` | セグメントピル先行端 vs 追従端の伸縮差分 |
| `jellyPop` | `.spring(response: 0.46, dampingFraction: 0.52)` | カード追加・時差出現のスカッシュ＆ストレッチ |
| `rubberSnap` | `.spring(response: 0.44, dampingFraction: 0.48)` | ラバーバンド・ドラッグ解放時の反発復帰 |
| `sparkleBurst` | `.spring(response: 0.48, dampingFraction: 0.55)` | トグル押下時のハート跳ね上げ＋6粒スパークル拡散 |
| `toastOpen / toastClose` | `0.42 / 0.52` vs `0.28 / 0.92` | トーストのぷるん展開とゼロ・オーバーシュート格納 |
| `microFade` | `.easeOut(duration: 0.16)` | 送信ボタン有効化・ヘッダー文字退避/復帰 |

---

## Measured Patterns from Video (Patterns 1–4)

### Pattern 1: 弾性アーチ変形モーダルシート (`0.455s` – `1.180s`)
1. **トリガー＆背面減光 (`0.455s` – `0.730s`)**: 背面スケールは **`1.0x` 固定**。半透明スクリム（`opacity: 0.20`）が約 `250ms` でフェードイン。
2. **左端タグ退避 (`0.530s` – `0.630s`)**: 左端の縦型タブがシート上昇に合わせて上へ退避スライド（`offset(y: -135)`）。
3. **シート上端の弾性波 (`0.547s` – `1.180s`)**:
   * `0.588s`: `bow = +140.0px` (`~+62pt` 凸ピーク；定位置到達時は `~+40pt` 付近で十分有機的)
   * `0.830s`: `bow = -21.0px` (`~-9.3pt` 凹サグ・最大オーバーシュート)
   * `1.097s` → `1.180s`: `0px` → `+3.0px` (`~+1.3pt`) 後、静止。減衰比 $\zeta \approx 0.52$ 相当。

### Pattern 2: 送信ボタン有効化＆発射ポップ (`1.572s` – `1.730s`)
* 1文字目入力直後、`~158ms` で `#A4A0AB` → `#191729` へ補間。
* **拡張（送信発射）**: 送信タップ時は `↑` が `-18pt` 上方へ弾けながらフェードし、確定後は新規カードが `jellyPop` でリスト先頭へ飛び込む。

### Pattern 3: リアルタイムテキスト判定 → パーティクル飛翔 → ピル展開 (`4.563s` – `5.780s`)
* **判定デバウンス**: 入力停止から **`550ms`** 後に発動。
1. **下線ドロー (`230ms`)**: 認識トークン直下に左→右へ `#644694` 下線（`2.4pt` 太さ）を描画。
2. **オーブ凝縮 (`150ms + 33ms 溜め`)**: 右端で直径 `~8.5–9.5pt` の粒へ凝縮。
3. **放物線アーク飛翔 (`270ms`)**: 発射直後に文字列へ被らない低めホップ（制御点 `y: p0.y - 7pt`、`x: p0.x + (bell.x - p0.x) * 0.35`）を描いたのちベル中心へ急降下。直径は `~9.5pt → ~4.7pt` へテーパー縮小。
4. **ベル変態＆ピル展開 (`~467ms`)**: 着弾 `~50ms` 後に濃紫カプセルが右へ展開し、`pillExpand` で約 `2%` オーバーシュートして定常幅へ落ち着く。`.clipShape(Capsule())` で展開中のはみ出しを防ぐ。

### Pattern 4: リキッドキャンセルUI (`7.097s` – `9.58s`)
* **開く**: `×` が時計回りに90°回転（`+` を通過）→ 中央タイトルと右上トレイが退避 → 第1ピル（`+8pt` 揺れ）→ `75–110ms` 遅れて第2ピル（`+21pt` 揺れ）が分離展開。
* **閉じる**: 第2→第1が `liquidClose`（`dampingFraction: 0.92`、オーバーシュート無し）で再結合し、同時に右上トレイが復帰 → 第1が `[×]` へ格納完了した `~190ms` 後にタイトルが時間差復帰。

---

## Extended Cute Elastic Grammar (Patterns 5–9, Simulator-Verified)

### Pattern 5: スクイッシュ押し込み (`SquishyPillButtonStyle`)
* 押下中は `scaleEffect(x: 1.07, y: 0.90)`（大ボタンは `1.12x, 0.84y`）で面積を保ったまま潰れ、`brightness(-0.03)` で手触りを演出。離すと `dampingFraction: 0.45` でぷるんと反発する。

### Pattern 6: ゼリー・セグメントピル (`ElasticSegmentedBar`)
* **右移動**: `pillMinX`（左端）を遅いスプリング（`0.44 / 0.64`）、`pillMaxX`（右端）を速いスプリング（`0.28 / 0.56`）で駆動。左移動時は逆転させることで、移動中だけ白カプセルが進行方向へびよんと伸びる。
* 白カード上でも視認性を保つため、外周トラックには `softLavender.opacity(0.55)` を使用する。

### Pattern 7: ゼリー出現＆ラバーバンドカード (`JellyRubberCard`)
* リスト出現時は `appearIndex * 55ms` の時差で `scale(x: 0.90, y: 1.08) → (1.0, 1.0)` へ着地。
* ドラッグ時は漸近抵抗関数 $f(d) = \operatorname{sgn}(d) \cdot \frac{L \cdot |d|}{|d| + L}$（水平上限 $L_x = 42\text{pt}$, 垂直上限 $L_y = 34\text{pt}$）で変位・微傾き（`0.03°/pt`）と僅かな縦横伸縮を与え、離すと `rubberSnap`（`0.44 / 0.48`）で揺れ戻る。`ScrollView` 内で単独カードとして強く引く箇所では `highPriorityGesture` を使う。

### Pattern 8: スパークル・ポップトグル＆数字ロール (`SparklePopToggle`)
* ON 切替時にアイコンが `0.72x → 1.24x → 1.0x` と跳ね、同時に 6 個のパステル小円（60°間隔）が半径 `0 → 18pt` へ拡散しながら `5pt → 1.75pt` へ縮小消滅する。カウント表示は `.contentTransition(.numericText(countsDown: !isOn))` を使用する。

### Pattern 9: 浮遊ゼリー・トーストピル (`JellyToastPill`)
* `visible = true` の `70ms` 後に `expanded = true` を発火させ、小さな濃紫円（`0.78x`）から `toastOpen`（`0.42 / 0.52`）で横長の通知カプセルへ膨らむ。`.clipShape(Capsule())` により文字列が丸角を突き破らない。消去時は `toastClose`（`0.28 / 0.92`）で揺れずに畳む。
