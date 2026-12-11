# README and Marketplace artwork

The 1920 × 1080 Marketplace cover uses an unscaled 467 × 914 capture of the real Quickshell timetable. The capture uses a frozen Friday schedule, Omarchy’s Starship colors, and a 16 px base font (Style.space(350) produces a 467 px popup). The larger 16:9 canvas leaves room around the full panel without resizing or cropping it. The artwork generator checks the placed popup against its input pixel for pixel.

The README wordmark GIFs crop actual title-hover frames on dark and light themes. Each GIF plays once; the README uses the static wordmark when reduced motion is requested. The picture shows the logo, not the popup header or the version tag.

To regenerate the artwork, capture the timetable and title with the native QML components. Keep the timetable PNG at 1× and capture the hover in separate dark/light runs using the existing 454 × 875 frame layout. Begin with the title at rest in frame 000, enter hover at frame 009, then move out at frame 108; keep saving through frame 124. This lets the generator use the first sweep and the actual exit without repeating.

~~~sh
python docs/render-artwork.py \
  --popup /path/to/native-timetable.png \
  --logo docs/wordmark.png \
  --dark-frames /path/to/dark/frames \
  --light-frames /path/to/light/frames \
  --output /tmp/omasajda-artwork
~~~

This uses Pillow (12 or later) and Noto Sans. The output includes a 480 × 270 card-size check. After inspecting it, copy the generated preview.png to the repository root and the two wordmark-shimmer GIFs to docs/.
