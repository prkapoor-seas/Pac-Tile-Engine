module gameapplication;

// Import D standard libraries
import std.stdio;
import std.string;
import std.conv;
import std.json;
import std.file;
import std.path : buildPath, dirName;
import core.stdc.stdlib;

// Third-party libraries
import bindbc.sdl;

// Import our SDL Abstraction and components
import sdl_abstraction;

import gameObject;
import resourceMgr;
import components.SpriteRendererComponent;
import components.IComponent;
import components.TransformComponent;
import components.AnimatorComponent;
import components.BoxColliderComponent;
import components.SoundComponent;
import components.ScriptComponent;
import components.TestScript;
import components.script_registry;

//import UIComponent;

import components.CameraComponent;
import vec2;
import sceneMgr;
import sceneTree;

// import scenes

import std.random;
import std.array;
import std.math;
import std.algorithm;

//import scripts

struct GameApplication{
    SDL_Window* window = null;
    SDL_Renderer* renderer = null;
    bool gameIsRunning;
    string title;        
    JSONValue mTilePrefabs;
    bool hasPrefabs = false;

    // Game Data
    SDL_Texture* backgroundTexture;
    SDL_FRect backgroundRect;

    Sound gameOverSound;
    Sound eatingPelletSound;
    Sound eatingGhostSound;
    Sound winningSound;

    //fps
	  static float cap = 60;

    //screen size
    static int screenWidth = 650;
    static int screenHeight = 650;

    //world size
    static float worldWidth = 1000.0f;
    static float worldHeight = 1000.0f;

    //global game state
    SceneManager sceneMgr;

    int[20][20] mTiles;
    enum TILE_SIZE = 32;

    GameObject pacman;
    GameObject[] ghosts;
    float[] ghostSpeeds;
    struct PendingGhost {
        GameObject ghost;
        float speed;
    }
    PendingGhost[] pendingGhosts;
    int framesSinceEnd;

