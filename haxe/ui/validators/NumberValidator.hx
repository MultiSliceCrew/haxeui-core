package haxe.ui.validators;

class NumberValidator extends PatternValidator {
    private static var NUMBER:EReg = ~/^\s*[-+]?([0-9]+([.,][0-9]*)?|[.,][0-9]+)\s*$/;

    public var allowEmpty:Bool = true;

    public var wholeNumber:Bool = false;

    private override function validateString(s:String):Null<Bool> {
        if (s == null || StringTools.trim(s).length == 0) {
            return allowEmpty ? null : false;
        }
        if (pattern != null) {
            return super.validateString(s);
        }
        if (NUMBER.match(s) == false) {
            return false;
        }
        var number = Std.parseFloat(StringTools.replace(StringTools.trim(s), ",", "."));
        if (wholeNumber && number != Math.ffloor(number)) {
            return false;
        }
        return validateNumber(number);
    }

    private function validateNumber(number:Float):Bool {
        return true;
    }

    public override function setProperty(name:String, value:Any) {
        super.setProperty(name, value);
        switch (name) {
            case "allowEmpty":
                allowEmpty = Std.string(value) == "true";
            case "wholeNumber":
                wholeNumber = Std.string(value) == "true";
        }
    }
}
