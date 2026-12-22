package haxe.ui.validation;

enum abstract InvalidationFlags(String) from String to String {
    var ALL = "all";
    var DATA = "data";
    var DISPLAY = "display";
    var IMAGE_DISPLAY = "imageDisplay";
    var INDEX = "index";
    var LAYOUT = "layout";
    var MEASURE = "measure";
    var POSITION = "position";
    var SCROLL = "scroll";
    var STYLE = "style";
    var TEXT_DISPLAY = "textDisplay";
    var TEXT_INPUT = "textInput";

    private static var _customBits:Map<String, Int> = new Map<String, Int>();
    private static var _nextCustomBit:Int = 12;

    public static function bitOf(flag:String):Int {
        return switch (flag) {
            case "all": 1;
            case "layout": 1 << 1;
            case "style": 1 << 2;
            case "data": 1 << 3;
            case "position": 1 << 4;
            case "display": 1 << 5;
            case "textDisplay": 1 << 6;
            case "textInput": 1 << 7;
            case "imageDisplay": 1 << 8;
            case "scroll": 1 << 9;
            case "index": 1 << 10;
            case "measure": 1 << 11;
            case _: customBit(flag);
        }
    }

    private static function customBit(flag:String):Int {
        var bit = _customBits.get(flag);
        if (bit == null) {
            if (_nextCustomBit > 29) {
                throw 'Too many custom invalidation flags, "$flag" does not fit';
            }
            bit = 1 << _nextCustomBit++;
            _customBits.set(flag, bit);
        }
        return bit;
    }
}
