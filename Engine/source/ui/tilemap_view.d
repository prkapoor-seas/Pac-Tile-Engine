module ui.tilemap_view;

import bindbc.sdl;
import std.stdio;
import std.string : fromStringz, toLower, strip;
import std.file : exists, write;
import std.conv : to;
import std.format;
import std.process : spawnProcess, Config;
import std.file : thisExePath;
import std.path : dirName, baseName, stripExtension, buildPath;
import tools.text_utils;
import std.json;
import std.file : readText;
import std.array : join;
import sdl.keyboard; // for text input/keycodes
import sdl.keycode;
import std.math : isNaN;
version(Windows) {
    import core.sys.windows.commdlg;
    import core.sys.windows.windows;
    import core.stdc.wchar_ : wcslen;
    pragma(lib, "comdlg32");
}

import ui.tilemap.tilemap;
import ui.level_select;

enum SDL_EVENT_QUIT = 0x100;
enum SDL_WINDOW_RESIZABLE = 0x00000004;
enum SDL_EVENT_TEXT_INPUT = 0x302;
enum SDL_EVENT_KEY_DOWN = 0x300;

struct UIButton {
    SDL_FRect rect;
    SDL_Texture* tex;
    string label;
}

class TileMapView {
    enum int MAP_W = 650;
    enum int WINDOW_H = 880;
    enum int PALETTE_WIDTH = 420;
    enum int INSPECTOR_W = 300;
    enum int WINDOW_W = MAP_W + PALETTE_WIDTH + INSPECTOR_W;
    enum int LEVEL_BAR_H = 80;

    SDL_Window* window;
    SDL_Renderer* renderer;
    bool running = true;

    string levelJsonFile;
    int lvl;

    UIButton saveBtn;
    UIButton continueBtn;
    UIButton addTileBtn;
    UIButton addScriptBtn;
    UIButton removeScriptBtn;
    UIButton addComponentBtn;
    UIButton deleteComponentBtn;
    UIButton[4] levelBtns;
    string lastOpenedDir = ".\\assets\\images";
    string lastScriptDir = ".\\assets\\scripts";
    SDL_Texture* inspectorTextTex;
    SDL_FRect inspectorTextRect;
    float inspectorX;
    JSONValue tilePrefabs;
    bool hasPrefabs = false;
    SDL_Texture*[] inspectorLines;
    SDL_FRect[] inspectorLineRects;
    struct InspectorEntry {
        SDL_Texture* tex;
        SDL_FRect rect;
        bool editable;
        string tileKey;
        size_t compIndex;
        string field;
    }
    InspectorEntry[] inspectorEntries;
    bool editing = false;
    size_t editingIndex = 0;
    string editBuffer;
    SDL_Texture* editTex;
    SDL_FRect editRect;
    float inspectorScrollY = 20.0f;
    string resolveLevelPath(int level) {
        string edited = format("level_export_Option%dEdit.json", level);
        if (exists(edited)) {
            return edited;
        }
        return format("level_export_Option%d.json", level);
    }

    this(string title, string jsonFilename, int level) {
        levelJsonFile = resolveLevelPath(level);
        lvl = level;

        window = SDL_CreateWindow(title.ptr, WINDOW_W, WINDOW_H, SDL_WINDOW_RESIZABLE);
        renderer = SDL_CreateRenderer(window, null);

        if (window is null || renderer is null) {
            writeln("Failed to create TileMapView window/renderer: ", fromStringz(SDL_GetError()));
            running = false;
            return;
        }

        saveBtn = UIButton(SDL_FRect(0,0,0,0), null, "Save");
        continueBtn = UIButton(SDL_FRect(0,0,0,0), null, "Start");
        addTileBtn = UIButton(SDL_FRect(0,0,0,0), null, "+");
        addScriptBtn = UIButton(SDL_FRect(0,0,0,0), null, "Add Script");
        removeScriptBtn = UIButton(SDL_FRect(0,0,0,0), null, "Remove Script");
        addComponentBtn = UIButton(SDL_FRect(0,0,0,0), null, "Add Component");
        deleteComponentBtn = UIButton(SDL_FRect(0,0,0,0), null, "Delete Component");
        inspectorTextTex = null;
        initLevelButtons();

        setButtonTextTexture(saveBtn, "Save");
        setButtonTextTexture(continueBtn, "Start");
        setButtonTextTexture(addScriptBtn, "Add Script");
        setButtonTextTexture(removeScriptBtn, "Remove Script");
        setButtonTextTexture(addComponentBtn, "Add Component");
        setButtonTextTexture(deleteComponentBtn, "Delete Component");

        loadPrefabs(levelJsonFile);
    }

    string openTileFileDialog() {
        version(Windows) {
            wchar[260] buffer;
            buffer[0] = 0;
            wchar[] filter = to!(wstring)("BMP Files (*.bmp)\0*.bmp\0All Files (*.*)\0*.*\0\0").dup;
            wchar[] initDir = to!(wstring)(lastOpenedDir).dup;

            OPENFILENAMEW ofn;
            ofn.lStructSize = OPENFILENAMEW.sizeof;
            ofn.hwndOwner = null;
            ofn.lpstrFile = buffer.ptr;
            ofn.nMaxFile = buffer.length;
            ofn.lpstrFilter = filter.ptr;
            ofn.nFilterIndex = 1;
            ofn.lpstrInitialDir = initDir.ptr;
            ofn.Flags = OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;

            if (GetOpenFileNameW(&ofn) != 0) {
                auto len = wcslen(buffer.ptr);
                lastOpenedDir = ".";
                return to!string(buffer[0 .. len]);
            }
        }
        writeln("File dialog interrupted. click + again.");
        return "";
    }

