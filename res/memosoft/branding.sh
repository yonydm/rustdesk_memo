#!/usr/bin/env bash
# hbb_common is a submodule pointing at upstream, so its branding constants are patched
# at build time instead of maintaining a second fork.
set -euo pipefail

APP_NAME="MemosoftRemoto"
RENDEZVOUS_SERVER="remoto.memosoft.ar"
RS_PUB_KEY="uwD2QopGL8D5RIrTOuy35JjtIhqdpQAJd8P5V62cfBg="

cd "$(dirname "$0")/../.."
cfg="libs/hbb_common/src/config.rs"

if [[ "$RENDEZVOUS_SERVER" == __*__ || "$RS_PUB_KEY" == __*__ ]]; then
  echo "::error::Completar RENDEZVOUS_SERVER y RS_PUB_KEY en res/memosoft/branding.sh"
  exit 1
fi

sed -i "s|APP_NAME: RwLock<String> = RwLock::new(\"[^\"]*\".to_owned())|APP_NAME: RwLock<String> = RwLock::new(\"$APP_NAME\".to_owned())|" "$cfg"
sed -i "s|^pub const RENDEZVOUS_SERVERS: &\[&str\] = &\[.*\];|pub const RENDEZVOUS_SERVERS: \&[\&str] = \&[\"$RENDEZVOUS_SERVER\"];|" "$cfg"
sed -i "s|^pub const RS_PUB_KEY: &str = \".*\";|pub const RS_PUB_KEY: \&str = \"$RS_PUB_KEY\";|" "$cfg"

grep -qF "RwLock::new(\"$APP_NAME\".to_owned())" "$cfg"
grep -qF "RENDEZVOUS_SERVERS: &[&str] = &[\"$RENDEZVOUS_SERVER\"];" "$cfg"
grep -qF "RS_PUB_KEY: &str = \"$RS_PUB_KEY\";" "$cfg"
echo "Marca aplicada: $APP_NAME -> $RENDEZVOUS_SERVER"
