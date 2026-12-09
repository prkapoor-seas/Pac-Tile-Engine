module components.TransformComponent;

import components.IComponent;
import gameObject;
import vec2;
import std.math;

class TransformComponent: IComponent{
public:
    //object in world space
    Vec2f worldPosition;
    Vec2f worldScale;
    float worldRotation = 0.0f; //in degrees (default pointing up)

    //object in local(parent) space
    Vec2f localScale;
    Vec2f localPosition;
    float localRotation = 0.0f; //in degrees (default pointing up)

    bool isFlipped = false;
    GameObject owner;

    this(GameObject owner, Vec2f localPosition = Vec2f(0,0), Vec2f localScale = Vec2f(1, 1), float localRotation = 0.0f){
        this.localPosition = localPosition;
        this.localScale = localScale;
        this.localRotation = localRotation;

        // Important: initialize world = local
        this.worldPosition = localPosition;
        this.worldScale    = localScale;
        this.worldRotation = localRotation;

        this.owner = owner;
    }

    // all in terms of local space / relative to parent
    void SetPosition(float x, float y){
        this.localPosition.x = x;
        this.localPosition.y = y;
    }
    void SetPosition(Vec2f pos){
        this.localPosition = pos;
    }

    void SetScale(float scaleX, float scaleY){
        this.localScale.x = scaleX;
        this.localScale.y = scaleY;
    }
    void SetScale(Vec2f scale){
        this.localScale = scale;
    }

    void SetRotation(float rotation){
        this.localRotation = rotation;
    }

    Vec2f getRightDir(){
        return Vec2f(cos(DegreesToRadians(localRotation)), sin(DegreesToRadians(localRotation))).Normalize();
    }

    Vec2f getUpDir(){
        return Vec2f(sin(DegreesToRadians(localRotation)), cos(-DegreesToRadians(localRotation))).Normalize();
    }

    void SetFlip(bool flip){
        this.isFlipped = flip;
    }

    override void Update(){
    }
}
