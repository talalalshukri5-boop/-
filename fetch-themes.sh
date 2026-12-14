#!/bin/sh
# Downloads Fluent GTK + icon themes (Win11-like) and generates a wallpaper into ./overlay
set -eu
D="$(cd "$(dirname "$0")" && pwd)/overlay"
T="$(mktemp -d)"
mkdir -p "$D/usr/share/themes" "$D/usr/share/icons" "$D/usr/share/backgrounds"
git clone -q --depth=1 https://github.com/vinceliuice/Fluent-gtk-theme "$T/gtk"
( cd "$T/gtk" && bash ./install.sh -d "$D/usr/share/themes" -c dark ) || echo "WARN: gtk theme install failed"
git clone -q --depth=1 https://github.com/vinceliuice/Fluent-icon-theme "$T/icons"
( cd "$T/icons" && bash ./install.sh -d "$D/usr/share/icons" ) || echo "WARN: icon theme install failed"
# Win11-style blue "bloom" wallpaper (PPM, 1280x720)
awk 'BEGIN{W=1280;H=720;print "P3";print W,H;print 255;
 for(y=0;y<H;y++)for(x=0;x<W;x++){
  dx=(x-W*0.5)/W;dy=(y-H*0.55)/H;d=sqrt(dx*dx+dy*dy*1.6);k=1-d*1.7;if(k<0)k=0;
  r=10+k*70;g=30+k*120;b=90+k*165;
  printf "%d %d %d\n",r,g,b}}' > "$D/usr/share/backgrounds/win11.ppm"
mkdir -p "$D/usr/local/bin"
wget -q -O "$D/usr/local/bin/winetricks" https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks && chmod 755 "$D/usr/local/bin/winetricks" || echo "WARN: winetricks download failed"
rm -rf "$T"
