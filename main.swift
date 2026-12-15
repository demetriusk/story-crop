import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)

let appMenu = NSMenu()
appMenu.addItem(withTitle: "Quit Story Crop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
let appMenuItem = NSMenuItem()
appMenuItem.submenu = appMenu
app.mainMenu = NSMenu()
app.mainMenu?.addItem(appMenuItem)

app.run()
