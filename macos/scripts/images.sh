#!/bin/bash
# Render README images from sample accounts.
set -eo pipefail
cd "$(dirname "$0")/.."
swift build
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
swiftc -O scripts/images.swift -o "$work/images"
for language in en zh; do
    mkdir "$work/$language"
    flags=()
    if [[ $language == zh ]]; then flags+=(--zh); fi
    .build/debug/QuotaKite --png "$work/$language" --demo "${flags[@]}"
    "$work/images" "$work/$language" "$language" ../docs/images
done

[[ $1 == --demos ]] || exit 0
mkdir -p dist
for locale in en zh ja ko es; do
    language=en
    if [[ $locale == zh ]]; then language=zh; fi
    for theme in light dark; do
        name="hero-$locale-$theme.gif"
        echo "Rendering $name"
        "$work/images" "$work/$language" "$language" ../docs/images "$locale" "$theme" gif |
            ffmpeg -v error -f rawvideo -pix_fmt rgba -s 1148x616 -r 15 -i - \
                -filter_complex 'split[frames][colors];[colors]palettegen[pal];[frames][pal]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle' \
                -loop 0 -final_delay 7 "$work/$name"
        mv "$work/$name" "../docs/images/$name"
    done
done

for language in en zh; do
    name="QuotaKite-$language.mp4"
    echo "Rendering $name"
    "$work/images" "$work/$language" "$language" ../docs/images "$language" dark video |
        ffmpeg -v error -f rawvideo -pix_fmt rgba -s 1920x1080 -r 30 -i - \
            -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' \
            -colorspace bt709 -color_trc bt709 -color_primaries bt709 -c:v libx264 -crf 15 -g 60 -movflags +faststart "$work/$name"
    mv "$work/$name" "dist/$name"
done
