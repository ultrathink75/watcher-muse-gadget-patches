# SenseCAP Watcher Muse Gadget patches

Patches and configuration for running the Muse Gadget SDK
on the Seeed SenseCAP Watcher W1-A, verified on real hardware in December 2026.

日本語の説明は下半分にあります。

## What's included

- `patches/watcher-wifi-portal.patch` — enables the phone-based Wi-Fi setup
  portal (temporary hotspot + QR code) on the Watcher. The upstream
  implementation exists for Waveshare boards; this patch adds the Watcher to
  the Kconfig dependency.
- `patches/watcher-avatar-float.patch` — gentle bobbing and breathing
  animation for the standby avatar still image (±10 px, 106–111% scale),
  using LVGL animations. No size increase.
- `patches/watcher-captive-relay.patch` — "Shop Wi-Fi sign-in": joins a
  shop's captive-portal Wi-Fi (consent button, e-mail registration, SMS code,
  shop-issued code, or SNS login) by relaying your phone's traffic through
  the Watcher. See "Shop Wi-Fi sign-in" below.
- `config/sdkconfig.muse-sensecap-watcher-d-portal` — combined build overlay:
  BLE live call + Wi-Fi live call with software AEC + Wi-Fi portal +
  captive-portal relay + reply notification + resend unsent voice notes +
  accented Latin font + light/dark theme, on top of camera,
  photo-with-voice-notes, and Japanese captions.
  Note: upstream `board.sh` rejects this combination; build with `idf.py`
  directly and append your SDK token fragment to `SDKCONFIG_DEFAULTS`.
- `font/` — generator for a Noto Sans JP subset font (JIS X 0208 coverage,
  7,080 glyphs) so Japanese captions render with Japanese glyph forms
  instead of Chinese ones. The font is generated in LVGL's compressed
  format (`bitmap_format = 1`), matching current SDK versions; this saves
  about 131 KB against the uncompressed form. The generated C file is not
  included; run `gen_cjk_noto_jp_font.sh` to create it.
  Font license: SIL OFL 1.1 (see `font/LICENSE-noto-cjk.txt`).

The "Hey Muse" wake word needs no patch: add the two upstream overlays
`devices/sdkconfig.muse-wakeword` and
`devices/sdkconfig.muse-sensecap-watcher-wakeword` to the build (step 3).
It starts a voice note (caption reply, no photo), not a live call.

## Measured image sizes

4 MiB app slot, ESP-IDF v6.0.3, dummy token:

| Configuration | Image | Free |
|---|---:|---:|
| Combined config + captive relay | 3,936,256 | 258,048 |
| + "Hey Muse" wake word | 4,132,864 | 61,440 |

## Base version

