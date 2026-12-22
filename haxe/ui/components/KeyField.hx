package haxe.ui.components;

import haxe.ui.containers.HBox;
import haxe.ui.core.Screen;
import haxe.ui.events.KeyboardEvent;
import haxe.ui.events.MouseEvent;
import haxe.ui.events.UIEvent;
import haxe.ui.util.Shortcuts;
import haxe.ui.util.Variant;

class KeyField extends HBox {
    private static var _modifierKeys:Array<Int> = [16, 17, 18, 20, 91, 92, 93, 224];

    @:clonable public var allowModifiers:Bool = true;

    @:clonable public var allowEmpty:Bool = true;

    @:clonable public var listeningText:String = "...";

    @:clonable public var emptyText(default, set):String = "-";
    private function set_emptyText(value:String):String {
        emptyText = value;
        updateText();
        return value;
    }

    public var listening(default, null):Bool = false;

    private var _button:Button;

    public function new() {
        super();
        _button = new Button();
        _button.addClass("key-field-button");
        _button.percentWidth = 100;
        _button.registerEvent(MouseEvent.CLICK, onButtonClick);
        addComponent(_button);
        updateText();
    }

    private var _shortcut:String = null;
    @:clonable public var shortcut(get, set):String;
    private function get_shortcut():String {
        return _shortcut;
    }
    private function set_shortcut(value:String):String {
        var combo = Shortcuts.parse(value);
        var next = combo == null ? null : format(combo);
        if (next == _shortcut) {
            return value;
        }
        var previous = _shortcut;
        _shortcut = next;
        updateText();
        var event = new UIEvent(UIEvent.CHANGE);
        event.previousValue = previous;
        event.value = next;
        dispatch(event);
        return value;
    }

    private override function get_value():Dynamic {
        return shortcut;
    }
    private override function set_value(value:Dynamic):Dynamic {
        shortcut = value;
        return value;
    }

    private function format(combo:ShortcutCombo):String {
        var symbols = Shortcuts.useMacSymbols;
        Shortcuts.useMacSymbols = false;
        var result = Shortcuts.formatCombo(allowModifiers ? combo : {keyCode: combo.keyCode, ctrl: false, shift: false, alt: false});
        Shortcuts.useMacSymbols = symbols;
        return result;
    }

    private function updateText() {
        if (_button == null) {
            return;
        }
        if (listening) {
            _button.text = listeningText;
        } else {
            _button.text = _shortcut == null ? emptyText : Shortcuts.format(_shortcut);
        }
    }

    public function startListening() {
        if (listening || disabled) {
            return;
        }
        listening = true;
        _button.addClass("listening");
        updateText();
        Screen.instance.registerEvent(KeyboardEvent.KEY_DOWN, onScreenKeyDown);
        Screen.instance.registerEvent(MouseEvent.MOUSE_DOWN, onScreenMouseDown);
    }

    public function stopListening() {
        if (listening == false) {
            return;
        }
        listening = false;
        _button.removeClass("listening");
        updateText();
        Screen.instance.unregisterEvent(KeyboardEvent.KEY_DOWN, onScreenKeyDown);
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_DOWN, onScreenMouseDown);
    }

    private function onButtonClick(_) {
        if (listening) {
            stopListening();
        } else {
            startListening();
        }
    }

    private function onScreenKeyDown(event:KeyboardEvent) {
        if (_modifierKeys.indexOf(event.keyCode) != -1) {
            return;
        }
        event.cancel();
        var hasModifiers = event.ctrlKey == true || event.shiftKey == true || event.altKey == true;
        if (hasModifiers == false && event.keyCode == 27) {
            stopListening();
            return;
        }
        if (hasModifiers == false && allowEmpty && (event.keyCode == 8 || event.keyCode == 46)) {
            stopListening();
            shortcut = null;
            return;
        }
        var combo:ShortcutCombo = {keyCode: event.keyCode, ctrl: event.ctrlKey == true, shift: event.shiftKey == true, alt: event.altKey == true};
        stopListening();
        shortcut = format(combo);
    }

    private function onScreenMouseDown(event:MouseEvent) {
        if (hitTest(event.screenX, event.screenY) == false) {
            stopListening();
        }
    }

    private override function onDestroy() {
        stopListening();
        super.onDestroy();
    }
}