    // Constructor
    this(string title, string gameDataPath){
        // Create an SDL window
        this.title = title;
        window = SDL_CreateWindow(title.toStringz, screenWidth, screenHeight, SDL_WINDOW_ALWAYS_ON_TOP);
      
        // Create a hardware accelerated renderer
        renderer = SDL_CreateRenderer(window,null);

        //read game json
        LoadGameData(gameDataPath);

        //Initialize mamager
        sceneMgr = new SceneManager();

        //Initialize gamestate and first scene
        // //The actual current scene should be read off from the game data
        auto startScene = new Scene("StartScene");

        gameOverSound = Sound("assets/audio/ghostCollision.wav");
        eatingPelletSound = Sound("assets/audio/pelletCollection.wav");
        eatingGhostSound = Sound("assets/audio/pelletCollection.wav");
        winningSound = Sound("assets/audio/gameWin.wav");

        framesSinceEnd = 0;
        gameIsRunning = true;
        ghosts.length = 0;
        ghostSpeeds.length = 0;
        pacman = null;

        for(int i = 0; i < mTiles.length; i++){
          for(int j = 0; j < mTiles[0].length; j++){

            int tileValue = mTiles[i][j];

            // Data-driven prefabs first
            if (createFromPrefab(tileValue, i, j, startScene)) {
              continue;
            }

            if(mTiles[i][j] == 0){
              GameObject wall = new GameObject("wall", startScene, 1);
              Vec2f localPosition = Vec2f(i * TILE_SIZE, j * TILE_SIZE);
              wall.mTransform.localPosition = localPosition;
              SpriteRendererComponent sp = new SpriteRendererComponent(wall, renderer, "assets/images/wall.bmp", 32, 32, 32, 32);
              wall.AddComponent(sp);
              BoxColliderComponent bp = new BoxColliderComponent(wall, 32, 32, 0, 0);
              wall.AddComponent(bp);
              startScene.AddGameObject(wall);
            }
            else if(mTiles[i][j] == 2){
              GameObject pellet = new GameObject("pellet", startScene, 1);
              Vec2f localPosition = Vec2f(i * TILE_SIZE, j * TILE_SIZE);
              pellet.mTransform.localPosition = localPosition;
              SpriteRendererComponent sp = new SpriteRendererComponent(pellet, renderer, "assets/images/pellet.bmp", 32, 32, 32, 32);
              pellet.AddComponent(sp);
              BoxColliderComponent bp = new BoxColliderComponent(pellet, 32, 32, 0, 0);
              pellet.AddComponent(bp);
              startScene.AddGameObject(pellet);
            }else if(mTiles[i][j] == 3){
              GameObject powerpellet = new GameObject("powerpellet", startScene, 1);
              Vec2f localPosition = Vec2f(i * TILE_SIZE, j * TILE_SIZE);
              powerpellet.mTransform.localPosition = localPosition;
              SpriteRendererComponent sp = new SpriteRendererComponent(powerpellet, renderer, "assets/images/power_pellet.bmp", 32, 32, 32, 32);
              powerpellet.AddComponent(sp);
              BoxColliderComponent bp = new BoxColliderComponent(powerpellet, 32, 32, 0, 0);
              powerpellet.AddComponent(bp);
              startScene.AddGameObject(powerpellet);
            }
            else if(mTiles[i][j] == 4){
              pacman = new GameObject("pacman", startScene, 2);
              Vec2f localPosition = Vec2f(i * TILE_SIZE, j * TILE_SIZE);
              pacman.mTransform.localPosition = localPosition;
              SpriteRendererComponent sp = new SpriteRendererComponent(pacman, renderer, "assets/images/pacman_spritesheet.bmp", 32, 32, 32, 32);
              pacman.AddComponent(sp);
              BoxColliderComponent bp = new BoxColliderComponent(pacman, 20, 20, 8, 8);
              pacman.AddComponent(bp);
              AnimatorComponent ap = new AnimatorComponent(pacman);
              string jsonFilename = format("pacman_animation.json");
              ap.LoadAllAnimations(jsonFilename);
              ap.PlayAnimation("normal");
              pacman.AddComponent(ap);
              PacManScriptComponent ps = new PacManScriptComponent(pacman, mTiles);
              pacman.AddComponent(ps);
              startScene.AddGameObject(pacman);
            }
            else if(mTiles[i][j] == 5){
              GameObject ghost = new GameObject("ghost", startScene, 2);
              Vec2f localPosition = Vec2f(i*screenWidth/mTiles.length, j*screenHeight/mTiles[0].length);
              ghost.mTransform.localPosition = localPosition;
              SpriteRendererComponent sp = new SpriteRendererComponent(ghost, renderer, "assets/images/ghost.bmp", 32, 32, 32, 32);
              ghost.AddComponent(sp);
              BoxColliderComponent bp = new BoxColliderComponent(ghost, 20, 20, 8, 8);
              ghost.AddComponent(bp);
              ghosts ~= ghost;
              ghostSpeeds ~= (0.25f + 0.10f * cast(float)ghostSpeeds.length);
            }
          }
        }

        // Once pacman has been created then create GhostScript
        int count = 0;
        foreach(idx, ghost; ghosts){
          float speed = (idx < ghostSpeeds.length) ? ghostSpeeds[idx] : (0.25f + 0.10f * cast(float) count);
          GhostScriptComponent gs = new GhostScriptComponent(ghost, mTiles, pacman, speed);
          ghost.AddComponent(gs);
          if (ghost.sceneNode is null) {
            startScene.AddGameObject(ghost);
          }
          count++;
        }

        sceneMgr.AddScene(startScene);
        sceneMgr.SwitchScene("StartScene");

        // // if using camera, attach camera component to an object
        //camera(always attach camera first before any sprite renderer)
        // auto cameraObj = new GameObject("MainCamera", mainScene.mGameObjectMgr.GetNextId(), mainScene);
        // mainScene.AddGameObject(cameraObj);
        // auto camera = new CameraComponent(cameraObj, GameApplication.screenWidth, GameApplication.screenHeight, GameApplication.worldWidth, GameApplication.worldHeight);
        // cameraObj.AddComponent!CameraComponent(camera);
        // mainScene.SetMainCamera(cameraObj);
        // camera.Follow(player);
    }

