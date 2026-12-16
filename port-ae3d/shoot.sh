#!/bin/sh
# shoot.sh <name> [extra env...]: a 1280x720 frame after N fixed frames
# (FRAMES, 240 by default), on Vulkan (shots/<name>-vk.png) and OpenGL
# (shots/<name>-gl.png). Hidden window, no sound device (AE3D_AUDIO=0).
cd "$(dirname "$0")"
name=$1; shift
mkdir -p shots
for api in vulkan opengl; do
  tag=vk; [ $api = opengl ] && tag=gl
  env AE3D_AUDIO=0 "$@" AE3D_API=$api AE3D_ROOT=ext/ae3d AE3D_HIDDEN=1 AE3D_FRAMES=${FRAMES:-240} AE3D_TICK=60 \
    AE3D_WIDTH=1280 AE3D_HEIGHT=720 AE3D_SNAPSHOT=shots/$name-$tag.png ./build/propflight 2>&1 | grep -iv '^$' | tail -${LOG:-3}
done
