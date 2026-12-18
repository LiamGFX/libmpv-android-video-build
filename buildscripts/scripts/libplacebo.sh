#!/bin/bash -e
# libplacebo, a required mpv dependency since mpv 0.42.0. Built static and
# as small as the Apple build's (libmpv-darwin-build mk-pkg-libplacebo):
# mpv's own OpenGL ES renderer draws the video, so libplacebo's Vulkan and
# OpenGL backends, shader compilers and optional libraries stay off.

. ../../include/depinfo.sh
. ../../include/path.sh

build=_build$ndk_suffix

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf $build
	exit 0
else
	exit 255
fi

unset CC CXX # meson wants these unset

meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
	-Ddefault_library=static \
	-Dvulkan=disabled \
	-Dvk-proc-addr=disabled \
	-Dopengl=disabled \
	-Dgl-proc-addr=disabled \
	-Dd3d11=disabled \
	-Dglslang=disabled \
	-Dshaderc=disabled \
	-Dlcms=disabled \
	-Dlibdovi=disabled \
	-Dunwind=disabled \
	-Dxxhash=disabled \
	-Ddemos=false \
	-Dtests=false \
	-Dbench=false \
	-Dfuzz=false

ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install

# Part of libplacebo is C++, but its libplacebo.pc doesn't say it needs the
# C++ runtime. Linked statically into mpv's libmpv.so, that left __cxa_* and
# __gxx_personality_v0 unresolved and libc++_shared.so missing from libmpv's
# NEEDED list, so Android refused to load libmpv ("cannot locate symbol
# __gxx_personality_v0", v0.0.7-sv2). mpv links with --prefer-static, which
# reads Libs.private, so the runtime goes there. The app ships
# libc++_shared.so already (ANDROID_STL=c++_shared).
pc="$prefix_dir"/lib/pkgconfig/libplacebo.pc
if grep -q '^Libs.private:' "$pc"; then
	sed -i '/^Libs.private:/ s/$/ -lc++_shared/' "$pc"
else
	echo 'Libs.private: -lc++_shared' >>"$pc"
fi
