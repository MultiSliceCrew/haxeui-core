package haxe.ui.util;

import haxe.ui.containers.menus.MenuItem;
import haxe.ui.core.Screen;
import haxe.ui.events.KeyboardEvent;
import haxe.ui.focus.FocusManager;

typedef ShortcutCombo = {
    var keyCode:Int;
    var ctrl:Bool;
    var shift:Bool;
    var alt:Bool;
}

typedef ShortcutBinding = {
    var combo:ShortcutCombo;
    var callback:Void->Void;
    var allowInText:Bool;
    var enabled:Bool;
    @:optional var menuItem:MenuItem;
}

class Shortcuts {
    public static var useMacSymbols:Bool = #if mac true #else false #end;

    private static final NAMED_KEYS:Map<String, Int> = [
        "enter" => 13, "return" => 13, "escape" => 27, "esc" => 27, "space" => 32, "tab" => 9,
        "backspace" => 8, "delete" => 46, "del" => 46, "insert" => 45, "home" => 36, "end" => 35,
        "pageup" => 33, "pagedown" => 34, "left" => 37, "up" => 38, "right" => 39, "down" => 40,
        "←" => 37, "↑" => 38, "→" => 39, "↓" => 40, "plus" => 187, "=" => 187, "minus" => 189, "-" => 189,
        "," => 188, "." => 190, "/" => 191, ";" => 186, "[" => 219, "]" => 221, "\\" => 220, "'" => 222, "`" => 192
    ];

    public static function parse(text:String):Null<ShortcutCombo> {
        if (text == null) {
            return null;
        }
        var combo:ShortcutCombo = {keyCode: -1, ctrl: false, shift: false, alt: false};
        var parts = text.split("+");
        if (StringTools.endsWith(text, "++")) {
            parts = text.substr(0, text.length - 2).split("+");
            parts.push("plus");
        }
        for (raw in parts) {
            var part = StringTools.trim(raw).toLowerCase();
            switch (part) {
                case "ctrl" | "control" | "cmd" | "command" | "meta" | "⌘" | "^":
                    combo.ctrl = true;
                case "shift" | "⇧":
                    combo.shift = true;
                case "alt" | "option" | "opt" | "⌥":
                    combo.alt = true;
                case "":
                default:
                    combo.keyCode = keyCodeOf(part);
            }
        }
        return combo.keyCode < 0 ? null : combo;
    }

    public static function keyCodeOf(name:String):Int {
        var lower = name.toLowerCase();
        if (NAMED_KEYS.exists(lower)) {
            return NAMED_KEYS.get(lower);
        }
        if (lower.length > 1 && lower.charAt(0) == "f") {
            var n = Std.parseInt(lower.substr(1));
            if (n != null && n >= 1 && n <= 12) {
                return 111 + n;
            }
        }
        if (lower.length == 1) {
            var c = lower.toUpperCase().charCodeAt(0);
            if ((c >= "A".code && c <= "Z".code) || (c >= "0".code && c <= "9".code)) {
                return c;
            }
        }
        return -1;
    }

    public static function keyName(keyCode:Int):String {
        for (name => code in NAMED_KEYS) {
            if (code == keyCode && name.length > 1 && name != "return" && name != "esc" && name != "del" && name != "plus" && name != "minus") {
                return name.charAt(0).toUpperCase() + name.substr(1);
            }
        }
        if (keyCode >= 112 && keyCode <= 123) {
            return "F" + (keyCode - 111);
        }
        if (keyCode == 187) {
            return "+";
        }
        if (keyCode == 189) {
            return "-";
        }
        return String.fromCharCode(keyCode);
    }

    public static function format(text:String):String {
        var combo = parse(text);
        if (combo == null) {
            return text;
        }
        return formatCombo(combo);
    }

