package haxe.ui.components;

import haxe.ui.containers.HBox;
import haxe.ui.events.UIEvent;
import haxe.ui.util.DragScrub;

class VectorField extends HBox {
    private var _axes:Array<String> = [];
    private var _labels:Array<Label> = [];
    private var _steppers:Array<NumberStepper> = [];
    private var _values:Array<Float> = [];
    private var _updating:Bool = false;

    public function new() {
        super();
        axes = "X,Y";
    }

    @:clonable public var axes(get, set):String;
    private function get_axes():String {
        return _axes.join(",");
    }
    private function set_axes(value:String):String {
        var names = [for (name in value.split(",")) StringTools.trim(name)];
        if (names.join(",") == _axes.join(",")) {
            return value;
        }
        for (label in _labels) {
            DragScrub.detach(label);
        }
        removeAllComponents();
        _axes = names;
        _labels = [];
        _steppers = [];
        var previous = _values;
        _values = [];
        for (i in 0...names.length) {
            _values.push(i < previous.length ? previous[i] : 0);
            addAxis(i, names[i]);
        }
        return value;
    }

    @:clonable public var linked:Bool = false;

    @:clonable public var step(default, set):Float = 1;
    private function set_step(value:Float):Float {
        step = value;
        updateSteppers();
        return value;
    }

    @:clonable public var min(default, set):Null<Float> = null;
    private function set_min(value:Null<Float>):Null<Float> {
        min = value;
        updateSteppers();
        return value;
    }

    @:clonable public var max(default, set):Null<Float> = null;
    private function set_max(value:Null<Float>):Null<Float> {
        max = value;
        updateSteppers();
        return value;
    }

    @:clonable public var precision(default, set):Null<Int> = null;
    private function set_precision(value:Null<Int>):Null<Int> {
        precision = value;
        updateSteppers();
        return value;
    }

    @:clonable public var vector(get, set):String;
    private function get_vector():String {
        return _values.join(",");
    }
    private function set_vector(value:String):String {
        if (value != null) {
            setValues([for (part in value.split(",")) Std.parseFloat(StringTools.trim(part))]);
        }
        return value;
    }

    private override function get_value():Dynamic {
        return vector;
    }
    private override function set_value(value:Dynamic):Dynamic {
        if ((value is Array)) {
            setValues(value);
        } else if (value != null) {
            vector = Std.string(value);
        }
        return value;
    }

    public function getValues():Array<Float> {
        return _values.copy();
    }

    public function setValues(values:Array<Float>) {
        var next = _values.copy();
        for (i in 0...next.length) {
            if (i < values.length && Math.isNaN(values[i]) == false) {
                next[i] = limit(values[i]);
            }
        }
        apply(next);
    }

    public function getAxis(axis:String):Float {
        var index = indexOfAxis(axis);
        return index == -1 ? 0 : _values[index];
    }

    public function setAxis(axis:String, value:Float) {
        var index = indexOfAxis(axis);
        if (index != -1) {
            changeAxis(index, value);
        }
    }

    private function indexOfAxis(axis:String):Int {
        for (i in 0..._axes.length) {
            if (_axes[i].toLowerCase() == axis.toLowerCase()) {
                return i;
            }
        }
        return -1;
    }

    private function changeAxis(index:Int, value:Float) {
        value = limit(value);
        var next = _values.copy();
        var old = next[index];
        next[index] = value;
        if (linked) {
            for (i in 0...next.length) {
                if (i != index) {
                    next[i] = limit(old == 0 ? value : next[i] * value / old);
                }
            }
        }
        apply(next);
    }

    private function limit(value:Float):Float {
        if (min != null && value < min) {
            value = min;
        }
        if (max != null && value > max) {
            value = max;
        }
        return precision == null ? Math.round(value * 1000000) / 1000000 : haxe.ui.util.MathUtil.round(value, precision);
    }

    private function apply(next:Array<Float>) {
        var changed = false;
        for (i in 0...next.length) {
            if (next[i] != _values[i]) {
                changed = true;
            }
        }
        var previous = vector;
        _values = next;
        _updating = true;
        for (i in 0..._steppers.length) {
            if (_steppers[i].pos != next[i]) {
                _steppers[i].pos = next[i];
            }
        }
        _updating = false;
        if (changed) {
            var event = new UIEvent(UIEvent.CHANGE);
            event.previousValue = previous;
            event.value = vector;
            dispatch(event);
        }
    }

    private function addAxis(index:Int, name:String) {
        var label = new Label();
        label.text = name;
        label.addClass("vector-field-label");
        label.verticalAlign = "center";
        addComponent(label);

        var stepper = new NumberStepper();
        stepper.percentWidth = 100;
        stepper.pos = _values[index];
        stepper.registerEvent(UIEvent.CHANGE, function(event:UIEvent) {
            event.cancel();
            if (_updating == false && stepper.pos != null && stepper.pos != _values[index]) {
                changeAxis(index, stepper.pos);
            }
        });
        addComponent(stepper);

        _labels.push(label);
        _steppers.push(stepper);
        setupStepper(index);
    }

    private function updateSteppers() {
        for (i in 0..._steppers.length) {
            setupStepper(i);
        }
    }

    private function setupStepper(index:Int) {
        var stepper = _steppers[index];
        stepper.step = step;
        stepper.min = min;
        stepper.max = max;
        stepper.precision = precision;
        var scrub = DragScrub.attach(_labels[index], function() return _values[index], function(value) changeAxis(index, value), step);
        scrub.min = min;
        scrub.max = max;
    }

    private override function onDestroy() {
        for (label in _labels) {
            DragScrub.detach(label);
        }
        super.onDestroy();
    }
}
