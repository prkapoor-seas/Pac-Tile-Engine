module components.BoxColliderComponent;

import components.IComponent;
import components.TransformComponent;
import components.CameraComponent;
import components.SoundComponent;

import colliderMgr;
import vec2;
import gameapplication;
import gameObject;

import bindbc.sdl;

import std.stdio;
import std.math;
import std.conv;
import std.string;

class BoxColliderComponent: IComponent{
    GameObject owner;

    //members
    int width;
    int height;
    int xOffset;
    int yOffset;
    Sound pelletCollectionSound;

    SDL_FRect box;
    CameraComponent camera;

    bool[size_t] inCollisionDict; //to track collisions with multiple objects (mID as key)

    this(GameObject owner, int width, int height, int xOffset, int yOffset){ //, GameObjectMgr mgr
        this.owner = owner;
        this.width = width;
        this.height = height;
        this.xOffset = xOffset;
        this.yOffset = yOffset;

        pelletCollectionSound = Sound("assets/audio/pelletCollection.wav");

        //Vec2f screenPos = WorldToScreen(owner.mTransform.worldPosition.x, owner.mTransform.worldPosition.y, GameApplication.screenWidth, GameApplication.screenHeight);
        //box = SDL_FRect(screenPos.x + xOffset, screenPos.y + yOffset, width, height);
        box = SDL_FRect(xOffset, yOffset, width, height);

        owner.ownerScene.colliderMgr.Register(this);
        // camera = owner.mScene.GetMainCamera(); debugging purpose using camera
    }
    ~this(){}

override void Update() { //AABB

    float x = owner.mTransform.localPosition.x;
    float y = owner.mTransform.localPosition.y;

    box.x = x + xOffset;
    box.y = y + yOffset;
    box.w = cast(float)width;
    box.h = cast(float)height;

    /*Vec2f screenPos = WorldToScreen(owner.mTransform.worldPosition.x, owner.mTransform.worldPosition.y, GameApplication.screenWidth, GameApplication.screenHeight);
    if (camera !is null) {
        screenPos.x -= camera.position.x;
        screenPos.y += camera.position.y;
    }
    float w = width * owner.mTransform.worldScale.x;
    float h = height * owner.mTransform.worldScale.y;

    float radians = DegreesToRadians(owner.mTransform.worldRotation);
    float absCos = abs(cos(radians));
    float absSin = abs(sin(radians));
    float rotatedW = w * absCos + h * absSin;
    float rotatedH = w * absSin + h * absCos;

    box.x = screenPos.x + xOffset - rotatedW / 2;
    box.y = screenPos.y + yOffset - rotatedH / 2;
    box.w = rotatedW;
    box.h = rotatedH;*/

}

    bool checkCollision(BoxColliderComponent other){
        return SDL_HasRectIntersectionFloat(&box, &other.box) != 0;
    }

    /*void HandleCollision(BoxColliderComponent other){
        bool isColliding = checkCollision(other);

        if(isColliding && !(other.owner.mID in inCollisionDict)){
            inCollisionDict[other.owner.mID] = true;
        }
        else if(!isColliding && !(other.owner.mID in inCollisionDict)){
            inCollisionDict[other.owner.mID] = false;
        }

        //only call enter/exit if state changes with respect to this other collider
        if(isColliding && !inCollisionDict[other.owner.mID]){
            inCollisionDict[other.owner.mID] = true;
            if(onCollisionEnter is null) return;
            onCollisionEnter(other);

        }
        else if(!isColliding && inCollisionDict[other.owner.mID]){
            inCollisionDict[other.owner.mID] = false;
            if(onCollisionExit is null) return;
            onCollisionExit(other);
        }
    }*/

    void HandleCollision(BoxColliderComponent other){
      if (other is null || other.owner is null) return;

      bool isColliding = checkCollision(other);
      size_t id = other.owner.mID;

      // What was the previous state?
      bool wasColliding = (id in inCollisionDict) && inCollisionDict[id];

      // First time we see this pair, initialize to "not colliding"
      if (!(id in inCollisionDict)) {
          inCollisionDict[id] = false;
          wasColliding = false;
      }

      // ENTER
      if (isColliding && !wasColliding) {
          inCollisionDict[id] = true;
          if (onCollisionEnter !is null) {
            if (other.owner.name == "powerpellet" || other.owner.name == "ghost") {
                pelletCollectionSound.ResumeSound();
                pelletCollectionSound.PlaySound();
                writeln("Pellet collected sound played");
            }

            onCollisionEnter(other);
          }
      }
      // EXIT
      else if (!isColliding && wasColliding) {
          inCollisionDict[id] = false;
          if (onCollisionExit !is null) {
              onCollisionExit(other);
          }
      }
  }

    //debugging render
    void Render(SDL_Renderer* renderer){
      //SDL_SetRenderDrawColor(renderer, 255, 0, 0, SDL_ALPHA_OPAQUE);
      // render box for debugging
      //SDL_RenderRect(renderer, &box);
    }

public:

    void RegisterOnCollisionEnter(void delegate(BoxColliderComponent other) callback){
        onCollisionEnter = callback;
    }
    void RegisterOnCollisionExit(void delegate(BoxColliderComponent other) callback){
        onCollisionExit = callback;
    }
    void delegate(BoxColliderComponent other) onCollisionEnter;
    void delegate(BoxColliderComponent other) onCollisionExit;
}
