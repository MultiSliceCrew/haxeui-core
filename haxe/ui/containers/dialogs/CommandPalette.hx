package haxe.ui.containers.dialogs;

import haxe.ui.components.Label;
import haxe.ui.components.TextField;
import haxe.ui.containers.ListView;
import haxe.ui.containers.VBox;
import haxe.ui.containers.dialogs.Dialog.DialogButton;
import haxe.ui.data.ArrayDataSource;
import haxe.ui.events.KeyboardEvent;
import haxe.ui.events.MouseEvent;
import haxe.ui.events.UIEvent;
import haxe.ui.util.FuzzyMatch;
import haxe.ui.util.Shortcuts;

typedef PaletteCommand = {
    var label:String;
    var action:Void->Void;
    @:optional var shortcut:String;
    @:optional var category:String;
    @:optional var enabled:Void->Bool;
}

class CommandPalette {
    public static var commands(default, null):Array<PaletteCommand> = [];
    public static var recent(default, null):Array<String> = [];
    public static var maxResults:Int = 50;
    public static var maxRecent:Int = 8;
    public static var current(default, null):Dialog = null;

    public static function register(label:String, action:Void->Void, shortcut:String = null, category:String = null, enabled:Void->Bool = null):PaletteCommand {
        unregister(label, category);
        var command:PaletteCommand = {label: label, action: action, shortcut: shortcut, category: category, enabled: enabled};
        commands.push(command);
        return command;
    }

    public static function unregister(label:String, category:String = null):Bool {
        for (command in commands) {
            if (command.label == label && command.category == category) {
                commands.remove(command);
                return true;
            }
        }
        return false;
    }

    public static function clear(category:String = null):Void {
        if (category == null) {
            commands = [];
            return;
        }
        commands = commands.filter(command -> command.category != category);
    }

    public static function fullName(command:PaletteCommand):String {
        return command.category == null || command.category.length == 0 ? command.label : command.category + ": " + command.label;
    }

    public static function search(query:String):Array<PaletteCommand> {
        var available = commands.filter(command -> command.enabled == null || command.enabled());
        if (query == null || query.length == 0) {
            var ordered:Array<PaletteCommand> = [];
            for (name in recent) {
                for (command in available) {
                    if (fullName(command) == name && ordered.indexOf(command) < 0) {
                        ordered.push(command);
                    }
                }
            }
            for (command in available) {
                if (ordered.indexOf(command) < 0) {
                    ordered.push(command);
                }
            }
            return ordered.slice(0, maxResults);
        }
        return [for (result in FuzzyMatch.filter(query, available, fullName, maxResults)) result.item];
    }

    public static function run(command:PaletteCommand):Void {
        if (command == null || (command.enabled != null && !command.enabled())) {
            return;
        }
        var name = fullName(command);
        recent.remove(name);
        recent.unshift(name);
        if (recent.length > maxRecent) {
            recent.resize(maxRecent);
        }
        command.action();
    }

    public static function show(title:String = "Commands", placeholder:String = "Type a command"):Dialog {
        if (current != null) {
            current.hideDialog(DialogButton.CANCEL);
        }
        var box = new VBox();
        box.width = 420;
        var input = new TextField();
        input.percentWidth = 100;
        input.placeholder = placeholder;
        box.addComponent(input);
        var list = new ListView();
        list.percentWidth = 100;
        list.height = 260;
        box.addComponent(list);
        var hint = new Label();
        hint.percentWidth = 100;
        hint.text = "Enter runs the selected command, Esc closes";
        box.addComponent(hint);

        var results:Array<PaletteCommand> = [];
        var dialog:Dialog = null;

        var refresh = function() {
            results = search(input.text);
            var data = new ArrayDataSource<Dynamic>();
            for (command in results) {
                var text = fullName(command);
                if (command.shortcut != null && command.shortcut.length > 0) {
                    text += "    " + Shortcuts.format(command.shortcut);
                }
                data.add({text: text});
            }
            list.dataSource = data;
            list.selectedIndex = results.length > 0 ? 0 : -1;
        };

        var runSelected = function() {
            var index = list.selectedIndex;
            if (index < 0 || index >= results.length) {
                return;
            }
            var command = results[index];
            dialog.hideDialog(DialogButton.CANCEL);
            run(command);
        };

        input.registerEvent(UIEvent.CHANGE, function(_) refresh());
        input.registerEvent(KeyboardEvent.KEY_DOWN, function(event:KeyboardEvent) {
            switch (event.keyCode) {
                case 13:
                    runSelected();
                case 27:
                    dialog.hideDialog(DialogButton.CANCEL);
                case 38:
                    if (results.length > 0) {
                        list.selectedIndex = list.selectedIndex <= 0 ? results.length - 1 : list.selectedIndex - 1;
                    }
                case 40:
                    if (results.length > 0) {
                        list.selectedIndex = list.selectedIndex >= results.length - 1 ? 0 : list.selectedIndex + 1;
                    }
                case _:
            }
        });
        list.registerEvent(MouseEvent.CLICK, function(_) runSelected());

        refresh();
        dialog = Dialogs.dialog(box, title, null, true, function(_) {
            if (current == dialog) {
                current = null;
            }
        });
        dialog.closable = true;
        current = dialog;
        haxe.ui.Toolkit.callLater(function() {
            input.focus = true;
        });
        return dialog;
    }

    public static function bind(shortcuts:Shortcuts, shortcut:String = "Ctrl+Shift+P"):Void {
        shortcuts.add(shortcut, function() show(), null, true);
    }
}
