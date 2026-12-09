module components.script_registry;

import components.IComponent;
import gameObject;
import std.stdio;

alias ScriptFactory = IComponent delegate(GameObject obj);

private ScriptFactory[string] registry;

/// Register a script factory by name.
void registerScript(string name, ScriptFactory factory)
{
    if (!name.length) return;
    registry[name] = factory;
}

/// Look up a script factory; returns null if not found.
ScriptFactory getScriptFactory(string name)
{
    if (auto p = name in registry) {
        return *p;
    }
    return null;
}
