package haxe.ui.util;

import haxe.ui.components.CheckBox;
import haxe.ui.components.DropDown;
import haxe.ui.components.NumberStepper;
import haxe.ui.components.OptionBox;
import haxe.ui.components.Slider;
import haxe.ui.components.Stepper;
import haxe.ui.components.Switch;
import haxe.ui.components.TextArea;
import haxe.ui.components.TextField;
import haxe.ui.containers.Frame;
import haxe.ui.containers.ScrollView;
import haxe.ui.containers.TabView;
import haxe.ui.core.Component;
import haxe.ui.events.UIEvent;

class ComponentState {
    public static var includeScroll:Bool = true;
    public static var includeText:Bool = true;
    public static var ignoreClass:String = "no-state";

    private static var _tracked:Map<Component, {list:Array<Component>, handler:UIEvent->Void}> = new Map();

    public static function keyOf(component:Component, root:Component):String {
        var parts:Array<String> = [];
        var current = component;
        while (current != null && current != root) {
            if (current.id != null && current.id.length > 0) {
                parts.unshift(current.id);
            }
            current = current.parentComponent;
        }
        return parts.join("/");
    }

    public static function readValue(component:Component):Dynamic {
        if ((component is CheckBox)) {
            return cast(component, CheckBox).selected;
        }
        if ((component is OptionBox)) {
            return cast(component, OptionBox).selected;
        }
        if ((component is Switch)) {
            return cast(component, Switch).selected;
        }
        if ((component is Slider)) {
            return cast(component, Slider).pos;
        }
        if ((component is NumberStepper)) {
            return cast(component, NumberStepper).pos;
        }
        if ((component is Stepper)) {
            return cast(component, Stepper).pos;
        }
        if ((component is DropDown)) {
            return cast(component, DropDown).selectedIndex;
        }
        if ((component is TabView)) {
            return cast(component, TabView).pageIndex;
        }
        if ((component is Frame)) {
            return cast(component, Frame).collapsed;
        }
        if (includeText && (component is TextField)) {
            return cast(component, TextField).text;
        }
        if (includeText && (component is TextArea)) {
            return cast(component, TextArea).text;
        }
        if (includeScroll && (component is ScrollView)) {
            var scroll = cast(component, ScrollView);
            return [scroll.hscrollPos, scroll.vscrollPos];
        }
        return null;
    }

    public static function writeValue(component:Component, value:Dynamic):Bool {
        if (value == null) {
            return false;
        }
        try {
            if ((component is CheckBox)) {
                cast(component, CheckBox).selected = value == true;
            } else if ((component is OptionBox)) {
                if (value == true) {
                    cast(component, OptionBox).selected = true;
                }
            } else if ((component is Switch)) {
                cast(component, Switch).selected = value == true;
            } else if ((component is Slider)) {
                cast(component, Slider).pos = Std.parseFloat(Std.string(value));
            } else if ((component is NumberStepper)) {
                cast(component, NumberStepper).pos = Std.parseFloat(Std.string(value));
            } else if ((component is Stepper)) {
                cast(component, Stepper).pos = Std.parseFloat(Std.string(value));
            } else if ((component is DropDown)) {
                var index = Std.parseInt(Std.string(value));
                var dropDown = cast(component, DropDown);
                if (index != null && index >= -1 && (dropDown.dataSource == null || index < dropDown.dataSource.size)) {
                    dropDown.selectedIndex = index;
                }
            } else if ((component is TabView)) {
                var index = Std.parseInt(Std.string(value));
                var tabs = cast(component, TabView);
                if (index != null && index >= 0 && index < tabs.pageCount) {
                    tabs.pageIndex = index;
                }
            } else if ((component is Frame)) {
                cast(component, Frame).collapsed = value == true;
            } else if ((component is TextField)) {
                cast(component, TextField).text = Std.string(value);
            } else if ((component is TextArea)) {
                cast(component, TextArea).text = Std.string(value);
            } else if ((component is ScrollView) && (value is Array)) {
                var pair:Array<Dynamic> = value;
                var scroll = cast(component, ScrollView);
                Toolkit.callLater(function() {
                    scroll.hscrollPos = Std.parseFloat(Std.string(pair[0]));
                    scroll.vscrollPos = Std.parseFloat(Std.string(pair[1]));
                });
            } else {
                return false;
            }
        } catch (e:Dynamic) {
            return false;
        }
        return true;
    }

    public static function stateful(root:Component):Array<Component> {
        var result:Array<Component> = [];
        collect(root, root, result);
        return result;
    }

    private static function collect(component:Component, root:Component, result:Array<Component>) {
        if (component == null || component.hasClass(ignoreClass)) {
            return;
        }
        if (component != root && component.id != null && component.id.length > 0 && readValue(component) != null) {
            result.push(component);
        }
        for (child in component.childComponents) {
            collect(child, root, result);
        }
    }

    public static function capture(root:Component):Dynamic {
        var data:Dynamic = {};
        for (component in stateful(root)) {
            Reflect.setField(data, keyOf(component, root), readValue(component));
        }
        return data;
    }

    public static function restore(root:Component, data:Dynamic):Int {
        if (data == null) {
            return 0;
        }
        var count = 0;
        for (component in stateful(root)) {
            var key = keyOf(component, root);
            if (Reflect.hasField(data, key) && writeValue(component, Reflect.field(data, key))) {
                count++;
            }
        }
        return count;
    }

    public static function toJson(root:Component):String {
        return haxe.Json.stringify(capture(root));
    }

    public static function fromJson(root:Component, json:String):Int {
        if (json == null || json.length == 0) {
            return 0;
        }
        try {
            return restore(root, haxe.Json.parse(json));
        } catch (e:Dynamic) {
            return 0;
        }
    }

    public static function track(root:Component, onChange:Dynamic->Void, delayMs:Int = 300):Void {
        untrack(root);
        var debounce = new Debounce(delayMs, function() {
            onChange(capture(root));
        });
        var handler = function(_:UIEvent) {
            debounce.call();
        };
        var list = stateful(root);
        for (component in list) {
            component.registerEvent(UIEvent.CHANGE, handler);
        }
        _tracked.set(root, {list: list, handler: handler});
    }

    public static function untrack(root:Component):Bool {
        var entry = _tracked.get(root);
        if (entry == null) {
            return false;
        }
        for (component in entry.list) {
            component.unregisterEvent(UIEvent.CHANGE, entry.handler);
        }
        _tracked.remove(root);
        return true;
    }
}
