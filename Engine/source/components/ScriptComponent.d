module components.ScriptComponent;

import components.IComponent;
import components.BoxColliderComponent;
import components.TransformComponent;
import components.SpriteRendererComponent;
import components.AnimatorComponent;
import sdl_abstraction;

import gameObject;

import bindbc.sdl;

import std.stdio;
import std.container.array;
import std.algorithm.mutation;

class ScriptComponent : IComponent{

  void Update(){

  }

}

struct Position{

  int tileX;
  int tileY;

  this(int tileX, int tileY){

    this.tileX = tileX;
    this.tileY = tileY;

  }

}


class GhostScriptComponent: ScriptComponent{

  GameObject mOwner;
  int[20][20] mTiles;
  GameObject pacMan;

  float ghostCooldown = 0;
  float ghostMoveDelay;

  this(GameObject owner, int[20][20] tiles, GameObject pacman, float moveDelay){

    mOwner = owner;
    pacMan = pacman;

    for(int i = 0; i < tiles.length; i++){
      for(int j = 0; j < tiles[0].length; j++){
        mTiles[i][j] = tiles[i][j];
      }
    }

    ghostMoveDelay = moveDelay;

  }


  bool isWalkable(int tileX, int tileY){

      if(tileX >= 0 && tileX < 20 && tileY >=0 && tileY < 20){
        int tile = mTiles[tileX][tileY];
        return tile != 0;
      }

      return false;

  }



  Position runBFS(Position ghostPos, Position pacmanPos){

      bool[20][20] visited;
      Position[20][20] parent;

      Position[] queue;
      queue ~= ghostPos;


      foreach(i; 0 .. 20){
        foreach(j; 0 .. 20){
          visited[i][j] = false;
          parent[i][j] = Position(-1, -1);
        }
      }

      visited[ghostPos.tileX][ghostPos.tileY] = true;
      parent[ghostPos.tileX][ghostPos.tileY] = Position(-1, -1);

      bool found = false;

      while(queue.length > 0){
        Position current = queue[0];
        queue = queue[1 .. $];

        if(current.tileX == pacmanPos.tileX && current.tileY == pacmanPos.tileY){
          found = true;
          break;
        }

        int x = current.tileX;
        int y = current.tileY;

        if(isWalkable(x-1, y) && visited[x-1][y] == false){
          Position newPos = Position(x-1, y);
          parent[x-1][y] = current;
          visited[x-1][y] = true;
          queue ~= newPos;
        }
        if(isWalkable(x+1, y) && visited[x+1][y] == false){
          Position newPos = Position(x+1, y);
          parent[x+1][y] = current;
          visited[x+1][y] = true;
          queue ~= newPos;
        }
        if(isWalkable(x, y-1) && visited[x][y-1] == false){
          Position newPos =  Position(x, y-1);
          parent[x][y-1] = current;
          visited[x][y-1] = true;
          queue ~= newPos;
        }
        if(isWalkable(x, y+1) && visited[x][y+1] == false){
          Position newPos =  Position(x, y+1);
          parent[x][y+1] = current;
          visited[x][y+1] = true;
          queue ~= newPos;
        }

      }

      if(found){
        Position[] path;
        Position current = pacmanPos;
        while(true){

          path ~= current;

          if(current.tileX == ghostPos.tileX && current.tileY == ghostPos.tileY){
            break;
          }

          Position p = parent[current.tileX][current.tileY];

          if(p.tileX == -1 && p.tileY == -1){
            break;
          }

          current = p;

        }

        path.reverse();

        if(path.length > 1){
          return path[1];
        }

      }

      return ghostPos;


  }


  override void Update(){

      float dt = 1.0f / 60.0f;
      ghostCooldown -= dt;

      if (ghostCooldown > 0){
        return;
      }

      int tileSize = 32;

      int tileX = cast(int)(mOwner.mTransform.localPosition.x / tileSize);
      int tileY = cast(int)(mOwner.mTransform.localPosition.y / tileSize);

      Position ghostPos = Position(tileX, tileY);

      int pactileX = cast(int)(pacMan.mTransform.localPosition.x / tileSize);
      int pactileY = cast(int)(pacMan.mTransform.localPosition.y / tileSize);

      Position pacmanPos = Position(pactileX, pactileY);

      Position nextPos = runBFS(ghostPos, pacmanPos);

      if (nextPos.tileX != ghostPos.tileX || nextPos.tileY != ghostPos.tileY) {
          mOwner.mTransform.localPosition.x = nextPos.tileX * tileSize;
          mOwner.mTransform.localPosition.y = nextPos.tileY * tileSize;

          ghostCooldown = ghostMoveDelay;
      }


  }


}



