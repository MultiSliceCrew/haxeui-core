package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

enum abstract SwipeDirection(String) to String {
    var LEFT = "left";
    var RIGHT = "right";
    var UP = "up";
    var DOWN = "down";
}

class Swipe {
    public static var defaultDistance:Float = 60;
    public static var defaultTime:Int = 500;

    private static var _active:Map<Component, Swipe> = new Map();

    public var target(default, null):Component;
    public var callback:SwipeDirection->Void;
    public var distance:Float;
    public var time:Int;
    public var axisRatio:Float = 1.5;

    private var _startX:Float = 0;
    private var _startY:Float = 0;
    private var _startTime:Float = 0;
    private var _tracking:Bool = false;

    public function new(target:Component, callback:SwipeDirection->Void, distance:Float = -1, time:Int = -1) {
        this.target = target;
        this.callback = callback;
        this.distance = distance < 0 ? defaultDistance : distance;
        this.time = time < 0 ? defaultTime : time;
        target.registerEvent(MouseEvent.MOUSE_DOWN, onDown);
    }

    public static function attach(target:Component, callback:SwipeDirection->Void, distance:Float = -1, time:Int = -1):Swipe {
        detach(target);
        var swipe = new Swipe(target, callback, distance, time);
        _active.set(target, swipe);
        return swipe;
    }

    public static function detach(target:Component):Bool {
        var swipe = _active.get(target);
        if (swipe == null) {
            return false;
        }
        swipe.dispose();
        _active.remove(target);
        return true;
    }

    public static function directionOf(dx:Float, dy:Float, minDistance:Float, axisRatio:Float = 1.5):Null<SwipeDirection> {
        var ax = Math.abs(dx);
        var ay = Math.abs(dy);
        if (ax >= minDistance && ax >= ay * axisRatio) {
            return dx < 0 ? LEFT : RIGHT;
        }
        if (ay >= minDistance && ay >= ax * axisRatio) {
            return dy < 0 ? UP : DOWN;
        }
        return null;
    }

    public function dispose() {
        _tracking = false;
        target.unregisterEvent(MouseEvent.MOUSE_DOWN, onDown);
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
    }

    private function onDown(event:MouseEvent) {
        _tracking = true;
        _startX = event.screenX;
        _startY = event.screenY;
        _startTime = haxe.Timer.stamp() * 1000;
        Screen.instance.registerEvent(MouseEvent.MOUSE_UP, onUp);
    }

    private function onUp(event:MouseEvent) {
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
        if (!_tracking) {
            return;
        }
        _tracking = false;
        if (haxe.Timer.stamp() * 1000 - _startTime > time) {
            return;
        }
        var direction = directionOf(event.screenX - _startX, event.screenY - _startY, distance, axisRatio);
        if (direction != null && callback != null && !target.disabled) {
            callback(direction);
        }
    }
}