    string openScriptFileDialog() {
        version(Windows) {
            wchar[260] buffer;
            buffer[0] = 0;
            wchar[] filter = to!(wstring)("D Files (*.d)\0*.d\0All Files (*.*)\0*.*\0\0").dup;
            wchar[] initDir = to!(wstring)(lastScriptDir).dup;

            OPENFILENAMEW ofn;
            ofn.lStructSize = OPENFILENAMEW.sizeof;
            ofn.hwndOwner = null;
            ofn.lpstrFile = buffer.ptr;
            ofn.nMaxFile = buffer.length;
            ofn.lpstrFilter = filter.ptr;
            ofn.nFilterIndex = 1;
            ofn.lpstrInitialDir = initDir.ptr;
            ofn.Flags = OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;

            if (GetOpenFileNameW(&ofn) != 0) {
                auto len = wcslen(buffer.ptr);
                lastScriptDir = ".";
                return to!string(buffer[0 .. len]);
            }
        }
        writeln("Script file dialog interrupted.");
        return "";
    }

    void setButtonTextTexture(ref UIButton btn, string text) {
        SDL_Color white = SDL_Color(255, 255, 255, 255);
        SDL_FRect dummy;
        auto tex = makeTextTexture(renderer, text, 20.0f, white, 0, 0, dummy);
        if (tex !is null) {
            btn.tex = tex;
        }
    }

    void clearInspectorLines() {
        foreach (t; inspectorLines) {
            if (t !is null) SDL_DestroyTexture(t);
        }
        inspectorLines = [];
        inspectorLineRects = [];
        foreach (e; inspectorEntries) {
            if (e.tex !is null) SDL_DestroyTexture(e.tex);
        }
        inspectorEntries = [];
        if (editing) {
            SDL_StopTextInput(window);
        }
        if (editTex !is null) {
            SDL_DestroyTexture(editTex);
            editTex = null;
        }
        editing = false;
        editBuffer = "";
        inspectorScrollY = 20.0f;
    }

    void setInspectorLines(string[] lines) {
        clearInspectorLines();
        SDL_Color white = SDL_Color(255, 255, 255, 255);
        float y = 20.0f;
        foreach (line; lines) {
            SDL_FRect rect;
            auto tex = makeTextTexture(renderer, line, 16.0f, white, inspectorX + 12.0f, y, rect);
            if (tex !is null) {
                inspectorLines ~= tex;
                inspectorLineRects ~= rect;
                y += rect.h + 6.0f;
            }
        }
        // Fallback if nothing rendered
        if (inspectorLines.length == 0) {
            SDL_FRect rect;
            auto tex = makeTextTexture(renderer, "(no data)", 16.0f, white, inspectorX + 12.0f, y, rect);
            if (tex !is null) {
                inspectorLines ~= tex;
                inspectorLineRects ~= rect;
            }
        }
    }

    void updateInspector(string msg) {
        clearInspectorLines();
        SDL_Color white = SDL_Color(255, 255, 255, 255);
        inspectorTextTex = makeTextTexture(renderer, msg, 18.0f, white, inspectorX + 12.0f, 20.0f, inspectorTextRect);
    }

    JSONValue makeSpriteComp(string image, int sw = 32, int sh = 32, int srcW = 32, int srcH = 32) {
        JSONValue[string] m;
        m["type"] = JSONValue("SpriteRendererComponent");
        m["image"] = JSONValue(image);
        m["spriteWidth"] = JSONValue(sw);
        m["spriteHeight"] = JSONValue(sh);
        m["sourceWidth"] = JSONValue(srcW);
        m["sourceHeight"] = JSONValue(srcH);
        return JSONValue(m);
    }
    JSONValue makeColliderComp(int w, int h, int ox = 0, int oy = 0) {
        JSONValue[string] m;
        m["type"] = JSONValue("BoxColliderComponent");
        m["w"] = JSONValue(w);
        m["h"] = JSONValue(h);
        m["offsetX"] = JSONValue(ox);
        m["offsetY"] = JSONValue(oy);
        return JSONValue(m);
    }
    JSONValue makeAnimatorComp(string animJson, string play) {
        JSONValue[string] m;
        m["type"] = JSONValue("AnimatorComponent");
        m["animJson"] = JSONValue(animJson);
        m["play"] = JSONValue(play);
        return JSONValue(m);
    }
    JSONValue makeScriptComp(string scriptName, double speed = double.nan) {
        JSONValue[string] m;
        m["type"] = JSONValue("ScriptComponent");
        m["script"] = JSONValue(scriptName);
        return JSONValue(m);
    }

    JSONValue makeDefaultComponentFor(string canonical) {
        auto norm = toLower(canonical).strip();
        if (norm == "spriterenderercomponent") {
            return makeSpriteComp("");
        }
        if (norm == "boxcollidercomponent") {
            return makeColliderComp(32, 32, 0, 0);
        }
        if (norm == "animatorcomponent") {
            return makeAnimatorComp("", "");
        }
        if (norm == "scriptcomponent") {
            return makeScriptComp("");
        }
        // unknown: return empty (caller will handle)
        return JSONValue();
    }

    JSONValue defaultTilePrefabs() {
        JSONValue[string] pref;
        // wall 0
        pref["0"] = JSONValue([
            "name": JSONValue("wall"),
            "layer": JSONValue(1),
            "components": JSONValue([makeSpriteComp("assets/images/wall.bmp"), makeColliderComp(32,32)])
        ]);
        // pellet 2
        pref["2"] = JSONValue([
            "name": JSONValue("pellet"),
            "layer": JSONValue(1),
            "components": JSONValue([makeSpriteComp("assets/images/pellet.bmp"), makeColliderComp(32,32)])
        ]);
        // power pellet 3
        pref["3"] = JSONValue([
            "name": JSONValue("powerpellet"),
            "layer": JSONValue(1),
            "components": JSONValue([makeSpriteComp("assets/images/power_pellet.bmp"), makeColliderComp(32,32)])
        ]);
        // pacman 4
        pref["4"] = JSONValue([
            "name": JSONValue("pacman"),
            "layer": JSONValue(2),
            "components": JSONValue([
                makeSpriteComp("assets/images/pacman_spritesheet.bmp"),
                makeColliderComp(20,20,8,8),
                makeAnimatorComp("pacman_animation.json", "normal"),
                makeScriptComp("PacManScriptComponent")
            ])
        ]);
        // ghost 5
        pref["5"] = JSONValue([
            "name": JSONValue("ghost"),
            "layer": JSONValue(2),
            "components": JSONValue([
                makeSpriteComp("assets/images/ghost.bmp"),
                makeColliderComp(20,20,8,8),
                makeScriptComp("GhostScriptComponent", 0.25)
            ])
        ]);
        return JSONValue(pref);
    }

