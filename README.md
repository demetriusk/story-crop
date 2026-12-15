<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/icon-dark.png">
  <img src="docs/icon-light.png" width="128" height="128" alt="Story Crop icon">
</picture>

# Story Crop

A Finder Quick Action for macOS that crops images for Instagram Stories and other social formats. You place the frame by hand on each image.

![Story Crop window with a 9:16 frame over a photo](docs/story-crop.png)

## Use

Select one or more images in Finder, then right-click and choose **Quick Actions > Crop for Story**.

| Input | Action |
|---|---|
| `1` to `5` | Change the aspect ratio |
| Drag or arrow keys | Move the frame |
| Scroll, pinch, `+` or `-` | Resize the frame |
| Return | Save and open the next image |
| Space | Skip this image |
| Esc | Quit |

| Key | Format | Size | Saved as |
|---|---|---|---|
| `1` | Story, Reel or TikTok, 9:16 | 1080 × 1920 | `name-story.jpg` |
| `2` | Post, 3:4 | 1080 × 1440 | `name-3x4.jpg` |
| `3` | Post, 4:5 | 1080 × 1350 | `name-4x5.jpg` |
| `4` | Square, 1:1 | 1080 × 1080 | `name-1x1.jpg` |
| `5` | Wide, 16:9 | 1920 × 1080 | `name-16x9.jpg` |

It starts on 9:16, then remembers the last ratio you used.

Crops are saved next to the originals as sRGB JPEGs. Originals are never changed, and existing files are never overwritten. The title bar tells you when a crop is small enough to be upscaled.

It opens any image format macOS can read, including HEIC. Everything runs on your Mac, with no network access.

## Install

Requires macOS 14 or later. Works on Apple silicon and Intel.

```sh
brew install --cask demetriusk/tap/story-crop
```

If **Crop for Story** isn't in the menu, choose **Quick Actions > Customize…** and turn it on. macOS may ask for access to folders such as Desktop or Downloads.

The app isn't notarized by Apple. The Homebrew install clears the quarantine flag so it can open. If you'd rather not trust a prebuilt app, build it yourself.

### Build from source

Requires the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/demetriusk/story-crop.git
cd story-crop
./build.sh
```

This builds the app into `~/Applications` and adds the Quick Action to `~/Library/Services`.

## Uninstall

```sh
brew uninstall --cask story-crop
```

If you built from source:

```sh
rm -r ~/Applications/"Story Crop.app" ~/Library/Services/"Crop for Story.workflow"
```

## License

[MIT](LICENSE). Screenshot photo: [The Tetons and the Snake River](https://commons.wikimedia.org/wiki/File:Adams_The_Tetons_and_the_Snake_River.jpg), Ansel Adams, public domain.