    // Destructor
    ~this(){
        ResourceMgr.instance().FreeAll();
        // Destroy our renderer
        SDL_DestroyRenderer(renderer);
        // Destroy our window
        SDL_DestroyWindow(window);
    }

    // Handle input
    void Input(){
        SDL_Event event;
        // Start our event loop
        while(SDL_PollEvent(&event)){
            // Handle each specific event
            if(event.type == SDL_EVENT_QUIT){
                gameIsRunning = false;
            }
            if (event.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                gameIsRunning = false;
            }
        }
    }

    void Update(){
        sceneMgr.currScene.Update();
    }

    void Render(){

        SDL_SetRenderDrawColor(renderer,0,0,0,SDL_ALPHA_OPAQUE);
        // Clear the renderer each time we render
        SDL_RenderClear(renderer);

        // Render all game objects

        if(sceneMgr.currScene.FindGameObjectByName("pellet") is null && sceneMgr.currScene.FindGameObjectByName("powerpellet") is null){
          winningSound.ResumeSound();
          winningSound.PlaySound();
          SDL_Delay(500);

          SDL_Surface* surface = SDL_LoadBMP("assets/images/game_won.bmp");
          SDL_Texture* texture = SDL_CreateTextureFromSurface(renderer, surface);
          SDL_DestroySurface(surface);
          SDL_FRect dst = SDL_FRect(250, 250, 200, 150);
          SDL_RenderTexture(renderer, texture, null, &dst);
        }

        else if(sceneMgr.currScene.FindGameObjectByName("pacman") is null ){
          gameOverSound.ResumeSound();
          gameOverSound.PlaySound();
          writeln("Game Over! Pacman got eaten by ghost!");
          SDL_Delay(500);

          SDL_Surface* surface = SDL_LoadBMP("assets/images/game_over.bmp");
          SDL_Texture* texture = SDL_CreateTextureFromSurface(renderer, surface);
          SDL_DestroySurface(surface);
          SDL_FRect dst = SDL_FRect(250, 250, 200, 150);
          SDL_RenderTexture(renderer, texture, null, &dst);

        }
        else{
          sceneMgr.currScene.Render(renderer);
        }

        // Final step is to present what we have copied into video memory
        SDL_RenderPresent(renderer);

    }

    // Advance world one frame at a time
    void AdvanceFrame(float elapsedTime){
        Input();
        while(elapsedTime >= (1000 / cap)){ //underate
            Update();
            elapsedTime -= (1000 / cap);
        }
        Render();
    }

    void RunLoop(){
        // Main application loop
        int frameCount = 0;
        float prevTime = SDL_GetTicks();
        float currentTime = 0;
        float elapsedTime = 0;
        float accumulatedTime = 0;
        float fps = 0;

        // Main application loop
        while(gameIsRunning){
            if(sceneMgr.currScene.FindGameObjectByName("pacman") is null && framesSinceEnd < 500){
              // PacMan eating ghost sound
              eatingGhostSound.ResumeSound();
              eatingGhostSound.PlaySound();              
              framesSinceEnd++;
            }
            else if(sceneMgr.currScene.FindGameObjectByName("pacman") is null  && framesSinceEnd >= 500){
              // PacMan dead sound
              gameOverSound.ResumeSound();
              gameOverSound.PlaySound();
              writeln("Game Over! Pacman got eaten by ghost!");
              SDL_Delay(500);
              gameIsRunning = false;
            }

            if(sceneMgr.currScene.FindGameObjectByName("pellet") is null && sceneMgr.currScene.FindGameObjectByName("powerpellet") is null  && framesSinceEnd < 500){
              // PacMan eating pellet sound
              eatingPelletSound.ResumeSound();
              eatingPelletSound.PlaySound();
              framesSinceEnd++;
            }
            else if(sceneMgr.currScene.FindGameObjectByName("pellet") is null && sceneMgr.currScene.FindGameObjectByName("powerpellet") is null  && framesSinceEnd >= 500){
              // Winning Sound
              winningSound.ResumeSound();
              winningSound.PlaySound();
              writeln("Game Won! Pacman ate all pellets");
              SDL_Delay(500);
              gameIsRunning = false;
            }

            currentTime = SDL_GetTicks();
            elapsedTime = SDL_GetTicks() - prevTime;

            // Cap the frame rate to 60fps
            if(elapsedTime < (1000 / cap)){
                SDL_Delay(((1000 / cap) - elapsedTime).to!uint);
                continue;
            }
            AdvanceFrame(elapsedTime); //one frame

            prevTime = currentTime;
            accumulatedTime += elapsedTime;

            if(accumulatedTime >=1000){
                fps = frameCount / (accumulatedTime/1000);
                frameCount = 0;
                accumulatedTime = 0;

                SDL_SetWindowTitle(window, (title ~ " - FPS: " ~ fps.to!string).toStringz);
            }
            ++frameCount;
        }
    }

