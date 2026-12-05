# STARSWEEP — 星屑回収ロボの 3 面アクション

放棄された軌道都市「ヘイロー」を舞台にした、Godot 製の 2D 横スクロールアクションです。
整備ロボットのルミを操作し、3 つのセクターを突破して暴走した中枢コアを停止させます。

- キーボードだけで遊べる全 3 面構成
- オリジナルのチップチューン BGM 5 曲＋効果音 14 種
- 外部画像・外部音声素材なし（グラフィックは図形描画、音は生成 WAV）
- タイトル／ポーズ／ゲームオーバー／ステージクリア／エンディング／ベストスコア保存

## 動作環境

| 項目 | 内容 |
|---|---|
| エンジン | Godot **4.7.x**（4.7.2 で動作確認） |
| レンダラ | Compatibility |
| 入力 | キーボード |
| 解像度 | 960 × 540（ウィンドウ 1280 × 720、16:9） |

## 起動方法

1. Godot 4.7 を起動し、プロジェクトマネージャから `src/game/project.godot` を読み込みます。
2. 初回はアセットのインポートが走ります（数秒）。
3. **F5** でタイトルから開始します。

CLI の場合:

```bash
godot --path src/game
```

## ビルド（macOS / Windows / Linux / Web）

`src/game/tools/build.sh` で書き出します。macOS / Windows / Web はビルド確認済みです（macOS は実機起動のみ未確認）。Linux は今回追加したターゲットです。

| 出力先 | コマンド | 成果物 |
|---|---|---|
| macOS | `./tools/build.sh macos` | `build/macos/STARSWEEP.app` / `STARSWEEP-macos.zip` |
| Windows | `./tools/build.sh windows` | `build/windows/STARSWEEP.exe` / ZIP |
| Linux | `./tools/build.sh linux` | `build/linux/STARSWEEP.x86_64` / ZIP |
| Web | `./tools/build.sh web` | `build/web/index.html` / ZIP |
| 全部 | `./tools/build.sh all` | 上記すべて |

### 準備

- Godot **4.7.2** を用意し、`godot` を PATH に通すか `GODOT_BIN` を指定します。
- Export templates が無い場合は、初回だけ次を実行します（約 1.2 GB）。

```bash
cd src/game
./tools/build.sh macos --install-templates
```

### macOS

```bash
cd src/game
./tools/build.sh macos
```

- universal（Intel x86_64 ＋ Apple Silicon arm64）の `.app` を生成します。
- universal 書き出しのため、Project Settings の **Import ETC2 ASTC** を有効にしています。
- macOS 上では**アドホック署名**を自動で行います。
- Linux 上でもビルドできます（Godot 内蔵のアドホック署名）。実機起動確認は macOS で行ってください。
- Gatekeeper の警告が出る場合は、`.app` を右クリック→「開く」で起動できます。

Developer ID で署名する場合:

```bash
APPLE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
  ./tools/build.sh macos
```

公証（notarization）まで行う場合:

```bash
APPLE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
APPLE_ID="you@example.com" \
APPLE_TEAM_ID="TEAMID" \
APPLE_APP_PASSWORD="app-specific-password" \
  ./tools/build.sh macos
```

### Windows

```bash
./tools/build.sh windows
```

`build/windows/STARSWEEP.exe`（PCK 埋め込み）と ZIP を生成します。
未署名 EXE のため、初回は SmartScreen の警告が出る場合があります。
Linux / macOS からも書き出せるよう、EXE のアイコン・バージョン情報の書き換えは無効にしています。

### Linux

```bash
./tools/build.sh linux
```

`build/linux/STARSWEEP.x86_64`（PCK 埋め込み、実行権限つき）と ZIP を生成します。
Linux 実機でそのまま実行できます。

### Web

```bash
./tools/build.sh web
cd build/web
python3 -m http.server 8000
# ブラウザで http://localhost:8000/ を開く
```

- スレッド無効の静的ビルドです。COOP/COEP ヘッダは不要です。
- ブラウザの自動再生制限により、BGM は最初の操作（Enter）以降に鳴り始める場合があります。
- キーボード前提のため、モバイルでは実用的ではありません。

## GitHub Actions

`.github/workflows/build.yml` で、macOS / Windows / Linux / Web をまとめてビルドします。

| イベント | 動作 |
|---|---|
| `v*` タグの push | 4 つの ZIP を GitHub Release に添付 |
| 手動実行（workflow_dispatch） | ビルドのみ。Actions の artifact から取得 |
| Pull Request | ビルドとスモークテストのみ |

- Godot **4.7.2** とエクスポートテンプレートはワークフローが自動取得します（テンプレートはキャッシュ）。
- リリース手順: `main` にマージ → `git tag v1.2.3` → `git push origin v1.2.3`（push はユーザーが実行）。
- タグが `x.y.z` 形式なら、macOS / Windows のバージョン情報にも反映されます。
- Linux の ZIP は実行権限を保持します。

Actions の artifact は OS ごとに分かれています。

