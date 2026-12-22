package haxe.ui.containers;

import haxe.ui.components.Button;
import haxe.ui.components.CheckBox;
import haxe.ui.components.DropDown;
import haxe.ui.components.Label;
import haxe.ui.components.Rule;
import haxe.ui.components.Spacer;
import haxe.ui.containers.menus.ContextMenus;
import haxe.ui.core.Component;
import haxe.ui.events.MouseEvent;
import haxe.ui.events.UIEvent;

class Toolbar extends HBox {
    private var _more:Button;
    private var _overflowed:Array<Component> = [];
    private var _pending:Bool = false;

    public function new() {
        super();
        _more = new Button();
        _more.text = "...";
        _more.addClasses(["toolbar-more", "always-visible"]);
        _more.hidden = true;
        _more.registerEvent(MouseEvent.CLICK, onMoreClick);
        super.addComponent(_more);
        registerEvent(UIEvent.RESIZE, onToolbarResize);
        registerEvent(UIEvent.SHOWN, onToolbarResize);
    }

    public var overflowed(get, never):Array<Component>;
    private function get_overflowed():Array<Component> {
        return _overflowed.copy();
    }

    public override function addComponent(child:Component):Component {
        var result = super.addComponentAt(child, childComponents.indexOf(_more));
        child.registerEvent(UIEvent.RESIZE, onToolbarResize);
        requestUpdate();
        return result;
    }

    public override function removeComponent(child:Component, dispose:Bool = true, invalidate:Bool = true):Component {
        _overflowed.remove(child);
        child.unregisterEvent(UIEvent.RESIZE, onToolbarResize);
        requestUpdate();
        return super.removeComponent(child, dispose, invalidate);
    }

    private function onToolbarResize(_) {
        requestUpdate();
    }

    private function requestUpdate() {
        if (_pending) {
            return;
        }
        _pending = true;
        Toolkit.callLater(function() {
            _pending = false;
            if (_isDisposed == false) {
                updateOverflow();
            }
        });
    }

    public function updateOverflow() {
        var w:Null<Float> = width;
        if (isReady == false || w == null || w <= 0) {
            return;
        }
        var items = [for (child in childComponents) if (child != _more && (child.hidden == false || _overflowed.indexOf(child) != -1)) child];
        var available = layout.innerWidth;
        var spacing = layout.horizontalSpacing;

        var total = 0.0;
        for (child in items) {
            total += sizeOf(child) + spacing;
        }
        total -= spacing;

        var hide:Array<Component> = [];
        if (autoWidth == false && total > available + 0.5) {
            available -= sizeOf(_more) + spacing;
            for (child in items) {
                if (canMove(child) == false) {
                    available -= sizeOf(child) + spacing;
                }
            }
            var full = false;
            for (child in items) {
                if (canMove(child) == false) {
                    continue;
                }
                if (full == false) {
                    available -= sizeOf(child) + spacing;
                    full = available < -spacing - 0.5;
                }
                if (full) {
                    hide.push(child);
                }
            }
            var i = items.length - hide.length;
            while (hide.length > 0 && --i >= 0) {
                var child = items[items.indexOf(hide[0]) - 1];
                if (child == null || canMove(child) == false || !((child is Rule) || (child is Spacer))) {
                    break;
                }
                hide.unshift(child);
            }
        }

        for (child in items) {
            var shouldHide = hide.indexOf(child) != -1;
            if (child.hidden != shouldHide) {
                child.hidden = shouldHide;
            }
        }
        _overflowed = hide;
        var hasMenu = [for (child in hide) if (!(child is Rule) && !(child is Spacer)) child].length > 0;
        if (_more.hidden == hasMenu) {
            _more.hidden = !hasMenu;
        }
    }

    private function sizeOf(child:Component):Float {
        if (child.percentWidth != null) {
            return (child.style != null && child.style.minWidth != null) ? child.style.minWidth : 0;
        }
        var size:Null<Float> = child.componentWidth;
        if ((size == null || size == 0) && child == _more) {
            return 30;
        }
        return size == null ? 0 : size;
    }

    private function canMove(child:Component):Bool {
        if (child.hasClass("always-visible")) {
            return false;
        }
        return (child is Button) || (child is CheckBox) || (child is Label) || (child is Rule) || (child is Spacer);
    }

    private function onMoreClick(_) {
        var items = buildMenu();
        if (items.length > 0) {
            ContextMenus.showAt(_more, items);
        }
    }

    public function buildMenu():Array<ContextMenuItem> {
        var items:Array<ContextMenuItem> = [];
        for (child in _overflowed) {
            if ((child is Rule)) {
                if (items.length > 0 && items[items.length - 1].separator != true) {
                    items.push(ContextMenus.separator());
                }
            } else if ((child is DropDown)) {
                items.push(dropDownItem(cast child));
            } else if ((child is Button)) {
                items.push(buttonItem(cast child));
            } else if ((child is CheckBox)) {
                items.push(checkBoxItem(cast child));
            } else if ((child is Label)) {
                items.push({text: child.text, disabled: true});
            }
        }
        if (items.length > 0 && items[items.length - 1].separator == true) {
            items.pop();
        }
        return items;
    }

    private function nameOf(child:Component):String {
        if (child.text != null && child.text.length > 0) {
            return child.text;
        }
        if (child.tooltip != null && Std.string(child.tooltip).length > 0) {
            return Std.string(child.tooltip);
        }
        return child.id == null ? "" : child.id;
    }

    private function buttonItem(button:Button):ContextMenuItem {
        var item:ContextMenuItem = {
            id: button.id,
            text: nameOf(button),
            disabled: button.disabled,
            action: function() button.dispatch(new MouseEvent(MouseEvent.CLICK))
        };
        if (button.toggle) {
            item.checked = button.selected;
        } else if (button.icon != null && button.icon.isString) {
            item.icon = button.icon.toString();
        }
        return item;
    }

    private function checkBoxItem(checkBox:CheckBox):ContextMenuItem {
        return {
            id: checkBox.id,
            text: nameOf(checkBox),
            disabled: checkBox.disabled,
            checked: checkBox.selected,
            action: function() checkBox.selected = !checkBox.selected
        };
    }

    private function dropDownItem(dropDown:DropDown):ContextMenuItem {
        var children:Array<ContextMenuItem> = [];
        var data = dropDown.dataSource;
        if (data != null) {
            for (i in 0...data.size) {
                var entry:Dynamic = data.get(i);
                var text:Dynamic = (entry is String) || entry == null ? entry : Reflect.getProperty(entry, "text");
                var index = i;
                children.push({
                    text: text == null ? "" : Std.string(text),
                    checked: dropDown.selectedIndex == index,
                    action: function() dropDown.selectedIndex = index
                });
            }
        }
        return {id: dropDown.id, text: nameOf(dropDown), disabled: dropDown.disabled || children.length == 0, children: children};
    }
}
