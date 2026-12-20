#!/usr/bin/env bash
set -euo pipefail

DEV=/dev/nvme0n1
PART=/dev/nvme0n1p1
LABEL=Steam
MNT=/mnt/steam
USER_NAME=rnicola

log() { echo "[*] $*"; }

[[ -b "$DEV" ]] || { echo "ERRO: $DEV nao existe"; exit 1; }

ROOT_SRC=$(findmnt -n -o SOURCE /)
if [[ "$ROOT_SRC" == *nvme0n1* ]]; then
  echo "ERRO: $DEV contem o sistema em uso"
  exit 1
fi
if findmnt -rn -S "$DEV" -o TARGET | grep -q .; then
  echo "ERRO: $DEV tem particao montada"
  exit 1
fi
if findmnt -rn -S "$PART" -o TARGET | grep -q .; then
  echo "ERRO: $PART esta montada"
  exit 1
fi

log "Apagando assinaturas de $DEV"
wipefs -a "$DEV"

log "Criando tabela GPT e particao unica"
parted -s "$DEV" mklabel gpt
parted -s -a optimal "$DEV" mkpart primary ext4 1MiB 100%
partprobe "$DEV" || true
udevadm settle
for _ in $(seq 1 20); do
  [[ -b "$PART" ]] && break
  sleep 0.5
done
[[ -b "$PART" ]] || { echo "ERRO: $PART nao apareceu"; exit 1; }

log "Formatando $PART como ext4 (label $LABEL)"
mkfs.ext4 -F -L "$LABEL" -m 1 "$PART"

UUID=$(blkid -s UUID -o value "$PART")
[[ -n "$UUID" ]] || { echo "ERRO: UUID nao encontrado"; exit 1; }
log "UUID=$UUID"

cp /etc/fstab "/etc/fstab.bak.$(date +%Y%m%d-%H%M%S)"

log "Atualizando /etc/fstab"
awk -v mnt="$MNT" '$1 !~ /^#/ && $2 == mnt {next} {print}' /etc/fstab > /tmp/fstab.new
cat /tmp/fstab.new > /etc/fstab
rm -f /tmp/fstab.new
printf 'UUID=%s\t%s\text4\trw,noatime,nofail\t0\t2\n' "$UUID" "$MNT" >> /etc/fstab

mkdir -p "$MNT"
systemctl daemon-reload || true
mount "$MNT"
chown "$USER_NAME:$USER_NAME" "$MNT"
install -d -o "$USER_NAME" -g "$USER_NAME" "$MNT/SteamLibrary"

log "Concluido. Drive montado:"
findmnt "$MNT"
ls -la "$MNT"
