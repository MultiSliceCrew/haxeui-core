package haxe.ui.util;

class CubicBezier {
    private static var PRESETS:Map<String, Array<Float>> = [
        "linear" => [0, 0, 1, 1],
        "ease" => [0.25, 0.1, 0.25, 1],
        "ease-in" => [0.42, 0, 1, 1],
        "ease-out" => [0, 0, 0.58, 1],
        "ease-in-out" => [0.42, 0, 0.58, 1],
        "ease-in-sine" => [0.12, 0, 0.39, 0],
        "ease-out-sine" => [0.61, 1, 0.88, 1],
        "ease-in-out-sine" => [0.37, 0, 0.63, 1],
        "ease-in-quad" => [0.11, 0, 0.5, 0],
        "ease-out-quad" => [0.5, 1, 0.89, 1],
        "ease-in-out-quad" => [0.45, 0, 0.55, 1],
        "ease-in-cubic" => [0.32, 0, 0.67, 0],
        "ease-out-cubic" => [0.33, 1, 0.68, 1],
        "ease-in-out-cubic" => [0.65, 0, 0.35, 1],
        "ease-in-expo" => [0.7, 0, 0.84, 0],
        "ease-out-expo" => [0.16, 1, 0.3, 1],
        "ease-in-out-expo" => [0.87, 0, 0.13, 1],
        "ease-in-back" => [0.36, 0, 0.66, -0.56],
        "ease-out-back" => [0.34, 1.56, 0.64, 1],
        "ease-in-out-back" => [0.68, -0.6, 0.32, 1.6]
    ];

    public var x1(default, null):Float;
    public var y1(default, null):Float;
    public var x2(default, null):Float;
    public var y2(default, null):Float;

    public function new(x1:Float, y1:Float, x2:Float, y2:Float) {
        set(x1, y1, x2, y2);
    }

    public function set(x1:Float, y1:Float, x2:Float, y2:Float):CubicBezier {
        this.x1 = MathUtil.clamp(x1, 0, 1);
        this.y1 = y1;
        this.x2 = MathUtil.clamp(x2, 0, 1);
        this.y2 = y2;
        return this;
    }

    public static function presetNames():Array<String> {
        var names = [for (name in PRESETS.keys()) name];
        names.sort(Reflect.compare);
        return names;
    }

    public static function preset(name:String):Null<CubicBezier> {
        var points = PRESETS.get(normalizeName(name));
        return points == null ? null : new CubicBezier(points[0], points[1], points[2], points[3]);
    }

    public static function parse(text:String):Null<CubicBezier> {
        if (text == null) {
            return null;
        }
        text = StringTools.trim(text);
        var open = text.indexOf("(");
        if (open != -1) {
            text = text.substring(open + 1, text.lastIndexOf(")") == -1 ? text.length : text.lastIndexOf(")"));
        }
        var parts = text.split(",");
        if (parts.length != 4) {
            return open == -1 ? preset(text) : null;
        }
        var numbers = [for (part in parts) Std.parseFloat(StringTools.trim(part))];
        for (number in numbers) {
            if (Math.isNaN(number)) {
                return null;
            }
        }
        return new CubicBezier(numbers[0], numbers[1], numbers[2], numbers[3]);
    }

    private static function normalizeName(name:String):String {
        return ~/([a-z])([A-Z])/g.replace(StringTools.trim(name), "$1-$2").toLowerCase();
    }

    public function findPreset():Null<String> {
        for (name in presetNames()) {
            var p = PRESETS.get(name);
            if (same(p[0], x1) && same(p[1], y1) && same(p[2], x2) && same(p[3], y2)) {
                return name;
            }
        }
        return null;
    }

    private static function same(a:Float, b:Float):Bool {
        return Math.abs(a - b) < 0.0005;
    }

    public function evaluate(time:Float):Float {
        if (time <= 0) {
            return 0;
        }
        if (time >= 1) {
            return 1;
        }
        var t = time;
        for (i in 0...8) {
            var error = axis(t, x1, x2) - time;
            if (Math.abs(error) < 0.00001) {
                return axis(t, y1, y2);
            }
            var slope = 3 * (1 - t) * (1 - t) * x1 + 6 * (1 - t) * t * (x2 - x1) + 3 * t * t * (1 - x2);
            if (Math.abs(slope) < 0.000001) {
                break;
            }
            t -= error / slope;
        }
        var low = 0.0;
        var high = 1.0;
        t = time;
        for (i in 0...40) {
            var error = axis(t, x1, x2) - time;
            if (Math.abs(error) < 0.00001) {
                break;
            }
            if (error > 0) {
                high = t;
            } else {
                low = t;
            }
            t = (low + high) / 2;
        }
        return axis(t, y1, y2);
    }

    private static inline function axis(t:Float, a:Float, b:Float):Float {
        return 3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t;
    }

    public function reversed():CubicBezier {
        return new CubicBezier(1 - x2, 1 - y2, 1 - x1, 1 - y1);
    }

    public function toString():String {
        return [for (number in [x1, y1, x2, y2]) Std.string(MathUtil.round(number, 3))].join(", ");
    }

    public function toCss():String {
        return "cubic-bezier(" + toString() + ")";
    }
}
