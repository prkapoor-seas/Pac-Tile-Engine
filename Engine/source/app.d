module app;

import ui.tilemap_view;
import std.stdio;

void main(string[] args)
{
    // goes directedly into play mode if --play <levelpath> is given
    if (args.length > 2 && args[1] == "--play") {
        import gameapplication;
        string levelPath = args[2];
        writeln("Launching game with level: ", levelPath);
        GameApplication app = GameApplication("Pac-Man", levelPath);
        app.RunLoop();
        return;
    }

    // goes into tilemap editor mode direct by running dub
    auto editor = new TileMapView("Tile Map + Levels", "level_export_Option1.json", 1);
    editor.runLoop();
}
