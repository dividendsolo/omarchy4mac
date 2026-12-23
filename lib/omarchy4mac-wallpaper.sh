desktop_picture() {
  osascript -l JavaScript -e 'ObjC.import("AppKit")' -e 'function run() {
    return ObjC.unwrap($.NSWorkspace.sharedWorkspace.desktopImageURLForScreen($.NSScreen.mainScreen).path) || ""
  }' 2>/dev/null
}

set_desktop_picture() {
  osascript -l JavaScript -e 'ObjC.import("AppKit")' -e 'function run(argv) {
    const url = $.NSURL.fileURLWithPath(argv[0])
    for (const screen of $.NSScreen.screens.js)
      if (!$.NSWorkspace.sharedWorkspace.setDesktopImageURLForScreenOptionsError(url, screen, $(), null))
        throw new Error("macOS refused the picture")
  }' "$1" >/dev/null 2>&1
}