    string valueToString(JSONValue v) {
        switch (v.type) {
            case JSONType.STRING: return cast(string)v.str;
            case JSONType.INTEGER: return v.integer.to!string;
            case JSONType.UINTEGER: return v.uinteger.to!string;
            case JSONType.FLOAT: return v.floating.to!string;
            case JSONType.TRUE: return "true";
            case JSONType.FALSE: return "false";
            case JSONType.NULL: return "null";
            default: return v.toString();
        }
    }

    string getFieldValue(string tileKey, size_t compIdx, string field) {
        if (!hasPrefabs || tilePrefabs.type != JSONType.OBJECT) return "";
        if (!(tileKey in tilePrefabs.object)) return "";
        auto def = tilePrefabs[tileKey];
        if (!("components" in def.object)) return "";
        auto arr = def["components"].array;
        if (compIdx >= arr.length || arr[compIdx].type != JSONType.OBJECT) return "";
        auto obj = arr[compIdx].object;
        if (("type" in obj) && obj["type"].type == JSONType.STRING && cast(string)obj["type"].str == "ScriptComponent" && field != "script") {
            return "";
        }
        if (!(field in obj)) return "";
        return valueToString(obj[field]);
    }

    void setFieldValue(string tileKey, size_t compIdx, string field, string newVal) {
        if (!hasPrefabs || tilePrefabs.type != JSONType.OBJECT) return;
        if (!(tileKey in tilePrefabs.object)) return;
        auto def = tilePrefabs[tileKey];
        if (!("components" in def.object)) return;
        auto arr = def["components"].array;
        if (compIdx >= arr.length || arr[compIdx].type != JSONType.OBJECT) return;
        auto obj = arr[compIdx].object;
        if (("type" in obj) && obj["type"].type == JSONType.STRING && cast(string)obj["type"].str == "ScriptComponent" && field != "script") {
            return; // ignore editing non-script fields for scripts
        }
        // try int, then float, fallback string
        try {
            int iv = to!int(newVal);
            obj[field] = JSONValue(iv);
        } catch (Exception) {
            try {
                double dv = to!double(newVal);
                obj[field] = JSONValue(dv);
            } catch (Exception) {
                obj[field] = JSONValue(newVal);
            }
        }
        arr[compIdx] = JSONValue(obj);
        def["components"] = JSONValue(arr);
        tilePrefabs[tileKey] = def;
    }

    // Strip any ScriptComponent extra fields (keep only type and script).
    JSONValue sanitizePrefabs(JSONValue prefabs) {
        if (prefabs.type != JSONType.OBJECT) return prefabs;
        auto pObj = prefabs.object;
        foreach (k, v; pObj) {
            if (v.type != JSONType.OBJECT) continue;
            auto def = v.object;
            if (!("components" in def) || def["components"].type != JSONType.ARRAY) continue;
            JSONValue[] comps = def["components"].array;
            bool[string] seenScripts;
            foreach (i, compVal; comps) {
                if (compVal.type != JSONType.OBJECT) continue;
                auto comp = compVal.object;
                if (("type" in comp) && comp["type"].type == JSONType.STRING && cast(string)comp["type"].str == "ScriptComponent") {
                    string scriptName = ("script" in comp && comp["script"].type == JSONType.STRING) ? toLower(cast(string)comp["script"].str).strip() : "";
                    // skip duplicate scripts on the same tile (case-insensitive)
                    if (scriptName.length && scriptName in seenScripts) {
                        comps[i] = JSONValue(); // will be filtered out later
                        continue;
                    }
                    if (scriptName.length) seenScripts[scriptName] = true;
                    JSONValue[string] cleaned;
                    cleaned["type"] = comp["type"];
                    if ("script" in comp) cleaned["script"] = comp["script"];
                    comps[i] = JSONValue(cleaned);
                }
            }
            // remove any empty placeholder entries
            JSONValue[] filtered;
            foreach (c; comps) {
                if (c.type == JSONType.NULL) continue;
                filtered ~= c;
            }
            comps = filtered;
            def["components"] = JSONValue(comps);
            pObj[k] = JSONValue(def);
        }
        return JSONValue(pObj);
    }

    // Pop up a small SDL window for text editing. Returns new text if confirmed, empty string if cancelled.
    string promptForText(string label, string initialText) {
        auto inputWin = SDL_CreateWindow(label.ptr, 420, 180, SDL_WINDOW_RESIZABLE);
        if (inputWin is null) {
            writeln("Failed to create input window: ", fromStringz(SDL_GetError()));
            return "";
        }
        auto inputRenderer = SDL_CreateRenderer(inputWin, null);
        if (inputRenderer is null) {
            writeln("Failed to create input renderer: ", fromStringz(SDL_GetError()));
            SDL_DestroyWindow(inputWin);
            return "";
        }

        SDL_RaiseWindow(inputWin);
        SDL_StartTextInput(inputWin);
        SDL_Color white = SDL_Color(255,255,255,255);
        string buffer = initialText;
        bool running = true;
        bool accepted = false;
        SDL_Event ev;
        while (running) {
            while (SDL_PollEvent(&ev)) {
                if (ev.type == SDL_EVENT_QUIT || ev.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                    running = false;
                    break;
                } else if (ev.type == SDL_EVENT_TEXT_INPUT) {
                    buffer ~= to!string(fromStringz(ev.text.text));
                } else if (ev.type == SDL_EVENT_KEY_DOWN) {
                    auto key = ev.key.key;
                    if (key == SDL_KeyCode.enter || key == SDL_KeyCode.return2 || key == SDL_KeyCode.kpEnter) {
                        accepted = true;
                        running = false;
                    } else if (key == SDL_KeyCode.escape) {
                        running = false;
                    } else if (key == SDL_KeyCode.backspace) {
                        if (buffer.length) buffer = buffer[0 .. $-1];
                    } else {
                        int kc = cast(int)key;
                        // Fallback: append printable ASCII when text event not firing.
                        if (kc >= 32 && kc <= 126) {
                            buffer ~= cast(char)kc;
                        }
                    }
                }
            }

            SDL_SetRenderDrawColor(inputRenderer, 20, 20, 30, 255);
            SDL_RenderClear(inputRenderer);

            SDL_FRect labelRect;
            auto labelTex = makeTextTexture(inputRenderer, label, 18.0f, white, 16, 16, labelRect);
            if (labelTex !is null) {
                SDL_RenderTexture(inputRenderer, labelTex, null, &labelRect);
                SDL_DestroyTexture(labelTex);
            }

            string display = buffer ~ "|";
            SDL_FRect textRect;
            auto textTex = makeTextTexture(inputRenderer, display, 18.0f, white, 16, 70, textRect);
            if (textTex !is null) {
                SDL_RenderTexture(inputRenderer, textTex, null, &textRect);
                SDL_DestroyTexture(textTex);
            }

            SDL_RenderPresent(inputRenderer);
            SDL_Delay(10);
        }

        SDL_StopTextInput(inputWin);
        SDL_DestroyRenderer(inputRenderer);
        SDL_DestroyWindow(inputWin);
        return accepted ? buffer : "";
    }

