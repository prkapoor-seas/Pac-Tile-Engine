module resourceMgr;

import singletonBase;

import bindbc.sdl;

import std.stdio;
import std.string;

struct AudioClip {
    SDL_AudioSpec spec;
    ubyte* data;
    uint length;
}

class ResourceMgr: SingletonBase!ResourceMgr{

    this(){}

    SDL_Texture* LoadTexture(string filename, SDL_Renderer* renderer){
        if(filename in textures){ // already loaded, return it
            return textures[filename];
        }

        SDL_Surface* surface = SDL_LoadBMP(filename.toStringz); //if not loaded, load it
        if(surface is null){
            writeln("Error: Could not load bitmap: ", filename);
            return null;
        }
        SDL_Texture* texture = SDL_CreateTextureFromSurface(renderer,surface);
        SDL_DestroySurface(surface);
        if(texture is null){
            writeln("Error: Could not create texture from surface: ", filename);
            return null;
        }
        textures[filename] = texture;
        return texture;
    }

    AudioClip LoadAudio(string filename) {
        if (filename in audioClips) {
            return audioClips[filename];
        }

        AudioClip clip;
        if (!SDL_LoadWAV(filename.toStringz, &clip.spec, &clip.data, &clip.length)) {
            writeln("Error: Could not load WAV: ", filename, " - ", SDL_GetError());
            return AudioClip.init;
        }

        audioClips[filename] = clip;
        return clip;
    }


    void FreeAll() {
        foreach (key, texture; textures) {
            SDL_DestroyTexture(texture);
        }
        foreach (key, clip; audioClips) {
            SDL_free(clip.data);
        }
        textures.clear();
        audioClips.clear();
    }

private:
    SDL_Texture*[string] textures;
    AudioClip[string] audioClips;

}
