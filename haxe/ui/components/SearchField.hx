package haxe.ui.components;

import haxe.ui.core.Component;
import haxe.ui.core.IDataComponent;
import haxe.ui.events.KeyboardEvent;
import haxe.ui.events.MouseEvent;
import haxe.ui.events.SearchEvent;
import haxe.ui.events.UIEvent;
import haxe.ui.util.Debounce;

class SearchField extends TextField {
    private static inline var ICON_SEARCH:String = "haxeui-core/styles/shared/search.png";
    private static inline var ICON_CLEAR:String = "haxeui-core/styles/shared/close-button-blue.png";
    private static inline var KEY_ENTER:Int = 13;
    private static inline var KEY_ESCAPE:Int = 27;

    @:clonable public var searchDelay:Int = 200;

    @:clonable public var searchTarget:String = null;

    @:clonable public var searchFields:String = null;

    @:event(SearchEvent.SEARCH) public var onSearch:SearchEvent->Void;

    private var _debounce:Debounce = null;
    private var _lastQuery:String = "";

    public function new() {
        super();
        icon = ICON_SEARCH;
        registerEvent(UIEvent.CHANGE, onQueryChange);
        registerEvent(MouseEvent.CLICK, onFieldClick);
        registerEvent(KeyboardEvent.KEY_DOWN, onFieldKeyDown);
    }

    public var query(get, set):String;
    private function get_query():String {
        return text == null ? "" : StringTools.trim(text);
    }
    private function set_query(value:String):String {
        text = value == null ? "" : value;
        searchNow();
        return value;
    }

    public function clearSearch() {
        query = "";
    }

    public function searchNow() {
        if (_debounce != null) {
            _debounce.cancel();
        }
        updateIcon();
        if (query == _lastQuery) {
            return;
        }
        _lastQuery = query;
        var event = new SearchEvent(SearchEvent.SEARCH);
        event.query = query;
        dispatch(event);
        if (event.canceled == false) {
            filterTarget();
        }
    }

    public function matches(item:Dynamic):Bool {
        if (query.length == 0) {
            return true;
        }
        var content = textOf(item);
        for (word in query.toLowerCase().split(" ")) {
            if (word.length > 0 && content.indexOf(word) == -1) {
                return false;
            }
        }
        return true;
    }

    private function textOf(item:Dynamic):String {
        if (item == null) {
            return "";
        }
        if ((item is String)) {
            return (item : String).toLowerCase();
        }
        if (Reflect.isObject(item) == false) {
            return Std.string(item).toLowerCase();
        }
        var names = searchFields == null ? Reflect.fields(item) : [for (name in searchFields.split(",")) StringTools.trim(name)];
        var found:Array<String> = [];
        for (name in names) {
            var value:Dynamic = Reflect.getProperty(item, name);
            if ((value is String) || (value is Float)) {
                found.push(Std.string(value));
            } else if (value != null && Reflect.isObject(value) && Reflect.hasField(value, "value")) {
                found.push(Std.string(Reflect.field(value, "value")));
            }
        }
        return found.join("\n").toLowerCase();
    }

    private function filterTarget() {
        if (searchTarget == null) {
            return;
        }
        var root:Component = rootComponent;
        var target:Component = root.id == searchTarget ? root : root.findComponent(searchTarget, null, true);
        if (target == null || !(target is IDataComponent)) {
            return;
        }
        var dataSource = (cast target : IDataComponent).dataSource;
        if (dataSource == null) {
            return;
        }
        if (query.length == 0) {
            dataSource.clearFilter();
        } else {
            dataSource.filter(function(_, item) return matches(item));
        }
    }

    private function updateIcon() {
        var wanted = text == null || text.length == 0 ? ICON_SEARCH : ICON_CLEAR;
        if (icon != wanted) {
            icon = wanted;
        }
    }

    private function onQueryChange(_) {
        updateIcon();
        if (searchDelay <= 0 || query.length == 0) {
            searchNow();
            return;
        }
        if (_debounce == null) {
            _debounce = new Debounce(searchDelay, searchNow);
        }
        _debounce.call();
    }

    private function onFieldClick(event:MouseEvent) {
        if (text == null || text.length == 0) {
            return;
        }
        var image = findComponent("textfield-icon", Image, false);
        if (image != null && image.hitTest(event.screenX, event.screenY)) {
            clearSearch();
        }
    }

    private function onFieldKeyDown(event:KeyboardEvent) {
        if (event.keyCode == KEY_ENTER) {
            searchNow();
        } else if (event.keyCode == KEY_ESCAPE && text != null && text.length > 0) {
            event.cancel();
            clearSearch();
        }
    }

    private override function onDestroy() {
        if (_debounce != null) {
            _debounce.cancel();
        }
        super.onDestroy();
    }
}
