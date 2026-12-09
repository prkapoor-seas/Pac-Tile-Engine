module gameObject;

import sceneTree;
import components.IComponent;
import components.SpriteRendererComponent;
import components.TransformComponent;

// import components.UIComponent;
import std.string;
import std.algorithm;
import std.array;
import core.atomic;

// Third-party libraries
import bindbc.sdl;

class GameObject{
public:
    string name;
    int layer = 0; //for rendering order
    string tag; //for collision handling
    static shared int sGameObjectCount = 0;
    int mID;

    TransformComponent mTransform;
    Scene ownerScene; //reference to scene it belongs to (used for destroy itself)
    SceneTreeNode sceneNode; //reference already set when adding into scene tree

    //components, key is the name of the component class
    //can have multiple components of the same type, default getting the first one
    IComponent[][string] mComponents;

    this(string name, Scene ownerScene, int layer = 0, string tag = ""){
        assert(name.length > 0);
        mID = atomicOp!"+="(sGameObjectCount, 1); //only for the purpose of collider mgr
        this.name = name;
        this.ownerScene = ownerScene;
        this.tag = tag;
        this.layer = layer;

        // Every GameObject must have a TransformComponent by default
        mTransform = new TransformComponent(this);
        this.AddComponent!TransformComponent(mTransform);

    }
    ~this(){}

    void Update(){
        foreach(type, comps; mComponents){
            foreach(comp; comps){
                comp.Update();
            }
        }
    }

    void Render(SDL_Renderer* renderer){
        if ("SpriteRendererComponent" in mComponents){
            auto spriteComp = cast(SpriteRendererComponent) mComponents["SpriteRendererComponent"][0];
            spriteComp.Render(renderer);
        }
        // foreach(k; mComponents.keys) {  // ********UI thing need to redesign********
        //     if(k.startsWith("UI")) {
        //         foreach(comp; mComponents[k]) {
        //             auto uiComp = cast(UIComponent) comp;
        //             uiComp.Render();
        //         }
        //     }
        // }
    }

    //---------------------------------------------------
    //  Component API
    //---------------------------------------------------
    T GetComponent(T: IComponent)(int index = 0) { //default get the first one
        if(T.stringof in mComponents){
            return cast(T)mComponents[T.stringof][index];
        }
        return null;
    }

    T AddComponent(T: IComponent)(T component){
        mComponents[T.stringof] ~= component;
        return component;
    }

    void RemoveComponent(T: IComponent)(int index = 0){
        if(T.stringof in mComponents){
            mComponents[T.stringof].remove(index);
        }
    }

    //---------------------------------------------------
    //  Destroy itself from the scene
    //---------------------------------------------------
    void Destroy(){
        //auto spriteComp = cast(SpriteRendererComponent) mComponents["SpriteRendererComponent"][0];
        //spriteComp.active = false; //stop rendering immediately

        if ("SpriteRendererComponent" in mComponents && mComponents["SpriteRendererComponent"].length > 0){
          auto spriteComp = cast(SpriteRendererComponent) mComponents["SpriteRendererComponent"][0];
          spriteComp.active = false;
        }

        ownerScene.DestroyGameObject(this);
    }

}
