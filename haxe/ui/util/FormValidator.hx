package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.events.UIEvent;

typedef ValidationRule = Dynamic->Component->Null<String>;

private typedef ValidatorEntry = {
    component:Component,
    rules:Array<ValidationRule>,
    handler:UIEvent->Void,
    previousTooltip:Dynamic,
    error:Null<String>
}

class FormValidator {
    public var invalidStyleName:String = "invalid";
    public var showTooltips:Bool = true;
    public var validateOnChange:Bool = true;
    public var onValidate:Null<Bool->Void> = null;
    public var onComponentValidate:Null<Component->Null<String>->Void> = null;

    private var _entries:Array<ValidatorEntry> = [];

    public function new() {
    }

    public function add(component:Component, rules:Array<ValidationRule>):FormValidator {
        if (component == null) {
            return this;
        }
        var existing = find(component);
        if (existing != null) {
            for (rule in rules) {
                existing.rules.push(rule);
            }
            return this;
        }
        var entry:ValidatorEntry = {component: component, rules: rules.copy(), handler: null, previousTooltip: component.tooltip, error: null};
        entry.handler = function(_) {
            if (validateOnChange) {
                check(entry);
                notify();
            }
        };
        component.registerEvent(UIEvent.CHANGE, entry.handler);
        _entries.push(entry);
        return this;
    }

    public function remove(component:Component):Bool {
        var entry = find(component);
        if (entry == null) {
            return false;
        }
        detach(entry);
        _entries.remove(entry);
        return true;
    }

    public function validate():Bool {
        for (entry in _entries) {
            check(entry);
        }
        return notify();
    }

    public function validateComponent(component:Component):Null<String> {
        var entry = find(component);
        if (entry == null) {
            return null;
        }
        check(entry);
        return entry.error;
    }

    public var valid(get, never):Bool;
    private function get_valid():Bool {
        for (entry in _entries) {
            if (evaluate(entry) != null) {
                return false;
            }
        }
        return true;
    }

    public function errors():Array<{component:Component, message:String}> {
        return [for (entry in _entries) if (entry.error != null) {component: entry.component, message: entry.error}];
    }

    public function firstInvalid():Null<Component> {
        for (entry in _entries) {
            if (entry.error != null) {
                return entry.component;
            }
        }
        return null;
    }

    public function reset() {
        for (entry in _entries) {
            entry.error = null;
            applyState(entry);
        }
    }

    public function destroy() {
        for (entry in _entries) {
            detach(entry);
        }
        _entries = [];
    }

    private function find(component:Component):Null<ValidatorEntry> {
        for (entry in _entries) {
            if (entry.component == component) {
                return entry;
            }
        }
        return null;
    }

    private function detach(entry:ValidatorEntry) {
        entry.component.unregisterEvent(UIEvent.CHANGE, entry.handler);
        entry.error = null;
        applyState(entry);
    }

    private function evaluate(entry:ValidatorEntry):Null<String> {
        var value = ComponentState.readValue(entry.component);
        for (rule in entry.rules) {
            var message = rule(value, entry.component);
            if (message != null) {
                return message;
            }
        }
        return null;
    }

    private function check(entry:ValidatorEntry) {
        entry.error = evaluate(entry);
        applyState(entry);
        if (onComponentValidate != null) {
            onComponentValidate(entry.component, entry.error);
        }
    }

    private function applyState(entry:ValidatorEntry) {
        var component = entry.component;
        if (entry.error != null) {
            component.addClass(invalidStyleName);
            if (showTooltips) {
                component.tooltip = entry.error;
            }
        } else {
            component.removeClass(invalidStyleName);
            if (showTooltips) {
                component.tooltip = entry.previousTooltip;
            }
        }
    }

    private function notify():Bool {
        var ok = true;
        for (entry in _entries) {
            if (entry.error != null) {
                ok = false;
                break;
            }
        }
        if (onValidate != null) {
            onValidate(ok);
        }
        return ok;
    }

    private static inline function text(value:Dynamic):String {
        return value == null ? "" : Std.string(value);
    }

    public static function required(message:String = "This field is required"):ValidationRule {
        return function(value:Dynamic, _) {
            if (value == null || value == false) {
                return message;
            }
            if ((value is Int) && (value : Int) < 0) {
                return message;
            }
            return StringTools.trim(text(value)).length == 0 ? message : null;
        };
    }

    public static function minLength(length:Int, ?message:String):ValidationRule {
        return function(value:Dynamic, _) {
            return text(value).length < length ? (message != null ? message : 'Use at least $length characters') : null;
        };
    }

    public static function maxLength(length:Int, ?message:String):ValidationRule {
        return function(value:Dynamic, _) {
            return text(value).length > length ? (message != null ? message : 'Use at most $length characters') : null;
        };
    }

    public static function pattern(regex:EReg, message:String = "Invalid format"):ValidationRule {
        return function(value:Dynamic, _) {
            var t = text(value);
            return t.length > 0 && !regex.match(t) ? message : null;
        };
    }

    public static function email(message:String = "Invalid email address"):ValidationRule {
        return pattern(~/^[^\s@]+@[^\s@]+\.[^\s@]+$/, message);
    }

    public static function number(message:String = "Must be a number"):ValidationRule {
        return function(value:Dynamic, _) {
            if ((value is Float) || (value is Int)) {
                return null;
            }
            var t = StringTools.trim(text(value));
            return t.length > 0 && Math.isNaN(Std.parseFloat(t)) ? message : null;
        };
    }

    public static function integer(message:String = "Must be a whole number"):ValidationRule {
        return pattern(~/^-?\d+$/, message);
    }

    public static function range(min:Float, max:Float, ?message:String):ValidationRule {
        return function(value:Dynamic, _) {
            var t = StringTools.trim(text(value));
            if (t.length == 0) {
                return null;
            }
            var n = Std.parseFloat(t);
            if (Math.isNaN(n)) {
                return null;
            }
            return n < min || n > max ? (message != null ? message : 'Must be between $min and $max') : null;
        };
    }

    public static function matches(other:Component, message:String = "Values do not match"):ValidationRule {
        return function(value:Dynamic, _) {
            return text(value) != text(ComponentState.readValue(other)) ? message : null;
        };
    }

    public static function oneOf(values:Array<String>, message:String = "Invalid value"):ValidationRule {
        return function(value:Dynamic, _) {
            var t = text(value);
            return t.length > 0 && values.indexOf(t) < 0 ? message : null;
        };
    }

    public static function custom(check:Dynamic->Bool, message:String):ValidationRule {
        return function(value:Dynamic, _) {
            return check(value) ? null : message;
        };
    }
}