Build-verified against Muse Gadget SDK commit `ac9724d` (#1029) with
ESP-IDF v6.0.3 on 2027-01-01: all three patches apply in order, and both
configurations above build with every feature enabled. This base has not
been verified on device yet. Patches may need adjustment on newer SDK
versions.

Note on upstream changes since `61fa0f1`: text-only voice note replies
gained a reading view on the Waveshare 1.75C (#1023), touching shared
reply/caption code (`muse_ui.c`, `muse_text.c`, `muse_voice.c`), and page
dragging was sped up (#1030). The wake-word image grew by 65,536 bytes as
a result. Check caption and text-reply behavior on device after flashing.

Verified on device (2026-12-31, base `61fa0f1`): boot with floating avatar, Japanese
captions, BLE voice note and live call, Wi-Fi live call with AEC and
captions, photo with voice notes, Wi-Fi portal, the Shop Wi-Fi sign-in
menu entry and its "already reaches the internet" detection on a normal
home network, and the wake word ("Hey Muse" + a question in Japanese
sent a voice note and returned a caption reply).

Not yet verified: a real shop captive portal end to end, wake-word
false-trigger rate and battery drain, and long-term stability of the
AEC + wake word combination (upstream `board.sh` rejects it over
DMA-capable RAM headroom during calls; the Watcher wake-word overlay's
Wi-Fi TX buffer reduction mitigates this).

## Usage

Prerequisites: ESP-IDF v6.0.3, an SDK token fragment at
`~/.config/muse-gadgets/sdkconfig.sdk_token` (mode 0600), and a factory
`nvsfactory` backup taken before the first flash.

1. Check out the base SDK and apply the patches, in this order:

   ```sh
   . ~/esp/esp-idf-v6/export.sh
   cd ~/muse-gadget-work/muse-gadget-sdk
   git fetch origin
   git checkout ac9724d
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-wifi-portal.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-avatar-float.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-captive-relay.patch
   cp /path/to/watcher-muse-gadget-patches/config/sdkconfig.muse-sensecap-watcher-d-portal esp32/devices/
   ```

   If checkout complains about local changes to `Kconfig`,
   `muse_font_cjk_noto_16.c`, or `muse_ui.c` from a previous build of
   these patches, discard them first with `git checkout -- <files>` and
   re-apply. If `git apply` says
   `sdkconfig.muse-sensecap-watcher-wifi-portal: already exists`, delete
   that leftover file and re-apply the portal patch.

2. Generate and install the Japanese caption font (compressed format).
   A fresh SDK checkout restores the Noto Sans SC data, so this step is
   required every time:

   ```sh
   cd /path/to/watcher-muse-gadget-patches/font
   ./gen_cjk_noto_jp_font.sh
   ./install.sh ~/muse-gadget-work/muse-gadget-sdk/esp32
   grep -m1 bitmap_format ~/muse-gadget-work/muse-gadget-sdk/esp32/components/muse/fonts/muse_font_cjk_noto_16.c
   # expect: .bitmap_format = 1,
   ```

3. Build with `idf.py` directly (upstream `board.sh` rejects this
   combination). The SDK token fragment must be appended to
   `SDKCONFIG_DEFAULTS`; without it the device boots to "SDK token needed".
   The two wake-word overlays are included here; drop them if you do not
   want the wake word:

   ```sh
   cd ~/muse-gadget-work/muse-gadget-sdk/esp32
   rm -rf build-watcher managed_components dependencies.lock
   idf.py -B build-watcher -DIDF_TARGET=esp32s3 \
     -DSDKCONFIG=build-watcher/sdkconfig \
     -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;devices/sdkconfig.muse;devices/sdkconfig.muse-sensecap-watcher;devices/sdkconfig.muse-sensecap-watcher-gadget;devices/sdkconfig.muse-cjk-noto;devices/sdkconfig.muse-sensecap-watcher-d-portal;devices/sdkconfig.muse-wakeword;devices/sdkconfig.muse-sensecap-watcher-wakeword;$HOME/.config/muse-gadgets/sdkconfig.sdk_token" \
     build
   grep -E "^CONFIG_MUSE_(WAKEWORD_ENABLE|CAPTIVE_RELAY|WIFI_PORTAL|REALTIME_VOICE|VOICE_SOFTWARE_AEC|GADGET_BLE_LIVE_CALL|CJK_FONT_NOTO)=" build-watcher/sdkconfig
   # all =y
   ```

   Expected image size: 4,132,864 bytes (61,440 bytes free) with the
   wake word, 3,936,256 bytes (258,048 bytes free) without.

4. Flash through the **bottom** USB-C port (the rear port is power only)
   with the SDK's paced tool. Do not use plain `idf.py flash` or esptool;
   the CH342 bridge can drop bytes:

   ```sh
   python3 tools/muse/ports.py watcher-gadget
   cd build-watcher
   python3 ../tools/muse/paced_esptool.py --chip esp32s3 -p /dev/ttyACMx -b 115200 \
     --before default-reset --after hard-reset write-flash @flash_args
   ```

   `Hash of data verified.` should appear for every region.

5. Verify on the device: floating avatar, Japanese captions with
   Japanese glyph forms, BLE voice note reply, BLE live call from
   Settings, Wi-Fi live call with captions (turn the phone's Bluetooth
   off first; while BLE is connected the route decision prefers BLE and
   a short press will not start a Wi-Fi call), photo with voice notes
   over Wi-Fi, the Wi-Fi portal under Settings > Wi-Fi > Set up with
   phone, and Shop Wi-Fi sign-in under Settings > Wi-Fi (on a normal
   network it should report "already reaches the internet").

6. Enable the wake word under Settings > Sound > Wake word (off by
   default), then say "Hey Muse" followed by your request. A voice note
   is sent and the reply comes back as captions. Note that listening
   keeps the microphone awake, so battery drain increases noticeably;
   consider enabling it only when needed. Sensitivity is a build-time
   setting (`CONFIG_MUSE_WAKEWORD_SENSITIVITY_*`); the default measured
   74% detection and about 0.4 false wakes/hour on synthetic speech.
   The model is trained for "Hey Muse" only — other phrases such as
   「ねえ Muse」 need a custom microWakeWord model.

## Shop Wi-Fi sign-in

How it works:

1. The Watcher joins the shop Wi-Fi as a station (STA).
2. An HTTP probe (generate_204) detects whether traffic is being
   redirected to a sign-in page.
3. The Watcher also raises its own Wi-Fi (SoftAP, APSTA mode, channel
   matched to the shop network) and shows a QR code.
4. Join that Wi-Fi with your phone. The Watcher relays the phone's
   traffic to the shop network via NAPT and passes through the shop's
   DNS, so the phone's own captive-portal detection opens the shop's
   sign-in page.
5. Complete the consent / e-mail registration / code entry / SNS login
   on the phone yourself. The shop only sees the Watcher's MAC address,
   so permission is granted to the Watcher.
6. When the HTTP probe succeeds twice in a row, the Watcher stops its
   own Wi-Fi and stays joined to the shop network. The screen shows
   "Signed in."

Usage:

1. Settings > Wi-Fi: select the shop SSID and connect (open networks
   connect directly).
2. Settings > Wi-Fi > **Shop Wi-Fi sign-in**.
3. Scan the QR code on the Watcher screen and join the relay Wi-Fi
   (Muse-XXXXXX) with your phone.
4. The sign-in page should open automatically. If not, open an http
   page such as `http://neverssl.com` in the phone browser.
5. By sign-in type:
   - Consent button: agree and tap.
   - E-mail registration: enter your address. If a confirmation mail
     arrives, you may leave the relay Wi-Fi to read it; return to the
     relay Wi-Fi before opening a confirmation link.
   - SMS code: enter your number and the code from the SMS. Leaving
     the relay Wi-Fi to receive the SMS is fine within the time limit.
   - Shop-issued code: enter the code from the receipt or staff.
   - SNS login: log in on the phone as usual.

The time limit is 10 minutes initially, extended by 5 minutes while a
phone is connected, up to 30 minutes. The wake word is suspended during
the relay (the saved setting is not changed). The relay cannot start
during a call and aborts if a call starts. When the shop permission
expires, run the same steps again; the relay AP is never raised
unasked. 5 GHz-only shop networks cannot be joined (the Watcher is
2.4 GHz only).

## Safety notes

- Back up the factory `nvsfactory` partition before the first flash.
- Flash through the bottom USB-C port with the SDK's paced flashing tool;
  plain `idf.py flash` / esptool can corrupt data through the CH342 bridge.
- Never commit or publish your SDK token, token-bearing firmware, or
  factory backups.

## License

Apache License 2.0 (see `LICENSE`), matching the upstream SDK.
The Noto font remains under the SIL Open Font License 1.1.

---

# SenseCAP Watcher Muse Gadget パッチ集

Seeed SenseCAP Watcher W1-AでMuse Gadget SDKを動かすためのパッチと設定です。
2026年12月に実機で動作確認済みです。

## 内容

- `patches/watcher-wifi-portal.patch` — スマホでSSID選択＋パスワード入力する
  Wi-Fiポータル（一時ホットスポット＋QRコード）をWatcherで有効化します。
  本家実装はWaveshare向けで、このパッチはKconfigの依存条件にWatcherを追加します。
- `patches/watcher-avatar-float.patch` — 待機画面のアバター静止画に
  上下±10pxの揺れと106〜111%の呼吸拡縮を付けるLVGLアニメーションです。
  サイズは増えません。
- `patches/watcher-captive-relay.patch` — 「Shop Wi-Fi sign-in」です。
  同意ボタン、メールアドレス登録、SMS認証コード、店舗発行コード、
  SNSログインを求めるお店のWi-Fiに、スマホの通信をWatcher経由で中継して
  参加できるようにします。詳細は下の「お店のWi-Fiサインイン」を参照してください。
- `config/sdkconfig.muse-sensecap-watcher-d-portal` — 合体版ビルド設定です。
  BLEライブ通話＋Wi-Fiライブ通話（ソフトウェアAEC）＋Wi-Fiポータル＋
  同意中継＋返信通知＋未送信音声メモ再送＋アクセント付きラテン文字
  フォント＋ライト/ダークテーマに、カメラ・写真付き音声メモ・日本語字幕を
  組み合わせます。本家の`board.sh`はこの組み合わせを拒否するため、
  `idf.py`で直接ビルドし、SDKトークン断片を`SDKCONFIG_DEFAULTS`の末尾に
  追加してください。
- `font/` — 日本語字幕を中国の字形ではなく日本の字形で表示するための
  Noto Sans JPサブセット（JIS X 0208、7,080グリフ）生成スクリプトです。
  LVGLの圧縮形式（`bitmap_format = 1`）で生成し、現在のSDKに対応します。
  非圧縮形式より約131KB小さくなります。生成後のCファイルは含めていません。
  `gen_cjk_noto_jp_font.sh`で生成してください。
  フォントのライセンスはSIL OFL 1.1です（`font/LICENSE-noto-cjk.txt`）。

「Hey Muse」ウェイクワードにパッチは不要です。ビルド時に本家同梱の
オーバーレイ2本（`devices/sdkconfig.muse-wakeword`と
`devices/sdkconfig.muse-sensecap-watcher-wakeword`）を追加します（手順3）。
開始するのは音声メモ（字幕返信、写真なし）で、ライブ通話ではありません。

## 実測イメージサイズ

4MiBアプリ領域、ESP-IDF v6.0.3、ダミートークンで実測:

| 構成 | イメージ | 空き |
|---|---:|---:|
| 合体版＋同意中継 | 3,936,256 | 258,048 |
| ＋「Hey Muse」ウェイクワード | 4,132,864 | 61,440 |

## ベースバージョン

Muse Gadget SDKコミット`ac9724d`（#1029）、ESP-IDF v6.0.3で
2027-01-01にビルド検証済みです。パッチ3本が順に当たることと、
上記2構成が全機能有効でビルドできることを確認しました。
このベースはまだ実機未確認です。新しいSDKではパッチの調整が
必要な場合があります。

`61fa0f1`以降の本家変更の注意点: 音声メモへのテキストのみ返信に
Waveshare 1.75C向けのリーダー表示が追加され（#1023）、共有の
返信・字幕コード（`muse_ui.c`、`muse_text.c`、`muse_voice.c`）にも
手が入っています。ページドラッグの高速化（#1030）も入りました。
この影響でウェイクワード版イメージは65,536バイト増えています。
書き込み後は字幕とテキスト返信の挙動を実機で確認してください。

実機確認済み（2026-12-31、ベース`61fa0f1`）: 浮遊アバターでの起動、日本語字幕、
BLE音声メモとライブ通話、AEC＋字幕付きWi-Fiライブ通話、写真付き音声メモ、
Wi-Fiポータル、Settings > Wi-FiのShop Wi-Fi sign-in表示と自宅Wi-Fiでの
「already reaches the internet」検出表示、ウェイクワード
（「Hey Muse」＋日本語の質問で音声メモ送信と字幕返信）。

未検証: 実店舗のキャプティブポータルでの一連の流れ、ウェイクワードの
誤検知率と電池持ち、AEC＋ウェイクワード併用の長期安定性
（通話中のDMA可能RAM不足を理由に本家`board.sh`が拒否する組み合わせです。
Watcher用ウェイクワードオーバーレイのWi-Fi送信バッファ削減で緩和しています）。

## 使い方

前提: ESP-IDF v6.0.3、SDKトークン断片
（`~/.config/muse-gadgets/sdkconfig.sdk_token`、権限0600）、
初回書き込み前に取得した工場出荷時`nvsfactory`バックアップ。

1. ベースSDKをチェックアウトし、パッチをこの順で当てます。

   ```sh
   . ~/esp/esp-idf-v6/export.sh
   cd ~/muse-gadget-work/muse-gadget-sdk
   git fetch origin
   git checkout ac9724d
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-wifi-portal.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-avatar-float.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-captive-relay.patch
   cp /path/to/watcher-muse-gadget-patches/config/sdkconfig.muse-sensecap-watcher-d-portal esp32/devices/
   ```

   前回のビルドの変更（`Kconfig`、`muse_font_cjk_noto_16.c`、`muse_ui.c`）で
   チェックアウトが止まる場合は、`git checkout -- <ファイル>`で破棄してから
   当て直してください。`sdkconfig.muse-sensecap-watcher-wifi-portal: already exists`
   と出る場合は、その残存ファイルを削除してポータルパッチを当て直してください。

2. 日本語字幕フォント（圧縮形式）を生成してインストールします。
   SDKをチェックアウトし直すとNoto Sans SCに戻るため、毎回必須です。

   ```sh
   cd /path/to/watcher-muse-gadget-patches/font
   ./gen_cjk_noto_jp_font.sh
   ./install.sh ~/muse-gadget-work/muse-gadget-sdk/esp32
   grep -m1 bitmap_format ~/muse-gadget-work/muse-gadget-sdk/esp32/components/muse/fonts/muse_font_cjk_noto_16.c
   # 期待出力: .bitmap_format = 1,
   ```

3. `idf.py`で直接ビルドします（本家の`board.sh`はこの組み合わせを拒否します）。
   SDKトークン断片を`SDKCONFIG_DEFAULTS`の末尾に追加してください。
   忘れると起動画面が「SDK token needed」になります。
   ウェイクワード用オーバーレイ2本を含めています。不要な場合は外してください。

   ```sh
   cd ~/muse-gadget-work/muse-gadget-sdk/esp32
   rm -rf build-watcher managed_components dependencies.lock
   idf.py -B build-watcher -DIDF_TARGET=esp32s3 \
     -DSDKCONFIG=build-watcher/sdkconfig \
     -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;devices/sdkconfig.muse;devices/sdkconfig.muse-sensecap-watcher;devices/sdkconfig.muse-sensecap-watcher-gadget;devices/sdkconfig.muse-cjk-noto;devices/sdkconfig.muse-sensecap-watcher-d-portal;devices/sdkconfig.muse-wakeword;devices/sdkconfig.muse-sensecap-watcher-wakeword;$HOME/.config/muse-gadgets/sdkconfig.sdk_token" \
     build
   grep -E "^CONFIG_MUSE_(WAKEWORD_ENABLE|CAPTIVE_RELAY|WIFI_PORTAL|REALTIME_VOICE|VOICE_SOFTWARE_AEC|GADGET_BLE_LIVE_CALL|CJK_FONT_NOTO)=" build-watcher/sdkconfig
   # すべて =y であること
   ```

   イメージサイズの見込みは、ウェイクワードありで4,132,864バイト
   （空き61,440バイト）、なしで3,936,256バイト（空き258,048バイト）です。

4. **底面**USB-C（背面は電源のみ）からSDKのpacedツールで書き込みます。
   素の`idf.py flash`やesptoolは使わないでください。CH342ブリッジが
   バイトを落とすことがあります。

   ```sh
   python3 tools/muse/ports.py watcher-gadget
   cd build-watcher
   python3 ../tools/muse/paced_esptool.py --chip esp32s3 -p /dev/ttyACMx -b 115200 \
     --before default-reset --after hard-reset write-flash @flash_args
   ```

   全リージョンで`Hash of data verified.`が出れば成功です。

5. 実機で確認します。浮遊アバター、日本の字形の日本語字幕、
   BLE音声メモの音声返答、SettingsからのBLEライブ通話、字幕付きWi-Fi
   ライブ通話（先にスマホのBluetoothを切ってください。BLE接続中は経路判定が
   BLE優先で、短押しではWi-Fi通話が始まりません）、Wi-Fi経由の写真付き
   音声メモ、Settings > Wi-Fi > Set up with phoneのWi-Fiポータル、
   Settings > Wi-FiのShop Wi-Fi sign-in（通常のネットワークでは
   「already reaches the internet」と出ます）です。

6. ウェイクワードはSettings > Sound > Wake wordで有効化します
   （初期状態オフ）。「Hey Muse」と声をかけて続けて用件を話すと、
   音声メモが送られ字幕で返信が返ります。待ち受け中もマイクが起きたままに
   なるため電池の減りはかなり早くなります。必要なときだけオンにする運用も
   検討してください。感度はビルド時設定
   （`CONFIG_MUSE_WAKEWORD_SENSITIVITY_*`）で、既定値は合成音声評価で
   検出率74%・誤ウェイク約0.4回/時です。モデルは「Hey Muse」専用で、
   「ねえ Muse」などには専用microWakeWordモデルの自作が必要です。

## お店のWi-Fiサインイン

仕組み:

1. Watcherがお店のWi-Fiに子機（STA）としてつながります。
2. HTTPプローブ（generate_204）で、同意画面へ回されているか見分けます。
3. Watcherが自分のWi-Fi（SoftAP）も同時に出し（APSTA、チャンネルは
   お店側に合わせます）、画面にQRコードを表示します。
4. スマホでそのWi-Fiにつなぎます。Watcherはスマホの通信をNAPTで
   お店のWi-Fiへ中継し、DNSはお店側のものをスマホに渡すので、
   スマホ自身の同意画面検出が働き、お店のサインイン画面が開きます。
5. スマホで自分で同意／メール登録／コード入力／SNSログインを行います。
   お店側に見えるMACアドレスはWatcherのものだけなので、
   許可はWatcherに対して出ます。
6. HTTPプローブが2回続けて成功したら、Watcherは自分のWi-Fiだけを止め、
   お店のWi-Fiにはつないだままにします。画面には「Signed in.」と出ます。

使い方:

1. Settings > Wi-Fiでお店のSSIDを選んで接続します
   （パスワードなしのオープンWi-Fiならそのまま接続）。
2. Settings > Wi-Fi > **Shop Wi-Fi sign-in**を押します。
3. Watcher画面のQRをスマホで読み、中継Wi-Fi（Muse-XXXXXX）に接続します。
4. スマホに同意画面が自動で開きます。開かない場合はブラウザで
   `http://neverssl.com`等のhttpページを開いてください。
5. 方式別の操作:
   - 同意ボタン型: 規約に同意してボタンを押します。
   - メールアドレス登録型: メールアドレスを入力して登録します。
     確認メールが届く方式では、スマホが中継Wi-Fiを離れてモバイル回線で
     メールを開いても構いません。確認リンクを踏む必要がある場合は、
     中継Wi-Fiに戻ってからリンクを開いてください。
   - SMS認証コード型: 電話番号を入力し、SMSで届いたコードを入力します。
     SMS受信でスマホが中継Wi-Fiを離れても、制限時間内に戻れば続けられます。
   - 店舗発行コード型: レシートや店員から受け取ったコードを入力します。
   - SNSログイン型: そのままスマホでログインします。

制限時間は初期10分、スマホ接続中は5分ずつ最大30分まで延びます。
中継中はウェイクワードを一時停止します（永続設定は書き換えません）。
通話中は開始できず、中継中に通話が始まると中継は中止されます。
許可の期限が切れた場合は同じ手順をもう一度行ってください。
中継Wi-Fiを無断で出すことはありません。5GHzのみのお店Wi-Fiには
Watcher（2.4GHzのみ）が接続できません。

## 安全上の注意

- 初回書き込み前に工場出荷時の`nvsfactory`パーティションをバックアップしてください。
- 書き込みは底面USB-CからSDKのpacedツールで行ってください。
  素の`idf.py flash`やesptoolはCH342ブリッジ経由でデータが壊れることがあります。
- SDKトークン、トークン入りファームウェア、工場バックアップは
  絶対にコミット・公開しないでください。

## ライセンス

Apache License 2.0（`LICENSE`参照）。本家SDKに合わせています。
NotoフォントはSIL Open Font License 1.1のままです。
