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
- `config/sdkconfig.muse-sensecap-watcher-d-portal` — combined build overlay:
  BLE live call + Wi-Fi live call with software AEC + Wi-Fi portal + reply
  notification + resend unsent voice notes + accented Latin font + light/dark
  theme, on top of camera, photo-with-voice-notes, and Japanese captions.
  Image size 4,067,328 bytes (126,976 bytes free in the 4 MB app slot).
  Note: upstream `board.sh` rejects this combination; build with `idf.py`
  directly and append your SDK token fragment to `SDKCONFIG_DEFAULTS`.
- `font/` — generator for a Noto Sans JP subset font (JIS X 0208 coverage,
  7,080 glyphs) so Japanese captions render with Japanese glyph forms
  instead of Chinese ones. The generated C file is not included; run
  `gen_cjk_noto_jp_font.sh` to create it. Font license: SIL OFL 1.1
  (see `font/LICENSE-noto-cjk.txt`).

## Base version

Verified against Muse Gadget SDK commit
`e09d853cb949c707c443a98f8463cd83226885dc` with ESP-IDF v6.0.3.
Patches may need adjustment on newer SDK versions.

## Usage

Prerequisites: ESP-IDF v6.0.3, an SDK token fragment at
`~/.config/muse-gadgets/sdkconfig.sdk_token` (mode 0600), and a factory
`nvsfactory` backup taken before the first flash.

1. Check out the base SDK and apply the patches:

   ```sh
   . ~/esp/esp-idf-v6/export.sh
   cd ~/muse-gadget-work/muse-gadget-sdk
   git fetch origin
   git checkout e09d853cb949c707c443a98f8463cd83226885dc
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-wifi-portal.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-avatar-float.patch
   cp /path/to/watcher-muse-gadget-patches/config/sdkconfig.muse-sensecap-watcher-d-portal esp32/devices/
   ```

2. Generate and install the Japanese caption font. A fresh SDK checkout
   restores the Noto Sans SC data, so this step is required every time:

   ```sh
   cd /path/to/watcher-muse-gadget-patches/font
   ./gen_cjk_noto_jp_font.sh
   ./install.sh ~/muse-gadget-work/muse-gadget-sdk/esp32
   ```

3. Build with `idf.py` directly (upstream `board.sh` rejects this
   combination). The SDK token fragment must be appended to
   `SDKCONFIG_DEFAULTS`; without it the device boots to "SDK token needed":

   ```sh
   cd ~/muse-gadget-work/muse-gadget-sdk/esp32
   rm -rf build-d-portal
   idf.py -B build-d-portal -DIDF_TARGET=esp32s3 \
     -DSDKCONFIG=build-d-portal/sdkconfig \
     -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;devices/sdkconfig.muse;devices/sdkconfig.muse-sensecap-watcher;devices/sdkconfig.muse-sensecap-watcher-gadget;devices/sdkconfig.muse-cjk-noto;devices/sdkconfig.muse-sensecap-watcher-d-portal;$HOME/.config/muse-gadgets/sdkconfig.sdk_token" \
     build
   grep -c '^CONFIG_GADGET_SDK_TOKEN=".\+"' build-d-portal/sdkconfig  # expect 1
   ```

   Expected image size: 4,067,328 bytes (126,976 bytes free).

4. Flash through the **bottom** USB-C port (the rear port is power only)
   with the SDK's paced tool. Do not use plain `idf.py flash` or esptool;
   the CH342 bridge can drop bytes:

   ```sh
   python3 tools/muse/ports.py watcher-gadget
   cd build-d-portal
   python3 ../tools/muse/paced_esptool.py --chip esp32s3 -p /dev/ttyACMx -b 115200 \
     --before default-reset --after hard-reset write-flash @flash_args
   ```

   `Hash of data verified.` should appear for every region.

5. Verify on the device: ghost avatar with floating animation, BLE voice
   note reply, BLE live call from Settings, Wi-Fi live call with captions
   (turn the phone's Bluetooth off first; while BLE is connected the route
   decision prefers BLE and a short press will not start a Wi-Fi call),
   photo with voice notes over Wi-Fi, and the Wi-Fi portal under
   Settings > Wi-Fi > Set up with phone.

## Safety notes

- Back up the factory `nvsfactory` partition before the first flash.
- Flash through the bottom USB-C port with the SDK's paced flashing tool;
  plain `idf.py flash` / esptool can corrupt data through the CH342 bridge.
- Never commit your SDK token, token-bearing firmware, or factory backups.

## License

Apache License 2.0 (see `LICENSE`), matching the upstream SDK.
The Noto font remains under the SIL Open Font License 1.1.

---

# SenseCAP Watcher Muse Gadget パッチ集

Seeed SenseCAP Watcher W1-A で Muse Gadget SDK を動かすためのパッチと設定です。
2026年12月に実機で動作確認済みです。

## 内容

- `patches/watcher-wifi-portal.patch` — スマホでSSID選択＋パスワード入力する
  Wi-Fiポータル（一時ホットスポット＋QRコード）をWatcherで有効化します。
  本家実装はWaveshare向けで、このパッチはKconfigの依存条件にWatcherを追加します。
- `patches/watcher-avatar-float.patch` — 待機画面のアバター静止画に
  上下±10pxの揺れと106〜111%の呼吸拡縮を付けるLVGLアニメーションです。
  サイズは増えません。
