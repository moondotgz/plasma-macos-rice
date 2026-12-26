// Builds the menu bar and dock. @ICON@, @DATEFMT@ and @REPLACE@ are filled in by install.sh.
var have = t => knownWidgetTypes.indexOf(t) !== -1;
function add(panel, type, group, config) {
    if (!have(type)) { print("skipped (not installed): " + type + "\n"); return null; }
    var w = panel.addWidget(type);
    if (group) {
        w.currentConfigGroup = [group];
        for (var k in config) w.writeConfig(k, config[k]);
        w.reloadConfig();
    }
    return w;
}
var old = panels();
var spacer = "org.kde.plasma.panelspacer", small = { expanding: false, length: 5 };

var bar = new Panel;
bar.location = "top"; bar.height = 38; bar.lengthMode = "fill"; bar.floating = false; bar.opacity = "translucent";
add(bar, spacer, "General", small);
add(bar, "local.phoenix.applemenu");
add(bar, spacer, "General", small);
add(bar, "org.kde.plasma.windowtitlereborn", "Appearance", { altTxt: "Finder", isBold: true, visible: false });
add(bar, spacer, "General", small);
add(bar, "org.kde.plasma.appmenu");
add(bar, spacer);
add(bar, "org.kde.plasma.systemtray");
add(bar, "local.phoenix.spotlight");
add(bar, "local.phoenix.controlcentre");
add(bar, "org.kde.plasma.digitalclock", "Appearance", { showDate: true, dateDisplayFormat: 1, dateFormat: "custom", customDateFormat: "@DATEFMT@", autoFontAndSize: false, fontFamily: "SF Pro", fontSize: 10, fontWeight: 500 });

var dock = new Panel;
dock.location = "bottom"; dock.height = 64; dock.lengthMode = "fit"; dock.alignment = "center"; dock.floating = true; dock.opacity = "translucent";
var apps = add(dock, "org.kde.plasma.kickerdash", "General", { useCustomButtonImage: true, customButtonImage: "@ICON@" });
if (apps) apps.globalShortcut = "Alt+F1";
add(dock, "org.kde.plasma.icontasks", "General", { launchers: ["preferred://filemanager", "preferred://browser", "applications:org.kde.konsole.desktop", "applications:systemsettings.desktop"] });
add(dock, "local.phoenix.downloads");
add(dock, "local.phoenix.macostrash");

if (@REPLACE@) old.forEach(p => p.remove());
print("menu bar " + bar.id + ", dock " + dock.id + "\n");
