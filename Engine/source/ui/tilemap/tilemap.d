module ui.tilemap.tilemap;

// Load the SDL2 library
import bindbc.sdl;
import std.file : write;
import std.file;
import std.conv;
import std.string;
import std.json;
import std.algorithm;
import std.stdio;

/// DrawableTilemap is responsible for drawing
/// the actual tiles for the tilemap data structure
struct DrawableTileMap{
  const int mMapXSize = 20;
  const int mMapYSize = 20;

  // Tile map with tiles
  TileSet mTileSet;

  // Static array for now for simplicity}
  int [mMapXSize][mMapYSize] mTiles;

  // Set the tileset
  this(TileSet t){
    // Set our tilemap
    mTileSet = t;

    // Set all tiles to 'default' tile
    for(int y=0; y < mMapYSize; y++){
      for(int x=0; x < mMapXSize; x++){

          // Deafult tile
          mTiles[x][y] = 2;
      }
    }

  }

  bool LoadJSON(string path) {
    import std.file : readText;
    import std.json;

    if (!exists(path)) {
        writeln("JSON file does not exist: ", path);
        return false;
    }

    try {
        string jsonText = readText(path);
        auto root = parseJSON(jsonText);

        // Accept either plain array or object with "tiles"
        if (root.type == JSONType.OBJECT && "tiles" in root.object) {
            root = root["tiles"];
        }
        // Expecting root to be an array of arrays: [[int, int, ...], [int, int, ...], ...]
        if (root.type != JSONType.ARRAY) {
            writeln("JSON root is not an array");
            return false;
        }

        // Check size matches
        if (root.array.length != mMapYSize) {
            writeln("JSON row count does not match tilemap height");
            return false;
        }

        foreach (y, rowVal; root.array) {
            if (rowVal.type != JSONType.ARRAY) {
                writeln("JSON row ", y, " is not an array");
                return false;
            }
            if (rowVal.array.length != mMapXSize) {
                writeln("JSON column count in row ", y, " does not match tilemap width");
                return false;
            }

            foreach (x, tileVal; rowVal.array) {
                if (tileVal.type != JSONType.INTEGER) {
                    writeln("Tile at (", x, ",", y, ") is not an integer");
                    return false;
                }
                int tileIndex = cast(int)tileVal.integer;
                // Optionally verify tileIndex valid for tileset here

                mTiles[x][y] = tileIndex;
            }
        }
        return true;
    } catch (Exception e) {
        writeln("Error parsing JSON file: ", e.msg);
        return false;
    }
}

void Render(SDL_Renderer* renderer, int zoomFactor=1){
  for(int y=0; y < mMapYSize; y++){
    for(int x=0; x < mMapXSize; x++){
      mTileSet.RenderTile(renderer,mTiles[x][y],x,y,zoomFactor);
    }
  }
}

// Specify a position local coorindate on the window
int GetTileAt(int localX, int localY, int zoomFactor=1){
  int x = localX / (mTileSet.mTileSize * zoomFactor);
  int y = localY / (mTileSet.mTileSize * zoomFactor);

  if(x < 0 || y < 0 || x> mMapXSize-1 || y > mMapYSize-1 ){
    // TODO: Perhaps log error?
    // Maybe throw an exception -- think if this is possible!
    // You decide the proper mechanism!
    throw new Exception("GetTileAt: Coordinates out of bounds");
    return -1;
  }

  return mTiles[x][y];
}

  // Sets a tile at a specific location in the local window
  bool SetTileAt(int localX, int localY, int tileIndex, int zoomFactor = 1)
  {
    int x = localX / (mTileSet.mTileSize * zoomFactor);
    int y = localY / (mTileSet.mTileSize * zoomFactor);

    if(x < 0 || y < 0 || x > mMapXSize-1 || y > mMapYSize-1 )
    {
      return false;
    }

    if(tileIndex < 0 || tileIndex >= mTileSet.mRectTiles.length)
    {
      return false;
    }

    mTiles[x][y] = tileIndex;
    return true;
  }

  // Exporting as JSON
  void ExportJSON(string path)
  {
      JSONValue[] rootArr;
      rootArr.reserve(mMapYSize);

      for (int y = 0; y < mMapYSize; y++)
      {
          JSONValue[] rowArr;
          rowArr.reserve(mMapXSize);
          for (int x = 0; x < mMapXSize; x++)
          {
              rowArr ~= JSONValue(mTiles[x][y]);
          }
          rootArr ~= JSONValue(rowArr);
      }

      JSONValue root = JSONValue(rootArr);
      string serialized = root.toString;

      // Use std.file.write instead of writeText
      write(path, serialized);
  }
}

/// Tilemap struct for loading a tilemap
/// and rendering tiles
struct TileSet{

  // Rectangle storing a specific tile at an index
  SDL_FRect[] mRectTiles;
  // Texture used for each tile (parallel to mRectTiles)
  SDL_Texture*[] mTileTextures;
  // The full texture loaded onto the GPU of the entire
  // tile map.
  SDL_Texture* mTexture;
  // Tile dimensions (assumed to be square)
  int mTileSize;
  // Number of tiles in the tilemap in the x-dimension
  int mXTiles;
  // Number of tiles in the tilemap in the y-dimension
  int mYTiles;

