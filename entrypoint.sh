#!/bin/sh
# Runs inside the container. /files is the rendered overlay from build.sh,
# /out receives the images.
set -eu
PROFILE="${PROFILE:-netgear_r7800}"
PACKAGES=$(sed 's/#.*//' /build/packages.txt | tr -s ' \t\n' ' ')

make image PROFILE="$PROFILE" PACKAGES="$PACKAGES" FILES=/files \
     EXTRA_IMAGE_NAME="${EXTRA_IMAGE_NAME:-shed}" BIN_DIR=/out

cd /out
ls -1 *.bin *.img 2>/dev/null
echo "Installed packages:"
cat ./*.manifest | cut -d' ' -f1 | tr '\n' ' '; echo
