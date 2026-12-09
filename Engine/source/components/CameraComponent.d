module components.CameraComponent;

import vec2;
import gameapplication;
import gameObject;

import components.IComponent;
import components.TransformComponent;

import bindbc.sdl;

import std.stdio;
import std.conv;
import std.string;
import std.algorithm;

class CameraComponent : IComponent {
    GameObject owner;
    Vec2f position;
    float viewWidth;
    float viewHeight;
    float worldWidth;
    float worldHeight;
    GameObject target;

    bool isClamping = false;

    this(GameObject owner, float vw, float vh, float ww, float wh) {
        this.owner = owner;
        this.position = Vec2f(0, 0);
        this.viewWidth = vw;
        this.viewHeight = vh;
        this.worldWidth = ww;
        this.worldHeight = wh;
        this.target = null;
    }

    void Follow(GameObject obj) {
        this.target = obj;
    }

    override void Update() {
        if (target is null) return;

        position = target.mTransform.worldPosition;

        // clamp to world bounds
        float halfVW = viewWidth / 2;
        float halfVH = viewHeight / 2;
        float halfWW = worldWidth / 2;
        float halfWH = worldHeight / 2;

        position.x = clamp(position.x, -halfWW + halfVW, halfWW - halfVW);
        position.y = clamp(position.y, -halfWH + halfVH, halfWH - halfVH);

    }

}
