package haxe.ui.util;

import haxe.ui.components.NumberStepper;
import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

/**
 * Changes a number by dragging sideways on a component, like the value fields in 3D and audio tools.
 * A short tap still works as a normal click: the value only starts changing after the pointer moves `threshold` pixels.
 */
class DragScrub {
    private static var _active:Map<Component, DragScrub> = new Map();

    public var target(default, null):Component;

    /**
     * Pixels of horizontal movement for one step.
     */
    public var pixelsPerStep:Float = 6;

    /**
     * Pixels the pointer has to move before scrubbing starts.
     */
    public var threshold:Float = 6;

    public var step:Float = 1;

    public var min:Null<Float> = null;

    public var max:Null<Float> = null;

    public var scrubbing(default, null):Bool = false;

    private var _get:Void->Float;
    private var _set:Float->Void;
    private var _onEnd:Float->Void;
    private var _startX:Float = 0;
    private var _startY:Float = 0;
    private var _startValue:Float = 0;
    private var _down:Bool = false;

    /**
     * Makes dragging on `target` change a value read with `get` and written with `set`. `onEnd` gets the final value.
     */
    public static function attach(target:Component, get:Void->Float, set:Float->Void, step:Float = 1, ?onEnd:Float->Void):DragScrub {
        detach(target);
        var scrub = new DragScrub(target, get, set, step, onEnd);
        _active.set(target, scrub);
        return scrub;
    }

    /**
     * Scrubs a number stepper by dragging on it, using its step, min and max.
     */
    public static function stepper(stepper:NumberStepper, pixelsPerStep:Float = 6):DragScrub {
        var scrub = attach(stepper, () -> stepper.pos == null ? 0 : stepper.pos, (value) -> stepper.pos = value, stepper.step == null ? 1 : stepper.step);
        scrub.min = stepper.min;
        scrub.max = stepper.max;
        scrub.pixelsPerStep = pixelsPerStep;
        return scrub;
    }

    public static function detach(target:Component) {
        var existing = _active.get(target);
        if (existing != null) {
            existing.dispose();
        }
    }

    private function new(target:Component, get:Void->Float, set:Float->Void, step:Float, onEnd:Float->Void) {
        this.target = target;
        this.step = step;
        _get = get;
        _set = set;
        _onEnd = onEnd;
        target.registerEvent(MouseEvent.MOUSE_DOWN, onDown);
    }

    public function dispose() {
        target.unregisterEvent(MouseEvent.MOUSE_DOWN, onDown);
        stopListening();
        _active.remove(target);
    }

    private function onDown(event:MouseEvent) {
        if (target.disabled) {
            return;
        }
        _down = true;
        scrubbing = false;
        _startX = event.screenX;
        _startY = event.screenY;
        _startValue = _get();
        Screen.instance.registerEvent(MouseEvent.MOUSE_MOVE, onMove);
        Screen.instance.registerEvent(MouseEvent.MOUSE_UP, onUp);
    }

    private function onMove(event:MouseEvent) {
        if (!_down) {
            return;
        }
        var dx = event.screenX - _startX;
        if (!scrubbing) {
            var dy = event.screenY - _startY;
            if (Math.abs(dx) < threshold || Math.abs(dx) < Math.abs(dy)) {
                return;
            }
            scrubbing = true;
            _startX = event.screenX;
            dx = 0;
        }
        var steps = Math.round(dx / Math.max(1, pixelsPerStep));
        var value = _startValue + steps * step;
        if (min != null && value < min) value = min;
        if (max != null && value > max) value = max;
        value = Math.round(value / step) * step;
        if (value != _get()) {
            _set(value);
        }
        event.cancel();
    }

    private function onUp(event:MouseEvent) {
        var wasScrubbing = scrubbing;
        _down = false;
        scrubbing = false;
        stopListening();
        if (wasScrubbing) {
            event.cancel();
            if (_onEnd != null) {
                _onEnd(_get());
            }
        }
    }

    private function stopListening() {
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_MOVE, onMove);
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onUp);
    }
}