class PacManScriptComponent : ScriptComponent{


  GameObject mOwner;
  int[20][20] mTiles;

  float moveCooldown = 0;
  float moveDelay = 0.10f;

  //SDL_FRect position;
  //BoxColliderComponent boxComponent;


  bool poweredUp;
  int framesPoweredUp;

  this(GameObject owner, int[20][20] tiles){

    mOwner = owner;

    for(int i = 0; i < tiles.length; i++){
      for(int j = 0; j < tiles[0].length; j++){
        mTiles[i][j] = tiles[i][j];
      }
    }

    poweredUp = false;
    framesPoweredUp = 0;

    auto collider = mOwner.GetComponent!BoxColliderComponent();

    collider.RegisterOnCollisionEnter((other) {
        onPacmanCollide(other);
    });

  }

    void onPacmanCollide(BoxColliderComponent other) {

      if (mOwner.sceneNode is null){
        return;
      }

      string tag = other.owner.name;
      if (tag == "pellet") {
        mOwner.ownerScene.colliderMgr.Unregister(other);
        other.owner.Destroy();
      }
      else if (tag == "powerpellet") {
        auto anim = mOwner.GetComponent!AnimatorComponent();
        anim.PlayAnimation("powered_up");

        poweredUp = true;
        framesPoweredUp = 0;

        mOwner.ownerScene.colliderMgr.Unregister(other);
        other.owner.Destroy();
      }
      else if (tag == "ghost") {
        if(poweredUp){
          mOwner.ownerScene.colliderMgr.Unregister(other);
          other.owner.Destroy();
        } else{
          mOwner.ownerScene.colliderMgr.Unregister(mOwner.GetComponent!BoxColliderComponent());
          mOwner.Destroy();
        }
      }
  }

  bool isWalkable(int tileX, int tileY){

      if(tileX >= 0 && tileX < 20 && tileY >=0 && tileY < 20){
        int tile = mTiles[tileX][tileY];
        return tile != 0;
      }

      return false;

    }

  override public void Update(){

      if (poweredUp && framesPoweredUp < 500) {
        framesPoweredUp++;
      } else{
        framesPoweredUp = 0;
        auto anim = mOwner.GetComponent!AnimatorComponent();
        anim.PlayAnimation("normal");
        poweredUp = false;
      }

      const bool* keyboard = SDL_GetKeyboardState(null);
      float dt = 1.0f / 60.0f;
      moveCooldown -= dt;

      if (moveCooldown > 0)
          return;

      int tileSize = 32;

      int tileX = cast(int)(mOwner.mTransform.localPosition.x / tileSize);
      int tileY = cast(int)(mOwner.mTransform.localPosition.y / tileSize);

      int nextX = tileX;
      int nextY = tileY;

      if (keyboard[SDL_SCANCODE_LEFT]) {
          nextX = tileX - 1;
          mOwner.mTransform.localRotation = 180;
      }
      else if (keyboard[SDL_SCANCODE_RIGHT]) {
          nextX = tileX + 1;
          mOwner.mTransform.localRotation = 0;
      }
      else if (keyboard[SDL_SCANCODE_UP]) {
          nextY = tileY - 1;
          mOwner.mTransform.localRotation = 270;
      }
      else if (keyboard[SDL_SCANCODE_DOWN]) {
          nextY = tileY + 1;
          mOwner.mTransform.localRotation = 90;
      }
      else {
          return;
      }


      if (isWalkable(nextX, nextY)) {
          mOwner.mTransform.localPosition.x = nextX * tileSize;
          mOwner.mTransform.localPosition.y = nextY * tileSize;
          moveCooldown = moveDelay;
      }

  }

}
