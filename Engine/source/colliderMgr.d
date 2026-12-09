module colliderMgr;

import components.BoxColliderComponent;
import bindbc.sdl;

class ColliderMgr {

    public BoxColliderComponent[int] colliders; //mids of object

    public void Register(BoxColliderComponent collider) { colliders[collider.owner.mID] = collider; }
    public void Unregister(BoxColliderComponent collider) { colliders.remove(collider.owner.mID); }

    public void UpdateCollisions() {
        foreach (i, c1; colliders) {
            foreach (j, c2; colliders) {
                if (i >= j) continue;
                c1.HandleCollision(c2);
                c2.HandleCollision(c1);
            }
        }
    }

    public void RenderAll(SDL_Renderer* renderer) { //for debugging boxes of colliders
        foreach(i,c; colliders) {
            c.Render(renderer);
        }
    }
}