    void updateEditTextureVisual() {
        if (!editing || editingIndex >= inspectorLineRects.length) return;
        if (editTex !is null) {
            SDL_DestroyTexture(editTex);
            editTex = null;
        }
        SDL_Color yellow = SDL_Color(255, 255, 0, 255);
        auto baseRect = inspectorLineRects[editingIndex];
        string display = editBuffer ~ "|";
        editTex = makeTextTexture(renderer, display, 16.0f, yellow, baseRect.x, baseRect.y, editRect);
    }

    void beginEditing(size_t idx) {
        if (idx >= inspectorEntries.length) return;
        auto entry = inspectorEntries[idx];
        if (!entry.editable) return;
        editing = true;
        editingIndex = idx;
        editBuffer = getFieldValue(entry.tileKey, entry.compIndex, entry.field);
        updateEditTextureVisual();
        SDL_StartTextInput(window);
    }

    void cancelEditing() {
        if (!editing) return;
        editing = false;
        SDL_StopTextInput(window);
        if (editTex !is null) {
            SDL_DestroyTexture(editTex);
            editTex = null;
        }
    }

    void commitEditing(int currentTile) {
        if (!editing) return;
        auto entry = inspectorEntries[editingIndex];
        setFieldValue(entry.tileKey, entry.compIndex, entry.field, editBuffer);
        SDL_StopTextInput(window);
        editing = false;
        if (editTex !is null) {
            SDL_DestroyTexture(editTex);
            editTex = null;
        }
        if (currentTile >= 0) {
            rebuildInspectorForTile(currentTile);
        }
    }

    void loadPrefabs(string path) {
        hasPrefabs = false;
        tilePrefabs = JSONValue();
        try {
            string exePrefab = buildPath(dirName(thisExePath()), "level_export_prefabs.json");
            string cwdPrefab = "level_export_prefabs.json";
            string globalPrefab = exists(exePrefab) ? exePrefab : cwdPrefab;
            if (exists(globalPrefab)) {
                auto txt = readText(globalPrefab);
                auto parsed = parseJSON(txt);
                if (parsed.type == JSONType.OBJECT && "tilePrefabs" in parsed.object) {
                    tilePrefabs = parsed["tilePrefabs"];
                    hasPrefabs = tilePrefabs.type == JSONType.OBJECT;
                }
            }
        } catch (Exception e) {
            writeln("Failed to load prefabs from ", path, ": ", e.msg);
        }
        // If no prefabs found, seed with defaults
        if (!hasPrefabs) {
            tilePrefabs = defaultTilePrefabs();
            hasPrefabs = true;
        }
        tilePrefabs = sanitizePrefabs(tilePrefabs);

        // Initial inspector message
        setInspectorLines(["Select a tile to see components"]);
    }

    void persistPrefabs() {
        if (!hasPrefabs || tilePrefabs.type != JSONType.OBJECT) return;
        JSONValue root;
        root["tilePrefabs"] = sanitizePrefabs(tilePrefabs);
        // Persist a global prefabs file next to the executable to avoid working directory changes
        string prefPath = buildPath(dirName(thisExePath()), "level_export_prefabs.json");
        write(prefPath, root.toString());
    }

    void ensureTileEntry(string key) {
        if (tilePrefabs.type != JSONType.OBJECT) {
            tilePrefabs = defaultTilePrefabs();
        }
        if (!(key in tilePrefabs.object)) {
            JSONValue[string] def;
            def["name"] = JSONValue("tile" ~ key);
            def["layer"] = JSONValue(0);
            JSONValue[] comps;
            def["components"] = JSONValue(comps);
            tilePrefabs[key] = JSONValue(def);
        }
    }

    void addScriptComponent(int tileIndex, string scriptName) {
        if (!hasPrefabs) return;
        string normalized = toLower(scriptName).strip();
        if (!normalized.length) return;
        string key = tileIndex.to!string;
        ensureTileEntry(key);
        auto def = tilePrefabs[key].object;
        JSONValue[] comps;
        if ("components" in def && def["components"].type == JSONType.ARRAY) {
            comps = def["components"].array;
        }
        foreach (c; comps) {
            if (c.type == JSONType.OBJECT && "type" in c.object && cast(string)c["type"].str == "ScriptComponent") {
                if ("script" in c.object && c["script"].type == JSONType.STRING && toLower(cast(string)c["script"].str).strip() == normalized) {
                    writeln("Script ", scriptName, " already added to tile ", tileIndex);
                    return;
                }
            }
        }
        JSONValue[string] scriptObj;
        scriptObj["type"] = JSONValue("ScriptComponent");
        scriptObj["script"] = JSONValue(scriptName);
        comps ~= JSONValue(scriptObj);
        def["components"] = JSONValue(comps);
        tilePrefabs[key] = JSONValue(def);
        persistPrefabs();
        rebuildInspectorForTile(tileIndex);
    }

