module ui.level_select;
import ui.tilemap.tilemap;

import bindbc.sdl;
import std.stdio;
import std.string : fromStringz;
import std.format;
import std.json;
import std.file: readText, write, exists;
import std.path : dirName, buildPath, absolutePath;
import std.process : spawnProcess;
import std.file : thisExePath;

import gameapplication;
import core.stdc.stdlib;

enum SDL_EVENT_QUIT = 0x100;
enum SDL_EVENT_MOUSEBUTTONDOWN = 0x401;
enum SDL_WINDOW_RESIZABLE = 0x00000004;

class LevelSelectScreen {
    SDL_Window* window;
    SDL_Renderer* renderer;
    bool running = true;

    int width;
    int height;

    SDL_FRect[4] boxes;

    SDL_Texture* pickLevelTex;
    float pickLevelW;
    float pickLevelH;

    SDL_Texture*[4] digitTextures;
    float digitW;
    float digitH;

    this(string title, int w = 640, int h = 480) {
        width = w;
        height = h;

        window = SDL_CreateWindow(title.ptr, width, height, SDL_WINDOW_RESIZABLE);

        SDL_SetWindowPosition(window, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED);
        renderer = SDL_CreateRenderer(window, null);

        pickLevelTex = loadTexture("assets/images/level.bmp");
        if (pickLevelTex is null) {
            writeln("Failed to load level.bmp");
            running = false;
            return;
        }
        SDL_GetTextureSize(pickLevelTex, &pickLevelW, &pickLevelH);

        string[] digitFiles = [
            "assets/images/1.bmp",
            "assets/images/2.bmp",
            "assets/images/3.bmp",
            "assets/images/4.bmp"
        ];

        foreach (i, file; digitFiles) {
            auto tex = loadTexture(file);
            if (tex is null) {
                writeln("Failed to load ", file);
                running = false;
                return;
            }
            digitTextures[i] = tex;
        }

        SDL_GetTextureSize(digitTextures[0], &digitW, &digitH);

        float boxWidth = 100.0f;
        float boxHeight = 100.0f;
        float spacing = (width - boxWidth * 4) / 5.0f;

        for (int i = 0; i < 4; i++) {
            boxes[i] = SDL_FRect(
                spacing + i * (boxWidth + spacing),
                height / 2.0f - boxHeight / 2.0f,
                boxWidth,
                boxHeight
            );
        }
    }

    import std.random : uniform;
    import std.algorithm : map;

    void addGhosts(ref JSONValue grid, int count) {
        auto rows = grid.array;
        int added = 0;
        while (added < count) {
            int r = uniform(0, cast(int)rows.length);
            int c = uniform(0, cast(int)rows[r].array.length);
            if (rows[r].array[c].integer == 2) { // empty path
                rows[r].array[c] = JSONValue(5); // place ghost
                added++;
            }
        }
    }

    void runLoop(string filename) {
        if (!running) return;

        SDL_Event e;

        while (running) {
            while (SDL_PollEvent(&e) != 0) {
            if (e.type == SDL_EVENT_QUIT) {
                running = false;
            }
            if (e.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                running = false;
            } else if (e.type == SDL_EVENT_MOUSEBUTTONDOWN) {
                      float mx = cast(float)e.button.x;
                      float my = cast(float)e.button.y;

                      foreach (i, box; boxes) {
                          if (mx >= box.x && mx <= box.x + box.w &&
                              my >= box.y && my <= box.y + box.h) {
                                writeln("Level ", i + 1, " selected!");

                                int extraGhosts;
                                switch (i) {
                                    case 0: extraGhosts = 0; break;
                                    case 1: extraGhosts = 2; break;
                                    case 2: extraGhosts = 4; break;
                                    case 3: extraGhosts = 6; break;
                                    default: extraGhosts = 0; break;
                                }

                                auto jsonText = readText(filename);
                                auto parsed = parseJSON(jsonText);

                                addGhosts(parsed, extraGhosts);

                                // Put temp file beside the original
                                string newFile = buildPath(dirName(filename), "temp_level.json");
                                newFile = absolutePath(newFile);

                                write(newFile, parsed.toString());   
                                writeln("Saved modified level to: ", newFile, " (exists? ", exists(newFile), ")");               
                                // Spawn a new process to run the game with the selected level
                                auto exePath = thisExePath();
                                spawnProcess([exePath, "--play", newFile]);
                                running = false;
                                break;
                          }
                      }
                  }
              }

            SDL_SetRenderDrawColor(renderer, 173, 216, 230, 255);
            SDL_RenderClear(renderer);

            float scaledW = width * 0.6f;
            float scaleFactor = scaledW / pickLevelW;
            float scaledH = pickLevelH * scaleFactor;

            SDL_FRect pickDest = SDL_FRect(
                (width - scaledW) / 2.0f,
                50.0f,
                scaledW,
                scaledH
            );
            SDL_RenderTexture(renderer, pickLevelTex, null, &pickDest);

            foreach (i, r; boxes) {
                SDL_SetRenderDrawColor(renderer, 70, 70, 90, 255);
                SDL_RenderFillRect(renderer, &r);

                SDL_SetRenderDrawColor(renderer, 150, 150, 180, 255);
                SDL_RenderRect(renderer, &r);

                SDL_FRect digitDest = SDL_FRect(
                    r.x + (r.w - digitW) / 2.0f,
                    r.y + (r.h - digitH) / 2.0f,
                    digitW,
                    digitH
                );
                SDL_RenderTexture(renderer, digitTextures[i], null, &digitDest);
            }

            SDL_RenderPresent(renderer);
            SDL_Delay(16);
        }
        //cleanup();
    }

    SDL_Texture* loadTexture(string path) {
        SDL_Surface* surface = SDL_LoadBMP(path.ptr);
        if (surface is null) {
            writeln("SDL_LoadBMP failed: ", fromStringz(SDL_GetError()));
            return null;
        }
        auto tex = SDL_CreateTextureFromSurface(renderer, surface);
        SDL_DestroySurface(surface);
        return tex;
    }

    void cleanup() {
        if (pickLevelTex !is null) SDL_DestroyTexture(pickLevelTex);
        foreach (tex; digitTextures) {
            if (tex !is null) SDL_DestroyTexture(tex);
        }
        if (renderer !is null) SDL_DestroyRenderer(renderer);
        if (window !is null) SDL_DestroyWindow(window);
        SDL_Quit();
    }
}
