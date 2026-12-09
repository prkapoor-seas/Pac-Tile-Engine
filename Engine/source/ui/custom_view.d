module ui.custom_view;

import ui.tilemap_view;
import std.stdio;
import std.string : fromStringz;
import bindbc.sdl;
import std.format, std.stdio;

enum SDL_EVENT_QUIT = 0x100;
enum SDL_EVENT_MOUSEBUTTONDOWN = 0x401;
enum SDL_WINDOW_RESIZABLE = 0x00000004;

class CustomView {
    SDL_Window* window;
    SDL_Renderer* renderer;
    bool running = true;
    SDL_Texture*[4] optionTextures;

    SDL_FRect[4] boxes;

    this(string title) {
        window = SDL_CreateWindow(title.ptr, 480, 360, SDL_WINDOW_RESIZABLE);
        renderer = SDL_CreateRenderer(window, null);

        foreach (i; 0 .. 4) {
            string filepath = format("assets/images/Option%d.bmp", i + 1);
            SDL_Surface* surf = SDL_LoadBMP(filepath.ptr);
            if (surf is null) {
                writeln("Failed to load image: ", filepath);
                continue;
            }
            optionTextures[i] = SDL_CreateTextureFromSurface(renderer, surf);
            SDL_DestroySurface(surf);
        }
    }

    void runLoop() {
        SDL_Event e;

        while (running) {
            while (SDL_PollEvent(&e) != 0) {
                if (e.type == SDL_EVENT_QUIT) {
                    running = false;
                }
                if (e.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) {
                    running = false;
                }
                else if (e.type == SDL_EVENT_MOUSEBUTTONDOWN) {
                    float mx = cast(float)e.button.x;
                    float my = cast(float)e.button.y;

                    foreach (i, box; boxes) {
                        if (mx >= box.x && mx <= box.x + box.w &&
                            my >= box.y && my <= box.y + box.h) {

                            string jsonFilename = format("level_export_Option%d.json", i + 1);

                            auto tilemapWindow = new TileMapView("Tile Map", jsonFilename, cast(int) i+1);
                            tilemapWindow.runLoop();

                            //running = false;
                            break;
                        }
                    }
                }
            }

            render();
            SDL_Delay(16);
        }

        cleanup();
    }

    void updateBoxLayout() {
        int winW, winH;
        SDL_GetWindowSize(window, &winW, &winH);

        float margin = 10.0f;
        float boxW = (winW - 3 * margin) / 2.0f;
        float boxH = (winH - 3 * margin) / 2.0f;

        boxes[0] = SDL_FRect(margin, margin, boxW, boxH);
        boxes[1] = SDL_FRect(margin * 2 + boxW, margin, boxW, boxH);
        boxes[2] = SDL_FRect(margin, margin * 2 + boxH, boxW, boxH);
        boxes[3] = SDL_FRect(margin * 2 + boxW, margin * 2 + boxH, boxW, boxH);
    }

    void render() {
        updateBoxLayout();

        SDL_SetRenderDrawColor(renderer, 30, 30, 30, 255);
        SDL_RenderClear(renderer);

        foreach (i, box; boxes) {
            SDL_SetRenderDrawColor(renderer, 200, 200, 200, 255);
            SDL_RenderFillRect(renderer, &box);

            if (optionTextures[i] !is null) {
                SDL_RenderTexture(renderer, optionTextures[i], null, &box);
            }
        }

        SDL_RenderPresent(renderer);
    }

    void cleanup() {
        if (renderer !is null)
            SDL_DestroyRenderer(renderer);
        if (window !is null)
            SDL_DestroyWindow(window);
        //SDL_Quit();
    }
}