    void removeScriptComponent(int tileIndex, string scriptName) {
        if (!hasPrefabs || scriptName.length == 0) return;
        string normalized = toLower(scriptName).strip();
        if (!normalized.length) return;
        string key = tileIndex.to!string;
        if (!(key in tilePrefabs.object)) return;
        auto def = tilePrefabs[key].object;
        if (!("components" in def) || def["components"].type != JSONType.ARRAY) return;
        JSONValue[] comps = def["components"].array;
        JSONValue[] filtered;
        foreach (c; comps) {
            bool isScript = c.type == JSONType.OBJECT && "type" in c.object && cast(string)c["type"].str == "ScriptComponent";
            string name = (isScript && "script" in c.object && c["script"].type == JSONType.STRING) ? toLower(cast(string)c["script"].str).strip() : "";
            if (isScript && name == normalized) {
                continue; // drop it
            }
            filtered ~= c;
        }
        def["components"] = JSONValue(filtered);
        tilePrefabs[key] = JSONValue(def);
        persistPrefabs();
        rebuildInspectorForTile(tileIndex);
    }

    string canonicalComponentType(string compType) {
        auto norm = toLower(compType).strip();
        if (norm == "spriterenderercomponent" || norm == "spriterenderer" || norm == "sprite") {
            return "SpriteRendererComponent";
        }
        if (norm == "boxcollidercomponent" || norm == "boxcollider" || norm == "collider") {
            return "BoxColliderComponent";
        }
        if (norm == "animatorcomponent" || norm == "animator") {
            return "AnimatorComponent";
        }
        if (norm == "scriptcomponent" || norm == "script") {
            return "ScriptComponent";
        }
        return compType.strip();
    }

    void addGenericComponent(int tileIndex, string compType) {
        if (!hasPrefabs) return;
        string key = tileIndex.to!string;
        if (!compType.length) return;
        string canonical = canonicalComponentType(compType);
        if (!canonical.length) return;
        ensureTileEntry(key);
        auto def = tilePrefabs[key].object;
        JSONValue[] comps;
        if ("components" in def && def["components"].type == JSONType.ARRAY) {
            comps = def["components"].array;
        }
        auto compVal = makeDefaultComponentFor(canonical);
        if (compVal.type == JSONType.NULL) {
            JSONValue[string] obj;
            obj["type"] = JSONValue(canonical);
            comps ~= JSONValue(obj);
        } else {
            // ensure type uses original canonical casing
            auto m = compVal.object;
            m["type"] = JSONValue(canonical);
            comps ~= JSONValue(m);
        }
        def["components"] = JSONValue(comps);
        tilePrefabs[key] = JSONValue(def);
        persistPrefabs();
        rebuildInspectorForTile(tileIndex);
    }

    void deleteGenericComponent(int tileIndex, string compType) {
        if (!hasPrefabs) return;
        string normalized = toLower(compType).strip();
        if (!normalized.length) return;
        string key = tileIndex.to!string;
        if (!(key in tilePrefabs.object)) return;
        auto def = tilePrefabs[key].object;
        if (!("components" in def) || def["components"].type != JSONType.ARRAY) return;
        JSONValue[] comps = def["components"].array;
        JSONValue[] filtered;
        bool removed = false;
        foreach (c; comps) {
            if (!removed && c.type == JSONType.OBJECT && "type" in c.object) {
                auto t = c.object["type"];
                if (t.type == JSONType.STRING && toLower(cast(string)t.str).strip() == normalized) {
                    removed = true;
                    continue;
                }
            }
            filtered ~= c;
        }
        if (removed) {
            def["components"] = JSONValue(filtered);
            tilePrefabs[key] = JSONValue(def);
            persistPrefabs();
            rebuildInspectorForTile(tileIndex);
        } else {
            writeln("Component ", compType, " not found on tile ", tileIndex);
        }
    }

    string describeTile(int tileIndex) {
        if (!hasPrefabs || tilePrefabs.type != JSONType.OBJECT) {
            return format("Tile %d (no prefab data)", tileIndex);
        }
        string key = tileIndex.to!string;
        if (!(key in tilePrefabs.object)) {
            return format("Tile %d (no prefab entry)", tileIndex);
        }
        auto def = tilePrefabs[key];
        if (!("components" in def.object) || def["components"].type != JSONType.ARRAY) {
            return format("Tile %d (no components listed)", tileIndex);
        }
        string[] comps;
        foreach (compVal; def["components"].array) {
            if (compVal.type == JSONType.OBJECT && "type" in compVal.object) {
                comps ~= cast(string)compVal["type"].str;
            }
        }
        string compStr = comps.length ? comps.join(", ") : "None";
        return format("Tile %d components: %s", tileIndex, compStr);
    }

    void rebuildInspectorForTile(int tileIndex) {
        string key = tileIndex.to!string;
        InspectorEntry[] entries;
        // Header
        entries ~= InspectorEntry(null, SDL_FRect(0,0,0,0), false, key, 0, "");
        string header = describeTile(tileIndex);

        SDL_Color white = SDL_Color(255, 255, 255, 255);
        clearInspectorLines();
        float y = 20.0f;
        auto addLine = (string text, bool editable, size_t compIdx = 0, string field = "") {
            SDL_FRect rect;
            auto tex = makeTextTexture(renderer, text, 16.0f, white, inspectorX + 12.0f, y, rect);
            if (tex !is null) {
                inspectorLines ~= tex;
                inspectorLineRects ~= rect;
                inspectorEntries ~= InspectorEntry(tex, rect, editable, key, compIdx, field);
                y += rect.h + 6.0f;
            }
        };

        addLine(header, false);

        if (hasPrefabs && tilePrefabs.type == JSONType.OBJECT && key in tilePrefabs.object) {
            auto def = tilePrefabs[key];
            if ("components" in def.object && def["components"].type == JSONType.ARRAY) {
                size_t compIdx = 0;
                foreach (compVal; def["components"].array) {
                    if (compVal.type != JSONType.OBJECT) { compIdx++; continue; }
                    auto comp = compVal.object;
                    string ctype = ("type" in comp) ? cast(string)comp["type"].str : "Component";
                    addLine("[" ~ ctype ~ "]", false, compIdx);
                    foreach (k, v; comp) {
                        if (k == "type") continue;
                        if (ctype == "ScriptComponent" && k != "script") continue;
                        string val = valueToString(v);
                        addLine("  " ~ k ~ ": " ~ val, true, compIdx, k);
                    }
                    compIdx++;
                }
            }
        }

        if (inspectorLines.length == 0) {
            SDL_FRect rect;
            auto tex = makeTextTexture(renderer, "(no data)", 16.0f, white, inspectorX + 12.0f, y, rect);
            if (tex !is null) {
                inspectorLines ~= tex;
                inspectorLineRects ~= rect;
            }
        }
    }

