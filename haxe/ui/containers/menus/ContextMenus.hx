package haxe.ui.containers.menus;

import haxe.ui.containers.menus.Menu.MenuEvents;
import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MenuEvent;
import haxe.ui.events.MouseEvent;
import haxe.ui.util.LongPress;

typedef ContextMenuItem = {
    @:optional var id:String;
    @:optional var text:String;
    @:optional var icon:String;
    @:optional var shortcut:String;
    @:optional var disabled:Bool;
    @:optional var checked:Null<Bool>;
    @:optional var separator:Bool;
    @:optional var children:Array<ContextMenuItem>;
    @:optional var action:Void->Void;
}

@:access(haxe.ui.core.Component)
class ContextMenus {
    public static var current(default, null):Menu = null;
    public static var useLongPress:Bool = true;
    public static var styleNames:String = null;

    private static var _actions:Map<MenuItem, ContextMenuItem> = new Map();
    private static var _onSelect:ContextMenuItem->Void = null;
    private static var _attached:Map<Component, Array<Dynamic>> = new Map();
    private static var _listening:Bool = false;

    public static function separator():ContextMenuItem {
        return {separator: true};
    }

    public static function item(text:String, action:Void->Void = null, shortcut:String = null, disabled:Bool = false):ContextMenuItem {
        return {text: text, action: action, shortcut: shortcut, disabled: disabled};
    }

    public static function show(items:Array<ContextMenuItem>, screenX:Float, screenY:Float, onSelect:ContextMenuItem->Void = null):Menu {
        close();
        if (items == null || items.length == 0) {
            return null;
        }
        var menu = new Menu();
        menu.addClass("context-menu");
        if (styleNames != null) {
            menu.styleNames = styleNames;
        }
        fill(menu, items);
        _onSelect = onSelect;
        menu.registerEvent(MenuEvent.MENU_SELECTED, onMenuSelected);
        menu.handleVisibility(false);
        Screen.instance.addComponent(menu);
        menu.validateNow();
        var left = screenX;
        var top = screenY;
        if (left + menu.actualComponentWidth > Screen.instance.width) {
            left = Math.max(0, screenX - menu.actualComponentWidth);
        }
        if (top + menu.actualComponentHeight > Screen.instance.height) {
            top = Math.max(0, Screen.instance.height - menu.actualComponentHeight);
        }
        menu.left = left;
        menu.top = top;
        current = menu;
        Toolkit.callLater(function() {
            if (current == menu) {
                menu.handleVisibility(true);
                listen();
            }
        });
        return menu;
    }

    public static function showAt(component:Component, items:Array<ContextMenuItem>, onSelect:ContextMenuItem->Void = null):Menu {
        return show(items, component.screenLeft, component.screenTop + component.actualComponentHeight, onSelect);
    }

    public static function close():Void {
        var menu = current;
        current = null;
        _onSelect = null;
        _actions.clear();
        unlisten();
        if (menu != null) {
            menu.unregisterEvent(MenuEvent.MENU_SELECTED, onMenuSelected);
            var events = @:privateAccess menu._internalEvents;
            if ((events is MenuEvents)) {
                @:privateAccess cast(events, MenuEvents).hideCurrentSubMenu();
            }
            Screen.instance.removeComponent(menu);
        }
    }

    public static var isOpen(get, never):Bool;
    private static function get_isOpen():Bool {
        return current != null;
    }

    public static function attach(target:Component, build:MouseEvent->Array<ContextMenuItem>, onSelect:ContextMenuItem->Void = null):Void {
        detach(target);
        var open = function(event:MouseEvent) {
            var items = build(event);
            if (items == null || items.length == 0) {
                return;
            }
            show(items, event.screenX, event.screenY, onSelect);
        };
        var rightClick = function(event:MouseEvent) {
            open(event);
        };
        target.registerEvent(MouseEvent.RIGHT_MOUSE_DOWN, rightClick);
        if (useLongPress) {
            LongPress.attach(target, open);
        }
        _attached.set(target, [rightClick]);
    }

    public static function detach(target:Component):Bool {
        var stored = _attached.get(target);
        if (stored == null) {
            return false;
        }
        target.unregisterEvent(MouseEvent.RIGHT_MOUSE_DOWN, stored[0]);
        LongPress.detach(target);
        _attached.remove(target);
        return true;
    }

    private static function fill(menu:Menu, items:Array<ContextMenuItem>) {
        for (entry in items) {
            if (entry == null) {
                continue;
            }
            if (entry.separator == true) {
                menu.addComponent(new MenuSeparator());
                continue;
            }
            if (entry.children != null && entry.children.length > 0) {
                var sub = new Menu();
                sub.text = entry.text;
                if (entry.icon != null) {
                    sub.icon = entry.icon;
                }
                if (entry.id != null) {
                    sub.id = entry.id;
                }
                sub.disabled = entry.disabled == true;
                fill(sub, entry.children);
                menu.addComponent(sub);
                continue;
            }
            var menuItem:MenuItem;
            if (entry.checked != null) {
                var check = new MenuCheckBox();
                check.selected = entry.checked;
                menuItem = check;
            } else {
                menuItem = new MenuItem();
                if (entry.icon != null) {
                    menuItem.icon = entry.icon;
                }
            }
            menuItem.text = entry.text;
            if (entry.id != null) {
                menuItem.id = entry.id;
            }
            if (entry.shortcut != null) {
                menuItem.shortcutText = entry.shortcut;
            }
            menuItem.disabled = entry.disabled == true;
            _actions.set(menuItem, entry);
            menu.addComponent(menuItem);
        }
    }

    private static function onMenuSelected(event:MenuEvent) {
        var entry = event.menuItem == null ? null : _actions.get(event.menuItem);
        var select = _onSelect;
        close();
        if (entry == null) {
            return;
        }
        if (entry.checked != null) {
            entry.checked = !entry.checked;
        }
        if (entry.action != null) {
            entry.action();
        }
        if (select != null) {
            select(entry);
        }
    }

    private static function listen() {
        if (_listening) {
            return;
        }
        _listening = true;
        Screen.instance.registerEvent(MouseEvent.MOUSE_DOWN, onScreenDown);
        Screen.instance.registerEvent(MouseEvent.RIGHT_MOUSE_DOWN, onScreenDown);
    }

    private static function unlisten() {
        if (!_listening) {
            return;
        }
        _listening = false;
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_DOWN, onScreenDown);
        Screen.instance.unregisterEvent(MouseEvent.RIGHT_MOUSE_DOWN, onScreenDown);
    }

    private static function onScreenDown(event:MouseEvent) {
        if (current == null) {
            unlisten();
            return;
        }
        var under = Screen.instance.findComponentsUnderPoint(event.screenX, event.screenY);
        for (component in under) {
            var parent = component;
            while (parent != null) {
                if ((parent is Menu) || (parent is MenuItem)) {
                    return;
                }
                parent = parent.parentComponent;
            }
        }
        close();
    }
}
