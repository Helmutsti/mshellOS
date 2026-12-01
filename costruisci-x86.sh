#!/bin/sh
# costruisci-x86.sh: COSTRUISCE LA PARTE x86 SUL SERVER DEBIAN x86 della persona (decisione della
# persona, 01/12/2026), invece che sul Mac: sul Mac i programmi per PC girano imitati e la
# costruzione si blocca. Dal Mac, nella cartella del progetto:
#
#   sh costruisci-x86.sh <macchina>     (qemu-pc o acer-swift: macchine/<macchina>.conf)
#
# L'indirizzo del server NON sta nel repo: sta nel file .server-x86 accanto a questo (escluso da
# git), con una riga "utente@<IP-server>". Sul server servono Docker e l'utente nel gruppo docker.
#
# Cosa fa:
#   1. copia i file del progetto sul server, in ~/mshellOS (tutto tranne build, .git, .claude):
#      la cartella build del server resta, con il sistema gia' scaricato (build/cache);
#   2. la prima volta prepara gli attrezzi (strumenti/Dockerfile) nel Docker del server;
#   3. costruisce (costruisci.sh <macchina>) e riporta sul Mac build/disco-<macchina>.img.
set -e
qui=$(cd "$(dirname "$0")" && pwd)
macchina=$1
[ -f "$qui/macchine/$macchina.conf" ] || { echo "uso: sh costruisci-x86.sh <macchina> (qemu-pc, acer-swift)"; exit 1; }
[ -f "$qui/.server-x86" ] || { echo "manca .server-x86 con la riga utente@<IP-server>"; exit 1; }
server=$(head -1 "$qui/.server-x86")

echo "1. copio il progetto sul server"
ssh "$server" 'mkdir -p mshellOS && find mshellOS -mindepth 1 -maxdepth 1 ! -name build -exec rm -rf {} +'
(cd "$qui" && COPYFILE_DISABLE=1 tar -c --exclude ./build --exclude ./.git --exclude ./.claude \
    --exclude ./test/risultati --exclude ./.server-x86 --exclude .DS_Store .) | ssh "$server" 'tar -x -C mshellOS 2>/dev/null'

echo "2-3. costruisco sul server ($macchina)"
ssh "$server" "cd mshellOS && { docker image inspect mshell-debian-attrezzi >/dev/null 2>&1 || docker build -q -t mshell-debian-attrezzi strumenti >/dev/null; } && docker run --rm --privileged -v \"\$HOME/mshellOS:/w\" mshell-debian-attrezzi sh /w/costruisci.sh $macchina"

echo "riporto il disco sul Mac"
mkdir -p "$qui/build"
ssh "$server" "cat mshellOS/build/disco-$macchina.img" > "$qui/build/disco-$macchina.img"
echo "pronto: build/disco-$macchina.img"
