module sceneMgr;

import sceneTree;
import bindbc.sdl;
import std.stdio;

class SceneManager {
public:
    Scene[string] scenes;
    Scene currScene;

    //-----------------------------------------------------------------------
    //  Add a scene
    //-----------------------------------------------------------------------
    void AddScene(Scene s) {
        scenes[s.name] = s;
    }

    void RemoveScene(string name) {
        scenes.remove(name);
    }

    //-----------------------------------------------------------------------
    //  Switch scene by name
    //-----------------------------------------------------------------------
    bool SwitchScene(string name) {
        if (name in scenes) {
            currScene = scenes[name];
            return true;
        }
        writeln("Scene not found: ", name);
        return false;
    }

}