    void LoadGameData(string gameDataPath) {
        string content = readText(gameDataPath);
        auto json = parseJSON(content);

        JSONValue rows;
        if (json.type == JSONType.ARRAY) {
            rows = json;
        } else if (json.type == JSONType.OBJECT) {
            if ("tiles" in json.object) {
                rows = json["tiles"];
            }
        }
        // Always prefer global shared prefabs; fall back to level file only if no global exists.
        hasPrefabs = false;
        string exePrefab = buildPath(dirName(thisExePath()), "level_export_prefabs.json");
        string cwdPrefab = "level_export_prefabs.json";
        string prefabPath = exists(exePrefab) ? exePrefab : cwdPrefab;
        if (exists(prefabPath)) {
            try {
                auto txt = readText(prefabPath);
                auto parsed = parseJSON(txt);
                if (parsed.type == JSONType.OBJECT && "tilePrefabs" in parsed.object) {
                    mTilePrefabs = parsed["tilePrefabs"];
                    hasPrefabs = (mTilePrefabs.type == JSONType.OBJECT);
                    if (!hasPrefabs) {
                        writeln("Prefab file found but no tilePrefabs object: ", prefabPath);
                    }
                }
            } catch (Exception e) {
                writeln("Failed to load global prefabs: ", e.msg);
            }
        } else if (json.type == JSONType.OBJECT && "tilePrefabs" in json.object) {
            mTilePrefabs = json["tilePrefabs"];
            hasPrefabs = (mTilePrefabs.type == JSONType.OBJECT);
            if (hasPrefabs) {
                writeln("Using level-embedded prefabs (no global file found)");
            }
        }
        if (rows.type != JSONType.ARRAY) {
            writeln("Invalid level format: expected tiles array");
            return;
        }

        foreach (size_t y, ref JSONValue rowVal; rows.array){
            auto row = rowVal.array;
            foreach (size_t x, ref JSONValue cell; row)
            {
                int tile = cast(int) cell.integer;
                mTiles[x][y] = tile;
            }
        }


        /*// Preload textures
        auto images = json["images"].array;
        foreach (img; images) {
            string imgPath = cast(string) img.str;
            ResourceMgr.instance().LoadTexture(imgPath, renderer);
        }
        // Preload audio clips
        auto sounds = json["sounds"].array;
        foreach (snd; sounds) {
            string sndPath = cast(string) snd.str;
            ResourceMgr.instance().LoadAudio(sndPath);
        }*/

    }

    bool attachCustomScript(string scriptName, GameObject obj) {
        if (scriptName.length == 0) return false;
        auto factory = getScriptFactory(scriptName);
        if (factory !is null) {
            auto comp = factory(obj);
            if (comp !is null) {
                obj.AddComponent(comp);
                writeln("Attached script ", scriptName, " to ", obj.name);
                return true;
            }
        }
        writeln("Unknown script '", scriptName, "'; skipping");
        return false;
    }

