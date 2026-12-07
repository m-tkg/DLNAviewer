#!/bin/bash
# iPad 版（OTA と同じ Ad Hoc ipa）をこの Mac（Apple Silicon）の /Applications にインストールする。
#
# 使い方:
#   ./Scripts/mac-install.sh   （make mac から呼ばれる）
#
# 前提: この Mac の Provisioning UDID（システム情報 → ハードウェア）が Apple Developer の
#       Devices に登録済みであること（Ad Hoc プロファイルに含まれていないと起動できない）。
#
# Mac の Safari では itms-services:// の OTA インストールは使えないため、ipa を直接開いて入れる。

set -euo pipefail

IPA=build/ota/DLNAviewer.ipa
APP=/Applications/DLNAviewer.app

echo "==> ipa をビルド（配信はしない）"
./Scripts/ota.sh --no-deploy

echo "==> 起動中の DLNAviewer を終了"
osascript -e 'quit app "DLNAviewer"' >/dev/null 2>&1 || true

# ipa を開くと既存アプリは上書きされず「DLNAviewer 2.app」のように別名で増えるため、
# 先に既存の DLNAviewer*.app を消す。インストーラが root 所有で置くので sudo が要る
# （管理者パスワードを聞かれる）。
shopt -s nullglob
old_apps=(/Applications/DLNAviewer*.app)
if [ ${#old_apps[@]} -gt 0 ]; then
  echo "==> 既存アプリを削除: ${old_apps[*]}"
  sudo rm -rf "${old_apps[@]}"
fi

echo "==> ${APP} にインストール"
started=$(date +%s)
open "$IPA"

# open は非同期なので、インストール先が open 以降に更新されるまで待つ（最大 60 秒）。
for _ in $(seq 60); do
  if [ -d "$APP" ] && [ "$(stat -f %m "${APP}")" -ge "$started" ]; then
    echo "==> インストール完了: ${APP}"
    exit 0
  fi
  sleep 1
done

echo "error: 60 秒以内にインストールを確認できませんでした（${APP}）" >&2
echo "       この Mac が Apple Developer の Devices に登録されているか確認してください" >&2
exit 1
