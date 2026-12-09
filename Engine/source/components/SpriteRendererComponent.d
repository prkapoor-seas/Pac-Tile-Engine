module components.SpriteRendererComponent;

import components.IComponent;
import components.TransformComponent;
import components.CameraComponent;

import gameObject;
import resourceMgr;
import vec2;
import gameapplication;

import bindbc.sdl;

import std.stdio;
import std.conv;
import std.string;
import std.math;

class SpriteRendererComponent : IComponent {
    int sourceWidth;
    int sourceHeight;

    int spriteWidth ;
    int spriteHeight;

    SDL_Texture* texture;
    SDL_FRect rectangle;
    SDL_FRect sourceRectangle;

    int frameSelected = 0;

    GameObject owner;
    TransformComponent transform;
    CameraComponent camera;

    int layer = 0;
    bool active = true;

    this(GameObject owner,
        SDL_Renderer* renderer,
        string bitmapFilePath,
        int spriteWidth,
        int spriteHeight,
        int sourceWidth,
        int sourceHeight)
    {
        texture = ResourceMgr.instance().LoadTexture(bitmapFilePath, renderer);
        this.owner = owner;
        transform = owner.mTransform;
        //Vec2f screenPos = WorldToScreen(transform.worldPosition.x, transform.worldPosition.y, GameApplication.screenWidth, GameApplication.screenHeight);

        this.spriteWidth = spriteWidth;
        this.spriteHeight = spriteHeight;
        this.sourceWidth = sourceWidth;
        this.sourceHeight = sourceHeight;

        //rectangle = SDL_FRect(screenPos.x - (spriteWidth * transform.worldScale.x) / 2.0f,
                              // screenPos.y - (spriteHeight * transform.worldScale.y) / 2.0f,
                               // spriteWidth * transform.worldScale.x,
                              // spriteHeight * transform.worldScale.y);

        // this.camera = owner.ownerScene.MainCameraObject.GetComponent!CameraComponent();
        this.active = true;
    }

    ~this() {}

    override void Update() {

        /*// camera offset;
        Vec2f screenPos = WorldToScreen(transform.worldPosition.x, transform.worldPosition.y, GameApplication.screenWidth, GameApplication.screenHeight);
        if (camera !is null) {
            screenPos.x -= camera.position.x;
            screenPos.y += camera.position.y;
        }

        rectangle.x = screenPos.x - (spriteWidth * transform.worldScale.x) / 2.0f;
        rectangle.y = screenPos.y - (spriteHeight * transform.worldScale.y) / 2.0f;
        rectangle.w = spriteWidth * transform.worldScale.x;
        rectangle.h = spriteHeight * transform.worldScale.y;

        int cols = sourceWidth / spriteWidth;
        int tx = (frameSelected % cols) * spriteWidth;
        int ty = (frameSelected / cols) * spriteHeight;

        sourceRectangle = SDL_FRect(tx, ty, spriteWidth, spriteHeight);*/

        rectangle.x = transform.localPosition.x;
        rectangle.y = transform.localPosition.y;
        rectangle.w = spriteWidth  * transform.localScale.x;
        rectangle.h = spriteHeight * transform.localScale.y;

        int cols = sourceWidth / spriteWidth;
        int tx = (frameSelected % cols) * spriteWidth;
        int ty = (frameSelected / cols) * spriteHeight;

        sourceRectangle = SDL_FRect(tx, ty, spriteWidth, spriteHeight);
    }

    void Render(SDL_Renderer* renderer) {
        if (!active) {
            return;
        }

        SDL_FPoint center = SDL_FPoint(rectangle.w / 2.0f, rectangle.h / 2.0f);
        //writeln("source:",sourceRectangle);
        //writeln("r:", rectangle);
        SDL_Flip flipFlag = transform.isFlipped ? SDL_FLIP_HORIZONTAL : SDL_FLIP_NONE; 
        SDL_RenderTextureRotated( renderer, texture, &sourceRectangle, &rectangle, transform.worldRotation, &center, flipFlag);
    }
}