    bool createFromPrefab(int tileValue, int i, int j, Scene startScene) {
        if (!hasPrefabs || mTilePrefabs.type != JSONType.OBJECT) return false;
        string key = tileValue.to!string;
        if (!(key in mTilePrefabs.object)) return false;

        auto def = mTilePrefabs[key];
        if (def.type != JSONType.OBJECT) return false;

        auto objDef = def.object;
        string name = ("name" in objDef) ? cast(string)objDef["name"].str : format("tile-%s", key);
        int layer = ("layer" in objDef) ? cast(int)objDef["layer"].integer : 0;
        string tag = ("tag" in objDef) ? cast(string)objDef["tag"].str : "";

        GameObject obj = new GameObject(name, startScene, layer, tag);
        obj.mTransform.localPosition = Vec2f(i * TILE_SIZE, j * TILE_SIZE);

        bool addToSceneNow = true;

        if ("components" in objDef && objDef["components"].type == JSONType.ARRAY) {
            foreach (compVal; objDef["components"].array) {
                if (compVal.type != JSONType.OBJECT) continue;
                auto comp = compVal.object;
                if (!("type" in comp)) continue;
                string ctype = cast(string) comp["type"].str;

                auto getInt = (string k, int defVal) {
                    if (k in comp) {
                        auto v = comp[k];
                        if (v.type == JSONType.INTEGER) return cast(int)v.integer;
                        if (v.type == JSONType.FLOAT) return cast(int)v.floating;
                    }
                    return defVal;
                };
                auto getFloat = (string k, float defVal) {
                    if (k in comp) {
                        auto v = comp[k];
                        if (v.type == JSONType.FLOAT) return cast(float)v.floating;
                        if (v.type == JSONType.INTEGER) return cast(float)v.integer;
                    }
                    return defVal;
                };
                auto getString = (string k, string defVal) {
                    if (k in comp) {
                        auto v = comp[k];
                        if (v.type == JSONType.STRING) return cast(string)v.str;
                    }
                    return defVal;
                };

                if (ctype == "SpriteRendererComponent") {
                    string image = getString("image", "");
                    int spriteW = getInt("spriteWidth", TILE_SIZE);
                    int spriteH = getInt("spriteHeight", TILE_SIZE);
                    int sourceW = getInt("sourceWidth", spriteW);
                    int sourceH = getInt("sourceHeight", spriteH);
                    auto sp = new SpriteRendererComponent(obj, renderer, image, spriteW, spriteH, sourceW, sourceH);
                    obj.AddComponent(sp);
                }
                else if (ctype == "BoxColliderComponent") {
                    int w = getInt("w", TILE_SIZE);
                    int h = getInt("h", TILE_SIZE);
                    int offsetX = getInt("offsetX", 0);
                    int offsetY = getInt("offsetY", 0);
                    auto bc = new BoxColliderComponent(obj, w, h, offsetX, offsetY);
                    obj.AddComponent(bc);
                }
                else if (ctype == "AnimatorComponent") {
                    string animJson = getString("animJson", "");
                    string play = getString("play", "");
                    auto anim = new AnimatorComponent(obj);
                    if (animJson.length) {
                        anim.LoadAllAnimations(animJson);
                    }
                    if (play.length) {
                        anim.PlayAnimation(play);
                    }
                    obj.AddComponent(anim);
                }
                else if (ctype == "ScriptComponent") {
                    string scriptName = getString("script", "");
                    if (scriptName == "PacManScriptComponent") {
                        auto ps = new PacManScriptComponent(obj, mTiles);
                        obj.AddComponent(ps);
                        pacman = obj;
                    } else if (scriptName == "GhostScriptComponent") {
                        float speed = getFloat("speed", 0.25f + 0.10f * cast(float)ghostSpeeds.length);
                        ghosts ~= obj;
                        ghostSpeeds ~= speed;
                        addToSceneNow = false; // attach script & add later
                    } else {
                        bool attached = attachCustomScript(scriptName, obj);
                        if (!attached) {
                            writeln("Unknown script '", scriptName, "'; skipping");
                        }
                    }
                }
            }
        }

        // If this prefab wasn't deferred, add to scene now.
        if (addToSceneNow) {
            startScene.AddGameObject(obj);
        }
        return true;
    }
}