    JSONValue tilesToJSON(DrawableTileMap dt) {
        JSONValue[] rows;
        for (int y = 0; y < dt.mMapYSize; y++) {
            JSONValue[] row;
            for (int x = 0; x < dt.mMapXSize; x++) {
                row ~= JSONValue(dt.mTiles[x][y]);
            }
            rows ~= JSONValue(row);
        }
        return JSONValue(rows);
    }

    void initLevelButtons() {
        string[4] labels = ["Level 1", "Level 2", "Level 3", "Level 4"];
        for (int i = 0; i < 4; ++i) {
            levelBtns[i] = UIButton(SDL_FRect(0,0,0,0), null, labels[i]);
            string imgPath = format("assets/images/%d.bmp", i + 1);
            loadButtonTexture(levelBtns[i], imgPath);
        }
    }

    void loadButtonTexture(ref UIButton btn, string path) {
        if (!exists(path)) {
            btn.tex = null;
            return;
        }
        auto surf = SDL_LoadBMP(path.ptr);
        if (surf is null) {
            writeln("LoadBMP failed for '", path, "': ", fromStringz(SDL_GetError()));
            btn.tex = null;
            return;
        }
        auto tex = SDL_CreateTextureFromSurface(renderer, surf);

        btn.tex = tex;
    }

