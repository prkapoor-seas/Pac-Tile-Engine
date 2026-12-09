module ui_flow;

import std.stdio;
import std.string : fromStringz;
import std.conv : to;

import ui.custom_view;
import ui.level_select;
import tools.text_utils;

import bindbc.sdl;
import sdl_ttf;

enum SDL_EVENT_QUIT = 0x100;
enum SDL_EVENT_MOUSEBUTTONDOWN = 0x401;
enum SDL_EVENT_MOUSEMOTION = 0x400;
enum SDL_WINDOW_RESIZABLE = 0x00000004;

struct Button {
    SDL_FRect rect;
    string label;
    bool hovered = false;
    SDL_Texture* labelTex = null;
}

class UIFlow {
    SDL_Window* window;
    SDL_Renderer* renderer;

    // SDL_Texture* demoTextTex;
    SDL_FRect demoTextRect;

    Button defaultBtn;
    Button customBtn;

    bool running = true;

    this(string title) {
        window = SDL_CreateWindow(title.ptr, 640, 480, SDL_WINDOW_RESIZABLE);
        renderer = SDL_CreateRenderer(window, null);
        // demoTextTex = null;

        defaultBtn = Button(SDL_FRect(100.0f, 200.0f, 150.0f, 50.0f), "Default");
        customBtn = Button(SDL_FRect(350.0f, 200.0f, 150.0f, 50.0f), "Custom");

        loadLabelTexture(defaultBtn, "assets/images/Default.bmp");
        loadLabelTexture(customBtn,  "assets/images/Custom.bmp");
    }

    void loadLabelTexture(ref Button btn, string path) {
        auto surf = SDL_LoadBMP(path.ptr);
        auto tex = SDL_CreateTextureFromSurface(renderer, surf);
        btn.labelTex = tex;
    }

    void render() {
        SDL_SetRenderDrawColor(renderer, 0, 0, 0, 255);
        SDL_RenderClear(renderer);

        drawButton(defaultBtn);
        drawButton(customBtn);

        // if (demoTextTex is null) {
        //     SDL_Color white = SDL_Color(255, 255, 255, 255);
        //     demoTextTex = makeTextTexture(renderer, "TTF", 24.0f, white, 20.0f, 20.0f, demoTextRect);
        // }
        // if (demoTextTex !is null) {
        //     SDL_RenderTexture(renderer, demoTextTex, null, &demoTextRect);
        // }

        SDL_RenderPresent(renderer);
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
                    int x = cast(int)e.button.x;
                    int y = cast(int)e.button.y;
                    if (pointInRect(x, y, defaultBtn.rect)) {
                        auto levelSelect = new LevelSelectScreen("Pick a Level");
                        levelSelect.runLoop("level_export_Option1.json");
                    } else if (pointInRect(x, y, customBtn.rect)) {
                        auto customWindow = new CustomView("Custom View");
                        customWindow.runLoop();
                    }
                } else if (e.type == SDL_EVENT_MOUSEMOTION) {
                    int x = cast(int)e.motion.x;
                    int y = cast(int)e.motion.y;
                    defaultBtn.hovered = pointInRect(x, y, defaultBtn.rect);
                    customBtn.hovered = pointInRect(x, y, customBtn.rect);
                }
            }

            render();
            SDL_Delay(16);
        }

        cleanup();
    }

    bool pointInRect(int x, int y, SDL_FRect rect) {
        float fx = cast(float)x;
        float fy = cast(float)y;
        return fx >= rect.x && fx <= rect.x + rect.w &&
            fy >= rect.y && fy <= rect.y + rect.h;
    }

    SDL_Rect toSDL_Rect(SDL_FRect fr) {
        return SDL_Rect(
            cast(int)fr.x,
            cast(int)fr.y,
            cast(int)fr.w,
            cast(int)fr.h
        );
    }

    void drawButton(Button btn) {
        if (btn.hovered) {
            SDL_SetRenderDrawColor(renderer, 100, 100, 255, 255);
        } else {
            SDL_SetRenderDrawColor(renderer, 50, 50, 150, 255);
        }
        SDL_RenderFillRect(renderer, &btn.rect);

        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        SDL_RenderRect(renderer, &btn.rect);

        if (btn.labelTex !is null) {
            float texW, texH;
            SDL_GetTextureSize(btn.labelTex, &texW, &texH);

            float scaleX = btn.rect.w / texW;
            float scaleY = btn.rect.h / texH;
            float scale = (scaleX < scaleY) ? scaleX : scaleY;

            texW *= scale;
            texH *= scale;

            SDL_FRect dst;
            dst.w = texW;
            dst.h = texH;
            dst.x = btn.rect.x + (btn.rect.w - texW) / 2;
            dst.y = btn.rect.y + (btn.rect.h - texH) / 2;

            SDL_RenderTexture(renderer, btn.labelTex, null, &dst);
        }
    }

    void cleanup() {
        if (renderer !is null)
            SDL_DestroyRenderer(renderer);
        if (window !is null)
            SDL_DestroyWindow(window);
        // if (demoTextTex !is null)
        //     SDL_DestroyTexture(demoTextTex);
    }
}