| artifact | 内容 |
|---|---|
| `starssweep-macos` | `STARSWEEP-macos.zip` |
| `starssweep-windows` | `STARSWEEP-windows.zip` |
| `starssweep-linux` | `STARSWEEP-linux.zip` |
| `starssweep-web` | `STARSWEEP-web.zip` |

macOS の署名を有効にした場合は `starssweep-macos-signed` が追加され、リリースでは署名済みの ZIP が優先されます。

### macOS の署名・公証（任意）

既定では無効です。有効化する場合は、リポジトリ変数 `MACOS_SIGNING=true` と次の Secrets を設定します。

| Secret | 用途 |
|---|---|
| `MACOS_CERT_P12` | Developer ID 証明書（base64） |
| `MACOS_CERT_PASSWORD` | 証明書のパスワード |
| `MACOS_SIGN_IDENTITY` | 証明書の識別名 |
| `APPLE_ID` / `APPLE_TEAM_ID` / `APPLE_APP_PASSWORD` | 公証（任意） |

署名ジョブは `macos-latest` で実行され、未署名の macOS ZIP を署名・公証して置き換えます。

## 操作

| 操作 | キー |
|---|---|
| 移動 | ← → / A D |
| ジャンプ | Space / Z（長押しで高く跳ぶ） |
| 射撃 | X / J（押しっぱなしで連射） |
| 決定・開始 | Enter |
| ポーズ | Esc |
| ミュート | M |

ポーズ中は Enter / Esc で再開、R でステージ最初から、Q でタイトルへ戻ります。

## ゲーム内容

| 面 | 名前 | 内容 |
|---|---|---|
| 1 | RUINED WALL | 基本操作。穴・トゲ・一方通行足場 |
| 2 | CRYO CORE | 動く足場とタレット。狙われる前に撃つ |
| 3 | CENTRAL SPIRE | 全敵種＋ボス「ウォーデン・コア」 |

- HP は 3。被弾すると 1.2 秒の無敵時間つきで 1 減少します。
- 落下すると HP を 1 失い、最後に接地した安全地点へ戻ります（自動チェックポイント）。
- 星屑でスコア加算、修復セルで HP 回復。
- 面クリア時にクリアボーナス＋残 HP ボーナス。
- ベストスコアは `user://save.cfg` に保存されます。

## ディレクトリ構成

```
src/game/
  project.godot
  autoload/            GameState（進行・入力・セーブ）、AudioManager（BGM/SE）
  scenes/              title / stage / ending の 3 シーン
  scripts/             プレイヤー、敵、ボス、UI、背景、エフェクト
  levels/              stage1〜3 の ASCII マップ
  assets/audio/        生成済み BGM・SE（WAV）
  tools/               レベル生成・音声生成スクリプト
  tests/               ヘッドレス検証
```

### レベルデータ

`levels/stage*.txt` は 1 文字 = 32 px の ASCII マップです。

| 記号 | 意味 |
|---|---|
| `#` | 地形 |
| `=` | 一方通行足場 |
| `^` | トゲ |
| `P` | 開始位置 |
| `S` / `H` | 星屑 / 修復セル |
| `E` / `F` / `T` | ウォーカー / ドローン / タレット |
| `M` | 動く足場 |
| `G` | ゴール |
| `B` | ボス |

`tools/make_levels.pl` で再生成できます。

```bash
cd src/game
perl tools/make_levels.pl
```

## 音楽・効果音

BGM と SE はすべてこのリポジトリ内で生成したオリジナル音源です。
`tools/gen_audio.pl` で再生成できます（Perl が必要。生成済み WAV を同梱しているため、遊ぶだけなら不要です）。

```bash
cd src/game
perl tools/gen_audio.pl
```

| 種別 | 内容 |
|---|---|
| BGM | title / stage1 / stage2 / stage3 / boss（ループ） |
| SE | jump, shoot, hurt, enemy_shot, boss_shot, enemy_die, pickup, heal, boss_hit, boss_die, clear, gameover, menu, land |

形式は 22,050 Hz / 16 bit / モノラル WAV です。

## テスト

ヘッドレスで、音声ファイル、3 面の構築、プレイヤーの移動・射撃、ゴール／ボス撃破まで検証します。

```bash
cd src/game
godot --headless --import
godot --headless --audio-driver Dummy res://tests/smoke_test.tscn
```

成功すると `SMOKE OK: all checks passed` と表示されます。
描画と音量の最終確認は、Godot エディタで F5 を押して行ってください。

自動走破テスト（敵・トゲを除去して 3 面の地形とボス到達を確認）:

```bash
godot --headless --audio-driver Dummy res://tests/playthrough_test.tscn
```

参考スクリーンショットの再生成（ディスプレイが必要。`user://screenshots/` に出力）:

```bash
godot res://tests/screenshot.tscn
```

## 補足

- 画面内のテキストは、フォント同梱を避けるため英語表記です。
- ゲームパッドとエクスポート用プリセットは未対応です。
- 効果音・BGM はすべて本プロジェクト用に生成したもので、外部ライセンス素材は含みません。
