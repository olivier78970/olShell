import QtQml
import qs.plugins
import qs.userPlugins

// Never built: its imports are what matters. Quickshell only registers the
// QML modules a file it scans imports, and a plugin's Plugin.qml is loaded
// by address, so nothing would import the plugin's own module (its
// singletons). These two import the plugin folders, whose generated
// Imports.qml import each plugin in turn (see scripts/plugins.py). An
// import of a folder that isn't there (no userPlugins/) is ignored.
QtObject {}
