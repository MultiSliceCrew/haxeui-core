package haxe.ui.util;

typedef UndoEntry = {
    var label:String;
    var undo:Void->Void;
    var redo:Void->Void;
    var group:Null<String>;
    var time:Float;
}

class UndoStack {
    public var limit:Int;
    public var mergeTime:Float = 0.6;
    public var onChange:Void->Void = null;

    private var _undo:Array<UndoEntry> = [];
    private var _redo:Array<UndoEntry> = [];
    private var _busy:Bool = false;
    private var _savedLength:Int = 0;
    private var _transaction:Array<UndoEntry> = null;
    private var _transactionLabel:String = null;

    public function new(limit:Int = 100) {
        this.limit = limit;
    }

    public var canUndo(get, never):Bool;
    private function get_canUndo():Bool {
        return _undo.length > 0;
    }

    public var canRedo(get, never):Bool;
    private function get_canRedo():Bool {
        return _redo.length > 0;
    }

    public var undoLabel(get, never):String;
    private function get_undoLabel():String {
        return _undo.length > 0 ? _undo[_undo.length - 1].label : null;
    }

    public var redoLabel(get, never):String;
    private function get_redoLabel():String {
        return _redo.length > 0 ? _redo[_redo.length - 1].label : null;
    }

    public var undoCount(get, never):Int;
    private function get_undoCount():Int {
        return _undo.length;
    }

    public var redoCount(get, never):Int;
    private function get_redoCount():Int {
        return _redo.length;
    }

    public var dirty(get, never):Bool;
    private function get_dirty():Bool {
        return _undo.length != _savedLength;
    }

    public var busy(get, never):Bool;
    private function get_busy():Bool {
        return _busy;
    }

    public function record(label:String, undo:Void->Void, redo:Void->Void, group:String = null):Void {
        if (_busy) {
            return;
        }
        var now = haxe.Timer.stamp();
        var entry:UndoEntry = {label: label, undo: undo, redo: redo, group: group, time: now};
        if (_transaction != null) {
            _transaction.push(entry);
            return;
        }
        if (_redo.length > 0) {
            _redo = [];
        }
        if (_savedLength > _undo.length) {
            _savedLength = -1;
        }
        var last = _undo.length > 0 ? _undo[_undo.length - 1] : null;
        if (group != null && last != null && last.group == group && now - last.time <= mergeTime && _undo.length != _savedLength) {
            last.redo = redo;
            last.time = now;
            changed();
            return;
        }
        _undo.push(entry);
        while (limit > 0 && _undo.length > limit) {
            _undo.shift();
            _savedLength--;
        }
        changed();
    }

    public function execute(label:String, redo:Void->Void, undo:Void->Void, group:String = null):Void {
        run(redo);
        record(label, undo, redo, group);
    }

    public function setValue<T>(label:String, getter:Void->T, setter:T->Void, value:T, group:String = null):Void {
        var before = getter();
        if (before == value) {
            return;
        }
        execute(label, function() setter(value), function() setter(before), group);
    }

    public function begin(label:String):Void {
        if (_transaction != null) {
            return;
        }
        _transaction = [];
        _transactionLabel = label;
    }

    public function end():Void {
        if (_transaction == null) {
            return;
        }
        var entries = _transaction;
        var label = _transactionLabel;
        _transaction = null;
        _transactionLabel = null;
        if (entries.length == 0) {
            return;
        }
        if (entries.length == 1) {
            record(label, entries[0].undo, entries[0].redo);
            return;
        }
        record(label, function() {
            var i = entries.length - 1;
            while (i >= 0) {
                entries[i].undo();
                i--;
            }
        }, function() {
            for (entry in entries) {
                entry.redo();
            }
        });
    }

    public function undo():Bool {
        if (_undo.length == 0) {
            return false;
        }
        var entry = _undo.pop();
        run(entry.undo);
        entry.group = null;
        _redo.push(entry);
        changed();
        return true;
    }

    public function redo():Bool {
        if (_redo.length == 0) {
            return false;
        }
        var entry = _redo.pop();
        run(entry.redo);
        _undo.push(entry);
        changed();
        return true;
    }

    public function markSaved():Void {
        _savedLength = _undo.length;
        changed();
    }

    public function clear():Void {
        _undo = [];
        _redo = [];
        _savedLength = 0;
        _transaction = null;
        changed();
    }

    private function run(fn:Void->Void):Void {
        _busy = true;
        try {
            fn();
        } catch (e:Dynamic) {
            _busy = false;
            throw e;
        }
        _busy = false;
    }

    private function changed():Void {
        if (onChange != null) {
            onChange();
        }
    }
}