  /// Constructor
  this(SDL_Renderer* renderer, string filepath, int tileSize, int xTiles, int yTiles){
    mTileSize = tileSize;
    mXTiles   = xTiles;
    mYTiles   = yTiles;

    // Load the bitmap surface
    SDL_Surface* myTestImage   = SDL_LoadBMP(filepath.ptr);
    // Create a texture from the surface
    mTexture = SDL_CreateTextureFromSurface(renderer,myTestImage);
    // Done with the bitmap surface pixels after we create the texture, we have
    // effectively updated memory to GPU texture.
    SDL_DestroySurface(myTestImage);

    // Populate a series of rectangles with individual tiles
    for(int y = 0; y < yTiles; y++){
      for(int x =0; x < xTiles; x++){
        SDL_FRect rect;
        rect.x = x*tileSize;
        rect.y = y*tileSize;
        rect.w = tileSize;
        rect.h = tileSize;

        mRectTiles ~= rect;
        mTileTextures ~= mTexture;
      }
    }
  }

  /// Append a new tile from an external BMP file. Uses entire image as tile.
  bool AddTileFromFile(SDL_Renderer* renderer, string filepath) {
    if(!exists(filepath)){
      writeln("AddTileFromFile: file not found ", filepath);
      return false;
    }
    SDL_Surface* surf = SDL_LoadBMP(filepath.ptr);
    if(surf is null){
      writeln("AddTileFromFile: SDL_LoadBMP failed for ", filepath);
      return false;
    }
    SDL_Texture* tex = SDL_CreateTextureFromSurface(renderer, surf);
    SDL_DestroySurface(surf);

    if(tex is null){
      writeln("AddTileFromFile: SDL_CreateTextureFromSurface failed for ", filepath);
      return false;
    }

    float w, h;
    SDL_GetTextureSize(tex, &w, &h);
    SDL_FRect rect;
    rect.x = 0;
    rect.y = 0;
    rect.w = w;
    rect.h = h;

    mRectTiles ~= rect;
    mTileTextures ~= tex;
    return true;
  }

  /// Little helper function that displays
  /// all of the tiles one after the other in an
  /// animation. This is just a quick way to preview
  /// the tile
  void ViewTiles(SDL_Renderer* renderer, int x, int y, int zoomFactor=1){
    import std.stdio;

    static int tilenum =0;

    if(tilenum > mRectTiles.length-1){
      tilenum =0;
    }

    // Just a little helper for you to debug
    // You can omit this as necessary
    writeln("Showing tile number: ",tilenum);

    // Select a specific tile from our
    // tiemap texture, by offsetting correcting
    // into the tilemap
    SDL_FRect selection;
    selection = mRectTiles[tilenum];

    // Draw a preview of the actual tile
    SDL_FRect rect;
    rect.x = x;
    rect.y = y;
    rect.w = mTileSize * zoomFactor;
    rect.h = mTileSize * zoomFactor;

    SDL_RenderTexture(renderer,mTexture,&selection,&rect);
    tilenum++;
  }


  /// This is a handy helper function to tell you
  /// which tile your mouse is over.
  void TileSetSelector(SDL_Renderer* renderer){
    import std.stdio;

    float mouseX, mouseY;
    int mask = SDL_GetMouseState(&mouseX, &mouseY);

    int xTileSelected = cast(int)mouseX / mTileSize;
    int yTileSelected = cast(int)mouseY / mTileSize;
    int tilenum = yTileSelected * mXTiles + xTileSelected;

    SDL_SetRenderDrawColor(renderer, 255, 255, 255,255);

    // Tile to draw out on
    SDL_FRect rect = mRectTiles[tilenum];

    // Copy tile to our renderer
    // Note: We need a rectangle that's the exact dimensions of the
    //       image in order for it to render appropriately.
    SDL_FRect tilemap;
    tilemap.x = 0;
    tilemap.y = 0;
    tilemap.w = mXTiles * mTileSize;
    tilemap.h = mYTiles * mTileSize;
    SDL_RenderTexture(renderer,mTexture,null,&tilemap);
    // Draw a rectangle
    SDL_RenderRect(renderer, &rect);
  }

  /// Draw a specific tile from our tilemap
  void RenderTile(SDL_Renderer* renderer, int tile, int x, int y, int zoomFactor=1){
    if(tile > mRectTiles.length-1){
      // NOTE: Could use 'logger' here to log an error
      return;
    }

    // Select a specific tile from our
    // tiemap texture, by offsetting correcting
    // into the tilemap
    SDL_FRect selection = mRectTiles[tile];
    SDL_Texture* tex = mTileTextures[tile];

    // Tile to draw out on
    SDL_FRect rect;
    rect.x = mTileSize * x * zoomFactor;
    rect.y = mTileSize * y * zoomFactor;
    rect.w = mTileSize * zoomFactor;
    rect.h = mTileSize * zoomFactor;

    // Copy tile to our renderer
    if(tex !is null){
      SDL_RenderTexture(renderer,tex,&selection,&rect);
    }
  }
}
