module tools.text_utils;

import std.stdio;
import std.string : fromStringz, toStringz;
import std.file : exists, getcwd, thisExePath;
import std.path : buildPath, dirName;

import bindbc.sdl;
import sdl_ttf;

/// Create a texture from text using TTF; caller is responsible for destroying the returned texture.
SDL_Texture* makeTextTexture(SDL_Renderer* renderer, string text, float ptSize, SDL_Color color, float x, float y, out SDL_FRect dst, string fontPath = "8bitOperatorPlus8-Regular.ttf") {
    if (!TTF_WasInit()) {
        if (!TTF_Init()) {
            writeln("TTF_Init failed: ", fromStringz(SDL_GetError()));
            return null;
        }
    }

    // remember initial working dir to avoid GetOpenFileName changing CWD
    static string initialCwd;
    static bool cwdInit = false;
    if (!cwdInit) {
        initialCwd = getcwd();
        cwdInit = true;
    }

    string resolvedPath = fontPath;
    string exeDir = dirName(thisExePath());

    string[] candidates = [
        resolvedPath,
        buildPath(initialCwd, fontPath),
        buildPath(initialCwd, "assets", fontPath),
        buildPath(initialCwd, "assets", "fonts", fontPath),
        buildPath(exeDir, fontPath),
        buildPath(exeDir, "assets", fontPath),
        buildPath(exeDir, "assets", "fonts", fontPath),
    ];
    foreach (c; candidates) {
        if (exists(c)) {
            resolvedPath = c;
            break;
        }
    }

    auto font = TTF_OpenFont(resolvedPath.toStringz, ptSize);
    if (font is null) {
        writeln("TTF_OpenFont failed: ", fromStringz(SDL_GetError()), " (path tried: ", resolvedPath, ")");
        return null;
    }

    auto surf = TTF_RenderText_Blended(font, text.ptr, text.length, color);
    if (surf is null) {
        writeln("TTF_RenderText_Blended failed: ", fromStringz(SDL_GetError()));
        TTF_CloseFont(font);
        return null;
    }

    auto tex = SDL_CreateTextureFromSurface(renderer, surf);
    dst = SDL_FRect(x, y, cast(float)surf.w, cast(float)surf.h);

    SDL_DestroySurface(surf);
    TTF_CloseFont(font);

    return tex;
}