- `config/sdkconfig.muse-sensecap-watcher-d-portal` — 合体版ビルド設定です。
  BLEライブ通話＋Wi-Fiライブ通話（ソフトウェアAEC）＋Wi-Fiポータル＋
  返信通知＋未送信音声メモ再送＋アクセント付きラテン文字フォント＋
  ライト/ダークテーマに、カメラ・写真付き音声メモ・日本語字幕を組み合わせます。
  イメージサイズ4,067,328バイト（4MBアプリ領域の空き126,976バイト）。
  本家の`board.sh`はこの組み合わせを拒否するため、`idf.py`で直接ビルドし、
  SDKトークン断片を`SDKCONFIG_DEFAULTS`の末尾に追加してください。
- `font/` — 日本語字幕を中国の字形ではなく日本の字形で表示するための
  Noto Sans JPサブセット（JIS X 0208、7,080グリフ）生成スクリプトです。
  生成後のCファイルは含めていません。`gen_cjk_noto_jp_font.sh`で生成してください。
  フォントのライセンスはSIL OFL 1.1です（`font/LICENSE-noto-cjk.txt`）。

## ベースバージョン

Muse Gadget SDKコミット`e09d853cb949c707c443a98f8463cd83226885dc`、
ESP-IDF v6.0.3で確認済みです。新しいSDKではパッチの調整が必要な場合があります。

## 使い方

前提: ESP-IDF v6.0.3、SDKトークン断片
（`~/.config/muse-gadgets/sdkconfig.sdk_token`、権限0600）、
初回書き込み前に取得した工場出荷時`nvsfactory`バックアップ。

1. ベースSDKをチェックアウトし、パッチを当てます。

   ```sh
   . ~/esp/esp-idf-v6/export.sh
   cd ~/muse-gadget-work/muse-gadget-sdk
   git fetch origin
   git checkout e09d853cb949c707c443a98f8463cd83226885dc
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-wifi-portal.patch
   git apply /path/to/watcher-muse-gadget-patches/patches/watcher-avatar-float.patch
   cp /path/to/watcher-muse-gadget-patches/config/sdkconfig.muse-sensecap-watcher-d-portal esp32/devices/
   ```

2. 日本語字幕フォントを生成してインストールします。SDKをチェックアウトし直すと
   Noto Sans SCに戻るため、毎回必須です。

   ```sh
   cd /path/to/watcher-muse-gadget-patches/font
   ./gen_cjk_noto_jp_font.sh
   ./install.sh ~/muse-gadget-work/muse-gadget-sdk/esp32
   ```

3. `idf.py`で直接ビルドします（本家の`board.sh`はこの組み合わせを拒否します）。
   SDKトークン断片を`SDKCONFIG_DEFAULTS`の末尾に追加してください。
   忘れると起動画面が「SDK token needed」になります。

   ```sh
   cd ~/muse-gadget-work/muse-gadget-sdk/esp32
   rm -rf build-d-portal
   idf.py -B build-d-portal -DIDF_TARGET=esp32s3 \
     -DSDKCONFIG=build-d-portal/sdkconfig \
     -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;devices/sdkconfig.muse;devices/sdkconfig.muse-sensecap-watcher;devices/sdkconfig.muse-sensecap-watcher-gadget;devices/sdkconfig.muse-cjk-noto;devices/sdkconfig.muse-sensecap-watcher-d-portal;$HOME/.config/muse-gadgets/sdkconfig.sdk_token" \
     build
   grep -c '^CONFIG_GADGET_SDK_TOKEN=".\+"' build-d-portal/sdkconfig  # 1が正解
   ```

   イメージサイズの見込みは4,067,328バイト（空き126,976バイト）です。

4. **底面**USB-C（背面は電源のみ）からSDKのpacedツールで書き込みます。
   素の`idf.py flash`やesptoolは使わないでください。CH342ブリッジが
   バイトを落とすことがあります。

   ```sh
   python3 tools/muse/ports.py watcher-gadget
   cd build-d-portal
   python3 ../tools/muse/paced_esptool.py --chip esp32s3 -p /dev/ttyACMx -b 115200 \
     --before default-reset --after hard-reset write-flash @flash_args
   ```

   全リージョンで`Hash of data verified.`が出れば成功です。

5. 実機で確認します。浮遊アニメーション付きアバター、BLE音声メモの音声返答、
   SettingsからのBLEライブ通話、字幕付きWi-Fiライブ通話
   （先にスマホのBluetoothを切ってください。BLE接続中は経路判定がBLE優先で、
   短押しではWi-Fi通話が始まりません）、Wi-Fi経由の写真付き音声メモ、
   Settings > Wi-Fi > Set up with phoneのWi-Fiポータルです。

## 安全上の注意

- 初回書き込み前に工場出荷時の`nvsfactory`パーティションをバックアップしてください。
- 書き込みは底面USB-CからSDKのpacedツールで行ってください。
  素の`idf.py flash`やesptoolはCH342ブリッジ経由でデータが壊れることがあります。
- SDKトークン、トークン入りファームウェア、工場バックアップは
  絶対にコミットしないでください。

## ライセンス

Apache License 2.0（`LICENSE`参照）。本家SDKに合わせています。
NotoフォントはSIL Open Font License 1.1のままです。
