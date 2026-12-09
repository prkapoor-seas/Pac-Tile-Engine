// @file vec2.d
module vec2;

import std.math;
import std.stdio;
import std.traits;


// Common alias for types
// Note: I was tempted to break convention and use a 'lowercase' type name that
//       matches the naming convention of graphics language type names.
//       However, that is 'surprising' to the user and inconsistent.
alias Vec2f = Vec2!float;
alias Vec2i = Vec2!int;

// Create a Vector using primitive types of integral or floating point.
// The dimensions can also be specified
//
// Note: In many of the member functions, you will observe the return type
// 			 of either 'T' or 'typeof(this)'. Why? The reason why is because
//       we want to be able to 'chain' together operations with a vector
//       using the universal function call syntax.
struct Vec2(T)
		// Template Constraint ensures only integral types
		// are supplied as template arguments during creation.
if(__traits(isIntegral,T) || __traits(isFloating,T))
{
		// Internal Data
		// Note: It's convenient to be able to access
		//       in different ways to provide context to the user
		//       about what problem you're trying to solve.
		// Note: It's important to initialize these values.
		//       If you have a float type that initializes to NaN,
		//       you will indeed get lots of assertion errors.
		// Note: When you print out a union, or data structure with a union,
		//       D will show you all of the union, but again remember, that
		//       the size of the type is not what you see.
		union{
			struct{
				T x=0,y=0;
			}
			struct{
				T s,t;
			}
			struct{
				T i,j;
			}
			struct{
				T[2] elem;
			}
		}

		// Support for slicing
		ref T opIndex(size_t index){
			return elem[index];
		}

		// Support negation
		// This 'flips' the direction of the vector.
		ref typeof(this) opUnary(string op)() {
            // TODO:
			if(op == "-"){
				this.x = -this.x;
				this.y = -this.y;
			}
			if(op == "++"){
				++this.x;
				++this.y;
			}
			if(op == "--"){
				--this.x;
				--this.y;
			}
			return this;
		}

		// Support binary overloads for + and -
		// Note: Why use 'typeof(this)' instead of just writing out 'Vec2!T'?
		//       What if we later decide to change the type?
		typeof(this) opBinary(string op)(typeof(this) rhs){
            // TODO:
			typeof(this) result;
			if(op == "-"){
				result.x = this.x - rhs.x;
				result.y = this.y - rhs.y;
			}
			if(op == "+"){
				result.x = this.x+rhs.x;
				result.y = this.y+rhs.y;
			}
			return result;
		}

		// Support binary overloads for * and /
		// Note: This is for 'scalar multiplication/division'
		typeof(this) opBinary(string op)(double rhs){
            // TODO:
			typeof(this) result;
			if(op == "/"){
				result.x = this.x/rhs;
				result.y = this.y/rhs;
			}
			if(op == "*"){
				result.x = this.x*rhs;
				result.y = this.y*rhs;
			}
			return result;
		}

		// Support binary overloads for += and -=
		// Note: Why use 'typeof(this)' instead of just writing out 'Vec2!T'?
		//       What if we later decide to change the type?
		ref typeof(this) opOpAssign(string op)(typeof(this) rhs){
            // TODO:
			if(op == "+"){
				this.x += rhs.x;
				this.y += rhs.y;
			}
			if(op == "-"){
				this.x -= rhs.x;
				this.y -= rhs.y;
			}
			return this;
		}

		// Support binary overloads for *= and /=
		// Note: This is for 'scalar multiplication/division'
		ref typeof(this) opOpAssign(string op)(double rhs){
            // TODO:
			if(op == "*"){
				this.x *= rhs;
				this.y *= rhs;
			}
			if(op == "/"){
				this.x /= rhs;
				this.y /= rhs;
			}
			return this;
		}

		// Magnitude of vector
		// Intuitively, this is the 'distance' from the origin that the vector
		// reaches.
		double Magnitude(){
            // TODO:
			return sqrt(cast(double)(x*x) + cast(double)(y*y));
		}

		// Normalize vector
		// i.e. Convert to a unit vector
		// Note: It doesn't really make sense to normalize a
		//       integer-based type, so we restrict to floating-point for now.
        // Note: Returns unnormlized vector if length is 0.
		typeof(this) Normalize() {
			// Cache value of magnitude to maybe save some time
            static if(__traits(isFloating,T)){
                // TODO:
				if(isClose(this.Magnitude(),0.0f)){
					return this;
				}
				double mag = this.Magnitude();
				this.x = cast(T)(this.x/mag);
				this.y = cast(T)(this.y/mag);
                return this;
            }else{
                assert(0,"Can only normalize floating point values. Normalize Vec2f, and then cast to Vec2i");
            }
		}


		// Return the slope of the vector
		// If x is zero, return 0.0
		double GetSlope(){
			if(isClose(x,0.0f)){
				return 0.0f;
			}
			return cast(double)y/cast(double)x;
		}

		// Returns the normal.
        // Note: The returned vector is not normalized.
        // Note: A nice explanation for the 'geometric' interpretation of effectively
        //       rotating the normal is provided.
        //       You may use this source below:
        //       https://stackoverflow.com/questions/1243614/how-do-i-calculate-the-normal-vector-of-a-line-segment
        // Note: A better explanation in point-slope form is  here:
        //       https://math.stackexchange.com/questions/943995/find-a-normal-vector-onto-the-line
        // Note: If a division could result in 0, a 'zero vector' is returned.
		typeof(this) GetNormal(){
			typeof(this) result;
            // TODO:
			if(isClose(x,0.0f) && isClose(y,0.0f)){
				result.x = 0;
				result.y = 0;
				return result;
			}
			result.x = -y;
			result.y = x;
			return result;
		}
}

