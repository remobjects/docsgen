namespace DocsGen.Editor
{
    public static class EditorAppearance
    {
        private const string preference = "DocsGenAppearance";

        private static string mode
        {
            get
            {
                var saved = NSUserDefaults.standardUserDefaults.stringForKey(preference);
                return saved == "Light" || saved == "Dark" ? saved : "Auto";
            }
        }

        private static string nextMode(string current)
        {
            return current == "Auto" ? "Light" : current == "Light" ? "Dark" : "Auto";
        }

        public static void apply()
        {
            var current = mode;
            NSApplication.sharedApplication.appearance = current == "Auto" ? null :
                NSAppearance.appearanceNamed(current == "Light" ? NSAppearanceNameAqua : NSAppearanceNameDarkAqua);
        }

        public static void cycle()
        {
            NSUserDefaults.standardUserDefaults.setObject(nextMode(mode)) forKey(preference);
            apply();
            foreach (NSWindow window in NSApplication.sharedApplication.windows)
                if (window.toolbar != null)
                    foreach (NSToolbarItem item in window.toolbar.items)
                        if (item.itemIdentifier == "Appearance")
                            configure(item);
        }

        public static void configure(NSToolbarItem item)
        {
            var current = mode;
            var symbol = current == "Light" ? "lamp.ceiling.inverse" : current == "Dark" ? "lamp.ceiling.fill" : "lamp.ceiling";
            item.label = current;
            item.paletteLabel = "Appearance";
            item.toolTip = "Appearance: " + current + ". Switch to " + nextMode(current) + ".";
            item.image = NSImage.imageWithSystemSymbolName(symbol) accessibilityDescription(item.toolTip);
        }
    }
}