    void runLoop() {
        if (!running) return;

        string atlasPath = "./assets/images/tilemap_atlas.bmp";
        if (!exists(atlasPath)) {
            writeln("Tilemap atlas not found at '", atlasPath, "'. Please put the atlas there.");
            cleanup();
            return;
        }

        auto ts = TileSet(renderer, atlasPath, 32, 3, 2);
        auto dt = DrawableTileMap(ts);

        try {
            if (!dt.LoadJSON(levelJsonFile)) {
                writeln("Failed to load tilemap from JSON: ", levelJsonFile);
            }
        } catch (Exception e) {
            writeln("Exception loading tilemap JSON: ", e.msg);
        }

        bool gameIsRunning = true;
        int zoomFactor = 1;

        int PALETTE_X = WINDOW_W - PALETTE_WIDTH - INSPECTOR_W;
        inspectorX = WINDOW_W - INSPECTOR_W;

        int thumbScale = 3;
        int thumbSize = ts.mTileSize * thumbScale;
        int paletteCols = PALETTE_WIDTH / thumbSize;
        if (paletteCols < 1) paletteCols = 1;
        int gridOffsetY = 100;

        int currentSelectedTile = -1;
        bool prevLeftDown = false;

        float btnW = 140.0f;
        float btnH = 40.0f;
        float spacing = 12.0f;
        float btnY = WINDOW_H - LEVEL_BAR_H - btnH - 16.0f;
        float saveX = PALETTE_X + 16.0f;
        float contX = PALETTE_X + 16.0f + btnW + spacing;

        saveBtn.rect = SDL_FRect(saveX, btnY, btnW, btnH);
        continueBtn.rect = SDL_FRect(contX, btnY, btnW, btnH);
        float addSize = 40.0f;
        float scriptW = 130.0f;
        float removeW = 140.0f;
        float addCompW = 150.0f;
        float delCompW = 150.0f;
        float scriptH = addSize;
        float rowY = 12.0f;
        float row2Y = rowY + scriptH + 8.0f;
        addTileBtn.rect = SDL_FRect(PALETTE_X + PALETTE_WIDTH - addSize - 12.0f, rowY, addSize, addSize);
        addScriptBtn.rect = SDL_FRect(addTileBtn.rect.x - scriptW - 12.0f, rowY, scriptW, scriptH);
        removeScriptBtn.rect = SDL_FRect(addScriptBtn.rect.x - removeW - 12.0f, rowY, removeW, scriptH);
        addComponentBtn.rect = SDL_FRect(addScriptBtn.rect.x, row2Y, addCompW, scriptH);
        deleteComponentBtn.rect = SDL_FRect(removeScriptBtn.rect.x, row2Y, delCompW, scriptH);

        updateInspector("Select a tile");

        // Layout level buttons along bottom bar
        float levelBarY = WINDOW_H - LEVEL_BAR_H + 10.0f;
        float levelBtnW = 140.0f;
        float levelBtnH = 40.0f;
        float totalWidth = levelBtnW * 4 + spacing * 3;
        float startX = (WINDOW_W - totalWidth) / 2.0f;
        for (int i = 0; i < 4; ++i) {
            float x = startX + i * (levelBtnW + spacing);
            levelBtns[i].rect = SDL_FRect(x, levelBarY, levelBtnW, levelBtnH);
        }

        SDL_Event event;

        while (gameIsRunning) {
            while (SDL_PollEvent(&event)) {
                if (event.type == SDL_EVENT_QUIT) {
                    gameIsRunning = false;
                    break;
                }
                else if (event.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                    gameIsRunning = false;
                    break;
                }
                else if (event.type == 0x401) {
                    int mx = cast(int) event.button.x;
                    int my = cast(int) event.button.y;
                    if (pointInRect(mx, my, addTileBtn.rect)) {
                        string newTilePath = openTileFileDialog();
                        if (newTilePath.length) {
                            bool added = ts.AddTileFromFile(renderer, newTilePath);
                            bool addedDt = dt.mTileSet.AddTileFromFile(renderer, newTilePath);
                            if (added && addedDt) {
                                writeln("Added new tile from ", newTilePath);
                            } else {
                                writeln("Failed to add tile. Ensure BMP exists: ", newTilePath);
                            }
                        }
                    }
                    else if (pointInRect(mx, my, addScriptBtn.rect)) {
                        if (currentSelectedTile >= 0) {
                            string scriptPath = openScriptFileDialog();
                            if (scriptPath.length) {
                                string scriptName = stripExtension(baseName(scriptPath));
                                addScriptComponent(currentSelectedTile, scriptName);
                            }
                        } else {
                            writeln("Select a tile first, then add a script.");
                        }
                    }
                    else if (pointInRect(mx, my, removeScriptBtn.rect)) {
                        if (currentSelectedTile >= 0) {
                            string scriptName = promptForText("Remove script name", "");
                            if (scriptName.length) {
                                removeScriptComponent(currentSelectedTile, scriptName);
                            }
                        } else {
                            writeln("Select a tile first, then remove a script.");
                        }
                    }
                    else if (pointInRect(mx, my, addComponentBtn.rect)) {
                        if (currentSelectedTile >= 0) {
                            string compType = promptForText("Component type", "");
                            if (compType.length) {
                                addGenericComponent(currentSelectedTile, compType);
                            }
                        } else {
                            writeln("Select a tile first, then add a component.");
                        }
                    }
                    else if (pointInRect(mx, my, deleteComponentBtn.rect)) {
                        if (currentSelectedTile >= 0) {
                            string compType = promptForText("Delete component type", "");
                            if (compType.length) {
                                deleteGenericComponent(currentSelectedTile, compType);
                            }
                        } else {
                            writeln("Select a tile first, then delete a component.");
                        }
                    }
                    else if (() {
                        foreach (idx, btn; levelBtns) {
                            if (pointInRect(mx, my, btn.rect)) {
                                lvl = cast(int)idx + 1;
                                levelJsonFile = resolveLevelPath(lvl);
                                dt.LoadJSON(levelJsonFile);
                                loadPrefabs(levelJsonFile);
                                updateInspector(format("Loaded Level %d", lvl));
                                return true;
                            }
                        }
                        return false;
                    }()) {
                        // handled in lambda
                    }
                    else if (pointInRect(mx, my, saveBtn.rect)) {
                        string outName = format("level_export_Option%dEdit.json", lvl);
                        string outPath = buildPath(dirName(thisExePath()), outName);
                        levelJsonFile = outPath;
                        JSONValue root;
                        root["tiles"] = tilesToJSON(dt);
                        write(outPath, root.toString());
                        writeln("Exported JSON to ", outPath);
                    }
                    else if (pointInRect(mx, my, continueBtn.rect)) {
                        // Run a fresh game via dub run --temp-build to allow code changes without closing editor.
                        static string projectRoot;
                        if (projectRoot.length == 0) {
                            projectRoot = dirName(thisExePath());
                        }
                        spawnProcess(["dub", "run", "--force", "--temp-build", "--", "--play", levelJsonFile], null, Config.none, projectRoot);
                    }
                    else if (mx >= inspectorX && mx <= inspectorX + INSPECTOR_W) {
                        foreach (idx, entry; inspectorEntries) {
                            if (entry.editable && pointInRect(mx, my, entry.rect)) {
                                string prompt = format("Edit %s", entry.field);
                                string newVal = promptForText(prompt, getFieldValue(entry.tileKey, entry.compIndex, entry.field));
                                if (newVal.length) {
                                    setFieldValue(entry.tileKey, entry.compIndex, entry.field, newVal);
                                    if (currentSelectedTile >= 0) rebuildInspectorForTile(currentSelectedTile);
                                    persistPrefabs();
                                }
                                break;
                            }
                        }
                    }
                }
            }

            SDL_SetRenderDrawColor(renderer, 0, 0, 0, SDL_ALPHA_OPAQUE);
            SDL_RenderClear(renderer);

            dt.Render(renderer, zoomFactor);

            SDL_FRect panelRect;
            panelRect.x = cast(float)PALETTE_X;
            panelRect.y = 0.0f;
            panelRect.w = cast(float)PALETTE_WIDTH;
            panelRect.h = cast(float)(WINDOW_H - LEVEL_BAR_H);
            SDL_SetRenderDrawColor(renderer, 50, 50, 50, 255);
            SDL_RenderFillRect(renderer, &panelRect);

            SDL_FRect inspectorRect;
            inspectorRect.x = inspectorX;
            inspectorRect.y = 0.0f;
            inspectorRect.w = INSPECTOR_W;
            inspectorRect.h = WINDOW_H - LEVEL_BAR_H;
            SDL_SetRenderDrawColor(renderer, 35, 35, 45, 255);
            SDL_RenderFillRect(renderer, &inspectorRect);

            float mxf = 0.0f, myf = 0.0f;
            int mmask = SDL_GetMouseState(&mxf, &myf);
            int mx = cast(int)mxf;
            int my = cast(int)myf;

            bool leftDown = (mmask & 1) != 0;
            bool rightDown = (mmask & 2) != 0;

            // Recompute tile count every frame to handle newly added tiles.
            int tileCount = cast(int) ts.mRectTiles.length;

            for (int i = 0; i < tileCount; ++i) {
                int col = i % paletteCols;
                int row = i / paletteCols;

                SDL_FRect dest;
                dest.x = cast(float)(PALETTE_X + col * thumbSize + 4);
                dest.y = cast(float)(gridOffsetY + row * thumbSize + 4);
                dest.w = cast(float)(thumbSize - 8);
                dest.h = cast(float)(thumbSize - 8);
                SDL_FRect src = ts.mRectTiles[i];

                if (ts.mTileTextures[i] !is null) {
                    SDL_RenderTexture(renderer, ts.mTileTextures[i], &src, &dest);
                }
            }

            if (mx >= PALETTE_X && mx < inspectorX) {
                int relX = mx - PALETTE_X;
                int relY = my - gridOffsetY;
                    int selCol = relX / thumbSize;
                    int selRow = relY / thumbSize;
                    if (relY >= 0 && selCol >= 0 && selCol < paletteCols && selRow >= 0) {
                        int selIndex = selRow * paletteCols + selCol;
                        if (selIndex < tileCount) {
                            if (leftDown && !prevLeftDown) {
                                currentSelectedTile = selIndex;
                                writeln("Selected tile ", currentSelectedTile);
                                rebuildInspectorForTile(currentSelectedTile);
                            }
                        }
                    }
            } else {
                if (leftDown && currentSelectedTile != -1) {
                    dt.SetTileAt(mx, my, currentSelectedTile, zoomFactor);
                }
                if (rightDown) {
                    dt.SetTileAt(mx, my, -1, zoomFactor);
                }
            }

            prevLeftDown = leftDown;

            if (currentSelectedTile != -1) {
                int sc = currentSelectedTile % paletteCols;
                int sr = currentSelectedTile / paletteCols;
                SDL_FRect highlight;
                highlight.x = cast(float)(PALETTE_X + sc * thumbSize + 2);
                highlight.y = cast(float)(gridOffsetY + sr * thumbSize + 2);
                highlight.w = cast(float)(thumbSize - 4);
                highlight.h = cast(float)(thumbSize - 4);
                SDL_SetRenderDrawColor(renderer, 255, 255, 0, 255);
                SDL_RenderRect(renderer, &highlight);
            }

            // Thumbnail preview (selected tile) disabled
            // if (currentSelectedTile != -1) {
            //     SDL_FRect previewSrc = ts.mRectTiles[currentSelectedTile];
            //     SDL_FRect previewDest;
            //     previewDest.x = cast(float)(PALETTE_X + 8);
            //     previewDest.y = cast(float)(WINDOW_H - (thumbSize + 12));
            //     previewDest.w = cast(float)thumbSize;
            //     previewDest.h = cast(float)thumbSize;
            //     if (ts.mTileTextures[currentSelectedTile] !is null) {
            //         SDL_RenderTexture(renderer, ts.mTileTextures[currentSelectedTile], &previewSrc, &previewDest);
            //     }
            //     SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
            //     SDL_RenderRect(renderer, &previewDest);
            // }

            drawUIButton(saveBtn);
            drawUIButton(continueBtn);
            drawUIButton(addTileBtn);
            drawUIButton(addScriptBtn);
            drawUIButton(removeScriptBtn);
            drawUIButton(addComponentBtn);
            drawUIButton(deleteComponentBtn);
            if (inspectorLines.length) {
                foreach (i, tex; inspectorLines) {
                    SDL_RenderTexture(renderer, tex, null, &inspectorLineRects[i]);
                }
                if (editing && editTex !is null && editingIndex < inspectorLineRects.length) {
                    SDL_RenderTexture(renderer, editTex, null, &editRect);
                    SDL_SetRenderDrawColor(renderer, 255, 255, 0, 255);
                    SDL_RenderRect(renderer, &inspectorLineRects[editingIndex]);
                }
            } else if (inspectorTextTex !is null) {
                SDL_RenderTexture(renderer, inspectorTextTex, null, &inspectorTextRect);
            }
            // Bottom level selection bar
            SDL_FRect levelBar;
            levelBar.x = 0;
            levelBar.y = WINDOW_H - LEVEL_BAR_H;
            levelBar.w = WINDOW_W;
            levelBar.h = LEVEL_BAR_H;
            SDL_SetRenderDrawColor(renderer, 25, 25, 30, 255);
            SDL_RenderFillRect(renderer, &levelBar);
            foreach (btn; levelBtns) {
                drawUIButton(btn);
            }

            SDL_Delay(16);
            SDL_RenderPresent(renderer);
        }

        cleanup();
    }

