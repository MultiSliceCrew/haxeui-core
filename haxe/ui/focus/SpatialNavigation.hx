package haxe.ui.focus;

import haxe.ui.components.Button;
import haxe.ui.components.CheckBox;
import haxe.ui.components.DropDown;
import haxe.ui.components.NumberStepper;
import haxe.ui.components.OptionBox;
import haxe.ui.components.Slider;
import haxe.ui.components.Switch;
import haxe.ui.containers.dialogs.Dialog;
import haxe.ui.core.Component;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

enum abstract NavigationDirection(Int) from Int to Int {
    var LEFT = 0;
    var RIGHT = 1;
    var UP = 2;
    var DOWN = 3;
}

/**
 * Moves focus with a D-pad, arrow keys or a stick: picks the closest focusable component in a direction from what has focus now,
 * based on where components are on screen. Inside a modal dialog it stays in the dialog.
 */
class SpatialNavigation {
    /**
     * How much sideways distance counts against a candidate, compared to distance in the direction of travel.
     */
    public static var sidewaysWeight:Float = 2.5;

    /**
     * Wrap around to the farthest component on the other side when nothing is left in that direction.
     */
    public static var wrap:Bool = false;

    /**
     * Moves focus in `direction`. Returns the newly focused component, or null when nothing is there.
     */
    public static function move(direction:NavigationDirection):Component {
        var candidates = focusables();
        if (candidates.length == 0) {
            return null;
        }
        var current:Component = cast FocusManager.instance.focus;
        if (current == null || candidates.indexOf(current) == -1) {
            return focusComponent(first(candidates));
        }

        var fromX = centerX(current);
        var fromY = centerY(current);
        var best:Component = null;
        var bestScore = Math.POSITIVE_INFINITY;
        for (candidate in candidates) {
            if (candidate == current) {
                continue;
            }
            var dx = centerX(candidate) - fromX;
            var dy = centerY(candidate) - fromY;
            var forward = switch (direction) {
                case LEFT: -dx;
                case RIGHT: dx;
                case UP: -dy;
                case DOWN: dy;
                case _: 0;
            }
            if (forward <= 1) {
                continue;
            }
            var sideways = (direction == LEFT || direction == RIGHT) ? Math.abs(dy) : Math.abs(dx);
            if (overlapsAcross(current, candidate, direction)) {
                sideways = 0;
            }
            var score = forward + sideways * sidewaysWeight;
            if (score < bestScore) {
                bestScore = score;
                best = candidate;
            }
        }

        if (best == null && wrap) {
            best = farthest(candidates, current, direction);
        }
        return best == null ? null : focusComponent(best);
    }

    /**
     * Presses the focused component: clicks buttons, toggles check boxes and switches, selects option boxes and opens drop downs.
     */
    public static function activate():Bool {
        var current:Component = cast FocusManager.instance.focus;
        if (current == null) {
            return false;
        }
        if (current is DropDown) {
            cast(current, DropDown).showDropDown();
            return true;
        }
        if (current is CheckBox) {
            var box:CheckBox = cast current;
            box.selected = !box.selected;
            return true;
        }
        if (current is Switch) {
            var toggle:Switch = cast current;
            toggle.selected = !toggle.selected;
            return true;
        }
        if (current is OptionBox) {
            cast(current, OptionBox).selected = true;
            return true;
        }
        var event = new MouseEvent(MouseEvent.CLICK);
        event.screenX = centerX(current);
        event.screenY = centerY(current);
        current.dispatch(event);
        if (current is Button && cast(current, Button).toggle == true) {
            var button:Button = cast current;
            button.selected = !button.selected;
        }
        return true;
    }

    /**
     * Changes the value of a focused slider or number stepper by `steps` steps. Returns false when the focus has no value.
     */
    public static function adjust(steps:Int):Bool {
        var current:Component = cast FocusManager.instance.focus;
        if (current is NumberStepper) {
            var stepper:NumberStepper = cast current;
            var step:Float = stepper.step == null ? 1 : stepper.step;
            var value:Float = (stepper.pos == null ? 0 : stepper.pos) + step * steps;
            if (stepper.min != null && value < stepper.min) value = stepper.min;
            if (stepper.max != null && value > stepper.max) value = stepper.max;
            stepper.pos = value;
            return true;
        }
        if (current is Slider) {
            var slider:Slider = cast current;
            var step:Float = slider.step == null ? Math.max(1, (slider.max - slider.min) / 20) : slider.step;
            slider.pos = Math.max(slider.min, Math.min(slider.max, slider.pos + step * steps));
            return true;
        }
        return false;
    }

    /**
     * Every component that can take focus right now, limited to the top modal dialog when one is open.
     */
    public static function focusables():Array<Component> {
        var list:Array<Component> = [];
        var roots = Screen.instance.rootComponents;
        if (roots == null) {
            return list;
        }
        var scope:Array<Component> = roots.copy();
        var i = roots.length - 1;
        while (i >= 0) {
            var root = roots[i];
            if (root is Dialog && cast(root, Dialog).modal == true && root.hidden != true) {
                scope = [root];
                break;
            }
            i--;
        }
        for (root in scope) {
            collect(root, list);
        }
        return list;
    }

    private static function collect(c:Component, list:Array<Component>) {
        if (c == null || @:privateAccess c._isDisposed == true || c.hidden == true) {
            return;
        }
        if (c is IFocusable) {
            var f:IFocusable = cast c;
            if (f.allowFocus == true && f.disabled == false && c.width > 0 && c.height > 0) {
                list.push(c);
            }
        }
        for (child in c.childComponents) {
            collect(child, list);
        }
    }

    private static function focusComponent(c:Component):Component {
        if (c == null) {
            return null;
        }
        FocusManager.instance.focus = cast c;
        return c;
    }

    private static function first(list:Array<Component>):Component {
        var best:Component = null;
        for (c in list) {
            if (best == null || c.screenTop < best.screenTop - 1 || (Math.abs(c.screenTop - best.screenTop) <= 1 && c.screenLeft < best.screenLeft)) {
                best = c;
            }
        }
        return best;
    }

    private static function farthest(list:Array<Component>, current:Component, direction:NavigationDirection):Component {
        var best:Component = null;
        var bestValue = Math.NEGATIVE_INFINITY;
        for (c in list) {
            if (c == current) {
                continue;
            }
            var value = switch (direction) {
                case LEFT: centerX(c);
                case RIGHT: -centerX(c);
                case UP: centerY(c);
                case DOWN: -centerY(c);
                case _: 0;
            }
            var sideways = (direction == LEFT || direction == RIGHT) ? Math.abs(centerY(c) - centerY(current)) : Math.abs(centerX(c) - centerX(current));
            value -= sideways * sidewaysWeight;
            if (value > bestValue) {
                bestValue = value;
                best = c;
            }
        }
        return best;
    }

    private static function overlapsAcross(a:Component, b:Component, direction:NavigationDirection):Bool {
        if (direction == LEFT || direction == RIGHT) {
            return a.screenTop < b.screenTop + b.height && b.screenTop < a.screenTop + a.height;
        }
        return a.screenLeft < b.screenLeft + b.width && b.screenLeft < a.screenLeft + a.width;
    }

    private static inline function centerX(c:Component):Float {
        return c.screenLeft + c.width / 2;
    }

    private static inline function centerY(c:Component):Float {
        return c.screenTop + c.height / 2;
    }
}
