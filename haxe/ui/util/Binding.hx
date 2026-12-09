package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.events.UIEvent;

class Binding {
    public var component(default, null):Component;
    public var target(default, null):Dynamic;
    public var field(default, null):String;
    public var toComponent:Null<Dynamic->Dynamic>;
    public var toModel:Null<Dynamic->Dynamic>;
    public var onModelChanged:Null<Dynamic->Void> = null;
    public var active(default, null):Bool = true;

    private var _handler:UIEvent->Void;
    private var _updating:Bool = false;

    public function new(component:Component, target:Dynamic, field:String, ?toComponent:Dynamic->Dynamic, ?toModel:Dynamic->Dynamic) {
        this.component = component;
        this.target = target;
        this.field = field;
        this.toComponent = toComponent;
        this.toModel = toModel;
        _handler = function(_) {
            push();
        };
        component.registerEvent(UIEvent.CHANGE, _handler);
        refresh();
    }

    public static function bind(component:Component, target:Dynamic, field:String, ?toComponent:Dynamic->Dynamic, ?toModel:Dynamic->Dynamic):Binding {
        return new Binding(component, target, field, toComponent, toModel);
    }

    public static function bindAll(root:Component, target:Dynamic, ?prefix:String = ""):Array<Binding> {
        var result:Array<Binding> = [];
        var fields = Reflect.fields(target);
        var cls = Type.getClass(target);
        if (cls != null) {
            for (name in Type.getInstanceFields(cls)) {
                if (fields.indexOf(name) < 0) {
                    fields.push(name);
                }
            }
        }
        for (name in fields) {
            var component = root.findComponent(prefix + name, Component, true);
            if (component == null || ComponentState.readValue(component) == null) {
                continue;
            }
            if (Reflect.isFunction(Reflect.getProperty(target, name))) {
                continue;
            }
            result.push(new Binding(component, target, name));
        }
        return result;
    }

    public static function unbindAll(bindings:Array<Binding>) {
        for (binding in bindings) {
            binding.unbind();
        }
    }

    public static function refreshAll(bindings:Array<Binding>) {
        for (binding in bindings) {
            binding.refresh();
        }
    }

    public function refresh() {
        if (!active || _updating) {
            return;
        }
        _updating = true;
        try {
            var value:Dynamic = Reflect.getProperty(target, field);
            if (toComponent != null) {
                value = toComponent(value);
            }
            ComponentState.writeValue(component, value);
        } catch (e:Dynamic) {
        }
        _updating = false;
    }

    public function push() {
        if (!active || _updating) {
            return;
        }
        _updating = true;
        try {
            var value:Dynamic = ComponentState.readValue(component);
            if (toModel != null) {
                value = toModel(value);
            } else {
                value = coerce(Reflect.getProperty(target, field), value);
            }
            Reflect.setProperty(target, field, value);
            if (onModelChanged != null) {
                onModelChanged(value);
            }
        } catch (e:Dynamic) {
        }
        _updating = false;
    }

    public function unbind() {
        if (!active) {
            return;
        }
        active = false;
        component.unregisterEvent(UIEvent.CHANGE, _handler);
    }

    private static function coerce(current:Dynamic, value:Dynamic):Dynamic {
        if (current == null || value == null) {
            return value;
        }
        if ((current is Int) && !(value is Int)) {
            var parsed = Std.parseInt(Std.string(value));
            if (parsed == null) {
                var f = Std.parseFloat(Std.string(value));
                return Math.isNaN(f) ? current : Std.int(f);
            }
            return parsed;
        }
        if ((current is Float) && !(value is Float) && !(value is Int)) {
            var f = Std.parseFloat(Std.string(value));
            return Math.isNaN(f) ? current : f;
        }
        if ((current is Bool) && !(value is Bool)) {
            var t = Std.string(value).toLowerCase();
            return t == "true" || t == "1";
        }
        if ((current is String) && !(value is String)) {
            return Std.string(value);
        }
        return value;
    }
}
