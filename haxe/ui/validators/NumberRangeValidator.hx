package haxe.ui.validators;

class NumberRangeValidator extends NumberValidator {
    public var min:Null<Float> = null;
    public var max:Null<Float> = null;

    private override function validateNumber(number:Float):Bool {
        return (min == null || number >= min) && (max == null || number <= max);
    }

    public override function setProperty(name:String, value:Any) {
        super.setProperty(name, value);
        switch (name) {
            case "min":
                min = Std.parseFloat(Std.string(value));
            case "max":
                max = Std.parseFloat(Std.string(value));
        }
    }
}
