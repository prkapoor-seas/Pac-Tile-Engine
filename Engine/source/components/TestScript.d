module components.TestScript;

import components.IComponent;
import components.TransformComponent;
import components.CameraComponent;

import gameObject;
import resourceMgr;
import vec2;
import gameapplication;

import bindbc.sdl;

import std.stdio;
import std.conv;
import std.string;
import std.math;
import components.script_registry;

class TestScript : IComponent {
    GameObject owner;
    TransformComponent transform;
    CameraComponent camera;

    this(GameObject owner)
    {
        this.owner = owner;
        transform = owner.mTransform;
        writeln("TestScript created for GameObject: ", owner.name);
    }

    override void Update()
    {

    }
}

static this()
{
    registerScript("TestScript", (o) => new TestScript(o));
}
