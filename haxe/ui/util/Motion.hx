package haxe.ui.util;

import haxe.ui.core.Component;
import haxe.ui.styles.EasingFunction;
import haxe.ui.styles.animation.util.Actuator;

enum abstract MotionEdge(String) from String to String {
    var LEFT = "left";
    var RIGHT = "right";
    var TOP = "top";
    var BOTTOM = "bottom";
}

class Motion {
    public static var defaultDuration:Float = 0.2;
    public static var enabled:Bool = true;

    private static var _running:Map<Component, Array<Actuator<Component>>> = new Map();

    public static function stop(component:Component):Void {
        var list = _running.get(component);
        if (list == null) {
            return;
        }
        for (actuator in list) {
            actuator.stop();
        }
        _running.remove(component);
    }

    public static function isMoving(component:Component):Bool {
        return _running.exists(component);
    }

    public static function to(component:Component, properties:Dynamic, duration:Float = -1, easing:EasingFunction = null, onComplete:Void->Void = null, delay:Float = 0):Actuator<Component> {
        if (component == null) {
            return null;
        }
        var time = duration < 0 ? defaultDuration : duration;
        if (!enabled) {
            time = 0;
        }
        var actuator:Actuator<Component> = null;
        actuator = new Actuator<Component>(component, properties, time, {
            easingFunction: easing != null ? easing : EasingFunction.EASE_OUT,
            delay: delay,
            onComplete: function() {
                var list = _running.get(component);
                if (list != null) {
                    list.remove(actuator);
                    if (list.length == 0) {
                        _running.remove(component);
                    }
                }
                if (onComplete != null) {
                    onComplete();
                }
            }
        });
        var list = _running.get(component);
        if (list == null) {
            list = [];
            _running.set(component, list);
        }
        list.push(actuator);
        actuator.run();
        return actuator;
    }

    public static function fadeIn(component:Component, duration:Float = -1, onComplete:Void->Void = null):Void {
        stop(component);
        if (component.opacity == null || component.hidden) {
            component.opacity = 0;
        }
        component.show();
        to(component, {opacity: 1}, duration, EasingFunction.EASE_OUT, onComplete);
    }

    public static function fadeOut(component:Component, duration:Float = -1, hideWhenDone:Bool = true, onComplete:Void->Void = null):Void {
        stop(component);
        to(component, {opacity: 0}, duration, EasingFunction.EASE_IN, function() {
            if (hideWhenDone) {
                component.hide();
                component.opacity = 1;
            }
            if (onComplete != null) {
                onComplete();
            }
        });
    }

    public static function toggle(component:Component, duration:Float = -1):Void {
        if (component.hidden) {
            fadeIn(component, duration);
        } else {
            fadeOut(component, duration);
        }
    }

    public static function slideIn(component:Component, edge:MotionEdge = BOTTOM, distance:Float = 40, duration:Float = -1, onComplete:Void->Void = null):Void {
        stop(component);
        var endLeft = component.left;
        var endTop = component.top;
        switch (edge) {
            case LEFT: component.left = endLeft - distance;
            case RIGHT: component.left = endLeft + distance;
            case TOP: component.top = endTop - distance;
            case BOTTOM: component.top = endTop + distance;
        }
        component.opacity = 0;
        component.show();
        to(component, {left: endLeft, top: endTop, opacity: 1}, duration, EasingFunction.EASE_OUT, onComplete);
    }

    public static function slideOut(component:Component, edge:MotionEdge = BOTTOM, distance:Float = 40, duration:Float = -1, hideWhenDone:Bool = true, onComplete:Void->Void = null):Void {
        stop(component);
        var startLeft = component.left;
        var startTop = component.top;
        var endLeft = startLeft;
        var endTop = startTop;
        switch (edge) {
            case LEFT: endLeft -= distance;
            case RIGHT: endLeft += distance;
            case TOP: endTop -= distance;
            case BOTTOM: endTop += distance;
        }
        to(component, {left: endLeft, top: endTop, opacity: 0}, duration, EasingFunction.EASE_IN, function() {
            if (hideWhenDone) {
                component.hide();
            }
            component.left = startLeft;
            component.top = startTop;
            component.opacity = 1;
            if (onComplete != null) {
                onComplete();
            }
        });
    }

    public static function shake(component:Component, distance:Float = 8, times:Int = 3, duration:Float = 0.3):Void {
        stop(component);
        var origin = component.left;
        var step = duration / Math.max(1, times * 2 + 1);
        var index = 0;
        var next:Void->Void = null;
        next = function() {
            if (index >= times * 2) {
                to(component, {left: origin}, step, EasingFunction.EASE_OUT);
                return;
            }
            var offset = (index % 2 == 0 ? distance : -distance) * (1 - index / (times * 2));
            index++;
            to(component, {left: origin + offset}, step, EasingFunction.EASE_IN_OUT, next);
        };
        next();
    }

    public static function pulse(component:Component, minOpacity:Float = 0.4, duration:Float = 0.5, repeats:Int = 1):Void {
        stop(component);
        var count = 0;
        var cycle:Void->Void = null;
        cycle = function() {
            if (count >= repeats) {
                return;
            }
            count++;
            to(component, {opacity: minOpacity}, duration / 2, EasingFunction.EASE_IN_OUT, function() {
                to(component, {opacity: 1}, duration / 2, EasingFunction.EASE_IN_OUT, cycle);
            });
        };
        cycle();
    }
}
