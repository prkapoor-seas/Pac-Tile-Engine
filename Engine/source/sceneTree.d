module sceneTree;
import gameObject;
import vec2;
import colliderMgr;

import components.TransformComponent;

import bindbc.sdl;

import std.stdio;
import std.array;

class SceneTreeNode {
    GameObject obj;
    SceneTreeNode parent;
    SceneTreeNode[] children;

    this(GameObject obj) {
        this.obj = obj;
    }

    void AddChild(SceneTreeNode child) {
        child.parent = this;
        children ~= child;
    }

    void RemoveNode(SceneTreeNode node) {
        if (node is null) return;

        if (node.parent !is null) {
          import std.algorithm : filter;
          node.parent.children = node.parent.children.filter!(n => n !is node).array;
            //node.parent.children = node.parent.children.remove!(n => n is node);
        }

        foreach (child; node.children) {
            RemoveNode(child);
        }

        node.children = null;
        node.parent = null;

        if (node.obj !is null) {
            node.obj.sceneNode = null;
        }
    }

}

class SceneTree {
public:
    SceneTreeNode root;

    void SetRoot(GameObject obj) {
        root = new SceneTreeNode(obj);
    }

    SceneTreeNode AddGameObject(GameObject obj, SceneTreeNode parent = null) {
        auto node = new SceneTreeNode(obj);
        if (parent is null) {
            root.AddChild(node);
        } else {
            parent.AddChild(node);
        }

        obj.sceneNode = node; //set reference back to its node
        return node;
    }

    // update transform hierarchy
    void UpdateWorldTransform(SceneTreeNode node, TransformComponent parentT) {
        auto t = node.obj.mTransform;

        if (parentT is null) {
            t.worldPosition = t.localPosition;
            t.worldScale = t.localScale;
            t.worldRotation = t.localRotation;
        } else {
            t.worldPosition = parentT.worldPosition + t.localPosition;
            t.worldScale = parentT.worldScale * t.localScale;
            t.worldRotation = parentT.worldRotation + t.localRotation;
        }

        foreach (child; node.children)
            UpdateWorldTransform(child, t);
    }

    // ******** could use strategy pattern here to use different traverse method ********
    void Traverse(void delegate(GameObject) dg) {
        void dfs(SceneTreeNode n) {
            if (n is null) return;
            dg(n.obj);
            foreach (c; n.children) dfs(c);
        }
        dfs(root);
    }

    GameObject[] GetAllObjects() {
        GameObject[] objs;

        void collect(GameObject o) {
            objs ~= o;
        }

        Traverse(&collect);
        return objs;
    }
    // Called every frame inside a scene
    void UpdateAll() {
        Traverse((obj) => obj.Update());
    }

    void RenderAll(SDL_Renderer* renderer) {
        Traverse((obj) => obj.Render(renderer));
    }
}


class Scene {
public:
    string name;
    SceneTree tree;
    ColliderMgr colliderMgr;
    // GameObject mainCameraObj;

    this(string name) {
        this.name = name;
        this.tree = new SceneTree();
        this.colliderMgr = new ColliderMgr(); //handle all colliders in the scene

        // Create root object for the scene
        auto rootObj = new GameObject("root", this);
        rootObj.mTransform.localScale = Vec2f(1,1);
        tree.SetRoot(rootObj);
    }

    //-----------------------------------------------------------------------
    //  Adding objects to the scene
    //-----------------------------------------------------------------------
    SceneTreeNode AddGameObject(GameObject obj, SceneTreeNode parent = null) {
        return tree.AddGameObject(obj, parent);
    }

    //-----------------------------------------------------------------------
    //  Find object by name (DFS)
    //-----------------------------------------------------------------------
    GameObject FindGameObjectByName(string name) {
        GameObject result = null;
        tree.Traverse((obj) {
            if (obj.name == name)
                result = obj;
        });
        return result;
    }

    //-----------------------------------------------------------------------
    //  Destroy a game object from the scene
    //-----------------------------------------------------------------------
    void DestroyGameObject(GameObject obj) {
        if (obj is null) return;
        if (obj.sceneNode is null) {
            writeln("Warning: Trying to destroy a GameObject that is not in the scene tree. Or the reference was not properly set.");
            return;
        }

        obj.sceneNode.RemoveNode(obj.sceneNode);
        //tree.RemoveNode(obj.sceneNode);

        foreach (type, comps; obj.mComponents) {
            foreach (comp; comps) {
                comp = null;
            }
        }
        obj.mComponents.clear();
    }


    //  Update (world transform + components) called every frame
    void Update() {
        auto rootNode = tree.root;

        // Update world space transform for whole tree
        tree.UpdateWorldTransform(rootNode, null);

        // Update all components
        tree.UpdateAll();

        colliderMgr.UpdateCollisions();
    }

    //  Render all objects called every frame
    void Render(SDL_Renderer* renderer) {
        //tree.RenderAll(renderer);

        auto objs = tree.GetAllObjects();

        import std.algorithm : sort;
        objs.sort!((a, b) => a.layer < b.layer);

        foreach (o; objs){
          o.Render(renderer);
        }

        colliderMgr.RenderAll(renderer); //for the debugging box of collider
    }
}
