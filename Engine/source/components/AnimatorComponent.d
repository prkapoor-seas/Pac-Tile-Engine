module components.AnimatorComponent;

import gameObject;

import components.IComponent;
import components.SpriteRendererComponent;

import bindbc.sdl;

import std.json, std.file;
import std.stdio;

class Animation {
    int[] frames;
    float frameDuration;

    this(int[] frames, float frameDuration) {
        this.frames = frames;
        this.frameDuration = frameDuration;
    }
}

class AnimatorComponent : IComponent {
    GameObject owner;
    Animation[string] animations;
    SpriteRendererComponent spriteRenderer;
    Animation currentAnimation;

    int currentFrame = 0;
    float timeAccumulator = 0;
    float lastTick;

    this(GameObject owner) {
        this.owner = owner;
        spriteRenderer = owner.GetComponent!SpriteRendererComponent();
        if( spriteRenderer is null) {
            writeln("AnimatorComponent requires a SpriteRendererComponent on the same GameObject.");
        }
        lastTick = SDL_GetTicks() / 1000.0f;
    }

    void LoadAllAnimations(string filename) {
        string text = cast(string) read(filename);
        auto data = parseJSON(text);

        auto frames = data["frames"];
        foreach (string animName, ref JSONValue v; frames) {
            int[] indices;
            foreach (ref idx; v["indices"].array) {
                indices ~= cast(int) idx.integer;
            }
            float frameDuration = cast(float) v["frameDuration"].floating;
            animations[animName] = new Animation(indices, frameDuration);
        }
    }

    void PlayAnimation(string name) {
        if (name in animations) {
            currentAnimation = animations[name];
            currentFrame = 0;
            spriteRenderer.frameSelected = currentAnimation.frames[0];
            timeAccumulator = 0;
        }
    }

    override void Update() {
        if (currentAnimation is null) return;

        float currentTick = SDL_GetTicks() / 1000.0f;
        float deltaTime = currentTick - lastTick;
        lastTick = currentTick;

        timeAccumulator += deltaTime;

        if (timeAccumulator >= currentAnimation.frameDuration) {
            timeAccumulator = 0;
            currentFrame++;
            if (currentFrame >= currentAnimation.frames.length) {
                currentFrame = 0;
            }
            spriteRenderer.frameSelected = currentAnimation.frames[currentFrame];
        }
    }
}
