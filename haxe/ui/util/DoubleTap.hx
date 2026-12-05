package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.events.MouseEvent;

class DoubleTap {
    public static var defaultTime:Int = 300;
    public static var defaultTolerance:Float = 24;

    private static var _active:Map<Component, DoubleTap> = new Map();

    public var target(default, null):Component;
    public var callback:MouseEvent->Void;
    public var time:Int;
    public var tolerance:Float;

    private var _lastTime:Float = -1;
    private var _lastX:Float = 0;
    private var _lastY:Float = 0;

    public function new(target:Component, callback:MouseEvent->Void, time:Int = -1, tolerance:Float = -1) {
        this.target = target;
        this.callback = callback;
        this.time = time < 0 ? defaultTime : time;
        this.tolerance = tolerance < 0 ? defaultTolerance : tolerance;
        target.registerEvent(MouseEvent.MOUSE_UP, onUp);
    }

    public static function attach(target:Component, callback:MouseEvent->Void, time:Int = -1, tolerance:Float = -1):DoubleTap {
        detach(target);
        var tap = new DoubleTap(target, callback, time, tolerance);
        _active.set(target, tap);
        return tap;
    }

    public static function detach(target:Component):Bool {
        var tap = _active.get(target);
        if (tap == null) {
            return false;
        }
        tap.dispose();
        _active.remove(target);
        return true;
    }

    public function dispose() {
        target.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
    }

    private function onUp(event:MouseEvent) {
        var now = haxe.Timer.stamp() * 1000;
        var dx = event.screenX - _lastX;
        var dy = event.screenY - _lastY;
        if (_lastTime >= 0 && now - _lastTime <= time && dx * dx + dy * dy <= tolerance * tolerance) {
            _lastTime = -1;
            if (callback != null && !target.disabled) {
                callback(event);
            }
            return;
        }
        _lastTime = now;
        _lastX = event.screenX;
        _lastY = event.screenY;
    }
}
