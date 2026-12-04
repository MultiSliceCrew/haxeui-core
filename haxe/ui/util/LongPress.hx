package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

class LongPress {
    public static var defaultDelay:Int = 500;
    public static var defaultTolerance:Float = 12;

    private static var _active:Map<Component, LongPress> = new Map();

    public var target(default, null):Component;
    public var delay:Int;
    public var tolerance:Float;
    public var callback:MouseEvent->Void;
    public var fired(default, null):Bool = false;
    public var pressing(default, null):Bool = false;

    private var _timer:Timer;
    private var _startX:Float = 0;
    private var _startY:Float = 0;
    private var _lastEvent:MouseEvent;

    public function new(target:Component, callback:MouseEvent->Void, delay:Int = -1, tolerance:Float = -1) {
        this.target = target;
        this.callback = callback;
        this.delay = delay < 0 ? defaultDelay : delay;
        this.tolerance = tolerance < 0 ? defaultTolerance : tolerance;
        target.registerEvent(MouseEvent.MOUSE_DOWN, onDown);
        target.registerEvent(MouseEvent.CLICK, onClick, 100);
    }

    public static function attach(target:Component, callback:MouseEvent->Void, delay:Int = -1, tolerance:Float = -1):LongPress {
        detach(target);
        var press = new LongPress(target, callback, delay, tolerance);
        _active.set(target, press);
        return press;
    }

    public static function detach(target:Component):Bool {
        var press = _active.get(target);
        if (press == null) {
            return false;
        }
        press.dispose();
        _active.remove(target);
        return true;
    }

    public function cancel() {
        pressing = false;
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_MOVE, onMove);
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
    }

    public function dispose() {
        cancel();
        target.unregisterEvent(MouseEvent.MOUSE_DOWN, onDown);
        target.unregisterEvent(MouseEvent.CLICK, onClick);
    }

    private function onDown(event:MouseEvent) {
        cancel();
        fired = false;
        pressing = true;
        _startX = event.screenX;
        _startY = event.screenY;
        _lastEvent = event;
        Screen.instance.registerEvent(MouseEvent.MOUSE_MOVE, onMove);
        Screen.instance.registerEvent(MouseEvent.MOUSE_UP, onUp);
        _timer = Timer.delay(fire, delay);
    }

    private function onMove(event:MouseEvent) {
        _lastEvent = event;
        var dx = event.screenX - _startX;
        var dy = event.screenY - _startY;
        if (dx * dx + dy * dy > tolerance * tolerance) {
            cancel();
        }
    }

    private function onUp(_) {
        cancel();
    }

    private function onClick(event:MouseEvent) {
        if (fired) {
            fired = false;
            event.canceled = true;
        }
    }

    private function fire() {
        _timer = null;
        if (!pressing || target == null || target.hidden || target.disabled) {
            cancel();
            return;
        }
        fired = true;
        cancel();
        if (callback != null) {
            callback(_lastEvent);
        }
    }
}