// Return the scalar dot product to determine how
// similar two vectors are.
double Dot(T)(T v1, T v2){
    // TODO
	return (cast(double)(v1.x) * cast(double)(v2.x)) + (cast(double)(v1.y) * cast(double)(v2.y));
}

// Reflect a vector across a surface normal.
// 'v' is the incoming (incident) vector
// 'n' is the surface normal of 'v'
// *Hint* Normalizing the vectors makes this easier
// Helpful chapter: https://immersivemath.com/ila/ch03_dotproduct/ch03.html
// Another pragmatic resource: https://www.sunshine2k.de/articles/coding/vectorreflection/vectorreflection.html
// I used this formula for my implementation at the top:
// https://www.contemporarycalculus.com/dh/Calculus_all/CC11_7_VectorReflections.pdf
T Reflect(T)(T v, T n){
    T result;

    // TODO
	// Normalize the input vectors
	v.Normalize();
	n.Normalize();
	double dotProduct = v.Dot(n);
	result = v - (n * (2*dotProduct));

    return result;
}

// Projects vector 'u' onto vector 'v' and returns the
// new vector.
T Project(T)(T u, T v){
	T result;

    // TODO:
	double dotProduct = u.Dot(v);
	double magV = v.Magnitude();
	result = v * (dotProduct/(magV*magV));

	return result;
}


// Alias 'Point2' for the 'Vec2' type.
alias Point2f = Vec2f;
alias Point2i = Vec2i;

// Other functions
double Distance(double x1, double y1, double x2, double y2){
    // TODO:
	return sqrt((x2 - x1)*(x2 - x1) + (y2 - y1)*(y2 - y1));
}

// Overload of distance with two Point2's
double Distance(T)(T p1, T p2){
    // TODO:
	return Distance(cast(double)p1.x,cast(double)p1.y,cast(double)p2.x,cast(double)p2.y);
}

float DegreesToRadians(float degree){
    // TODO:

	return degree * (PI / 180.0f);
}
float RadiansToDegrees(float rad){
    // TODO:
	return rad * (180.0f / PI);
}


// Supply a 'screen' or 'pixel' location in the window, and get
// back a world location
// w,h = width, height of window
Vec2f ScreenToWorld(float x, float y, float w, float h){
	Vec2f transform;

	float middleWidth = w/2.0;
	float middleHeight = h/2.0;

	transform.x = cast(int)((x - middleWidth));
	transform.y = cast(int)((middleHeight - y));

	return transform;
}

// w = width of window
// h = height of window
// x = screen pixel coordinate
// y = screen pixel coordinate y location
Vec2f WorldToScreen(float x, float y, float w, float h){
	Vec2f transform;

	float middleWidth = w/2.0;
	float middleHeight = h/2.0;

	transform.x = cast(int)((middleWidth + x));
	transform.y = cast(int)((middleHeight - y));

	return transform;
}
