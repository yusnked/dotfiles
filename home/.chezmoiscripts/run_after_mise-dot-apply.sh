#!/bin/sh

set -eu

if [ "${DOTS_OS:-"$(uname -s)"}" = Darwin ]; then
    # 対象パスに対応する管理エントリが存在しない場合, mise dot apply は失敗することがある.
    mise --quiet dot apply --yes \
        ~/.codex/config.toml
fi