   void drawUIButton(UIButton btn) {

        SDL_SetRenderDrawColor(renderer, 50, 50, 150, 255);
        SDL_RenderFillRect(renderer, &btn.rect);

        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        SDL_RenderRect(renderer, &btn.rect);

        if (btn.tex !is null) {
            float texW, texH;
            SDL_GetTextureSize(btn.tex, &texW, &texH);

            float scaleX = btn.rect.w / texW;
            float scaleY = btn.rect.h / texH;
            float scale = (scaleX < scaleY) ? scaleX : scaleY;

            float shrink = 0.75f;
            scale *= shrink;

            float drawW = texW * scale;
            float drawH = texH * scale;

            SDL_FRect dst;
            dst.w = drawW;
            dst.h = drawH;
            dst.x = btn.rect.x + (btn.rect.w - drawW) / 2;
            dst.y = btn.rect.y + (btn.rect.h - drawH) / 2;

            SDL_RenderTexture(renderer, btn.tex, null, &dst);
        } else if (btn.label == "+") {
            SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
            SDL_FRect hBar = SDL_FRect(btn.rect.x + btn.rect.w * 0.2f, btn.rect.y + btn.rect.h * 0.45f, btn.rect.w * 0.6f, btn.rect.h * 0.1f);
            SDL_FRect vBar = SDL_FRect(btn.rect.x + btn.rect.w * 0.45f, btn.rect.y + btn.rect.h * 0.2f, btn.rect.w * 0.1f, btn.rect.h * 0.6f);
            SDL_RenderFillRect(renderer, &hBar);
            SDL_RenderFillRect(renderer, &vBar);
        }
    }

    bool pointInRect(int x, int y, SDL_FRect rect) {
        float fx = cast(float)x;
        float fy = cast(float)y;
        return fx >= rect.x && fx <= rect.x + rect.w &&
               fy >= rect.y && fy <= rect.y + rect.h;
    }

    void cleanup() {
        if (saveBtn.tex !is null) {
            SDL_DestroyTexture(saveBtn.tex);
            saveBtn.tex = null;
        }
        if (continueBtn.tex !is null) {
            SDL_DestroyTexture(continueBtn.tex);
            continueBtn.tex = null;
        }
        if (inspectorTextTex !is null) {
            SDL_DestroyTexture(inspectorTextTex);
            inspectorTextTex = null;
        }
        clearInspectorLines();
        foreach (ref btn; levelBtns) {
            if (btn.tex !is null) {
                SDL_DestroyTexture(btn.tex);
                btn.tex = null;
            }
        }
        if (renderer !is null) SDL_DestroyRenderer(renderer);
        if (window !is null) SDL_DestroyWindow(window);
        renderer = null;
        window = null;
    }
}
