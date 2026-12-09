module singletonBase;

import bindbc.sdl;
import core.sync.mutex;

//thread-safe singleton base class
class SingletonBase(T) {
protected: this() {}
public:
    static T instance()
    {
        static __gshared T _instance;
        static __gshared Mutex _lock;

        if (_lock is null)
        {
            _lock = new Mutex();
        }

        if (_instance is null)
        {
            synchronized(_lock)
            {
                if (_instance is null)
                {
                    _instance = new T();
                }
            }
        }

        return _instance;
    }
}