    public static function formatCombo(combo:ShortcutCombo):String {
        var key = keyName(combo.keyCode);
        if (useMacSymbols) {
            return (combo.ctrl ? "⌘" : "") + (combo.alt ? "⌥" : "") + (combo.shift ? "⇧" : "") + key;
        }
        var parts:Array<String> = [];
        if (combo.ctrl) {
            parts.push("Ctrl");
        }
        if (combo.shift) {
            parts.push("Shift");
        }
        if (combo.alt) {
            parts.push("Alt");
        }
        parts.push(key);
        return parts.join("+");
    }

    public static function matches(combo:ShortcutCombo, keyCode:Int, ctrl:Bool, shift:Bool, alt:Bool):Bool {
        return combo.keyCode == keyCode && combo.ctrl == ctrl && combo.shift == shift && combo.alt == alt;
    }

    public var enabled:Bool = true;
    public var listening(default, null):Bool = false;

    private var _bindings:Array<ShortcutBinding> = [];

    public function new() {
    }

    public function add(shortcut:String, callback:Void->Void, menuItem:MenuItem = null, allowInText:Bool = false):Shortcuts {
        var combo = parse(shortcut);
        if (combo == null) {
            return this;
        }
        var binding:ShortcutBinding = {combo: combo, callback: callback, allowInText: allowInText, enabled: true};
        if (menuItem != null) {
            binding.menuItem = menuItem;
            menuItem.shortcutText = formatCombo(combo);
        }
        _bindings.push(binding);
        return this;
    }

    public function remove(shortcut:String):Void {
        var combo = parse(shortcut);
        if (combo == null) {
            return;
        }
        _bindings = _bindings.filter(b -> !sameCombo(b.combo, combo));
    }

    public function setEnabled(shortcut:String, value:Bool):Void {
        var combo = parse(shortcut);
        if (combo == null) {
            return;
        }
        for (b in _bindings) {
            if (sameCombo(b.combo, combo)) {
                b.enabled = value;
            }
        }
    }

    public function clear():Void {
        _bindings = [];
    }

    public function list():Array<String> {
        return [for (b in _bindings) formatCombo(b.combo)];
    }

    public function handleKey(keyCode:Int, ctrl:Bool, shift:Bool, alt:Bool):Bool {
        if (!enabled) {
            return false;
        }
        var typing = isTyping();
        for (b in _bindings) {
            if (!b.enabled || (typing && !b.allowInText)) {
                continue;
            }
            if (b.menuItem != null && b.menuItem.disabled) {
                continue;
            }
            if (matches(b.combo, keyCode, ctrl, shift, alt)) {
                b.callback();
                return true;
            }
        }
        return false;
    }

    public function trigger(shortcut:String):Bool {
        var combo = parse(shortcut);
        if (combo == null || !enabled) {
            return false;
        }
        for (b in _bindings) {
            if (!b.enabled || (b.menuItem != null && b.menuItem.disabled)) {
                continue;
            }
            if (matches(b.combo, combo.keyCode, combo.ctrl, combo.shift, combo.alt)) {
                b.callback();
                return true;
            }
        }
        return false;
    }

    public function handle(event:KeyboardEvent):Bool {
        return handleKey(event.keyCode, event.ctrlKey, event.shiftKey, event.altKey);
    }

    public function listen():Void {
        if (listening) {
            return;
        }
        listening = true;
        Screen.instance.registerEvent(KeyboardEvent.KEY_DOWN, onKeyDown);
    }

    public function unlisten():Void {
        if (!listening) {
            return;
        }
        listening = false;
        Screen.instance.unregisterEvent(KeyboardEvent.KEY_DOWN, onKeyDown);
    }

    public static function isTyping():Bool {
        var focus = FocusManager.instance.focus;
        return focus != null && (Std.isOfType(focus, haxe.ui.components.TextField) || Std.isOfType(focus, haxe.ui.components.TextArea));
    }

    private function onKeyDown(event:KeyboardEvent):Void {
        handle(event);
    }

    private static function sameCombo(a:ShortcutCombo, b:ShortcutCombo):Bool {
        return a.keyCode == b.keyCode && a.ctrl == b.ctrl && a.shift == b.shift && a.alt == b.alt;
    }
}
