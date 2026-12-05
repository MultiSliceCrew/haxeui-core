package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

class RepeatPress {
    public static var defaultDelay:Int = 400;
    public static var defaultInterval:Int = 80;
    public static var defaultMinInterval:Int = 20;
    public static var defaultAcceleration:Float = 0.85;

    private static var _active:Map<Component, RepeatPress> = new Map();

    public var target(default, null):Component;
    public var callback:Int->Void;
    public var delay:Int;
    public var interval:Int;
    public var minInterval:Int;
    public var acceleration:Float;
    public var count(default, null):Int = 0;
    public var pressing(default, null):Bool = false;

    private var _timer:Timer;
    private var _currentInterval:Float = 0;
    private var _swallowClick:Bool = false;

    public function new(target:Component, callback:Int->Void, delay:Int = -1, interval:Int = -1) {
        this.target = target;
        this.callback = callback;
        this.delay = delay < 0 ? defaultDelay : delay;
        this.interval = interval < 0 ? defaultInterval : interval;
        this.minInterval = defaultMinInterval;
        this.acceleration = defaultAcceleration;
        target.registerEvent(MouseEvent.MOUSE_DOWN, onDown);
        target.registerEvent(MouseEvent.CLICK, onClick, 100);
    }

    public static function attach(target:Component, callback:Int->Void, delay:Int = -1, interval:Int = -1):RepeatPress {
        detach(target);
        var press = new RepeatPress(target, callback, delay, interval);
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

    public function stop() {
        pressing = false;
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
    }

    public function dispose() {
        stop();
        target.unregisterEvent(MouseEvent.MOUSE_DOWN, onDown);
        target.unregisterEvent(MouseEvent.CLICK, onClick);
    }

    private function onDown(event:MouseEvent) {
        if (target.disabled) {
            return;
        }
        stop();
        pressing = true;
        count = 0;
        _swallowClick = true;
        _currentInterval = interval;
        Screen.instance.registerEvent(MouseEvent.MOUSE_UP, onUp);
        fire();
        _timer = Timer.delay(repeat, delay);
    }

    private function onUp(_) {
        stop();
    }

    private function onClick(event:MouseEvent) {
        if (_swallowClick) {
            _swallowClick = false;
            event.canceled = true;
        }
    }

    private function repeat() {
        _timer = null;
        if (!pressing || target.hidden || target.disabled) {
            stop();
            return;
        }
        fire();
        _currentInterval = Math.max(minInterval, _currentInterval * acceleration);
        _timer = Timer.delay(repeat, Std.int(_currentInterval));
    }

    private function fire() {
        if (callback != null) {
            callback(count);
        }
        count++;
    }
}
