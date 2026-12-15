# Story Crop

A Finder Quick Action for macOS that crops images to 9:16 for Instagram Stories and Reels. You place the frame by hand on each image.

![Story Crop window with a 9:16 frame over a photo](docs/screenshot.png)

## Use

Select one or more images in Finder, then right-click and choose **Quick Actions > Crop for Story**.

| Input | Action |
|---|---|
| Drag or arrow keys | Move the frame |
| Scroll, pinch, `+` or `-` | Resize the frame |
| Return | Save and open the next image |
| Space | Skip this image |
| Esc | Quit |

Each crop is saved next to the original as `name-story.jpg`, 1080 × 1920, sRGB. Originals are never changed, and existing files are never overwritten. The title bar tells you when a crop is small enough to be upscaled.

It opens any image format macOS can read, including HEIC. Everything runs on your Mac, with no network access.

## Install

Requires macOS 14 or later and the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/demetriusk/story-crop.git
cd story-crop
./build.sh
```

This builds the app into `~/Applications` and adds the Quick Action to `~/Library/Services`.

If **Crop for Story** isn't in the menu, choose **Quick Actions > Customize…** and turn it on. macOS may ask once for access to folders such as Desktop or Downloads.

## Uninstall

```sh
rm -r ~/Applications/"Story Crop.app" ~/Library/Services/"Crop for Story.workflow"
```

## License

[MIT](LICENSE). Screenshot photo: [Earthrise](https://commons.wikimedia.org/wiki/File:NASA-Apollo8-Dec24-Earthrise.jpg), NASA, public domain.
